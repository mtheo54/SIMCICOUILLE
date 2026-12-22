# Outils communs aux scripts Blender de l'arsenal (bâtons, flingues, armures, monstres, personnages) :
# matières, profils tournés, lofts, balayages de sections le long de courbes, plaques extrudées,
# sphères bosselées, export .glb et rendus de présentation (Cycles, sur le processeur).
# Repris de make_weapons.py (mêmes noms de matières, mêmes conventions : Z vers le haut).

import bpy, bmesh, os, math, random
from mathutils import Vector, Matrix, Quaternion, noise

V = Vector


def lerp(a, b, t):
    return a + (b - a) * t


def sm(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a))) if a != b else (1.0 if x >= a else 0.0)
    return t * t * (3 - 2 * t)


# ----------------------------------------------------------------------------- matières
MAT_DEF = {
    "acier": ((0.74, 0.75, 0.77), 1.0, 0.22),
    "acier_noir": ((0.08, 0.085, 0.09), 1.0, 0.32),
    "or": ((1.0, 0.74, 0.32), 1.0, 0.2),
    "bronze": ((0.6, 0.38, 0.2), 1.0, 0.35),
    "cuivre": ((0.85, 0.45, 0.3), 1.0, 0.3),
    "cuir": ((0.2, 0.1, 0.05), 0.0, 0.62),
    "cuir_noir": ((0.04, 0.035, 0.03), 0.0, 0.55),
    "bois": ((0.32, 0.17, 0.08), 0.0, 0.5),
    "bois_sombre": ((0.12, 0.07, 0.04), 0.0, 0.55),
    "os": ((0.86, 0.8, 0.66), 0.0, 0.45),
    "pierre": ((0.3, 0.29, 0.27), 0.0, 0.8),
    "nacre": ((0.92, 0.9, 0.95), 0.3, 0.15),
    "papier": ((0.88, 0.82, 0.68), 0.0, 0.8),
    "tissu": ((0.45, 0.05, 0.06), 0.0, 0.85),
    "cristal": ((0.75, 0.92, 1.0), 0.0, 0.03),
    "glace": ((0.72, 0.9, 1.0), 0.0, 0.08),
    "gaz": ((0.45, 0.95, 0.25), 0.0, 0.05),
    "lueur_cyan": ((0.2, 0.95, 1.0), 0.0, 0.3),
    "lueur_orange": ((1.0, 0.42, 0.05), 0.0, 0.3),
    "lueur_violet": ((0.65, 0.25, 1.0), 0.0, 0.3),
    "lueur_vert": ((0.45, 1.0, 0.2), 0.0, 0.3),
    "lueur_or": ((1.0, 0.82, 0.35), 0.0, 0.3),
    "lueur_spore": ((0.3, 1.0, 0.75), 0.0, 0.4),
    "champignon": ((0.55, 0.35, 0.6), 0.0, 0.5),
}
M = {}


def mats():
    M.clear()
    for k, (c, met, r) in MAT_DEF.items():
        m = bpy.data.materials.new(k)
        m.use_nodes = True
        b = m.node_tree.nodes.get("Principled BSDF")
        b.inputs["Base Color"].default_value = (*c, 1)
        b.inputs["Metallic"].default_value = met
        b.inputs["Roughness"].default_value = r
        if k.startswith("lueur"):
            b.inputs["Emission Color"].default_value = (*c, 1)
            b.inputs["Emission Strength"].default_value = 2.2
        M[k] = m



MAT_DEF.update({
    "acier_bleu": ((0.32, 0.38, 0.48), 1.0, 0.3),
    "argent": ((0.9, 0.9, 0.93), 1.0, 0.12),
    "bois_clair": ((0.62, 0.46, 0.3), 0.0, 0.5),
    "bois_noueux": ((0.11, 0.065, 0.035), 0.0, 0.75),
    "tissu_bleu": ((0.08, 0.14, 0.38), 0.0, 0.85),
    "tissu_gris": ((0.26, 0.26, 0.28), 0.0, 0.9),
    "tissu_blanc": ((0.86, 0.84, 0.8), 0.0, 0.85),
    "tissu_rouge": ((0.45, 0.05, 0.06), 0.0, 0.85),
    "tissu_vert": ((0.1, 0.28, 0.14), 0.0, 0.85),
    "cuir_brun": ((0.3, 0.17, 0.08), 0.0, 0.6),
    "polymere": ((0.07, 0.075, 0.08), 0.0, 0.45),
    "roche": ((0.16, 0.15, 0.135), 0.0, 0.92),
    "mousse": ((0.18, 0.32, 0.1), 0.0, 0.95),
    "chitine": ((0.05, 0.04, 0.06), 0.2, 0.3),
    "fourrure": ((0.075, 0.05, 0.04), 0.0, 0.95),
    "corne": ((0.75, 0.68, 0.55), 0.0, 0.4),
    "peau": ((0.78, 0.55, 0.42), 0.0, 0.55),
    "slime": ((0.3, 0.95, 0.35), 0.0, 0.05),
    "lueur_rouge": ((1.0, 0.12, 0.08), 0.0, 0.3),
    "lueur_bleu": ((0.25, 0.5, 1.0), 0.0, 0.3),
    "lueur_blanc": ((0.95, 0.97, 1.0), 0.0, 0.3),
})
TRANSPARENTS = {"cristal": 0.92, "glace": 0.85, "slime": 0.8}


# ----------------------------------------------------------------------------- géométrie
PARTS = []


def new_obj(name, bm, mat, smooth=True, bevel=0.0, subsurf=0):
    me = bpy.data.meshes.new(name)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    o.data.materials.append(M[mat])
    bpy.context.view_layer.objects.active = o
    if bevel > 0:
        md = o.modifiers.new("b", "BEVEL")
        md.width = bevel
        md.segments = 2
        md.limit_method = "ANGLE"
        md.angle_limit = math.radians(35)
    if subsurf:
        md = o.modifiers.new("s", "SUBSURF")
        md.levels = subsurf
    for md in list(o.modifiers):
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        bpy.ops.object.modifier_apply(modifier=md.name)
    for p in o.data.polygons:
        p.use_smooth = smooth
    if smooth:
        try:
            o.data.set_sharp_from_angle(angle=math.radians(40))
        except Exception:
            pass
    PARTS.append(o)
    return o


def loft(name, rings, mat, cap0=True, cap1=True, closed=True, **kw):
    """rings : liste d'anneaux de points (même nombre de points)"""
    bm = bmesh.new()
    vr = [[bm.verts.new(p) for p in r] for r in rings]
    n = len(rings[0])
    for a, b in zip(vr[:-1], vr[1:]):
        for k in range(n if closed else n - 1):
            k2 = (k + 1) % n
            try:
                bm.faces.new((a[k], a[k2], b[k2], b[k]))
            except ValueError:
                pass
    if closed:
        for ring, cap in ((vr[0], cap0), (vr[-1], cap1)):
            if cap:
                c = sum((v.co for v in ring), V()) / n
                cv = bm.verts.new(c)
                for k in range(n):
                    try:
                        bm.faces.new((ring[k], ring[(k + 1) % n], cv))
                    except ValueError:
                        pass
    return new_obj(name, bm, mat, **kw)


def circle(r, n, z=0.0, rx=None):
    rx = r if rx is None else rx
    return [V((math.cos(i / n * math.tau) * rx, math.sin(i / n * math.tau) * r, z)) for i in range(n)]


def revolve(name, prof, mat, n=40, at=V((0, 0, 0)), axis="Z", **kw):
    """profil [(rayon, hauteur)] tourné autour de l'axe"""
    rings = []
    for r, h in prof:
        ring = circle(max(r, 1e-4), n)
        if axis == "Z":
            ring = [at + V((p.x, p.y, h)) for p in ring]
        elif axis == "Y":
            ring = [at + V((p.x, h, p.y)) for p in ring]
        else:
            ring = [at + V((h, p.x, p.y)) for p in ring]
        rings.append(ring)
    return loft(name, rings, mat, **kw)


def frames(path, up=V((0, 0, 1))):
    n = len(path)
    T = []
    for i in range(n):
        d = path[min(i + 1, n - 1)] - path[max(i - 1, 0)]
        T.append(d.normalized())
    N0 = up - up.dot(T[0]) * T[0]
    if N0.length < 1e-4:
        N0 = V((1, 0, 0)) - T[0].x * T[0]
    N = [N0.normalized()]
    for i in range(1, n):
        q = T[i - 1].rotation_difference(T[i])
        Ni = q @ N[-1]
        Ni = (Ni - Ni.dot(T[i]) * T[i]).normalized()
        N.append(Ni)
    B = [T[i].cross(N[i]) for i in range(n)]
    return T, N, B


def sweep(name, path, section, mat, scale=lambda t: (1.0, 1.0), up=V((0, 0, 1)), **kw):
    """section : points 2D (u le long de N, v le long de B) ; scale(t) -> (su, sv)"""
    T, N, B = frames(path, up)
    rings = []
    n = len(path)
    for i, p in enumerate(path):
        t = i / (n - 1)
        su, sv = scale(t)
        rings.append([p + N[i] * (u * su) + B[i] * (v * sv) for u, v in section])
    return loft(name, rings, mat, **kw)


def round_sec(n=10, r=1.0):
    return [(math.cos(i / n * math.tau) * r, math.sin(i / n * math.tau) * r) for i in range(n)]


def slab(name, pts, thick, mat, plane="XZ", offset=0.0, bevel=0.004, **kw):
    """polygone 2D extrudé ; plane XZ : épaisseur selon Y"""
    bm = bmesh.new()
    def P(a, b, d):
        if plane == "XZ":
            return V((a, d, b))
        if plane == "XY":
            return V((a, b, d))
        return V((d, a, b))  # YZ
    f0 = [bm.verts.new(P(a, b, offset - thick / 2)) for a, b in pts]
    f1 = [bm.verts.new(P(a, b, offset + thick / 2)) for a, b in pts]
    bm.faces.new(f0)
    bm.faces.new(list(reversed(f1)))
    n = len(pts)
    for k in range(n):
        k2 = (k + 1) % n
        bm.faces.new((f0[k], f1[k], f1[k2], f0[k2]))
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
    return new_obj(name, bm, mat, smooth=False, bevel=bevel, **kw)


def boxm(name, c, s, mat, rot=(0, 0, 0), bevel=0.004):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = V((v.co.x * s[0], v.co.y * s[1], v.co.z * s[2]))
    R = Matrix.Rotation(rot[2], 4, "Z") @ Matrix.Rotation(rot[1], 4, "Y") @ Matrix.Rotation(rot[0], 4, "X")
    for v in bm.verts:
        v.co = (R @ v.co) + V(c)
    return new_obj(name, bm, mat, smooth=False, bevel=bevel)


def sphere(name, c, r, mat, sx=1.0, sy=1.0, sz=1.0, n=16):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=n, v_segments=max(6, n // 2), radius=r)
    for v in bm.verts:
        v.co = V((v.co.x * sx, v.co.y * sy, v.co.z * sz)) + V(c)
    return new_obj(name, bm, mat)


def wrap(name, z0, z1, r, mat, turns=8, axis_pts=None, band=0.006):
    """bande de cuir enroulée en hélice autour d'un manche (axe Z)"""
    path = []
    steps = int(turns * 24)
    for i in range(steps + 1):
        t = i / steps
        a = t * turns * math.tau
        path.append(V((math.cos(a) * r, math.sin(a) * r, lerp(z0, z1, t))))
    sec = [(-band * 0.4, -band * 1.6), (band * 0.4, -band * 1.6), (band * 0.4, band * 1.6), (-band * 0.4, band * 1.6)]
    # N doit pointer vers l'extérieur : on oriente avec le rayon
    T, N, B = frames(path, V((0, 0, 1)))
    rings = []
    for i, p in enumerate(path):
        rad = V((p.x, p.y, 0)).normalized()
        tan = T[i]
        side = tan.cross(rad).normalized()
        rings.append([p + rad * u + side * v for u, v in sec])
    return loft(name, rings, mat)


def ring(name, z, r, thick, mat, n=40, at=V((0, 0, 0)), axis="Z"):
    return revolve(name, [(r - thick * 0.3, z - thick), (r + thick * 0.4, z - thick * 0.8), (r + thick * 0.5, z),
                          (r + thick * 0.4, z + thick * 0.8), (r - thick * 0.3, z + thick), (r - thick * 0.5, z), (r - thick * 0.3, z - thick)],
                   mat, n=n, at=at, axis=axis, cap0=False, cap1=False)


def gear(name, c, r, teeth, depth, thick, mat, axis="Y"):
    pts = []
    for i in range(teeth * 4):
        a = i / (teeth * 4) * math.tau
        rr = r + (depth if (i % 4) in (1, 2) else 0.0)
        pts.append((math.cos(a) * rr, math.sin(a) * rr))
    o = slab(name, pts, thick, mat, plane="XZ" if axis == "Y" else "XY", bevel=0.0015)
    o.location = c
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.ops.object.transform_apply(location=True)
    return o


def tip_section(w, t, edge=0.25):
    """section de lame en losange à tranchants fins : (largeur, épaisseur)"""
    return [(w, 0), (w * (1 - edge), t * 0.55), (0, t), (-w * (1 - edge), t * 0.55), (-w, 0), (-w * (1 - edge), -t * 0.55),
            (0, -t), (w * (1 - edge), -t * 0.55)]


def blade(name, z0, length, width_fn, thick_fn, mat, y=0.0, x=0.0, edge=0.25, steps=40, plane="XZ"):
    rings = []
    for i in range(steps + 1):
        t = i / steps
        w, th = max(width_fn(t), 1e-4), max(thick_fn(t), 1e-4)
        sec = tip_section(w, th, edge)
        z = z0 + length * t
        if plane == "XZ":   # lame dans le plan XZ, épaisseur selon Y
            rings.append([V((x + u, y + v, z)) for u, v in sec])
        else:               # lame dans le plan YZ, épaisseur selon X
            rings.append([V((x + v, y + u, z)) for u, v in sec])
    return loft(name, rings, mat)




# ----------------------------------------------------------------------------- ajouts arsenal

def mats_arsenal():
    """matières + transparence (cristal, glace, slime) ; à appeler après chaque remise à zéro de la scène"""
    mats()
    for k, tr in TRANSPARENTS.items():
        b = M[k].node_tree.nodes.get("Principled BSDF")
        b.inputs["Transmission Weight"].default_value = tr
        b.inputs["IOR"].default_value = 1.45
        if k == "slime":
            b.inputs["Emission Color"].default_value = (0.2, 0.9, 0.3, 1)
            b.inputs["Emission Strength"].default_value = 0.6
        if k == "cristal":
            b.inputs["Emission Color"].default_value = (0.6, 0.85, 1.0, 1)
            b.inputs["Emission Strength"].default_value = 0.8


def bosse(name, c, r, mat, rugosite=0.25, echelle=2.2, sx=1.0, sy=1.0, sz=1.0, graine=0.0, subdiv=3):
    """sphère déformée par du bruit : rochers, os, chair"""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=1.0)
    off = V((graine * 13.1, graine * 7.7, graine * 3.3))
    for v in bm.verts:
        n = noise.noise(v.co * echelle + off)
        n2 = noise.noise(v.co * echelle * 2.7 + off * 1.3) * 0.4
        k = 1.0 + (n + n2) * rugosite
        v.co = V((v.co.x * sx, v.co.y * sy, v.co.z * sz)) * r * k + V(c)
    return new_obj(name, bm, mat, smooth=True)


def cristal(name, c, r, h, mat="cristal", faces=6, rot=0.0):
    """cristal taillé : bipyramide hexagonale allongée"""
    rings = [[V(c) + V((0, 0, -h * 0.5))] * faces]
    for z, k in ((-h * 0.22, 1.0), (h * 0.22, 1.0)):
        rings.append([V(c) + V((math.cos(i / faces * math.tau + rot) * r * k, math.sin(i / faces * math.tau + rot) * r * k, z)) for i in range(faces)])
    rings.append([V(c) + V((0, 0, h * 0.5))] * faces)
    bm = bmesh.new()
    vr = []
    for ring in rings:
        vr.append([bm.verts.new(p) for p in ring])
    for a, b in zip(vr[:-1], vr[1:]):
        for k in range(faces):
            k2 = (k + 1) % faces
            try:
                bm.faces.new((a[k], a[k2], b[k2], b[k]))
            except ValueError:
                pass
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    return new_obj(name, bm, mat, smooth=False)


def courbe(p0, p1, p2, n=24, bruit=0.0, graine=0.0):
    """courbe de Bézier quadratique (liste de points), éventuellement tordue par du bruit"""
    pts = []
    for i in range(n + 1):
        t = i / n
        p = (1 - t) ** 2 * V(p0) + 2 * (1 - t) * t * V(p1) + t * t * V(p2)
        if bruit > 0:
            p += V((noise.noise(V((t * 3.1, graine, 0.3))), noise.noise(V((graine, t * 3.1, 1.7))), 0)) * bruit
        pts.append(p)
    return pts


def joindre(nom):
    """rassemble toutes les pièces en un seul objet"""
    bpy.ops.object.select_all(action="DESELECT")
    for o in PARTS:
        o.select_set(True)
    bpy.context.view_layer.objects.active = PARTS[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.object.join()
    o = bpy.context.active_object
    o.name = nom
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(o.data)
    bm.free()
    PARTS.clear()
    return o


def exporter(objets, chemin):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objets:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=chemin, export_format="GLB", use_selection=True, export_apply=True, export_yup=True,
                              export_materials="EXPORT", export_animations=False)


def studio(taille=(900, 900), echantillons=48):
    """éclairage trois points, sol sombre, fond dégradé ; rendu Cycles sur le processeur, débruité"""
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = echantillons
    sc.cycles.use_denoising = True
    try:
        sc.cycles.denoiser = "OPENIMAGEDENOISE"
    except Exception:
        pass
    sc.render.resolution_x, sc.render.resolution_y = taille
    sc.render.film_transparent = False
    sc.view_settings.view_transform = "AgX"
    sc.view_settings.look = "AgX - Medium High Contrast"
    w = bpy.data.worlds.new("monde")
    sc.world = w
    w.use_nodes = True
    bg = w.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (0.035, 0.04, 0.06, 1)
    bg.inputs["Strength"].default_value = 1.0
    def lampe(nom, loc, energie, taille_, couleur):
        d = bpy.data.lights.new(nom, "AREA")
        d.energy = energie
        d.size = taille_
        d.color = couleur
        o = bpy.data.objects.new(nom, d)
        bpy.context.collection.objects.link(o)
        o.location = loc
        dirn = (V((0, 0, 0.8)) - V(loc)).normalized()
        o.rotation_euler = dirn.to_track_quat("-Z", "Y").to_euler()
        return o
    lampe("cle", (3.0, -3.5, 4.0), 420, 2.5, (1.0, 0.92, 0.82))
    lampe("remplissage", (-4.0, -2.0, 2.0), 120, 3.0, (0.6, 0.7, 1.0))
    lampe("contre", (0.0, 4.0, 3.5), 380, 2.0, (0.8, 0.75, 1.0))
    me = bpy.data.meshes.new("sol")
    bm = bmesh.new()
    bmesh.ops.create_circle(bm, cap_ends=True, radius=12, segments=48)
    bm.to_mesh(me)
    bm.free()
    sol = bpy.data.objects.new("sol", me)
    bpy.context.collection.objects.link(sol)
    ms = bpy.data.materials.new("sol")
    ms.use_nodes = True
    b = ms.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (0.02, 0.022, 0.03, 1)
    b.inputs["Roughness"].default_value = 0.6
    sol.data.materials.append(ms)
    return sol


def camera(cible, distance, hauteur, angle_deg=-35.0, focale=50):
    cam = bpy.data.cameras.new("cam")
    cam.lens = focale
    o = bpy.data.objects.new("cam", cam)
    bpy.context.collection.objects.link(o)
    a = math.radians(angle_deg)
    o.location = V(cible) + V((math.sin(a) * distance, -math.cos(a) * distance, hauteur))
    o.rotation_euler = (V(cible) - o.location).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = o
    return o


def rendre(chemin):
    bpy.context.scene.render.filepath = chemin
    bpy.ops.render.render(write_still=True)


def boite_englobante(objets):
    mn = V((1e9, 1e9, 1e9))
    mx = V((-1e9, -1e9, -1e9))
    for o in objets:
        for c in o.bound_box:
            p = o.matrix_world @ V(c)
            mn = V((min(mn.x, p.x), min(mn.y, p.y), min(mn.z, p.z)))
            mx = V((max(mx.x, p.x), max(mx.y, p.y), max(mx.z, p.z)))
    return mn, mx
