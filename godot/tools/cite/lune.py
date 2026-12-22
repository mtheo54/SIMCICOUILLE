# Monsieur Lune : on l'a cloué au ciel et on lui a cousu la bouche. Les fils ont lâché.
#   SEUL=lune|main blender -b --factory-startup --python tools/cite/lune.py -- assets/cite/robots
# Rayon 1, face vers -Y (Godot +Z), creux du croissant vers +X. La bouche est une vraie fente : la corne du bas s'ouvre autour de sa charnière.
# lune.glb : haut, bas (mâchoire), oeil, orbite (lueur au fond du trou), yeux (ceux des cratères), lame.  main.glb : paume, d<doigt>_<phalange>.
# UV des roches : x creux (0..1), y suintement noir (0..1).
import sys, os, math
import bmesh
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from base import *
from mathutils import noise
OUT = sys.argv[sys.argv.index("--") + 1]
V = Vector
TH = math.radians(134)
RR = random.Random(13)


def larg(t):
    return 0.315 * max(math.cos(math.pi / 2 * t / TH), 0.0) ** 0.82 + 0.003


def er(t):
    return V((-math.cos(t), 0, math.sin(t)))


def brut(t, b):
    w = larg(t)
    e = 0.25 * max(math.cos(math.pi / 2 * t / TH), 0.0) ** 0.9 + 0.003
    return er(t) * (1 - w + w * math.cos(b)) + V((0, -e * math.sin(b), 0))


def seg(p, a, b):
    a, b = V(a), V(b)
    t = max(0, min(1, (p - a).dot(b - a) / (b - a).length_squared))
    return (p - a - (b - a) * t).length


def g(x, s):
    return math.exp(-(x / s) ** 2)


OEIL, VIDE_ = V((-0.71, -0.155, 0.31)), V((-0.42, -0.2, 0.36))
R_OEIL = 0.155


def coupe(b):
    """la fente de la bouche : elle monte presque jusqu'à l'œil, bien trop loin"""
    return math.radians(-37.0) + math.radians(57.0) * ((1 + math.cos(b)) / 2) ** 1.25


def ecart(b):
    return math.radians(9.5) * ((1 - math.cos(b)) / 2) ** 0.55


def visage(t, b):
    """zone du visage, pour y éviter les gros cratères"""
    return math.sin(b) > 0.05 and -0.72 < t < 0.75


CRAT, YEUX = [], []
essais = 0
while len(CRAT) < 120 and essais < 6000:
    essais += 1
    t, b = RR.uniform(-TH * 0.94, TH * 0.94), RR.uniform(0, math.tau)
    p = brut(t, b)
    r = min(RR.choice((0.02, 0.03, 0.04, 0.05, 0.07, 0.1)), larg(t) * 0.5)
    if visage(t, b) and (r > 0.028 or (p - OEIL).length < 0.28 or (p - VIDE_).length < 0.18 or abs(t - coupe(b)) < 0.16):
        continue
    if any((p - q).length < (r + s) * 1.02 for q, s, _ in CRAT):
        continue
    n = (er(t) * math.cos(b) + V((0, -math.sin(b), 0))).normalized()
    CRAT.append((p, r, n))
    if r > 0.024 and p.y < 0.05 and len(YEUX) < 46:
        YEUX.append((p, r, n))


def relief(p):
    """[déplacement, creux, suintement]"""
    d = 0.022 * noise.noise(p * 2.6) + 0.014 * noise.noise(p * 7.0 + V((3, 1, 2))) + 0.006 * noise.noise(p * 19.0)
    # peau sèche : arêtes de crête
    d -= 0.012 * (1 - abs(noise.noise(p * 11.0 + V((9, 4, 1))))) ** 6
    c = s = 0.0
    for q, r, _ in CRAT:
        u = (p - q).length / r
        if u < 1.7:
            if u < 1:
                d -= 0.42 * r * (1 - u * u) ** 0.7
                c = max(c, 1 - u * u)
            d += 0.15 * r * math.exp(-((u - 1.06) / 0.2) ** 2)
    if p.y < 0.03:
        f = V((p.x, 0, p.z))
        k = min(1.0, max(0.0, (0.03 - p.y) / 0.09))
        # l'œil sans paupière : orbite déchirée, cernes en anneaux, rides rayonnantes
        e = f - V((OEIL.x, 0, OEIL.z))
        u, a = e.length, math.atan2(e.z, e.x)
        d -= k * 0.105 * g(u, 0.125)
        c = max(c, k * min(1.0, 1.25 * g(u, 0.17)))
        d += k * 0.03 * g(u - 0.178, 0.02) * (0.75 + 0.5 * noise.noise(V((a * 3, 2, 0))))
        bas = max(0.0, -math.sin(a + 0.25))
        for i, ra in enumerate((0.215, 0.25, 0.29)):
            d -= k * 0.02 * bas * g(u - ra, 0.009)
            c = max(c, k * 0.75 * bas * g(u - ra, 0.011))
        ray = abs(math.sin(a * 11.0 + 2.2 * noise.noise(f * 6))) ** 0.35
        z_ = g(u - 0.29, 0.075) * (1 - bas * 0.6)
        d -= k * 0.02 * z_ * (1 - ray)
        c = max(c, k * z_ * (1 - ray) * 1.1)
        # l'autre : un trou, au bord fondu, d'où ça coule
        e = f - V((VIDE_.x, 0, VIDE_.z))
        e.x *= 1.15
        u = e.length
        d -= k * 0.2 * (1 / (1 + math.exp((u - 0.066) / 0.009)))
        c = max(c, k * min(1.0, 1.4 * g(u, 0.085)))
        s = max(s, k * min(1.0, 1.7 * g(u, 0.075)))
        d += k * 0.016 * g(u - 0.098, 0.018)
        for x0, x1, l, w in ((-0.02, -0.05, 0.42, 0.017), (0.025, -0.015, 0.3, 0.011), (-0.045, -0.1, 0.24, 0.009)):
            q0 = V((VIDE_.x + x0, 0, VIDE_.z - 0.04))
            q1 = q0 + V((x1 - 0.06, 0, -l))
            x = f + V((0.012 * noise.noise(f * 13.0), 0, 0))
            u = seg(x, q0, q1)
            v = min(1.0, g(u, w) * 1.5)
            s = max(s, k * v)
            d += k * 0.006 * v
        # arcade qui plonge : il est en colère
        d += k * 0.075 * g(seg(f, (-0.93, 0, 0.55), (-0.6, 0, 0.475)), 0.032) + k * 0.06 * g(seg(f, (-0.6, 0, 0.475), (-0.5, 0, 0.41)), 0.028)
        d += k * 0.045 * g(seg(f, (-0.5, 0, 0.43), (-0.3, 0, 0.52)), 0.03)
        for h in (0.6, 0.66, 0.73):
            u = seg(f, (-0.82, 0, h - 0.02), (-0.45, 0, h + 0.02))
            d -= k * 0.016 * g(u, 0.009)
            c = max(c, k * 0.6 * g(u, 0.011))
        # plus de nez : deux fentes dans un creux d'os
        d -= k * 0.05 * g(seg(f, (-0.535, 0, 0.26), (-0.5, 0, 0.13)), 0.035)
        for q0, q1 in (((-0.545, 0, 0.2), (-0.56, 0, 0.115)), ((-0.485, 0, 0.2), (-0.47, 0, 0.12))):
            u = seg(f, q0, q1)
            d -= k * 0.1 * g(u, 0.013)
            c = max(c, k * min(1.0, 1.5 * g(u, 0.017)))
        d += k * 0.03 * g(seg(f, (-0.53, 0, 0.3), (-0.515, 0, 0.2)), 0.012)
        # joues creuses, pommette tranchante
        d -= k * 0.06 * g(seg(f, (-0.86, 0, -0.14), (-0.62, 0, -0.32)), 0.06)
        d += k * 0.045 * g(seg(f, (-0.95, 0, 0.1), (-0.72, 0, 0.06)), 0.028)
        d += k * 0.05 * g((f - V((-0.4, 0, -0.62))).length, 0.075)
    return d, min(c, 1.0), min(s, 1.0)


NB = 150


def corps(nom, haut):
    p = Piece(nom)
    m = 200 if haut else 130
    L, C = [], []
    for i in range(m + 1):
        u = i / m
        u = u ** 1.25                                   # plus fin près des lèvres
        l, cc = [], []
        for j in range(NB):
            b = j * math.tau / NB
            a = coupe(b) if haut else coupe(b) - ecart(b)
            t = a + ((TH if haut else -TH) * 0.999 - a) * u
            q = brut(t, b)
            n = (er(t) * math.cos(b) + V((0, -math.sin(b), 0))).normalized()
            d, c, s = relief(q)
            d *= min(1.0, larg(t) / 0.09)
            # lèvres retroussées, crevassées à la verticale, percées par la couture
            x = abs(t - a)
            face = max(math.sin(b), 0.0) ** 0.5
            cre = abs(math.sin(b * 46 + 3 * noise.noise(q * 5))) ** 0.5
            lev = g(x, 0.05) * face
            d += 0.03 * g(x - 0.012, 0.022) * face - 0.022 * lev * (1 - cre)
            c = max(c, lev * (1 - cre) * 1.2, 0.9 * g(x, 0.014) * face)
            s = max(s, 0.85 * g(x, 0.02 + 0.03 * max(noise.noise(V((b * 9, 0, 3))), 0)) * face)
            l.append(q + n * d)
            cc.append((min(c, 1.0), min(s, 1.0)))
        L.append(l)
        C.append(cc)
    p.grille("lune", L, ferme=True, uv=lambda i, j: C[min(i, m)][j % NB])
    p.poly("lune", L[-1], [(0, 0)] * NB)
    s_ = 1 if haut else -1
    ang = lambda b: coupe(b) - (0 if haut else ecart(b))

    def dans(b, ra, dt):
        """point de la section de la bouche : ra rayon relatif, dt recul dans la gencive"""
        t = ang(b) + s_ * dt
        c0 = er(t) * (1 - larg(t))
        return c0 + (brut(t, b) - c0) * ra
    R_ = [L[0]] + [[dans(j * math.tau / NB, k, math.radians(pf)) for j in range(NB)] for k, pf in ((0.95, 0.4), (0.9, 2.2), (0.72, 5.0), (0.5, 11.0))]
    p.grille("bouche", R_, ferme=True)
    p.poly("bouche", R_[-1])
    # dents : longues, trop nombreuses, deux rangées, déchaussées
    for rang, n, r0, r1 in ((0, 33, 0.86, 0.955), (1, 23, 0.66, 0.74)):
        for k in range(n):
            if RR.random() < (0.06 if rang == 0 else 0.2):
                continue
            pas = math.radians(150 / n)
            bm = math.radians(15) + (k + 0.5) * pas + RR.uniform(-0.12, 0.12) * pas
            de = pas * RR.uniform(0.3, 0.4)
            h = (RR.uniform(0.085, 0.15) if haut else RR.uniform(0.07, 0.13)) * (0.72 + 0.38 * math.sin(bm)) * (0.85 if rang else 1.0)
            casse = RR.random() < 0.14
            if casse:
                h *= 0.5
            dev = RR.uniform(-0.3, 0.3) * de
            tan = er(ang(bm)).cross(V((0, 1, 0))).normalized() * s_         # vers la mâchoire d'en face
            if tan.dot(er(ang(bm) + 0.1 * s_) - er(ang(bm))) > 0:
                tan = -tan
            ligne = []
            for f, la, av in ((-0.35, 0.6, 0.0), (0.0, 0.78, 0.006), (0.45, 1.05, 0.014), (0.8, 0.86, 0.008), (1.0, 0.3 if not casse else 0.9, -0.002)):
                a0, a1, am = bm - de * la + dev * max(f, 0), bm + de * la + dev * max(f, 0), bm + dev * max(f, 0)
                q = lambda b_, r_: dans(b_, r_, math.radians(1.6)) + tan * (h * f + (RR.uniform(-0.01, 0.01) if casse and f == 1.0 else 0))
                ligne.append([q(a0, r1 - 0.012), q((a0 + am) / 2, r1 + av), q((a1 + am) / 2, r1 + av), q(a1, r1 - 0.012), q(a1, r0), q(a0, r0)])
            p.grille("dent_lune", ligne, ferme=True, uv=lambda i, j: (0.0, i / 4))
            p.poly("dent_lune", ligne[-1], [(0, 1)] * 6)
    # la couture arrachée : trous et fils qui pendent
    for k in range(17):
        b = math.radians(24 + 132 * (k + 0.5) / 17 + RR.uniform(-2, 2))
        t = ang(b) + s_ * RR.uniform(0.05, 0.075)
        q = brut(t, b)
        n = (er(t) * math.cos(b) + V((0, -math.sin(b), 0))).normalized()
        q += n * (relief(q)[0] + 0.008)
        p.sphere("bouche", tuple(q), 0.0095, 8, 6)
        long_ = RR.uniform(0.05, 0.2) if haut else RR.uniform(0.03, 0.09)
        pts = [q - n * 0.01, q + n * 0.012]
        bal = V((RR.uniform(-0.2, 0.2), RR.uniform(-0.1, 0.05), 0))
        for i in range(1, 6):
            pts.append(q + n * (0.016 + 0.003 * i) + (V((0, 0, -1)) + bal * i / 5) * long_ * i / 5 + V((0.004 * math.sin(i * 2.1 + k), 0, 0)))
        p.tuyau("fil", [tuple(x) for x in pts], 0.0042, 6)
    return p


def clou(p, q, n, L, r):
    """gros pieu forgé, tordu, planté de travers"""
    q, n = V(q), V(n).normalized()
    x = n.orthogonal().normalized()
    y = n.cross(x)
    cou = x * RR.uniform(-0.12, 0.12) + y * RR.uniform(-0.12, 0.12)
    an = []
    for f, k in ((-0.35, 0.55), (0.0, 0.85), (0.4, 0.95), (0.8, 1.0), (0.9, 1.05), (0.9, 2.3), (0.96, 2.5), (1.0, 2.1), (1.0, 0.0)):
        o = q + n * L * f + cou * L * f * f
        an.append([o + (x * math.cos(a) + y * math.sin(a)) * r * k * (1.0 + 0.13 * noise.noise(V((a, f * 5, k)))) for a in [math.pi / 4 + i * math.tau / 8 for i in range(8)]])
    p.grille("rouille", an, ferme=True, lisse=False)
    return q + n * L * 0.86 + cou * L * 0.74


def chaine(p, mat, P, pas, r):
    P = [V(q) for q in P]
    lo = [0]
    for a, b in zip(P, P[1:]):
        lo.append(lo[-1] + (b - a).length)
    n = int(lo[-1] / pas)
    for k in range(n):
        s = (k + 0.5) * lo[-1] / n
        i = max(j for j in range(len(P) - 1) if lo[j] <= s)
        d = (P[i + 1] - P[i]).normalized()
        x = d.orthogonal().normalized()
        if k % 2:
            x = d.cross(x)
        o = P[i].lerp(P[i + 1], (s - lo[i]) / (lo[i + 1] - lo[i]))
        p.tuyau(mat, [tuple(o + d * math.cos(a * math.tau / 10) * pas * 0.66 + x * math.sin(a * math.tau / 10) * pas * 0.4) for a in range(11)], r, 6)


def pieux(p, haut):
    """les clous qui le tenaient au ciel, et leurs chaînes rompues"""
    for t, b, L, r, ch in (((1.95, 0.5, 0.3, 0.02, 0.5), (1.5, -0.2, 0.42, 0.026, 0.0), (1.12, 0.45, 0.34, 0.024, 0.75), (0.86, 1.05, 0.24, 0.02, 0.0), (0.62, 0.1, 0.4, 0.028, 0.9), (0.4, -0.35, 0.3, 0.022, 0.0), (1.25, 2.3, 0.2, 0.017, 0.35)) if haut
                           else ((-0.75, 0.3, 0.36, 0.026, 0.55), (-1.1, 0.7, 0.26, 0.02, 0.0), (-1.45, 0.1, 0.38, 0.024, 0.7), (-1.85, 0.6, 0.24, 0.018, 0.4))):
        q = brut(t, b)
        n = (er(t) * math.cos(b) + V((0, -math.sin(b), 0))).normalized()
        n = (n + V((RR.uniform(-0.25, 0.25), RR.uniform(-0.2, 0.1), RR.uniform(-0.25, 0.25)))).normalized()
        o = clou(p, q, n, L, r)
        if ch:
            chaine(p, "rouille", [o, o + V((0.01, -0.01, -ch * 0.5)), o + V((-0.015, 0.01, -ch))], 0.036, 0.0065)


def goutte(p):
    """le noir qui pend de la corne et du menton"""
    for k in range(26):
        t = RR.uniform(-TH * 0.97, -0.55)
        b = RR.uniform(-0.5, 1.4)
        q = brut(t, b)
        L = RR.uniform(0.05, 0.32) * (0.4 + 0.6 * abs(math.sin(t)))
        n = 6
        l = [[(q.x + (0.0075 * (1 - i / 7) + (0.005 if i == 6 else 0)) * math.cos(a * math.tau / n), q.y + (0.0075 * (1 - i / 7) + (0.005 if i == 6 else 0)) * math.sin(a * math.tau / n), q.z + 0.02 - L * i / 6) for a in range(n)] for i in range(7)]
        p.grille("fil", l, ferme=True)


def globe(nom, mat, r):
    p = Piece(nom)
    n, m = 56, 34
    p.grille(mat, [[(r * math.sin(math.pi * i / m) * math.cos(j * math.tau / n), -r * math.cos(math.pi * i / m), r * math.sin(math.pi * i / m) * math.sin(j * math.tau / n)) for j in range(n)] for i in range(m + 1)], ferme=True)
    return p


def collier(p):
    """la peau arrachée autour de l'œil : un bourrelet qui mord sur le globe, en lambeaux"""
    n = 96
    L, C = [], []
    for i, (r, y, c, s) in enumerate(((0.222, 0.035, 0.1, 0.0), (0.2, -0.03, 0.15, 0.0), (0.178, -0.068, 0.35, 0.1), (0.158, -0.092, 0.6, 0.35), (0.139, -0.096, 0.85, 0.8), (0.132, -0.082, 1.0, 1.0))):
        l, cc = [], []
        for j in range(n):
            a = j * math.tau / n
            e = noise.noise(V((math.cos(a) * 5, math.sin(a) * 5, 1))) * 0.5 + 0.35 * noise.noise(V((math.cos(a) * 14, math.sin(a) * 14, 4)))
            f = max(0, i - 1) / 4
            k = r + 0.03 * e * f + (0.012 if math.sin(a) < 0 else -0.006) * f          # la paupière du bas tombe
            q = OEIL + V((math.cos(a) * k, y + 0.012 * e, math.sin(a) * k * 0.98))
            l.append(q)
            cc.append((min(1.0, c + 0.4 * abs(e) * f), s))
        L.append(l)
        C.append(cc)
    p.grille("lune", L, ferme=True, uv=lambda i, j: C[i][j % n])


def yeux(nom, bas):
    """un dôme par cratère : tout est dessiné par le shader. UV = place dans l'œil (-1..1), numéro ajouté par dizaines à x"""
    p = Piece(nom)
    for i, (q, r, n) in enumerate(YEUX):
        th = math.atan2(q.z, -q.x)
        if (th < math.radians(-20)) != bas:
            continue
        f = V((0, -1, 0))
        z = V((0, 0, 1))
        n = (n * 0.7 + f * 0.3).normalized()
        x = z.cross(n).normalized() * -1
        y = n.cross(x) * -1
        if y.z < 0:
            y = -y
        x = y.cross(n) * -1
        if x.x < 0 and abs(n.y) > 0.3:
            x = -x
        o = q - n * r * 0.5
        a = RR.uniform(-0.5, 0.5)
        x, y = x * math.cos(a) + y * math.sin(a), y * math.cos(a) - x * math.sin(a)
        L = []
        for k in range(8):
            u = k / 7 * 1.35
            L.append([o + (x * math.cos(j * math.tau / 18) + y * math.sin(j * math.tau / 18)) * r * 0.86 * math.sin(u) + n * r * 0.62 * math.cos(u) for j in range(18)])
        uv = lambda k, j, i=i: (i * 10 + 5 + 1.0 * min(k, 7) / 7 * math.cos(j * math.tau / 18), 1.0 * min(k, 7) / 7 * math.sin(j * math.tau / 18))
        p.grille("yeux_lune", L, ferme=True, uv=uv)
    return p


def lame():
    p = Piece("lame")
    n = 40
    A, B_, F, D = [], [], [], []
    for i in range(n + 1):
        t = -2.3 + 4.6 * i / n
        w = (0.2 + 0.02 * math.sin(i * 2.7)) * math.cos(t / 2.3 * math.pi / 2) ** 0.8 + 0.002
        A.append(er(t)); B_.append(er(t) * (1 - 2 * w))
        F.append(er(t) * (1 - w) + V((0, -w * 0.28, 0))); D.append(er(t) * (1 - w) + V((0, w * 0.28, 0)))
    for a, b in ((A, F), (F, B_), (B_, D), (D, A)):
        p.grille("lame_lune", [a, b], lisse=False)
    return p


def nettoyer(ob):
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(ob.data)
    bm.free()


# ---------------------------------------------------------------- la main

def os_(p, a, b, r0, r1, n=14, m=9, bosse=0.35):
    """phalange de roche sèche : renflée aux deux bouts, creusée au milieu"""
    a, b = V(a), V(b)
    d = (b - a).normalized()
    x = d.orthogonal().normalized()
    y = d.cross(x)
    L = []
    for i in range(m + 1):
        f = i / m
        k = (r0 + (r1 - r0) * f) * (1 - bosse * math.sin(math.pi * f) ** 0.8) * (1 if 0 < i < m else 0.55)
        o = a.lerp(b, f)
        l = []
        for j in range(n):
            q = o + (x * math.cos(j * math.tau / n) + y * math.sin(j * math.tau / n)) * k
            q += (q - o) * (0.35 * noise.noise(q * 9) + 0.16 * noise.noise(q * 24))
            l.append(q)
        L.append(l)
    p.grille("lune", L, ferme=True, uv=lambda i, j: (0.55 * math.sin(math.pi * min(i, m) / m), 0.0))
    p.poly("lune", L[-1], [(0, 0)] * n)
    p.poly("lune", L[0][::-1], [(0, 0)] * n)


def main_():
    """main longue comme un bras : paume vers -Z, doigts vers -Y, poignet à l'origine. Quatre phalanges : une de trop."""
    r = []
    p = Piece("paume")
    os_(p, (0, 1.7, 0.1), (0, 0.05, 0), 0.17, 0.2, 18, 14, 0.45)
    os_(p, (0.09, 1.6, 0.05), (0.06, 0.1, 0.02), 0.09, 0.11, 12, 12, 0.4)
    for k in range(5):
        x = (k - 2) * 0.115
        os_(p, (x * 0.35, 0.05, 0.0), (x, -0.62 + 0.05 * abs(k - 2), 0.03), 0.1, 0.082, 12, 9, 0.3)
    for k in range(4):                                  # tendons
        x = (k - 1.5) * 0.11
        p.tuyau("fil", [(x * 0.4, 0.3, 0.12), (x * 0.7, -0.2, 0.12), (x, -0.6, 0.11)], 0.016, 6)
    clou(p, (0.02, -0.25, 0.02), (0.1, 0.1, 1), 0.5, 0.04)
    clou(p, (0.02, -0.25, 0.0), (-0.05, -0.1, -1), 0.25, 0.03)
    r.append((p, (0, 0, 0)))
    for k in range(5):
        x = (k - 2) * 0.115
        pouce = k == 0
        lo = (0.42, 0.36, 0.3, 0.27) if not pouce else (0.34, 0.3, 0.24, 0.2)
        lo = [q * (1.0, 0.93, 1.05, 1.0, 0.82)[k] for q in lo]
        o = V((x, -0.62 + 0.05 * abs(k - 2), 0.03)) if not pouce else V((-0.2, -0.28, -0.02))
        for j in range(4):
            q = Piece("d%d_%d" % (k, j))
            e = V((0, -lo[j], 0))
            os_(q, (0, 0.02, 0), e, 0.074 - j * 0.011, 0.066 - j * 0.011)
            if j == 3:                                  # ongle
                L = [[(0.032 * (1 - f * 0.92) * s, e.y + 0.09 - 0.36 * f, 0.034 - 0.12 * f * f + (0.016 if abs(s) < 1 else 0)) for s in (-1, -0.4, 0.4, 1)] + [(0, e.y + 0.09 - 0.36 * f, 0.0 - 0.13 * f * f)] for f in (0, 0.35, 0.7, 1.0)]
                q.grille("dent_lune", L, ferme=True, uv=lambda i, jj: (0, i / 3))
            r.append((q, tuple(o) if j == 0 else (0, -lo[j - 1], 0)))
    return r


os.makedirs(OUT, exist_ok=True)
for nom in (os.environ.get("SEUL") or "lune,main").split(","):
    vider()
    if nom == "main":
        L = main_()
    else:
        CH = er(coupe(0)) * 0.99
        h, b = corps("haut", True), corps("bas", False)
        pieux(h, True)
        pieux(b, False)
        goutte(b)
        yb = yeux("yeux2", True)
        for q_ in (b, yb):
            q_.v = [tuple(V(q) - CH) for q in q_.v]
        collier(h)
        L = [(h, (0, 0, 0)), (b, CH), (globe("oeil", "oeil_lune", R_OEIL), OEIL), (globe("orbite", "lueur_lune", 0.011), VIDE_ + V((0, 0.02, 0))), (yeux("yeux", False), (0, 0, 0)), (yb, CH), (lame(), (0, 0, 0))]
    for p, o in L:
        ob = p.objet()[0]
        ob.location = o
        if p.nom not in ("lame", "yeux", "yeux2"):
            nettoyer(ob)
        if p.nom in ("haut", "oeil", "paume", "bas"):
            print("LUNE", p.nom, len(p.f), "faces", p.mats, [round(q, 3) for q in o])
    exporter(os.path.join(OUT, nom + ".glb"))
print("LUNE yeux", len(YEUX))
