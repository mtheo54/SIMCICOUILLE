# Fabrique les douze armes légendaires de Simcicouille (docs/BOSS.md) dans Blender, sans interface :
#   blender -b --factory-startup --python make_weapons.py -- <dossier de sortie>
# Tout est construit par géométrie : profils tournés (manches, canons), lofts de sections (lames, fers),
# balayages de sections le long de courbes (branches d'arc, griffes, dents du trident, bandes de cuir),
# plaques extrudées puis biseautées (crosses, haches, plaques d'armure).
# Les noms de matières (acier, or, cuir, cristal, lueur_*…) sont repris côté Godot (scripts/world/armory.gd).
# Repère Blender : Z vers le haut. Les armes longues sont debout (manche en bas), les autres à plat.

import bpy, bmesh, sys, os, math
from mathutils import Vector, Matrix, Quaternion

OUT = sys.argv[sys.argv.index("--") + 1:][0]
os.makedirs(OUT, exist_ok=True)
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
            b.inputs["Emission Strength"].default_value = 4.0
        M[k] = m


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
                          (r + thick * 0.4, z + thick * 0.8), (r - thick * 0.3, z + thick)], mat, n=n, at=at, axis=axis)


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


# ----------------------------------------------------------------------------- armes
def arc_spores():
    """arc recourbé en bois vivant : branches balayées, poignée gainée, champignons lumineux, corde"""
    H = 1.55
    def limb(sign):
        path = []
        for i in range(31):
            t = i / 30
            z = 0.09 + t * (H / 2 - 0.09)
            x = -0.05 - 0.13 * math.sin(t * math.pi * 0.8) + 0.11 * sm(0.75, 1.0, t)   # recourbé au bout
            path.append(V((x, 0, sign * z)))
        return path
    tips = []
    for sg in (1, -1):
        p = limb(sg)
        tips.append(p[-1])
        sweep("branche", p, [(-1, -0.6), (1, -0.6), (1.1, 0.6), (-1.1, 0.6)], "bois_sombre",
              scale=lambda t: (lerp(0.012, 0.005, t), lerp(0.024, 0.009, t)), up=V((0, 1, 0)), subsurf=1)
        # nervures d'écorce
        for k in range(3):
            pp = [V((q.x - 0.008, (k - 1) * 0.008, q.z)) for q in p[2:-6]]
            sweep("nervure", pp, round_sec(5, 0.0025), "bois")
        # champignons lumineux le long de la branche
        for j, t in enumerate((0.25, 0.45, 0.62, 0.8)):
            q = p[int(t * 30)]
            side = 1 if j % 2 else -1
            c = V((q.x - 0.016, side * 0.014, q.z))
            revolve("pied", [(0.003, 0), (0.0035, 0.012), (0.002, 0.02)], "os", n=10, at=c, axis="X")
            cap = V((c.x - 0.02, c.y, c.z))
            sphere("chapeau", cap, 0.011 + 0.004 * (j % 2), "lueur_spore", sx=0.55, sy=1.0, sz=1.0, n=14)
            sphere("dessous", cap + V((0.004, 0, 0)), 0.01, "champignon", sx=0.3, n=10)
    # poignée : renflement + cuir enroulé + repose-flèche
    revolve("poignee", [(0.001, -0.12), (0.016, -0.115), (0.02, -0.08), (0.021, 0.0), (0.02, 0.08), (0.016, 0.115), (0.001, 0.12)],
            "bois_sombre", n=24, at=V((-0.045, 0, 0)))
    wrap("gaine", -0.075, 0.07, 0.022, "cuir", turns=9)
    for o in PARTS[-1:]:
        o.location.x = -0.045
    boxm("repose", (-0.03, 0.0, 0.085), (0.03, 0.012, 0.01), "os")
    for z in (-0.09, 0.09):
        ring("bague", z, 0.019, 0.006, "bronze", at=V((-0.045, 0, 0)))
    # corde (deux brins) et encoches de bout
    a, b = tips
    for tip in tips:
        sphere("encoche", tip, 0.008, "os", n=10)
    sweep("corde", [a + V((0.004, 0, 0)), V((0.09, 0, 0)), b + V((0.004, 0, 0))], round_sec(6, 0.0016), "cuir_noir")
    # flèche encochée, pointe en os, empennage
    shaft = [V((0.09 - 0.72 * t, 0.006, 0.0)) for t in (0, 1)]
    sweep("fleche", shaft, round_sec(8, 0.0035), "bois")
    blade("pointe", 0, 0.05, lambda t: 0.009 * (1 - t) ** 0.8, lambda t: 0.0025 * (1 - t), "os")
    PARTS[-1].rotation_euler = (0, -math.pi / 2, 0)
    PARTS[-1].location = (0.09 - 0.72, 0.006, 0)
    for k in range(3):
        a_ = k / 3 * math.tau
        o = slab("plume", [(0, 0), (0.06, 0), (0.05, 0.016), (0.012, 0.014)], 0.0015, "lueur_spore", plane="XZ", bevel=0.0)
        o.rotation_euler = (a_, 0, 0)
        o.location = (0.035, 0.006, 0)
    return "vertical"


def fusil_prisme():
    """fusil à prisme : carcasse usinée, canon cannelé, lunette, prisme de cristal à la bouche, chargeur de cristal"""
    L = 1.05
    # carcasse (profil latéral, plan XZ ; X = longueur, l'avant vers +X)
    body = [(-0.42, 0.02), (-0.16, 0.06), (-0.1, 0.075), (0.22, 0.075), (0.26, 0.05), (0.26, 0.0), (0.12, -0.02),
            (0.05, -0.02), (0.0, -0.06), (-0.05, -0.06), (-0.08, -0.02), (-0.16, -0.015), (-0.42, -0.1), (-0.46, -0.1),
            (-0.46, 0.02)]
    slab("carcasse", body, 0.045, "acier_noir", bevel=0.006)
    # plaque de couche et joue en bois
    slab("crosse", [(-0.44, -0.09), (-0.2, -0.0), (-0.2, 0.05), (-0.44, 0.01)], 0.05, "bois", bevel=0.008)
    boxm("couche", (-0.465, 0, -0.04), (0.012, 0.05, 0.14), "cuir_noir", bevel=0.004)
    # poignée pistolet inclinée
    slab("poignee", [(-0.04, -0.02), (0.0, -0.02), (-0.035, -0.16), (-0.08, -0.16)], 0.038, "bois", bevel=0.008)
    for k in range(5):
        boxm("strie", (-0.045 - k * 0.008, 0, -0.06 - k * 0.02), (0.035, 0.041, 0.003), "bois_sombre", rot=(0, 0.25, 0), bevel=0)
    # pontet et détente
    sweep("pontet", [V((0.07, 0, -0.02)), V((0.06, 0, -0.07)), V((0.0, 0, -0.075)), V((-0.02, 0, -0.06))], round_sec(6, 0.005), "acier_noir")
    sweep("detente", [V((0.025, 0, -0.02)), V((0.03, 0, -0.045)), V((0.02, 0, -0.058))], round_sec(6, 0.004), "acier")
    # canon : tube cannelé + garde-main ajouré
    revolve("canon", [(0.0, 0.2), (0.014, 0.2), (0.014, 0.72), (0.016, 0.74), (0.016, 0.8), (0.012, 0.8), (0.0, 0.8)], "acier", n=24,
            at=V((0, 0, 0.035)), axis="X")
    for k in range(6):
        a = k / 6 * math.tau
        sweep("cannelure", [V((0.5, math.cos(a) * 0.0145, 0.035 + math.sin(a) * 0.0145)), V((0.7, math.cos(a) * 0.0145, 0.035 + math.sin(a) * 0.0145))],
              round_sec(5, 0.0025), "acier_noir")
    slab("garde_main", [(0.22, 0.07), (0.52, 0.065), (0.54, 0.0), (0.22, -0.01)], 0.05, "acier_noir", bevel=0.008)
    for k in range(6):
        boxm("event", (0.27 + k * 0.045, 0, 0.035), (0.025, 0.052, 0.012), "lueur_cyan", bevel=0.002)
    # lunette
    revolve("lunette", [(0.0, -0.08), (0.022, -0.08), (0.022, -0.06), (0.015, -0.04), (0.015, 0.08), (0.024, 0.11),
                        (0.024, 0.14), (0.0, 0.14)], "acier_noir", n=28, at=V((0.0, 0, 0.13)), axis="X")
    for xx in (-0.079, 0.139):
        revolve("lentille", [(0.0, xx), (0.018, xx), (0.0, xx + (0.004 if xx > 0 else -0.004))], "cristal", n=20, at=V((0, 0, 0.13)), axis="X")
    for xx in (-0.03, 0.06):
        boxm("collier", (xx, 0, 0.1), (0.02, 0.03, 0.04), "acier_noir")
    # prisme à la bouche : prisme triangulaire tenu par trois griffes
    tri = [(math.cos(i / 3 * math.tau + math.pi / 2) * 0.035, math.sin(i / 3 * math.tau + math.pi / 2) * 0.035) for i in range(3)]
    o = slab("prisme", tri, 0.09, "cristal", plane="YZ", bevel=0.003)
    o.location = (0.86, 0, 0.035)
    for k in range(3):
        a = k / 3 * math.tau + math.pi / 6
        sweep("griffe", [V((0.79, 0, 0.035)) + V((0, math.cos(a), math.sin(a))) * 0.016,
                         V((0.82, 0, 0.035)) + V((0, math.cos(a), math.sin(a))) * 0.032,
                         V((0.88, 0, 0.035)) + V((0, math.cos(a), math.sin(a))) * 0.03], round_sec(6, 0.003), "or")
    o = slab("coeur", [(math.cos(i / 3 * math.tau + math.pi / 2) * 0.012, math.sin(i / 3 * math.tau + math.pi / 2) * 0.012) for i in range(3)],
             0.07, "lueur_cyan", plane="YZ", bevel=0.0)
    o.location = (0.86, 0, 0.035)
    # chargeur de cristal
    slab("chargeur", [(0.08, -0.02), (0.13, -0.02), (0.15, -0.14), (0.1, -0.15)], 0.03, "cristal", bevel=0.004)
    slab("chargeur_lueur", [(0.095, -0.03), (0.12, -0.03), (0.135, -0.13), (0.11, -0.135)], 0.018, "lueur_cyan", bevel=0.0)
    return "horizontal"


def marteau_bascule():
    """marteau de guerre : manche tourné à bagues, tête massive cerclée de bronze, noyau de gravité violet"""
    revolve("manche", [(0.0, 0.0), (0.03, 0.0), (0.034, 0.02), (0.022, 0.05), (0.02, 0.1), (0.019, 0.6), (0.021, 0.85),
                       (0.024, 0.9), (0.0, 0.9)], "bois_sombre", n=24)
    revolve("pommeau", [(0.0, -0.05), (0.025, -0.05), (0.04, -0.025), (0.035, 0.0), (0.0, 0.0)], "bronze", n=24)
    wrap("gaine", 0.06, 0.34, 0.021, "cuir", turns=14)
    for z in (0.05, 0.35, 0.6):
        ring("bague", z, 0.02, 0.008, "bronze")
    # tête : bloc biseauté, faces de frappe octogonales
    zc = 0.97
    boxm("tete", (0, 0, zc), (0.13, 0.12, 0.15), "acier_noir", bevel=0.02)
    for s in (-1, 1):
        revolve("face", [(0.07, 0.0), (0.078, 0.02), (0.075, 0.075), (0.06, 0.1), (0.0, 0.1)], "acier", n=8, at=V((s * 0.065, 0, zc)), axis="X")
        PARTS[-1].scale.x = s
        for z in (zc - 0.07, zc + 0.07):
            boxm("cercle", (s * 0.1, 0, z), (0.03, 0.135, 0.018), "bronze", bevel=0.004)
    # noyau de gravité : anneau lumineux et runes gravées
    revolve("noyau", [(0.0, -0.065), (0.04, -0.065), (0.045, 0.0), (0.04, 0.065), (0.0, 0.065)], "lueur_violet", n=32, at=V((0, 0, zc)), axis="Y")
    for s in (-1, 1):
        revolve("cerclage", [(0.045, s * 0.062), (0.058, s * 0.062), (0.058, s * 0.07), (0.045, s * 0.07)], "or", n=32, at=V((0, 0, zc)), axis="Y")
    for k in range(4):
        boxm("rune", (0, 0, zc + 0.085), (0.02 + 0.01 * (k % 2), 0.004, 0.004), "lueur_violet",
             rot=(0, 0, k * math.pi / 4), bevel=0)
    # pointe supérieure
    revolve("pointe", [(0.0, zc + 0.075), (0.03, zc + 0.075), (0.02, zc + 0.12), (0.0, zc + 0.17)], "acier", n=4)
    return "vertical"


def griffes_sixgriffe():
    """gantelet à trois griffes recourbées : avant-bras en plaques, dos de main articulé, griffes balayées"""
    # avant-bras : tube ovale, plaques superposées
    for k in range(4):
        y0 = -0.32 + k * 0.07
        revolve("plaque", [(0.052 + k * 0.002, y0), (0.058 + k * 0.002, y0 + 0.01), (0.058 + k * 0.002, y0 + 0.07),
                           (0.05 + k * 0.002, y0 + 0.08)], "acier_noir" if k % 2 else "acier", n=28, axis="Y", cap0=False, cap1=False)
        PARTS[-1].scale = (1.0, 1.0, 0.8)
    revolve("manchette", [(0.049, -0.34), (0.05, -0.04), (0.047, 0.0)], "cuir", n=28, axis="Y")
    PARTS[-1].scale = (1.0, 1.0, 0.78)
    for k in range(3):
        boxm("sangle", (0, -0.29 + k * 0.1, 0.0), (0.12, 0.016, 0.098), "cuir_noir", bevel=0.003)
        boxm("boucle", (0.062, -0.29 + k * 0.1, 0.0), (0.008, 0.02, 0.026), "or", bevel=0.002)
    # dos de main
    slab("dos_main", [(-0.05, 0.0), (0.05, 0.0), (0.055, 0.09), (-0.055, 0.09)], 0.03, "acier", plane="XY", offset=0.03, bevel=0.008)
    for k in range(3):
        sphere("rivet", (-0.03 + k * 0.03, 0.02, 0.047), 0.006, "or", n=10)
    # griffes : sections lenticulaires qui s'affinent et se recourbent
    for k in range(3):
        x = (k - 1) * 0.038
        path = []
        for i in range(25):
            t = i / 24
            y = 0.07 + t * 0.28
            z = 0.03 - 0.06 * t * t
            path.append(V((x, y, z)))
        sweep("griffe", path, [(1, 0), (0.3, 0.25), (-1, 0.12), (-1.0, -0.12), (0.3, -0.25)], "acier",
              scale=lambda t: (lerp(0.017, 0.002, t ** 1.4), lerp(0.02, 0.002, t)), up=V((0, 0, 1)))
        sweep("fil", [p + V((0, 0, 0.0)) for p in path[3:22]], round_sec(4, 0.0015), "lueur_orange")
        revolve("charniere", [(0.0, -0.022), (0.012, -0.022), (0.012, 0.022), (0.0, 0.022)], "acier_noir", n=16, at=V((x, 0.075, 0.03)), axis="X")
    return "flat"


def trident_marees():
    """trident : hampe nacrée à bagues, trois dents à barbelures, couronne de corail et perle"""
    revolve("hampe", [(0.0, 0.0), (0.017, 0.0), (0.016, 1.45), (0.0, 1.45)], "bois_sombre", n=20)
    for k in range(7):
        sweep("spirale", [V((math.cos(t / 40 * math.tau * 3 + k) * 0.017, math.sin(t / 40 * math.tau * 3 + k) * 0.017, 0.3 + t * 0.012))
                          for t in range(41)], round_sec(5, 0.0025), "nacre")
    revolve("talon", [(0.0, -0.08), (0.01, -0.08), (0.02, -0.02), (0.02, 0.02), (0.0, 0.02)], "bronze", n=20)
    for z in (0.28, 0.8, 0.8 + 0.012 * 40 - 0.3 + 0.3):
        ring("bague", z, 0.017, 0.007, "bronze")
    # couronne
    z0 = 1.45
    revolve("collet", [(0.016, z0 - 0.04), (0.03, z0), (0.034, z0 + 0.04), (0.0, z0 + 0.06)], "bronze", n=20)
    sphere("perle", (0, 0.028, z0 + 0.0), 0.014, "nacre", n=16)
    sphere("perle", (0, -0.028, z0 + 0.0), 0.014, "lueur_cyan", n=16)
    # traverse et trois dents
    sweep("traverse", [V((-0.11, 0, z0 + 0.1)), V((-0.06, 0, z0 + 0.055)), V((0, 0, z0 + 0.045)), V((0.06, 0, z0 + 0.055)), V((0.11, 0, z0 + 0.1))],
          round_sec(8, 0.012), "bronze", subsurf=1)
    for x in (-0.11, 0.0, 0.11):
        h = 0.34 if x == 0 else 0.27
        base = z0 + (0.05 if x == 0 else 0.1)
        blade("dent", base, h, lambda t: 0.013 * (1 - t) ** 0.7 + 0.001, lambda t: 0.009 * (1 - t) ** 0.6 + 0.0008, "bronze", x=x, edge=0.4)
        # barbelures
        for s in ((-1, 1) if x == 0 else ((1,) if x < 0 else (-1,))):
            pts = [(x + s * 0.008, base + h * 0.62), (x + s * 0.045, base + h * 0.55), (x + s * 0.01, base + h * 0.72)]
            slab("barbe", pts, 0.008, "bronze", bevel=0.002)
    # algues / filins de corail
    for k in range(5):
        a = k / 5 * math.tau
        path = [V((math.cos(a) * 0.03, math.sin(a) * 0.03, z0 - 0.02 - t * 0.03)) + V((math.cos(a + t) * t * 0.04, math.sin(a + t) * t * 0.04, 0)) for t in
                [i / 8 for i in range(9)]]
        sweep("corail", path, round_sec(6, 0.004), "lueur_cyan" if k % 2 else "cuivre", scale=lambda t: (1 - t * 0.8, 1 - t * 0.8))
    return "vertical"


def hache_blizzard():
    """hache double à fer en croissant, éclats de glace, manche gainé"""
    revolve("manche", [(0.0, 0.0), (0.026, 0.0), (0.028, 0.02), (0.02, 0.05), (0.019, 0.7), (0.022, 0.82), (0.0, 0.83)], "bois", n=22)
    wrap("gaine", 0.05, 0.3, 0.02, "cuir_noir", turns=12)
    for z in (0.04, 0.31):
        ring("bague", z, 0.02, 0.008, "acier")
    zc = 0.72
    # fer : profil en croissant, épais au centre, tranchant fin (deux plaques : coeur + tranchant)
    for s in (-1, 1):
        pts = []
        for i in range(25):
            t = i / 24
            a = lerp(-1.0, 1.0, t)
            pts.append((s * (0.2 + 0.05 * math.cos(a * 1.2)), zc + a * 0.16))
        pts += [(s * 0.03, zc + 0.06), (s * 0.03, zc - 0.06)]
        if s < 0:
            pts = list(reversed(pts))
        slab("fer", pts, 0.014, "acier", bevel=0.004)
        inner = [(s * x * 0.8 + s * 0.006, z) for x, z in [(0.06, zc - 0.1), (0.2, zc - 0.13), (0.215, zc), (0.2, zc + 0.13), (0.06, zc + 0.1)]]
        if s < 0:
            inner = list(reversed(inner))
        slab("coeur", inner, 0.02, "acier_noir", bevel=0.003)
        # gravure lumineuse
        slab("givre", [(s * 0.1, zc - 0.045), (s * 0.15, zc), (s * 0.1, zc + 0.045), (s * 0.12, zc)], 0.021, "lueur_cyan", bevel=0.0)
    boxm("douille", (0, 0, zc), (0.06, 0.045, 0.16), "acier_noir", bevel=0.01)
    # éclats de glace au sommet et le long du fer
    import random
    rnd = random.Random(4)
    for k in range(9):
        a = rnd.uniform(-0.6, 0.6)
        h = rnd.uniform(0.06, 0.16)
        c = V((rnd.uniform(-0.03, 0.03), rnd.uniform(-0.015, 0.015), zc + 0.08))
        d = V((math.sin(a), rnd.uniform(-0.3, 0.3), math.cos(a))).normalized()
        sec = [(math.cos(i / 6 * math.tau) * 1.0, math.sin(i / 6 * math.tau) * 1.0) for i in range(6)]
        sweep("glace", [c, c + d * h * 0.5, c + d * h], sec, "glace", scale=lambda t, r_=rnd.uniform(0.008, 0.016): (r_ * (1 - t * 0.97), r_ * (1 - t * 0.97)))
    return "vertical"


def pistolet_miasme():
    """pistolet à gaz : carcasse en bronze, réservoir de verre plein de miasme vert, canon évasé, crosse en bois"""
    body = [(-0.08, 0.02), (0.16, 0.02), (0.17, -0.01), (0.02, -0.02), (-0.03, -0.03), (-0.08, -0.01)]
    slab("carcasse", body, 0.035, "bronze", bevel=0.005)
    slab("crosse", [(-0.07, -0.01), (-0.02, -0.025), (-0.05, -0.15), (-0.1, -0.15), (-0.105, -0.12)], 0.034, "bois_sombre", bevel=0.007)
    for k in range(4):
        boxm("plaquette", (-0.065 - k * 0.008, 0, -0.05 - k * 0.025), (0.03, 0.037, 0.004), "or", rot=(0, 0.4, 0), bevel=0.0)
    sweep("pontet", [V((0.05, 0, -0.02)), V((0.045, 0, -0.06)), V((0.0, 0, -0.065)), V((-0.02, 0, -0.04))], round_sec(6, 0.004), "bronze")
    sweep("detente", [V((0.015, 0, -0.02)), V((0.02, 0, -0.04)), V((0.01, 0, -0.05))], round_sec(6, 0.0035), "acier")
    # canon évasé (tromblon)
    revolve("canon", [(0.0, 0.1), (0.012, 0.1), (0.011, 0.24), (0.016, 0.27), (0.026, 0.3), (0.022, 0.3), (0.012, 0.26), (0.0, 0.26)],
            "cuivre", n=24, at=V((0, 0, 0.005)), axis="X")
    for xx in (0.13, 0.2):
        ring("bague", xx, 0.012, 0.005, "or", axis="X", at=V((0, 0, 0.005)))
    # réservoir de gaz au-dessus : verre + gaz lumineux + cerclages
    revolve("reservoir", [(0.0, -0.02), (0.022, -0.02), (0.024, 0.0), (0.024, 0.09), (0.022, 0.11), (0.0, 0.11)], "gaz", n=24,
            at=V((0, 0, 0.055)), axis="X")
    revolve("miasme", [(0.0, -0.01), (0.017, -0.01), (0.018, 0.09), (0.0, 0.1)], "lueur_vert", n=16, at=V((0, 0, 0.055)), axis="X")
    for xx in (-0.022, 0.045, 0.112):
        ring("cerclage", xx, 0.024, 0.005, "bronze", axis="X", at=V((0, 0, 0.055)))
    boxm("support", (0.045, 0, 0.03), (0.08, 0.015, 0.02), "bronze", bevel=0.003)
    # tuyau du réservoir au canon
    sweep("tuyau", [V((0.11, 0, 0.055)), V((0.14, 0, 0.05)), V((0.15, 0, 0.025)), V((0.16, 0, 0.015))], round_sec(6, 0.005), "cuivre")
    # chien
    sweep("chien", [V((-0.06, 0, 0.02)), V((-0.07, 0, 0.045)), V((-0.085, 0, 0.05))], round_sec(6, 0.005), "acier")
    return "horizontal"


def epee_fournaise():
    """épée longue : lame à arête et gorge incandescente, garde en V, fusée filigranée, pommeau à gemme"""
    zb = 0.27
    blade("lame", zb, 0.85, lambda t: 0.028 * (1 - 0.25 * t) * (1 - sm(0.82, 1.0, t)) + 0.0006, lambda t: 0.006 * (1 - 0.4 * t) + 0.0004, "acier", edge=0.35)
    # gorge incandescente (un peu plus épaisse que la lame au centre)
    blade("gorge", zb + 0.02, 0.6, lambda t: 0.006 * (1 - t * 0.6), lambda t: 0.0066 * (1 - 0.4 * t * 0.7), "lueur_orange", edge=0.1)
    # coulées de chaleur près du talon
    for s in (-1, 1):
        slab("braise", [(s * 0.01, zb + 0.005), (s * 0.026, zb + 0.005), (s * 0.02, zb + 0.09)], 0.0105, "lueur_orange", bevel=0.0)
    # garde en V, recourbée
    for s in (-1, 1):
        path = [V((s * t * 0.13, 0, zb - 0.005 + 0.03 * t * t)) for t in [i / 12 for i in range(13)]]
        sweep("quillon", path, [(1, 0), (0, 1), (-1, 0), (0, -1)], "acier_noir", scale=lambda t: (lerp(0.015, 0.006, t), lerp(0.016, 0.007, t)), up=V((0, 1, 0)))
        sphere("bout", path[-1], 0.01, "or", n=12)
    boxm("ricasso", (0, 0, zb + 0.005), (0.07, 0.024, 0.03), "acier_noir", bevel=0.006)
    sphere("gemme_garde", (0, 0.012, zb + 0.005), 0.008, "lueur_orange", sy=0.5, n=12)
    sphere("gemme_garde", (0, -0.012, zb + 0.005), 0.008, "lueur_orange", sy=0.5, n=12)
    # fusée : cuir + filigrane doré
    revolve("fusee", [(0.0, 0.07), (0.014, 0.07), (0.016, 0.16), (0.014, 0.255), (0.0, 0.255)], "cuir_noir", n=20)
    for k in range(2):
        path = [V((math.cos(t / 60 * math.tau * 5 + k * math.pi) * 0.0165, math.sin(t / 60 * math.tau * 5 + k * math.pi) * 0.0165, 0.075 + t / 60 * 0.175))
                for t in range(61)]
        sweep("filigrane", path, round_sec(5, 0.0013), "or")
    # pommeau
    revolve("pommeau", [(0.0, 0.01), (0.012, 0.012), (0.026, 0.03), (0.028, 0.045), (0.018, 0.065), (0.012, 0.07), (0.0, 0.07)], "acier_noir", n=8)
    sphere("gemme", (0, 0.0, 0.04), 0.014, "lueur_orange", sy=1.15, n=14)
    return "vertical"


def lance_aurore():
    """lance : hampe claire à bagues d'or, fer en feuille avec nervure lumineuse, rubans de lumière"""
    revolve("hampe", [(0.0, 0.0), (0.016, 0.0), (0.015, 1.7), (0.0, 1.7)], "os", n=20)
    revolve("talon", [(0.0, -0.1), (0.008, -0.1), (0.018, 0.0), (0.0, 0.0)], "or", n=16)
    for z in (0.5, 0.9, 1.3):
        ring("bague", z, 0.015, 0.006, "or")
    wrap("gaine", 0.55, 0.85, 0.016, "tissu", turns=10)
    z0 = 1.7
    revolve("douille", [(0.015, z0 - 0.08), (0.02, z0 - 0.06), (0.022, z0), (0.012, z0 + 0.05)], "or", n=16)
    blade("fer", z0 + 0.02, 0.42, lambda t: 0.045 * math.sin(math.pi * (0.12 + 0.88 * t) ** 0.9) * (1 - t) ** 0.25 + 0.0008,
          lambda t: 0.008 * (1 - t * 0.85), "acier", edge=0.45)
    blade("nervure", z0 + 0.03, 0.36, lambda t: 0.004 * (1 - t), lambda t: 0.0086 * (1 - t * 0.85), "lueur_or", edge=0.0)
    # ailettes
    for s in (-1, 1):
        slab("ailette", [(s * 0.02, z0 - 0.02), (s * 0.07, z0 + 0.01), (s * 0.03, z0 + 0.03)], 0.006, "or", bevel=0.002)
    # rubans de lumière qui flottent
    for k, s in enumerate((-1, 1)):
        path = [V((s * (0.03 + t * 0.12), 0.01 * k, z0 - 0.06 - t * 0.35 + 0.03 * math.sin(t * 7))) for t in [i / 20 for i in range(21)]]
        sweep("ruban", path, [(-1, -0.1), (1, -0.1), (1, 0.1), (-1, 0.1)], "lueur_or", scale=lambda t: (0.012 * (1 - t * 0.7), 0.01), up=V((0, 1, 0)))
    return "vertical"


def canon_anciens():
    """canon des Anciens : fût de bronze à frettes, anneaux runiques, poignées, culasse sculptée, énergie au coeur"""
    prof = [(0.0, -0.1), (0.06, -0.1), (0.085, -0.06), (0.09, 0.0), (0.085, 0.08), (0.075, 0.1), (0.075, 0.5), (0.065, 0.55),
            (0.06, 0.7), (0.07, 0.72), (0.072, 0.78), (0.05, 0.78), (0.045, 0.75), (0.0, 0.75)]
    revolve("fut", prof, "bronze", n=36, axis="X")
    for xx in (0.12, 0.3, 0.48):
        ring("frette", xx, 0.077, 0.012, "pierre", axis="X")
        ring("rune", xx + 0.04, 0.076, 0.004, "lueur_cyan", axis="X")
    # âme lumineuse visible par la bouche et par des fentes
    revolve("ame", [(0.0, 0.0), (0.04, 0.0), (0.04, 0.76), (0.0, 0.76)], "lueur_cyan", n=20, axis="X")
    for k in range(4):
        a = k / 4 * math.tau + math.pi / 4
        boxm("fente", (0.38, math.cos(a) * 0.074, math.sin(a) * 0.074), (0.14, 0.012, 0.012), "lueur_cyan", rot=(a, 0, 0), bevel=0.0)
    # culasse : sphère sculptée + bouton
    sphere("culasse", (-0.12, 0, 0), 0.07, "bronze", n=20)
    sphere("bouton", (-0.2, 0, 0), 0.03, "pierre", n=14)
    # poignées et tourillons
    for s in (-1, 1):
        revolve("tourillon", [(0.0, 0.0), (0.025, 0.0), (0.025, 0.05), (0.032, 0.06), (0.032, 0.075), (0.0, 0.075)], "bronze", n=16,
                at=V((0.2, s * 0.075, 0)), axis="Y")
        PARTS[-1].scale.y = s
    sweep("anse", [V((0.15, 0, 0.08)), V((0.2, 0, 0.14)), V((0.3, 0, 0.14)), V((0.35, 0, 0.08))], round_sec(8, 0.011), "pierre")
    sweep("crosse", [V((-0.05, 0, -0.06)), V((-0.02, 0, -0.16)), V((0.03, 0, -0.2))], round_sec(8, 0.022), "pierre",
          scale=lambda t: (1.0, 1.2))
    # bouche dentelée
    for k in range(8):
        a = k / 8 * math.tau
        boxm("dent", (0.79, math.cos(a) * 0.065, math.sin(a) * 0.065), (0.03, 0.018, 0.012), "pierre", rot=(a, 0, 0), bevel=0.003)
    return "horizontal"


def gantelet_assemblage():
    """gantelet mécanique : plaques articulées, engrenages, pistons, phalanges à rivets"""
    revolve("avant_bras", [(0.0, -0.3), (0.052, -0.3), (0.058, -0.25), (0.056, -0.05), (0.05, 0.0), (0.0, 0.0)], "acier_noir", n=28, axis="Y")
    PARTS[-1].scale.z = 0.8
    for k in range(3):
        boxm("plaque", (0, -0.25 + k * 0.08, 0.04), (0.09, 0.07, 0.02), "cuivre", rot=(0.1, 0, 0), bevel=0.006)
        for s in (-1, 1):
            sphere("rivet", (s * 0.035, -0.25 + k * 0.08, 0.051), 0.005, "acier", n=8)
    # engrenages sur le côté
    gear("engrenage", (0.06, -0.16, 0.0), 0.035, 12, 0.008, 0.012, "or", axis="X")
    PARTS[-1].rotation_euler = (0, 0, math.pi / 2)
    gear("engrenage", (0.06, -0.1, 0.02), 0.022, 9, 0.006, 0.012, "cuivre", axis="X")
    PARTS[-1].rotation_euler = (0, 0, math.pi / 2)
    # pistons
    for s in (-1, 1):
        revolve("cylindre", [(0.0, -0.22), (0.011, -0.22), (0.011, -0.08), (0.0, -0.08)], "acier", n=12, at=V((s * 0.045, 0, -0.035)), axis="Y")
        revolve("tige", [(0.0, -0.08), (0.005, -0.08), (0.005, 0.0), (0.0, 0.0)], "acier", n=10, at=V((s * 0.045, 0, -0.035)), axis="Y")
    # main : paume + quatre doigts à trois phalanges + pouce
    boxm("paume", (0, 0.06, 0.0), (0.095, 0.1, 0.035), "acier_noir", bevel=0.01)
    boxm("dos", (0, 0.06, 0.022), (0.09, 0.09, 0.012), "cuivre", bevel=0.005)
    sphere("noyau", (0, 0.06, 0.03), 0.014, "lueur_orange", sz=0.5, n=14)
    for f in range(4):
        x = -0.035 + f * 0.0235
        y = 0.11
        z = 0.0
        a = 0.0
        for j, ln in enumerate((0.032, 0.024, 0.02)):
            a += 0.25
            dy, dz = math.cos(a) * ln, -math.sin(a) * ln
            boxm("phalange", (x, y + dy / 2, z + dz / 2), (0.018, ln * 0.95, 0.016), "acier" if j % 2 == 0 else "acier_noir", rot=(-a, 0, 0), bevel=0.004)
            revolve("articulation", [(0.0, -0.01), (0.007, -0.01), (0.007, 0.01), (0.0, 0.01)], "or", n=10, at=V((x, y, z)), axis="X")
            y += dy
            z += dz
    boxm("pouce", (-0.06, 0.06, -0.005), (0.02, 0.05, 0.018), "acier", rot=(0, 0, 0.6), bevel=0.004)
    return "flat"


def grimoire_vivant():
    """grimoire vivant : reliure de cuir clouté, coins de métal, fermoir, oeil sur la couverture, signets"""
    W, D, T = 0.22, 0.3, 0.075
    boxm("pages", (0.005, 0, 0), (W - 0.012, D - 0.014, T - 0.02), "papier", bevel=0.002)
    # tranches de pages (lignes)
    for k in range(6):
        boxm("tranche", (W / 2 - 0.006, 0, -T / 2 + 0.014 + k * 0.009), (0.002, D - 0.016, 0.001), "cuir", bevel=0)
    for s in (-1, 1):
        boxm("plat", (0, 0, s * (T / 2 - 0.004)), (W, D, 0.01), "cuir", bevel=0.004)
    revolve("dos", [(0.0, -D / 2), (T / 2, -D / 2), (T / 2 + 0.004, -D / 2 + 0.03), (T / 2 + 0.004, D / 2 - 0.03), (T / 2, D / 2), (0.0, D / 2)],
            "cuir", n=24, at=V((-W / 2, 0, 0)), axis="Y")
    PARTS[-1].scale.x = 0.35
    for k in range(4):
        ring("nerf", -D / 2 + 0.05 + k * 0.067, T / 2, 0.005, "cuir_noir", axis="Y", at=V((-W / 2, 0, 0)))
        PARTS[-1].scale.x = 0.38
    # coins
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1):
                slab("coin", [(0, 0), (0.035, 0), (0, 0.035)], 0.012, "or", plane="XY", bevel=0.002)
                o = PARTS[-1]
                o.scale = (-sx, -sy, 1)
                o.location = (sx * W / 2, sy * D / 2, sz * (T / 2 - 0.002))
    # fermoir
    boxm("fermoir", (W / 2 + 0.01, 0, 0), (0.025, 0.04, T + 0.006), "or", bevel=0.004)
    sphere("pierre_fermoir", (W / 2 + 0.023, 0, 0), 0.01, "lueur_violet", sx=0.5, n=12)
    # oeil vivant sur la couverture : paupières de cuir, globe, iris lumineux
    zc = T / 2 + 0.002
    sphere("globe", (0, 0, zc), 0.032, "os", sz=0.45, n=20)
    sphere("iris", (0, 0, zc + 0.012), 0.014, "lueur_violet", sz=0.35, n=16)
    sphere("pupille", (0, 0, zc + 0.016), 0.005, "cuir_noir", sx=0.45, sz=0.3, n=10)
    for s in (-1, 1):
        path = [V((lerp(-0.045, 0.045, t), s * 0.018 * math.sin(t * math.pi), zc + 0.008)) for t in [i / 14 for i in range(15)]]
        sweep("paupiere", path, round_sec(8, 1.0), "cuir_noir", scale=lambda t: (0.005 * math.sin(t * math.pi) + 0.002, 0.005 * math.sin(t * math.pi) + 0.002))
    # cabochons cloutés en cercle autour de l'oeil
    for k in range(10):
        a = k / 10 * math.tau
        sphere("clou", (math.cos(a) * 0.07, math.sin(a) * 0.07 * 1.3, T / 2 + 0.003), 0.005, "or", sz=0.5, n=8)
    # signets qui dépassent, comme des langues
    for k, x in enumerate((-0.03, 0.02)):
        path = [V((x, -D / 2 + 0.01 - t * 0.12, -0.01 - t * 0.03 - 0.03 * t * t)) for t in [i / 10 for i in range(11)]]
        sweep("signet", path, [(-1, -0.1), (1, -0.1), (1, 0.1), (-1, 0.1)], "tissu" if k == 0 else "lueur_violet", scale=lambda t: (0.008, 0.01),
              up=V((0, 0, 1)))
    return "flat"


WEAPONS = [arc_spores, fusil_prisme, marteau_bascule, griffes_sixgriffe, trident_marees, hache_blizzard, pistolet_miasme, epee_fournaise,
           lance_aurore, canon_anciens, gantelet_assemblage, grimoire_vivant]

poses = {}
for fn in WEAPONS:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats()
    PARTS.clear()
    pose = fn()
    bpy.ops.object.select_all(action="DESELECT")
    for o in PARTS:
        o.select_set(True)
    bpy.context.view_layer.objects.active = PARTS[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    # normales correctes après les miroirs (échelle négative)
    for o in PARTS:
        if o.matrix_world.determinant() < 0:
            pass
    bpy.ops.object.join()
    o = bpy.context.active_object
    o.name = fn.__name__
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(o.data)
    bm.free()
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, fn.__name__ + ".glb"), export_format="GLB", use_selection=True,
                              export_apply=True, export_yup=True, export_materials="EXPORT", export_animations=False)
    poses[fn.__name__] = pose
    print("ARME", fn.__name__, pose, len(o.data.polygons), "faces")
