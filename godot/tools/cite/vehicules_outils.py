# Pièces communes aux véhicules et aux robots
import math
from base import *


def turbine(p, c, r, e=0.34, axe=(0, 0, 1), mat="laque"):
    """soufflante carénée : anneau profilé, moyeu, onze pales, anneau lumineux dessous"""
    p.pousser(Matrix.Translation(c) @ Vector((0, 0, 1)).rotation_difference(Vector(axe)).to_matrix().to_4x4())
    n = 32
    prof = [(r * 1.0, -e), (r * 1.1, -e * 0.9), (r * 1.24, -e * 0.2), (r * 1.24, e * 0.35), (r * 1.13, e * 0.62), (r * 1.0, e * 0.5), (r * 0.95, e * 0.1), (r * 0.95, -e * 0.7), (r * 1.0, -e)]
    l = [[(q * math.cos(k * math.tau / n), q * math.sin(k * math.tau / n), z) for k in range(n)] for q, z in prof]
    p.grille(mat, l[:6], ferme=True)
    p.grille("noir", l[5:], ferme=True)
    p.cyl("reacteur", (0, 0, -e * 0.75), (0, 0, -e * 0.72), r * 0.94, r * 0.94, n=n)
    p.cyl("reacteur", (0, 0, -e * 0.72), (0, 0, -e * 0.76), r * 0.94, r * 0.94, n=n)
    p.cyl("acier", (0, 0, -e * 0.6), (0, 0, e * 0.35), r * 0.24, r * 0.2, n=16)
    p.cyl("acier", (0, 0, e * 0.35), (0, 0, e * 0.55), r * 0.2, 0.0, n=16)
    for k in range(11):
        a = k * math.tau / 11
        q = []
        for s, (ri, t) in enumerate(((0.2, 0.55), (0.94, 0.3))):
            for d in (-1, 1):
                aa = a + d * (0.3 if s == 0 else 0.17)
                q.append((math.cos(aa) * r * ri, math.sin(aa) * r * ri, d * e * t * 0.5))
        p.poly("acier", [q[0], q[2], q[3], q[1]])
        p.poly("acier", [q[1], q[3], q[2], q[0]])
    p.tirer()
