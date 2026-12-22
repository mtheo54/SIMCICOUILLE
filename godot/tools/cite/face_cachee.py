# La face cachée de la Lune, l'arène de Monsieur Lune : dents de pierre qui sortent du sol, pieux rouillés à chaîne brisée,
# et ceux qui l'ont regardé trop longtemps, restés debout, en pierre.
#   blender -b --factory-startup --python tools/cite/face_cachee.py -- assets/cite/robots
# Un seul fichier (face_cachee.glb), un objet par décor, pied à z = 0, face vers -Y (Godot +Z).
import sys, os, math, random
import bpy
from mathutils import Vector as V, noise
OUT = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.read_factory_settings(use_empty=True)
R = random.Random(5)


def mat(n):
    return bpy.data.materials.get(n) or bpy.data.materials.new(n)


def objet(nom, vs, fs, m):
    me = bpy.data.meshes.new(nom)
    me.from_pydata([tuple(v) for v in vs], [], fs)
    o = bpy.data.objects.new(nom, me)
    bpy.context.collection.objects.link(o)
    me.materials.append(mat(m))
    return o


def boule(vs, fs, c, r, e=(1, 1, 1), nu=14, nv=9):
    b = len(vs)
    c = V(c)
    for j in range(nv + 1):
        a = math.pi * j / nv
        for i in range(nu):
            t = math.tau * i / nu
            vs.append(c + V((math.sin(a) * math.cos(t) * r * e[0], math.sin(a) * math.sin(t) * r * e[1], math.cos(a) * r * e[2])))
    for j in range(nv):
        for i in range(nu):
            fs.append((b + j * nu + i, b + (j + 1) * nu + i, b + (j + 1) * nu + (i + 1) % nu, b + j * nu + (i + 1) % nu))


def os_(vs, fs, a, b, ra, rb, n=12):
    """membre effilé : des boules enfilées, la refonte en voxels les soude"""
    a, b = V(a), V(b)
    k = max(3, int((b - a).length / (min(ra, rb) * 0.5)))
    for i in range(k + 1):
        u = i / k
        boule(vs, fs, a.lerp(b, u), ra + (rb - ra) * u, nu=10, nv=6)


def fondre(o, taille, faces, deforme):
    m = o.modifiers.new("v", "REMESH")
    m.mode = "VOXEL"
    m.voxel_size = taille
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
    o.modifiers.clear()
    ma = o.data.materials[0]
    o.data = me
    me.materials.clear()
    me.materials.append(ma)
    no = [v.normal.copy() for v in me.vertices]
    for v, n in zip(me.vertices, no):
        v.co += deforme(v.co.copy(), n)
    d = o.modifiers.new("d", "DECIMATE")
    d.ratio = min(1.0, faces / max(len(me.polygons) * 2, 1))
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
    o.modifiers.clear()
    o.data = me
    for p in me.polygons:
        p.use_smooth = True
    print("FACE", o.name, len(me.polygons))


def g(x, s):
    return math.exp(-(x / s) ** 2)


# ---------------------------------------------------------------- dents de pierre (abris) : 2,6 m de rayon, 9 à 12 m de haut
def dent(nom, h, r, courbe, casse, s):
    vs, fs = [], []
    n, m = 40, 34
    L = []
    for j in range(m + 1):
        u = j / m
        z = -1.2 + (h + 1.2) * u
        w = r * (1.12 - 0.12 * u) * (1.0 - u ** 2.6 * (0.55 if casse else 0.93)) * (1.0 + 0.16 * g(u - 0.12, 0.09))     # collet renflé
        l = []
        for i in range(n):
            a = math.tau * i / n
            q = V((math.cos(a) * w * 1.15, math.sin(a) * w * 0.8, z))
            q.y += courbe * u * u * h * 0.2
            q.x += courbe * 0.4 * u * h * 0.12
            st = abs(noise.noise(V((math.cos(a) * 3.5 + s, math.sin(a) * 3.5, u * 0.8))))
            q += V((math.cos(a), math.sin(a), 0)) * (-0.32 * (1 - min(1, st * 6)) * (0.4 + 0.6 * u) + 0.35 * noise.fractal(q * 0.5 + V((s, 0, 0)), 1.0, 2.0, 4))
            if casse and u > 0.8:
                q.z += 1.4 * noise.noise(V((math.cos(a) * 1.6, math.sin(a) * 1.6, s))) * (u - 0.8) * 5
            l.append(q)
        L.append(l)
    for l in L:
        vs += l
    for j in range(m):
        for i in range(n):
            fs.append((j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i))
    b = len(vs)
    vs.append(sum(L[-1], V()) / n - V((0, 0, 0.5 if casse else -0.1)))
    for i in range(n):
        fs.append((m * n + i, m * n + (i + 1) % n, b))
    o = objet(nom, vs, fs, "pierre_lune")
    for p in o.data.polygons:
        p.use_smooth = True


dent("dent1", 10.5, 2.5, 0.5, False, 1.0)
dent("dent2", 8.2, 2.7, -0.6, True, 5.0)
dent("dent3", 12.5, 2.3, 0.9, False, 9.0)


# ---------------------------------------------------------------- statues : trop longues, trop maigres, la bouche grande ouverte
def statue(nom, tete, bras, jambes, buste, penche):
    vs, fs = [], []
    ba, th = V((0, 0.02, buste - 0.62)), V((0, 0.02 + penche, buste))
    os_(vs, fs, ba, th, 0.105, 0.135)
    boule(vs, fs, ba, 0.14, (1.1, 0.8, 0.9))
    boule(vs, fs, th - V((0, 0, 0.06)), 0.18, (1.15, 0.75, 1.0))
    for s, (co, ma) in zip((-1, 1), bras):
        ep = th + V((s * 0.2, 0, 0.02))
        os_(vs, fs, ep, V(co), 0.058, 0.042)
        os_(vs, fs, V(co), V(ma), 0.042, 0.03)
        d = (V(ma) - V(co)).normalized()
        for k in range(4):
            os_(vs, fs, V(ma), V(ma) + (d + V(((k - 1.5) * 0.22, R.uniform(-0.2, 0.2), 0))).normalized() * R.uniform(0.17, 0.24), 0.02, 0.013)
    for s, (ge, pi) in zip((-1, 1), jambes):
        os_(vs, fs, ba + V((s * 0.09, 0, 0)), V(ge), 0.085, 0.058)
        os_(vs, fs, V(ge), V(pi), 0.056, 0.04)
        os_(vs, fs, V(pi), V(pi) + V((0, -0.17, -0.02)), 0.042, 0.032)
    c = th + V(tete[0])
    os_(vs, fs, th, c, 0.052, 0.05)
    f = V(tete[1]).normalized()                     # où regarde le visage
    x = V((1, 0, 0))
    h = x.cross(f).normalized() * -1
    if h.z < 0 and abs(f.z) < 0.9:
        h = -h
    boule(vs, fs, c, 0.15, (0.82, 0.95, 1.1), 24, 16)
    boule(vs, fs, c + f * 0.03 - h * 0.1, 0.105, (0.85, 1, 1.25), 20, 12)       # la mâchoire décrochée
    boule(vs, fs, V((0, 0, 0.02)), 0.36, (1.2, 1.1, 0.2))                    # le pied est pris dans la roche
    o = objet(nom, vs, fs, "pierre_lune")

    def f_(p, n):
        d = n * (0.014 * noise.fractal(p * 7, 1.0, 2.0, 4) - 0.012 * g(noise.noise(p * 5 + V((3, 0, 0))), 0.05))
        q = p - c
        a, b, e = q.dot(x), q.dot(h), q.dot(f)
        if e > 0.0 and q.length < 0.3:
            for s in (-1, 1):
                d -= f * 0.085 * g(math.hypot(a - s * 0.056, b - 0.028), 0.032)
            d -= f * 0.13 * g(a / 0.75, 0.05) * g((b + 0.135) / 1.6, 0.052)
        return d
    fondre(o, 0.017, 6500, f_)


D = V((0, -1, 0))
statue("statue1", ((0, 0.05, 0.3), (0, -0.7, 0.72)), (((-0.31, 0.05, 1.42), (-0.29, -0.02, 1.0)), ((0.31, 0.04, 1.42), (0.33, -0.06, 1.0))), (((-0.11, -0.03, 0.62), (-0.12, 0.05, 0.06)), ((0.12, -0.05, 0.62), (0.13, 0.0, 0.06))), 1.78, 0.02)
statue("statue2", ((0, -0.06, 0.28), (0, -1, 0.15)), (((-0.36, -0.28, 1.62), (-0.09, -0.24, 2.0)), ((0.35, -0.26, 1.6), (0.1, -0.25, 1.98))), (((-0.13, -0.2, 0.6), (-0.13, 0.12, 0.06)), ((0.12, -0.12, 0.6), (0.14, 0.2, 0.06))), 1.7, -0.12)
statue("statue3", ((0, 0.06, 0.28), (0, -0.55, 0.85)), (((-0.4, -0.3, 1.4), (-0.3, -0.62, 1.85)), ((0.36, -0.22, 1.5), (0.22, -0.5, 2.0))), (((-0.14, -0.3, 0.12), (-0.16, 0.25, 0.08)), ((0.14, -0.05, 0.55), (0.15, -0.12, 0.06))), 1.12, 0.0)


# ---------------------------------------------------------------- pieu planté de travers, sa chaîne pend, cassée
def pieu():
    vs, fs = [], []
    n = 10
    ax = V((0.32, 0.1, 1.0)).normalized()
    u = ax.cross(V((0, 1, 0))).normalized()
    w = ax.cross(u)
    prof = [(-1.5, 0.3), (0, 0.32), (4.0, 0.36), (6.6, 0.4), (6.6, 0.85), (6.95, 0.95), (7.25, 0.8), (7.3, 0.0)]
    for z, r in prof:
        for i in range(n):
            a = math.tau * i / n
            q = ax * z + (u * math.cos(a) + w * math.sin(a)) * max(r, 0.01)
            vs.append(q + V((noise.noise(q * 0.9), noise.noise(q * 0.9 + V((7, 0, 0))), 0)) * 0.14)
    for j in range(len(prof) - 1):
        for i in range(n):
            fs.append((j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i))
    c = ax * 6.1 + V((0.45, 0, -0.2))
    for k in range(11):
        b = len(vs)
        q0 = c + V((0.05 * math.sin(k * 0.9), 0.04 * k * 0.3, -0.44 * k))
        t = V((1, 0, 0)) if k % 2 else V((0, 1, 0))
        for i in range(14):
            a = math.tau * i / 14
            e = t * math.cos(a) * 0.19 + V((0, 0, 1)) * math.sin(a) * 0.31
            nn = e.normalized()
            bn = t.cross(V((0, 0, 1)))
            for j in range(6):
                f = math.tau * j / 6
                vs.append(q0 + e + (nn * math.cos(f) + bn * math.sin(f)) * 0.065)
        for i in range(14):
            for j in range(6):
                fs.append((b + i * 6 + j, b + i * 6 + (j + 1) % 6, b + (i + 1) % 14 * 6 + (j + 1) % 6, b + (i + 1) % 14 * 6 + j))
    o = objet("pieu", vs, fs, "rouille")
    for p in o.data.polygons:
        p.use_smooth = True


pieu()
import bmesh
for o in bpy.data.objects:
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(o.data)
    bm.free()
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "face_cachee.glb"), export_format="GLB", export_materials="EXPORT", export_apply=True, export_yup=True, export_tangents=False, export_animations=False)
