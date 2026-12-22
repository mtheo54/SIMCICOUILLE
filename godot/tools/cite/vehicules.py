# Véhicules volants : blender -b --factory-startup --python tools/cite/vehicules.py -- assets/cite/modeles
# L'avant regarde -Y (Godot +Z). La peinture « laque » prend la couleur de chaque exemplaire.
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from base import *
OUT = sys.argv[sys.argv.index("--") + 1]


def cr(P, t):
    """Catmull-Rom sur des n-uplets, t de 0 à len-1"""
    i = min(int(t), len(P) - 2)
    u = t - i
    a, b, c, d = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, len(P) - 1)]
    return [0.5 * (2 * b[k] + (c[k] - a[k]) * u + (2 * a[k] - 5 * b[k] + 4 * c[k] - d[k]) * u * u + (3 * b[k] - a[k] - 3 * c[k] + d[k]) * u ** 3) for k in range(len(b))]


def coque(p, st, choix, n=40, pas=6, joints=(), ferme=(True, True)):
    """coque lissée. st : (y, demi-largeur, bas, haut, exposant bas, exposant haut, rentré du haut)
    choix(y, angle, z01) -> matière ; joints : y des lignes de portes (gorge noire)"""
    S_ = []
    N = (len(st) - 1) * pas
    for k in range(N + 1):
        S_.append(cr(st, k / pas))
    for j in joints:
        for dy in (-0.012, 0.012):
            for k in range(N):
                a, b = st[k // pas], None
            # interpolation à la bonne position
            for k in range(len(S_) - 1):
                if S_[k][0] <= j + dy < S_[k + 1][0]:
                    u = (j + dy - S_[k][0]) / (S_[k + 1][0] - S_[k][0])
                    S_.insert(k + 1, [S_[k][q] + (S_[k + 1][q] - S_[k][q]) * u for q in range(len(S_[k]))])
                    break
    l = []
    for y, w, b, h, eb, eh, r in S_:
        c = (b + h) / 2
        d = (h - b) / 2
        an = []
        for k in range(n):
            t = -math.pi / 2 + k * math.tau / n
            co, si = math.cos(t), math.sin(t)
            e = eh if si > 0 else eb
            q = (abs(co) ** e + abs(si) ** e) ** (-1 / e)
            x, z = co * q * w, si * q * d
            if si > 0 and z > 0:
                x *= 1 - r * (z / d) ** 1.5
            an.append((x, y, c + z))
        l.append(an)
    mats = []
    for i in range(len(l) - 1):
        for j in range(n):
            y = (l[i][j][1] + l[i + 1][j][1]) / 2
            q = (j + 1) % n
            z = (l[i][j][2] + l[i][q][2] + l[i + 1][j][2] + l[i + 1][q][2]) / 4
            zb, zh = (S_[i][2] + S_[i + 1][2]) / 2, (S_[i][3] + S_[i + 1][3]) / 2
            m = choix(y, j / n, (z - zb) / max(zh - zb, 0.01), abs(l[i][j][0]))
            if any(abs(y - k) < 0.013 for k in joints) and m == "laque":
                m = "noir"
            mats.append(m)
    # repli : les anneaux tournent dans le bon sens (vu de l'extérieur)
    l2 = [a[::-1] for a in l]
    m2 = []
    for i in range(len(l) - 1):
        r_ = mats[i * n:(i + 1) * n]
        m2 += [r_[(n - 2 - j) % n] for j in range(n)]
    p.grille(m2, l2, ferme=True)
    if ferme[0]:
        p.poly("noir", l[0])
    if ferme[1]:
        p.poly("noir", l[-1][::-1])
    return S_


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


def phare(p, x, y, z, w, h, mat, s=-1):
    p.boite("noir", (x, y, z), (w + 0.05, 0.08, h + 0.05), ch=0.02)
    p.boite(mat, (x, y + s * 0.035, z), (w, 0.03, h), ch=0.008)


def auto(nom, sport=False):
    p = Piece(nom)
    if sport:
        st = [(-2.35, 0.55, 0.28, 0.52, 4, 3, 0.05), (-2.2, 0.86, 0.2, 0.62, 5, 3.4, 0.06), (-1.5, 0.98, 0.18, 0.74, 5, 3.2, 0.1), (-0.85, 1.0, 0.18, 0.86, 5, 3.0, 0.22), (-0.1, 1.0, 0.18, 1.16, 5, 3.2, 0.36),
            (0.6, 1.0, 0.18, 1.2, 5, 3.4, 0.36), (1.4, 1.02, 0.2, 1.02, 5, 3.2, 0.26), (2.0, 0.98, 0.26, 0.88, 5, 3.4, 0.12), (2.3, 0.86, 0.36, 0.8, 5, 4, 0.08)]
        vit = (-0.75, 1.55)
    else:
        st = [(-2.5, 0.6, 0.34, 0.66, 4, 3.5, 0.05), (-2.34, 0.88, 0.24, 0.8, 5, 4, 0.06), (-1.6, 0.97, 0.2, 0.94, 6, 4, 0.08), (-1.05, 0.99, 0.2, 1.04, 6, 3.6, 0.14), (-0.35, 1.0, 0.2, 1.5, 6, 3.6, 0.27),
            (0.5, 1.0, 0.2, 1.57, 6, 4, 0.27), (1.3, 1.0, 0.22, 1.5, 6, 4, 0.26), (1.9, 0.99, 0.26, 1.12, 6, 4, 0.14), (2.35, 0.94, 0.32, 0.98, 6, 4.4, 0.08), (2.5, 0.8, 0.42, 0.9, 5, 4, 0.06)]
        vit = (-1.0, 1.75)

    def choix(y, a, z, x):
        if z < 0.13:
            return "noir"
        if vit[0] < y < vit[1] and z > 0.58:
            if abs(x) < 0.99 and (z < 0.93 or y < vit[0] + 0.75 or y > vit[1] - 0.6) and not (abs(y - 0.28) < 0.05 and z < 0.93):
                return "verre_noir"
        return "laque"
    coque(p, st, choix, n=44, pas=8, joints=(-0.62, 0.3, 1.2) if not sport else (-0.6, 0.72))
    L = st[0][0] - 0.1
    AR = st[-1][0] + 0.03
    for s in (-1, 1):
        phare(p, s * (0.4 if not sport else 0.36), L + 0.08, 0.55 if not sport else 0.44, 0.3, 0.07, "phare")
        p.boite("neon_c", (s * 0.3, L + 0.07, 0.4 if not sport else 0.33), (0.4, 0.03, 0.02))
        p.boite("retro" if False else "laque", (s * 1.1, -0.72, 0.98 if not sport else 0.84), (0.2, 0.12, 0.13), ch=0.04)
        p.boite("noir", (s * 1.02, -0.72, 0.93 if not sport else 0.8), (0.1, 0.05, 0.03))
        p.boite("alu", (s * 1.0, 0.0, 0.32), (0.03, 2.6, 0.05), ch=0.01)
        for y, r in ((-1.45, 0.42), (1.45, 0.46)):
            turbine(p, (s * 1.22, y, 0.36), r, 0.26, (s * 0.12, 0, 1))
            p.boite("laque", (s * 0.95, y, 0.42), (0.3, 0.5, 0.14), ch=0.05)
        p.tuyau("alu", [(s * 0.7, -1.3, -0.12), (s * 0.7, 1.4, -0.12)], 0.03, 8)
        for y in (-0.9, 0.9):
            p.tuyau("acier", [(s * 0.7, y, -0.12), (s * 0.62, y, 0.24)], 0.025, 6)
        p.cyl("noir", (s * 0.45, AR - 0.1, 0.42), (s * 0.45, AR + 0.1, 0.42), 0.13, 0.15, n=16)
        p.cyl("reacteur", (s * 0.45, AR + 0.05, 0.42), (s * 0.45, AR + 0.06, 0.42), 0.12, n=16)
    p.boite("feu_ar", (0, AR + 0.0, 0.78 if not sport else 0.68), (1.55, 0.05, 0.035))
    p.boite("noir", (0, AR + 0.02, 0.58), (0.52, 0.03, 0.13))
    p.boite("acier", (0, L + 0.09, 0.47 if not sport else 0.38), (0.4, 0.04, 0.05))
    for k in range(5):
        p.boite("noir", (0, L + 0.06, (0.45 if not sport else 0.36) + k * 0.01), (0.36, 0.03, 0.004))
    if sport:
        p.boite("laque", (0, 2.15, 1.12), (1.75, 0.28, 0.035), ch=0.012)
        for s in (-1, 1):
            p.boite("acier", (s * 0.6, 2.12, 0.98), (0.03, 0.18, 0.28))
    else:
        p.boite("noir", (0, 0.35, 1.6), (0.72, 0.24, 0.05), ch=0.01)
        p.boite("enseigne_taxi", (0, 0.35, 1.7), (0.66, 0.18, 0.15), ch=0.02)
        p.cyl("noir", (0.35, 1.3, 1.45), (0.4, 1.5, 1.8), 0.008, n=5)
    p.col((0, 0, 0.75), (2.3, 4.8, 1.3))
    return p


def bus():
    """autobus aérien articulé d'un seul tenant : deux rangs de vitres éclairées, girouette, quatre grosses turbines"""
    p = Piece("bus")
    st = [(-6.3, 1.05, 0.5, 2.6, 6, 5, 0.04), (-6.1, 1.24, 0.38, 3.0, 8, 7, 0.05), (-5.3, 1.32, 0.32, 3.18, 10, 8, 0.05), (-2, 1.33, 0.32, 3.2, 10, 8, 0.05), (2, 1.33, 0.32, 3.2, 10, 8, 0.05), (5.4, 1.33, 0.32, 3.2, 10, 8, 0.05), (6.1, 1.28, 0.4, 3.1, 9, 7, 0.05), (6.3, 1.14, 0.55, 2.9, 7, 6, 0.05)]

    def choix(y, a, z, x):
        if z < 0.07:
            return "noir"
        if y < -5.6 and 0.33 < z < 0.8:
            return "verre_noir"
        if 0.4 < z < 0.76 and -5.3 < y < 5.5 and abs(x) > 1.0:
            return "vitre_bus"
        if 0.12 < z < 0.17:
            return "bande"
        return "laque"
    coque(p, st, choix, n=48, pas=9, joints=(-4.6, -3.25, 1.45, 2.8, 5.6))
    for s in (-1, 1):
        phare(p, s * 0.66, -6.33, 0.8, 0.36, 0.13, "phare")
        phare(p, s * 0.88, 6.33, 1.15, 0.12, 0.6, "feu_ar", 1)
        p.tuyau("noir", [(s * 1.25, -5.9, 2.5), (s * 1.62, -6.25, 2.5), (s * 1.62, -6.25, 2.3)], 0.025, 6)
        p.boite("noir", (s * 1.62, -6.25, 2.05), (0.2, 0.1, 0.42), ch=0.03)
        for y in (-3.9, 3.9):
            p.boite("laque", (s * 1.45, y, 0.62), (0.5, 1.5, 0.32), ch=0.1)
            turbine(p, (s * 2.05, y, 0.6), 0.78, 0.42, (s * 0.08, 0, 1))
        p.boite("neon_c" if s < 0 else "neon_v", (s * 1.34, 0, 0.5), (0.02, 10.4, 0.035))
        for k in range(9):
            p.boite("noir", (s * 1.315, -5.3 + k * 1.35, 1.98), (0.05, 0.09, 1.1))
        for y in (-1.0, 0.2, 1.3):
            p.boite("alu", (s * 0.5, y, 3.24), (0.7, 0.9, 0.12), ch=0.04)
        for k in range(12):
            p.boite("acier", (s * 0.6, 3.2 + k * 0.16, 3.22), (0.8, 0.05, 0.05))
        p.boite("acier", (s * 1.0, 0, 3.3), (0.05, 11.0, 0.05))
    p.boite("noir", (0, -6.3, 2.36), (1.7, 0.1, 0.34), ch=0.03)
    p.poly("girouette", [(-0.8, -6.36, 2.22), (0.8, -6.36, 2.22), (0.8, -6.36, 2.5), (-0.8, -6.36, 2.5)], [(0, 0), (1, 0), (1, 1), (0, 1)])
    p.boite("noir", (0, 6.2, 2.6), (1.7, 0.2, 0.34), ch=0.03)
    for k in range(9):
        p.boite("acier", (0, 6.3, 1.2 + k * 0.1), (1.3, 0.06, 0.03))
    for x in (-0.45, 0.45):
        p.cyl("noir", (x, 6.2, 0.75), (x, 6.5, 0.75), 0.2, 0.24, n=18)
        p.cyl("reacteur", (x, 6.42, 0.75), (x, 6.43, 0.75), 0.2, n=18)
    p.boite("feu_orange", (0, -5.9, 3.12), (0.3, 0.12, 0.05))
    p.col((0, 0, 1.76), (2.66, 12.4, 2.9))
    return p


def camion():
    """porte-conteneur aérien : cabine, châssis tubulaire, caisse, réservoirs, six turbines"""
    p = Piece("camion")
    st = [(-5.6, 0.95, 0.5, 1.5, 5, 4, 0.05), (-5.4, 1.2, 0.4, 2.0, 7, 5, 0.06), (-4.9, 1.26, 0.36, 2.7, 8, 6, 0.1), (-4.2, 1.27, 0.36, 2.98, 8, 7, 0.08), (-3.4, 1.27, 0.36, 3.0, 8, 7, 0.06), (-3.15, 1.2, 0.4, 2.9, 8, 7, 0.06)]
    coque(p, st, lambda y, a, z, x: "noir" if z < 0.1 else ("verre_noir" if (y < -4.35 and 0.52 < z < 0.86) or (-4.3 < y < -3.75 and 0.52 < z < 0.84 and x > 0.9) else "laque"), n=40, pas=8, joints=(-4.32, -3.6))
    p.boite("noir", (0, 1.0, 0.55), (1.1, 8.6, 0.4))
    p.pousser(Matrix.Translation((0, 1.35, 0.8)) @ Matrix.Rotation(math.pi / 2, 4, "Z"))
    p.boite("tole_c", (0, 0, 1.25), (8.4, 2.4, 2.4))
    for x in (-4.2, 4.2):
        for y in (-1.2, 1.2):
            p.boite("acier", (x, y, 1.25), (0.16, 0.16, 2.55))
    for z in (0.05, 2.47):
        for y in (-1.2, 1.2):
            p.boite("acier", (0, y, z), (8.4, 0.14, 0.14))
        for x in (-4.2, 4.2):
            p.boite("acier", (x, 0, z), (0.14, 2.4, 0.14))
    p.tirer()
    for s in (-1, 1):
        phare(p, s * 0.58, -5.64, 0.72, 0.36, 0.11, "phare")
        phare(p, s * 0.9, 5.45, 0.62, 0.4, 0.1, "feu_ar", 1)
        p.cyl("alu", (s * 1.0, -2.6, 0.5), (s * 1.0, -0.9, 0.5), 0.3, n=20)
        p.tuyau("alu", [(s * 1.15, -3.0, 0.6), (s * 1.15, -3.0, 3.2), (s * 1.15, -2.85, 3.45)], 0.075, 10)
        for y in (-3.6, 1.0, 4.4):
            p.boite("acier", (s * 1.35, y, 0.5), (0.7, 0.3, 0.16))
            turbine(p, (s * 2.0, y, 0.5), 0.7, 0.36, (s * 0.08, 0, 1), "acier")
        p.boite("feu_orange", (s * 1.25, 1.3, 0.72), (0.03, 8.2, 0.03))
        p.boite("noir", (s * 1.5, -5.0, 2.1), (0.14, 0.1, 0.4), ch=0.03)
        p.tuyau("noir", [(s * 1.2, -4.8, 2.35), (s * 1.5, -5.0, 2.3)], 0.02, 5)
    for k in range(5):
        p.boite("feu_orange", (-0.8 + k * 0.4, -4.35, 3.03), (0.14, 0.08, 0.06))
    for k in range(6):
        p.boite("alu", (0, -5.63, 0.88 + k * 0.08), (1.4, 0.05, 0.025))
    p.col((0, 0, 1.7), (2.6, 11.2, 3.1))
    return p


LISTE = {"taxi": lambda: auto("taxi"), "sport": lambda: auto("sport", True), "bus": bus, "camion": camion}
if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for nom, f in LISTE.items():
        if os.environ.get("SEUL") and nom not in os.environ["SEUL"].split(","):
            continue
        vider()
        R.seed(3)
        p = f()
        p.nom = nom
        p.objet()
        exporter(os.path.join(OUT, nom + ".glb"))
        print("CITE", nom, len(p.f), "faces", p.mats)
