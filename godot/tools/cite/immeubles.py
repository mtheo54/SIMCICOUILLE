# Immeubles de la ville du dessous :  blender -b --factory-startup --python tools/cite/immeubles.py -- assets/cite/modeles
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from base import *

OUT = sys.argv[sys.argv.index("--") + 1]
E, G = 3.2, 4.4                 # hauteur d'un étage, du rez-de-chaussée
SOCLE = 11.0                    # le mur continue sous terre : la rue est en pente


class Mur:
    """une face d'immeuble : u vers la droite vu de dehors, z en haut, d vers l'extérieur"""
    def __init__(s, p, o, u, n):
        s.p, s.o, s.u, s.n = p, Vector(o), Vector(u), Vector(n)

    def P(s, u, z, d=0.0):
        return tuple(s.o + s.u * u + s.n * d + Vector((0, 0, z)))

    def q(s, mat, u0, u1, z0, z1, d=0.0, uv=None):
        s.p.poly(mat, [s.P(u0, z0, d), s.P(u1, z0, d), s.P(u1, z1, d), s.P(u0, z1, d)], uv)

    def b(s, mat, u0, u1, z0, z1, d0, d1, sans="", dur=False):
        """boîte en saillie de d0 à d1"""
        P = s.P
        F = {"a": [P(u0, z0, d1), P(u1, z0, d1), P(u1, z1, d1), P(u0, z1, d1)], "h": [P(u0, z1, d1), P(u1, z1, d1), P(u1, z1, d0), P(u0, z1, d0)],
            "d": [P(u0, z0, d0), P(u1, z0, d0), P(u1, z0, d1), P(u0, z0, d1)], "g": [P(u0, z0, d0), P(u0, z0, d1), P(u0, z1, d1), P(u0, z1, d0)],
            "x": [P(u1, z0, d1), P(u1, z0, d0), P(u1, z1, d0), P(u1, z1, d1)], "r": [P(u1, z0, d0), P(u0, z0, d0), P(u0, z1, d0), P(u1, z1, d0)]}
        for k, f in F.items():
            if k not in sans and (k != "r" or "R" in sans):   # R : le dos aussi
                s.p.poly(mat, f)
        if dur:
            a, c = Vector(P(u0, z0, d0)), Vector(P(u1, z1, d1))
            s.p.col(tuple((a + c) / 2), [abs(c[i] - a[i]) for i in range(3)])

    def cyl(s, mat, a, b, r, **k):
        s.p.cyl(mat, s.P(*a), s.P(*b), r, **k)

    def trou(s, mat, u0, u1, z0, z1, a0, a1, h0, h1, prof, tab=None):
        """panneau de mur (u0..u1, z0..z1) percé d'une ouverture (a0..a1, h0..h1), avec ses tableaux"""
        s.q(mat, u0, a0, z0, z1)
        s.q(mat, a1, u1, z0, z1)
        s.q(mat, a0, a1, h1, z1)
        if h0 > z0 + 0.01:
            s.q(mat, a0, a1, z0, h0)
        t = tab or mat
        P = s.P
        s.p.poly(t, [P(a0, h0, 0), P(a1, h0, 0), P(a1, h0, -prof), P(a0, h0, -prof)])
        s.p.poly(t, [P(a0, h1, -prof), P(a1, h1, -prof), P(a1, h1, 0), P(a0, h1, 0)])
        s.p.poly(t, [P(a0, h0, 0), P(a0, h0, -prof), P(a0, h1, -prof), P(a0, h1, 0)])
        s.p.poly(t, [P(a1, h0, -prof), P(a1, h0, 0), P(a1, h1, 0), P(a1, h1, -prof)])

    def chassis(s, a0, a1, h0, h1, d, battants=2, mat="alu", verre="vitre", trav=0.0):
        """cadre, montants et une vitre par battant ; chaque battant montre sa part d'une même pièce"""
        e = 0.055
        s.b(mat, a0, a1, h0, h0 + e, d - 0.05, d, "g x d")
        s.b(mat, a0, a1, h1 - e, h1, d - 0.05, d, "g x h")
        L = (a1 - a0) / battants
        for k in range(battants + 1):
            c = a0 + k * L
            s.b(mat, max(c - e / 2, a0), min(c + e / 2, a1), h0, h1, d - 0.05, d, "h d")
        if trav:
            s.b(mat, a0, a1, h0 + trav - e / 2, h0 + trav + e / 2, d - 0.05, d, "g x")
        g = R.randint(0, 63)
        f = R.randint(0, 63)
        s.q(verre, a0, a1, h0, h1, d - 0.03, [(g, f), (g + 1, f), (g + 1, f + 1), (g, f + 1)])

    def clim(s, u, z):
        """groupe extérieur sur ses équerres, avec sa grille ronde et ses tuyaux"""
        s.b("peint", u - 0.42, u + 0.42, z, z + 0.62, 0.12, 0.44)
        s.cyl("noir", (u - 0.12, z + 0.31, 0.44), (u - 0.12, z + 0.31, 0.455), 0.25, n=14)
        s.cyl("acier", (u - 0.12, z + 0.31, 0.455), (u - 0.12, z + 0.31, 0.47), 0.07, n=8)
        for k in (-0.32, 0.32):
            s.b("acier", u + k - 0.02, u + k + 0.02, z - 0.05, z, 0.0, 0.5)
        s.p.tuyau("plastique", [s.P(u + 0.36, z + 0.2, 0.3), s.P(u + 0.52, z + 0.2, 0.3), s.P(u + 0.52, z + 0.2, 0.05), s.P(u + 0.52, z + 1.1, 0.05)], 0.03, 6)

    def balcon(s, u0, u1, z, prof=1.15, plein=False, mat="beton_use", sorte=None):
        """dalle avec larmier, garde-corps au choix : barreaux, verre, plein, cage (fermé à la sauvage) ; et ce qu'on y range"""
        sorte = sorte or ("plein" if plein else "barreaux")
        P = s.P
        s.b(mat, u0, u1, z - 0.17, z, 0.0, prof, dur=True)
        s.b(mat, u0, u1, z - 0.23, z - 0.17, prof - 0.07, prof, "h")          # larmier
        s.b("carrelage", u0 + 0.05, u1 - 0.05, z, z + 0.015, 0.0, prof - 0.12, "ag")
        for x in (u0 + 0.22, u1 - 0.3):                                          # corbeaux
            s.p.poly(mat, [P(x, z - 0.17, prof * 0.75), P(x + 0.09, z - 0.17, prof * 0.75), P(x + 0.09, z - 0.45, 0.0), P(x, z - 0.45, 0.0)][::-1])
            for q, o in ((x, 0), (x + 0.09, 1)):
                f = [P(q, z - 0.45, 0), P(q, z - 0.17, prof * 0.75), P(q, z - 0.17, 0)]
                s.p.poly(mat, f if o else f[::-1])
        s.cyl("plastique", (u1 - 0.12, z - 0.12, prof), (u1 - 0.12, z - 0.14, prof + 0.12), 0.025, n=7)   # trop-plein
        if sorte == "plein":
            s.b(mat, u0, u1, z, z + 1.0, prof - 0.1, prof)
            s.p.poly(mat, [P(u1, z, prof - 0.1), P(u0, z, prof - 0.1), P(u0, z + 1.0, prof - 0.1), P(u1, z + 1.0, prof - 0.1)])
            s.b("beton", u0 - 0.02, u1 + 0.02, z + 1.0, z + 1.06, prof - 0.13, prof + 0.03, dur=True)
            for x in (u0, u1 - 0.08):
                s.b(mat, x, x + 0.08, z, z + 1.0, 0.0, prof)
                s.p.poly(mat, [P(x + 0.08, z, 0), P(x, z, 0), P(x, z + 1.0, 0), P(x + 0.08, z + 1.0, 0)])
        elif sorte == "verre":
            n = max(2, round((u1 - u0) / 0.95))
            for k in range(n + 1):
                x = u0 + 0.03 + k * (u1 - u0 - 0.06) / n
                s.b("alu", x - 0.02, x + 0.02, z - 0.12, z + 1.0, prof - 0.03, prof + 0.02)
            for a, b_ in ((u0 + 0.05, u1 - 0.05),):
                s.b("verre", a, b_, z + 0.08, z + 0.98, prof - 0.012, prof, "ghdx")
                s.p.poly("verre", [P(b_, z + 0.08, prof - 0.012), P(a, z + 0.08, prof - 0.012), P(a, z + 0.98, prof - 0.012), P(b_, z + 0.98, prof - 0.012)])
            for x in (u0 + 0.02, u1 - 0.02):
                q = [P(x, z + 0.08, 0.05), P(x, z + 0.08, prof - 0.05), P(x, z + 0.98, prof - 0.05), P(x, z + 0.98, 0.05)]
                s.p.poly("verre", q)
                s.p.poly("verre", q[::-1])
            s.p.tuyau("alu", [P(u0, z + 1.03, 0), P(u0, z + 1.03, prof), P(u1, z + 1.03, prof), P(u1, z + 1.03, 0)], 0.028, 5)
            s.b("neon_c", u0 + 0.1, u1 - 0.1, z - 0.18, z - 0.165, prof - 0.1, prof - 0.07)
        else:
            n = int((u1 - u0) / 0.15)
            for k in range(n + 1):
                x = u0 + 0.03 + k * (u1 - u0 - 0.06) / n
                s.b("acier", x - 0.009, x + 0.009, z + 0.09, z + 1.0, prof - 0.05, prof - 0.032, "hdgxR")
            m_ = max(1, int(prof / 0.19))
            for x in (u0, u1 - 0.018):
                for k in range(1, m_):
                    s.b("acier", x, x + 0.018, z + 0.09, z + 1.0, k * prof / m_ - 0.009, k * prof / m_ + 0.009, "hda")
                s.b("acier", x - 0.01, x + 0.03, z + 0.06, z + 0.09, 0.0, prof - 0.02)
            s.b("acier", u0, u1, z + 0.06, z + 0.09, prof - 0.055, prof - 0.025)
            s.p.tuyau("acier", [P(u0 + 0.01, z + 1.02, 0), P(u0 + 0.01, z + 1.02, prof - 0.04), P(u1 - 0.01, z + 1.02, prof - 0.04), P(u1 - 0.01, z + 1.02, 0)], 0.026, 5)
            for k in range(0, n, 9):                                              # volutes
                x = u0 + 0.03 + (k + 3) * (u1 - u0 - 0.06) / n
                if x < u1 - 0.2:
                    s.p.tuyau("acier", [P(x + 0.055 * math.cos(t), z + 0.86 + 0.055 * math.sin(t), prof - 0.04) for t in [q * math.tau / 7 for q in range(8)]], 0.007, 3)
        c = Vector(P((u0 + u1) / 2, z + 0.52, prof - 0.04))
        e = s.u * (u1 - u0) + s.n * 0.08
        s.p.col(tuple(c), (abs(e.x), abs(e.y), 1.04))
        if sorte == "cage":                                                       # fermé avec ce qu'on a trouvé
            H = 2.45
            t = R.choice(("tole_r", "tole_b", "tole", "contreplaque"))
            s.b(t, u0 - 0.05, u1 + 0.05, z + H, z + H + 0.05, 0.0, prof + 0.3)
            for x in (u0, u1 - 0.04):
                s.b("acier", x, x + 0.04, z + 1.0, z + H, prof - 0.06, prof - 0.02)
            if R.random() < 0.5:
                for k in range(int((u1 - u0) / 0.2)):
                    x = u0 + 0.1 + k * 0.2
                    s.b("rouille", x - 0.008, x + 0.008, z + 1.0, z + H, prof - 0.045, prof - 0.03, "h d")
                for q in (1.45, 1.95):
                    s.b("rouille", u0, u1, z + q, z + q + 0.02, prof - 0.05, prof - 0.03)
            else:
                k = u0
                while k < u1 - 0.05:
                    v = min(u1, k + R.uniform(0.5, 0.95))
                    if R.random() < 0.65:
                        s.b(R.choice(("tole_r", "tole_b", "contreplaque", "tole_v", "bache")), k, v, z + R.choice((0.0, 0.05, 1.0)), z + R.uniform(1.7, H), prof - 0.02, prof + 0.01)
                    k = v
        s.rangement(u0, u1, z, prof, sorte)

    def rangement(s, u0, u1, z, prof, sorte):
        """objets d'un balcon : pots, chaise, vélo d'appartement, bassines, parabole"""
        P = s.P
        x = u0 + 0.25
        while x < u1 - 0.3:
            a = R.random()
            y = R.uniform(0.35, prof - 0.3)
            if a < 0.3:                          # plante en pot
                r = R.uniform(0.1, 0.17)
                s.cyl(R.choice(("tuile", "carrosserie", "beton")), (x, z, y), (x, z + r * 1.8, y), r * 0.75, r2=r, n=6)
                for k in range(3):
                    t = R.uniform(0, 3.14)
                    g = R.uniform(0.2, 0.34)
                    c, h = math.cos(t) * g, z + r * 1.6
                    q = [P(x - c, h, y - math.sin(t) * g * 0.6), P(x + c, h, y + math.sin(t) * g * 0.6), P(x + c * 1.1, h + g * 2.1, y + math.sin(t) * g * 0.6), P(x - c * 1.1, h + g * 2.1, y - math.sin(t) * g * 0.6)]
                    s.p.poly("feuille", q, [(0, 0), (1, 0), (1, 1), (0, 1)])
            elif a < 0.42:                       # caisses
                for k in range(R.randint(1, 3)):
                    s.b(R.choice(("carton", "plastique", "carrosserie")), x - 0.18, x + 0.18, z + k * 0.28, z + 0.27 + k * 0.28, y - 0.13, y + 0.15)
            elif a < 0.5:                        # chaise
                s.b("plastique", x - 0.2, x + 0.2, z + 0.42, z + 0.46, y - 0.2, y + 0.2)
                s.b("plastique", x - 0.2, x + 0.2, z + 0.46, z + 0.88, y - 0.2, y - 0.16)
                for i in (-0.18, 0.16):
                    for j in (-0.18, 0.16):
                        s.b("plastique", x + i, x + i + 0.03, z, z + 0.42, y + j, y + j + 0.03, "h d")
            elif a < 0.57 and sorte != "verre":  # parabole accrochée au garde-corps
                n = 10
                c = z + 1.15
                l = [[P(x + 0.32 * i / 2 * math.cos(t), c + 0.32 * i / 2 * math.sin(t), prof + 0.12 + 0.12 * (i / 2) ** 2) for t in (k * math.tau / n for k in range(n))] for i in range(3)]
                s.p.grille("peint", l, ferme=True)
                s.p.grille("peint", l[::-1], ferme=True)
                s.cyl("acier", (x, c, prof - 0.05), (x, c, prof + 0.13), 0.025, n=6)
                s.p.tuyau("acier", [P(x, c - 0.3, prof + 0.24), P(x, c - 0.05, prof + 0.5)], 0.01, 4)
            x += R.uniform(0.45, 0.95)
        if R.random() < 0.5:
            s.b("lampe", (u0 + u1) / 2 - 0.12, (u0 + u1) / 2 + 0.12, z + 2.3, z + 2.38, 0.02, 0.14)

    def breche(s, u, w, z, h, mur, et=1, prof=4.2):
        """mur éventré : bord déchiqueté dans l'épaisseur, pièces à l'abandon derrière, planchers rompus, ferrailles, suie"""
        P = s.P
        c0, c1 = u + w / 2, z + h * et / 2
        H = h * et
        ang = sorted([math.atan2(b, a) % math.tau for a in (-w / 2, w / 2) for b in (-H / 2, H / 2)] + [(k + R.uniform(0.1, 0.9)) * math.tau / 22 for k in range(22)])
        ext, inn = [], []
        r0 = R.uniform(0.66, 0.8)
        for t in ang:
            c, q = math.cos(t), math.sin(t)
            r = min(w / 2 / max(abs(c), 1e-6), H / 2 / max(abs(q), 1e-6))
            ext.append((c0 + c * r, c1 + q * r))
            k = max(0.5, min(0.93, r0 + R.uniform(-0.13, 0.13)))
            inn.append((c0 + c * r * k, c1 + q * r * k))
        n = len(ang)
        for i in range(n):
            j = (i + 1) % n
            s.p.poly(mur, [P(*ext[i], 0), P(*ext[j], 0), P(*inn[j], 0), P(*inn[i], 0)])
            # tranche en deux couches : enduit puis brique, la seconde plus rongée
            m_ = [((a[0] - c0) * 0.94 + c0, (a[1] - c1) * 0.94 + c1) for a in (inn[i], inn[j])]
            s.p.poly("beton_use", [P(*inn[i], 0), P(*inn[j], 0), P(*inn[j], -0.09), P(*inn[i], -0.09)])
            s.p.poly("brique", [P(*inn[i], -0.09), P(*inn[j], -0.09), P(*m_[1], -0.11), P(*m_[0], -0.11)])
            s.p.poly("brique", [P(*m_[0], -0.11), P(*m_[1], -0.11), P(*m_[1], -0.34), P(*m_[0], -0.34)])
        for e in range(et):
            z0 = z + e * h
            fini = R.choice(("enduit", "carrelage", "beton_use", "enduit"))
            f = 0.34 if e == 0 else R.uniform(0.5, 1.1)       # les planchers du haut sont rompus plus en arrière
            s.p.poly("beton_use", [P(u, z0, -f), P(u + w, z0, -f), P(u + w, z0, -prof), P(u, z0, -prof)])
            if e:
                s.p.poly("beton_banche", [P(u, z0 - 0.24, -f), P(u + w, z0 - 0.24, -f), P(u + w, z0, -f), P(u, z0, -f)])
                for k in range(7):
                    x = u + R.uniform(0.2, w - 0.2)
                    s.p.tuyau("rouille", [P(x, z0 - 0.12, -f), P(x, z0 - 0.14, -f + 0.3), P(x + R.uniform(-0.2, 0.2), z0 - R.uniform(0.2, 0.7), -f + R.uniform(0.35, 0.6))], 0.011, 4)
            t_ = z0 + h - (0.24 if e < et - 1 else 0.0)
            s.p.poly("beton_banche", [P(u, t_, -prof), P(u + w, t_, -prof), P(u + w, t_, -0.3), P(u, t_, -0.3)])
            s.p.poly(fini, [P(u, z0, -prof), P(u + w, z0, -prof), P(u + w, z0 + h, -prof), P(u, z0 + h, -prof)])
            s.p.poly(fini, [P(u, z0, -0.3), P(u, z0, -prof), P(u, z0 + h, -prof), P(u, z0 + h, -0.3)])
            s.p.poly(fini, [P(u + w, z0, -prof), P(u + w, z0, -0.3), P(u + w, z0 + h, -0.3), P(u + w, z0 + h, -prof)])
            s.b("peint", u + w * 0.3, u + w * 0.3 + 0.85, z0, z0 + 2.05, -prof, -prof + 0.05)
            for k in range(8):                                # décombres
                g = R.uniform(0.1, 0.36)
                x, y = u + R.uniform(0.3, w - 0.3), -R.uniform(f + 0.1, prof * 0.6)
                s.b(R.choice(("beton_use", "brique", "parpaing", "contreplaque")), x - g / 2, x + g / 2, z0, z0 + g * R.uniform(0.4, 0.9), y - g / 2, y + g / 2)
            a = R.random()
            if a < 0.45:                                      # quelqu'un vit là
                s.b("tissu_sale", u + 0.4, u + min(2.2, w - 0.3), z0, z0 + 0.22, -prof + 0.3, -prof + 1.2)
                s.b("lampe", u + w - 0.8, u + w - 0.62, z0 + 0.5, z0 + 0.68, -prof + 0.4, -prof + 0.58)
                s.b("contreplaque", u + w - 1.0, u + w - 0.45, z0, z0 + 0.5, -prof + 0.25, -prof + 0.75)
            elif a < 0.6:
                s.b("lampe", u + w / 2 - 0.5, u + w / 2 + 0.5, t_ - 0.06, t_ - 0.02, -prof + 1.0, -prof + 1.12)
            else:
                x = u + w * R.uniform(0.3, 0.7)               # plafonnier arraché
                s.p.tuyau("noir", [P(x, t_, -1.6), P(x + 0.1, t_ - 0.5, -1.5), P(x + 0.02, t_ - 0.9, -1.55)], 0.012, 4)
        for k in range(9):                                    # fers et gaines qui pendent du haut du trou
            i = R.randint(0, n - 1)
            if inn[i][1] > c1:
                q = inn[i]
                s.p.tuyau(R.choice(("rouille", "rouille", "noir")), [P(q[0], q[1], -0.2), P(q[0], q[1] - 0.1, 0.05), P(q[0] + R.uniform(-0.2, 0.2), q[1] - R.uniform(0.3, 0.9), R.uniform(0.0, 0.25))], 0.011, 4)
        l = w * 0.8                                           # traînée de suie au-dessus
        s.p.poly("crasse", [P(c0 - l / 2, c1 + H * 0.28, 0.012), P(c0 + l / 2, c1 + H * 0.28, 0.012), P(c0 + l / 2, c1 + H * 0.28 + 3.2, 0.012), P(c0 - l / 2, c1 + H * 0.28 + 3.2, 0.012)], [(0.75, 0.5), (1.0, 0.5), (1.0, 0.25), (0.75, 0.25)])

    def rustine(s, u, w, z, h, mur):
        """fenêtre condamnée ou mur réparé avec des tôles"""
        s.q(mur, u, u + w, z, z + h)
        for k in range(R.randint(2, 4)):
            a, b = R.uniform(0.1, w * 0.45), R.uniform(w * 0.5, w - 0.1)
            c, d = R.uniform(0.3, h * 0.45), R.uniform(h * 0.5, h - 0.2)
            s.b(R.choice(("tole_r", "tole_b", "contreplaque", "tole", "tole_v")), u + a, u + b, z + c, z + d, 0.0, 0.03 + k * 0.014)

    def gouttiere(s, u, h, mat="plastique"):
        s.cyl(mat, (u, -2.0, 0.09), (u, h, 0.09), 0.055, n=8, bouts=False)
        z = 1.0
        while z < h:
            s.b("acier", u - 0.08, u + 0.08, z, z + 0.05, 0.0, 0.16)
            z += 3.2

    def enseigne(s, u, z, h, haut=True, n=None, deport=0.35):
        """caisson en drapeau (haute, 1:3) ou à plat (large, 2:1)"""
        n = R.randint(0, 15 if haut else 7) if n is None else n
        if haut:
            w = h / 3
            c, l = n % 8, n // 8
            uv = [(c / 8, 1 - (l + 1) * 0.375), ((c + 1) / 8, 1 - (l + 1) * 0.375), ((c + 1) / 8, 1 - l * 0.375), (c / 8, 1 - l * 0.375)]
            d0, d1, e = deport, deport + w, 0.16
            for k in (0.18, 0.82):
                s.b("acier", u - 0.04, u + 0.04, z + h * k - 0.05, z + h * k + 0.05, 0, d0)
            P = s.P
            s.p.poly("enseigne", [P(u - e, z, d0), P(u - e, z, d1), P(u - e, z + h, d1), P(u - e, z + h, d0)], uv)
            s.p.poly("enseigne", [P(u + e, z, d1), P(u + e, z, d0), P(u + e, z + h, d0), P(u + e, z + h, d1)], uv)
            s.p.poly("acier", [P(u - e, z, d1), P(u + e, z, d1), P(u + e, z + h, d1), P(u - e, z + h, d1)])
            s.p.poly("acier", [P(u - e, z + h, d1), P(u + e, z + h, d1), P(u + e, z + h, d0), P(u - e, z + h, d0)])
            s.p.poly("acier", [P(u - e, z, d0), P(u + e, z, d0), P(u + e, z, d1), P(u - e, z, d1)])
            a, b = Vector(P(u - e, z, d0)), Vector(P(u + e, z + h, d1))
            s.p.col(tuple((a + b) / 2), [abs(b[i] - a[i]) for i in range(3)])
        else:
            w = h * 2
            c, l = n % 4, n // 4
            s.b("acier", u - w / 2 - 0.05, u + w / 2 + 0.05, z - 0.05, z + h + 0.05, 0.0, 0.22)
            s.q("enseigne", u - w / 2, u + w / 2, z, z + h, 0.225, [(c / 4, 0.125 - l * 0.125), ((c + 1) / 4, 0.125 - l * 0.125), ((c + 1) / 4, 0.25 - l * 0.125), (c / 4, 0.25 - l * 0.125)])


# ---------------------------------------------------------------- travées

def baie(m, u, w, z, h, st):
    """une travée d'étage : fenêtre en creux, appui, et selon la chance climatiseur, balcon, store, linge"""
    mur = st["mur"]
    a = R.random()
    t = st.get("fen", "simple")
    if R.random() < st.get("rustines", 0.0):
        m.rustine(u, w, z, h, mur)
        return
    if a < st.get("aveugle", 0.06):
        m.q(mur, u, u + w, z, z + h)
        if R.random() < 0.5:
            m.b("acier", u + w * 0.35, u + w * 0.65, z + 1.6, z + 2.0, 0.0, 0.06)
        return
    if t == "bandeau":                      # fenêtres filantes
        m.trou(mur, u, u + w, z, z + h, u, u + w, z + 0.95, z + h - 0.45, 0.16)
        m.chassis(u, u + w, z + 0.95, z + h - 0.45, -0.1, 2, trav=0.45)
        m.b("alu", u, u + w, z + 0.87, z + 0.95, 0.0, 0.07, "g x")
        return
    porte = R.random() < st.get("balcons", 0.0)
    l = st.get("larg", 1.7) if not porte else min(w - 0.7, 2.1)
    b0 = z + (0.06 if porte else st.get("allege", 0.9))
    b1 = z + st.get("lint", 2.55)
    c = u + w / 2
    m.trou(mur, u, u + w, z, z + h, c - l / 2, c + l / 2, b0, b1, 0.24, st.get("tab"))
    m.chassis(c - l / 2, c + l / 2, b0, b1, -0.15, 2 if l > 1.2 else 1, trav=0.0 if porte or R.random() < 0.6 else (b1 - b0) * 0.7)
    if porte:
        m.balcon(u + 0.12, u + w - 0.12, z, mat=st.get("dalle", "beton_use"), prof=st.get("prof", 1.15), sorte=st.get("sorte") or ("plein" if st.get("plein") else None))
        if R.random() < 0.35:                 # linge qui sèche
            x = u + 0.4
            while x < u + w - 0.6:
                lg = R.uniform(0.3, 0.6)
                m.b("tissu", x, x + lg, z + R.uniform(1.1, 1.4), z + 2.1, 0.85, 0.87)
                x += lg + 0.08
            m.b("acier", u + 0.2, u + w - 0.2, z + 2.1, z + 2.13, 0.85, 0.88)
        if R.random() < 0.6:
            m.clim(u + w - 0.75, z + 0.02)
        return
    m.b(st.get("appui", "beton"), c - l / 2 - 0.08, c + l / 2 + 0.08, b0 - 0.08, b0, 0.0, 0.1)
    if st.get("cadre") and R.random() < 0.9:
        m.b(st["cadre"], c - l / 2 - 0.14, c + l / 2 + 0.14, b1, b1 + 0.16, 0.0, 0.08)
    if R.random() < st.get("clim", 0.3):
        m.clim(c + R.choice((-0.3, 0.3)), z + 0.12)
    if R.random() < st.get("grille", 0.0):
        for k in range(9):
            x = c - l / 2 + 0.06 + k * (l - 0.12) / 8
            m.b("acier", x - 0.008, x + 0.008, b0 + 0.02, b1 - 0.02, 0.02, 0.036, "h d")
    if R.random() < st.get("store", 0.0):
        P = m.P
        m.p.poly("tissu", [P(c - l / 2 - 0.1, b1 - 0.35, 0.8), P(c + l / 2 + 0.1, b1 - 0.35, 0.8), P(c + l / 2 + 0.1, b1 + 0.1, 0.02), P(c - l / 2 - 0.1, b1 + 0.1, 0.02)])
        m.p.poly("tissu", [P(c - l / 2 - 0.1, b1 + 0.08, 0.02), P(c + l / 2 + 0.1, b1 + 0.08, 0.02), P(c + l / 2 + 0.1, b1 - 0.37, 0.8), P(c - l / 2 - 0.1, b1 - 0.37, 0.8)])


def rez(m, u, w, st, sorte):
    """rez-de-chaussée : vitrine, rideau de fer, entrée ou mur technique"""
    mur = st.get("rdc", st["mur"])
    m.q(mur, u, u + w, -SOCLE, 0.0)
    if sorte == "vitrine":
        m.trou(mur, u, u + w, 0, G, u + 0.2, u + w - 0.2, 0.35, 3.0, 0.35, "acier")
        m.chassis(u + 0.2, u + w - 0.2, 0.35, 3.0, -0.3, 2, "acier", "vitrine", 2.2)
        m.b("acier", u + 0.05, u + w - 0.05, 3.05, 3.2, 0.0, 0.9, dur=True)
        m.b("lampe", u + 0.3, u + w - 0.3, 3.02, 3.05, 0.35, 0.5)
        m.enseigne(u + w / 2, 3.28, min(1.0, (w - 0.3) / 2), False)
    elif sorte == "rideau":
        m.trou(mur, u, u + w, 0, G, u + 0.2, u + w - 0.2, 0.0, 3.1, 0.22, "acier")
        m.q("tole", u + 0.2, u + w - 0.2, 0.0, 3.1, -0.2)
        m.b("acier", u + 0.15, u + w - 0.15, 3.0, 3.35, 0.0, 0.3)
        if R.random() < 0.6:
            m.enseigne(u + w / 2, 3.42, min(0.8, (w - 0.4) / 2), False)
    elif sorte == "entree":
        m.trou(mur, u, u + w, 0, G, u + w / 2 - 0.9, u + w / 2 + 0.9, 0.0, 2.5, 0.6, "carrelage")
        m.chassis(u + w / 2 - 0.9, u + w / 2 + 0.9, 0.0, 2.5, -0.55, 2, "acier", "vitrine")
        m.b("beton", u + 0.2, u + w - 0.2, 2.75, 2.9, 0.0, 1.3, dur=True)
        m.b("lampe", u + w / 2 - 0.5, u + w / 2 + 0.5, 2.72, 2.75, 0.4, 0.55)
        for k in (0.35, w - 0.35):
            m.b("acier", u + k - 0.12, u + k + 0.12, 1.1, 1.7, 0.0, 0.09)
    else:
        m.q(mur, u, u + w, 0, G)
        a = R.random()
        if a < 0.35:                          # gaines et compteurs
            for k in range(3):
                m.cyl("acier", (u + 0.6 + k * 0.28, -0.5, 0.1), (u + 0.6 + k * 0.28, G, 0.1), 0.05 + 0.03 * (k == 1), n=8, bouts=False)
            m.b("acier", u + 0.45, u + 1.35, 1.0, 1.9, 0.0, 0.22)
        elif a < 0.6:
            m.trou(mur, u, u + w, 0, G, u + w / 2 - 0.55, u + w / 2 + 0.55, 0.0, 2.15, 0.12) if False else None
            m.b("peint", u + w / 2 - 0.55, u + w / 2 + 0.55, 0.0, 2.15, 0.0, 0.05)
            m.b("lampe", u + w / 2 - 0.15, u + w / 2 + 0.15, 2.3, 2.4, 0.0, 0.18)
        elif a < 0.8:                         # grille de ventilation
            m.b("noir", u + 0.5, u + w - 0.5, 2.4, 3.6, 0.0, 0.03)
            for k in range(9):
                m.b("acier", u + 0.45, u + w - 0.45, 2.4 + k * 0.14, 2.45 + k * 0.14, 0.02, 0.1)


# ---------------------------------------------------------------- toits

def toit(p, w, d, h, st, terrasse=False):
    """acrotère, étanchéité, édicule d'escalier, réservoirs, gaines, antennes : la ville se parcourt aussi par là"""
    mur = st["mur"]
    p.poly("beton_use", [(-w / 2, -d / 2, h), (w / 2, -d / 2, h), (w / 2, d / 2, h), (-w / 2, d / 2, h)])
    for x, y, a, b in ((0, -d / 2 + 0.12, w, 0.24), (0, d / 2 - 0.12, w, 0.24), (-w / 2 + 0.12, 0, 0.24, d - 0.48), (w / 2 - 0.12, 0, 0.24, d - 0.48)):
        p.boite(mur, (x, y, h + 0.35), (a, b, 0.7), sans="d")
        p.boite("alu", (x, y, h + 0.73), (a + 0.06, b + 0.06, 0.06), dur=False)
        p.col((x, y, h + 0.38), (a, b, 0.76))
    if terrasse:
        return
    ex, ey = -w / 2 + 3.2, d / 2 - 3.4
    p.boite(mur, (ex, ey, h + 1.4), (3.6, 4.0, 2.8), sans="d", dur=True, haut="beton_use")
    p.boite("beton", (ex, ey, h + 2.88), (4.0, 4.4, 0.16), dur=True)
    p.boite("peint", (ex, ey - 2.02, h + 1.05), (1.0, 0.06, 2.1))
    p.boite("lampe", (ex, ey - 2.1, h + 2.3), (0.4, 0.14, 0.1))
    # réservoir sur pieds
    rx, ry = w / 2 - 3.0, d / 2 - 3.0
    for x in (-1, 1):
        for y in (-1, 1):
            p.boite("acier", (rx + x * 0.9, ry + y * 0.9, h + 0.7), (0.1, 0.1, 1.4), sans="d")
    p.cyl("peint", (rx, ry, h + 1.4), (rx, ry, h + 3.7), 1.35, n=22, dur=True)
    p.cyl("peint", (rx, ry, h + 3.7), (rx, ry, h + 4.05), 1.35, 0.25, n=22)
    p.tuyau("acier", [(rx - 1.4, ry, h + 2.0), (rx - 1.9, ry, h + 2.0), (rx - 1.9, ry, h + 0.15), (rx - 4.5, ry, h + 0.15)], 0.06)
    # climatisation et gaines
    n = max(2, int(w / 6))
    for k in range(n):
        x = -w / 2 + 3.0 + k * (w - 6.0) / max(n - 1, 1)
        y = -d / 2 + 3.0 + R.uniform(0, 1.5)
        p.boite("peint", (x, y, h + 0.85), (1.9, 1.3, 1.1), dur=True)
        p.boite("acier", (x, y, h + 0.15), (1.7, 1.1, 0.3), sans="hd")
        p.cyl("noir", (x, y, h + 1.4), (x, y, h + 1.42), 0.5, n=16)
        for q in range(4):
            p.boite("acier", (x, y - 0.36 + q * 0.24, h + 1.44), (1.0, 0.02, 0.02))
    p.tuyau("alu", [(-w / 2 + 3, -0.5, h + 0.4), (w / 2 - 5, -0.5, h + 0.4), (w / 2 - 5, 1.5, h + 0.4), (w / 2 - 5, 1.5, h + 1.6)], 0.32, 12)
    ax = R.uniform(-w / 4, w / 4)
    p.cyl("acier", (ax, d / 2 - 1.2, h), (ax, d / 2 - 1.2, h + 6.5), 0.05, 0.03, n=6)
    for k in range(4):
        p.boite("acier", (ax, d / 2 - 1.2, h + 4.0 + k * 0.7), (1.6 - k * 0.28, 0.03, 0.03))
    p.boite("feu_rouge", (ax, d / 2 - 1.2, h + 6.55), (0.12, 0.12, 0.12))


def faces(p, w, d):
    return [Mur(p, (-w / 2, -d / 2, 0), (1, 0, 0), (0, -1, 0)), Mur(p, (w / 2, -d / 2, 0), (0, 1, 0), (1, 0, 0)),
        Mur(p, (w / 2, d / 2, 0), (-1, 0, 0), (0, 1, 0)), Mur(p, (-w / 2, d / 2, 0), (0, -1, 0), (-1, 0, 0))]


def immeuble(nom, nx, ny, et, st, bw=3.0, ens=3, secours=False, coursive=False):
    p = Piece(nom)
    w, d = nx * bw, ny * bw
    h = G + et * E
    p.col((0, 0, (h - SOCLE) / 2), (w, d, h + SOCLE))
    # brèches : réparties sur les faces, d'une travée à deux travées sur deux étages
    troues = [set(), set(), set(), set()]
    F_ = faces(p, w, d)
    for q in range(st.get("breches", 0)):
        i = (0, 0, 1, 3, 2)[q % 5]
        n = nx if i % 2 == 0 else ny
        l_, e_ = R.choice(((1, 1), (2, 1), (2, 2), (1, 2), (2, 2)))
        for essai in range(12):
            k, e = R.randint(0, n - l_), R.randint(0, max(0, et - e_))
            c = {(k + a, e + b) for a in range(l_) for b in range(e_)}
            if not c & troues[i] and not (secours and i == 1 and k < 4) and e + e_ <= et:
                troues[i] |= c
                F_[i].breche(k * bw, l_ * bw, G + e * E, E, st["mur"], e_)
                break
    for i, m in enumerate(faces(p, w, d)):
        n = nx if i % 2 == 0 else ny
        for k in range(n):
            u = k * bw
            if i in (0, 2):
                s_ = "entree" if k == n // 2 and i == 0 else R.choice(st.get("commerces", ("vitrine", "vitrine", "rideau")))
            else:
                s_ = R.choice(("mur", "mur", "rideau", "vitrine") if st.get("cotes", True) else ("mur",))
            rez(m, u, bw, st, s_)
            for e in range(et):
                if coursive and i == 0 or (k, e) in troues[i]:
                    continue
                baie(m, u, bw, G + e * E, E, st)
        # corniches, bandeaux, chaînes d'angle
        L = n * bw
        m.b(st.get("bandeau", "beton"), 0, L, G - 0.22, G, 0.0, 0.14)
        m.b(st.get("bandeau", "beton"), 0, L, h - 0.18, h + 0.02, 0.0, 0.16)
        for e in range(1, et, st.get("pas_bandeau", 99)):
            m.b(st.get("bandeau", "beton"), 0, L, G + e * E - 0.12, G + e * E, 0.0, 0.09)
        for u in ((0.12, L - 0.12) if i % 2 == 0 else ()):
            m.gouttiere(u + (0.1 if u < 1 else -0.1), h, st.get("goutt", "plastique"))
        if i % 2:                              # descentes, câbles
            for q in range(2):
                u = R.uniform(1.0, L - 1.0)
                m.cyl("plastique", (u, G, 0.03), (u, h, 0.03), 0.018, n=5, bouts=False)
        if coursive and i == 0:                # coursives desservant les logements
            for e in range(et):
                z = G + e * E
                m.b("beton", 0, L, z - 0.18, z, -1.5, 0.25, dur=True)
                m.q("beton_use", 0, L, z, z + E, -1.5) if False else None
                for k in range(n):
                    u = k * bw
                    mm = Mur(p, m.P(0, 0, -1.5), tuple(m.u), tuple(m.n))
                    mm.trou(st["mur"], u, u + bw, z, z + E, u + 1.5, u + 2.6, z + 1.1, z + 2.2, 0.12)
                    mm.chassis(u + 1.5, u + 2.6, z + 1.1, z + 2.2, -0.08, 2)
                    mm.b("peint", u + 0.3, u + 1.15, z + 0.02, z + 2.05, 0.0, 0.05)
                    mm.b("lampe", u + 0.6, u + 0.85, z + 2.2, z + 2.3, 0.0, 0.12)
                    if R.random() < 0.4:
                        mm.clim(u + 2.05, z + 0.05)
                N = int(L / 0.15)
                for k in range(N + 1):
                    x = 0.05 + k * (L - 0.1) / N
                    m.b("acier", x - 0.01, x + 0.01, z, z + 1.05, 0.17, 0.19, "h d")
                m.b("acier", 0, L, z + 1.05, z + 1.11, 0.13, 0.23, dur=True)
            m.b(st["mur"], 0, 0.25, G, h, -1.5, 0.25)
            m.b(st["mur"], L - 0.25, L, G, h, -1.5, 0.25)
    F = faces(p, w, d)
    if coursive:                               # la face avant est en retrait : la collision aussi
        p.cv = p.cv[8:]
        p.cf = [tuple(q - 8 for q in f) for f in p.cf[6:]]
        p.col((0, 0.75, (h - SOCLE) / 2), (w, d - 1.5, h + SOCLE))
        p.col((0, -d / 2 + 0.75, (G - SOCLE) / 2), (w, 1.5, G + SOCLE))
    for k in range(ens):
        i = R.choice((0, 0, 1, 3, 2))
        L = w if i % 2 == 0 else d
        hh = R.choice((4.5, 6.0, 7.5, 9.0))
        hh = min(hh, h - G - 1.0)
        F[i].enseigne(R.choice((0.35, L - 0.35, round(R.uniform(1, L / bw - 1)) * bw)), R.uniform(G + 0.3, h - hh - 0.3), hh, deport=0.35 + (1.2 if st.get("balcons", 0) else 0))
    if secours:                                # escalier de secours métallique sur la face droite
        m = F[1]
        for e in range(et):
            z = G + e * E
            m.b("grille", 2.6, 8.4, z - 0.06, z, 0.05, 1.35, dur=True)
            for u in (2.6, 8.4):
                m.b("acier", u - 0.03, u + 0.03, z - E if e else z - 0.4, z + 1.05, 1.3, 1.36)
            m.b("acier", 2.6, 8.4, z + 1.0, z + 1.05, 1.31, 1.35, dur=True)
            m.b("acier", 2.6, 8.4, z + 0.5, z + 0.53, 1.31, 1.35)
            if e < et - 1:
                a, b = (3.4, 7.6) if e % 2 == 0 else (7.6, 3.4)
                for q in range(12):
                    u = a + (b - a) * (q + 0.5) / 12
                    m.b("grille", u - 0.17, u + 0.17, z + (q + 1) * E / 12 - 0.03, z + (q + 1) * E / 12, 0.12, 0.72)
                P = m.P
                m.p.col_poly([P(a, z, 0.1), P(b, z + E, 0.1), P(b, z + E, 0.75), P(a, z, 0.75)])
                for dd in (0.12, 0.74):
                    m.p.tuyau("acier", [P(a, z + 0.95, dd), P(b, z + E + 0.95, dd)], 0.02, 5)
    toit(p, w, d, h, st)
    return p


# ---------------------------------------------------------------- tours : façades photo, vrais reliefs

def cadre_tour(p, contour, z0, z1, fac, ailettes=0, mat="acier", bande=None):
    p.extrusion(fac, contour, z0, z1)
    n = len(contour)
    for i in range(n):
        a, b = Vector(contour[i] + (0,)), Vector(contour[(i + 1) % n] + (0,))
        u = (b - a).normalized()
        nn = Vector((u.y, -u.x, 0))
        m = Mur(p, a, u, nn)
        L = (b - a).length
        m.b(mat, -0.25, 0.25, z0, z1, -0.1, 0.35)
        if ailettes:
            k = max(1, round(L / ailettes))
            for q in range(1, k):
                m.b(mat, q * L / k - 0.12, q * L / k + 0.12, z0, z1, 0.0, 0.42)
        if bande:
            m.b(bande, 0.0, L, z1 - 0.35, z1 - 0.15, 0.05, 0.45)


def rect(w, d, c=0.0):
    a, b = w / 2, d / 2
    if c <= 0:
        return [(-a, -b), (a, -b), (a, b), (-a, b)]
    return [(-a + c, -b), (a - c, -b), (a, -b + c), (a, b - c), (a - c, b), (-a + c, b), (-a, b - c), (-a, -b + c)]


def podium(p, w, d, h, st):
    n, q = round(w / 3), round(d / 3)
    p.col((0, 0, (h - SOCLE) / 2), (w, d, h + SOCLE))
    for i, m in enumerate(faces(p, w, d)):
        k = n if i % 2 == 0 else q
        L = w if i % 2 == 0 else d
        for j in range(k):
            rez(m, j * L / k, L / k, st, R.choice(("vitrine", "vitrine", "entree", "rideau")) if i != 2 else "mur")
            z = G
            while z < h - 0.1:
                baie(m, j * L / k, L / k, z, min(E, h - z), st)
                z += E
        m.b("acier", 0, L, G - 0.3, G, 0.0, 0.3)
        m.b("acier", 0, L, h - 0.4, h, 0.0, 0.3)
    toit(p, w, d, h, st, terrasse=True)


def technique(p, w, d, z, h):
    """étage technique : ventelles et gaines"""
    p.boite("noir", (0, 0, z + h / 2), (w - 1.2, d - 1.2, h), sans="d")
    k = 0.0
    while k < h:
        p.boite("alu", (0, 0, z + k + 0.1), (w - 0.4, d - 0.4, 0.07))
        k += 0.42


def couronne(p, w, d, z, sorte):
    p.boite("beton", (0, 0, z + 0.15), (w + 0.6, d + 0.6, 0.3), dur=True)
    if sorte == "heliport":
        p.cyl("acier", (0, 0, z + 0.3), (0, 0, z + 4), 2.2, n=16)
        p.cyl("beton_use", (0, 0, z + 4), (0, 0, z + 4.5), 9.5, n=32)
        for k in range(24):
            t = k * math.tau / 24
            p.boite("feu_rouge" if k % 2 else "lampe", (math.cos(t) * 9.2, math.sin(t) * 9.2, z + 4.55), (0.2, 0.2, 0.12))
    elif sorte == "mats":
        technique(p, w * 0.7, d * 0.7, z + 0.3, 6)
        for x, y, l in ((-w * 0.2, 0, 34), (w * 0.2, d * 0.1, 24), (0, -d * 0.2, 16)):
            p.cyl("acier", (x, y, z + 6), (x, y, z + 6 + l), 0.45, 0.12, n=8)
            for k in range(int(l / 6)):
                p.boite("acier", (x, y, z + 10 + k * 5), (1.6, 1.6, 0.12))
                p.boite("feu_rouge", (x + 0.8, y, z + 10.2 + k * 5), (0.3, 0.3, 0.3))
    else:
        for k in range(4):
            q = 1 - k * 0.2
            p.boite("plaque", (0, 0, z + 2.3 + k * 4), (w * q * 0.85, d * q * 0.85, 4), dur=True)
            p.boite(("neon_c", "neon_v")[k % 2], (0, 0, z + 4.2 + k * 4), (w * q * 0.85 + 0.15, d * q * 0.85 + 0.15, 0.25))
        p.cyl("acier", (0, 0, z + 18), (0, 0, z + 40), 0.6, 0.1, n=8)
    p.boite("peint", (w * 0.3, -d * 0.3, z + 1.4), (3, 2.4, 2.2))


def ecran(p, x, y, z, w, h, face=0):
    """écran géant sur sa charpente"""
    p.pousser(Matrix.Translation((x, y, z)) @ Matrix.Rotation(face, 4, "Z"))
    p.boite("acier", (0, 0.35, h / 2), (w + 0.6, 0.6, h + 0.6))
    p.poly("ecran", [(-w / 2, 0.0, 0), (w / 2, 0.0, 0), (w / 2, 0.0, h), (-w / 2, 0.0, h)], [(0, 0), (w / h, 0), (w / h, 1), (0, 1)])
    p.boite("lampe", (0, -0.4, -0.35), (w, 0.12, 0.08))
    p.tirer()


def tour(nom, w, d, h, fac, st, ch=0.0, retraits=(), ailettes=0, sommet="mats", bande="neon_c", pod=14.0, ecrans=()):
    p = Piece(nom)
    podium(p, w + 6, d + 6, G + round((pod - G) / E) * E, st)
    z = G + round((pod - G) / E) * E
    a, b = w, d
    zones = [r[0] * h for r in retraits] + [h]
    for i, z1 in enumerate(zones):
        cadre_tour(p, rect(a, b, ch), z, z1 - (3.4 if i < len(zones) - 1 else 0), fac, ailettes, bande=bande)
        p.col((0, 0, (z + z1) / 2), (a, b, z1 - z))
        if i < len(zones) - 1:
            technique(p, a, b, z1 - 3.4, 3.4)
            p.boite("beton", (0, 0, z1 + 0.1), (a + 0.8, b + 0.8, 0.3), dur=True)
            a, b = a * retraits[i][1], b * retraits[i][1]
        z = z1
    couronne(p, a, b, h, sommet)
    for e in ecrans:
        ecran(p, *e)
    return p


# ---------------------------------------------------------------- bâtiments particuliers

def parking():
    """parking ouvert à quatre niveaux, rampes roulables en skate"""
    p = Piece("parking")
    w, d, H = 45.0, 21.0, 3.4
    p.boite("beton_use", (0, 0, -SOCLE / 2 - 0.1), (w, d, SOCLE), dur=True)
    for n in range(5):
        z = n * H
        if n:
            for y in (-d / 2 + 3.6, d / 2 - 3.6):
                p.boite("beton_use", (0, y, z - 0.16), (w, 7.2, 0.32), dur=True)
            for x in (-w / 2 + 3.4, w / 2 - 3.4):
                p.boite("beton_use", (x, 0, z - 0.16), (6.8, 6.6, 0.32), dur=True)
        if n < 4:                              # rampe au milieu, alternée
            x0, x1 = (-15.7, 15.7) if n % 2 == 0 else (15.7, -15.7)
            q = [(x0, -3.2, z), (x1, -3.2, z + H), (x1, 3.2, z + H), (x0, 3.2, z)]
            q = q if x1 > x0 else q[::-1]
            p.poly("beton_use", q)
            p.col_poly(q)
            p.poly("beton", [(a, b, c - 0.3) for a, b, c in q[::-1]])
            for y in (-3.3, 3.3):
                p.poly("beton", [(x0, y, z - 0.3), (x1, y, z + H - 0.3), (x1, y, z + H + 0.5), (x0, y, z + 0.5)])
                p.poly("beton", [(x0, y, z + 0.5), (x1, y, z + H + 0.5), (x1, y, z + H - 0.3), (x0, y, z - 0.3)])
            for x in [-w / 2 + 0.4 + k * (w - 0.8) / 6 for k in range(7)]:
                for y in (-d / 2 + 0.4, -3.9, 3.9, d / 2 - 0.4):
                    p.boite("beton_banche", (x, y, z + H / 2), (0.55, 0.55, H - 0.32), sans="hd", dur=True)
            for k in range(8):
                for y in (-7.0, 7.0):
                    p.boite("lampe", (-w / 2 + 3 + k * 5.6, y, z + H - 0.4), (1.5, 0.14, 0.08))
        m = 1.0
        for y in (-d / 2 + 0.1, d / 2 - 0.1):
            if n or y > 0:
                p.boite("beton", (0, y, z + m / 2), (w, 0.2, m), dur=True)
                p.boite("bande_jaune", (0, y, z + m + 0.02), (w, 0.24, 0.05))
        for x in (-w / 2 + 0.1, w / 2 - 0.1):
            if n:
                p.boite("beton", (x, 0, z + m / 2), (0.2, d - 0.4, m), dur=True)
    f = faces(p, w, d)
    f[0].enseigne(w - 5.0, 9.0, 2.6, False, 6)
    for k in range(3):
        f[0].enseigne(8.0 + k * 9, 5.2, 7.5, deport=0.3)
    return p


def halle():
    """centre commercial : grande verrière, écrans, toit-terrasse"""
    st = {"mur": "carrelage", "fen": "bandeau", "commerces": ("vitrine",), "aveugle": 0.05, "bandeau": "acier"}
    p = immeuble("halle", 15, 7, 2, st, ens=5)
    h = G + 2 * E
    m = faces(p, 45, 21)[0]
    m.b("acier", 15, 30, 0, h + 1.2, 0.0, 0.5)
    for k in range(6):
        m.q("vitrine", 15.2 + k * 2.44, 17.6 + k * 2.44, 0.2, 3.9, 0.52, [(k + 7, 3), (k + 8, 3), (k + 8, 4), (k + 7, 4)])
    ecran(p, 0, -11.2, 4.6, 14, 6.4)
    ecran(p, 16, 2, h + 1.6, 11, 7, 0.35)
    for x in (-3.4, 3.4):
        p.boite("acier", (16 + x * math.cos(0.35), 2.6 + x * math.sin(0.35), h + 0.8), (0.3, 0.3, 1.6), dur=True)
    return p


def tuiles(p, x0, x1, y0, y1, z0, z1, mat="tuile"):
    """pan de toit à tuiles canal : ondulation réelle"""
    n = max(4, int(abs(x1 - x0) / 0.3))
    l = []
    for i in range(7):
        t = i / 6
        c = z0 + (z1 - z0) * (t * 0.8 + 0.2 * t * t)
        l.append([(x0 + (x1 - x0) * j / (n * 2), y0 + (y1 - y0) * t, c + 0.05 * (1 if j % 2 else -1)) for j in range(n * 2 + 1)])
    p.grille(mat, l)


def maison(nom, w, d, et, comptoir=True):
    """maison ancienne : bois sombre, papier éclairé, toits de tuiles, lanternes"""
    p = Piece(nom)
    p.boite("beton_banche", (0, 0, -SOCLE / 2 + 0.15), (w + 1.0, d + 1.0, SOCLE + 0.3), dur=True)
    H = 3.0
    z = 0.3
    a, b = w, d
    for e in range(et):
        p.col((0, 0, z + H / 2), (a, b, H))
        for i, m in enumerate(faces(p, a, b)):
            L = a if i % 2 == 0 else b
            n = max(2, round(L / 1.9))
            for k in range(n):
                u0, u1 = k * L / n, (k + 1) * L / n
                if i == 2 or R.random() < 0.18:
                    m.q("bois_noir", u0, u1, z, z + H)
                    for q in range(5):
                        m.b("bois_noir", u0 + (q + 0.5) * (u1 - u0) / 5 - 0.03, u0 + (q + 0.5) * (u1 - u0) / 5 + 0.03, z, z + H, 0.0, 0.04)
                    continue
                bas = 0.05 if e == 0 and i == 0 else 0.8
                m.trou("bois_noir", u0, u1, z, z + H, u0 + 0.08, u1 - 0.08, z + bas, z + 2.3, 0.14)
                m.q("papier", u0 + 0.08, u1 - 0.08, z + bas, z + 2.3, -0.12, [(k * 3 + i * 7 + e, 0), (k * 3 + i * 7 + e + 1, 0), (k * 3 + i * 7 + e + 1, 1), (k * 3 + i * 7 + e, 1)])
                for q in range(1, 5):
                    x = u0 + 0.08 + q * (u1 - u0 - 0.16) / 5
                    m.b("bois_noir", x - 0.015, x + 0.015, z + bas, z + 2.3, -0.12, -0.08)
                for q in range(1, 6):
                    y = z + bas + q * (2.3 - bas) / 6
                    m.b("bois_noir", u0 + 0.08, u1 - 0.08, y - 0.012, y + 0.012, -0.12, -0.085)
            for u in [k * L / n for k in range(n + 1)]:
                m.b("bois_noir", max(u - 0.09, 0), min(u + 0.09, L), z, z + H, 0.0, 0.07)
            m.b("bois_noir", 0, L, z + 2.35, z + 2.6, 0.0, 0.1)
            if e:                              # galerie
                m.b("bois_noir", -0.7, L + 0.7, z - 0.02, z + 0.1, 0.0, 0.75, dur=True)
                m.b("bois_noir", -0.7, L + 0.7, z + 0.85, z + 0.93, 0.66, 0.74)
                for q in range(int(L / 0.8) + 1):
                    m.b("bois_noir", q * 0.8 - 0.03, q * 0.8 + 0.03, z + 0.1, z + 0.85, 0.67, 0.73)
        z += H
        dernier = e == et - 1
        s_ = 1.5
        zz = z + (2.6 if dernier else 0.75)
        ri, rj = (a / 2 - b / 2 + 0.4 if dernier else a / 2 - 0.1), (0.05 if dernier else b / 2 - 0.1)
        ri = max(ri, 0.3)
        # quatre pans
        for sg in (-1, 1):
            tuiles(p, -(a / 2 + s_) * -sg, (a / 2 + s_) * -sg, sg * (b / 2 + s_), sg * rj, z - 0.35, zz) if not dernier else None
        def pan(p0, p1, q1, q0):
            n = 12
            l = []
            for i in range(9):
                t = i / 8
                k = t * 0.72 + 0.28 * t * t
                A = Vector(p0).lerp(Vector(q0), t)
                Bb = Vector(p1).lerp(Vector(q1), t)
                zc = p0[2] + (q0[2] - p0[2]) * k
                m_ = max(6, int((Vector(p1) - Vector(p0)).length / 0.15))
                l.append([(A.x + (Bb.x - A.x) * j / m_, A.y + (Bb.y - A.y) * j / m_, zc + 0.035 * (1 if j % 2 else -1) + 0.22 * abs(j / m_ - 0.5) ** 3 * 8 * (1 - t)) for j in range(m_ + 1)])
            p.grille("tuile", l)
        A, Bv, z0 = a / 2 + s_, b / 2 + s_, z - 0.3
        if dernier:
            pan((-A, -Bv, z0), (A, -Bv, z0), (ri, -0.02, zz), (-ri, -0.02, zz))
            pan((A, Bv, z0), (-A, Bv, z0), (-ri, 0.02, zz), (ri, 0.02, zz))
            pan((A, -Bv, z0), (A, Bv, z0), (ri, 0.02, zz), (ri, -0.02, zz))
            pan((-A, Bv, z0), (-A, -Bv, z0), (-ri, -0.02, zz), (-ri, 0.02, zz))
            p.cyl("tuile", (-ri - 0.3, 0, zz + 0.08), (ri + 0.3, 0, zz + 0.08), 0.18, n=10)
            for x in (-ri - 0.3, ri + 0.3):
                p.boite("tuile", (x, 0, zz + 0.3), (0.2, 0.4, 0.7))
        p.boite("bois_noir", (0, 0, z0 - 0.02), (2 * A - 0.2, 2 * Bv - 0.2, 0.1))
        p.col((0, 0, z0 + 0.1), (2 * A, 2 * Bv, 0.3))
        if dernier:
            p.col((0, 0, (z0 + zz) / 2), (a, b * 0.45, zz - z0))
        for x in (-1, 1):
            for y in ((-1,) if e else (-1, 1)):
                X, Y = x * (A - 0.35), y * (Bv - 0.35)
                p.cyl("noir", (X, Y, z0 - 0.35), (X, Y, z0), 0.012, n=4)
                p.cyl("lanterne", (X, Y, z0 - 0.95), (X, Y, z0 - 0.65), 0.17, 0.23, n=14, bouts=False)
                p.cyl("lanterne", (X, Y, z0 - 0.65), (X, Y, z0 - 0.35), 0.23, 0.17, n=14, bouts=False)
                for q in (-0.97, -0.33):
                    p.cyl("noir", (X, Y, z0 + q - 0.03), (X, Y, z0 + q + 0.03), 0.18, n=12)
        if not dernier:
            a, b = a - 1.0, b - 1.0
            z += 0.35
    if comptoir:
        F = faces(p, w, d)[0]
        F.enseigne(w - 0.3, 3.7, 3.6, True, 2 if w > 8 else 11, 1.2)
        F.b("tissu", 0.5, w - 0.5, 1.95, 2.55, 0.75, 0.77)
    return p


def usine():
    """atelier de tôle : portes hautes, cheminées, tuyauteries, fours"""
    p = Piece("usine")
    w, d, h = 45.0, 21.0, 13.0
    p.col((0, 0, (h - SOCLE) / 2), (w, d, h + SOCLE))
    for i, m in enumerate(faces(p, w, d)):
        L = w if i % 2 == 0 else d
        n = round(L / 4.5)
        for k in range(n):
            u = k * L / n
            v = (k + 1) * L / n
            m.q("beton_use", u, v, -SOCLE, 1.2)
            if i == 0 and k in (2, 3, 6, 7):
                m.trou("tole", u, v, 1.2, 8.0, u + 0.1, v - 0.1, 1.21, 7.2, 0.4, "acier")
                m.q("noir" if k % 2 else "rouille", u + 0.1, v - 0.1, 1.21, 7.2, -0.38)
                if k % 2:
                    m.b("four", u + 1.0, v - 1.0, 1.8, 3.4, -0.38, -0.3)
            else:
                m.q("tole", u, v, 1.2, 8.0)
            m.trou("tole", u, v, 8.0, h, u + 0.3, v - 0.3, 9.0, 11.6, 0.15, "acier")
            m.chassis(u + 0.3, v - 0.3, 9.0, 11.6, -0.1, 4, "acier", "vitre_usine", 1.3)
            m.b("acier", u - 0.15, u + 0.15, 0.0, h, 0.0, 0.3)
        m.b("acier", 0, L, 7.7, 8.0, 0.0, 0.35)
        m.b("acier", 0, L, h - 0.4, h, 0.0, 0.4)
        m.p.tuyau("rouille", [m.P(1.0, -2, 0.7), m.P(1.0, 5.4, 0.7), m.P(L - 1.5, 5.4, 0.7), m.P(L - 1.5, h + 1.5, 0.7)], 0.3, 12)
        m.p.tuyau("alu", [m.P(0.4, 6.4, 0.6), m.P(L - 0.4, 6.4, 0.6)], 0.2, 10)
    st = {"mur": "tole"}
    toit(p, w, d, h, st)
    for x, l in ((-9, 24), (-3, 30), (10, 20)):
        p.cyl("rouille", (x, 5, h), (x, 5, h + l), 1.25, 0.95, n=24)
        p.col((x, 5, h + l / 2), (2.0, 2.0, l))
        for k in range(int(l / 5)):
            p.cyl("acier", (x, 5, h + 2 + k * 5), (x, 5, h + 2.25 + k * 5), 1.34, n=24)
        p.cyl("four", (x, 5, h + l), (x, 5, h + l + 0.02), 0.8, n=20)
        for q in range(3):
            p.boite("feu_rouge", (x + 1.0 * math.cos(q * 2.1), 5 + 1.0 * math.sin(q * 2.1), h + l - 0.6), (0.25, 0.25, 0.25))
    faces(p, w, d)[0].enseigne(10, 8.4, 2.4, False, 3)
    return p


def silo():
    """cuves de process : trois cylindres, passerelles, échelle"""
    p = Piece("silo")
    p.boite("beton_use", (0, 0, -SOCLE / 2 + 0.2), (21, 21, SOCLE + 0.4), dur=True)
    for x, y, r, h in ((-4.6, -3.6, 4.4, 17), (5.0, -4.2, 3.7, 13), (0.8, 5.0, 4.6, 21)):
        p.cyl("peint" if r > 4 else "acier", (x, y, 0.4), (x, y, h), r, n=36)
        p.cyl("peint", (x, y, h), (x, y, h + 1.6), r, 0.8, n=36)
        p.col((x, y, h / 2), (r * 1.75, r * 1.75, h + 0.2))
        for z in range(3, int(h), 4):
            p.cyl("acier", (x, y, z), (x, y, z + 0.16), r + 0.09, n=36)
        N = 24
        for k in range(N):
            t, u = k * math.tau / N, (k + 1) * math.tau / N
            R_ = r + 0.05
            p.tuyau("bande_jaune", [(x + R_ * math.cos(t), y + R_ * math.sin(t), h + 1.0), (x + R_ * math.cos(u), y + R_ * math.sin(u), h + 1.0)], 0.03, 5)
            p.boite("bande_jaune", (x + R_ * math.cos(t), y + R_ * math.sin(t), h + 0.5), (0.05, 0.05, 1.0))
    p.tuyau("rouille", [(-4.6, -8.2, 2), (-4.6, -8.8, 2), (5, -8.8, 2), (5, -8.8, 9), (5, -7.6, 9)], 0.35, 12)
    p.tuyau("alu", [(9.2, 2, 0.4), (9.2, 2, 16), (5.2, 5, 16)], 0.5, 14)
    p.boite("grille", (0.4, 0.4, 11), (3, 9, 0.12), dur=True)
    return p


def crayons():
    """trois immeubles très étroits serrés l'un contre l'autre, chacun son enduit"""
    p = Piece("crayons")
    x = -10.5
    for k, (nx, et, mur, f) in enumerate(((2, 7, "carrelage", "simple"), (3, 5, "brique", "simple"), (2, 9, "enduit", "bandeau"))):
        st = {"mur": mur, "fen": f, "clim": 0.55, "balcons": 0.45 if k == 0 else 0.0, "aveugle": 0.03, "store": 0.2, "cadre": "beton" if k == 1 else None}
        w = nx * 3.0
        q = immeuble("x", nx, 6, et, st, ens=3)
        dx = x + w / 2
        i, n = len(p.v), len(p.cv)
        p.v += [(a + dx, b, c) for a, b, c in q.v]
        p.f += [tuple(t + i for t in f_) for f_ in q.f]
        p.uv += q.uv
        p.lisse += q.lisse
        p.m += [p._mat(q.mats[t]) for t in q.m]
        p.cv += [(a + dx, b, c) for a, b, c in q.cv]
        p.cf += [tuple(t + n for t in f_) for f_ in q.cf]
        x += w
    return p


def gare():
    """sortie de l'ascenseur : bloc de béton, auvent, panneau"""
    p = Piece("gare")
    for x in (-2.35, 2.35):
        p.boite("beton_banche", (x, 0.6, 1.9), (1.0, 4.6, 7.8 if False else 3.8), dur=True)
    p.boite("beton_banche", (0, 2.6, 1.9), (3.8, 0.6, 3.8), dur=True)
    p.boite("beton_banche", (0, 0.2, 3.95), (6.4, 5.8, 0.4), dur=True)
    p.boite("beton_banche", (0, 0.6, 5.2), (5.7, 4.6, 2.2), dur=True)
    p.boite("alu", (0, -1.72, 3.3), (3.7, 0.1, 0.9))
    p.boite("lampe", (0, -2.2, 3.72), (4.6, 0.12, 0.06))
    p.boite("neon_v", (0, -2.72, 3.95), (6.5, 0.06, 0.1))
    p.pousser(Matrix.Translation((0, -1.8, 5.2)))
    m = Mur(p, (-2.85, 0.06, 0), (1, 0, 0), (0, -1, 0))
    m.enseigne(2.85, -0.75, 1.5, False, 0)
    p.tirer()
    return p


V = ("vitrine", "vitrine", "rideau")
LISTE = {
    "brique": lambda: immeuble("brique", 7, 7, 5, {"mur": "brique", "rdc": "beton_use", "cadre": "beton", "clim": 0.4, "pas_bandeau": 2, "larg": 1.3, "store": 0.1}, secours=True),
    "carrele": lambda: immeuble("carrele", 7, 7, 6, {"mur": "carrelage", "balcons": 0.85, "aveugle": 0.05, "clim": 0.3, "prof": 1.3}, ens=4),
    "beton_a": lambda: immeuble("beton_a", 7, 7, 4, {"mur": "beton_banche", "larg": 2.1, "clim": 0.6, "grille": 0.2, "commerces": V}, ens=5, secours=True),
    "beton_b": lambda: immeuble("beton_b", 7, 7, 8, {"mur": "beton_use", "balcons": 0.6, "plein": True, "clim": 0.4}, ens=4),
    "enduit_a": lambda: immeuble("enduit_a", 7, 7, 3, {"mur": "enduit", "larg": 1.4, "clim": 0.7, "store": 0.35, "grille": 0.3}, ens=4),
    "plaque": lambda: immeuble("plaque", 7, 7, 5, {"mur": "plaque", "rdc": "acier", "fen": "bandeau", "bandeau": "neon_c", "aveugle": 0.03}, ens=5),
    "barre": lambda: immeuble("barre", 15, 7, 8, {"mur": "beton_use", "balcons": 0.7, "clim": 0.5}, ens=4, coursive=True),
    "bureaux": lambda: immeuble("bureaux", 15, 7, 6, {"mur": "peint", "fen": "bandeau", "bandeau": "acier", "aveugle": 0.02}, ens=3),
    "residence": lambda: immeuble("residence", 7, 7, 8, {"mur": "plaque", "rdc": "dalle", "balcons": 0.9, "sorte": "verre", "prof": 1.6, "aveugle": 0.03, "clim": 0.05, "bandeau": "alu", "commerces": ("vitrine", "vitrine", "entree"), "dalle": "beton"}, ens=2),
    "crayons": crayons, "parking": parking, "halle": halle, "usine": usine, "silo": silo, "gare": gare,
    "maison_a": lambda: maison("maison_a", 11.4, 9.5, 2), "maison_b": lambda: maison("maison_b", 7.6, 7.6, 3), "maison_c": lambda: maison("maison_c", 15.2, 7.6, 1),
    "tour_a": lambda: tour("tour_a", 33, 18, 128, "fac_a", {"mur": "plaque", "fen": "bandeau"}, retraits=((0.7, 0.78),), sommet="mats", ecrans=((0, -12.2, 5, 20, 8),)),
    "tour_b": lambda: tour("tour_b", 21, 18, 96, "fac_b", {"mur": "beton_banche", "larg": 2.2}, sommet="heliport", bande="neon_v"),
    "tour_c": lambda: tour("tour_c", 27, 18, 168, "fac_c", {"mur": "acier", "fen": "bandeau"}, ch=4, retraits=((0.45, 0.88), (0.8, 0.75)), ailettes=0, sommet="gradins"),
    "tour_d": lambda: tour("tour_d", 36, 15, 84, "fac_d", {"mur": "carrelage", "fen": "bandeau"}, sommet="mats", bande=None, ecrans=((-9, -10.7, 6, 12, 7),)),
    "tour_e": lambda: tour("tour_e", 18, 18, 140, "fac_e", {"mur": "beton_banche"}, ch=3, ailettes=4.5, sommet="gradins", bande="neon_v"),
    "tour_f": lambda: tour("tour_f", 30, 18, 110, "fac_f", {"mur": "plaque", "fen": "bandeau"}, retraits=((0.55, 0.8),), sommet="heliport", bande="neon_c"),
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
