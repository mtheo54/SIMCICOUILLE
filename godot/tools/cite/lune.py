# Monsieur Lune, le veilleur de nuit : un croissant de roche qui regarde la ville.
#   blender -b --factory-startup --python tools/cite/lune.py -- assets/cite/robots
# Rayon 1, face vers -Y (Godot +Z), creux du croissant vers +X. La bouche est une vraie fente : la corne du bas s'ouvre autour de sa charnière.
# Pièces : haut, bas (mâchoire), oeil, paupiere, oeil2, paupiere2, chapeau, lanterne, lame (croissant qu'il lance).
import sys, os, math
import bmesh
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from base import *
from mathutils import noise
OUT = sys.argv[sys.argv.index("--") + 1]
V = Vector
TH = math.radians(130)
RR = random.Random(9)


def larg(t):
    return 0.3 * max(math.cos(math.pi / 2 * t / TH), 0.0) ** 0.72 + 0.004


def er(t):
    return V((-math.cos(t), 0, math.sin(t)))


def brut(t, b):
    w = larg(t)
    e = 0.27 * max(math.cos(math.pi / 2 * t / TH), 0.0) ** 0.8 + 0.004
    return er(t) * (1 - w + w * math.cos(b)) + V((0, -e * math.sin(b), 0))


def seg(p, a, b):
    a, b = V(a), V(b)
    t = max(0, min(1, (p - a).dot(b - a) / (b - a).length_squared))
    return (p - a - (b - a) * t).length


OEIL, OEIL2 = V((-0.735, -0.2, 0.235)), V((-0.475, -0.19, 0.27))
CRAT = []
essais = 0
while len(CRAT) < 96 and essais < 4000:
    essais += 1
    t, b = RR.uniform(-TH * 0.93, TH * 0.93), RR.uniform(0, math.tau)
    p = brut(t, b)
    r = min(RR.choice((0.025, 0.035, 0.05, 0.05, 0.08, 0.12)), larg(t) * 0.55)
    if p.y < 0.02 and math.sin(b) > 0.1 and (-0.62 < t < 0.62 and (r > 0.035 or min((p - q).length for q in (OEIL, OEIL2)) < 0.24)):
        continue                                    # le visage reste lisible
    if any((p - q).length < (r + s) * 0.95 for q, s in CRAT):
        continue
    CRAT.append((p, r))


def relief(p, n):
    """[déplacement, creux 0..1]"""
    d = 0.028 * noise.noise(p * 2.6) + 0.013 * noise.noise(p * 7.0 + V((3, 1, 2))) + 0.005 * noise.noise(p * 19.0)
    c = 0.0
    for q, r in CRAT:
        u = (p - q).length / r
        if u < 1.6:
            if u < 1:
                d -= 0.36 * r * (1 - u * u) ** 0.7
                c = max(c, 1 - u * u)
            d += 0.13 * r * math.exp(-((u - 1.05) / 0.2) ** 2)
    if p.y < 0.03:
        f = V((p.x, 0, p.z))
        g = lambda x, s: math.exp(-(x / s) ** 2)
        k = min(1.0, max(0.0, (0.03 - p.y) / 0.1))
        for o, r in ((OEIL, 0.17), (OEIL2, 0.09)):
            u = (f - V((o.x, 0, o.z))).length
            d -= k * 0.075 * g(u, r * 0.85) * (r / 0.17) ** 0.5
            c = max(c, k * g(u, r * 0.95) * 0.85)
            d += k * 0.018 * g(u - r * 1.18, r * 0.2)
        # sourcils : l'un levé, l'autre froncé ; pommette, rides, sillon du rire
        d += k * 0.075 * g(seg(f, (-0.95, 0, 0.4), (-0.72, 0, 0.485)), 0.034) + k * 0.07 * g(seg(f, (-0.72, 0, 0.485), (-0.6, 0, 0.43)), 0.034)
        d += k * 0.06 * g(seg(f, (-0.56, 0, 0.345), (-0.38, 0, 0.415)), 0.026)
        d += k * 0.045 * g((f - V((-0.8, 0, 0.0))).length, 0.085) + k * 0.03 * g((f - V((-0.58, 0, 0.03))).length, 0.07)
        for a, b_ in (((-0.66, 0, 0.57), (-0.84, 0, 0.51)), ((-0.62, 0, 0.63), (-0.78, 0, 0.61)), ((-0.6, 0, 0.07), (-0.9, 0, -0.005)), ((-0.9, 0, 0.12), (-0.97, 0, 0.16)), ((-0.9, 0, 0.09), (-0.97, 0, 0.07))):
            u = seg(f, a, b_)
            d -= k * 0.02 * g(u, 0.013)
            c = max(c, k * 0.7 * g(u, 0.014))
        # menton
        d += k * 0.07 * g((f - V((-0.47, 0, -0.5))).length, 0.1)
    return d, c


def coupe(b):
    """angle de la bouche selon la profondeur : il sourit"""
    return math.radians(-23.0) + math.radians(28.0) * ((1 + math.cos(b)) / 2) ** 1.25


def ecart(b):
    return math.radians(12.5) * ((1 - math.cos(b)) / 2) ** 0.7


NB = 84


def corps(nom, haut):
    p = Piece(nom)
    m = 130 if haut else 90
    L, C = [], []
    for i in range(m + 1):
        u = i / m
        l, cc = [], []
        for j in range(NB):
            b = j * math.tau / NB
            a = coupe(b) if haut else coupe(b) - ecart(b)
            t = a + ((TH if haut else -TH) * 0.998 - a) * u
            q = brut(t, b)
            n = (er(t) * math.cos(b) + V((0, -math.sin(b), 0))).normalized()
            d, c = relief(q, n)
            d *= min(1.0, larg(t) / 0.1)
            c = max(c, 0.95 * math.exp(-(u * m / 2.2) ** 2) * (1 - math.cos(b)) * 0.5)           # lèvres sombres
            d += 0.03 * math.exp(-(u * m / 4.0) ** 2) * (1 - math.cos(b)) * 0.5      # lèvre
            l.append(q + n * d)
            cc.append(c)
        L.append(l)
        C.append(cc)
    p.grille("lune", L, ferme=True, uv=lambda i, j: (C[min(i, m)][j % NB], 0.0))
    p.poly("lune", L[-1], [(0, 0)] * NB)
    # intérieur de la bouche
    s_ = 1 if haut else -1
    R_ = [L[0]]
    for k, pf in ((0.93, 0.0), (0.84, 1.5), (0.7, 6.0)):
        r = []
        for j in range(NB):
            b = j * math.tau / NB
            t = (coupe(b) if haut else coupe(b) - ecart(b)) + s_ * math.radians(pf)
            c0 = er(t) * (1 - larg(t))
            r.append(c0 + (brut(t, b) - c0) * k)
        R_.append(r)
    p.grille("lune", R_[:2], ferme=True, uv=lambda i, j: (0.8, 0))
    p.grille("bouche", R_[1:], ferme=True)
    p.poly("bouche", R_[-1])
    # dents : plates et bien rangées, une en or, une ébréchée
    n = 15
    for k in range(n):
        b0, b1 = (math.radians(26 + 148 * (k + e) / n) for e in (0.05, 0.95))
        bm = (b0 + b1) / 2
        g = 1.0 - 0.55 * abs(k - n * 0.56) / n
        h = (0.125 if haut else 0.1) * g * RR.uniform(0.9, 1.08) * (0.5 if (k == 5 and not haut) else 1.0)
        mat = "or" if (k == 9 and haut) else "dent"
        def q(b, ra, dz):
            t = coupe(b) - (0 if haut else ecart(b))
            c0 = er(t) * (1 - larg(t))
            up = V((math.sin(t), 0, math.cos(t)))
            return c0 + (brut(t, b) - c0) * ra + up * (-s_ * dz)
        ligne = []
        for dz, r0, r1, pin in ((-0.03, 0.8, 0.93, 0), (h * 0.55, 0.79, 0.95, 0.0), (h * 0.9, 0.82, 0.94, 0.06), (h, 0.85, 0.915, 0.2)):
            e = (b1 - b0) * pin
            ligne.append([q(b0 + e, r1, dz), q(bm, r1 + 0.012, dz), q(b1 - e, r1, dz), q(b1 - e, r0, dz), q(b0 + e, r0, dz)])
        p.grille(mat, ligne, ferme=True)
        p.poly(mat, ligne[-1])
    return p


def nez(p):
    """nez crochu : arête vive, bout pointu qui replonge vers la bouche"""
    P = [V(q) for q in ((-0.62, -0.13, 0.27), (-0.565, -0.24, 0.2), (-0.49, -0.335, 0.125), (-0.4, -0.415, 0.06), (-0.31, -0.45, -0.005), (-0.25, -0.44, -0.08), (-0.225, -0.41, -0.15), (-0.222, -0.392, -0.185))]
    rr = (0.03, 0.05, 0.066, 0.086, 0.08, 0.052, 0.022, 0.002)
    l = []
    n = 30
    for i, q in enumerate(P):
        d = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
        av = V((0.45, -0.8, 0.4))                         # l'arête regarde devant et vers le creux
        w = (av - d * av.dot(d)).normalized()
        u = d.cross(w)
        r = []
        for k in range(n):
            a = k * math.tau / n
            c_, s_ = math.cos(a), math.sin(a)
            # section en goutte : dos pincé, ailes larges dessous
            x = q + u * c_ * rr[i] * (0.62 + 0.42 * max(-s_, 0) + (0.28 if i in (3, 4) else 0) * max(0, -s_ + 0.2)) + w * (s_ if s_ < 0 else s_ ** 1.6 * 1.25) * rr[i]
            x += (x - q) * 0.12 * noise.noise(x * 11)
            r.append(x)
        l.append(r)
    # lissage : deux anneaux intermédiaires
    f = []
    for i in range(len(l) - 1):
        a, b, c, d = l[max(i - 1, 0)], l[i], l[i + 1], l[min(i + 2, len(l) - 1)]
        for k in range(4):
            t = k / 4
            f.append([0.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t ** 3) for j in range(n)])
    f.append(l[-1])
    p.grille("lune", f, ferme=True, uv=lambda i, j: (0.0, 0))
    p.poly("lune", f[-1], [(0, 0)] * n)


def tore(p, mat, c, R0, r, axe=(0, 1, 0), n=48, m=10):
    c, axe = V(c), V(axe).normalized()
    u = axe.orthogonal().normalized()
    w = axe.cross(u)
    p.grille(mat, [[c + (u * math.cos(i * math.tau / n) + w * math.sin(i * math.tau / n)) * (R0 + r * math.cos(j * math.tau / m)) + axe * r * math.sin(j * math.tau / m) for j in range(m)] for i in range(n + 1)], ferme=True)


def chaine(p, mat, pts, pas, r):
    P = [V(q) for q in pts]
    long_ = [0]
    for a, b in zip(P, P[1:]):
        long_.append(long_[-1] + (b - a).length)
    n = int(long_[-1] / pas)
    for k in range(n):
        s = (k + 0.5) * long_[-1] / n
        i = max(j for j in range(len(P) - 1) if long_[j] <= s)
        t = (s - long_[i]) / (long_[i + 1] - long_[i])
        d = (P[i + 1] - P[i]).normalized()
        x = d.orthogonal().normalized()
        if k % 2:
            x = d.cross(x)
        o = P[i].lerp(P[i + 1], t)
        l = []
        for a in range(13):
            q = a * math.tau / 12
            l.append(o + d * math.cos(q) * pas * 0.62 + x * math.sin(q) * pas * 0.36)
        p.tuyau(mat, l, r, 6)


def oeil(nom, r):
    p = Piece(nom)
    n, m = 40, 24
    p.grille("oeil_lune", [[(r * math.sin(math.pi * i / m) * math.cos(j * math.tau / n), -r * math.cos(math.pi * i / m), r * math.sin(math.pi * i / m) * math.sin(j * math.tau / n)) for j in range(n)] for i in range(m + 1)], ferme=True)
    return p


def paupiere(nom, r):
    """demi-coque : elle tourne autour de X pour se fermer"""
    p = Piece(nom)
    n, m = 36, 12
    def P(i, j, k):
        a, b = math.pi * j / n, math.pi / 2 * i / m
        q = V((math.cos(a) * math.cos(b), -math.sin(a) * math.cos(b), 0)) if False else None
        u, v = math.pi * 2 * j / n, math.pi / 2 * i / m
        w = V((math.cos(u) * math.cos(v), math.sin(u) * math.cos(v), math.sin(v)))
        return w * (r * k * (1 + 0.012 * noise.noise(w * 5)))
    p.grille("lune", [[P(i, j, 1.0) for j in range(n)] for i in range(m + 1)], ferme=True, uv=lambda i, j: (0.25 if i < 1 else 0.05, 0))
    p.grille("lune", [[P(0, j, 0.9) for j in range(n)], [P(0, j, 1.03) for j in range(n)], [P(1, j, 1.02) for j in range(n)]], ferme=True, uv=lambda i, j: (0.3, 0))
    return p


def chapeau():
    """haut-de-forme cabossé, penché, ruban et plume de cuivre"""
    p = Piece("chapeau")
    n = 44
    prof = [(0.0, 0.0), (0.2, 0.012), (0.275, 0.0), (0.285, 0.012), (0.272, 0.028), (0.19, 0.032), (0.158, 0.05), (0.15, 0.1), (0.148, 0.2), (0.16, 0.32), (0.178, 0.415), (0.175, 0.43), (0.16, 0.435), (0.0, 0.415)]
    def P(r, z, a):
        k = z / 0.43
        roule = 0.05 * (max(r - 0.2, 0) / 0.08) * abs(math.cos(a)) ** 2 if z < 0.04 else 0.0
        bosse = 0.028 * math.exp(-((z - 0.27) / 0.06) ** 2) * (1 + math.cos(a - 4.2)) * 0.5
        return V(((r - bosse) * math.cos(a) + 0.075 * k * k, (r - bosse) * math.sin(a), z + roule - 0.03 * k * math.cos(a) * (r / 0.17)))
    p.grille("soie", [[P(max(r, 0.001), z, k * math.tau / n) for k in range(n)] for r, z in prof], ferme=True)
    p.grille("ruban", [[P(r, z, k * math.tau / n) for k in range(n)] for r, z in ((0.156, 0.052), (0.159, 0.06), (0.157, 0.12), (0.15, 0.125))], ferme=True)
    p.cyl("or", P(0.158, 0.09, 4.4), P(0.172, 0.09, 4.4), 0.03, n=20)
    for k in range(3):                                     # plumes de cuivre
        a = 4.25 + k * 0.16
        o = P(0.165, 0.09, a)
        d = V((-0.3 - 0.18 * k, -0.25, 1.0 - k * 0.15)).normalized()
        L = 0.34 - k * 0.06
        x = d.cross(V((0, 1, 0))).normalized() * 0.026
        for s in (1, -1):
            f = [o, o + d * L * 0.35 + x, o + d * L * 0.8 + x * 0.7 + V((-0.02, 0, 0)), o + d * L + V((-0.05, 0, 0)), o + d * L * 0.75 - x * 0.8, o + d * L * 0.3 - x]
            f = [q + V((0, -0.003 * s, 0)) for q in f]
            p.poly("or", f if s > 0 else f[::-1])
    return p


def lanterne():
    p = Piece("lanterne")
    chaine(p, "or", [(0, 0, 0.03), (0, 0, -0.2)], 0.03, 0.0045)
    p.cyl("or", (0, 0, -0.2), (0, 0, -0.24), 0.02, 0.085, n=8)
    p.cyl("or", (0, 0, -0.24), (0, 0, -0.25), 0.092, 0.088, n=8)
    p.cyl("or", (0, 0, -0.42), (0, 0, -0.445), 0.088, 0.07, n=8)
    for k in range(8):
        a = (k + 0.5) * math.tau / 8
        p.cyl("or", (0.082 * math.cos(a), 0.082 * math.sin(a), -0.25), (0.078 * math.cos(a), 0.078 * math.sin(a), -0.42), 0.006, n=6)
    p.sphere("lampe", (0, 0, -0.335), 0.055, 16, 10)
    p.cyl("or", (0, 0, -0.445), (0, 0, -0.5), 0.02, 0.003, n=8)
    return p


def lame():
    """croissant tranchant, rayon 1, qu'il fait tournoyer"""
    p = Piece("lame")
    n = 40
    A, B_, F, D = [], [], [], []
    for i in range(n + 1):
        t = -2.3 + 4.6 * i / n
        w = 0.2 * math.cos(t / 2.3 * math.pi / 2) ** 0.8 + 0.002
        A.append(er(t)); B_.append(er(t) * (1 - 2 * w))
        F.append(er(t) * (1 - w) + V((0, -w * 0.28, 0))); D.append(er(t) * (1 - w) + V((0, w * 0.28, 0)))
    for a, b in ((A, F), (F, B_), (B_, D), (D, A)):
        p.grille("lame_lune", [a, b], lisse=False)
    return p


os.makedirs(OUT, exist_ok=True)
vider()
h = corps("haut", True)
nez(h)
c = OEIL + V((0, -0.135, 0))
tore(h, "or", c, 0.172, 0.0125)
for k in range(12):
    a = k * math.tau / 12
    h.sphere("or", c + V((math.cos(a) * 0.172, -0.01, math.sin(a) * 0.172)), 0.008, 8, 6)
chaine(h, "or", [c + V((-0.165, 0, 0.05)), (-0.98, -0.3, 0.2), (-1.02, -0.2, 0.42), (-0.93, -0.16, 0.66), (-0.72, -0.17, 0.82)], 0.034, 0.005)
L = [(h, (0, 0, 0)), (corps("bas", False), (0, 0, 0))]
L += [(oeil("oeil", 0.15), OEIL), (paupiere("paupiere", 0.158), OEIL), (oeil("oeil2", 0.078), OEIL2), (paupiere("paupiere2", 0.083), OEIL2)]
L += [(chapeau(), er(math.radians(63)) * 0.985), (lanterne(), er(-TH * 0.985) * 0.985), (lame(), (0, 0, 0))]
CH = er(coupe(0)) * 0.985                                   # charnière de la mâchoire
for p, o in L:
    if p.nom == "bas":
        p.v = [tuple(V(q) - CH) for q in p.v]
        o = CH
    ob = p.objet()[0]
    ob.location = o
    if p.nom not in ("lame",):
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(ob.data)
        bm.free()
    print("LUNE", p.nom, len(p.f), "faces", p.mats, [round(q, 3) for q in o])
bpy.data.objects["chapeau"].rotation_euler = (0.1, math.radians(-63 + 38), 0)
exporter(os.path.join(OUT, "lune.glb"))
