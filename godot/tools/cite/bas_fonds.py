# Les quartiers pauvres de la ville du dessous : ruines ouvertes, cabanes empilées, immeubles percés et rafistolés.
#   blender -b --factory-startup --python tools/cite/bas_fonds.py -- assets/cite/modeles
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from immeubles import *
from rue import _sac, _pneu, case
OUT = sys.argv[sys.argv.index("--") + 1]
TOLES = ("tole", "tole_r", "tole_b", "tole_v", "tole_r", "contreplaque")


def tole_ondulee(p, mat, a, b, c, d, n=10):
    """plaque ondulée entre quatre points (a b en bas, d c en haut), visible des deux côtés"""
    a, b, c, d = map(Vector, (a, b, c, d))
    k = (b - a).cross(d - a).normalized() * 0.025
    l = [[], []]
    for i in range(n * 2 + 1):
        t = i / (n * 2)
        e = k * (1 if i % 2 else -1)
        l[0].append(tuple(a.lerp(b, t) + e))
        l[1].append(tuple(d.lerp(c, t) + e))
    p.grille(mat, l, lisse=False)
    p.grille(mat, [q[::-1] for q in l], lisse=False)


def bache(p, a, b, c, d, creux=0.25, mat="bache"):
    """toile tendue qui fait poche"""
    a, b, c, d = map(Vector, (a, b, c, d))
    l = []
    for i in range(7):
        v = i / 6
        l.append([tuple(a.lerp(b, u / 8).lerp(d.lerp(c, u / 8), v) - Vector((0, 0, creux * 4 * math.sin(math.pi * u / 8) * v * (1 - v) + creux * 0.25 * math.sin(u * 2.1 + v * 5)))) for u in range(9)])
    p.grille(mat, l)


def cabane(p, x, y, z, w, d, h, rot=0.0, lit=True, toit=True, face=None):
    """une cabane : parois de récupération, porte, fenêtre éclairée, toit lesté de pneus"""
    p.pousser(Matrix.Translation((x, y, z)) @ Matrix.Rotation(rot, 4, "Z"))
    p.col((0, 0, h / 2), (w, d, h))
    p.boite("contreplaque", (0, 0, -0.06), (w + 0.2, d + 0.2, 0.12))
    for i, m in enumerate(faces(p, w, d)):
        L = w if i % 2 == 0 else d
        if i == 0:
            pu = R.uniform(0.2, max(0.25, L - 2.3))
            m.q(R.choice(TOLES), 0, pu, 0, h)
            m.q(R.choice(TOLES), pu, pu + 0.8, 1.95, h)
            m.b(R.choice(("contreplaque", "peint", "tole_b", "rouille")), pu, pu + 0.8, 0, 1.95, -0.05, 0.0)
            m.b("acier", pu + 0.68, pu + 0.73, 0.9, 1.0, 0.0, 0.05)
            f0, f1 = pu + 1.0, min(L - 0.12, pu + 2.1)
            if f1 - f0 > 0.35:
                mm = R.choice(TOLES)
                m.trou(mm, pu + 0.8, L, 0, h, f0, f1, 1.0, 1.85, 0.06)
                m.chassis(f0, f1, 1.0, 1.85, -0.03, 2, "bois", "vitre" if lit else "vide")
                if R.random() < 0.5:
                    tole_ondulee(p, R.choice(TOLES), m.P(f0 - 0.15, 1.85, 0.75), m.P(f1 + 0.15, 1.85, 0.75), m.P(f1 + 0.15, 2.05, 0.0), m.P(f0 - 0.15, 2.05, 0.0), 5)
            else:
                m.q(R.choice(TOLES), pu + 0.8, L, 0, h)
        else:
            k = 0.0
            while k < L - 0.01:                # panneaux dépareillés qui se chevauchent
                e = min(L, k + R.uniform(0.8, 1.6))
                if L - e < 0.4:
                    e = L
                m.b(R.choice(TOLES), k, e, 0, h, 0.0, R.uniform(0.01, 0.05))
                k = e
            if R.random() < 0.45:
                u = R.uniform(0.3, max(0.31, L - 1.1))
                m.b("contreplaque", u, u + 0.8, R.uniform(0.2, 1.2), 1.9, 0.03, 0.06)
            if R.random() < 0.4:
                m.clim(R.uniform(0.6, max(0.61, L - 0.6)), h - 0.95)
    if toit:
        a, b = w / 2 + 0.35, d / 2 + 0.4
        s = R.choice((-1, 1))
        z0, z1 = h + 0.05 + 0.16 * (1 - s), h + 0.05 + 0.16 * (1 + s)
        n = max(2, int(w / 1.3))
        for k in range(n):
            u0, u1 = -a + 2 * a * k / n - 0.05, -a + 2 * a * (k + 1) / n + 0.05
            e = R.uniform(-0.15, 0.15)
            tole_ondulee(p, R.choice(("tole_r", "tole", "tole_r", "tole_b")), (u0, -b + e, z0 + 0.01 * (k % 2)), (u1, -b + e, z0 + 0.01 * (k % 2)), (u1, b + e, z1), (u0, b + e, z1), 6)
        for k in range(R.randint(1, 3)):
            u, v = R.uniform(-w / 2 + 0.4, w / 2 - 0.4), R.uniform(-d / 2 + 0.4, d / 2 - 0.4)
            zz = z0 + (z1 - z0) * (v + b) / (2 * b) + 0.13
            if R.random() < 0.5:
                _pneu(p, Matrix.Translation((u, v, zz)))
            else:
                p.boite("parpaing", (u, v, zz), (0.4, 0.2, 0.2))
        if R.random() < 0.6:                   # antenne râteau ou parabole
            u = R.uniform(-w / 2 + 0.3, w / 2 - 0.3)
            p.cyl("acier", (u, 0, h), (u, 0, h + 2.0), 0.02, n=6)
            if R.random() < 0.5:
                for k in range(6):
                    p.boite("acier", (u, 0.0, h + 1.9), (0.02, 0.9, 0.02)) if k == 0 else p.boite("acier", (u, -0.5 + k * 0.17, h + 1.9), (0.5 - k * 0.05, 0.015, 0.015))
            else:
                parabole(p, (u, -0.15, h + 1.6))
    if lit:
        p.boite("lampe", (R.uniform(-w / 3, w / 3), -d / 2 - 0.08, h - 0.2), (0.12, 0.1, 0.12))
    p.tirer()


def parabole(p, c, r=0.38):
    c = Vector(c)
    n = 18
    l = []
    for i in range(5):
        q = r * i / 4
        l.append([(c.x + q * math.cos(t), c.y - 0.1 - 0.16 * (i / 4) ** 2, c.z + q * math.sin(t)) for t in (k * math.tau / n for k in range(n))])
    p.grille("peint", l, ferme=True)
    p.grille("peint", l[::-1], ferme=True)
    p.tuyau("acier", [(c.x, c.y - 0.25, c.z - r), (c.x, c.y - 0.5, c.z)], 0.012, 5)
    p.boite("noir", (c.x, c.y - 0.5, c.z), (0.07, 0.09, 0.07))


def escalier(p, a, b, l=0.9, mat="contreplaque"):
    """volée raide entre deux points, avec sa collision en pente"""
    a, b = Vector(a), Vector(b)
    n = max(4, int((b.z - a.z) / 0.24))
    h = Vector((b.x - a.x, b.y - a.y, 0)).normalized()
    c = Vector((-h.y, h.x, 0)) * l / 2
    for k in range(n):
        q = a.lerp(b, (k + 0.5) / n) + Vector((0, 0, (b.z - a.z) / n / 2))
        p.pousser(Matrix.Translation(q) @ Matrix.Rotation(math.atan2(h.y, h.x), 4, "Z"))
        p.boite(mat, (0, 0, 0), (0.26, l, 0.04))
        p.tirer()
    for s in (-1, 1):
        p.tuyau("acier", [tuple(a + c * s), tuple(b + c * s)], 0.035, 6)
        p.tuyau("acier", [tuple(a + c * s + Vector((0, 0, 0.9))), tuple(b + c * s + Vector((0, 0, 0.9)))], 0.02, 5)
    p.col_poly([tuple(a - c), tuple(a + c), tuple(b + c), tuple(b - c)])


def taudis(nom, seme):
    """cabanes empilées autour d'une ruelle, passerelles, linge, câbles : on grimpe dedans"""
    R.seed(seme)
    p = Piece(nom)
    p.boite("beton_use", (0, 0, -SOCLE / 2 - 0.02), (21, 21, SOCLE), dur=True)
    H = 2.55
    haut = {}
    for c in range(2):                         # deux rangées face à face
        s = -1 if c == 0 else 1
        x = -10.0
        while x < 8.0:
            w = R.uniform(3.2, 4.9)
            if x + w > 10.3:
                w = 10.3 - x
            if w < 2.2:
                break
            n = R.choice((1, 2, 2, 3, 3, 4)) if c == 0 else R.choice((2, 3, 4, 4, 5))
            z = 0.12
            for e in range(n):
                d = R.uniform(4.2, 5.6)
                dx, dy = (R.uniform(-0.45, 0.45), R.uniform(-0.5, 0.5)) if e else (0, 0)
                # rangée du devant tournée vers la rue, celle du fond vers la ruelle
                cabane(p, x + w / 2 + dx, (-6.8 if c == 0 else 5.6) + dy, z, w - 0.25, d, H - 0.12, 0.0 if (c or e % 2 == 0) else math.pi, R.random() < 0.75, e == n - 1)
                if e:
                    yb = (-6.8 - 2.9) if c == 0 else (5.6 - 2.9)
                    p.boite("contreplaque", (x + w / 2, yb, z - 0.06), (w, 1.5, 0.1), dur=True)
                    for q in range(int(w / 0.5) + 1):
                        p.boite("acier", (x + 0.05 + q * 0.5, yb - 0.72, z + 0.48), (0.025, 0.025, 0.96))
                    for q in (0.5, 0.96):
                        p.tuyau("rouille", [(x, yb - 0.72, z + q), (x + w, yb - 0.72, z + q)], 0.018, 5)
                    for q in (0.12, w - 0.12):
                        p.cyl("acier", (x + q, yb - 0.6, -0.1), (x + q, yb - 0.6, z), 0.045, n=7)
                    if R.random() < 0.3:       # linge
                        u = x + 0.3
                        while u < x + w - 0.5:
                            g = R.uniform(0.3, 0.6)
                            p.boite("tissu", (u + g / 2, yb - 0.75, z + 0.62), (g, 0.015, R.uniform(0.5, 0.8)))
                            u += g + 0.1
                z += H
            haut[(c, round(x))] = z
            for q in range(3):                 # poteaux d'angle, tuyaux
                u = x + R.uniform(0.2, w - 0.2)
                p.cyl(("plastique", "rouille", "acier")[q], (u, (-4.3 if c == 0 else 8.4), 0), (u, (-4.3 if c == 0 else 8.4), z - 0.4), 0.05, n=7)
            x += w + (0.0 if R.random() < 0.7 else 0.9)
    escalier(p, (-9.2, -0.4, 0.0), (-4.6, 1.3, H + 0.1))
    escalier(p, (9.0, 1.2, H + 0.1), (4.6, 1.2, H * 2 + 0.1))
    p.boite("contreplaque", (4.0, 1.4, H * 2 + 0.04), (2.4, 1.8, 0.1), dur=True)
    p.boite("contreplaque", (-3.6, 1.5, H + 0.04), (2.4, 1.6, 0.1), dur=True)
    # bâches et câbles au-dessus de la ruelle
    for k in range(4):
        u = -8 + k * 4.6
        if R.random() < 0.8:
            bache(p, (u, -4.2, 3.0 + R.uniform(0, 1.4)), (u + 3.4, -4.2, 3.0 + R.uniform(0, 1.4)), (u + 3.2, 2.6, 4.2 + R.uniform(0, 1)), (u + 0.2, 2.6, 4.2 + R.uniform(0, 1)), 0.3, "bache" if k % 2 else "tissu_sale")
    for k in range(12):
        a = Vector((R.uniform(-10, 10), -4.4, R.uniform(3, 8)))
        b = Vector((R.uniform(-10, 10), 3.0, R.uniform(3, 9)))
        p.tuyau("noir", [tuple(a.lerp(b, t / 7) - Vector((0, 0, 2.4 * (t / 7) * (1 - t / 7)))) for t in range(8)], 0.014, 4)
    for k in range(4):
        p.cyl("lanterne", (-7 + k * 4.4, -1.0, 3.0), (-7 + k * 4.4, -1.0, 3.3), 0.13, 0.16, n=10)
    f = faces(p, 20, 18.6)[0]
    for k in range(3):
        f.enseigne(R.uniform(2, 17), 2.5 + k * 1.1, R.uniform(2.4, 3.6), True, deport=0.5)
    for k in range(7):
        _sac(p, R.uniform(-9, 9), R.uniform(-3.4, 0.0), 0.0, R.uniform(0.28, 0.42), 1.0)
    return p


def ferraille(p, a, d, n=4, l=0.9):
    """fers à béton tordus qui sortent d'une cassure"""
    a, d = Vector(a), Vector(d).normalized()
    c = d.cross(Vector((0, 0, 1)))
    for k in range(n):
        o = a + c * R.uniform(-1.6, 1.6)
        q = d + Vector((R.uniform(-0.3, 0.3), R.uniform(-0.3, 0.3), R.uniform(-0.6, 0.2)))
        p.tuyau("rouille", [tuple(o), tuple(o + d * l * 0.45), tuple(o + d * l * 0.45 + q * l * R.uniform(0.3, 0.7))], 0.013, 5)


def bloc_casse(p, x, y, z, s, mat="beton_use"):
    p.pousser(Matrix.Translation((x, y, z)) @ Matrix.Rotation(R.uniform(0, 3), 4, "Z") @ Matrix.Rotation(R.uniform(-0.5, 0.5), 4, "X"))
    c = [(i * s * R.uniform(0.4, 0.7), j * s * R.uniform(0.3, 0.55), h * s * R.uniform(0.15, 0.4)) for h in (-1, 1) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for f in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
        p.poly(mat, [c[i] for i in f])
    p.tirer()


def ruine(nom, seme, et=5, nx=4, ny=4, T=5.1):
    """ossature de béton jamais finie ou éventrée : planchers à trous, murs de parpaings, squats, rampes : on y monte jusqu'en haut"""
    R.seed(seme)
    p = Piece(nom)
    E_ = 3.5
    w, d = nx * T, ny * T
    p.boite("beton_use", (0, 0, -SOCLE / 2), (w + 0.6, d + 0.6, SOCLE), dur=True)
    pos = lambda i, j: (-w / 2 + (i + 0.5) * T, -d / 2 + (j + 0.5) * T)
    pleins = [{(i, j) for i in range(nx) for j in range(ny)}]
    coin = R.choice(((0, 0), (nx - 1, 0)))      # l'angle éventré, côté rue
    for e in range(1, et + 1):
        q = set()
        for i in range(nx):
            for j in range(ny):
                loin = abs(i - coin[0]) + abs(j - coin[1])
                if loin < 1 + (e - 1) * 0.45 or R.random() < 0.1 + 0.05 * e:
                    continue
                q.add((i, j))
        q |= {(1, ny - 1), (2, ny - 1), (1, ny - 2), (2, ny - 2)} if e < et else set()
        pleins.append(q)
    rampes = {}
    for e in range(et):                        # rampes de décombres dans la travée du fond, en va-et-vient
        rampes[e] = 1 if e % 2 == 0 else -1
    for e in range(1, et + 1):
        z = e * E_
        for i, j in pleins[e]:
            x, y = pos(i, j)
            if (i, j) in ((1, ny - 1), (2, ny - 1)):   # trémie des rampes : demi-dalles aux extrémités
                s = -1 if i == 1 else 1
                p.boite("beton_use", (x + s * T * 0.36, y, z - 0.15), (T * 0.28, T, 0.3), dur=True)
                continue
            p.boite("beton_banche", (x, y, z - 0.15), (T, T, 0.3), dur=True, haut="beton_use")
            for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                v = (i + di, j + dj)
                if v not in pleins[e] and 0 <= v[0] < nx and 0 <= v[1] < ny:
                    ferraille(p, (x + di * T / 2, y + dj * T / 2, z - 0.15), (di, dj, 0), 5)
                    for k in range(5):          # bord déchiqueté
                        o = R.uniform(-T / 2, T / 2)
                        bloc_casse(p, x + di * (T / 2 + 0.1) + dj * o, y + dj * (T / 2 + 0.1) + di * o, z - 0.15, R.uniform(0.25, 0.7), "beton_banche")
    for e in range(et):
        z = e * E_
        for i in range(nx + 1):
            for j in range(ny + 1):
                vus = [(i - a, j - b) for a in (0, 1) for b in (0, 1)]
                if not any(v in pleins[e + 1] for v in vus):
                    if any(v in pleins[e] for v in vus):  # moignon
                        h = R.uniform(0.4, 2.2)
                        x, y = -w / 2 + i * T, -d / 2 + j * T
                        p.boite("beton_banche", (x, y, z + h / 2), (0.5, 0.5, h), dur=True)
                        for k in range(4):
                            p.tuyau("rouille", [(x + (k % 2 - 0.5) * 0.34, y + (k // 2 - 0.5) * 0.34, z + h), (x + (k % 2 - 0.5) * 0.4, y + (k // 2 - 0.5) * 0.4, z + h + R.uniform(0.4, 1.1))], 0.014, 5)
                    continue
                x, y = -w / 2 + i * T, -d / 2 + j * T
                p.boite("beton_banche", (x, y, z + E_ / 2 - 0.15), (0.5, 0.5, E_ - 0.3 + 0.3), dur=True, sans="hd")
        s = rampes[e]
        y = pos(0, ny - 1)[1]
        a, b = (-s * T * 0.72, z), (s * T * 0.72, z + E_)
        q = [(a[0], y - 1.5, a[1]), (b[0], y - 1.5, b[1]), (b[0], y + 1.5, b[1]), (a[0], y + 1.5, a[1])]
        if s < 0:
            q = q[::-1]
        p.poly("beton_use", q)
        p.poly("beton_banche", [(u, v, t - 0.22) for u, v, t in q[::-1]])
        for v in (-1.5, 1.5):
            f = [(a[0], y + v, a[1] - 0.22), (b[0], y + v, b[1] - 0.22), (b[0], y + v, b[1]), (a[0], y + v, a[1])]
            p.poly("beton_banche", f)
            p.poly("beton_banche", f[::-1])
        p.col_poly(q)
        # remplissages de façade
        for i in range(nx):
            for j in range(ny):
                if (i, j) not in pleins[e] or (e and (i, j) not in pleins[e + 1] and R.random() < 0.7):
                    continue
                x, y0 = pos(i, j)
                for di, dj, m in ((0, -1, 0), (0, 1, 2), (1, 0, 1), (-1, 0, 3)):
                    if 0 <= i + di < nx and 0 <= j + dj < ny:
                        continue
                    mur = [Mur(p, (x - T / 2, y0 - T / 2, z), (1, 0, 0), (0, -1, 0)), Mur(p, (x + T / 2, y0 - T / 2, z), (0, 1, 0), (1, 0, 0)), Mur(p, (x + T / 2, y0 + T / 2, z), (-1, 0, 0), (0, 1, 0)), Mur(p, (x - T / 2, y0 + T / 2, z), (0, -1, 0), (-1, 0, 0))][m]
                    a_ = R.random()
                    if e == 0 and a_ < 0.45:
                        continue
                    if a_ < 0.34:              # mur monté à moitié, en escalier
                        k = 0
                        hh = R.randint(2, 11)
                        while k < 12:
                            hh = max(1, min(13, hh + R.randint(-2, 2)))
                            u0 = 0.25 + k * (T - 0.5) / 12
                            mur.b("parpaing", u0, u0 + (T - 0.5) / 12, 0, hh * 0.24, -0.2, 0.0, "")
                            mur.p.poly("parpaing", [mur.P(u0 + (T - 0.5) / 12, 0, -0.2), mur.P(u0, 0, -0.2), mur.P(u0, hh * 0.24, -0.2), mur.P(u0 + (T - 0.5) / 12, hh * 0.24, -0.2)])
                            k += 1
                        c = Vector(mur.P(T / 2, 0.5, -0.1))
                        p.col(tuple(c), (T - 0.5 if m % 2 == 0 else 0.2, 0.2 if m % 2 == 0 else T - 0.5, 1.0))
                    elif a_ < 0.55:            # tôles et planches
                        k = 0.25
                        while k < T - 0.3:
                            v = min(T - 0.25, k + R.uniform(0.7, 1.3))
                            hh = R.uniform(1.8, E_ - 0.3)
                            P = mur.P
                            tole_ondulee(p, R.choice(TOLES), P(k, 0, -0.08), P(v, 0, -0.08), P(v, hh, -0.05), P(k, hh, -0.05), 5)
                            k = v
                        c = Vector(mur.P(T / 2, 0.8, -0.1))
                        p.col(tuple(c), (T - 0.5 if m % 2 == 0 else 0.15, 0.15 if m % 2 == 0 else T - 0.5, 1.6))
                    elif a_ < 0.68:            # bâche
                        P = mur.P
                        bache(p, P(0.3, 0.3, 0.1), P(T - 0.3, 0.2, 0.1), P(T - 0.3, E_ - 0.4, 0.0), P(0.3, E_ - 0.4, 0.0), 0.12, R.choice(("bache", "tissu_sale", "bache")))
                    elif e:                    # simple garde-corps de fortune
                        for q_ in (0.5, 1.0):
                            p.tuyau("rouille", [mur.P(0.25, q_, -0.1), mur.P(T - 0.25, q_ + R.uniform(-0.12, 0.12), -0.1)], 0.02, 5)
                    if R.random() < 0.3 and a_ < 0.55:
                        mur.b("lampe", T / 2 - 0.4, T / 2 + 0.4, E_ - 0.55, E_ - 0.5, -0.7, -0.6)
        # squats et gravats à l'étage
        for i, j in list(pleins[e]):
            if j == ny - 1 or R.random() > 0.42:
                if R.random() < 0.6:
                    x, y0 = pos(i, j)
                    for k in range(R.randint(4, 11)):
                        s_ = R.uniform(0.12, 0.45)
                        bloc_casse(p, x + R.gauss(0, 1.2), y0 + R.gauss(0, 1.2), z + s_ * 0.2, s_, R.choice(("beton_use", "beton_banche", "parpaing")))
                continue
            x, y0 = pos(i, j)
            if e and (i, j) in pleins[e + 1] and R.random() < 0.6:
                cabane(p, x + R.uniform(-0.5, 0.5), y0 + 0.4, z + 0.1, R.uniform(2.6, 3.6), R.uniform(2.2, 3.0), 2.3, R.choice((0, 0, math.pi / 2, -math.pi / 2)), True, False)
            else:
                p.boite("tissu_sale", (x, y0, z + 0.1), (1.9, 0.9, 0.18), ch=0.05)
                p.boite("contreplaque", (x + 1.5, y0 + 0.3, z + 0.25), (0.6, 0.6, 0.5))
                p.boite("lampe", (x + 1.5, y0 + 0.3, z + 0.58), (0.14, 0.14, 0.14))
    z = et * E_
    for i in range(nx + 1):                    # fers en attente au sommet
        for j in range(ny + 1):
            x, y = -w / 2 + i * T, -d / 2 + j * T
            if any((i - a, j - b) in pleins[et] for a in (0, 1) for b in (0, 1)):
                h = R.choice((0.3, 0.3, 1.2))
                p.boite("beton_banche", (x, y, z + h / 2), (0.5, 0.5, h), dur=True)
                for k in range(4):
                    a, b = (k % 2 - 0.5) * 0.34, (k // 2 - 0.5) * 0.34
                    p.tuyau("rouille", [(x + a, y + b, z + h), (x + a, y + b, z + h + 0.7), (x + a * R.uniform(0.6, 2.4), y + b * R.uniform(0.6, 2.4), z + h + R.uniform(1.1, 1.7))], 0.014, 5)
    ij = R.choice([q for q in pleins[et] if q[1] < ny - 1] or [(1, 1)])
    cabane(p, *pos(*ij), z + 0.1, 3.4, 3.0, 2.4, 0.0, True, True)
    f = faces(p, w, d)
    f[0].enseigne(w * 0.7, 4.0, 5.4, True, deport=0.4)
    f[1].enseigne(3.0, 7.0, 4.2, True, deport=0.4)
    return p


def petite_cabane(nom, seme):
    R.seed(seme)
    p = Piece(nom)
    w, d = R.uniform(3.0, 4.4), R.uniform(2.6, 3.4)
    p.boite("beton_use", (0, 0, -0.6), (w + 0.3, d + 0.3, 1.24))
    cabane(p, 0, 0, 0.12, w, d, 2.4)
    for x in (-w / 2, w / 2):
        p.cyl("bois", (x, -d / 2 - 1.7, -0.3), (x, -d / 2 - 1.7, 2.2), 0.05, n=7)
    bache(p, (-w / 2 - 0.1, -d / 2 - 1.8, 2.2), (w / 2 + 0.1, -d / 2 - 1.8, 2.2), (w / 2, -d / 2, 2.5), (-w / 2, -d / 2, 2.5), 0.16, "bache" if seme % 2 else "tissu_sale")
    _sac(p, w / 2 - 0.2, -d / 2 - 0.5, 0.0, 0.34, 0)
    p.boite("contreplaque", (-w / 2 + 0.6, -d / 2 - 0.6, 0.35), (0.8, 0.5, 0.7))
    for k in range(3):
        p.cyl("carrosserie", (-w / 2 + 0.4 + k * 0.2, -d / 2 - 0.6, 0.7), (-w / 2 + 0.4 + k * 0.2, -d / 2 - 0.6, 0.9), 0.06, n=8)
    return p


P_ = ("rideau", "rideau", "vitrine", "mur")
LISTE = {
    "ruine_a": lambda: ruine("ruine_a", 3, 5), "ruine_b": lambda: ruine("ruine_b", 11, 7), "ruine_c": lambda: ruine("ruine_c", 29, 3),
    "taudis_a": lambda: taudis("taudis_a", 5), "taudis_b": lambda: taudis("taudis_b", 8), "taudis_c": lambda: taudis("taudis_c", 14),
    "cabane_a": lambda: petite_cabane("cabane_a", 1), "cabane_b": lambda: petite_cabane("cabane_b", 2), "cabane_c": lambda: petite_cabane("cabane_c", 7),
    "pauvre_a": lambda: immeuble("pauvre_a", 7, 7, 6, {"mur": "beton_banche", "clim": 0.8, "balcons": 0.55, "sorte": "cage", "breches": 5, "rustines": 0.22, "grille": 0.4, "commerces": P_, "store": 0.2}, ens=5, secours=True),
    "pauvre_b": lambda: immeuble("pauvre_b", 7, 7, 4, {"mur": "brique", "rdc": "beton_use", "cadre": "beton", "clim": 0.7, "breches": 6, "rustines": 0.25, "grille": 0.3, "commerces": P_, "store": 0.3}, ens=4, secours=True),
    "pauvre_c": lambda: immeuble("pauvre_c", 7, 7, 8, {"mur": "beton_use", "clim": 0.7, "balcons": 0.7, "sorte": "cage", "breches": 6, "rustines": 0.2, "commerces": P_}, ens=5),
    "barre_p": lambda: immeuble("barre_p", 15, 7, 7, {"mur": "enduit", "clim": 0.7, "balcons": 0.5, "sorte": "cage", "breches": 9, "rustines": 0.2, "commerces": P_}, ens=5),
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
        print("CITE", nom, len(p.f), "faces", len(p.cf), "collisions", p.mats)
