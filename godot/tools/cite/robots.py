# Robots et boss robots : SEUL=a,b blender -b --factory-startup --python tools/cite/robots.py -- assets/cite/robots
# Chaque robot est en pièces : l'origine d'une pièce est son articulation, un membre pend vers le bas (le jeu calcule les pattes).
# L'avant regarde -Y (Godot +Z). Surfaces dures : coques lissées à joints creux sur une âme sombre, vérins, câbles, boulons.
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from base import *
OUT = sys.argv[sys.argv.index("--") + 1]
V = Vector


def sp(v, e):
    return math.copysign(abs(v) ** e, v)


class P(Piece):
    def __init__(s, nom, pivot=(0, 0, 0), ech=1.0):
        super().__init__(nom)
        s.pivot, s.ech = pivot, ech

    def sq(s, mat, c, r, e1=0.4, e2=0.4, u=(0, 360), v=(-90, 90), n=36, m=14, ep=0.05):
        """coque en superellipsoïde ; u : tour (0 = +X, 90 = +Y), v : bas → haut ; ep : épaisseur du bord"""
        plein = u[1] - u[0] >= 359.9
        def pt(a, b, k=1.0):
            ca, sa, cb, sb = math.cos(a), math.sin(a), math.cos(b), math.sin(b)
            return (c[0] + k * r[0] * sp(cb, e1) * sp(ca, e2), c[1] + k * r[1] * sp(cb, e1) * sp(sa, e2), c[2] + k * r[2] * sp(sb, e1))
        N = n if plein else n + 1
        A = [math.radians(u[0] + (u[1] - u[0]) * i / n) for i in range(N)]
        B = [math.radians(v[0] + (v[1] - v[0]) * j / m) for j in range(m + 1)]
        L = [[pt(a, b) for a in A] for b in B]
        if v[0] > -89.9:
            L.insert(0, [pt(a, B[0], 1 - ep) for a in A])
        if v[1] < 89.9:
            L.append([pt(a, B[-1], 1 - ep) for a in A])
        # UV en mètres, mesurées sur l'anneau du milieu (les pôles n'ont pas de tour)
        mi = L[len(L) // 2]
        tu, tv = [0.0], [0.0]
        for a, b in zip(mi, mi[1:] + mi[:1]):
            tu.append(tu[-1] + (V(a) - V(b)).length)
        for a, b in zip(L, L[1:]):
            tv.append(tv[-1] + (V(a[0]) - V(b[0])).length)
        s.grille(mat, L, ferme=plein, uv=lambda i, j: (tu[j] + c[0] * 3.1 + c[1], tv[i] + c[2] * 1.7))
        if not plein:
            for i, sens in ((0, 1), (-1, -1)):
                a = [pt(A[i], b) for b in B]
                q = [pt(A[i], b, 1 - ep) for b in B]
                s.grille(mat, [q, a] if sens > 0 else [a, q], lisse=False) if False else [s.poly(mat, [a[k], q[k], q[k + 1], a[k + 1]] if sens < 0 else [q[k], a[k], a[k + 1], q[k + 1]]) for k in range(m)]

    def marque(s, k, c, nrm, haut, w, mat="marquage", h=None):
        n, z = V(nrm).normalized(), V(haut).normalized()
        x = z.cross(n).normalized()
        z = n.cross(x)
        h = h or w
        c = V(c) + n * 0.004 * s.ech
        a, b = k % 4 / 4, 1 - k // 4 / 4
        s.poly(mat, [c - x * w / 2 - z * h / 2, c + x * w / 2 - z * h / 2, c + x * w / 2 + z * h / 2, c - x * w / 2 + z * h / 2],
               [(a, b - 0.25), (a + 0.25, b - 0.25), (a + 0.25, b), (a, b)])

    def axe(s, c, r, l, d=(1, 0, 0), mat="acier", b=6):
        """articulation : tambour sombre, flasques d'acier boulonnées"""
        c, d = V(c), V(d).normalized()
        s.cyl("noir", c - d * l / 2, c + d * l / 2, r * 0.92, n=24)
        u = d.orthogonal().normalized()
        w = d.cross(u)
        for k in (-1, 1):
            a = c + d * k * l * 0.5
            s.cyl(mat, a - d * k * l * 0.12, a + d * k * r * 0.1, r, r * 0.9, n=24)
            s.cyl("alu", a + d * k * r * 0.1, a + d * k * r * 0.2, r * 0.42, r * 0.36, n=16)
            for i in range(b):
                t = i * math.tau / b
                q = a + (u * math.cos(t) + w * math.sin(t)) * r * 0.68 + d * k * r * 0.09
                s.cyl("alu", q, q + d * k * r * 0.09, r * 0.09, n=6)

    def verin(s, a, b, r, u=0.55):
        a, b = V(a), V(b)
        m = a.lerp(b, u)
        d = (b - a).normalized()
        s.cyl("noir", a, m, r, n=14)
        s.cyl("acier", m - d * r * 0.6, m + d * r * 0.3, r * 1.18, n=14)
        s.cyl("alu", m, b, r * 0.52, n=12)
        for q in (a, b):
            s.sphere("acier", tuple(q), r * 0.95, 10, 6)

    def cable(s, pts, r, mat="noir", n=6):
        Q = [V(p) for p in pts]
        l = []
        for i in range(len(Q) - 1):
            a, b, c, d = Q[max(i - 1, 0)], Q[i], Q[i + 1], Q[min(i + 2, len(Q) - 1)]
            for k in range(5):
                t = k / 5
                l.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
        l.append(Q[-1])
        s.tuyau(mat, l, r, n)

    def ouies(s, c, w, h, n, d=(0, 1, 0), mat="acier", fond="noir"):
        """grille d'aération : fond noir et lamelles"""
        c = V(c)
        s.pousser(Matrix.Translation(c) @ V((0, 1, 0)).rotation_difference(V(d)).to_matrix().to_4x4())
        e = h / n
        s.boite(fond, (0, 0, 0), (w, e * 0.5, h))
        for k in range(n):
            z = -h / 2 + (k + 0.5) * e
            s.poly(mat, [(w / 2, e * 0.28, z - e * 0.3), (-w / 2, e * 0.28, z - e * 0.3), (-w / 2, e * 0.75, z + e * 0.2), (w / 2, e * 0.75, z + e * 0.2)])
            s.poly(mat, [(w / 2, e * 0.75, z + e * 0.2), (-w / 2, e * 0.75, z + e * 0.2), (-w / 2, e * 0.28, z + e * 0.42), (w / 2, e * 0.28, z + e * 0.42)])
        s.tirer()

    def os(s, L, l, e, mat="acier", trous=3):
        """bras de levier : deux flasques ajourées reliées par des entretoises"""
        for k in (-1, 1):
            s.boite(mat, (k * l * 0.5, 0, -L / 2), (e, l * 1.1, L), ch=e * 0.3)
        for i in range(trous):
            z = -L * (i + 0.7) / (trous + 0.4)
            s.cyl("alu", (-l * 0.55 - e, 0, z), (l * 0.55 + e, 0, z), l * 0.13, n=10)
            s.cyl("noir", (-l * 0.51 - e * 0.55, 0, z), (l * 0.51 + e * 0.55, 0, z), l * 0.24, n=12)
        s.cyl("noir", (0, 0, 0), (0, 0, -L), l * 0.26, n=12)

    def fin(s):
        s.uv = [(a * s.ech if s.mats[m] != "marquage" and not s.mats[m].startswith("marquage") else a, b * s.ech if not s.mats[m].startswith("marquage") else b)
                for (a, b), m in zip(s.uv, [m for f, m in zip(s.f, s.m) for _ in f])]
        o = s.objet()[0]
        o.location = s.pivot
        return o


def fusee(p, c, r, d, mat="acier", feu="reacteur"):
    c, d = V(c), V(d).normalized()
    p.cyl("noir", c, c + d * r * 0.8, r * 0.8, r, n=20, bouts=False)
    p.cyl(mat, c - d * r * 0.4, c + d * r * 0.5, r * 1.1, r * 1.16, n=20)
    p.cyl(feu, c + d * r * 0.3, c + d * r * 0.32, r * 0.78, n=20)


def oeil(p, c, r, d=(0, -1, 0), mat="oeil"):
    c, d = V(c), V(d).normalized()
    p.cyl("noir", c - d * r * 0.5, c + d * r * 0.35, r * 1.3, r * 1.15, n=24)
    p.cyl("alu", c + d * r * 0.3, c + d * r * 0.42, r * 1.02, r * 0.95, n=24)
    p.cyl("verre_noir", c + d * r * 0.42, c + d * r * 0.44, r * 0.9, n=24)
    p.cyl(mat, c + d * r * 0.44, c + d * r * 0.47, r * 0.46, n=20)


# ================================================================ limier : quadrupède de garde
def limier():
    A = "blindage"
    c = P("corps")
    c.sq("noir", (0, 0, 0), (0.2, 0.72, 0.14), 0.3, 0.3)
    c.sq(A, (0, 0.02, 0.02), (0.235, 0.78, 0.18), 0.35, 0.3, u=(0, 360), v=(14, 90))
    for s in (0, 180):
        c.sq(A, (0, 0.0, -0.01), (0.25, 0.42, 0.17), 0.35, 0.3, u=(s - 64, s + 64), v=(-52, 4), n=16)
    c.boite("noir", (0, 0.1, 0.19), (0.2, 0.7, 0.05), ch=0.02)
    c.ouies((0, 0.79, 0.03), 0.26, 0.14, 5)
    c.boite("feu_ar", (0, 0.8, 0.13), (0.24, 0.02, 0.015))
    for s in (-1, 1):
        c.boite("neon_v", (s * 0.225, 0.02, 0.055), (0.012, 0.8, 0.012))
        c.marque(1, (s * 0.252, -0.12, -0.03), (s, 0, 0), (0, 0, 1), 0.13, "marquage_n")
        c.marque(6, (s * 0.252, 0.14, -0.03), (s, 0, 0), (0, 0, 1), 0.16, "marquage_n")
        for y in (-0.52, 0.52):
            c.axe((s * 0.2, y, 0.0), 0.125, 0.16)
        c.cable([(s * 0.1, -0.62, 0.1), (s * 0.2, -0.5, 0.2), (s * 0.12, -0.2, 0.22), (s * 0.1, 0.1, 0.2)], 0.014)
    # tourelle dorsale
    c.cyl("acier", (0, 0.2, 0.2), (0, 0.2, 0.27), 0.12, 0.1, n=20)
    c.boite(A, (0, 0.18, 0.33), (0.17, 0.32, 0.12), ch=0.035)
    for s in (-1, 1):
        c.cyl("noir", (s * 0.045, 0.05, 0.33), (s * 0.045, -0.2, 0.33), 0.022, n=12)
        c.cyl("alu", (s * 0.045, -0.2, 0.33), (s * 0.045, -0.24, 0.33), 0.028, n=12)
        c.cyl("plasma", (s * 0.045, -0.241, 0.33), (s * 0.045, -0.243, 0.33), 0.016, n=12)
    c.cyl("noir", (0.07, 0.3, 0.38), (0.08, 0.42, 0.72), 0.006, 0.003, n=6)
    t = P("tete", (0, -0.78, 0.06))
    t.cyl("noir", (0, 0.12, -0.02), (0, -0.02, 0.0), 0.09, 0.1, n=16)
    t.sq("noir", (0, -0.2, 0.0), (0.12, 0.22, 0.09), 0.4, 0.5)
    t.sq(A, (0, -0.2, 0.015), (0.15, 0.27, 0.115), 0.4, 0.5, v=(16, 90))
    for s in (0, 180):
        t.sq(A, (0, -0.17, -0.01), (0.15, 0.24, 0.1), 0.4, 0.5, u=(s - 58, s + 58), v=(-60, 2), n=16)
        k = 1 if s == 0 else -1
        t.boite("oeil", (k * 0.075, -0.445, 0.03), (0.09, 0.02, 0.018))
        t.boite("noir", (k * 0.06, -0.44, 0.03), (0.13, 0.02, 0.05), ch=0.008)
        t.boite(A, (k * 0.13, 0.02, 0.13), (0.03, 0.16, 0.09), ch=0.012)
    m = P("machoire", (0, -0.86, -0.02))
    m.boite("acier", (0, -0.16, -0.065), (0.17, 0.32, 0.04), ch=0.015)
    for s in (-1, 1):
        m.axe((s * 0.09, 0, 0), 0.04, 0.05)
        for k in range(5):
            y = -0.08 - k * 0.055
            m.cyl("alu", (s * 0.065, y, -0.045), (s * 0.06, y - 0.01, 0.03 if k < 4 else 0.055), 0.017, 0.001, n=6)
    r = [c, t, m]
    for av in ("a", "r"):
        for s, n in ((-1, "g"), (1, "d")):
            y = -0.52 if av == "a" else 0.52
            k = P("cuisse_" + av + n, (s * 0.3, y, 0.0))
            k.sq("noir", (0, 0, -0.2), (0.05, 0.075, 0.22), 0.5, 0.6, n=20)
            k.sq(A, (s * 0.012, 0, -0.18), (0.075, 0.115, 0.24), 0.5, 0.5, u=(-80, 80) if s > 0 else (100, 260), n=18)
            k.axe((0, 0, 0), 0.105, 0.1)
            k.axe((0, 0, -0.44), 0.07, 0.11)
            k.verin((0, 0.07, -0.08), (0, 0.075, -0.4), 0.022)
            k.marque(0 if av == "a" else 3, (s * 0.0885, 0, -0.17), (s, 0, 0), (0, 0, 1), 0.1, "marquage_n")
            j = P("tibia_" + av + n, (s * 0.3, y, -0.44))
            j.cyl("acier", (0, 0, 0), (0, 0, -0.4), 0.036, 0.024, n=14)
            j.sq(A, (0, -0.012, -0.17), (0.045, 0.05, 0.16), 0.6, 0.7, u=(180, 360), n=16)
            j.verin((0, 0.05, -0.02), (0, 0.03, -0.3), 0.015)
            j.sphere("plastique", (0, 0, -0.43), 0.052, 16, 10)
            j.cyl("alu", (0, 0, -0.36), (0, 0, -0.39), 0.04, n=14)
            r += [k, j]
    return r


# ================================================================ milicien : bipède de 2,4 m
def milicien():
    A = "blindage"
    b = P("bassin", (0, 0, 1.2))
    b.sq("noir", (0, 0, 0), (0.17, 0.13, 0.12), 0.4, 0.5)
    b.sq(A, (0, 0, 0.0), (0.2, 0.17, 0.14), 0.4, 0.4, v=(-20, 40))
    for s in (-1, 1):
        b.axe((s * 0.19, 0, -0.04), 0.1, 0.12)
        b.sq(A, (s * 0.2, 0.0, 0.0), (0.09, 0.18, 0.17), 0.5, 0.4, u=(-70, 70) if s > 0 else (110, 250), n=16)
        for y in (-1, 1):
            b.boite(A, (s * 0.09, y * 0.17, -0.12), (0.14, 0.03, 0.2), ch=0.012)
    b.cyl("noir", (0, 0, 0.1), (0, 0, 0.24), 0.11, 0.09, n=20)
    for k in range(4):
        b.cyl("acier", (0, 0, 0.11 + k * 0.035), (0, 0, 0.125 + k * 0.035), 0.12, n=20)
    t = P("torse", (0, 0, 1.44))
    t.sq("noir", (0, 0.0, 0.26), (0.24, 0.16, 0.28), 0.4, 0.5)
    t.sq(A, (0, -0.01, 0.34), (0.31, 0.21, 0.24), 0.4, 0.45, u=(182, 268), v=(-46, 80), n=18)
    t.sq(A, (0, -0.01, 0.34), (0.31, 0.21, 0.24), 0.4, 0.45, u=(272, 358), v=(-46, 80), n=18)
    t.sq(A, (0, 0.02, 0.34), (0.31, 0.2, 0.25), 0.4, 0.45, u=(4, 176), v=(-60, 80), n=26)
    t.sq(A, (0, -0.0, 0.08), (0.17, 0.16, 0.12), 0.4, 0.5, u=(195, 345), v=(-60, 60), n=22)
    t.cyl("noir", (0, -0.2, 0.36), (0, -0.225, 0.36), 0.075, n=24)
    t.cyl("alu", (0, -0.222, 0.36), (0, -0.232, 0.36), 0.07, 0.06, n=24)
    t.cyl("plasma", (0, -0.232, 0.36), (0, -0.236, 0.36), 0.045, n=24)
    for s in (-1, 1):
        t.axe((s * 0.33, 0, 0.42), 0.1, 0.12)
        t.boite("neon_c", (s * 0.2, -0.213, 0.24), (0.1, 0.01, 0.01))
        t.ouies((s * 0.13, 0.225, 0.3), 0.18, 0.2, 6)
        t.cyl("noir", (s * 0.14, 0.24, 0.12), (s * 0.14, 0.24, 0.5), 0.055, n=16)
        fusee(t, (s * 0.14, 0.24, 0.1), 0.05, (0, 0.25, -1))
        t.cable([(s * 0.1, 0.18, 0.5), (s * 0.2, 0.2, 0.62), (s * 0.28, 0.08, 0.5)], 0.016)
        t.verin((s * 0.09, 0.08, -0.14), (s * 0.16, 0.12, 0.14), 0.02)
    t.marque(1, (0.15, -0.222, 0.47), (0, -1, 0.1), (0, 0, 1), 0.12, "marquage_n")
    t.marque(5, (-0.15, -0.222, 0.46), (0, -1, 0.1), (0, 0, 1), 0.12, "marquage_n")
    t.cyl("noir", (0, 0, 0.54), (0, -0.01, 0.66), 0.065, 0.06, n=16)
    h = P("tete", (0, -0.01, 2.1))
    h.sq("noir", (0, -0.01, 0.12), (0.095, 0.125, 0.13), 0.5, 0.6)
    h.sq(A, (0, 0.0, 0.13), (0.12, 0.155, 0.155), 0.5, 0.55, u=(-35, 215), n=26)
    h.sq(A, (0, 0.0, 0.13), (0.12, 0.155, 0.155), 0.5, 0.55, u=(215, 325), v=(28, 90), n=18)
    h.sq(A, (0, 0.0, 0.11), (0.115, 0.155, 0.14), 0.5, 0.55, u=(215, 325), v=(-70, -6), n=18)
    h.sq("verre_noir", (0, 0.0, 0.14), (0.108, 0.142, 0.13), 0.5, 0.6, u=(200, 340), v=(-14, 34), n=18)
    h.boite("oeil", (0, -0.143, 0.165), (0.13, 0.012, 0.014))
    for s in (-1, 1):
        h.cyl(A, (s * 0.115, 0.02, 0.13), (s * 0.15, 0.02, 0.13), 0.055, 0.045, n=18)
        h.cyl("acier", (s * 0.14, 0.03, 0.13), (s * 0.15, 0.08, 0.36), 0.008, 0.003, n=6)
    r = [b, t, h]
    for s, n in ((-1, "g"), (1, "d")):
        q = P("bras_" + n, (s * 0.43, 0, 1.86))
        q.sq("noir", (0, 0, -0.16), (0.055, 0.06, 0.2), 0.5, 0.7, n=18)
        q.sq(A, (s * 0.03, 0, 0.02), (0.15, 0.17, 0.15), 0.6, 0.6, u=(0, 360), v=(-16, 90), n=30)
        q.sq(A, (s * 0.01, 0, -0.2), (0.075, 0.085, 0.13), 0.5, 0.6, n=22)
        q.axe((0, 0, -0.38), 0.065, 0.13)
        q.boite("neon_v", (s * 0.172, 0, 0.03), (0.01, 0.14, 0.012))
        q.marque(0, (s * 0.182, 0, 0.09), (s, 0, 0.4), (0, 0, 1), 0.12, "marquage_n")
        r.append(q)
        a = P("avant_" + n, (s * 0.43, 0, 1.48))
        if s > 0:
            # canon à plasma
            a.sq(A, (0, 0, -0.16), (0.11, 0.12, 0.2), 0.4, 0.5, v=(-60, 90), n=28)
            a.cyl("noir", (0, 0, -0.1), (0, 0, -0.5), 0.07, n=20)
            for k in range(4):
                a.cyl("plasma", (0, 0, -0.35 - k * 0.04), (0, 0, -0.365 - k * 0.04), 0.074, n=20)
                a.cyl("acier", (0, 0, -0.366 - k * 0.04), (0, 0, -0.39 - k * 0.04), 0.09, n=20)
            a.cyl("alu", (0, 0, -0.52), (0, 0, -0.6), 0.075, 0.09, n=20, bouts=False)
            a.cyl("noir", (0, 0, -0.6), (0, 0, -0.52), 0.088, 0.04, n=20, bouts=False)
            a.cyl("plasma", (0, 0, -0.53), (0, 0, -0.535), 0.045, n=16)
            a.boite(A, (0, 0.12, -0.22), (0.09, 0.07, 0.3), ch=0.02)
            a.marque(4, (0.112, 0, -0.17), (1, 0, 0), (0, 0, 1), 0.14, "marquage_n")
        else:
            # bouclier d'avant-bras et poing
            a.sq("noir", (0, 0, -0.16), (0.06, 0.07, 0.2), 0.4, 0.6, n=20)
            a.sq(A, (-0.02, 0, -0.18), (0.11, 0.26, 0.42), 0.35, 0.3, u=(118, 242), n=22, ep=0.12)
            a.boite("noir", (-0.085, 0, -0.18), (0.05, 0.46, 0.78), ch=0.02)
            a.marque(10, (-0.136, 0, -0.1), (-1, 0, 0), (0, 0, 1), 0.2, "marquage_n")
            a.marque(6, (-0.136, 0, -0.38), (-1, 0, 0), (0, 0, 1), 0.26, "marquage_n")
            a.boite("neon_c", (-0.132, 0, -0.24), (0.012, 0.3, 0.012))
            a.boite("noir", (0, 0, -0.42), (0.1, 0.13, 0.1), ch=0.025)
            for k in range(4):
                a.boite("acier", (0.0, -0.048 + k * 0.032, -0.49), (0.07, 0.027, 0.07), ch=0.008)
        r.append(a)
        k = P("cuisse_" + n, (s * 0.21, 0, 1.16))
        k.sq("noir", (0, 0, -0.26), (0.07, 0.085, 0.28), 0.5, 0.7, n=20)
        k.sq(A, (0, -0.01, -0.24), (0.105, 0.125, 0.22), 0.45, 0.55, u=(150, 390), n=28)
        k.axe((0, 0, -0.54), 0.08, 0.15)
        k.verin((0, 0.1, -0.1), (0, 0.1, -0.5), 0.028)
        r.append(k)
        j = P("tibia_" + n, (s * 0.21, 0, 0.62))
        j.sq("noir", (0, 0.01, -0.24), (0.055, 0.06, 0.26), 0.5, 0.7, n=18)
        j.sq(A, (0, -0.02, -0.2), (0.095, 0.11, 0.24), 0.45, 0.55, u=(165, 375), n=26)
        j.sq(A, (0, -0.07, 0.02), (0.07, 0.075, 0.09), 0.5, 0.6, u=(180, 360), n=18)
        j.verin((0, 0.08, -0.06), (0, 0.06, -0.46), 0.024)
        j.boite("neon_v", (s * 0.097, -0.03, -0.16), (0.008, 0.012, 0.18))
        r.append(j)
        f = P("pied_" + n, (s * 0.21, 0, 0.1))
        f.axe((0, 0, 0), 0.055, 0.14)
        f.sq(A, (0, -0.05, -0.02), (0.085, 0.18, 0.075), 0.5, 0.45, v=(-20, 90), n=26)
        f.boite("plastique", (0, -0.05, -0.075), (0.17, 0.36, 0.05), ch=0.015)
        r.append(f)
    return r


# ================================================================ guetteur : drone à trois soufflantes
def guetteur():
    from vehicules_outils import turbine
    A = "blindage"
    c = P("corps")
    c.sq("noir", (0, 0, 0), (0.24, 0.3, 0.16), 0.5, 0.7)
    c.sq(A, (0, 0.02, 0.03), (0.29, 0.36, 0.18), 0.5, 0.7, v=(8, 90))
    c.sq(A, (0, 0.02, -0.02), (0.28, 0.34, 0.17), 0.5, 0.7, u=(-60, 240), v=(-60, -2), n=30)
    c.marque(1, (0, 0.0, 0.212), (0, 0, 1), (0, 1, 0), 0.2, "marquage_n")
    c.boite("feu_ar", (0, 0.375, 0.05), (0.2, 0.02, 0.02))
    c.ouies((0, 0.35, -0.04), 0.2, 0.08, 4)
    for k, (x, y) in enumerate(((-0.62, -0.18), (0.62, -0.18), (0.0, 0.72))):
        turbine(c, (x, y, 0.02), 0.27, 0.13, (0, 0, 1), A)
        d = V((x, y, 0)).normalized()
        c.pousser(Matrix.Translation(d * 0.3) @ V((1, 0, 0)).rotation_difference(d).to_matrix().to_4x4())
        c.boite(A, (0.02, 0, 0.02), (0.2, 0.12, 0.07), ch=0.02)
        c.tirer()
        c.boite("neon_v", (x, y - 0.335 if y < 0 else y + 0.335, 0.06), (0.16, 0.012, 0.014))
    for s in (-1, 1):
        c.cyl("acier", (s * 0.16, 0.1, -0.12), (s * 0.2, 0.16, -0.42), 0.012, 0.008, n=8)
        c.cyl("acier", (s * 0.2, 0.0, -0.42), (s * 0.2, 0.32, -0.42), 0.012, n=8)
    o = P("tete", (0, -0.2, -0.1))
    o.sphere("noir", (0, 0, 0), 0.15, 24, 16)
    o.sq(A, (0, 0, 0), (0.17, 0.17, 0.17), 1, 1, u=(-50, 230), v=(-40, 60), n=26)
    oeil(o, (0, -0.13, 0), 0.085)
    for s in (-1, 1):
        o.cyl("noir", (s * 0.13, 0.05, -0.12), (s * 0.13, -0.26, -0.12), 0.022, n=12)
        o.cyl("alu", (s * 0.13, -0.26, -0.12), (s * 0.13, -0.3, -0.12), 0.027, n=12)
    return [c, o]


# ================================================================ tisseuse : araignée de chantier à six pattes
def tisseuse():
    A = "blindage_o"
    c = P("corps")
    c.sq("noir", (0, 0, 0), (0.42, 0.5, 0.2), 0.45, 0.7)
    c.sq(A, (0, 0, 0.04), (0.5, 0.6, 0.26), 0.45, 0.6, v=(10, 90), n=40)
    c.sq(A, (0, 0, -0.04), (0.44, 0.52, 0.22), 0.45, 0.6, v=(-60, -8), n=40)
    c.sq("noir", (0, 0.86, 0.22), (0.36, 0.46, 0.34), 0.7, 0.8)
    for k in range(5):
        a = -24 + k * 57
        c.sq(A, (0, 0.88, 0.24), (0.43, 0.53, 0.41), 0.7, 0.8, u=(a, a + 50), v=(-34, 74), n=12)
    c.cyl("plasma", (0, 0.88, 0.5), (0, 0.88, 0.665), 0.14, 0.1, n=20)
    c.cyl("acier", (0, 0.88, 0.63), (0, 0.88, 0.7), 0.12, 0.05, n=20)
    for k in range(3):
        c.cyl("acier", (0, 0.88, 0.5 + k * 0.05), (0, 0.88, 0.52 + k * 0.05), 0.16, n=20)
    oeil(c, (0, -0.58, 0.06), 0.09)
    for s in (-1, 1):
        oeil(c, (s * 0.19, -0.55, 0.12), 0.045, (s * 0.3, -1, 0.1))
        oeil(c, (s * 0.3, -0.49, 0.06), 0.03, (s * 0.6, -1, 0))
        c.verin((s * 0.12, 0.35, 0.18), (s * 0.18, 0.62, 0.42), 0.03)
        c.cable([(s * 0.3, 0.2, 0.22), (s * 0.34, 0.5, 0.36), (s * 0.2, 0.7, 0.5)], 0.025)
        c.marque(2, (s * 0.24, -0.02, 0.297), (s * 0.1, 0, 1), (0, 1, 0), 0.24, "marquage_n")
        c.cyl("noir", (s * 0.12, -0.5, -0.14), (s * 0.14, -0.78, -0.2), 0.035, 0.025, n=12)
        c.cyl("plasma", (s * 0.14, -0.78, -0.2), (s * 0.141, -0.79, -0.202), 0.02, n=12)
        for y in (-0.34, 0.02, 0.36):
            c.axe((s * 0.46, y, 0.0), 0.12, 0.14)
    r = [c]
    for i, y in enumerate((-0.34, 0.02, 0.36)):
        for s, n in ((-1, "g"), (1, "d")):
            k = P("cuisse_%d%s" % (i, n), (s * 0.56, y, 0))
            k.sq("noir", (0, 0, -0.42), (0.07, 0.09, 0.44), 0.5, 0.6, n=18)
            k.sq(A, (0, -0.02, -0.4), (0.1, 0.13, 0.36), 0.45, 0.5, u=(150, 390), n=26)
            k.axe((0, 0, 0), 0.12, 0.2)
            k.axe((0, 0, -0.9), 0.1, 0.18)
            k.verin((0, 0.11, -0.12), (0, 0.11, -0.8), 0.034)
            k.marque(6, (0.104, -0.02, -0.4), (1, 0, 0), (0, 0, 1), 0.2, "marquage_n")
            k.marque(6, (-0.104, -0.02, -0.4), (-1, 0, 0), (0, 0, 1), 0.2, "marquage_n")
            j = P("tibia_%d%s" % (i, n), (s * 0.56, y, -0.9))
            j.sq(A, (0, -0.02, -0.3), (0.075, 0.1, 0.32), 0.5, 0.6, u=(160, 380), n=24)
            j.cyl("acier", (0, 0, 0), (0, 0, -0.9), 0.05, 0.04, n=14)
            j.cyl("alu", (0, 0, -0.9), (0, 0, -1.3), 0.045, 0.006, n=12)
            j.cyl("plasma", (0, 0, -0.86), (0, 0, -0.9), 0.05, n=14)
            j.verin((0, 0.09, -0.06), (0, 0.05, -0.7), 0.024)
            r += [k, j]
    return r


# ================================================================ boulet : un œil dans une roue qui charge
def boulet():
    A = "blindage_o"
    c = P("corps")
    c.sphere("noir", (0, 0, 0), 0.36, 28, 18)
    c.sq(A, (0, 0, 0), (0.4, 0.4, 0.4), 1, 1, u=(-46, 226), v=(24, 66), n=30)
    c.sq(A, (0, 0, 0), (0.4, 0.4, 0.4), 1, 1, u=(-46, 226), v=(-66, -24), n=30)
    oeil(c, (0, -0.33, 0), 0.13)
    for s in (-1, 1):
        c.axe((s * 0.4, 0, 0), 0.16, 0.14)
        c.sq(A, (s * 0.52, 0, 0), (0.1, 0.24, 0.24), 0.8, 0.9)
        c.marque(1, (s * 0.622, 0, 0), (s, 0, 0), (0, 0, 1), 0.2, "marquage_n")
        c.cyl("neon_v", (s * 0.6, 0.0, 0.15), (s * 0.6, 0.0, 0.18), 0.02, n=8)
        c.cyl("acier", (s * 0.5, 0.12, 0.2), (s * 0.56, 0.3, 0.72), 0.012, 0.006, n=6)
    r = P("roue")
    n = 40
    for s in (-1, 1):            # deux bandes de roulement et leurs jantes
        def rang(x, ra):
            return [(x, ra * math.cos(i * math.tau / n), ra * math.sin(i * math.tau / n)) for i in range(n)]
        x = s * 0.17
        l = [rang(x - 0.11, 0.55), rang(x - 0.11, 0.68), rang(x - 0.06, 0.72), rang(x + 0.06, 0.72), rang(x + 0.11, 0.68), rang(x + 0.11, 0.55), rang(x - 0.11, 0.55)]
        r.grille("noir", l, ferme=True, uv=lambda i, j: (j * 0.11, i * 0.12))
        l = [rang(x + s * 0.115, 0.5), rang(x + s * 0.125, 0.52), rang(x + s * 0.125, 0.6), rang(x + s * 0.112, 0.62)]
        r.grille("acier", l if s > 0 else l[::-1], ferme=True, uv=lambda i, j: (j * 0.09, i * 0.05))
        for k in range(20):      # crampons
            a = (k + (0.5 if s > 0 else 0)) * math.tau / 20
            r.pousser(Matrix.Rotation(a, 4, "X"))
            r.boite("noir", (x, 0, 0.73), (0.2, 0.07, 0.06), ch=0.012)
            r.tirer()
    for k in range(6):
        a = k * math.tau / 6
        d = V((0, math.cos(a), math.sin(a)))
        r.cyl("plasma", d * 0.5 + V((-0.27, 0, 0)), d * 0.5 + V((0.27, 0, 0)), 0.022, n=8)
        r.cyl("alu", d * 0.56 + V((-0.3, 0, 0)), d * 0.56 + V((0.3, 0, 0)), 0.035, n=8)
    return [c, r]


# ================================================================ échassier : veilleur sur trois longues pattes, un projecteur pour tête
def echassier():
    A = "blindage"
    c = P("corps")
    c.sq("noir", (0, 0, 0), (0.34, 0.34, 0.24), 0.6, 0.9)
    c.sq(A, (0, 0, 0.1), (0.46, 0.46, 0.3), 0.6, 0.9, v=(6, 90), n=40)
    c.sq(A, (0, 0, -0.06), (0.36, 0.36, 0.22), 0.6, 0.9, v=(-74, -10), n=36)
    c.cyl("acier", (0, 0.1, 0.36), (0, 0.1, 0.52), 0.09, 0.06, n=14)
    for x, h in ((-0.06, 0.95), (0.07, 0.75)):
        c.cyl("acier", (x, 0.12, 0.45), (x * 1.4, 0.2, h), 0.012, 0.005, n=6)
    c.boite("feu_ar", (0, 0.45, 0.14), (0.24, 0.02, 0.03))
    c.ouies((0, 0.36, -0.04), 0.22, 0.12, 5)
    c.marque(2, (0, -0.1, 0.402), (0, -0.05, 1), (0, 1, 0), 0.28, "marquage_n")
    for k in range(3):
        a = math.radians(-90 + 60 + k * 120)
        c.axe((0.42 * math.cos(a), 0.42 * math.sin(a), 0.02), 0.15, 0.2, (-math.sin(a), math.cos(a), 0))
    o = P("tete", (0, -0.34, -0.12))
    o.axe((0, 0, 0), 0.1, 0.34)
    o.sq("noir", (0, -0.2, -0.02), (0.2, 0.26, 0.17), 0.5, 0.6)
    o.sq(A, (0, -0.2, 0.01), (0.25, 0.32, 0.2), 0.5, 0.6, v=(0, 90), n=36)
    oeil(o, (0, -0.44, -0.02), 0.14)
    for s in (-1, 1):
        oeil(o, (s * 0.17, -0.4, -0.1), 0.035)
        o.cyl("noir", (s * 0.22, -0.05, -0.1), (s * 0.22, -0.52, -0.1), 0.03, n=12)
        o.cyl("plasma", (s * 0.22, -0.52, -0.1), (s * 0.22, -0.54, -0.1), 0.022, n=12)
    r = [c, o]
    for k in range(3):
        a = math.radians(-90 + 60 + k * 120)
        q = (0.5 * math.cos(a), 0.5 * math.sin(a), 0.02)
        u = P("cuisse_%d" % k, q)
        u.sq("noir", (0, 0, -0.7), (0.07, 0.08, 0.72), 0.5, 0.6, n=18)
        u.sq(A, (0, -0.02, -0.62), (0.11, 0.13, 0.5), 0.4, 0.5, u=(150, 390), n=26)
        u.axe((0, 0, 0), 0.14, 0.24)
        u.axe((0, 0, -1.5), 0.12, 0.2)
        u.verin((0, 0.12, -0.16), (0, 0.12, -1.34), 0.036)
        u.marque(6, (0.114, -0.02, -0.6), (1, 0, 0), (0, 0, 1), 0.24, "marquage_n")
        j = P("tibia_%d" % k, (q[0], q[1], q[2] - 1.5))
        j.sq(A, (0, -0.02, -0.5), (0.085, 0.1, 0.46), 0.5, 0.6, u=(160, 380), n=24)
        j.cyl("acier", (0, 0, 0), (0, 0, -1.5), 0.055, 0.04, n=14)
        j.cyl("plasma", (0, 0, -1.1), (0, 0, -1.16), 0.056, n=14)
        j.verin((0, 0.1, -0.1), (0, 0.05, -1.05), 0.026)
        j.cyl("alu", (0, 0, -1.5), (0, 0, -1.9), 0.05, 0.012, n=12)
        for z in (-1.42, -1.5):
            j.cyl("noir", (0, 0, z), (0, 0, z - 0.04), 0.075, n=16)
        r += [u, j]
    return r


# ================================================================ colosse : engin de démolition de 17 m qui s'est levé
def echelle_(p, a, b, l):
    a, b = V(a), V(b)
    n = int((b - a).length / 0.35)
    for s in (-1, 1):
        p.cyl("bande_jaune", a + V((s * l / 2, 0, 0)), b + V((s * l / 2, 0, 0)), 0.035, n=6)
    for k in range(n):
        q = a.lerp(b, (k + 0.5) / n)
        p.cyl("bande_jaune", q - V((l / 2, 0, 0)), q + V((l / 2, 0, 0)), 0.025, n=6)


def rambarde(p, pts, h=1.0):
    for a, b in zip(pts, pts[1:]):
        a, b = V(a), V(b)
        for k in (0.5, 1.0):
            p.cyl("bande_jaune", a + V((0, 0, h * k)), b + V((0, 0, h * k)), 0.035, n=6)
        n = max(int((b - a).length / 1.2), 1)
        for i in range(n + 1):
            q = a.lerp(b, i / n)
            p.cyl("bande_jaune", q, q + V((0, 0, h)), 0.03, n=6)


def projecteur(p, c, d, r=0.3):
    c, d = V(c), V(d).normalized()
    p.cyl("noir", c - d * r * 0.9, c, r * 0.6, r, n=20)
    p.cyl("alu", c, c + d * r * 0.12, r * 1.05, n=20)
    p.cyl("phare", c + d * r * 0.12, c + d * r * 0.13, r * 0.85, n=20)


def colosse():
    J, G = "chantier", "blindage_n"
    b = P("bassin", (0, 0, 8.2))
    b.sq("noir", (0, 0, 0), (1.9, 1.3, 1.0), 0.35, 0.4)
    b.sq(J, (0, 0, 0.1), (2.2, 1.6, 1.0), 0.3, 0.35, v=(-20, 60), n=44)
    b.cyl("acier", (0, 0, 0.9), (0, 0, 1.7), 1.35, 1.2, n=40)
    for k in range(28):
        a = k * math.tau / 28
        b.cyl("alu", (math.cos(a) * 1.28, math.sin(a) * 1.28, 1.05), (math.cos(a) * 1.4, math.sin(a) * 1.4, 1.05), 0.07, n=6)
    for s in (-1, 1):
        b.axe((s * 1.9, 0, -0.3), 1.0, 1.3, b=12)
        b.sq(J, (s * 1.95, 0, 0.35), (0.95, 1.6, 1.1), 0.4, 0.35, v=(0, 90), n=36)
        b.marque(6, (s * 0.8, -1.602, 0.15), (0, -1, 0), (0, 0, 1), 1.4, "marquage_n")
    b.marque(13, (0, 1.602, 0.15), (0, 1, 0), (0, 0, 1), 1.3, "marquage_n")
    b.ouies((0, -1.55, -0.55), 1.6, 0.5, 4, (0, -1, 0))
    t = P("torse", (0, 0, 9.9))
    t.sq("noir", (0, 0, 2.0), (2.5, 1.8, 2.1), 0.35, 0.4)
    # coques : ventre, deux plastrons, dos
    t.sq(J, (0, 0, 2.5), (3.1, 2.2, 1.9), 0.3, 0.32, u=(184, 262), v=(-40, 90), n=20)
    t.sq(J, (0, 0, 2.5), (3.1, 2.2, 1.9), 0.3, 0.32, u=(278, 356), v=(-40, 90), n=20)
    t.sq(J, (0, 0, 2.5), (3.1, 2.2, 1.9), 0.3, 0.32, u=(3, 177), v=(-50, 90), n=36)
    t.sq(G, (0, 0, 0.6), (2.0, 1.7, 0.9), 0.35, 0.35, u=(186, 354), v=(-70, 50), n=34)
    # la fournaise, derrière une grille
    t.cyl("noir", (0, -1.9, 2.1), (0, -2.3, 2.1), 1.05, 1.15, n=36)
    t.cyl("four", (0, -2.3, 2.1), (0, -2.31, 2.1), 0.95, n=36)
    for k in range(5):
        z = 2.1 + (k - 2) * 0.36
        w = math.sqrt(max(1.0 - ((k - 2) * 0.36) ** 2, 0.05))
        t.boite("noir", (0, -2.38, z), (w * 2, 0.12, 0.12), ch=0.03)
    t.cyl("acier", (0, -2.25, 2.1), (0, -2.42, 2.1), 1.2, 1.12, n=36, bouts=False)
    for k in range(16):
        a = k * math.tau / 16
        t.cyl("alu", (math.cos(a) * 1.13, -2.36, 2.1 + math.sin(a) * 1.13), (math.cos(a) * 1.13, -2.46, 2.1 + math.sin(a) * 1.13), 0.055, n=6)
    for s in (-1, 1):
        t.axe((s * 3.2, 0, 3.0), 1.05, 1.2, b=12)
        t.marque(8 if s < 0 else 14, (s * 2.05, -2.205, 3.2), (0, -1, 0), (0, 0, 1), 1.3, "marquage_n")
        t.marque(6, (s * 2.1, -2.205, 1.75), (0, -1, 0), (0, 0, 1), 1.5, "marquage_n")
        t.verin((s * 1.2, -0.9, -0.9), (s * 1.8, -1.3, 0.9), 0.22)
        t.verin((s * 1.2, 0.9, -0.9), (s * 1.8, 1.3, 0.9), 0.22)
        # cheminées, réservoirs, projecteurs
        t.cyl("rouille", (s * 1.5, 1.7, 3.0), (s * 1.7, 2.3, 7.0), 0.36, 0.3, n=20, bouts=False)
        t.cyl("noir", (s * 1.7, 2.3, 7.0), (s * 1.68, 2.24, 6.6), 0.3, 0.27, n=20)
        for k in range(4):
            q = V((s * 1.5, 1.7, 3.0)).lerp(V((s * 1.7, 2.3, 7.0)), 0.45 + k * 0.15)
            t.cyl("acier", q, q + V((s * 0.01, 0.03, 0.12)), 0.42, n=20)
        t.cyl("bande_jaune", (s * 2.3, 2.3, 1.0), (s * 2.3, 2.3, 3.4), 0.55, n=24)
        t.sphere("bande_jaune", (s * 2.3, 2.3, 3.4), 0.55, 24, 10, 0.5)
        t.cable([(s * 2.3, 2.3, 3.6), (s * 2.6, 1.9, 4.3), (s * 2.9, 0.8, 4.2), (s * 3.2, 0.2, 3.8)], 0.11)
        t.cable([(s * 0.6, -1.7, 0.2), (s * 1.6, -2.0, 0.3), (s * 2.6, -1.4, 1.2)], 0.09)
        for k in range(2):
            projecteur(t, (s * (1.3 + k * 0.75), -1.95, 4.55), (0, -1, -0.25), 0.3)
        t.boite("acier", (s * 1.65, -1.75, 4.35), (1.7, 0.2, 0.14), ch=0.04)
        t.cyl("feu_orange", (s * 2.7, -1.0, 4.4), (s * 2.7, -1.0, 4.66), 0.13, 0.12, n=14)
        t.cyl("noir", (s * 2.7, -1.0, 4.3), (s * 2.7, -1.0, 4.42), 0.17, n=14)
        rambarde(t, [(s * 2.6, 1.6, 4.4), (s * 2.6, -0.6, 4.4)])
    echelle_(t, (0, 2.32, 0.6), (0, 2.32, 4.4), 0.6)
    t.ouies((-1.1, 2.24, 2.9), 1.1, 1.2, 8)
    t.ouies((1.1, 2.24, 2.9), 1.1, 1.2, 8)
    t.boite("grille", (0, 0.2, 4.42), (4.4, 2.6, 0.06))
    # flèche de grue repliée dans le dos
    for s in (-1, 1):
        for q in (-1, 1):
            t.cyl("bande_jaune", (s * 0.35, 2.75 + q * 0.3, 0.2), (s * 0.35, 3.0 + q * 0.2, 9.4), 0.07, n=8)
    for k in range(12):
        z = 0.4 + k * 0.75
        for s in (-1, 1):
            t.cyl("bande_jaune", (s * 0.35, 2.45, z), (s * 0.35, 3.05, z + 0.7), 0.04, n=6)
            t.cyl("bande_jaune", (-s * 0.35, 2.45 + (s + 1) * 0.3, z), (s * 0.35, 2.45 + (s + 1) * 0.3, z + 0.7), 0.04, n=6)
    t.cyl("feu_rouge", (0, 3.0, 9.4), (0, 3.0, 9.62), 0.12, n=12)
    h = P("tete", (0, -0.7, 14.3))
    h.cyl("noir", (0, 0.1, -0.2), (0, 0, 0.35), 0.75, 0.6, n=24)
    h.sq("noir", (0, -0.2, 0.85), (0.8, 0.95, 0.62), 0.35, 0.4)
    h.sq(J, (0, -0.15, 1.0), (0.98, 1.15, 0.62), 0.3, 0.35, v=(4, 90), n=40)
    h.sq(G, (0, -0.15, 0.7), (0.92, 1.1, 0.6), 0.3, 0.35, u=(-140, -40), v=(-70, -4), n=22)
    h.sq(J, (0, -0.15, 0.75), (0.98, 1.1, 0.62), 0.3, 0.35, u=(-38, 218), v=(-60, 0), n=36)
    h.boite("oeil", (0, -1.2, 0.93), (1.2, 0.05, 0.11))
    h.boite("noir", (0, -1.17, 0.93), (1.5, 0.08, 0.26), ch=0.04)
    for s in (-1, 1):
        h.boite(J, (s * 0.98, -0.1, 1.15), (0.16, 0.9, 0.7), ch=0.05)
        h.cyl("noir", (s * 0.7, 0.7, 1.3), (s * 0.85, 1.0, 2.6), 0.05, 0.02, n=8)
    r = [b, t, h]
    for s, n in ((-1, "g"), (1, "d")):
        q = P("bras_" + n, (s * 4.2, 0, 12.9))
        q.os(3.9, 1.0, 0.22, "acier", 4)
        q.sq(J, (s * 0.25, 0, 0.25), (1.45, 1.6, 1.35), 0.4, 0.4, v=(-14, 90), n=44)
        q.sq(J, (s * 0.1, 0, -1.9), (0.85, 0.9, 1.1), 0.35, 0.4, u=(-95, 95) if s > 0 else (85, 275), n=28)
        q.axe((0, 0, -3.9), 0.75, 1.5, b=10)
        q.verin((0, -0.75, -0.8), (0, -0.8, -3.5), 0.2)
        q.verin((0, 0.75, -0.8), (0, 0.8, -3.5), 0.2)
        q.marque(14 if s < 0 else 0, (s * 1.705, 0, 0.45), (s, 0, 0.1), (0, 0, 1), 1.3, "marquage_n")
        q.boite("grille", (s * 0.25, 0, 1.64), (1.5, 1.5, 0.05))
        r.append(q)
        a = P("avant_" + n, (s * 4.2, 0, 9.0))
        a.sq("noir", (0, 0, -1.7), (0.75, 0.75, 1.8), 0.4, 0.5, n=28)
        a.sq(J, (0, 0, -1.6), (1.15, 1.15, 1.5), 0.3, 0.35, u=(-85, 85), n=24)
        a.sq(J, (0, 0, -1.6), (1.15, 1.15, 1.5), 0.3, 0.35, u=(95, 265), n=24)
        a.marque(9, (s * 1.155, 0, -1.3), (s, 0, 0), (0, 0, 1), 1.3, "marquage_n")
        a.marque(6, (s * 1.155, 0, -2.5), (s, 0, 0), (0, 0, 1), 1.6, "marquage_n")
        a.cable([(0, 1.0, 0.1), (0.3, 1.5, -1.0), (0.2, 1.35, -2.4), (0, 0.9, -3.2)], 0.12)
        if s < 0:
            # poing de démolition : bloc et trois doigts hydrauliques
            a.cyl("acier", (0, 0, -3.0), (0, 0, -3.5), 0.9, 1.0, n=28)
            a.boite(G, (0, 0, -4.2), (2.1, 2.1, 1.5), ch=0.28)
            for k in range(3):
                x = -0.72 + k * 0.72
                a.boite("acier", (x, -0.75, -5.2), (0.6, 0.6, 0.9), ch=0.12)
                a.boite("acier", (x, -0.1, -5.5), (0.6, 0.9, 0.5), ch=0.12)
                a.cyl("alu", (x - 0.34, -0.75, -5.0), (x + 0.34, -0.75, -5.0), 0.16, n=12)
            a.boite("acier", (0.1, 0.85, -5.1), (0.8, 0.5, 1.0), ch=0.12)
            a.boite("bande_jaune", (0, -1.06, -4.2), (1.7, 0.06, 0.5), ch=0.02)
        else:
            # foreuse : tambour conique à dents
            a.cyl("acier", (0, 0, -3.0), (0, 0, -3.6), 1.1, 1.25, n=32)
            a.cyl("four", (0, 0, -3.6), (0, 0, -3.68), 1.15, n=32)
        r.append(a)
        if s > 0:
            f = P("foreuse", (4.2, 0, 5.3))
            for k in range(6):
                z = -k * 0.46
                R0 = 1.28 - k * 0.2
                f.cyl("acier" if k % 2 == 0 else "noir", (0, 0, z), (0, 0, z - 0.46), R0, R0 - 0.16, n=32)
                m = max(12 - k * 2, 3)
                for i in range(m):
                    an = i * math.tau / m + k * 0.4
                    d = V((math.cos(an), math.sin(an), 0))
                    q0 = d * (R0 - 0.1) + V((0, 0, z - 0.2))
                    f.cyl("alu", q0, q0 + d * 0.34 + V((-d.y * 0.22, d.x * 0.22, -0.2)), 0.13, 0.03, n=8)
            f.cyl("alu", (0, 0, -2.7), (0, 0, -3.3), 0.2, 0.02, n=12)
            r.append(f)
        k = P("cuisse_" + n, (s * 1.95, 0, 7.9))
        k.os(3.6, 1.1, 0.24, "acier", 3)
        k.sq(J, (0, -0.15, -1.7), (1.05, 1.15, 1.6), 0.35, 0.4, u=(160, 380), n=36)
        k.axe((0, 0, -3.6), 0.85, 1.7, b=10)
        k.verin((0, 0.95, -0.5), (0, 1.0, -3.2), 0.26)
        k.marque(6, (0, -1.305, -2.3), (0, -1, 0), (0, 0, 1), 1.5, "marquage_n")
        r.append(k)
        j = P("tibia_" + n, (s * 1.95, 0, 4.3))
        j.os(3.4, 0.95, 0.24, "acier", 3)
        j.sq(J, (0, -0.2, -1.8), (1.2, 1.2, 1.6), 0.3, 0.35, u=(165, 375), n=36)
        j.sq(G, (0, -0.65, 0.1), (0.8, 0.7, 0.8), 0.45, 0.5, u=(180, 360), n=26)
        j.verin((0.4, 0.9, -0.3), (0.4, 0.7, -3.2), 0.18)
        j.verin((-0.4, 0.9, -0.3), (-0.4, 0.7, -3.2), 0.18)
        j.marque(12, (s * 1.2, -0.2, -1.6), (s, 0, 0), (0, 0, 1), 1.1, "marquage_n")
        r.append(j)
        f = P("pied_" + n, (s * 1.95, 0, 0.9))
        f.axe((0, 0, 0), 0.6, 1.4, b=8)
        f.sq(J, (0, -0.35, -0.15), (1.35, 2.1, 0.75), 0.35, 0.3, v=(-10, 90), n=44)
        f.boite("noir", (0, -0.35, -0.62), (2.8, 4.3, 0.56), ch=0.14)
        for k2 in range(3):
            f.boite("acier", (-0.9 + k2 * 0.9, -2.45, -0.5), (0.75, 0.8, 0.7), ch=0.16)
        f.boite("bande_jaune", (0, -2.0, 0.05), (2.2, 0.1, 0.3), ch=0.03)
        r.append(f)
    return r


# ================================================================ dragon mécanique (unités : rayon du corps = 1)
def lame(p, mat, pts, ep, fil=None):
    """lame plate : contour pts (plan quelconque), épaisse au milieu, tranchante au bord ; fil : matière du liseré lumineux"""
    P_ = [V(q) for q in pts]
    c = sum(P_, V((0, 0, 0))) / len(P_)
    n = V((0, 0, 0))
    for i in range(len(P_)):
        n += (P_[i] - c).cross(P_[(i + 1) % len(P_)] - c)
    n = n.normalized() * ep
    for i in range(len(P_)):
        q, r = P_[i], P_[(i + 1) % len(P_)]
        p.poly(mat, [c + n, q, r])
        p.poly(mat, [c - n, r, q])
    if fil:
        for i in fil[1]:
            p.cyl(fil[0], P_[i], P_[(i + 1) % len(P_)], ep * 0.35, n=5)


def ecaille(p, mat, t, y, r, w, L, lev, h=0.03):
    """écaille en losange couchée vers l'arrière (+Y) : racine au rayon r, pointe relevée de lev, arête centrale"""
    def q(a, yy, rr):
        return V((math.cos(a) * rr, yy, math.sin(a) * rr))
    r0, r1 = r, r + lev
    A, Bg, C, Bd, D = q(t - w * 0.72, y, r0), q(t - w, y + L * 0.5, r0 + lev * 0.55), q(t, y + L, r1), q(t + w, y + L * 0.5, r0 + lev * 0.55), q(t + w * 0.72, y, r0)
    c0, c1 = q(t, y, r0 + h), q(t, y + L * 0.55, r0 + lev * 0.6 + h * 1.5)
    d = q(t, 0, 1)
    for f in ([A, c0, c1, Bg], [Bg, c1, C], [c0, D, Bd, c1], [c1, Bd, C]):
        n = (f[1] - f[0]).cross(f[2] - f[0])
        p.poly(mat, f if n.dot(d) > 0 else f[::-1])
    e = d * -0.035
    dos = [A + e, Bg + e, C + e * 0.4, Bd + e, D + e]
    n = (dos[1] - dos[0]).cross(dos[2] - dos[0])
    p.poly("noir", dos if n.dot(d) < 0 else dos[::-1])
    for u, v in ((Bg, C), (C, Bd)):                     # chant de la plaque
        f = [u, v, v + e * 0.4, u + e]
        n = (f[1] - f[0]).cross(f[2] - f[0])
        p.poly("alu", f if n.dot(v + u - c1 * 2) > 0 else f[::-1])


class Tete:
    """sections du crâne le long de -Y : (y, z du centre, demi-largeur, hauteur au-dessus, hauteur au-dessous)"""
    def __init__(s, sec, e=0.72):
        s.sec, s.e = sec, e

    def pt(s, y, a, off=0.0):
        S = s.sec
        i = 0
        while i < len(S) - 2 and y < S[i + 1][0]:
            i += 1
        A, B = S[i], S[i + 1]
        t = min(max((A[0] - y) / (A[0] - B[0]), 0), 1)
        t = t * t * (3 - 2 * t)
        z, w, hu, hd = (A[k] + (B[k] - A[k]) * t for k in range(1, 5))
        c, q = math.cos(a), math.sin(a)
        return V(((w + off) * sp(c, s.e), y, z + ((hu if q > 0 else hd) + off) * sp(q, s.e)))

    def peau(s, p, mat, a0, a1, y0, y1, off=0.0, ep=0.05, n=12, m=14, haut=0.0):
        """plaque de blindage qui épouse le crâne entre deux angles (degrés) et deux abscisses ; haut : bombé"""
        plein = a1 - a0 >= 359
        an = [math.radians(a0 + (a1 - a0) * k / n) for k in range(n if plein else n + 1)]
        ys = [y0 + (y1 - y0) * k / m for k in range(m + 1)]
        def o(i, j):
            v = math.sin(math.pi * i / m) ** 0.5 if haut else 0
            u = 1 if plein else math.sin(math.pi * j / n) ** 0.5
            return off + haut * v * u
        L = [[s.pt(y, t, o(i, j)) for j, t in enumerate(an)] for i, y in enumerate(ys)]
        p.grille(mat, L[::-1] if False else [l[::-1] for l in L], ferme=plein)
        if plein:
            return
        I = lambda y, t: s.pt(y, t, off - ep)
        for i in range(m):                              # tranches
            for j, k in ((0, 1), (n, -1)):
                f = [L[i][j], L[i + 1][j], I(ys[i + 1], an[j]), I(ys[i], an[j])]
                p.poly(mat, f[::-1] if k < 0 else f)
        for j in range(n):
            for i, k in ((0, 1), (m, -1)):
                f = [L[i][j + 1], L[i][j], I(ys[i], an[j]), I(ys[i], an[j + 1])]
                p.poly(mat, f if k > 0 else f[::-1])


def dragon():
    A, E = "blindage_d", 4.8
    r = []

    def anneau(nom, moteur):
        # âme mécanique à vif, trois rangs d'écailles, plastron ventral, crête, vérins
        g = P(nom, ech=E)
        g.cyl("noir", (0, 0.68, 0), (0, -0.68, 0), 0.6, n=24)
        for s in (1, -1):
            g.cyl("plasma", (0, -0.39 + s * 0.05, 0), (0, -0.39 - s * 0.05, 0), 0.74, n=30)
        for y in (0.66, -0.2, -0.52):
            g.cyl("acier", (0, y, 0), (0, y - 0.07, 0), 0.72, n=30)
        for k in range(12):                             # nervures sous les écailles
            t = k * math.tau / 12
            g.boite("acier", (math.cos(t) * 0.68, 0.2, math.sin(t) * 0.68), (0.09, 0.8, 0.09))
        for rang, (y, ra, L) in enumerate(((-0.62, 0.83, 0.62), (-0.24, 0.86, 0.66), (0.16, 0.88, 0.7))):
            n = 13
            for k in range(n):                          # du flanc bas gauche au flanc bas droit, par le dos
                u = (k + (0.5 if rang % 2 else 0.0)) / (n - 1)
                if u > 1.0:
                    continue
                t = math.radians(-32 + 244 * u)
                dos = max(0.0, math.sin(t))
                ecaille(g, A if (k * 5 + rang * 3) % 7 else "alu", t, y, ra, 0.2, L * (0.9 + 0.25 * dos), 0.12 + 0.12 * dos, 0.035)
        for k in range(3):                              # plastron : larges lames articulées
            y = -0.6 + k * 0.42
            n = 8
            an = [math.radians(222 + 96 * j / n) for j in range(n + 1)]
            L = [[(math.cos(t) * q, yy, math.sin(t) * q) for t in an] for yy, q in ((y, 0.8), (y, 0.86), (y + 0.1, 0.9), (y + 0.4, 0.98), (y + 0.42, 0.93))]
            g.grille("acier", L[::-1])
            g.boite("plasma", (0, y + 0.43, -0.9), (0.5, 0.02, 0.03))
        for y, h in ((-0.5, 0.52), (0.02, 0.82)):       # crête : lames courbes ajourées, tranchant allumé
            lame(g, "alu", [(0, y - 0.05, 0.86), (0, y + 0.12, 0.98 + h * 0.6), (0, y + 0.42, 0.98 + h), (0, y + 0.74, 1.0 + h * 1.16), (0, y + 0.55, 0.98 + h * 0.55), (0, y + 0.46, 0.9)], 0.06, ("neon_v", (0, 1, 2)))
            for s in (-1, 1):
                lame(g, A, [(s * 0.2, y, 0.86), (s * 0.27, y + 0.2, 1.02 + h * 0.3), (s * 0.33, y + 0.55, 1.05 + h * 0.5), (s * 0.24, y + 0.4, 0.9)], 0.04)
        for s in (-1, 1):
            g.verin((s * 0.6, 0.62, -0.5), (s * 0.62, -0.62, -0.42), 0.05)
            g.cable([(s * 0.3, 0.66, -0.62), (s * 0.42, 0.0, -0.8), (s * 0.3, -0.66, -0.62)], 0.045)
            g.cable([(s * 0.42, 0.66, -0.56), (s * 0.58, 0.1, -0.72), (s * 0.42, -0.66, -0.56)], 0.03, "acier")
            lame(g, A, [(s * 0.86, -0.3, -0.3), (s * 1.08, 0.1, -0.36), (s * 1.42, 0.74, -0.42), (s * 1.0, 0.5, -0.36)], 0.045, ("plasma", (1,)))   # aileron de flanc
            if moteur:                                  # un anneau sur quatre porte ses tuyères
                c = V((s * 0.96, 0.1, 0.18))
                g.cyl("acier", c + V((0, -0.34, 0)), c + V((0, 0.24, 0)), 0.17, 0.2, n=18)
                g.cyl("noir", c + V((0, -0.4, 0)), c + V((0, -0.34, 0)), 0.1, 0.17, n=18)
                fusee(g, c + V((0, 0.26, 0)), 0.19, (s * 0.12, 1, 0.05), "alu", "plasma")
                g.boite(A, tuple(c + V((s * 0.1, -0.05, 0.02))), (0.12, 0.42, 0.24), ch=0.04)
        return g
    r.append(anneau("seg", False))
    r.append(anneau("seg_b", True))
    # queue : gaine d'écailles puis bouquet de cinq lames
    q = P("queue", ech=E)
    q.cyl("noir", (0, 0.7, 0), (0, -0.6, 0), 0.3, 0.6, n=20)
    q.cyl("plasma", (0, 0.36, 0), (0, 0.26, 0), 0.47, n=20)
    for rang in range(4):
        n = 12 - rang
        for k in range(n):
            ecaille(q, A if k % 5 else "alu", k * math.tau / n + rang * 0.3, -0.6 + rang * 0.3, 0.8 - rang * 0.11, 0.3, 0.6, 0.12)
    for k, (a, L) in enumerate(((90, 3.2), (25, 2.3), (155, 2.3), (-60, 1.7), (240, 1.7))):
        d = V((math.cos(math.radians(a)), 0, math.sin(math.radians(a))))
        lame(q, "alu" if k else A, [d * 0.3 + V((0, 0.1, 0)), d * 0.95 + V((0, 0.55, 0)), d * 1.15 + V((0, 0.35 + L * 0.42, 0)), d * 0.5 + V((0, L, 0)), d * 0.42 + V((0, L * 0.45, 0)), d * 0.12 + V((0, 0.8, 0))], 0.07, ("neon_v", (1, 2)))
    r.append(q)

    # ------------------------------------------------ tête
    t = P("tete", ech=E * 1.1)
    T = Tete([(0.75, 0.1, 0.5, 0.44, 0.4), (0.3, 0.16, 0.62, 0.52, 0.42), (-0.15, 0.2, 0.62, 0.54, 0.34), (-0.5, 0.2, 0.52, 0.44, 0.27), (-0.85, 0.15, 0.4, 0.31, 0.21), (-1.3, 0.1, 0.33, 0.25, 0.17),
              (-1.65, 0.1, 0.33, 0.27, 0.17), (-1.88, 0.06, 0.25, 0.2, 0.13), (-1.97, 0.04, 0.1, 0.08, 0.06)])
    T.peau(t, "noir", 0, 360, 0.78, -1.97, -0.03, n=36, m=30)
    t.cyl("noir", (0, 0.95, 0), (0, 0.6, 0.05), 0.55, 0.5, n=24)
    t.poly("noir", [tuple(T.pt(-1.97, k * math.tau / 14, -0.03)) for k in range(14)])
    # blindage en plaques qui se chevauchent, du nez vers la nuque
    T.peau(t, A, 38, 142, -1.93, -1.42, 0.02, haut=0.035)
    T.peau(t, A, 52, 128, -1.46, -0.62, 0.045, haut=0.05)
    T.peau(t, "alu", 78, 102, -1.5, -0.35, 0.1, haut=0.07, n=6)                    # arête du nez
    T.peau(t, A, 48, 132, -0.62, 0.02, 0.06, haut=0.06)
    T.peau(t, A, 30, 150, -0.04, 0.5, 0.09, haut=0.06, n=16)
    T.peau(t, "acier", 28, 152, 0.46, 0.78, 0.12, haut=0.05, n=16)
    for s in (-1, 1):
        def an(a0, a1):
            return (a0, a1) if s > 0 else (180 - a1, 180 - a0)
        T.peau(t, A, *an(-34, 8), -1.9, -0.72, 0.03, haut=0.03, n=8)                 # babines
        T.peau(t, "acier", *an(12, 34), -1.42, -0.8, 0.03, haut=0.02, n=6)
        T.peau(t, A, *an(-44, 22), 0.0, 0.62, 0.07, haut=0.09, n=10)                 # joues
        T.peau(t, "alu", *an(-30, 12), 0.1, 0.48, 0.17, haut=0.05, n=8)
        # œil enfoncé sous une arcade en lame, trois capteurs derrière
        c = T.pt(-0.42, math.radians(24 if s > 0 else 156), 0.0)
        n_ = V((s * 0.86, -0.42, 0.2)).normalized()
        t.sphere("noir", tuple(c - n_ * 0.03), 0.17, 18, 12)
        t.pousser(Matrix.Translation(c + n_ * 0.105) @ V((0, -1, 0)).rotation_difference(n_).to_matrix().to_4x4() @ Matrix.Rotation(s * 0.42, 4, "Y"))
        t.sq("oeil", (0, 0, 0), (0.125, 0.045, 0.05), 0.8, 0.9, n=20, m=8)
        t.boite("noir", (0, -0.047, 0), (0.022, 0.02, 0.088), ch=0.006)
        t.tirer()
        lame(t, A, [tuple(c + V((s * 0.02, -0.34, -0.03))), tuple(c + V((s * 0.17, -0.12, 0.07))), tuple(c + V((s * 0.23, 0.2, 0.2))), tuple(c + V((s * 0.2, 0.62, 0.42))), tuple(c + V((s * -0.02, 0.3, 0.22))), tuple(c + V((s * -0.05, -0.1, 0.13)))], 0.06)
        lame(t, "alu", [tuple(c + V((s * 0.04, -0.22, -0.13))), tuple(c + V((s * 0.13, 0.0, -0.12))), tuple(c + V((s * 0.12, 0.3, -0.02))), tuple(c + V((s * 0.03, 0.1, -0.16)))], 0.03)
        for k in range(3):
            o = T.pt(-0.12 + k * 0.15, math.radians(26 if s > 0 else 154), 0.1)
            t.sphere("oeil", tuple(o), 0.032, 10, 6)
            t.cyl("noir", tuple(o - V((s * 0.05, 0, 0))), tuple(o), 0.05, n=10)
        # naseau : tuyère ourlée
        o = T.pt(-1.7, math.radians(48 if s > 0 else 132), 0.05)
        d = V((s * 0.55, -0.7, 0.45)).normalized()
        t.cyl("acier", tuple(o - d * 0.06), tuple(o + d * 0.05), 0.1, 0.085, n=16)
        t.cyl("four", tuple(o + d * 0.045), tuple(o + d * 0.055), 0.06, n=14)
        # ramure : merrain annelé et quatre andouillers
        b0, b1, b2, b3, b4 = V((s * 0.32, 0.12, 0.62)), V((s * 0.46, 0.55, 0.98)), V((s * 0.74, 1.05, 1.3)), V((s * 0.86, 1.7, 1.42)), V((s * 0.72, 2.5, 1.74))
        t.tuyau("noir", [b0 - V((0, 0.1, 0.12)), b0, b1], 0.15, 12)
        for u0, u1, r0, r1 in ((b0, b1, 0.155, 0.13), (b1, b2, 0.13, 0.105), (b2, b3, 0.105, 0.08), (b3, b4, 0.08, 0.006)):
            m_ = 5
            for k in range(m_):
                p0, p1 = u0.lerp(u1, k / m_), u0.lerp(u1, (k + 0.92) / m_)
                ra, rb = r0 + (r1 - r0) * k / m_, r0 + (r1 - r0) * (k + 1) / m_
                t.cyl(A if k % 2 else "alu", p0, p1, ra * 1.06, rb, n=11)
        for o, d, L, ra in ((b1, V((s * 0.75, 0.1, 0.5)), 0.75, 0.085), (b1.lerp(b2, 0.55), V((s * -0.15, -0.15, 1.0)), 0.62, 0.075), (b2, V((s * 0.8, 0.7, 0.35)), 0.8, 0.07), (b3, V((s * 0.7, 0.8, -0.1)), 0.62, 0.055)):
            d = d.normalized()
            k_ = o + d * L * 0.55 + V((0, 0.05, 0.03))
            t.tuyau("alu", [o, o + d * L * 0.3, k_], ra, 9)
            t.cyl("alu", k_ - d * 0.01, k_ + (d + V((0, 0.5, 0.35))).normalized() * L * 0.55, ra * 0.98, 0.004, n=9)
        for o in (b1, b2, b3):
            t.sphere("plasma", tuple(o), 0.128 - 0.02 * (o == b3), 12, 8)
        # collerette : sept lames en éventail, membrane de câbles
        base = V((s * 0.6, 0.45, 0.05))
        pr = None
        for k in range(7):
            a = math.radians(62 - k * 24)
            d = V((s * math.cos(a) * 0.95, 0.62, math.sin(a))).normalized()
            L = (1.05, 1.3, 1.45, 1.4, 1.2, 0.95, 0.75)[k]
            x = d.cross(V((0, 1, 0))).normalized() * 0.105
            o = base + V((0, 0, math.sin(a) * 0.3))
            lame(t, A if k % 2 == 0 else "acier", [tuple(o - x), tuple(o + d * L * 0.55 - x * 1.35), tuple(o + d * L), tuple(o + d * L * 0.5 + x * 1.35), tuple(o + x)], 0.045, ("neon_v", (1,)))
            m_ = o + d * L * 0.62
            if pr is not None:
                t.cable([pr, (pr + m_) / 2 - d * 0.1, m_], 0.014)
            pr = m_
        # crocs : deux rangs, canines démesurées
        for k in range(12):
            y = -0.62 - k * 0.112
            o = T.pt(y, math.radians(-40 if s > 0 else 220), -0.02)
            L = 0.46 if k == 9 else (0.34 if k in (2, 5) else 0.17 + 0.05 * (k % 2))
            t.cyl("acier", tuple(o + V((0, 0, 0.05))), tuple(o - V((0, 0, 0.015))), 0.05, 0.046, n=8)
            t.tuyau("os", [o, o + V((s * 0.012, -0.01, -L * 0.5))], 0.04, 8)
            t.cyl("os", tuple(o + V((s * 0.012, -0.01, -L * 0.48))), tuple(o + V((s * -0.02, 0.05, -L))), 0.04, 0.002, n=8)
            if k % 2:
                i_ = T.pt(y, math.radians(-62 if s > 0 else 242), -0.03)
                t.cyl("os", tuple(i_), tuple(i_ - V((0, 0, 0.13))), 0.026, 0.002, n=6)
        t.cable([(s * 0.42, 0.6, -0.2), (s * 0.62, 0.25, -0.42), (s * 0.44, -0.3, -0.24)], 0.05)
        t.cable([(s * 0.36, 0.66, -0.28), (s * 0.5, 0.3, -0.5), (s * 0.36, -0.2, -0.3)], 0.035, "acier")
        t.verin((s * 0.5, 0.5, -0.12), (s * 0.44, -0.2, -0.26), 0.05)
        # moustaches de câble tressé, lestées d'une diode
        w = [(s * 0.3, -1.7, 0.0), (s * 0.75, -1.85, 0.12), (s * 1.1, -1.2, -0.12), (s * 1.35, -0.35, 0.12), (s * 1.75, 0.55, -0.05), (s * 1.95, 1.4, 0.15)]
        t.cable(w, 0.03)
        t.sphere("plasma", w[-1], 0.055, 10, 6)
        t.marque(11, tuple(T.pt(0.3, 0.12 if s > 0 else math.pi - 0.12, 0.24)), (s, 0, 0), (0, 0, 1), 0.3, "marquage")
    # crinière : trois rangs de lames sur la nuque
    for rang in range(3):
        for k in range(-3, 4):
            a = math.radians(90 - k * 17)
            d = V((math.cos(a) * 0.8, 1.0, math.sin(a) * (0.62 - rang * 0.12))).normalized()
            o = V((math.cos(a) * 0.55, 0.3 + rang * 0.2, 0.14 + math.sin(a) * 0.5))
            x = d.cross(V((math.cos(a), 0, math.sin(a)))).normalized() * 0.075
            L = 1.15 - abs(k) * 0.12 - rang * 0.12
            lame(t, "alu" if (k + rang) % 2 else A, [tuple(o - x), tuple(o + d * L * 0.4 - x), tuple(o + d * L), tuple(o + d * L * 0.4 + x), tuple(o + x)], 0.035)
    # palais, gorge : le canon à plasma
    t.sq("four", (0, -0.35, -0.03), (0.21, 0.2, 0.13), 0.6, 0.8, n=20)
    for k in range(4):
        t.cyl("acier", (0, -0.5 - k * 0.09, -0.06), (0, -0.54 - k * 0.09, -0.06), 0.2 - k * 0.02, n=20, bouts=False)
    t.cyl("plasma", (0, -0.52, -0.06), (0, -0.53, -0.06), 0.15, n=18)
    r.append(t)

    m = P("machoire", (0, -0.1, -0.12), ech=E * 1.1)
    M = Tete([(0.15, -0.12, 0.44, 0.1, 0.24), (-0.3, -0.13, 0.42, 0.08, 0.26), (-0.8, -0.13, 0.33, 0.07, 0.2), (-1.35, -0.1, 0.27, 0.07, 0.17), (-1.62, -0.07, 0.22, 0.07, 0.17), (-1.76, -0.05, 0.1, 0.05, 0.08)])
    M.peau(m, "noir", 0, 360, 0.15, -1.76, -0.02, n=26, m=18)
    M.peau(m, A, 196, 344, 0.1, -0.62, 0.02, haut=0.04, n=14)
    M.peau(m, A, 200, 340, -0.58, -1.2, 0.03, haut=0.04, n=14)
    M.peau(m, "acier", 205, 335, -1.16, -1.72, 0.03, haut=0.03, n=12)
    m.sq("cable_r", (0, -0.75, -0.05), (0.15, 0.62, 0.05), 0.6, 0.7, n=18, m=8)                       # langue
    m.cyl("plasma", (0, 0.0, -0.05), (0, -0.3, -0.05), 0.13, 0.09, n=14)
    for s in (-1, 1):
        m.axe((s * 0.46, 0, 0), 0.18, 0.18)
        m.verin((s * 0.52, 0.25, -0.18), (s * 0.42, -0.5, -0.24), 0.05)
        for k in range(11):
            y = -0.45 - k * 0.112
            o = M.pt(y, math.radians(38 if s > 0 else 142), -0.02)
            L = 0.4 if k == 10 else (0.28 if k in (3, 6) else 0.14 + 0.04 * (k % 2))
            m.cyl("acier", tuple(o - V((0, 0, 0.05))), tuple(o + V((0, 0, 0.01))), 0.046, 0.042, n=8)
            m.cyl("os", tuple(o), tuple(o + V((s * 0.01, 0.03, L))), 0.037, 0.002, n=8)
        for k in range(4):                                # barbe de lames sous le menton
            o = M.pt(-1.5 + k * 0.34, math.radians(292 if s > 0 else 248), 0.03)
            L = 0.62 - k * 0.09
            lame(m, "alu" if k % 2 else A, [tuple(o + V((0, -0.08, 0))), tuple(o + V((s * 0.03, 0.12, -L * 0.6))), tuple(o + V((s * 0.05, 0.42, -L))), tuple(o + V((0, 0.2, -0.1)))], 0.03)
        lame(m, A, [(s * 0.44, 0.1, -0.1), (s * 0.62, 0.2, -0.3), (s * 0.78, 0.75, -0.52), (s * 0.5, 0.3, -0.38)], 0.045, ("neon_v", (1,)))
    r.append(m)

    # pattes : cuisse, avant-bras, quatre serres, d'un seul tenant (elles sont pliées en vol)
    for s, n in ((-1, "g"), (1, "d")):
        p = P("patte_" + n, ech=E * 0.9)
        p.axe((0, 0, 0), 0.32, 0.42)
        p.pousser(Matrix.Rotation(-0.5, 4, "X"))
        p.sq("noir", (s * 0.12, 0, -0.55), (0.15, 0.18, 0.62), 0.5, 0.7, n=20)
        p.sq(A, (s * 0.15, -0.02, -0.5), (0.22, 0.29, 0.48), 0.45, 0.5, n=28)
        for k in range(3):                                # écailles de cuisse
            z = -0.2 - k * 0.27
            lame(p, "alu" if k == 1 else A, [(s * 0.3, -0.26, z + 0.16), (s * 0.44, -0.02, z + 0.12), (s * 0.3, 0.26, z + 0.16), (s * 0.36, 0.16, z - 0.12), (s * 0.44, 0.0, z - 0.3), (s * 0.36, -0.18, z - 0.12)], 0.05)
        p.verin((s * 0.12, 0.29, -0.15), (s * 0.12, 0.26, -1.0), 0.065)
        p.cable([(s * 0.02, 0.24, -0.1), (s * -0.08, 0.34, -0.55), (s * 0.02, 0.24, -1.0)], 0.035)
        p.tirer()
        c = V((s * 0.12, -0.52, -0.98))
        p.axe(tuple(c), 0.22, 0.38)
        lame(p, A, [tuple(c + V((0, 0.1, 0.12))), tuple(c + V((s * 0.05, 0.5, 0.36))), tuple(c + V((s * 0.02, 0.3, 0.02))), tuple(c + V((0, 0.12, -0.12)))], 0.06)   # éperon du coude
        p.pousser(Matrix.Translation(c) @ Matrix.Rotation(0.75, 4, "X"))
        p.sq("noir", (0, 0, -0.45), (0.12, 0.15, 0.5), 0.5, 0.6, n=18)
        p.sq(A, (0, 0.03, -0.42), (0.17, 0.2, 0.42), 0.45, 0.5, n=26)
        p.verin((0, -0.22, -0.1), (0, -0.17, -0.85), 0.05)
        p.cyl("plasma", (0, 0, -0.83), (0, 0, -0.87), 0.15, n=16)
        for k in range(-1, 3):
            a = k * 0.6 if k < 2 else math.pi
            d = V((math.sin(a), -math.cos(a), 0))
            o = V((0, 0, -0.92))
            j = [o, o + d * 0.3 + V((0, 0, 0.02)), o + d * 0.52 + V((0, 0, -0.2))]
            for q0, q1, ra in ((j[0], j[1], 0.095), (j[1], j[2], 0.08)):
                p.cyl("acier", q0, q1, ra, ra * 0.86, n=10)
                p.sphere("alu", tuple(q1), ra * 0.98, 10, 6)
            l_ = d * 0.09
            x = d.cross(V((0, 0, 1))) * 0.06
            g0 = j[2]
            for sgn in (1, -1):                           # serre en faucille
                f = [g0 + l_ * 0.9, g0 + d * 0.26 + V((0, 0, -0.24)), g0 + d * 0.2 + V((0, 0, -0.62)), g0 + d * 0.06 + V((0, 0, -0.3)), g0 - l_ * 0.9]
                ce = sum(f, V((0, 0, 0))) / 5 + x * sgn
                for i in range(5):
                    u, v = f[i], f[(i + 1) % 5]
                    nn = (u - ce).cross(v - ce)
                    p.poly("os", [ce, u, v] if nn.dot(x * sgn) > 0 else [ce, v, u])
        p.tirer()
        r.append(p)

    # ailes : épaule, longeron coudé, poignet griffu, dix rémiges doublées d'un rang de couvertures
    for s, n in ((-1, "g"), (1, "d")):
        w = P("aile_" + n, ech=E)
        w.axe((0, 0, 0), 0.38, 0.54, (0, 1, 0))
        c0, c1, c2 = V((0, 0, 0)), V((s * 1.8, -0.45, 0.6)), V((s * 5.0, 0.3, 0.2))
        w.tuyau("noir", [c0, c1], 0.15, 12)
        for k in range(3):
            w.cyl(A, c0.lerp(c1, 0.12 + k * 0.29), c0.lerp(c1, 0.37 + k * 0.29), 0.25 - k * 0.02, 0.2 - k * 0.02, n=14)
        w.sphere("acier", tuple(c1), 0.29, 18, 12)
        w.cyl("plasma", c1 + V((0, -0.31, 0)), c1 + V((0, 0.31, 0)), 0.15, n=16)
        w.tuyau("noir", [c1, c2], 0.09, 10)
        for k in range(5):
            w.cyl(A if k % 2 == 0 else "acier", c1.lerp(c2, 0.05 + k * 0.19), c1.lerp(c2, 0.22 + k * 0.19), 0.17 - k * 0.018, 0.14 - k * 0.018, n=12)
        w.verin(c0 + V((s * 0.3, -0.3, 0)), c1 + V((0, -0.26, -0.05)), 0.08)
        w.verin(c0 + V((s * 0.4, 0.26, 0.1)), c1 + V((s * -0.1, 0.24, 0.05)), 0.06)
        w.verin(c1 + V((s * 0.1, -0.24, 0)), c1.lerp(c2, 0.5) + V((0, -0.16, 0)), 0.05)
        w.cable([c0, c0.lerp(c1, 0.5) + V((0, 0.2, -0.3)), c1, c1.lerp(c2, 0.4) + V((0, 0.1, -0.25)), c1.lerp(c2, 0.8)], 0.04)
        for k in (-1, 0, 1):                              # griffes du poignet
            d = V((s * (0.25 + 0.3 * k), -1, 0.5)).normalized()
            w.cyl("acier", c1 + d * 0.2, c1 + d * 0.42, 0.075, 0.06, n=9)
            w.cyl("os", c1 + d * 0.4, c1 + d * 0.85 + V((0, 0, -0.22)), 0.06, 0.003, n=9)
        fusee(w, c1 + V((0, 0.26, -0.08)), 0.22, (0, 1, 0), "acier", "plasma")
        fusee(w, c1.lerp(c2, 0.45) + V((0, 0.16, -0.06)), 0.14, (0, 1, 0), "acier", "plasma")
        def penne(u, L, e, z, mat, feu):
            o = c0.lerp(c1, 0.3 + u * 1.4) if u < 0.5 else c1.lerp(c2, (u - 0.5) * 2)
            o = o + V((0, 0, z))
            d = V((s * (0.05 + 1.0 * u ** 1.3), 1.0 - 0.5 * u, -0.1)).normalized()
            x = d.cross(V((0, 0, 1))).normalized() * e
            w.cyl("noir", o, o + d * L * 0.3, 0.05, 0.035, n=7)
            pts = [o + d * L * 0.1 - x * 0.4, o + d * L * 0.3 - x, o + d * L * 0.82 - x * 0.75, o + d * L, o + d * L * 0.86 + x * 0.9, o + d * L * 0.3 + x, o + d * L * 0.1 + x * 0.4]
            lame(w, mat, pts, 0.045)
            w.cyl("alu", o + d * L * 0.12 + V((0, 0, 0.045)), o + d * L * 0.94, 0.028, 0.006, n=6)   # rachis
            if feu:
                w.cyl("plasma", pts[4], pts[3], 0.022, 0.008, n=5)
                w.cyl("plasma", pts[5], pts[4], 0.022, n=5)
        for k in range(11):
            u = k / 10
            penne(u, 2.1 + 1.9 * math.sin(u * math.pi * 0.72), 0.24, 0.0, A if k % 3 else "acier", True)
        for k in range(12):
            u = k / 11.5
            penne(u, 1.0 + 0.7 * math.sin(u * math.pi * 0.75), 0.19, 0.1, "acier" if k % 2 else "alu", False)
        r.append(w)
    return r


MODELES = {"limier": limier, "milicien": milicien, "guetteur": guetteur, "tisseuse": tisseuse, "boulet": boulet, "echassier": echassier, "colosse": colosse, "dragon": dragon}
os.makedirs(OUT, exist_ok=True)
seul = os.environ.get("SEUL", "")
for nom, f in MODELES.items():
    if seul and nom not in seul.split(","):
        continue
    vider()
    l = f()
    tri = sum(len(q) - 2 for p in l for q in p.f)
    for p in l:
        p.fin()
    exporter(os.path.join(OUT, nom + ".glb"))
    print("MODELE", nom, len(l), "pieces", tri, "triangles")
