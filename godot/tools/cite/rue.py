# Ce qui traîne dans les rues de la ville du dessous : chevalets de restaurant, bouches d'égout, déchets, épaves, cabanes.
#   blender -b --factory-startup --python tools/cite/rue.py -- assets/cite/modeles
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from base import *
OUT = sys.argv[sys.argv.index("--") + 1]
V = Vector


def pan(i):
    """case d'un chevalet sur panneaux.png (2048 x 1664)"""
    c, l = i % 8, i // 8
    return [(c / 8, 1 - (l + 1) * 0.25), ((c + 1) / 8, 1 - (l + 1) * 0.25), ((c + 1) / 8, 1 - l * 0.25), (c / 8, 1 - l * 0.25)]


def case(i):
    """case de crasse.png (4 x 4)"""
    c, l = i % 4, i // 4
    return [(c / 4, 1 - (l + 1) / 4), ((c + 1) / 4, 1 - (l + 1) / 4), ((c + 1) / 4, 1 - l / 4), (c / 4, 1 - l / 4)]


# ---------------------------------------------------------------- restaurants

def chevalet(n):
    p = Piece("chevalet")
    a = 0.27
    for s, i in ((0, n), (1, n + 8)):
        p.pousser(Matrix.Rotation(s * math.pi, 4, "Z") @ Matrix.Translation((0, -0.3, 0.02)) @ Matrix.Rotation(-a, 4, "X"))
        p.boite("bois" if n % 2 else "alu", (0, 0.02, 0.52), (0.62, 0.035, 1.04), ch=0.008)
        p.poly("panneau", [(-0.275, -0.001, 0.1), (0.275, -0.001, 0.1), (0.275, -0.001, 0.99), (-0.275, -0.001, 0.99)], pan(i))
        for x in (-0.28, 0.28):
            p.boite("noir", (x, 0.02, 0.0), (0.05, 0.06, 0.05))
        p.tirer()
    p.boite("acier", (0, 0, 1.02), (0.5, 0.05, 0.03))
    p.tuyau("acier", [(0.25, -0.16, 0.5), (0.25, 0, 0.44), (0.25, 0.16, 0.5)], 0.008, 5)
    p.col((0, 0, 0.5), (0.62, 0.45, 1.0))
    return p


def totem(n):
    """caisson lumineux sur roulettes, avec sa rallonge qui traîne"""
    p = Piece("totem")
    w, h = 0.5, 1.5
    p.boite("noir", (0, 0, 0.12), (0.56, 0.42, 0.12), ch=0.03)
    for x in (-0.22, 0.22):
        for y in (-0.15, 0.15):
            p.cyl("noir", (x - 0.02, y, 0.05), (x + 0.02, y, 0.05), 0.05, n=10)
    p.boite("acier", (0, 0, 0.95), (w + 0.05, 0.2, h + 0.05), ch=0.02)
    c, l = n % 8, n // 8
    uv = [(c / 8, 1 - (l + 1) * 0.375), ((c + 1) / 8, 1 - (l + 1) * 0.375), ((c + 1) / 8, 1 - l * 0.375), (c / 8, 1 - l * 0.375)]
    for s in (0, 1):
        p.pousser(Matrix.Rotation(s * math.pi, 4, "Z"))
        p.poly("enseigne", [(-w / 2, -0.104, 0.2), (w / 2, -0.104, 0.2), (w / 2, -0.104, 0.2 + h), (-w / 2, -0.104, 0.2 + h)], uv)
        p.tirer()
    p.tuyau("noir", [(0.2, 0.2, 0.1), (0.3, 0.4, 0.015), (0.1, 0.7, 0.012), (0.4, 1.0, 0.012), (0.3, 1.4, 0.012)], 0.011, 5)
    p.col((0, 0, 0.85), (0.56, 0.4, 1.7))
    return p


def banniere(n):
    """bannière de toile sur mât, pied lesté"""
    p = Piece("banniere")
    p.boite("plastique", (0, 0, 0.08), (0.42, 0.42, 0.16), ch=0.04)
    p.cyl("alu", (0, 0, 0.1), (0, 0, 2.75), 0.016, n=8)
    p.cyl("alu", (0, 0, 2.68), (0.62, 0, 2.7), 0.01, n=6)
    l = []
    for i in range(15):
        t = i / 14
        l.append([(0.03 + 0.58 * q / 6, 0.05 * math.sin(q * 1.3 + t * 5) * (q / 6) * (0.3 + t), 2.66 - 1.86 * t) for q in range(7)])
    uv = lambda i, j: ((n + 0.02 + 0.96 * j / 6) / 8, 0.5 - 0.5 * i / 14)
    p.grille("panneau", l[::-1], uv=lambda i, j: uv(14 - i, j))
    p.grille("panneau", [q[::-1] for q in l[::-1]], uv=lambda i, j: uv(14 - i, 6 - j))
    for k in range(5):
        p.tuyau("noir", [(0.018, -0.012, 0.95 + k * 0.42), (0.035, 0, 0.95 + k * 0.42), (0.018, 0.012, 0.95 + k * 0.42)], 0.006, 4)
    p.col((0, 0, 1.0), (0.3, 0.3, 2.0))
    return p


def terrasse():
    """table basse, tabourets, bols vides, bouteilles, cendrier"""
    p = Piece("terrasse")
    p.boite("bois", (0, 0, 0.66), (1.1, 0.7, 0.05), ch=0.015, dur=True)
    p.tuyau("acier", [(-0.45, -0.28, 0), (-0.4, 0.0, 0.62), (-0.45, 0.28, 0)], 0.02, 7)
    p.tuyau("acier", [(0.45, -0.28, 0), (0.4, 0.0, 0.62), (0.45, 0.28, 0)], 0.02, 7)
    for x, y, r in ((-0.75, -0.5, 0.2), (0.1, 0.75, -0.3), (0.85, -0.35, 1.0), (0.3, -0.85, 0.4)):
        p.pousser(Matrix.Translation((x, y, 0)) @ Matrix.Rotation(r, 4, "Z"))
        p.cyl("carrosserie", (0, 0, 0.42), (0, 0, 0.46), 0.17, n=16)
        for k in range(4):
            t = k * math.pi / 2
            p.tuyau("plastique", [(0.12 * math.cos(t), 0.12 * math.sin(t), 0.43), (0.19 * math.cos(t), 0.19 * math.sin(t), 0)], 0.018, 5)
        p.tirer()
    for x, y in ((-0.3, -0.1), (0.25, 0.15)):
        p.cyl("carrosserie", (x, y, 0.69), (x, y, 0.77), 0.05, 0.1, n=16, bouts=False)
        p.cyl("noir", (x, y, 0.735), (x, y, 0.74), 0.08, n=14)
        for k in (0, 0.02):
            p.cyl("bois", (x - 0.12, y + k, 0.785), (x + 0.12, y + 0.05 + k, 0.785), 0.004, n=4)
    for x, y in ((0.0, 0.2), (0.42, -0.2), (-0.42, 0.22)):
        p.cyl("verre_vert", (x, y, 0.69), (x, y, 0.87), 0.032, n=10)
        p.cyl("verre_vert", (x, y, 0.87), (x, y, 0.95), 0.03, 0.012, n=10)
    return p


# ---------------------------------------------------------------- voirie

def egout():
    """bouche d'égout : cadre de fonte, tampon à motif de croissants et de pavés, trous de levage"""
    p = Piece("egout")
    n = 40
    r = 0.42
    def rond(q, z):
        return [(q * math.cos(k * math.tau / n), q * math.sin(k * math.tau / n), z) for k in range(n)]
    p.grille("beton_use", [rond(0.62, 0.004), rond(0.5, 0.012)], ferme=True)
    p.grille("fonte", [rond(0.5, 0.012), rond(0.5, 0.022), rond(0.44, 0.022), rond(0.435, 0.004)], ferme=True)
    p.poly("fonte", rond(0.435, 0.006))
    p.grille("fonte", [rond(r, 0.006), rond(r - 0.004, 0.018), rond(r - 0.03, 0.018), rond(r - 0.035, 0.010)], ferme=True)
    for c in (0.31, 0.22, 0.13):
        m = int(c * 62)
        for k in range(m):
            t = k * math.tau / m
            p.pousser(Matrix.Rotation(t, 4, "Z") @ Matrix.Translation((c, 0, 0.012)))
            p.boite("fonte", (0, 0, 0), (0.055, 0.052, 0.014), ch=0.004, sans="d")
            p.tirer()
    p.cyl("fonte", (0, 0, 0.006), (0, 0, 0.019), 0.07, n=20)
    for k in range(2):
        t = k * math.pi + 0.4
        p.boite("vide", (0.36 * math.cos(t), 0.36 * math.sin(t), 0.018), (0.05, 0.03, 0.004))
    return p


def egout_ouvert():
    """le même, tampon glissé sur le côté : un puits noir avec ses échelons, un cône pour prévenir"""
    p = egout()
    p.f, p.uv, p.m, p.lisse, p.v, p.mats = [], [], [], [], [], []
    n = 30
    def rond(q, z):
        return [(q * math.cos(k * math.tau / n), q * math.sin(k * math.tau / n), z) for k in range(n)]
    p.grille("beton_use", [rond(0.62, 0.004), rond(0.5, 0.014)], ferme=True)
    p.grille("fonte", [rond(0.5, 0.014), rond(0.5, 0.03), rond(0.42, 0.03), rond(0.42, 0.012)], ferme=True)
    p.poly("vide", rond(0.42, 0.013))
    q = egout()
    p.pousser(Matrix.Translation((0.72, 0.25, 0.05)) @ Matrix.Rotation(0.09, 4, "Y"))
    p.cyl("fonte", (0, 0, 0), (0, 0, 0.035), 0.41, n=30)
    for c in (0.3, 0.18):
        for k in range(int(c * 50)):
            t = k * math.tau / int(c * 50)
            p.boite("fonte", (c * math.cos(t), c * math.sin(t), 0.04), (0.05, 0.05, 0.014))
    p.tirer()
    _cone(p, -0.85, 0.3)
    p.col((-0.85, 0.3, 0.3), (0.3, 0.3, 0.6))
    return p


def _cone(p, x, y, r=0.0):
    p.pousser(Matrix.Translation((x, y, 0)) @ Matrix.Rotation(r, 4, "Z"))
    p.boite("noir", (0, 0, 0.02), (0.4, 0.4, 0.04), ch=0.01)
    for z0, z1, m in ((0.04, 0.26, "cone"), (0.26, 0.38, "bande"), (0.38, 0.5, "cone"), (0.5, 0.58, "bande"), (0.58, 0.72, "cone")):
        k = lambda z: 0.145 - 0.165 * (z / 0.72) * 0.72
        p.cyl(m, (0, 0, z0), (0, 0, z1), k(z0), k(z1), n=18, bouts=z1 > 0.7)
    p.tirer()


def cone():
    p = Piece("cone")
    _cone(p, 0, 0)
    p.col((0, 0, 0.35), (0.3, 0.3, 0.7))
    return p


def avaloir():
    """grille d'écoulement le long du trottoir, à moitié bouchée"""
    p = Piece("avaloir")
    p.boite("vide", (0, 0, 0.004), (0.92, 0.42, 0.006))
    for y in (-0.23, 0.23):
        p.boite("fonte", (0, y, 0.01), (1.04, 0.06, 0.03))
    for x in (-0.49, 0.49):
        p.boite("fonte", (x, 0, 0.01), (0.06, 0.46, 0.03))
    for k in range(13):
        p.boite("fonte", (-0.43 + k * 0.072, 0, 0.01), (0.03, 0.42, 0.026))
    return p


def plaque_acier():
    """tôle posée sur un trou de chantier"""
    p = Piece("plaque_acier")
    p.boite("grille", (0, 0, 0.012), (2.4, 1.6, 0.024))
    for x in (-1.1, 1.1):
        for y in (-0.7, 0.7):
            p.cyl("acier", (x, y, 0.02), (x, y, 0.036), 0.03, n=8)
    return p


def armoire():
    """armoire électrique taguée, câbles arrachés"""
    p = Piece("armoire")
    p.boite("beton_use", (0, 0, 0.05), (1.3, 0.5, 0.2))
    p.boite("peint", (0, 0, 0.85), (1.2, 0.42, 1.4), ch=0.02, dur=True)
    p.boite("acier", (0, 0, 1.57), (1.3, 0.52, 0.05), ch=0.015)
    p.boite("noir", (0, -0.211, 0.85), (0.012, 0.004, 1.3))
    for x in (-0.3, 0.3):
        for k in range(5):
            p.boite("noir", (x, -0.212, 1.25 + k * 0.04), (0.36, 0.006, 0.015))
        p.boite("acier", (x * 0.25, -0.225, 0.85), (0.03, 0.03, 0.14))
    p.poly("crasse", [(-0.58, -0.214, 0.2), (0.58, -0.214, 0.2), (0.58, -0.214, 1.3), (-0.58, -0.214, 1.3)], case(4))
    p.tuyau("noir", [(0.6, 0, 0.5), (0.75, -0.1, 0.4), (0.8, -0.3, 0.02), (1.2, -0.4, 0.015)], 0.018, 6)
    return p


# ---------------------------------------------------------------- déchets

def _sac(p, x, y, z, r, a):
    """sac poubelle : boule affaissée, plis, col noué"""
    n, m = 26, 14
    ph = [R.uniform(0, 6.28) for _ in range(6)]
    bo = [(R.uniform(0, 6.28), R.uniform(0.5, 2.4), R.uniform(0.08, 0.22)) for _ in range(6)]   # objets qui poussent la toile
    l = []
    for i in range(m + 1):
        t = math.pi * (1 - i / m)
        q = []
        for k in range(n):
            f = k * math.tau / n + a
            e = 1 + 0.08 * math.sin(3 * f + ph[0] + t * 2) + 0.05 * math.sin(5 * t + ph[2])
            e += sum(h * math.exp(-((math.sin((f - u) / 2) * 2) ** 2 + (t - v) ** 2) / 0.12) for u, v, h in bo)
            e -= 0.075 * abs(math.sin(6.5 * f + ph[1] + 1.4 * math.sin(3 * t + ph[3]))) * (1.4 - math.sin(t))   # plis vers le nœud
            zz = math.cos(t)
            rr = math.sin(t) ** 0.75 * e
            if zz > 0.75:
                rr *= 0.55
            q.append((x + r * rr * math.cos(f), y + r * rr * math.sin(f), z + max(0.0, r * 0.72 * (zz * 0.85 + 0.82))))
        l.append(q)
    p.grille("sac", l, ferme=True)
    c = z + r * 1.18
    p.cyl("sac", (x, y, c - 0.03), (x + 0.03, y, c + r * 0.3), r * 0.1, r * 0.26, n=7)


def sacs(n):
    p = Piece("sacs")
    pos = [(0, 0, 0, 0.4), (0.62, 0.12, 0, 0.36), (-0.55, 0.2, 0, 0.42), (0.2, -0.5, 0, 0.33), (0.25, 0.1, 0.44, 0.36), (-0.3, 0.12, 0.46, 0.32), (1.1, -0.2, 0, 0.3)]
    for k, (x, y, z, r) in enumerate(pos[: 7 if n else 3]):
        _sac(p, x + R.uniform(-0.06, 0.06), y, z, r, R.uniform(0, 6))
    if n:
        p.boite("carton", (-1.1, 0.0, 0.2), (0.5, 0.4, 0.4))
        for k in range(5):
            x, y = R.uniform(-1.2, 1.3), R.uniform(-0.9, -0.5)
            p.cyl("alu", (x, y, 0.035), (x + 0.1, y + 0.05, 0.035), 0.033, n=8)
        p.col((0, 0, 0.4), (2.2, 0.9, 0.8))
    q = [(-0.9, -0.95), (1.2, -0.95), (1.2, 0.6), (-0.9, 0.6)]
    p.poly("crasse", [(x, y, 0.012) for x, y in q], case(12))
    return p


def cartons():
    p = Piece("cartons")
    for x, y, z, w, d, h, r in ((0, 0, 0, 0.6, 0.45, 0.42, 0.1), (0.62, 0.1, 0, 0.5, 0.5, 0.34, -0.3), (0.05, 0.02, 0.42, 0.48, 0.4, 0.36, 0.35), (-0.62, -0.1, 0, 0.45, 0.38, 0.5, 0.7), (0.4, -0.55, 0, 0.42, 0.34, 0.26, 1.1)):
        p.pousser(Matrix.Translation((x, y, z)) @ Matrix.Rotation(r, 4, "Z"))
        p.boite("carton", (0, 0, h / 2), (w, d, h), sans="h")
        p.poly("vide", [(-w / 2, -d / 2, h * 0.7), (w / 2, -d / 2, h * 0.7), (w / 2, d / 2, h * 0.7), (-w / 2, d / 2, h * 0.7)])
        for s in (0, 1, 2, 3):
            L, D = (w, d) if s % 2 == 0 else (d, w)
            p.pousser(Matrix.Rotation(s * math.pi / 2, 4, "Z") @ Matrix.Translation((0, -D / 2, h)) @ Matrix.Rotation(R.uniform(0.2, 2.2), 4, "X"))
            q = [(-L / 2, -0.0, 0), (L / 2, 0, 0), (L / 2 - 0.02, -D * 0.45, 0), (-L / 2 + 0.02, -D * 0.45, 0)]
            p.poly("carton", q)
            p.poly("carton", q[::-1])
            p.tirer()
        p.boite("bande", (0, -d / 2 - 0.002, h / 2), (0.06, 0.002, h))
        p.tirer()
    for k in range(3):
        p.pousser(Matrix.Translation((R.uniform(-1, 1), R.uniform(-1.1, -0.7), 0.012 + k * 0.008)) @ Matrix.Rotation(R.uniform(0, 3), 4, "Z"))
        p.boite("carton", (0, 0, 0), (0.7, 0.5, 0.01))
        p.tirer()
    p.col((0, 0, 0.35), (1.5, 0.7, 0.7))
    return p


def benne():
    """benne à ordures qui déborde"""
    p = Piece("benne")
    w, d, h = 1.9, 1.05, 1.15
    a = [(-w / 2, -d / 2 + 0.12), (w / 2, -d / 2 + 0.12), (w / 2, d / 2), (-w / 2, d / 2)]
    b = [(-w / 2, -d / 2), (w / 2, -d / 2), (w / 2, d / 2), (-w / 2, d / 2)]
    for i in range(4):
        j = (i + 1) % 4
        q = [a[i] + (0.18,), a[j] + (0.18,), b[j] + (h,), b[i] + (h,)]
        p.poly("benne", q)
        p.poly("benne", q[::-1])
    p.poly("benne", [x + (0.18,) for x in a])
    p.boite("benne", (0, -d / 2 - 0.02, h), (w + 0.1, 0.08, 0.08))
    p.boite("benne", (0, d / 2, h), (w + 0.1, 0.08, 0.08))
    for x in (-w / 2, w / 2):
        p.boite("benne", (x, 0, h), (0.08, d, 0.08))
        p.boite("benne", (x * 1.05, 0, 0.75), (0.08, 0.7, 0.12))
    for x in (-0.6, 0.0, 0.6):
        p.boite("benne", (x, -d / 2 + 0.03, 0.66), (0.07, 0.06, 0.9))
    for x in (-0.8, 0.8):
        for y in (-0.3, 0.4):
            p.cyl("noir", (x - 0.03, y, 0.08), (x + 0.03, y, 0.08), 0.08, n=12)
    # couvercles de plastique rabattus
    for s in (-1, 1):
        p.pousser(Matrix.Translation((s * w / 4, d / 2, h + 0.04)) @ Matrix.Rotation(-1.9 if s < 0 else -0.32, 4, "X"))
        p.boite("plastique", (0, -d / 2, 0.0), (w / 2 - 0.04, d, 0.03))
        p.tirer()
    for x, y, z, r in ((-0.6, 0, 0.75, 0.36), (-0.1, 0.1, 0.8, 0.38), (-0.4, -0.2, 1.05, 0.3), (0.4, 0.1, 0.6, 0.36), (1.35, -0.1, 0, 0.38), (1.5, 0.45, 0, 0.32)):
        _sac(p, x, y, z, r, R.uniform(0, 6))
    p.poly("crasse", [(-0.7, -d / 2 - 0.0, 0.25), (0.7, -d / 2 - 0.0, 0.25), (0.7, -d / 2 - 0.05, 1.05), (-0.7, -d / 2 - 0.05, 1.05)], case(7))
    p.poly("crasse", [(-1.4, -1.5, 0.012), (1.5, -1.5, 0.012), (1.5, 0.6, 0.012), (-1.4, 0.6, 0.012)], case(13))
    p.col((0, 0, 0.6), (w, d, 1.2))
    return p


def _pneu(p, M, r=0.34, e=0.11):
    p.pousser(M)
    n, m = 22, 10
    l = []
    for i in range(m + 1):
        t = i * math.tau / m
        l.append([((r + e * math.cos(t) * (1.0 if math.cos(t) < 0.6 else 0.86)) * math.cos(k * math.tau / n), (r + e * math.cos(t)) * math.sin(k * math.tau / n), e * 0.95 * math.sin(t)) for k in range(n)])
    p.grille("noir", l, ferme=True)
    p.tirer()


def pneus():
    p = Piece("pneus")
    for k in range(4):
        _pneu(p, Matrix.Translation((R.uniform(-0.05, 0.05), R.uniform(-0.05, 0.05), 0.11 + k * 0.21)))
    _pneu(p, Matrix.Translation((0.75, 0.15, 0.11)))
    _pneu(p, Matrix.Translation((-0.62, -0.1, 0.4)) @ Matrix.Rotation(1.25, 4, "Y"))
    p.col((0, 0, 0.45), (0.9, 0.9, 0.9))
    return p


def _palette(p, M):
    p.pousser(M)
    for k in range(7):
        p.boite("contreplaque", (-0.54 + k * 0.18, 0, 0.125), (0.11, 0.98, 0.02))
    for y in (-0.44, 0, 0.44):
        p.boite("contreplaque", (0, y, 0.065), (1.2, 0.09, 0.09))
    p.tirer()


def palettes():
    p = Piece("palettes")
    for k in range(5):
        _palette(p, Matrix.Translation((R.uniform(-0.05, 0.05), R.uniform(-0.05, 0.05), k * 0.14)) @ Matrix.Rotation(R.uniform(-0.08, 0.08), 4, "Z"))
    _palette(p, Matrix.Translation((0.2, 0.72, 0.6)) @ Matrix.Rotation(1.25, 4, "X"))
    p.boite("carton", (0.1, 0, 0.88), (0.5, 0.4, 0.34))
    p.col((0, 0, 0.35), (1.2, 1.0, 0.72))
    return p


def fut():
    """bidon percé où brûle un feu : on s'y chauffe"""
    p = Piece("fut")
    n = 24
    r = 0.29
    for z0, z1 in ((0, 0.28), (0.31, 0.57), (0.6, 0.87)):
        p.cyl("rouille", (0, 0, z0), (0, 0, z1), r, n=n, bouts=False)
    for z in (0.0, 0.295, 0.585, 0.87):
        p.cyl("rouille", (0, 0, z - 0.012), (0, 0, z + 0.018), r + 0.012, n=n)
    p.cyl("four", (0, 0, 0.8), (0, 0, 0.885), r - 0.03, n=n)
    for k in range(8):
        t = k * math.tau / 8
        p.boite("four", (math.cos(t) * r * 0.985, math.sin(t) * r * 0.985, 0.2), (0.05, 0.05, 0.05))
    for k in range(6):
        t = R.uniform(0, 6.28)
        p.cyl("bois_noir", (0.05 * math.cos(t), 0.05 * math.sin(t), 0.8), (0.24 * math.cos(t), 0.24 * math.sin(t), 1.15), 0.025, n=5)
    p.poly("crasse", [(-0.8, -0.8, 0.012), (0.8, -0.8, 0.012), (0.8, 0.8, 0.012), (-0.8, 0.8, 0.012)], case(12))
    p.col((0, 0, 0.45), (0.55, 0.55, 0.9))
    return p


def flamme():
    """trois plans croisés : la matière fait le feu"""
    p = Piece("flamme")
    for k in range(3):
        p.pousser(Matrix.Rotation(k * math.pi / 3, 4, "Z"))
        p.poly("feu", [(-0.35, 0, 0.0), (0.35, 0, 0.0), (0.35, 0, 1.1), (-0.35, 0, 1.1)], [(0, 0), (1, 0), (1, 1), (0, 1)])
        p.tirer()
    return p


def vapeur():
    """colonne de vapeur d'égout"""
    p = Piece("vapeur")
    for k in range(3):
        p.pousser(Matrix.Rotation(k * math.pi / 3, 4, "Z"))
        p.poly("vapeur", [(-0.9, 0, 0.0), (0.9, 0, 0.0), (0.9, 0, 3.6), (-0.9, 0, 3.6)], [(k, 0), (k + 1, 0), (k + 1, 1), (k, 1)])
        p.tirer()
    return p


def canape():
    p = Piece("canape")
    p.boite("tissu_sale", (0, 0, 0.27), (1.8, 0.75, 0.24), ch=0.04)
    p.boite("tissu_sale", (0, 0.38, 0.6), (1.8, 0.2, 0.62), ch=0.07)
    for x in (-0.95, 0.95):
        p.boite("tissu_sale", (x, 0, 0.42), (0.2, 0.85, 0.52), ch=0.07)
    p.boite("tissu_sale", (-0.43, -0.03, 0.45), (0.84, 0.68, 0.16), ch=0.05)
    p.pousser(Matrix.Translation((0.5, -0.32, 0.4)) @ Matrix.Rotation(0.5, 4, "X") @ Matrix.Rotation(0.2, 4, "Z"))
    p.boite("tissu_sale", (0, 0, 0), (0.82, 0.68, 0.16), ch=0.05)
    p.tirer()
    for x in (-0.3, 0.1, 0.35):              # ressorts
        p.tuyau("acier", [(x + 0.05 * math.cos(t), 0.05 * math.sin(t), 0.38 + t * 0.008) for t in [q * 0.7 for q in range(26)]], 0.005, 4)
    p.col((0, 0.05, 0.4), (2.0, 0.9, 0.8))
    return p


def teles():
    """tas d'écrans et de machines éventrés"""
    p = Piece("teles")
    for x, y, z, r, i in ((0, 0, 0, 0.2, 0), (0.75, 0.15, 0, -0.4, 0.12), (0.3, 0.1, 0.52, 0.6, 0.05), (-0.75, 0.2, 0, 0.9, 0), (-0.35, 0.15, 0.5, -0.2, -0.15)):
        p.pousser(Matrix.Translation((x, y, z)) @ Matrix.Rotation(r, 4, "Z") @ Matrix.Rotation(i, 4, "Y"))
        p.boite("plastique", (0, 0, 0.25), (0.62, 0.42, 0.5), ch=0.03)
        p.boite("plastique", (0, 0.27, 0.26), (0.4, 0.2, 0.34), ch=0.04)
        p.boite("verre_noir", (-0.05, -0.212, 0.27), (0.44, 0.01, 0.36))
        for k in range(3):
            p.cyl("acier", (0.25, -0.21, 0.14 + k * 0.1), (0.25, -0.225, 0.14 + k * 0.1), 0.02, n=8)
        p.tirer()
    p.boite("peint", (1.35, 0.1, 0.42), (0.6, 0.6, 0.84), ch=0.02)
    p.cyl("verre_noir", (1.35, -0.2, 0.42), (1.35, -0.215, 0.42), 0.19, n=20)
    for k in range(6):
        a = V((R.uniform(-0.8, 1.2), -0.3, 0.02))
        p.tuyau("noir", [tuple(a), tuple(a + V((0.2, -0.2, 0))), tuple(a + V((0.1, -0.45, 0))), tuple(a + V((0.4, -0.55, 0)))], 0.01, 4)
    p.col((0.2, 0.1, 0.45), (2.2, 0.7, 0.9))
    return p


def caddie():
    p = Piece("caddie")
    p.pousser(Matrix.Translation((0, 0, 0.3)) @ Matrix.Rotation(1.35, 4, "X"))
    n = [(-0.26, -0.4), (0.26, -0.4), (0.3, 0.42), (-0.3, 0.42)]
    h = [(-0.3, -0.45), (0.3, -0.45), (0.34, 0.5), (-0.34, 0.5)]
    for k in range(6):
        t = k / 5
        q = [tuple(a + (b - a) * t for a, b in zip(x, y)) + (0.4 + 0.5 * t,) for x, y in zip(n, h)]
        p.tuyau("alu", q + [q[0]], 0.007, 4)
    for i in range(4):
        for k in range(8):
            t = k / 8
            a = [n[i][q] + (n[(i + 1) % 4][q] - n[i][q]) * t for q in (0, 1)]
            b = [h[i][q] + (h[(i + 1) % 4][q] - h[i][q]) * t for q in (0, 1)]
            p.tuyau("alu", [(a[0], a[1], 0.4), (b[0], b[1], 0.9)], 0.005, 4)
    for x in (-0.24, 0.24):
        p.tuyau("alu", [(x, -0.4, 0.12), (x, 0.4, 0.14), (x, 0.55, 0.6), (x * 1.2, 0.6, 1.0)], 0.014, 6)
        for y in (-0.38, 0.36):
            p.cyl("noir", (x - 0.015, y, 0.06), (x + 0.015, y, 0.06), 0.06, n=10)
    p.tuyau("carrosserie", [(-0.29, 0.6, 1.0), (0.29, 0.6, 1.0)], 0.018, 6)
    p.tirer()
    return p


def gravats():
    """tas de béton cassé, ferrailles"""
    p = Piece("gravats")
    for k in range(34):
        q = R.random() ** 0.7
        a = R.uniform(0, math.tau)
        s = R.uniform(0.1, 0.42) * (1.2 - q * 0.6)
        p.pousser(Matrix.Translation((1.5 * q * math.cos(a), 1.1 * q * math.sin(a), 0.55 * (1 - q) + s * 0.2)) @ Matrix.Rotation(R.uniform(0, 3), 4, "Z") @ Matrix.Rotation(R.uniform(-0.7, 0.7), 4, "X"))
        x, y, z = s * R.uniform(0.7, 1.3), s * R.uniform(0.5, 1.0), s * R.uniform(0.3, 0.7)
        c = [V((i * x / 2 * R.uniform(0.6, 1.1), j * y / 2 * R.uniform(0.6, 1.1), h * z / 2 * R.uniform(0.7, 1.1))) for h in (-1, 1) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        m = R.choice(("beton_use", "beton_use", "beton", "brique"))
        for f in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
            p.poly(m, [tuple(c[i]) for i in f])
        p.tirer()
    for k in range(7):
        a = R.uniform(0, math.tau)
        x, y = math.cos(a), math.sin(a)
        p.tuyau("rouille", [(x * 0.3, y * 0.3, 0.2), (x * 0.8, y * 0.7, R.uniform(0.6, 0.9)), (x * 1.2 + 0.1, y, R.uniform(0.6, 1.3))], 0.012, 5)
    p.poly("crasse", [(-2.1, -1.7, 0.012), (2.1, -1.7, 0.012), (2.1, 1.7, 0.012), (-2.1, 1.7, 0.012)], case(13))
    p.col((0, 0, 0.25), (1.8, 1.3, 0.5))
    return p


def velo():
    """vélo rouillé couché contre rien"""
    p = Piece("velo")
    p.pousser(Matrix.Rotation(0.16, 4, "Y"))
    for y, casse in ((-0.52, 0), (0.52, 1)):
        n = 26
        p.tuyau("noir", [(0, y + 0.33 * math.cos(t), 0.34 + 0.33 * math.sin(t) * (0.93 if casse else 1)) for t in [k * math.tau / n for k in range(n + 1)]], 0.017, 6)
        for k in range(14):
            t = k * math.tau / 14
            p.tuyau("alu", [(0, y, 0.34), (0, y + 0.32 * math.cos(t), 0.34 + 0.31 * math.sin(t))], 0.0025, 3)
    c = "carrosserie"
    for a, b in (((0, 0.1, 0.32), (0, 0.2, 0.85)), ((0, 0.1, 0.32), (0, -0.33, 0.8)), ((0, 0.19, 0.8), (0, -0.33, 0.86)), ((0, 0.1, 0.32), (0, 0.52, 0.34)), ((0, 0.52, 0.34), (0, 0.19, 0.8)), ((0, -0.33, 0.95), (0, -0.52, 0.34))):
        p.tuyau(c, [a, b], 0.016, 7)
    p.tuyau("alu", [(-0.28, -0.22, 1.0), (-0.12, -0.34, 1.02), (0.12, -0.34, 1.02), (0.28, -0.22, 1.0)], 0.012, 6)
    p.boite("noir", (0, 0.22, 0.9), (0.13, 0.26, 0.06), ch=0.025)
    for y0, y1 in ((-0.86, -0.7),):
        p.boite("acier", (0, -0.62, 0.86), (0.3, 0.22, 0.02))
    p.tirer()
    return p


def epave():
    """voiture volante désossée : coque rouillée, sans vitres ni portes, sur des parpaings"""
    p = Piece("epave")
    prof = [(-2.1, 0.62), (-1.95, 0.88), (-0.95, 1.0), (-0.45, 1.42), (0.75, 1.46), (1.45, 1.05), (2.1, 0.98), (2.15, 0.6)]
    bas = [(-2.05, 0.42), (2.1, 0.42)]
    w = 0.92
    for s in (-1, 1):
        q = [(s * w, y, z) for y, z in [(-2.1, 0.62), (-1.95, 0.88), (-0.95, 1.0), (-0.95, 0.42), (-2.05, 0.42)]]
        r = [(s * w, y, z) for y, z in [(0.8, 1.0), (1.45, 1.05), (2.1, 0.98), (2.15, 0.6), (2.1, 0.42), (0.8, 0.42)]]
        b = [(s * w, y, z) for y, z in [(-0.95, 0.62), (0.8, 0.62), (0.8, 0.42), (-0.95, 0.42)]]
        for f in (q, r, b):
            p.poly("rouille", f)
            p.poly("rouille", f[::-1])
        for a, c in (((-0.95, 1.0), (-0.45, 1.42)), ((0.8, 1.0), (0.75, 1.46)), ((1.45, 1.05), (0.75, 1.46))):
            p.tuyau("rouille", [(s * w * 0.98, *a), (s * w * 0.86, *c)], 0.04, 6)
        for y in (-1.35, 1.35):              # berceaux de turbines vides
            p.cyl("acier", (s * 0.98, y, 0.5), (s * 1.12, y, 0.5), 0.36, n=22, bouts=False)
            p.cyl("vide", (s * 1.0, y, 0.5), (s * 1.01, y, 0.5), 0.35, n=22)
            for k in range(3):
                t = k * math.pi / 3
                p.tuyau("rouille", [(s * 1.05, y + 0.34 * math.cos(t), 0.5 + 0.34 * math.sin(t)), (s * 1.05, y - 0.34 * math.cos(t), 0.5 - 0.34 * math.sin(t))], 0.02, 5)
    def dessus(i, j, m="rouille", k=1.0):
        a, b = prof[i], prof[j]
        x0 = w * (0.86 if a[1] > 1.3 else 1)
        x1 = w * (0.86 if b[1] > 1.3 else 1)
        q = [(-x0, a[0], a[1]), (x0, a[0], a[1]), (x1, b[0], b[1]), (-x1, b[0], b[1])]
        p.poly(m, q)
        p.poly(m, q[::-1])
    dessus(0, 1); dessus(3, 4); dessus(5, 6); dessus(6, 7)
    p.pousser(Matrix.Translation((0, -0.95, 1.0)) @ Matrix.Rotation(0.75, 4, "X"))     # capot ouvert
    p.boite("carrosserie", (0, -0.5, 0.0), (1.7, 1.0, 0.03))
    p.tirer()
    p.boite("acier", (0, -1.45, 0.62), (0.9, 0.7, 0.35), ch=0.04)
    for k in range(5):
        p.tuyau("noir", [(-0.4 + k * 0.2, -1.6, 0.8), (-0.45 + k * 0.2, -1.4, 0.98), (-0.3 + k * 0.16, -1.1, 0.85)], 0.025, 6)
    p.boite("vide", (0, 0, 0.44), (1.7, 3.9, 0.02))
    for x in (-0.45, 0.45):
        p.boite("tissu_sale", (x, 0.1, 0.6), (0.6, 0.6, 0.2), ch=0.05)
        p.boite("tissu_sale", (x, 0.42, 0.95), (0.6, 0.18, 0.7), ch=0.05)
    p.tuyau("noir", [(-0.45 + 0.17 * math.cos(t), -0.5 + 0.06 * math.sin(t), 0.98 + 0.16 * math.sin(t)) for t in [k * math.tau / 14 for k in range(15)]], 0.014, 5)
    for x in (-0.75, 0.75):
        for y in (-1.5, 1.6):
            p.boite("beton_use", (x, y, 0.2), (0.42, 0.24, 0.42))
    p.poly("crasse", [(-1.6, -2.6, 0.012), (1.6, -2.6, 0.012), (1.6, 1.6, 0.012), (-1.6, 1.6, 0.012)], case(12))
    p.poly("crasse", [(w + 0.006, 0.85, 0.44), (w + 0.006, 2.05, 0.44), (w + 0.006, 2.05, 1.02), (w + 0.006, 0.85, 1.02)], case(6))
    p.col((0, 0, 0.6), (1.95, 4.2, 0.95))
    p.col((0, 0.2, 1.2), (1.7, 1.6, 0.5))
    return p


def cable_sol():
    """câbles et tuyaux qui courent par terre"""
    p = Piece("cable_sol")
    for k in range(4):
        x = R.uniform(-0.3, 0.3)
        p.tuyau(("noir", "noir", "carrosserie", "plastique")[k], [(x + R.uniform(-0.35, 0.35), -3 + q * 0.75, 0.018 + 0.004 * k) for q in range(9)], R.uniform(0.012, 0.026), 5)
    return p


# ---------------------------------------------------------------- motifs plats (crasse.png)

def plat(n, w, h, sol):
    p = Piece("plat")
    if sol:
        p.poly("crasse", [(-w / 2, -h / 2, 0.012), (w / 2, -h / 2, 0.012), (w / 2, h / 2, 0.012), (-w / 2, h / 2, 0.012)], case(n))
    else:
        p.poly("crasse", [(-w / 2, 0, 0), (w / 2, 0, 0), (w / 2, 0, h), (-w / 2, 0, h)], case(n))
    return p


LISTE = {f.__name__: f for f in (terrasse, egout, egout_ouvert, avaloir, plaque_acier, armoire, cone, cartons, benne, pneus, palettes, fut, flamme, vapeur, canape, teles, caddie, gravats, velo, epave, cable_sol)}
for k in range(8):
    LISTE["chevalet_%d" % k] = lambda k=k: chevalet(k)
    LISTE["banniere_%d" % k] = lambda k=k: banniere(k)
    LISTE["tag_%d" % k] = lambda k=k: plat(k, 3.4, 3.4, False)
for k, n in enumerate((0, 6, 11, 13)):
    LISTE["totem_%d" % k] = lambda n=n: totem(n)
for k in range(2):
    LISTE["sacs_%d" % k] = lambda k=k: sacs(k)
    LISTE["affiches_%d" % k] = lambda k=k: plat(8 + k, 2.2, 2.2, False)
    LISTE["coulure_%d" % k] = lambda k=k: plat(10 + k, 3.0, 5.0, False)
    LISTE["tache_%d" % k] = lambda k=k: plat(12 + k, 3.2, 3.2, True)
    LISTE["papiers_%d" % k] = lambda k=k: plat(14 + k, 4.0, 4.0, True)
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
