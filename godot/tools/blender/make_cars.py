# Fabrique les voitures de Simcicouille dans Blender (sans interface) :
#   blender -b --factory-startup --python make_cars.py -- <dossier de sortie>
# Chaque carrosserie est une cage de sections (profil de toit, ligne de caisse, largeur, rentrée de vitres),
# lissée par subdivision, découpée aux passages de roues. Les matières sont attribuées par zones :
# peinture, vitres, phares, feux, calandre, plastique noir, chrome, plaques. On ajoute rétroviseurs,
# poignées, essuie-glaces, pot d'échappement et un habitacle (sièges, volant, planche de bord).
# Une roue détaillée (pneu à sculptures, jante à branches, disque, étrier) est exportée à part.
# Repère : avant de la voiture vers -Y dans Blender (= +Z dans Godot), roues posées au sol (z = 0).

import bpy, bmesh, sys, os, math
from mathutils import Vector, Matrix

OUT = sys.argv[sys.argv.index("--") + 1:][0]
os.makedirs(OUT, exist_ok=True)


def sm(a, b, x):
    if a == b:
        return 1.0 if x >= a else 0.0
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def lerp(a, b, t):
    return a + (b - a) * t


# ----------------------------------------------------------------------------- modèles
# L longueur, W largeur, H hauteur du toit, c garde au sol, hood hauteur du capot, deck hauteur du coffre,
# belt ligne de caisse, a1/a2 pare-brise (bas/haut), c1/c2 lunette (haut/bas), wf/wr essieux (fraction),
# r rayon de roue, tw largeur de toit (fraction), b montant central
TYPES = {
    "citadine": dict(L=3.95, W=1.76, H=1.5, c=0.15, hood=0.86, deck=1.0, belt=0.98, a1=0.22, a2=0.43, c1=0.86, c2=0.985,
                     wf=0.16, wr=0.83, r=0.31, tw=0.8, b=0.6, nose=0.05),
    "berline": dict(L=4.75, W=1.84, H=1.45, c=0.15, hood=0.84, deck=0.98, belt=0.96, a1=0.28, a2=0.45, c1=0.72, c2=0.85,
                    wf=0.17, wr=0.79, r=0.33, tw=0.79, b=0.565, nose=0.045),
    "suv": dict(L=4.6, W=1.9, H=1.72, c=0.22, hood=1.08, deck=1.2, belt=1.18, a1=0.27, a2=0.42, c1=0.88, c2=0.975,
                wf=0.17, wr=0.8, r=0.37, tw=0.82, b=0.6, nose=0.04),
    "sportive": dict(L=4.45, W=1.92, H=1.22, c=0.11, hood=0.76, deck=0.9, belt=0.86, a1=0.36, a2=0.53, c1=0.66, c2=0.9,
                     wf=0.18, wr=0.78, r=0.34, tw=0.72, b=0.6, nose=0.035),
    "utilitaire": dict(L=5.0, W=1.98, H=2.1, c=0.18, hood=1.12, deck=1.95, belt=1.2, a1=0.17, a2=0.27, c1=0.97, c2=0.995,
                       wf=0.15, wr=0.76, r=0.35, tw=0.93, b=0.5, nose=0.035),
}


class Car:
    def __init__(self, p):
        self.p = p

    def zt(self, u):
        p = self.p
        bump = p["hood"] - 0.12
        if u < p["nose"]:
            return lerp(bump, p["hood"] - 0.03, sm(0, p["nose"], u))
        if u < p["a1"]:
            return lerp(p["hood"] - 0.03, p["belt"] + 0.04, sm(p["nose"], p["a1"], u) ** 1.3)
        if u < p["a2"]:
            t = (u - p["a1"]) / (p["a2"] - p["a1"])
            return lerp(p["belt"] + 0.04, p["H"], math.sin(t * math.pi * 0.5) ** 0.85)
        if u < p["c1"]:
            t = (u - p["a2"]) / (p["c1"] - p["a2"])
            return p["H"] + 0.025 * math.sin(t * math.pi) - 0.01
        if u < p["c2"]:
            t = (u - p["c1"]) / (p["c2"] - p["c1"])
            return lerp(p["H"] - 0.01, p["deck"], 1 - math.cos(t * math.pi * 0.5) ** 0.9)
        t = (u - p["c2"]) / max(1e-4, 1 - p["c2"])
        return lerp(p["deck"], p["deck"] - 0.14, sm(0.3, 1.0, t))

    def zs(self, u):
        p = self.p
        if p["a1"] <= u <= p["c2"]:
            return p["belt"] + 0.02 * (u - p["a1"])
        return min(self.zt(u) - 0.07, p["belt"] + 0.01)

    def zb(self, u):
        p = self.p
        return p["c"] + 0.1 * (sm(0.07, 0.0, u) + sm(0.93, 1.0, u))

    def w(self, u):
        p = self.p
        return p["W"] * 0.5 * (1 - 0.13 * sm(0.09, 0.0, u) ** 1.4 - 0.09 * sm(0.9, 1.0, u) ** 1.4)

    def cabin(self, u):
        p = self.p
        return sm(p["a1"] - 0.02, p["a1"] + 0.05, u) * (1 - sm(p["c2"] - 0.03, p["c2"] + 0.02, u))

    def wt(self, u):
        return lerp(self.w(u) * 0.9, self.p["W"] * 0.5 * self.p["tw"], self.cabin(u))

    def section(self, u):
        zb, zs, zt, w, wt, k = self.zb(u), self.zs(u), self.zt(u), self.w(u), self.wt(u), self.cabin(u)
        pts = [(0.0, zb), (w * 0.78, zb), (w * 0.965, zb + 0.07), (w, zb + 0.3 * (zs - zb)), (w, zb + 0.72 * (zs - zb)),
               (w * 0.99, zs)]
        pts += [(lerp(w * 0.95, wt * 1.03, k), zs + (zt - zs) * 0.4), (lerp(w * 0.82, wt * 0.96, k), zs + (zt - zs) * 0.85),
                (lerp(w * 0.5, wt * 0.7, k), zt - 0.005), (0.0, zt)]
        return pts

    def stations(self):
        n = 44
        us = []
        for i in range(n + 1):
            t = i / n
            us.append(0.5 - 0.5 * math.cos(t * math.pi))   # plus serré aux extrémités
        # ajout de stations aux ruptures (pare-brise, lunette)
        for key in ("a1", "a2", "c1", "c2", "nose"):
            us.append(self.p[key])
        return sorted(set(round(u, 4) for u in us))


def mat(name, color, metal=0.0, rough=0.5, emit=None, alpha=1.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rough
    if emit:
        b.inputs["Emission Color"].default_value = (*emit, 1)
        b.inputs["Emission Strength"].default_value = 2.0
    if alpha < 1:
        b.inputs["Alpha"].default_value = alpha
        m.blend_method = "BLEND" if hasattr(m, "blend_method") else None
    return m


MATS = {}


def mats():
    MATS["paint"] = mat("paint", (0.6, 0.05, 0.05), 0.5, 0.3)
    MATS["glass"] = mat("glass", (0.05, 0.07, 0.08), 0.0, 0.03, alpha=0.45)
    MATS["chrome"] = mat("chrome", (0.9, 0.9, 0.9), 1.0, 0.12)
    MATS["plastic"] = mat("plastic", (0.03, 0.03, 0.035), 0.0, 0.65)
    MATS["grille"] = mat("grille", (0.02, 0.02, 0.025), 0.3, 0.4)
    MATS["light_front"] = mat("light_front", (0.85, 0.88, 0.9), 0.2, 0.05, emit=(1.0, 0.97, 0.9))
    MATS["light_rear"] = mat("light_rear", (0.5, 0.02, 0.02), 0.1, 0.1, emit=(1.0, 0.05, 0.02))
    MATS["light_amber"] = mat("light_amber", (0.9, 0.45, 0.05), 0.1, 0.1)
    MATS["interior"] = mat("interior", (0.03, 0.03, 0.03), 0.0, 0.8)
    MATS["seat"] = mat("seat", (0.08, 0.075, 0.07), 0.0, 0.7)
    MATS["plate"] = mat("plate", (0.92, 0.92, 0.9), 0.0, 0.4)
    MATS["tire"] = mat("tire", (0.025, 0.025, 0.025), 0.0, 0.85)
    MATS["rim"] = mat("rim", (0.75, 0.76, 0.78), 0.9, 0.25)
    MATS["disc"] = mat("disc", (0.2, 0.19, 0.185), 0.8, 0.5)
    MATS["caliper"] = mat("caliper", (0.6, 0.05, 0.03), 0.2, 0.35)


def obj_from_bm(bm, name):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    return o


def add_mats(o, names):
    for n in names:
        o.data.materials.append(MATS[n])
    return {n: i for i, n in enumerate(names)}


def apply_mod(o, typ, **kw):
    m = o.modifiers.new(typ.lower(), typ)
    for k, v in kw.items():
        setattr(m, k, v)
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.modifier_apply(modifier=m.name)


def body(car):
    """carrosserie : cage de sections (matières posées sur la cage, arêtes vives), lissée, passages de roues"""
    p = car.p
    L = p["L"]
    us = car.stations()
    bm = bmesh.new()
    rings = []
    for u in us:
        half = car.section(u)
        # anneau : 0 = bas au centre, 1..9 côté droit jusqu'au milieu du toit, 10..17 côté gauche en redescendant
        ring_pts = [half[0]] + half[1:] + [(-x, z) for x, z in reversed(half[1:-1])]
        y = -(0.5 - u) * L
        rings.append([bm.verts.new((x, y, z)) for x, z in ring_pts])
    n = len(rings[0])
    names = ["paint", "glass", "plastic"]
    crease = bm.edges.layers.float.get("crease_edge") or bm.edges.layers.float.new("crease_edge")
    for i, (a, b) in enumerate(zip(rings[:-1], rings[1:])):
        um = (us[i] + us[i + 1]) * 0.5
        in_cab = p["a1"] < um < p["c2"]
        ramp_f = um < p["a2"]
        ramp_r = um > p["c1"]
        for k in range(n):
            f = bm.faces.new((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]))
            col = k if k <= 8 else 17 - k          # colonne équivalente côté droit (0..8)
            m = 0
            if in_cab:
                if col in (5, 6):
                    side_ok = not (abs(um - p["b"]) < 0.018)
                    if ramp_r and um > p["c1"] + 0.35 * (p["c2"] - p["c1"]):
                        side_ok = False          # montant arrière large
                    if ramp_f and um < p["a1"] + 0.3 * (p["a2"] - p["a1"]):
                        side_ok = False
                    m = 1 if side_ok else 0
                elif col == 8 and (ramp_f or ramp_r):
                    m = 1                        # pare-brise / lunette
            if col <= 1:
                m = 2                            # bas de caisse en plastique
            f.material_index = m
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    # arêtes vives : ligne de caisse, bords des vitres, arête de toit, bas de caisse
    bm.edges.ensure_lookup_table()
    for e in bm.edges:
        mats_ = {f.material_index for f in e.link_faces}
        if len(mats_) > 1:
            e[crease] = 0.85
    for ring in rings:
        pass
    for k_line, val in ((5, 1.0), (12, 1.0), (4, 0.6), (13, 0.6), (7, 0.55), (10, 0.55), (2, 0.6), (15, 0.6)):
        for r0, r1 in zip(rings[:-1], rings[1:]):
            e = bm.edges.get((r0[k_line], r1[k_line]))
            if e:
                e[crease] = max(e[crease], val)
    for e in bm.edges:
        if e.is_boundary or (len(e.link_faces) == 2 and any(len(f.verts) > 4 for f in e.link_faces)):
            e[crease] = max(e[crease], 0.35)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = obj_from_bm(bm, "carrosserie")
    bm.free()
    for nm in names:
        o.data.materials.append(MATS[nm])   # (sans clear() : il remettrait toutes les faces à l'indice 0)
    apply_mod(o, "SUBSURF", levels=2, render_levels=2)
    # passages de roues (la découpe ne doit pas ajouter de matière vide)
    for u in (p["wf"], p["wr"]):
        y = -(0.5 - u) * L
        bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=p["r"] + 0.07, depth=p["W"] + 0.4,
                                            location=(0, y, p["r"] + 0.02), rotation=(0, math.pi / 2, 0))
        cyl = bpy.context.active_object
        cyl.data.materials.append(MATS["plastic"])
        bo = o.modifiers.new("arche", "BOOLEAN")
        bo.operation = "DIFFERENCE"
        bo.object = cyl
        bo.solver = "EXACT"
        bo.material_mode = "TRANSFER"
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.modifier_apply(modifier=bo.name)
        bpy.data.objects.remove(cyl, do_unlink=True)
    for u in (p["wf"], p["wr"]):
        y = -(0.5 - u) * L
        for sd in (-1, 1):
            bm3 = bmesh.new()
            R = p["r"] + 0.075
            segs = 28
            prev = None
            ring_prof = [(0.0, 0.0), (0.035, 0.012), (0.04, 0.045), (0.0, 0.06)]   # (épaisseur vers l'extérieur, rayon en plus)
            rows = []
            for i in range(segs + 1):
                a = math.pi * (0.04 + 0.92 * i / segs)
                row = []
                for (dx, dr) in ring_prof:
                    x = sd * (car.w(u) - 0.035 + dx)
                    row.append(bm3.verts.new((x, y + math.cos(a) * (R + dr), p["r"] + 0.02 + math.sin(a) * (R + dr))))
                rows.append(row)
            for r0, r1 in zip(rows[:-1], rows[1:]):
                for k in range(len(ring_prof) - 1):
                    q = (r0[k], r0[k + 1], r1[k + 1], r1[k])
                    bm3.faces.new(q if sd > 0 else tuple(reversed(q)))
            fl = obj_from_bm(bm3, "aile")
            bm3.free()
            fl.data.materials.append(MATS["paint"])
            bpy.context.view_layer.objects.active = fl
            bpy.ops.object.shade_smooth()
            fl.select_set(True)
            o.select_set(True)
            bpy.context.view_layer.objects.active = o
            bpy.ops.object.join()
            o = bpy.context.active_object
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.shade_smooth()
    return o


def lights(car):
    """phares, feux arrière, calandre : vraies pièces posées sur la carrosserie"""
    p = car.p
    L = p["L"]
    parts = []
    def Y(u):
        return -(0.5 - u) * L
    zh = car.zs(0.03) - 0.07
    tall = p["deck"] > 1.3 or p["c2"] > 0.95
    for s in (-1, 1):
        x = car.w(0.02) * 0.7
        # phare : boîtier sombre + verre + réflecteur chromé
        parts.append(box("phare_boitier", (s * x, Y(0.012) + 0.01, zh), (0.44, 0.16, 0.13), "grille", rot=(0.15, 0, s * 0.25), bevel=0.03))
        parts.append(box("phare", (s * x, Y(0.012) - 0.01, zh), (0.4, 0.15, 0.1), "light_front", rot=(0.15, 0, s * 0.25), bevel=0.03))
        parts.append(box("clignotant", (s * (x + 0.16), Y(0.02) - 0.005, zh - 0.08), (0.1, 0.1, 0.03), "light_amber", rot=(0.1, 0, s * 0.4), bevel=0.01))
        # feux arrière
        xr = car.w(0.98) * 0.72
        if tall:
            parts.append(box("feu", (s * xr, Y(0.995), p["deck"] - 0.35), (0.16, 0.08, 0.42), "light_rear", rot=(0, 0, -s * 0.2), bevel=0.02))
        else:
            parts.append(box("feu", (s * xr, Y(0.99) + 0.01, p["deck"] - 0.13), (0.46, 0.08, 0.11), "light_rear", rot=(-0.1, 0, -s * 0.22), bevel=0.02))
    # calandre + cadre chromé + écope basse
    gz = car.zb(0.0) + 0.32
    parts.append(box("calandre_cadre", (0, Y(0.0) + 0.02, gz), (car.w(0.0) * 0.95, 0.07, 0.2), "chrome", bevel=0.03))
    parts.append(box("calandre", (0, Y(0.0) + 0.0, gz), (car.w(0.0) * 0.88, 0.07, 0.16), "grille", bevel=0.02))
    parts.append(box("ecope", (0, Y(0.0) + 0.05, car.zb(0.0) + 0.1), (car.w(0.0) * 1.2, 0.08, 0.09), "grille", bevel=0.02))
    # pare-chocs : bandeaux en plastique grainé, catadioptres, diffuseur
    zr = car.zb(1.0)
    parts.append(box("pare_chocs_ar", (0, Y(1.0) - 0.02, zr + 0.13), (car.w(1.0) * 1.75, 0.1, 0.17), "plastic", bevel=0.03))
    parts.append(box("diffuseur", (0, Y(1.0) - 0.06, zr + 0.04), (car.w(1.0) * 1.2, 0.12, 0.07), "grille", bevel=0.015))
    for s_ in (-1, 1):
        parts.append(box("catadioptre", (s_ * car.w(1.0) * 0.72, Y(1.0) + 0.035, zr + 0.15), (0.12, 0.02, 0.035), "light_rear", bevel=0.005))
    zf = car.zb(0.0)
    parts.append(box("pare_chocs_av", (0, Y(0.0) + 0.02, zf + 0.12), (car.w(0.0) * 1.7, 0.1, 0.12), "plastic", bevel=0.03))
    for s_ in (-1, 1):
        parts.append(box("antibrouillard", (s_ * car.w(0.0) * 0.62, Y(0.0) - 0.035, zf + 0.12), (0.11, 0.02, 0.05), "light_front", bevel=0.01))
    return parts


def box(name, center, size, matname, rot=(0, 0, 0), bevel=0.01):
    bpy.ops.mesh.primitive_cube_add(size=1, location=center, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.scale = size
    bpy.ops.object.transform_apply(scale=True)
    if bevel > 0:
        apply_mod(o, "BEVEL", width=bevel, segments=3)
    o.data.materials.append(MATS[matname])
    bpy.ops.object.shade_smooth()
    return o


def details(car):
    p = car.p
    L = p["L"]
    parts = []
    def Y(u):
        return -(0.5 - u) * L
    # rétroviseurs
    for s in (-1, 1):
        u = p["a1"] + 0.035
        x = car.w(u) + 0.07
        z = car.zs(u) + 0.12
        parts.append(box("retro", (s * x, Y(u), z), (0.16, 0.09, 0.11), "paint", bevel=0.025))
        parts.append(box("retro_verre", (s * (x + 0.01), Y(u) + 0.046, z), (0.12, 0.005, 0.08), "chrome", bevel=0.0))
        parts.append(box("retro_bras", (s * (x - 0.07), Y(u) + 0.02, z - 0.04), (0.08, 0.04, 0.03), "plastic", bevel=0.008))
    # poignées de portes
    for s in (-1, 1):
        for u in (p["a2"] + 0.04, p["b"] + 0.07) if p["L"] > 4.2 else (p["a2"] + 0.07,):
            parts.append(box("poignee", (s * (car.w(u) + 0.008), Y(u), car.zs(u) - 0.08), (0.025, 0.16, 0.03), "chrome", bevel=0.008))
    # essuie-glaces
    for k in (-1, 1):
        u = p["a1"] + 0.012
        parts.append(box("essuie", (k * 0.25, Y(u) + 0.03, car.zt(u) + 0.012), (0.55, 0.015, 0.012), "plastic",
                         rot=(0, 0, k * 0.12), bevel=0.0))
    # plaques
    parts.append(box("plaque_av", (0, Y(0.0) - 0.01, car.zb(0) + 0.2), (0.52, 0.02, 0.12), "plate", bevel=0.005))
    parts.append(box("plaque_ar", (0, Y(1.0) + 0.01, p["deck"] - 0.32), (0.52, 0.02, 0.12), "plate", bevel=0.005))
    # échappement
    bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=0.035, depth=0.25, location=(0.45, Y(1.0) - 0.02, p["c"] + 0.06),
                                        rotation=(math.pi / 2, 0, 0))
    ex = bpy.context.active_object
    ex.data.materials.append(MATS["chrome"])
    parts.append(ex)
    bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=0.027, depth=0.252, location=(0.45, Y(1.0) - 0.02, p["c"] + 0.06),
                                        rotation=(math.pi / 2, 0, 0))
    suie = bpy.context.active_object       # intérieur noirci : la sortie se lit comme un tube, pas comme un disque
    suie.data.materials.append(MATS["interior"])
    parts.append(suie)
    # habitacle : plancher, sièges, planche de bord, volant (vus à travers les vitres)
    wi = p["W"] * 0.5 * p["tw"] * 0.95
    parts.append(box("plancher", (0, Y((p["a1"] + p["c2"]) / 2), p["c"] + 0.25), (wi * 2, (p["c2"] - p["a1"]) * L * 0.9, 0.05), "interior", bevel=0))
    parts.append(box("planche", (0, Y(p["a1"] + 0.03), p["belt"] - 0.02), (wi * 2, 0.35, 0.2), "interior", bevel=0.04))
    rows = [p["a2"] + 0.07, p["b"] + 0.1] if p["c1"] - p["a2"] > 0.2 else [p["a2"] + 0.08]
    z_seat = p["c"] + 0.28 + (p["H"] - p["c"]) * 0.1
    z_head = p["H"] - 0.2
    for r_u in rows:
        for s in (-1, 1):
            sx = s * wi * 0.5
            parts.append(box("assise", (sx, Y(r_u), z_seat), (0.5, 0.5, 0.12), "seat", bevel=0.05))
            hb = z_head - 0.1 - z_seat
            parts.append(box("dossier", (sx, Y(r_u) + 0.25, z_seat + hb * 0.5), (0.5, 0.12, hb), "seat", rot=(-0.2, 0, 0), bevel=0.05))
            parts.append(box("appui", (sx, Y(r_u) + 0.25 + hb * 0.12, z_head), (0.26, 0.09, 0.16), "seat", rot=(-0.2, 0, 0), bevel=0.04))
    bpy.ops.mesh.primitive_torus_add(major_radius=0.18, minor_radius=0.018, location=(-wi * 0.5, Y(p["a1"] + 0.075), p["belt"] + 0.05),
                                     rotation=(math.radians(65), 0, 0))
    vol = bpy.context.active_object
    vol.data.materials.append(MATS["interior"])
    parts.append(vol)
    return parts


def wheel(r, width):
    """roue : pneu à sculptures, jante 5 branches, disque, étrier ; axe = X, centre à l'origine"""
    parts = []
    # pneu : profil tourné avec sculptures
    bm = bmesh.new()
    N = 96
    prof = []
    rim_r = r * 0.66
    for k in range(13):
        t = k / 12
        ang = t * math.pi
        x = -width / 2 + width * t
        rr = rim_r + (r - rim_r) * (math.sin(ang) ** 0.35)
        prof.append((x, rr))
    rings = []
    for i in range(N):
        a = i / N * math.tau
        ring = []
        for k, (x, rr) in enumerate(prof):
            tread = 0.0
            if 3 <= k <= 9:
                block = (math.sin(a * 32 + (0.6 if k % 2 else 0)) > 0.1)
                groove = k in (4, 8)
                tread = 0.0 if (groove or not block) else 0.009
                if groove:
                    tread = -0.004
            ring.append(bm.verts.new((x, math.cos(a) * (rr + tread), math.sin(a) * (rr + tread))))
        rings.append(ring)
    for i in range(N):
        a, b = rings[i], rings[(i + 1) % N]
        for k in range(len(prof) - 1):
            bm.faces.new((a[k], a[k + 1], b[k + 1], b[k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    tire = obj_from_bm(bm, "pneu")
    bm.free()
    tire.data.materials.append(MATS["tire"])
    bpy.context.view_layer.objects.active = tire
    bpy.ops.object.shade_smooth()
    parts.append(tire)
    # jante : cuvette + 5 branches + moyeu
    bpy.ops.mesh.primitive_cylinder_add(vertices=64, radius=rim_r, depth=width * 0.82, location=(0, 0, 0), rotation=(0, math.pi / 2, 0),
                                        end_fill_type="NOTHING")
    barrel = bpy.context.active_object
    apply_mod(barrel, "SOLIDIFY", thickness=0.012)
    barrel.data.materials.append(MATS["rim"])
    parts.append(barrel)
    face_x = width * 0.36
    for s_ in range(10):
        a = (s_ // 2) / 5 * math.tau + (0.13 if s_ % 2 else -0.13)
        bpy.ops.mesh.primitive_cube_add(size=1, location=(face_x, 0, 0))
        sp = bpy.context.active_object
        sp.scale = (0.03, 0.026, rim_r * 0.8)
        bpy.ops.object.transform_apply(scale=True)
        # branche radiale, légèrement inclinée vers le moyeu (jante concave)
        bm2 = bmesh.new()
        bm2.from_mesh(sp.data)
        for v in bm2.verts:
            t = v.co.z / (rim_r * 0.8) + 0.5          # 0 au moyeu, 1 à la jante
            v.co.z = rim_r * (0.2 + 0.78 * t)
            v.co.y *= lerp(1.3, 0.8, t)
            v.co.x += -0.03 * t
        bm2.to_mesh(sp.data)
        bm2.free()
        sp.rotation_euler = (a - math.pi / 2, 0, 0)
        bpy.ops.object.transform_apply(rotation=True)
        apply_mod(sp, "BEVEL", width=0.006, segments=2)
        sp.data.materials.append(MATS["rim"])
        parts.append(sp)
    bpy.ops.mesh.primitive_torus_add(major_radius=rim_r - 0.008, minor_radius=0.014, major_segments=64, minor_segments=8,
                                     location=(face_x - 0.03, 0, 0), rotation=(0, math.pi / 2, 0))
    lip = bpy.context.active_object
    lip.data.materials.append(MATS["rim"])
    parts.append(lip)
    bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=rim_r * 0.22, depth=0.06, location=(face_x, 0, 0), rotation=(0, math.pi / 2, 0))
    hub = bpy.context.active_object
    apply_mod(hub, "BEVEL", width=0.01, segments=2)
    hub.data.materials.append(MATS["rim"])
    parts.append(hub)
    for s in range(5):
        a = s / 5 * math.tau + 0.6
        bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=0.011, depth=0.03, location=(face_x + 0.03, math.cos(a) * rim_r * 0.13, math.sin(a) * rim_r * 0.13),
                                            rotation=(0, math.pi / 2, 0))
        nut = bpy.context.active_object
        nut.data.materials.append(MATS["chrome"])
        parts.append(nut)
    # disque et étrier (derrière les branches)
    bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=rim_r * 0.82, depth=0.025, location=(-0.02, 0, 0), rotation=(0, math.pi / 2, 0))
    disc = bpy.context.active_object
    disc.data.materials.append(MATS["disc"])
    parts.append(disc)
    cal = box("etrier", (-0.0, -rim_r * 0.25, rim_r * 0.62), (0.07, 0.2, 0.09), "caliper", rot=(-0.4, 0, 0), bevel=0.015)
    parts.append(cal)
    for o in parts:
        o.select_set(True)
    bpy.context.view_layer.objects.active = tire
    bpy.ops.object.join()
    w = bpy.context.active_object
    w.name = "roue"
    return w


def export(objs, path):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_apply=True,
                              export_yup=True, export_materials="EXPORT", export_animations=False)


for name, prm in TYPES.items():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats()
    car = Car(prm)
    b = body(car)
    parts = details(car) + lights(car)
    for o in parts:
        o.select_set(True)
    b.select_set(True)
    bpy.context.view_layer.objects.active = b
    bpy.ops.object.join()
    b = bpy.context.active_object
    b.name = name
    export([b], os.path.join(OUT, "car_%s.glb" % name))
    print("VOITURE", name, len(b.data.polygons), "faces")
    w = wheel(prm["r"], 0.2 + prm["r"] * 0.2)
    export([w], os.path.join(OUT, "wheel_%s.glb" % name))
    print("  roue", len(w.data.polygons), "faces")
