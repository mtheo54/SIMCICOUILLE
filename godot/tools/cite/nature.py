# La nature de la ville du dessous : champignons géants, cristaux, roches, glace, portes rouges, bambous, pylônes, carcasses de machines.
#   blender -b --factory-startup --python tools/cite/nature.py -- assets/cite/modeles
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from base import *
from mathutils import noise
OUT = sys.argv[sys.argv.index("--") + 1]


def maille(p, mat, vs, fs, lisse=True):
    """maillage à sommets partagés ; UV en mètres sur l'axe dominant de chaque face"""
    T = p.pile[-1]
    b = len(p.v)
    p.v += [tuple(T @ Vector(v)) for v in vs]
    for f in fs:
        a, c, d = (Vector(vs[i]) for i in f[:3])
        n = (c - a).cross(d - a)
        k = max(range(3), key=lambda i: abs(n[i]))
        p.f.append(tuple(b + i for i in f))
        p.uv += [((vs[i][0], vs[i][1]) if k == 2 else ((vs[i][0], vs[i][2]) if k == 1 else (vs[i][1], vs[i][2]))) for i in f]
        p.m.append(p._mat(mat))
        p.lisse.append(lisse)


def ico(n):
    import bmesh
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=n, radius=1.0)
    vs = [v.co.copy() for v in bm.verts]
    fs = [tuple(v.index for v in f.verts) for f in bm.faces]
    bm.free()
    return vs, fs


def roche(nom, t, plans=16, n=4, grain=0.12, couche=0.0):
    """bloc taillé : une boule rabotée par des plans au hasard, puis érodée"""
    p = Piece(nom)
    g = Vector((R.uniform(0, 90), R.uniform(0, 90), 0))
    pl = []
    for k in range(plans):
        d = Vector((R.gauss(0, 1), R.gauss(0, 1), R.gauss(0, 0.7))).normalized()
        pl.append((d, R.uniform(0.55, 0.86)))

    def forme(v):
        v = v.copy()
        for d, h in pl:
            e = v.dot(d) - h
            if e > 0:
                v -= d * e
        q = Vector((v.x * t[0], v.y * t[1], v.z * t[2]))
        m = max(t)
        q += v * m * grain * (noise.fractal(q / m * 2.2 + g, 1.0, 2.0, 4) + 0.35 * noise.noise(q / m * 9 + g))
        if couche:
            q.x *= 1 + couche * math.sin(q.z * 2.1 + noise.noise(q * 0.4) * 2)
            q.y *= 1 + couche * math.sin(q.z * 2.1 + 1 + noise.noise(q * 0.4) * 2)
        return q + Vector((0, 0, t[2] * 0.45))
    vs, fs = ico(n)
    maille(p, "roche", [forme(v) for v in vs], fs)
    cs, cf = ico(2)
    P = [forme(v) for v in cs]
    for f in cf:
        p.col_poly([P[i] for i in f])
    return p


def fleche(nom, h, r, lobes=3):
    """aiguille du canyon : colonne érodée, strates en creux, tête plus large"""
    p = Piece(nom)
    g = R.uniform(0, 90)
    l, c = [], []
    n, m = 34, 28
    dx, dy = R.uniform(-0.1, 0.1), R.uniform(-0.1, 0.1)
    for i in range(n + 1):
        u = i / n
        z = u * (h + 3) - 3
        prof = (1.35 - 0.95 * u ** 0.6 + 0.34 * math.exp(-((u - 0.86) / 0.09) ** 2)) * (1 if u < 0.97 else 0.62)
        st = 1 + 0.1 * math.sin(z * 1.7 + g) + 0.06 * math.sin(z * 4.3)
        a = []
        for k in range(m):
            t = k * math.tau / m
            q = Vector((math.cos(t) * 1.3, math.sin(t) * 1.3, z * 0.12 + g))
            e = r * prof * st * (1 + 0.32 * noise.fractal(q, 1.0, 2.0, 4) + 0.1 * math.cos(lobes * t + z * 0.1))
            a.append((math.cos(t) * e + dx * z, math.sin(t) * e + dy * z, z))
        l.append(a)
        if i % 6 == 0 or i == n:
            c.append(a[::4])
    vs = [q for a in l for q in a] + [(dx * h, dy * h, h + 0.4)]
    fs = [(i * m + k, i * m + (k + 1) % m, (i + 1) * m + (k + 1) % m, (i + 1) * m + k) for i in range(n) for k in range(m)]
    fs += [(n * m + k, n * m + (k + 1) % m, len(vs) - 1) for k in range(m)]
    maille(p, "roche", vs, fs)
    for a, b in zip(c, c[1:]):
        for k in range(len(a)):
            j = (k + 1) % len(a)
            p.col_poly([a[k], a[j], b[j], b[k]])
    p.col_poly(c[-1])
    return p


def arche(nom, L, H, e):
    """pont de pierre : tube irrégulier le long d'un arc"""
    p = Piece(nom)
    l, c = [], []
    n, m = 40, 22
    for i in range(n + 1):
        a = math.pi * (i / n) * 1.12 - 0.06 * math.pi
        o = Vector((-math.cos(a) * L / 2, math.sin(a * 2) * 1.2, math.sin(a) * H - 1.0))
        d = Vector((math.sin(a) * L / 2, 0, math.cos(a) * H)).normalized()
        u, w = Vector((0, 1, 0)), d.cross(Vector((0, 1, 0)))
        ep = e * (1.0 + 0.95 * abs(math.cos(a)) ** 2.2)
        an = []
        for k in range(m):
            t = k * math.tau / m
            q = o + (u * math.cos(t) * 1.15 + w * math.sin(t)) * ep
            q += (q - o) * (0.42 * noise.fractal(q * 0.17 + Vector((7, 3, 1)), 1.0, 2.0, 4) + 0.07 * math.sin(q.z * 2.0))
            an.append(tuple(q))
        l.append(an)
        if i % 4 == 0:
            c.append(an[::3])
    vs = [q for a in l for q in a]
    fs = [(i * m + k, (i + 1) * m + k, (i + 1) * m + (k + 1) % m, i * m + (k + 1) % m) for i in range(n) for k in range(m)]
    maille(p, "roche", vs, [f[::-1] for f in fs])
    for a, b in zip(c, c[1:]):
        for k in range(len(a)):
            j = (k + 1) % len(a)
            p.col_poly([a[k], a[j], b[j], b[k]])
    return p


def champi(nom, pieds):
    """champignons : pied courbe et renflé, chapeau festonné, lamelles qui luisent dessous ; pieds : [x, y, hauteur, rayon du chapeau]"""
    p = Piece(nom)
    for x, y, h, rc in pieds:
        rp = rc * 0.13 + 0.02
        px, py = R.uniform(-0.12, 0.12) * h, R.uniform(-0.12, 0.12) * h
        g = R.uniform(0, 50)
        l = []
        n, m = 12, 14
        for i in range(n + 1):
            u = i / n
            e = rp * (1.0 + 1.3 * math.exp(-u * 7) + 0.25 * math.sin(u * 3.1) + 0.25 * u ** 3)
            c = Vector((x + px * u * u, y + py * u * u, -0.3 + (h + 0.3) * u))
            l.append([tuple(c + Vector((math.cos(t), math.sin(t), 0)) * e * (1 + 0.07 * math.sin(6 * t + u * 5 + g))) for t in (k * math.tau / m for k in range(m))])
        p.grille("champi_pied", l, ferme=True)
        o = Vector((x + px, y + py, h))
        # collerette
        p.grille("champi_pied", [[tuple(o + Vector((math.cos(t) * a, math.sin(t) * a, z + 0.04 * rc * math.sin(9 * t)))) for t in (k * math.tau / 27 for k in range(27))] for a, z in ((rp * 2.4, -rc * 0.42), (rp * 1.15, -rc * 0.24))], ferme=True)
        m = 36
        ht = rc * R.uniform(0.42, 0.62)
        fest = lambda t, u: 1 + (0.05 * math.sin(5 * t + g) + 0.035 * math.sin(11 * t + g * 2)) * u
        cap = []
        for i in range(13):
            u = 1 - i / 12
            a = u * math.pi * 0.53
            cap.append([tuple(o + Vector((math.cos(t) * math.sin(a) * rc * fest(t, u), math.sin(t) * math.sin(a) * rc * fest(t, u), math.cos(a) * ht - rc * 0.05 + 0.05 * rc * math.sin(5 * t + g) * u * u))) for t in (k * math.tau / m for k in range(m))])
        p.grille("champi_chapeau", cap, ferme=True, uv=lambda i, j: (j / 36.0, i / 12.0))
        des = []
        for i in range(6):
            u = i / 5
            rr = rc * (0.995 - 0.86 * u)
            des.append([tuple(o + Vector((math.cos(t) * rr * fest(t, 1 - u), math.sin(t) * rr * fest(t, 1 - u), math.cos(math.pi * 0.53) * ht - rc * 0.05 + 0.05 * rc * math.sin(5 * t + g) * (1 - u) ** 2 + rc * 0.09 * math.sin(u * math.pi * 0.6)))) for t in (k * math.tau / m for k in range(m))])
        p.grille("lamelle", [q[::-1] for q in des], ferme=True, uv=lambda i, j: (j / 36.0, i / 5.0))
        if h > 3:
            p.col((x + px * 0.2, y + py * 0.2, h * 0.45), (rp * 2.4, rp * 2.4, h))
            k = 10
            for (ra, za), (rb, zb) in (((rc * 0.97, -rc * 0.05), (rc * 0.72, ht * 0.62)), ((rc * 0.72, ht * 0.62), (rc * 0.02, ht - rc * 0.05))):
                for q in range(k):
                    t0, t1 = q * math.tau / k, (q + 1) * math.tau / k
                    p.col_poly([tuple(o + Vector((math.cos(t) * r_, math.sin(t) * r_, z_))) for t, r_, z_ in ((t0, ra, za), (t1, ra, za), (t1, rb, zb), (t0, rb, zb))])
    return p


def aiguilles(nom, mat, n, h, r, etale, tete=0.75, cotes=6):
    """bouquet de prismes : cristaux ou glace"""
    p = Piece(nom)
    for k in range(n):
        a = k * 2.4 + R.uniform(-0.4, 0.4)
        f = 0 if k == 0 else math.sqrt(k / n)
        d = Vector((math.cos(a) * etale * f, math.sin(a) * etale * f, 1)).normalized()
        L = h * (1 - 0.62 * f) * R.uniform(0.75, 1.1)
        rr = r * (1 - 0.45 * f) * R.uniform(0.7, 1.15)
        o = Vector((math.cos(a) * r * 2.1 * f, math.sin(a) * r * 2.1 * f, -0.4))
        u = d.orthogonal().normalized()
        w = d.cross(u)
        t0 = R.uniform(0, 1)
        ir = [R.uniform(0.75, 1.15) for _ in range(cotes)]
        an = lambda z, e: [tuple(o + d * z + (u * math.cos(t0 + j * math.tau / cotes) + w * math.sin(t0 + j * math.tau / cotes)) * rr * e * ir[j]) for j in range(cotes)]
        A, B = an(0, 1.0), an(L * tete, 0.92 if mat == "cristal" else 0.6)
        S = tuple(o + d * L + (u * R.uniform(-0.3, 0.3) + w * R.uniform(-0.3, 0.3)) * rr)
        for j in range(cotes):
            i = (j + 1) % cotes
            p.poly(mat, [A[j], A[i], B[i], B[j]], [(j, 0), (j + 1, 0), (j + 1, L * tete / h), (j, L * tete / h)])
            p.poly(mat, [B[j], B[i], S], [(j, L * tete / h), (j + 1, L * tete / h), (j + 0.5, L / h)])
            if h > 2:
                p.col_poly([A[j], A[i], B[i], B[j]])
                p.col_poly([B[j], B[i], S])
    return p


def torii():
    p = Piece("torii")
    for x in (-5.3, 5.3):
        p.cyl("beton_use", (x, 0, -1.5), (x, 0, 0.5), 0.75, 0.62, n=16)
        p.cyl("rouge", (x * 1.02, 0, 0.45), (x * 0.955, 0, 8.6), 0.42, 0.36, n=18)
        p.col((x * 0.985, 0, 4.0), (0.9, 0.9, 9.5))
    p.boite("rouge", (0, 0, 7.0), (12.6, 0.42, 0.6), ch=0.04)
    p.boite("rouge", (0, 0, 7.85), (0.7, 0.3, 1.2))
    for mat, z, e, h in (("rouge", 8.75, 0.62, 0.55), ("noir", 9.22, 0.95, 0.4)):
        l = []
        for i in range(17):
            u = i / 8 - 1
            y, zz = e / 2, z + 0.75 * abs(u) ** 3
            x = u * 7.4
            l.append([(x, -y, zz - h / 2), (x, -y, zz + h / 2), (x, y, zz + h / 2), (x, y, zz - h / 2)])
        p.grille(mat, l, ferme=True, lisse=False)
        p.poly(mat, l[0])
        p.poly(mat, l[-1][::-1])
    # corde de paille et papiers pliés
    l = [(-4.6 + i * 0.92, -0.5, 6.35 - 0.55 * math.sin(math.pi * i / 10)) for i in range(11)]
    p.tuyau("carton", l, 0.13, n=8)
    for i in (2, 4, 6, 8):
        x, y, z = l[i]
        for k in range(3):
            d = 0.16 * (1 if k % 2 else -1)
            for s in (1, -1):
                q = [(x - 0.13 + d * 0.5, y, z - 0.1 - k * 0.3), (x + 0.13 + d * 0.5, y, z - 0.1 - k * 0.3), (x + 0.13 - d * 0.5, y, z - 0.42 - k * 0.3), (x - 0.13 - d * 0.5, y, z - 0.42 - k * 0.3)]
                p.poly("papier", q[::s])
    return p


def lanterne_p():
    p = Piece("lanterne_p")
    for z0, z1, r0, r1, m in ((-0.3, 0.25, 0.55, 0.5, "beton_use"), (0.25, 1.35, 0.2, 0.17, "beton_use"), (1.35, 1.55, 0.24, 0.44, "beton_use"), (1.55, 2.0, 0.3, 0.3, "papier"), (2.0, 2.12, 0.62, 0.66, "beton_use"), (2.12, 2.45, 0.66, 0.16, "beton_use"), (2.45, 2.72, 0.1, 0.02, "beton_use")):
        p.cyl(m, (0, 0, z0), (0, 0, z1), r0, r1, n=6)
    for k in range(6):
        a = k * math.tau / 6
        p.boite("beton_use", (math.cos(a) * 0.31, math.sin(a) * 0.31, 1.77), (0.07, 0.07, 0.46))
    p.col((0, 0, 1.2), (0.6, 0.6, 2.4))
    return p


def bambou():
    p = Piece("bambou")
    for k in range(17):
        a, r = k * 2.4, 0.28 * math.sqrt(k) * 1.5
        o = Vector((math.cos(a) * r, math.sin(a) * r, -0.3))
        h = R.uniform(8, 13)
        d = Vector((math.cos(a) * 0.12 + R.uniform(-0.05, 0.05), math.sin(a) * 0.12, 1)).normalized()
        ep = R.uniform(0.05, 0.085)
        pts = []
        n = int(h / 0.55)
        l = []
        for i in range(n + 1):
            u = i / n
            c = o + d * h * u + Vector((d.x, d.y, -0.25)) * (u ** 3) * 2.2
            pts.append(c)
            for e, dz in ((0.86, -0.03), (1.12, 0.0), (0.86, 0.03)):
                l.append([(c.x + math.cos(t) * ep * e * (1 - 0.6 * u), c.y + math.sin(t) * ep * e * (1 - 0.6 * u), c.z + dz) for t in (j * math.tau / 7 for j in range(7))])
        p.grille("bambou", l, ferme=True)
        for i in range(int(n * 0.35), n + 1):
            for j in range(3):
                t = R.uniform(0, math.tau)
                u = Vector((math.cos(t), math.sin(t), R.uniform(-0.5, 0.15))).normalized()
                w = u.cross(Vector((0, 0, 1))).normalized()
                L = R.uniform(0.5, 0.95)
                q = pts[i] + u * 0.05
                p.poly("feuille_b", [tuple(q), tuple(q + u * L * 0.4 + w * 0.05), tuple(q + u * L - Vector((0, 0, L * 0.25))), tuple(q + u * L * 0.4 - w * 0.05)], [(0, 0), (0.4, 1), (1, 0.5), (0.4, 0)], lisse=True)
    p.col((0, 0, 3), (1.6, 1.6, 6))
    return p


def herbe(nom, n, h, mat, r=0.75):
    """touffe : brins courbés, un peu de lumière au bout pour les roseaux"""
    p = Piece(nom)
    for k in range(n):
        a, q = R.uniform(0, math.tau), r * math.sqrt(R.random())
        o = Vector((math.cos(a) * q, math.sin(a) * q, -0.05))
        b = R.uniform(0, math.tau)
        d = Vector((math.cos(b), math.sin(b), 0))
        w = Vector((-d.y, d.x, 0)) * h * 0.026
        H, c = h * R.uniform(0.55, 1.1), R.uniform(0.1, 0.5)
        l = []
        for i in range(5):
            u = i / 4
            z = o + Vector((0, 0, H * u)) + d * c * H * u * u
            l.append([tuple(z - w * (1 - u * 0.92)), tuple(z + w * (1 - u * 0.92))])
        p.grille(mat, l, uv=lambda i, j: (j, i / 4))
    return p


def treillis(p, mat, a0, a1, z0, z1, n, e):
    """tour en cornières : quatre montants et des croisillons"""
    c = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    at = lambda u: a0 + (a1 - a0) * u
    for x, y in c:
        p.cyl(mat, (x * a0, y * a0, z0), (x * a1, y * a1, z1), e, n=6, bouts=False)
    for i in range(n):
        u, v = i / n, (i + 1) / n
        zu, zv = z0 + (z1 - z0) * u, z0 + (z1 - z0) * v
        for k in range(4):
            x, y = c[k]
            q, w = c[(k + 1) % 4]
            p.cyl(mat, (x * at(u), y * at(u), zu), (q * at(v), w * at(v), zv), e * 0.55, n=5, bouts=False)
            p.cyl(mat, (q * at(u), w * at(u), zu), (x * at(v), y * at(v), zv), e * 0.55, n=5, bouts=False)
            p.cyl(mat, (x * at(v), y * at(v), zv), (q * at(v), w * at(v), zv), e * 0.6, n=5, bouts=False)


def pylone():
    p = Piece("pylone")
    treillis(p, "acier", 2.6, 0.9, -1.0, 20.0, 7, 0.13)
    treillis(p, "acier", 0.9, 0.5, 20.0, 30.0, 6, 0.09)
    for z, L in ((19.5, 6.5), (24.0, 5.0)):
        for s in (-1, 1):
            p.cyl("acier", (0, 0, z + 1.4), (s * L, 0, z), 0.09, n=6)
            p.cyl("acier", (0, 0.5, z), (s * L, 0, z), 0.09, n=6)
            p.cyl("acier", (0, -0.5, z), (s * L, 0, z), 0.09, n=6)
            for k in range(6):
                p.cyl("verre_noir", (s * L, 0, z - 0.25 - k * 0.2), (s * L, 0, z - 0.33 - k * 0.2), 0.2, 0.12, n=10)
    p.cyl("acier", (0, 0, 30), (0, 0, 34), 0.06, 0.03, n=6)
    p.sphere("feu_rouge", (0, 0, 34.1), 0.2, 10, 6)
    p.sphere("feu_rouge", (0.95, 0, 20.3), 0.14, 10, 6)
    for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        p.boite("beton_use", (x * 2.6, y * 2.6, -0.2), (1.2, 1.2, 1.2), ch=0.08)
    p.boite("plaque", (0, -2.7, 1.3), (1.4, 0.6, 1.9), ch=0.05)
    p.boite("neon_c", (0, -3.02, 1.8), (0.8, 0.03, 0.07))
    p.col((0, 0, 9), (4.4, 4.4, 20))
    return p


def antenne():
    p = Piece("antenne")
    p.extrusion("beton_use", [(math.cos(k * math.tau / 8) * 3.2, math.sin(k * math.tau / 8) * 3.2) for k in range(8)], -1.5, 0.7, haut="beton_use", dur=True)
    p.cyl("peint", (0, 0, 0.7), (0, 0, 5.2), 1.15, 0.85, n=20)
    p.col((0, 0, 3), (2.2, 2.2, 5))
    p.boite("peint", (0, 0, 5.8), (2.4, 1.5, 1.8), ch=0.12)
    p.pousser(Matrix.Translation((0, 0, 6.6)) @ Matrix.Rotation(0.75, 4, "X"))
    f = lambda r_: 0.085 * r_ * r_
    for s, dz in ((1, 0.0), (-1, -0.12)):
        l = [[(math.cos(t) * q, math.sin(t) * q, f(q) + 0.9 + dz) for t in (k * math.tau / 40 for k in range(40))] for q in (0.3, 1.2, 2.2, 3.2, 4.2, 5.2)]
        p.grille("peint", l if s > 0 else [a[::-1] for a in l], ferme=True)
    for k in range(20):
        t = k * math.tau / 20
        p.tuyau("acier", [(math.cos(t) * q, math.sin(t) * q, f(q) + 0.72) for q in (0.5, 2.0, 3.6, 5.2)], 0.05, n=5)
    p.tuyau("acier", [(math.cos(k * math.tau / 40) * 5.2, math.sin(k * math.tau / 40) * 5.2, f(5.2) + 0.85) for k in range(41)], 0.09, n=6)
    for k in range(3):
        t = k * math.tau / 3
        p.cyl("acier", (math.cos(t) * 4.6, math.sin(t) * 4.6, f(4.6) + 0.9), (0, 0, 6.2), 0.05, n=6)
    p.cyl("blindage_n", (0, 0, 5.7), (0, 0, 6.7), 0.32, 0.22, n=14)
    p.sphere("feu_rouge", (0, 0, 6.85), 0.13, 10, 6)
    p.col((0, 0, 2.2), (6.5, 6.5, 1.6))
    p.tirer()
    return p


def borne_data():
    """monolithe : une balise du réseau, plantée là avant la ville"""
    p = Piece("borne_data")
    c = [(-0.9, -0.45), (0.9, -0.45), (0.9, 0.45), (-0.9, 0.45)]
    p.extrusion("blindage_n", c, -0.8, 5.4, 0.72, haut="blindage_n")
    p.extrusion("beton_use", [(x * 1.7, y * 2.1) for x, y in c], -0.8, 0.25, 0.94, haut="beton_use")
    for k in range(9):
        z = 0.8 + k * 0.48
        e = 1 - 0.28 * (z + 0.8) / 6.2
        w = R.choice((0.5, 0.9, 1.2))
        x = R.uniform(-0.8 * e + w / 2, 0.8 * e - w / 2)
        for s in (-1, 1):
            p.boite("neon_c" if k % 3 else "neon_v", (x, s * (0.45 * e + 0.005), z), (w, 0.03, 0.045))
    p.boite("neon_c", (0, 0, 5.42), (0.9, 0.36, 0.04))
    p.col((0, 0, 2.6), (1.7, 0.9, 5.6))
    return p


def tuyau_g():
    p = Piece("tuyau_g")
    n = 28
    an = lambda y, r_: [(math.cos(k * math.tau / n) * r_, y, math.sin(k * math.tau / n) * r_ + 1.2) for k in range(n)]
    ys = [-8, -7.7, -7.7, -2.7, -2.7, -2.3, -2.3, 2.6, 2.6, 3.0, 3.0, 8]
    rs = [1.95, 1.95, 1.7, 1.7, 1.95, 1.95, 1.7, 1.7, 1.95, 1.95, 1.7, 1.7]
    p.grille("rouille", [an(y, r_) for y, r_ in zip(ys, rs)], ferme=True, lisse=False)
    p.grille("rouille", [an(y, 1.58)[::-1] for y in (-8, 0, 8)], ferme=True)
    for y, r_, s in ((-8, 1.95, 1), (8, 1.7, -1)):
        a, b = an(y, r_), an(y, 1.58)
        for k in range(n):
            j = (k + 1) % n
            p.poly("acier", [a[k], a[j], b[j], b[k]][::s])
    for k in range(10):
        a, b = an(-8, 1.7)[::3], an(8, 1.7)[::3]
        i, j = k % len(a), (k + 1) % len(a)
        p.col_poly([a[i], a[j], b[j], b[i]])
    return p


def bout_de_machine(p, o, t, rot):
    p.pousser(Matrix.Translation(o) @ rot)
    k = R.randint(0, 6)
    m = R.choice(("rouille", "tole_r", "acier", "blindage", "blindage_o", "peint", "fonte", "tole", "chantier"))
    if k == 0:
        p.boite(m, (0, 0, 0), (t * 1.6, t * 1.1, t * 0.16), ch=0.02)
    elif k == 1:
        p.cyl(m, (0, 0, -t), (0, 0, t), t * 0.16, n=10)
        p.cyl("fonte", (0, 0, -t * 0.2), (0, 0, t * 0.2), t * 0.26, n=10)
    elif k == 2:
        p.boite(m, (0, 0, 0), (t * 0.9, t * 0.7, t * 0.6), ch=t * 0.08)
        p.cyl("fonte", (0, 0, 0), (0, t * 0.6, 0), t * 0.22, n=12)
    elif k == 3:
        for a in range(10):                      # roue dentée
            c = a * math.tau / 10
            p.pousser(Matrix.Rotation(c, 4, "Z"))
            p.boite(m, (t * 0.62, 0, 0), (t * 0.3, t * 0.2, t * 0.2))
            p.tirer()
        p.cyl(m, (0, 0, -t * 0.1), (0, 0, t * 0.1), t * 0.55, n=20)
    elif k == 4:
        p.tuyau("noir", [(math.cos(a * 0.9) * t * 0.6, math.sin(a * 0.9) * t * 0.6, a * t * 0.12) for a in range(9)], t * 0.06, n=6)
    elif k == 5:
        p.boite(m, (0, 0, 0), (t * 2.4, t * 0.2, t * 0.2))
        p.boite(m, (0, 0, t * 0.15), (t * 2.4, t * 0.34, t * 0.04))
        p.boite(m, (0, 0, -t * 0.15), (t * 2.4, t * 0.34, t * 0.04))
    else:
        p.sphere(m, (0, 0, 0), t * 0.5, 14, 8)
        p.cyl("verre_noir", (t * 0.4, 0, 0), (t * 0.53, 0, 0), t * 0.2, n=12)
    p.tirer()


def ferraille(nom, r, h, n):
    p = Piece(nom)
    vs, fs = ico(3)
    maille(p, "rouille", [(v.x * r * 0.86 * (1 + 0.2 * noise.noise(v * 2)), v.y * r * 0.86 * (1 + 0.2 * noise.noise(v * 2 + Vector((5, 0, 0)))), v.z * h * 0.78 * (1 + 0.25 * noise.noise(v * 3))) for v in vs], fs)
    for k in range(n):
        a, u = k * 2.4 + R.uniform(-0.3, 0.3), math.sqrt((k + 0.5) / n)
        q = (math.cos(a) * u * r, math.sin(a) * u * r, h * 0.86 * math.sqrt(max(1 - u * u * 0.92, 0)))
        bout_de_machine(p, q, R.uniform(0.5, 1.15) * (h / 4) ** 0.4, Matrix.Rotation(R.uniform(0, 6), 4, "Z") @ Matrix.Rotation(R.uniform(-0.9, 0.9), 4, "X") @ Matrix.Rotation(R.uniform(-0.9, 0.9), 4, "Y"))
    cs, cf = ico(1)
    for f in cf:
        p.col_poly([(cs[i].x * r * 0.95, cs[i].y * r * 0.95, cs[i].z * h * 0.92) for i in f])
    return p


def bras():
    """un bras de géant qui sort de terre, doigts vers le ciel"""
    p = Piece("bras_mort")
    p.pousser(Matrix.Rotation(0.22, 4, "Y"))
    for x in (-0.55, 0.55):
        p.cyl("fonte", (x, 0.3, -2), (x * 0.8, 0.3, 5.2), 0.24, n=12)
    p.cyl("blindage_n", (0, 0, -2), (0, 0, 5.4), 0.62, 0.5, n=16)
    p.extrusion("blindage_d", [(math.cos(k * math.tau / 10) * 1.35, math.sin(k * math.tau / 10) * 1.1) for k in range(10)], 0.2, 4.2, 0.78, haut="blindage_n")
    p.extrusion("rouille", [(math.cos(k * math.tau / 10) * 1.42, math.sin(k * math.tau / 10) * 1.17) for k in range(10)], 1.0, 1.35, 0.99, haut="rouille")
    p.cyl("fonte", (-0.9, 0, 5.7), (0.9, 0, 5.7), 0.62, n=18)
    p.boite("blindage_d", (0, 0, 7.1), (2.5, 1.1, 2.0), ch=0.2)
    p.boite("blindage_o", (0, -0.6, 7.2), (1.7, 0.14, 1.2), ch=0.04)
    for k in range(4):
        a = Vector((-0.95 + k * 0.63, 0, 8.1))
        d = Vector((-0.12 + k * 0.08, -0.25 - 0.1 * (k % 2), 1)).normalized()
        for j, L in enumerate((0.95, 0.8, 0.6)):
            b = a + d * L
            p.cyl("fonte", tuple(a - Vector((0.25, 0, 0))), tuple(a + Vector((0.25, 0, 0))), 0.2, n=12)
            p.cyl("blindage_d" if j < 2 else "blindage_n", tuple(a), tuple(b), 0.22 - j * 0.03, 0.18 - j * 0.03, n=10)
            a = b
            d = (d + Vector((0, -0.32 - 0.1 * k, -0.1))).normalized()
    a = Vector((1.35, 0, 6.6))
    for j in range(2):
        b = a + Vector((0.55 - j * 0.2, -0.3, 0.7)).normalized() * 0.95
        p.cyl("blindage_d", tuple(a), tuple(b), 0.26 - j * 0.04, n=10)
        a = b
    p.col((0, 0, 3), (2.6, 2.2, 8))
    p.col((0, 0, 7.6), (2.8, 1.4, 3))
    p.tirer()
    return p


def module():
    """station de la toundra : capsule sur pilotis, hublots allumés"""
    p = Piece("module")
    n = 24
    pr = lambda t: (math.cos(t) * 2.4, max(math.sin(t) * 2.2, -1.75) + 3.4)
    l = []
    for x, e in ((-6.4, 0.55), (-6.1, 0.82), (-5.3, 1.0), (-1.8, 1.0), (-1.8, 1.05), (-1.4, 1.05), (-1.4, 1.0), (1.4, 1.0), (1.4, 1.05), (1.8, 1.05), (1.8, 1.0), (5.3, 1.0), (6.1, 0.82), (6.4, 0.55)):
        l.append([(x, pr(k * math.tau / n)[0] * e, (pr(k * math.tau / n)[1] - 3.4) * e + 3.4) for k in range(n)])
    p.grille("peint", l, ferme=True, lisse=False)
    p.poly("plaque", l[0])
    p.poly("plaque", l[-1][::-1])
    for x in (-4.4, -3.0, 0, 3.0, 4.4):
        for s in (-1, 1):
            y = s * 2.36
            p.cyl("acier", (x, y - s * 0.06, 3.9), (x, y + s * 0.07, 3.9), 0.52, n=20)
            p.cyl("lampe" if x else "neon_c", (x, y + s * 0.06, 3.9), (x, y + s * 0.09, 3.9), 0.4, n=20)
    for x in (-5, 5):
        for y in (-1.8, 1.8):
            p.cyl("acier", (x, y * 0.8, 2.4), (x * 1.08, y * 1.4, -1.6), 0.14, n=10)
    p.boite("blindage_o", (0, 0, 5.75), (3.0, 1.2, 0.7), ch=0.08)
    p.cyl("acier", (1.0, 0, 6), (1.0, 0, 10.5), 0.06, 0.02, n=6)
    p.sphere("feu_rouge", (1.0, 0, 10.6), 0.12, 8, 6)
    for k in range(6):
        p.boite("grille", (6.7 + k * 0.42, 0, 1.55 - k * 0.42), (0.42, 1.3, 0.06))
    p.boite("grille", (6.3, 0, 1.75), (0.9, 1.6, 0.06))
    p.col((0, 0, 3.4), (12.6, 4.6, 4.0))
    return p


LISTE = {
    "champi_a": lambda: champi("champi_a", [(0, 0, 15.5, 7.2)]), "champi_b": lambda: champi("champi_b", [(0, 0, 8.6, 3.9), (2.6, 1.3, 5.2, 2.2), (-1.5, 2.2, 3.6, 1.6)]),
    "champi_c": lambda: champi("champi_c", [(math.cos(k * 2.4) * 0.34 * math.sqrt(k), math.sin(k * 2.4) * 0.34 * math.sqrt(k), R.uniform(0.35, 1.5), R.uniform(0.16, 0.42)) for k in range(9)]),
    "champi_d": lambda: champi("champi_d", [(0, 0, 22.0, 5.2)]),
    "cristal_a": lambda: aiguilles("cristal_a", "cristal", 15, 11.0, 1.15, 0.85), "cristal_b": lambda: aiguilles("cristal_b", "cristal", 11, 4.6, 0.55, 1.0), "cristal_c": lambda: aiguilles("cristal_c", "cristal", 9, 1.4, 0.17, 1.2),
    "glace_a": lambda: aiguilles("glace_a", "glace", 13, 8.0, 1.3, 0.55, 0.6, 7), "glace_b": lambda: aiguilles("glace_b", "glace", 9, 3.0, 0.6, 0.8, 0.6, 7),
    "roche_a": lambda: roche("roche_a", (5.2, 4.2, 4.0)), "roche_b": lambda: roche("roche_b", (2.6, 2.1, 1.9)), "roche_c": lambda: roche("roche_c", (1.1, 0.9, 0.8), 12, 3), "roche_d": lambda: roche("roche_d", (7.5, 5.0, 8.5), 18, 5, 0.12, 0.03),
    "fleche_a": lambda: fleche("fleche_a", 27, 4.6), "fleche_b": lambda: fleche("fleche_b", 15, 3.2, 4), "arche": lambda: arche("arche", 34, 17, 3.0),
    "torii": torii, "lanterne_p": lanterne_p, "bambou": bambou, "herbe_a": lambda: herbe("herbe_a", 46, 0.62, "herbe"), "herbe_b": lambda: herbe("herbe_b", 34, 1.5, "roseau", 0.6),
    "pylone": pylone, "antenne": antenne, "borne_data": borne_data, "tuyau_g": tuyau_g, "ferraille_a": lambda: ferraille("ferraille_a", 7.0, 5.2, 95), "ferraille_b": lambda: ferraille("ferraille_b", 3.0, 2.0, 34),
    "bras_mort": bras, "module": module,
}
if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for nom, f in LISTE.items():
        if os.environ.get("SEUL") and nom not in os.environ["SEUL"].split(","):
            continue
        vider()
        R.seed(sum(ord(c) * (i + 3) for i, c in enumerate(nom)))
        p = f()
        p.nom = nom
        p.objet()
        exporter(os.path.join(OUT, nom + ".glb"))
        print("CITE", nom, len(p.f), "faces", len(p.cf), "col", p.mats)
