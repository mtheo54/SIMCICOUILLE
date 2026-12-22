# Mobilier de la ville du dessous : blender -b --factory-startup --python tools/cite/mobilier.py -- assets/cite/modeles
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from base import *
OUT = sys.argv[sys.argv.index("--") + 1]


def lampadaire():
    p = Piece("lampadaire")
    p.cyl("acier", (0, 0, -1.5), (0, 0, 0.5), 0.17, n=16)
    p.cyl("acier", (0, 0, 0.5), (0, 0, 0.62), 0.17, 0.09, n=16)
    arc = [(0, 0, 0.6), (0, 0, 5.0)] + [(0, -1.5 + 1.5 * math.cos(t), 6.2 + 1.5 * math.sin(t) * 0.9) for t in [k * math.pi / 2 / 7 for k in range(8)]] + [(0, -2.4, 7.5)]
    p.tuyau("acier", arc, 0.075, 12)
    p.boite("acier", (0, -2.5, 7.5), (0.34, 1.3, 0.13), ch=0.05)
    p.boite("lampe", (0, -2.5, 7.425), (0.24, 1.1, 0.03))
    p.boite("acier", (0.0, 0.0, 1.3), (0.2, 0.26, 0.45), ch=0.02)
    p.boite("neon_v", (0, -0.085, 3.0), (0.03, 0.02, 1.6))
    p.col((0, 0, 3), (0.25, 0.25, 8))
    return p


def feu():
    p = Piece("feu")
    p.cyl("acier", (0, 0, -1.2), (0, 0, 6.2), 0.11, 0.09, n=14)
    p.tuyau("acier", [(0, 0, 5.8), (0, -0.4, 6.1), (0, -5.0, 6.3)], 0.065, 10)
    p.col((0, 0, 3), (0.25, 0.25, 7))
    def boitier(x, y, z, vert=True):
        for k, m in enumerate(("feu_rouge", "noir", "noir") if vert else ("noir", "noir", "feu_vert")):
            zz = z + (0.38 - k * 0.38)
            p.boite("noir", (x, y, zz), (0.4, 0.22, 0.37), ch=0.04)
            p.cyl(m, (x, y + 0.11, zz), (x, y + 0.135, zz), 0.13, n=18)
            p.tuyau("noir", [(x + 0.15 * math.cos(t), y + 0.2, zz + 0.15 * math.sin(t)) for t in [math.pi * q / 8 for q in range(9)]], 0.018, 5)
    boitier(0, -4.6, 5.75)
    boitier(0, -2.6, 5.7)
    p.boite("noir", (0, 0.16, 2.6), (0.34, 0.2, 0.62), ch=0.03)
    p.boite("feu_vert", (0, 0.265, 2.48), (0.2, 0.01, 0.2))
    p.boite("alu", (0, -1.4, 6.45), (0.05, 1.7, 0.42))
    return p


def distributeur():
    p = Piece("distributeur")
    w, d, h = 1.1, 0.75, 1.95
    p.boite("carrosserie", (0, 0.05, h / 2), (w, d - 0.1, h), ch=0.03, dur=True)
    p.boite("carrosserie", (-0.42 * w - 0.03, -d / 2 + 0.05, h / 2), (0.1, 0.12, h - 0.06), ch=0.01)
    p.boite("carrosserie", (0.42 * w + 0.03, -d / 2 + 0.05, h / 2), (0.1, 0.12, h - 0.06), ch=0.01)
    p.boite("lampe", (0, -d / 2 + 0.07, 1.27), (0.92, 0.02, 1.12))
    cs = ("carrosserie", "alu", "neon_c", "peint", "bande_jaune", "acier")
    for r in range(4):
        z = 0.78 + r * 0.29
        p.boite("alu", (0, -d / 2 + 0.03, z - 0.012), (0.92, 0.09, 0.02))
        for k in range(9):
            x = -0.4 + k * 0.1
            p.cyl(cs[(k // 2 + r * 2) % 6], (x, -d / 2 + 0.03, z), (x, -d / 2 + 0.03, z + 0.15), 0.032, n=10)
    p.boite("verre", (0, -d / 2 - 0.0, 1.27), (0.94, 0.012, 1.15), sans="rghxd")
    p.boite("noir", (0, -d / 2 + 0.03, 0.36), (0.6, 0.06, 0.22))
    p.boite("noir", (0.36, -d / 2 - 0.005, 0.6), (0.14, 0.03, 0.12))
    p.boite("neon_c", (0, -d / 2 - 0.0, h - 0.09), (0.9, 0.02, 0.07))
    return p


def etal():
    """échoppe ambulante : comptoir, étagères, marmites, auvent de toile, lanternes"""
    p = Piece("etal")
    p.boite("bois_noir", (0, 0, 0.5), (3.0, 1.3, 1.0), dur=True)
    p.boite("bois", (0, -0.15, 1.03), (3.2, 1.8, 0.07), ch=0.015)
    for k in range(9):
        p.boite("bois_noir", (-1.4 + k * 0.35, -0.67, 0.5), (0.05, 0.05, 0.95))
    for x in (-1.5, 1.5):
        for y in (-0.6, 0.65):
            p.boite("bois_noir", (x, y, 1.35), (0.08, 0.08, 2.7))
    l = []
    for i in range(7):
        t = i / 6
        l.append([(-1.9 + 3.8 * j / 16, -1.55 + 2.7 * t, 2.62 + 0.45 * math.sin(math.pi * (t * 0.85 + 0.1)) - 0.03 * abs(math.sin(j * math.pi / 4))) for j in range(17)])
    p.grille("tissu", l)
    p.boite("tissu", (0, -1.54, 2.42), (3.8, 0.02, 0.42))
    for x in (-1.75, -0.6, 0.6, 1.75):
        p.cyl("lanterne", (x, -1.45, 1.85), (x, -1.45, 2.05), 0.13, 0.17, n=14)
        p.cyl("lanterne", (x, -1.45, 2.05), (x, -1.45, 2.25), 0.17, 0.13, n=14)
        p.cyl("noir", (x, -1.45, 2.25), (x, -1.45, 2.42), 0.03, n=6)
    for x, r in ((-0.9, 0.27), (-0.2, 0.22), (0.55, 0.3)):
        p.cyl("alu", (x, 0.2, 1.06), (x, 0.2, 1.42), r, n=20)
        p.cyl("noir", (x, 0.2, 1.42), (x, 0.2, 1.43), r * 0.92, n=20)
    for k in range(10):
        x = -1.35 + k * 0.29
        p.cyl("peint", (x, -0.55, 1.07), (x, -0.55, 1.15), 0.05, 0.1, n=12)
    p.boite("bois_noir", (0, 0.62, 1.95), (2.9, 0.25, 0.04))
    for k in range(16):
        p.cyl(("peint", "carrosserie", "alu", "verre_vert")[k % 4], (-1.3 + k * 0.17, 0.62, 1.97), (-1.3 + k * 0.17, 0.62, 2.2), 0.045, 0.03, n=8)
    p.boite("lampe", (0, 0.3, 2.62), (1.6, 0.08, 0.05))
    for x in (-1.0, 0.0, 1.0):
        p.cyl("acier", (x, -1.55, 0), (x, -1.55, 0.6), 0.03, n=8)
        p.cyl("carrosserie", (x, -1.55, 0.6), (x, -1.55, 0.68), 0.19, n=18)
        p.cyl("acier", (x, -1.55, 0), (x, -1.55, 0.03), 0.17, n=14)
    return p


def abri():
    p = Piece("abri")
    for x in (-2.2, 2.2):
        p.boite("acier", (x, 0.6, 1.25), (0.1, 0.1, 2.9), dur=True)
    p.boite("acier", (0, 0, 2.62), (5.0, 1.7, 0.12), ch=0.04, dur=True)
    p.boite("lampe", (0, -0.1, 2.54), (4.2, 0.1, 0.03))
    p.boite("verre", (0, 0.62, 1.35), (4.3, 0.02, 2.0), dur=True)
    p.boite("alu", (0, 0.35, 0.48), (3.2, 0.42, 0.05), ch=0.02, dur=True)
    for x in (-1.3, 1.3):
        p.boite("acier", (x, 0.4, 0.23), (0.06, 0.3, 0.46))
    p.boite("acier", (2.75, 0.2, 1.35), (0.16, 1.05, 2.3), ch=0.03, dur=True)
    for s in (-1, 1):
        p.pousser(Matrix.Translation((2.75 + s * 0.085, 0.2, 1.35)) @ Matrix.Rotation(s * math.pi / 2, 4, "Z"))
        p.poly("enseigne", [(-0.32, 0, -0.96), (0.32, 0, -0.96), (0.32, 0, 0.96), (-0.32, 0, 0.96)], [(0.25 + 0.5 * (s > 0), 0.625), (0.375 + 0.5 * (s > 0), 0.625), (0.375 + 0.5 * (s > 0), 1), (0.25 + 0.5 * (s > 0), 1)])
        p.tirer()
    p.pousser(Matrix.Translation((0, -0.86, 2.62)))
    p.poly("neon_c", [(-2.4, 0, -0.03), (2.4, 0, -0.03), (2.4, 0, 0.03), (-2.4, 0, 0.03)])
    p.tirer()
    return p


def garde():
    """garde-corps, un module de 4 m"""
    p = Piece("garde")
    for x in (-1.98, -0.66, 0.66, 1.98):
        p.boite("acier", (x, 0, 0.5), (0.05, 0.05, 1.0))
    for z in (0.3, 0.55, 0.8):
        p.tuyau("acier", [(-2, 0, z), (2, 0, z)], 0.014, 6)
    p.tuyau("alu", [(-2, 0, 1.04), (2, 0, 1.04)], 0.03, 10)
    p.col((0, 0, 0.52), (4, 0.08, 1.04))
    return p


def poteau():
    p = Piece("poteau")
    p.cyl("beton", (0, 0, -1.5), (0, 0, 10.5), 0.19, 0.12, n=14)
    p.col((0, 0, 4.5), (0.32, 0.32, 12))
    for z in (9.9, 9.1):
        p.boite("acier", (0, 0, z), (2.2, 0.1, 0.1))
        for x in (-1.0, -0.5, 0.5, 1.0):
            p.cyl("peint", (x, 0, z + 0.05), (x, 0, z + 0.22), 0.05, 0.035, n=8)
    p.cyl("peint", (0.42, 0, 7.4), (0.42, 0, 8.4), 0.26, n=18)
    p.boite("acier", (0.2, 0, 7.9), (0.35, 0.1, 0.1))
    p.boite("peint", (0, -0.22, 2.0), (0.42, 0.22, 0.6), ch=0.02)
    for k in range(9):
        p.boite("acier", (0.22 * (1 if k % 2 else -1), 0, 3 + k * 0.5), (0.2, 0.03, 0.03))
    return p


def conteneur():
    p = Piece("conteneur")
    p.boite("tole_c", (0, 0, 1.3), (6.05, 2.4, 2.45), sans="d", dur=True)
    for x in (-3.0, 3.0):
        for y in (-1.19, 1.19):
            p.boite("acier", (x, y, 1.3), (0.16, 0.16, 2.6))
    for z in (0.08, 2.54):
        for y in (-1.19, 1.19):
            p.boite("acier", (0, y, z), (6.0, 0.14, 0.16))
        for x in (-3.0, 3.0):
            p.boite("acier", (x, 0, z), (0.14, 2.4, 0.16))
    for y in (-0.8, -0.3, 0.3, 0.8):
        p.tuyau("alu", [(3.06, y, 0.2), (3.06, y, 2.45)], 0.025, 6)
    return p


def barriere():
    p = Piece("barriere")
    c = [(-0.3, 0), (0.3, 0), (0.3, 0.12), (0.13, 0.35), (0.09, 0.85), (-0.09, 0.85), (-0.13, 0.35), (-0.3, 0.12)]
    L = 1.6
    for i in range(len(c)):
        a, b = c[i], c[(i + 1) % len(c)]
        p.poly("beton_use", [(-L, a[0], a[1]), (-L, b[0], b[1]), (L, b[0], b[1]), (L, a[0], a[1])][::-1])
    p.poly("beton_use", [(L, y, z) for y, z in c])
    p.poly("beton_use", [(-L, y, z) for y, z in c][::-1])
    p.boite("feu_orange", (0, 0, 0.93), (0.12, 0.12, 0.14))
    p.boite("bande_jaune", (0, 0, 0.6), (2.6, 0.26, 0.12))
    p.col((0, 0, 0.42), (3.2, 0.35, 0.85))
    return p


def lampion():
    p = Piece("lampion")
    p.cyl("lanterne", (0, 0, 0.0), (0, 0, 0.2), 0.12, 0.17, n=12)
    p.cyl("lanterne", (0, 0, 0.2), (0, 0, 0.4), 0.17, 0.12, n=12)
    for z in (0.0, 0.4):
        p.cyl("noir", (0, 0, z - 0.02), (0, 0, z + 0.02), 0.12, n=10)
    p.cyl("noir", (0, 0, 0.4), (0, 0, 0.62), 0.01, n=4)
    return p


# -------------------------------------------------------------- skate

def rampe(nom, w, prof):
    """profil (y, z) extrudé sur la largeur ; collision au plus près"""
    p = Piece(nom)
    n = len(prof)
    h = max(z for _, z in prof)
    haut = [(-w / 2, y, z) for y, z in prof], [(w / 2, y, z) for y, z in prof]
    for i in range(n - 1):
        q = [haut[0][i], haut[1][i], haut[1][i + 1], haut[0][i + 1]]
        p.poly("grille" if prof[i + 1][1] > prof[i][1] or prof[i + 1][1] < prof[i][1] else "beton", q, lisse=False)
        p.col_poly(q)
    for s in (0, 1):
        for i in range(n - 1):
            a, b = haut[s][i], haut[s][i + 1]
            q = [(a[0], a[1], -1.5), (b[0], b[1], -1.5), b, a]
            q = q[::-1] if s == 0 else q
            p.poly("beton_banche", q)
            p.col_poly(q)
    y1 = prof[-1][0]
    q = [(w / 2, y1, -1.5), (-w / 2, y1, -1.5), (-w / 2, y1, prof[-1][1]), (w / 2, y1, prof[-1][1])]
    p.poly("beton_banche", q)
    p.col_poly(q)
    return p, h


def tremplin():
    p, h = rampe("tremplin", 5.0, [(-3 + 6 * t / 10, 1.5 * (t / 10) ** 1.7) for t in range(11)])
    p.tuyau("bande_jaune", [(-2.5, 3, 1.5), (2.5, 3, 1.5)], 0.045, 8)
    for x in (-2.52, 2.52):
        p.tuyau("neon_c", [(x, -3 + 6 * t / 10, 0.02 + 1.5 * (t / 10) ** 1.7) for t in range(11)], 0.025, 6)
    return p


def quart():
    r = 3.6
    pr = [(-r + r * math.sin(t), r - r * math.cos(t)) for t in [k * 1.36 / 12 for k in range(13)]]
    y, z = pr[-1]
    p, h = rampe("quart", 9.0, pr + [(y + 1.8, z)])
    p.tuyau("alu", [(-4.5, y, z + 0.03), (4.5, y, z + 0.03)], 0.05, 10)
    for x in (-4.45, 4.45):
        p.tuyau("acier", [(x, y + 1.75, z), (x, y + 1.75, z + 1)], 0.03, 6)
    p.tuyau("acier", [(-4.45, y + 1.75, z + 1), (4.45, y + 1.75, z + 1)], 0.03, 6)
    p.tuyau("neon_v", [(-4.5, y + 1.8, z - 0.25), (4.5, y + 1.8, z - 0.25)], 0.03, 6)
    return p


def table():
    p, h = rampe("table", 5.0, [(-5 + 3.4 * t / 7, 1.15 * (t / 7) ** 1.4) for t in range(8)] + [(1.6, 1.15), (5.0, 0.0)])
    p.tuyau("alu", [(-1.6, -1.6, 1.62), (-1.6, 1.6, 1.62)], 0.045, 8)
    for y in (-1.4, 1.4):
        p.tuyau("alu", [(-1.6, y, 1.1), (-1.6, y, 1.6)], 0.035, 6)
    return p


def barre_skate():
    p = Piece("barre_skate")
    p.tuyau("alu", [(0, -4.6, -0.1), (0, -4.2, 0.62), (0, 4.2, 0.62), (0, 4.6, -0.1)], 0.045, 10)
    for y in (-2.2, 0, 2.2):
        p.tuyau("acier", [(0, y, -0.4), (0, y, 0.6)], 0.03, 6)
    return p


def muret():
    p = Piece("muret")
    p.boite("beton", (0, 0, 0.1), (1.3, 6.0, 0.95), dur=True, ch=0.03)
    for x in (-0.66, 0.66):
        p.boite("alu", (x, 0, 0.56), (0.05, 6.0, 0.05))
    p.boite("neon_c", (0.66, 0, 0.12), (0.02, 5.6, 0.04))
    p.boite("neon_c", (-0.66, 0, 0.12), (0.02, 5.6, 0.04))
    return p


# -------------------------------------------------------------- végétation

def feuilles(p, c, r, n, mat, t, coeur):
    """bouquet de rameaux ; les normales partent du cœur de l'arbre : le feuillage prend la lumière comme une masse"""
    for _ in range(n):
        d = Vector((R.gauss(0, 1), R.gauss(0, 1), R.gauss(0, 0.75))).normalized()
        o = Vector(c) + d * r * R.uniform(0.2, 1.0) - Vector((0, 0, r * 0.12))
        nn = (d + Vector((R.uniform(-0.8, 0.8), R.uniform(-0.8, 0.8), R.uniform(0.0, 0.9)))).normalized()
        u = Matrix.Rotation(R.uniform(0, math.tau), 3, nn) @ nn.orthogonal().normalized()
        w = nn.cross(u)
        s = t * R.uniform(0.65, 1.3)
        i = len(p.f)
        # carte pliée en deux : jamais tout à fait plate
        pli = nn * s * R.uniform(-0.35, 0.35)
        A, B, C, D = o - u * s - w * s, o + u * s - w * s, o + u * s + w * s, o - u * s + w * s
        M0, M1 = o - w * s + pli, o + w * s + pli
        p.poly(mat, [tuple(A), tuple(M0), tuple(M1), tuple(D)], [(0, 0), (0.5, 0), (0.5, 1), (0, 1)], lisse=True)
        p.poly(mat, [tuple(M0), tuple(B), tuple(C), tuple(M1)], [(0.5, 0), (1, 0), (1, 1), (0.5, 1)], lisse=True)
        q = ((o - coeur).normalized() + nn * 0.35 + Vector((0, 0, 0.25))).normalized()
        p.norm[i] = p.norm[i + 1] = tuple(q)


def arbre(nom, h, mat, etale=0.5, tombe=0.0, penche=0.12):
    """tronc à empattements, trois générations de branches, brindilles ; mat None : arbre mort"""
    p = Piece(nom)
    bouts = []

    def branche(a, d, L, r, prof):
        pts, rs = [Vector(a)], [r]
        n = 8 if prof == 0 else 5
        for k in range(n):
            f = 0.13 if prof == 0 else 0.24
            d = (d + Vector((R.uniform(-1, 1), R.uniform(-1, 1), R.uniform(-0.35, 0.6) - tombe * prof * 0.5)) * f).normalized()
            pts.append(pts[-1] + d * L / n)
            rs.append(max(r * (1 - 0.58 * (k + 1) / n), 0.008))
        l = []
        m = (14, 8, 5, 4)[prof]
        ref = d.orthogonal().normalized()
        for i, q in enumerate(pts):
            dd = (pts[min(i + 1, n)] - pts[max(i - 1, 0)]).normalized()
            u = (ref - dd * ref.dot(dd)).normalized()
            w = dd.cross(u)
            ev = 1 + (1.5 * math.exp(-i * 1.5) if prof == 0 else 0.25 * math.exp(-i * 2.0))
            l.append([tuple(q + (u * math.cos(t) + w * math.sin(t)) * rs[i] * ev * (1 + ((0.22 * math.exp(-i * 0.8) + 0.07) * math.sin(5 * t + i * 0.4) if prof == 0 else 0.08 * math.sin(3 * t + i)))) for t in (j * math.tau / m for j in range(m))])
        p.grille("ecorce", l, ferme=True)
        if prof == 0:                        # nœuds et moignons de branches coupées
            for k in range(3):
                i = R.randint(1, 4)
                an = R.uniform(0, math.tau)
                dd = Vector((math.cos(an), math.sin(an), 0.3)).normalized()
                p.cyl("ecorce", tuple(pts[i]), tuple(pts[i] + dd * rs[i] * 1.75), rs[i] * 0.42, rs[i] * 0.3, n=8)
        if prof >= 3:
            bouts.append(pts[-1])
            return
        if prof == 2:
            bouts.append(pts[3])
        for k in range((6, 4, 2)[prof]):
            i = R.randint((3, 2, 2)[prof], n) if k else n
            an = k * 2.4 + R.uniform(-0.5, 0.5)
            nd = (d * (1 - etale) + Vector((math.cos(an), math.sin(an), 0.3 - tombe)) * etale * 1.5).normalized()
            branche(pts[i], nd, L * R.uniform(0.46, 0.66), rs[i] * 0.66, prof + 1)
    branche((0, 0, -0.35), Vector((R.uniform(-penche, penche), R.uniform(-penche, penche), 1)).normalized(), h * 0.5, h * 0.03, 0)
    if mat:
        coeur = sum(bouts, Vector()) / len(bouts) - Vector((0, 0, h * 0.1))
        for b in bouts:
            feuilles(p, b, h * 0.085, 7, mat, h * 0.042, coeur)
    p.col((0, 0, h * 0.2), (h * 0.07, h * 0.07, h * 0.45))
    return p


def grille_arbre():
    """grille de fonte au pied des arbres, cadre et tuteurs"""
    p = Piece("grille_arbre")
    for k in range(4):
        p.pousser(Matrix.Rotation(k * math.pi / 2, 4, "Z"))
        p.boite("acier", (0, -0.98, 0.0), (2.04, 0.08, 0.05))
        for q in range(8):
            x = -0.84 + q * 0.24
            p.boite("rouille", (x, -0.68 + abs(x) * 0.18, 0.0), (0.07, 0.52 - abs(x) * 0.3, 0.035))
        p.boite("rouille", (0, -0.42, 0.0), (0.84, 0.05, 0.04))
        p.tirer()
    for x in (-0.55, 0.55):
        p.cyl("bois", (x, 0.35, -0.3), (x, 0.3, 1.7), 0.04, n=8)
    p.boite("bois", (0, 0.33, 1.5), (1.2, 0.05, 0.07))
    p.boite("noir", (0, -0.0, -0.02), (0.9, 0.9, 0.02))
    return p


def lierre():
    """rideau de plantes grimpantes : à plaquer sur un mur, retombe de 6 m sur 4 m"""
    p = Piece("lierre")
    for k in range(26):
        x = R.uniform(-2, 2)
        L = R.uniform(1.5, 6.0)
        z = 0.0
        while z > -L:
            s = R.uniform(0.28, 0.5)
            a, b = R.uniform(-0.5, 0.5), R.uniform(-0.35, 0.35)
            u = Vector((math.cos(a), math.sin(a) * 0.5, 0)) * s
            w = Vector((0, b, 1)).normalized() * s
            o = Vector((x + R.uniform(-0.15, 0.15), -0.12 - R.uniform(0, 0.25), z))
            p.poly("feuille", [tuple(o - u - w), tuple(o + u - w), tuple(o + u + w), tuple(o - u + w)], [(0, 0), (1, 0), (1, 1), (0, 1)], lisse=True)
            z -= s * 1.1
    return p


LISTE = {f.__name__: f for f in (lampadaire, feu, distributeur, etal, abri, garde, poteau, conteneur, barriere, tremplin, quart, table, barre_skate, muret, lierre, lampion)}
LISTE["grille_arbre"] = grille_arbre
LISTE["arbre_a"] = lambda: arbre("arbre_a", 11, "feuille", 0.5)
LISTE["arbre_b"] = lambda: arbre("arbre_b", 7.5, "feuille", 0.62, 0.12)
LISTE["arbre_c"] = lambda: arbre("arbre_c", 8, "petale", 0.62, 0.05, 0.3)
LISTE["sapin"] = lambda: arbre("sapin", 9, "aiguille", 0.45, 0.2)
LISTE["arbre_mort"] = lambda: arbre("arbre_mort", 8.5, None, 0.55, 0.0, 0.35)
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
        print("CITE", nom, len(p.f), "faces", p.mats)
