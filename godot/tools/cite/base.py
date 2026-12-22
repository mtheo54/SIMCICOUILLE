# Outils communs des modèles réalistes de la ville du dessous (Blender sans interface).
# Une « Piece » accumule des faces par matière, avec des UV en mètres (les textures photo gardent leur vraie taille),
# et à part des boîtes de collision simples. Blender : X à droite, Y au fond, Z en haut ; la façade regarde -Y (Godot +Z).
import bpy, math, os, random
from mathutils import Vector, Matrix

R = random.Random(12)


class Piece:
    def __init__(s, nom):
        s.nom, s.v, s.f, s.uv, s.m, s.lisse = nom, [], [], [], [], []
        s.mats = []
        s.cv, s.cf = [], []
        s.norm = {}                       # numéro de face : normale imposée (feuillages)
        s.pile = [Matrix.Identity(4)]

    # -------------------------------------------------------------- repère courant
    def pousser(s, m):
        s.pile.append(s.pile[-1] @ m)

    def tirer(s):
        s.pile.pop()

    def _mat(s, m):
        if m not in s.mats:
            s.mats.append(m)
        return s.mats.index(m)

    # -------------------------------------------------------------- faces
    def poly(s, mat, pts, uv=None, lisse=False):
        """face vue de dehors dans le sens inverse des aiguilles d'une montre"""
        T = s.pile[-1]
        P = [Vector(p) for p in pts]
        if uv is None:
            n = (P[1] - P[0]).cross(P[2] - P[0])
            a = [abs(c) for c in n]
            if a[2] >= a[0] and a[2] >= a[1]:
                uv = [(p.x, p.y) for p in P]
            elif a[1] >= a[0]:
                uv = [(p.x * (1 if n.y < 0 else -1), p.z) for p in P]
            else:
                uv = [(p.y * (1 if n.x > 0 else -1), p.z) for p in P]
        i = len(s.v)
        s.v += [tuple(T @ p) for p in P]
        s.f.append(tuple(range(i, i + len(P))))
        s.uv += [tuple(q) for q in uv]
        s.m.append(s._mat(mat))
        s.lisse.append(lisse)

    def grille(s, mat, lignes, ferme=False, lisse=True, ech=1.0, uv=None):
        """nappe entre des lignes de points (sommets partagés : ombrage lisse)"""
        T = s.pile[-1]
        base = len(s.v)
        k = len(lignes[0])
        for l in lignes:
            s.v += [tuple(T @ Vector(p)) for p in l]
        long_ = [0.0]
        for a, b in zip(lignes, lignes[1:]):
            long_.append(long_[-1] + (Vector(a[0]) - Vector(b[0])).length)
        tour = [0.0]
        for a, b in zip(lignes[0], lignes[0][1:] + ([lignes[0][0]] if ferme else [])):
            tour.append(tour[-1] + (Vector(a) - Vector(b)).length)
        mi = [s._mat(m) for m in mat] if isinstance(mat, list) else None
        m0 = None if mi else s._mat(mat)
        for i in range(len(lignes) - 1):
            for j in range(k if ferme else k - 1):
                q = (j + 1) % k
                s.f.append((base + i * k + j, base + i * k + q, base + (i + 1) * k + q, base + (i + 1) * k + j))
                if uv:
                    s.uv += [uv(i, j), uv(i, j + 1), uv(i + 1, j + 1), uv(i + 1, j)]
                else:
                    s.uv += [(tour[j] * ech, long_[i] * ech), (tour[j + 1] * ech, long_[i] * ech), (tour[j + 1] * ech, long_[i + 1] * ech), (tour[j] * ech, long_[i + 1] * ech)]
                s.m.append(mi[i * k + j] if mi else m0)
                s.lisse.append(lisse)

    # -------------------------------------------------------------- volumes
    def boite(s, mat, c, t, sans="", dur=False, ch=0.0, haut=None):
        """boîte centrée ; sans : faces omises (d dessous, h dessus, a avant -Y, r arrière, g gauche, x droite) ; ch : chanfrein"""
        x, y, z = (q / 2 for q in t)
        X, Y, Z = c
        if dur:
            s.col(c, t)
        if ch <= 0.0:
            p = lambda i, j, k: (X + i * x, Y + j * y, Z + k * z)
            F = {"a": (p(-1, -1, -1), p(1, -1, -1), p(1, -1, 1), p(-1, -1, 1)), "r": (p(1, 1, -1), p(-1, 1, -1), p(-1, 1, 1), p(1, 1, 1)),
                "g": (p(-1, 1, -1), p(-1, -1, -1), p(-1, -1, 1), p(-1, 1, 1)), "x": (p(1, -1, -1), p(1, 1, -1), p(1, 1, 1), p(1, -1, 1)),
                "h": (p(-1, -1, 1), p(1, -1, 1), p(1, 1, 1), p(-1, 1, 1)), "d": (p(-1, 1, -1), p(1, 1, -1), p(1, -1, -1), p(-1, -1, -1))}
            for k, q in F.items():
                if k not in sans:
                    s.poly(haut if k == "h" and haut else mat, q)
            return
        ch = min(ch, x * 0.9, y * 0.9, z * 0.9)
        # contour chanfreiné, puis bords du dessus et du dessous
        def anneau(r, h):
            a, b = x - r, y - r
            return [(X - a, Y - y + (0 if r else 0), Z + h), (X + a, Y - y, Z + h), (X + x, Y - b, Z + h), (X + x, Y + b, Z + h), (X + a, Y + y, Z + h), (X - a, Y + y, Z + h), (X - x, Y + b, Z + h), (X - x, Y - b, Z + h)]
        def rentre(h):
            a, b = x - ch, y - ch
            return [(X - a, Y - b, Z + h), (X + a, Y - b, Z + h), (X + a, Y - b, Z + h), (X + a, Y + b, Z + h), (X + a, Y + b, Z + h), (X - a, Y + b, Z + h), (X - a, Y + b, Z + h), (X - a, Y - b, Z + h)]
        A, Bb, C, D = rentre(-z), anneau(ch, -z + ch), anneau(ch, z - ch), rentre(z)
        for l0, l1 in ((A, Bb), (Bb, C), (C, D)):
            for i in range(8):
                j = (i + 1) % 8
                q = [l0[i], l0[j], l1[j], l1[i]]
                r = []
                for p in q:
                    if not r or (Vector(p) - Vector(r[-1])).length > 1e-6:
                        r.append(p)
                if (Vector(r[0]) - Vector(r[-1])).length < 1e-6:
                    r.pop()
                if len(r) > 2:
                    s.poly(mat, r)
        s.poly(haut or mat, [D[0], D[1], D[3], D[5]])
        if "d" not in sans:
            s.poly(mat, [A[5], A[3], A[1], A[0]])

    def cyl(s, mat, a, b, r, r2=None, n=12, bouts=True, bmat=None, dur=False):
        a, b = Vector(a), Vector(b)
        r2 = r if r2 is None else r2
        d = (b - a).normalized()
        u = d.orthogonal().normalized()
        w = d.cross(u)
        l0 = [tuple(a + (u * math.cos(t) + w * math.sin(t)) * r) for t in (k * math.tau / n for k in range(n))]
        l1 = [tuple(b + (u * math.cos(t) + w * math.sin(t)) * r2) for t in (k * math.tau / n for k in range(n))]
        s.grille(mat, [l0, l1], ferme=True)
        if bouts:
            if r2 > 0.001:
                s.poly(bmat or mat, l1)
            if r > 0.001:
                s.poly(bmat or mat, l0[::-1])
        if dur:
            c = (a + b) / 2
            e = [abs(b[i] - a[i]) + (max(r, r2) * 1.7 if abs(d[i]) < 0.8 else 0) for i in range(3)]
            s.col(tuple(c), e)

    def tuyau(s, mat, pts, r, n=8):
        """tube coudé : anneaux orientés selon la bissectrice"""
        P = [Vector(p) for p in pts]
        l = []
        ref = (P[1] - P[0]).orthogonal().normalized()
        for i, p in enumerate(P):
            d = ((P[i] - P[i - 1]).normalized() if i else Vector()) + ((P[i + 1] - P[i]).normalized() if i < len(P) - 1 else Vector())
            d.normalize()
            u = (ref - d * ref.dot(d)).normalized()
            w = d.cross(u)
            ref = u
            l.append([tuple(p + (u * math.cos(t) + w * math.sin(t)) * r) for t in (k * math.tau / n for k in range(n))])
        s.grille(mat, l, ferme=True)

    def sphere(s, mat, c, r, n=16, m=10, sz=1.0, t0=0.0, t1=math.pi):
        l = []
        for i in range(m + 1):
            t = t1 + (t0 - t1) * i / m
            l.append([(c[0] + r * math.sin(t) * math.cos(k * math.tau / n), c[1] + r * math.sin(t) * math.sin(k * math.tau / n), c[2] + r * math.cos(t) * sz) for k in range(n)])
        s.grille(mat, l, ferme=True)

    def extrusion(s, mat, contour, z0, z1, k=1.0, lisse=False, haut=None, dur=False, u0=0.0):
        """contour (sens inverse des aiguilles d'une montre, vu de dessus) monté de z0 à z1 ; k : échelle en haut"""
        n = len(contour)
        u = u0
        for i in range(n):
            a, b = contour[i], contour[(i + 1) % n]
            L = math.hypot(b[0] - a[0], b[1] - a[1])
            s.poly(mat, [(a[0], a[1], z0), (b[0], b[1], z0), (b[0] * k, b[1] * k, z1), (a[0] * k, a[1] * k, z1)], [(u, z0), (u + L, z0), (u + L, z1), (u, z1)], lisse)
            u += L
        if haut:
            s.poly(haut, [(x * k, y * k, z1) for x, y in contour])
        if dur:
            xs, ys = [p[0] for p in contour], [p[1] for p in contour]
            s.col(((min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2, (z0 + z1) / 2), (max(xs) - min(xs), max(ys) - min(ys), z1 - z0))

    def col(s, c, t):
        T = s.pile[-1]
        i = len(s.cv)
        for dz in (-1, 1):
            for dx, dy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                s.cv.append(tuple(T @ Vector((c[0] + dx * t[0] / 2, c[1] + dy * t[1] / 2, c[2] + dz * t[2] / 2))))
        s.cf += [tuple(i + k for k in f) for f in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7))]

    def col_poly(s, pts):
        T = s.pile[-1]
        i = len(s.cv)
        s.cv += [tuple(T @ Vector(p)) for p in pts]
        s.cf.append(tuple(range(i, i + len(pts))))

    # -------------------------------------------------------------- sortie
    def objet(s):
        me = bpy.data.meshes.new(s.nom)
        me.from_pydata(s.v, [], s.f)
        for m in s.mats:
            me.materials.append(bpy.data.materials.get(m) or bpy.data.materials.new(m))
        me.polygons.foreach_set("material_index", s.m)
        me.polygons.foreach_set("use_smooth", s.lisse)
        c = me.uv_layers.new(name="UVMap")
        c.data.foreach_set("uv", [q for p in s.uv for q in p])
        me.update()
        if s.norm:
            n = [s.norm.get(i, (0, 0, 0)) for i, f in enumerate(s.f) for _ in f]
            me.normals_split_custom_set(n)
        o = bpy.data.objects.new(s.nom, me)
        bpy.context.collection.objects.link(o)
        r = [o]
        if s.cf:
            mc = bpy.data.meshes.new("col")
            mc.from_pydata(s.cv, [], s.cf)
            oc = bpy.data.objects.new("col", mc)
            bpy.context.collection.objects.link(oc)
            r.append(oc)
        return r


def vider():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def exporter(chemin):
    bpy.ops.export_scene.gltf(filepath=chemin, export_format="GLB", export_materials="EXPORT", export_apply=True, export_yup=True, export_tangents=False, export_animations=False)
