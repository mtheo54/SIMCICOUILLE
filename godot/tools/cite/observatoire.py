# L'observatoire de Monsieur Lune : une jetée, une grande plate-forme ronde au-dessus du vide, un cadran des phases incrusté
# dans le dallage et une lunette de laiton braquée sur le croissant. Origine au centre, sol à z = 0, la jetée part vers +X.
#   blender -b --factory-startup --python tools/cite/observatoire.py -- assets/cite/modeles
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from base import *
OUT = sys.argv[sys.argv.index("--") + 1]
RP = 34.0
BOUT = 84.45
DEMI = 7.0
N = 96


def cer(r, k, z=0.0, n=N):
    a = k * math.tau / n
    return (r * math.cos(a), r * math.sin(a), z)


def bande(p, mat, r0, r1, z, a0=0.0, a1=math.tau, n=N):
    for k in range(n):
        q = [(r * math.cos(a), r * math.sin(a), z) for r, a in ((r0, a0 + (a1 - a0) * k / n), (r1, a0 + (a1 - a0) * k / n), (r1, a0 + (a1 - a0) * (k + 1) / n), (r0, a0 + (a1 - a0) * (k + 1) / n))]
        p.poly(mat, q)


def phase(p, x, y, r, f):
    """disque incrusté : partie éclairée en laiton, le reste en acier noir ; f de -1 à 1"""
    z = 0.012
    p.poly("noir", [(x + r * math.cos(k * math.tau / 40), y + r * math.sin(k * math.tau / 40), z) for k in range(40)])
    n = 20
    for k in range(n):
        q = []
        for a in (-math.pi / 2 + math.pi * k / n, -math.pi / 2 + math.pi * (k + 1) / n):
            q.append(((abs(f) * 2 - 1) * -math.cos(a) if f > 0 else -math.cos(a), math.cos(a) if f > 0 else (abs(f) * 2 - 1) * math.cos(a), math.sin(a)))
        (a0, b0, s0), (a1, b1, s1) = q
        p.poly("laiton", [(x + r * 0.92 * u, y + r * 0.92 * v, z + 0.006) for u, v in ((a0, s0), (b0, s0), (b1, s1), (a1, s1))])


def observatoire():
    p = Piece("observatoire")
    # dallage en couronnes, joints en creux
    for r0, r1, m in ((0, 5.6, "dalle"), (6.0, 14.8, "beton_banche"), (15.2, 23.8, "dalle"), (24.2, 31.4, "beton_banche"), (31.4, RP, "beton_use")):
        bande(p, m, r0, r1, 0.0) if r0 else p.poly(m, [cer(r1, k) for k in range(N)])
    for r0 in (5.6, 14.8, 23.8):
        bande(p, "laiton", r0, r0 + 0.4, 0.004)
    # aiguilles et graduations
    for k in range(48):
        a = k * math.tau / 48
        l = 1.7 if k % 6 == 0 else 0.7
        d, t = V2(a), V2(a + math.pi / 2)
        w = 0.11 if k % 6 == 0 else 0.05
        for r in (24.6,):
            p.poly("laiton", [tuple(d * (r) - t * w) + (0.01,), tuple(d * (r + l) - t * w) + (0.01,), tuple(d * (r + l) + t * w) + (0.01,), tuple(d * r + t * w) + (0.01,)])
    for k in range(8):
        a = k * math.tau / 8 + math.tau / 16
        f = (0.02, 0.25, 0.5, 0.75, 1.0, -0.75, -0.5, -0.25)[k]
        phase(p, 19.5 * math.cos(a), 19.5 * math.sin(a), 2.5, f)
    phase(p, 0, 0, 4.4, 0.3)
    for k in range(16):                                     # joints rayonnants
        a = (k + 0.5) * math.tau / 16
        d, t = V2(a), V2(a + math.pi / 2)
        for r0, r1 in ((6.0, 14.8), (24.2, 31.4)):
            p.poly("noir", [tuple(d * r0 - t * 0.05) + (0.006,), tuple(d * r1 - t * 0.05) + (0.006,), tuple(d * r1 + t * 0.05) + (0.006,), tuple(d * r0 + t * 0.05) + (0.006,)])
    # tranche, vasque de béton et pile qui descend dans le vide
    L = [[cer(r, k, z) for k in range(N)] for r, z in ((RP, 0), (RP, -1.6), (RP - 0.6, -1.6), (RP - 0.6, -2.6), (RP - 5, -4.5), (18, -10), (9, -17), (6.5, -26), (6.0, -260))]
    p.grille("beton", L[::-1], ferme=True, lisse=False)
    for k in range(16):
        a = k * math.tau / 16
        d = V2(a)
        p.tuyau("rouille", [tuple(d * (RP - 1.2)) + (-2.7,), tuple(d * 20) + (-13.0,), tuple(d * 6.6) + (-27.0,)], 0.42, 8)
    for z in (-60, -110, -170):
        p.grille("acier", [[cer(r, k, z + dz, 40) for k in range(40)] for r, dz in ((6.1, -1), (7.0, -1), (7.0, 1), (6.1, 1))][::-1], ferme=True, lisse=False)
    # bandeau lumineux sous le rebord
    p.grille("neon_c", [[cer(RP + 0.03, k, z) for k in range(N)] for z in (-1.3, -1.12)][::1], ferme=True)
    # garde-corps, ouvert du côté de la jetée
    ouv = math.asin(DEMI / (RP - 0.5))
    n = 84
    P = []
    for k in range(n + 1):
        a = ouv + (math.tau - 2 * ouv) * k / n
        P.append((math.cos(a) * (RP - 0.5), math.sin(a) * (RP - 0.5), 0))
    for z, r in ((1.12, 0.055), (0.62, 0.025), (0.3, 0.025)):
        p.tuyau("acier", [(x, y, z) for x, y, _ in P], r, 8)
    for k, (x, y, _) in enumerate(P):
        if k % 3 == 0:
            p.boite("acier", (x, y, 0.55), (0.09, 0.09, 1.1), sans="d")
        if k % 12 == 6:                                      # bornes de lumière
            q = Vector((x, y, 0)) * 0.975
            p.cyl("noir", (q.x, q.y, 0), (q.x, q.y, 0.85), 0.16, 0.13, n=12)
            p.cyl("lampe", (q.x, q.y, 0.85), (q.x, q.y, 1.05), 0.12, n=12)
            p.cyl("noir", (q.x, q.y, 1.05), (q.x, q.y, 1.12), 0.18, 0.1, n=12)
    for (a, b) in zip(P, P[1:]):
        p.col_poly([(a[0], a[1], -0.5), (b[0], b[1], -0.5), (b[0], b[1], 1.12), (a[0], a[1], 1.12)])
    # jetée
    x0 = math.sqrt(RP ** 2 - DEMI ** 2)
    k = 0
    x = x0 - 0.8
    while x < BOUT - 0.01:
        x1 = min(x + 6.0, BOUT)
        p.poly("beton_banche" if k % 2 else "dalle", [(x + 0.05, -DEMI, 0.002), (x1, -DEMI, 0.002), (x1, DEMI, 0.002), (x + 0.05, DEMI, 0.002)])
        p.poly("noir", [(x, -DEMI, 0.0), (x + 0.05, -DEMI, 0.0), (x + 0.05, DEMI, 0.0), (x, DEMI, 0.0)])
        x = x1
        k += 1
    for s in (-1, 1):
        p.boite("beton", ((x0 + BOUT) / 2, s * (DEMI - 0.3), -0.9), (BOUT - x0, 0.6, 1.8), sans="h")
        p.boite("neon_c", ((x0 + BOUT) / 2, s * (DEMI + 0.012), -0.6), (BOUT - x0, 0.03, 0.14))
        for z, r in ((1.12, 0.055), (0.62, 0.025), (0.3, 0.025)):
            p.tuyau("acier", [(x0 - 0.3, s * (DEMI - 0.25), z), (BOUT, s * (DEMI - 0.25), z)], r, 8)
        q = x0
        while q < BOUT:
            p.boite("acier", (q, s * (DEMI - 0.25), 0.55), (0.09, 0.09, 1.1), sans="d")
            q += 2.5
        p.col(((x0 + BOUT) / 2, s * (DEMI - 0.25), 0.31), (BOUT - x0, 0.1, 1.62))
        p.boite("bande_jaune", (BOUT - 0.6, s * (DEMI - 0.9), 0.5), (0.5, 0.5, 1.0), ch=0.05, dur=True)
    p.poly("beton", [(x0, DEMI, -1.7), (BOUT, DEMI, -1.7), (BOUT, -DEMI, -1.7), (x0, -DEMI, -1.7)])
    for x in (46, 62, 78):
        p.boite("acier", (x, 0, -2.1), (0.7, DEMI * 2 - 1, 0.9))
    for s in (-1, 1):                                        # arbalétriers
        p.tuyau("rouille", [(BOUT, s * 5.6, -2.0), (58, s * 5.6, -9), (33, s * 5.6, -3.6)], 0.4, 8)
        for x in (46, 52, 58, 64, 70, 76):
            zz = -9 + (abs(x - 58) / (25 if x < 58 else 26.5)) * (5.4 if x < 58 else 7)
            p.tuyau("rouille", [(x, s * 5.6, -1.8), (x, s * 5.6, zz)], 0.2, 6)
    # petite rampe jusqu'à la chaussée, 16 cm plus bas
    p.poly("beton_use", [(BOUT, -DEMI, 0.0), (BOUT + 1.6, -DEMI, -0.15), (BOUT + 1.6, DEMI, -0.15), (BOUT, DEMI, 0.0)])
    p.col_poly([(BOUT, -DEMI, 0.0), (BOUT + 1.6, -DEMI, -0.15), (BOUT + 1.6, DEMI, -0.15), (BOUT, DEMI, 0.0)])
    p.col_poly([cer(RP, k) for k in range(N)])
    p.col_poly([(x0 - 0.5, -DEMI, 0), (BOUT, -DEMI, 0), (BOUT, DEMI, 0), (x0 - 0.5, DEMI, 0)])
    lunette(p)
    # deux bancs tournés vers la lune
    for s in (-1, 1):
        p.pousser(Matrix.Translation((26.5, s * 13.5, 0)) @ Matrix.Rotation(s * 0.47, 4, "Z"))
        p.boite("bois_noir", (0, 0, 0.45), (0.5, 2.6, 0.07), ch=0.02, dur=True)
        p.boite("bois_noir", (0.26, 0, 0.8), (0.06, 2.6, 0.42), ch=0.02)
        for y in (-1.05, 1.05):
            p.boite("noir", (0, y, 0.21), (0.44, 0.08, 0.42))
        p.tirer()
    return p


def V2(a):
    from mathutils import Vector as W
    return W((math.cos(a), math.sin(a)))


def lunette(p):
    """grande lunette de laiton sur sa fourche, pointée vers la lune"""
    p.pousser(Matrix.Translation((15.0, -24.5, 0)))
    p.cyl("beton_use", (0, 0, 0), (0, 0, 0.5), 2.1, 1.9, n=24)
    p.cyl("noir", (0, 0, 0.5), (0, 0, 1.0), 1.1, 0.8, n=20)
    p.cyl("noir", (0, 0, 1.0), (0, 0, 2.4), 0.42, 0.36, n=16)
    p.col((0, 0, 1.2), (2.6, 2.6, 2.4))
    d = Vector((-0.02, 0.9, 0.42)).normalized()          # vers la lune (Lune.DIR)
    a = math.atan2(d.y, d.x)
    p.pousser(Matrix.Translation((0, 0, 3.4)) @ Matrix.Rotation(a, 4, "Z"))
    for s in (-1, 1):
        p.tuyau("noir", [(0, 0, -1.0), (0, s * 0.85, -0.7), (0, s * 0.95, 0.0)], 0.13, 10)
        p.cyl("laiton", (0, s * 0.75, 0), (0, s * 1.12, 0), 0.26, n=16)
    p.tirer()
    p.pousser(Matrix.Translation((0, 0, 3.4)) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Rotation(-math.asin(d.z), 4, "Y"))
    tubes = [(-3.4, 0.2), (-3.2, 0.24), (-3.2, 0.34), (-2.3, 0.34), (-2.3, 0.44), (-0.4, 0.5), (-0.4, 0.58), (0.4, 0.58), (0.4, 0.55), (3.4, 0.66), (3.4, 0.8), (4.3, 0.84), (4.3, 0.72), (4.0, 0.7)]
    n = 32
    p.grille(["laiton" if i not in (7, 11) else "noir" for i in range(len(tubes)) for _ in range(n)], [[(x, r * math.cos(k * math.tau / n), r * math.sin(k * math.tau / n)) for k in range(n)] for x, r in tubes][::-1], ferme=True, lisse=False)
    p.poly("verre_noir", [(4.02, 0.7 * math.cos(k * math.tau / n), 0.7 * math.sin(k * math.tau / n)) for k in range(n)])
    p.cyl("noir", (-3.4, 0, 0), (-3.62, 0, 0), 0.2, 0.26, n=20)
    p.cyl("laiton", (-1.6, 0, 0.75), (1.0, 0, 0.85), 0.09, 0.12, n=12)
    p.tirer()
    p.tirer()


if __name__ == "__main__":
    vider()
    p = observatoire()
    p.objet()
    exporter(os.path.join(OUT, "observatoire.glb"))
    print("CITE observatoire", len(p.f), "faces", p.mats)
