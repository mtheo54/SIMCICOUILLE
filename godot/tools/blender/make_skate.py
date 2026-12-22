# Le skate (planche + 4 roues séparées pour qu'elles tournent) et le crochet du grappin.
# Usage : blender -b --factory-startup --python make_skate.py -- <dossier sortie> [dossier rendus]
# L'avant de la planche regarde -Y (= +Z dans Godot). Origine : au sol, sous le milieu.
import sys, os, math
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from lowpoly_base import *

args = sys.argv[sys.argv.index("--") + 1:]
OUT = args[0]
RENDUS = args[1] if len(args) > 1 else None
COULEURS.update({"sk_bois": (0.72, 0.46, 0.24), "sk_pli": (0.16, 0.2, 0.75), "sk_nuit": (0.07, 0.05, 0.28), "sk_onde": (0.22, 0.42, 1.0),
                 "sk_lilas": (0.62, 0.4, 1.0), "sk_acier": (0.62, 0.66, 0.74), "sk_grip": (0.035, 0.03, 0.06), "sk_roue": (0.93, 0.9, 1.0)})
LUEURS.update({"sk_neon": (0.25, 0.55, 1.0), "sk_neon_v": (0.62, 0.2, 1.0)})
FORCE.update({"sk_neon": 1.6, "sk_neon_v": 1.6})

L, W, H = 1.12, 0.31, 0.155        # longueur, largeur, hauteur du plateau


def haut(y):
    """profil : plat au milieu, nez et queue relevés"""
    k = max(0.0, abs(y) - 0.36) / (L / 2 - 0.36)
    return H + 0.095 * k ** 1.5


def largeur(y):
    k = max(0.0, abs(y) - 0.4) / (L / 2 - 0.4)
    return W / 2 * math.sqrt(max(0.0, 1.0 - k ** 2.4) * 0.94 + 0.06)


def plateau(nom, z0, z1, mat, marge=0.0):
    """tranche de la planche entre deux épaisseurs, légèrement creusée (concave)"""
    bm = bmesh.new()
    ys = [-L / 2 + marge + (L - 2 * marge) * i / 22 for i in range(23)]
    lignes = []
    for y in ys:
        w = max(largeur(y) - marge, 0.012)
        h = haut(y)
        cc = 0.014 * w / (W / 2)
        t = [(-w, cc), (-w * 0.55, 0.0), (w * 0.55, 0.0), (w, cc)]
        lignes.append([bm.verts.new((x, y, h + c + z1)) for x, c in t] + [bm.verts.new((x, y, h + c + z0)) for x, c in reversed(t)])
    for a, b in zip(lignes, lignes[1:]):
        for k in range(8):
            bm.faces.new((a[k], a[(k + 1) % 8], b[(k + 1) % 8], b[k]))
    bm.faces.new(lignes[0])
    bm.faces.new(list(reversed(lignes[-1])))
    return _f(nom, bm, mat)


def _f(nom, bm, mat):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return new_obj(nom, bm, mat, smooth=False)


def motif(nom, pts, dz, mat, dessous=False, ep=0.004):
    """découpe plate posée sur (ou sous) la planche ; suit son profil"""
    bm = bmesh.new()
    s = -1 if dessous else 1
    v0 = [bm.verts.new((x, y, haut(y) + dz)) for x, y in pts]
    v1 = [bm.verts.new((x, y, haut(y) + dz + s * ep)) for x, y in pts]
    bm.faces.new(v0)
    bm.faces.new(list(reversed(v1)))
    for i in range(len(pts)):
        j = (i + 1) % len(pts)
        bm.faces.new((v0[i], v0[j], v1[j], v1[i]))
    return _f(nom, bm, mat)


def lune(cx, cy, r, n=11):
    a = [(cx + r * math.cos(t), cy + r * math.sin(t)) for t in [math.radians(50 + 260 * i / (n - 1)) for i in range(n)]]
    b = [(cx + r * 0.42 + r * 0.78 * math.cos(t), cy + r * 0.78 * math.sin(t)) for t in [math.radians(285 - 210 * i / (n - 1)) for i in range(n)]]
    return a + b


def eclair(cx, cy, k, s=1):
    return [(cx + s * x * k, cy + y * k) for x, y in [(-0.2, 1.0), (0.5, 1.0), (0.15, 0.25), (0.6, 0.25), (-0.35, -1.0), (-0.05, -0.1), (-0.5, -0.1)]]


def planche():
    with Piece("planche", (0, 0, 0)):
        plateau("dessous", -0.026, -0.018, "sk_nuit")
        plateau("pli_a", -0.018, -0.010, "sk_bois")
        plateau("pli_b", -0.010, -0.003, "sk_pli")
        plateau("pli_c", -0.003, 0.004, "sk_bois")
        plateau("grip", 0.004, 0.010, "sk_grip", 0.006)
        # sur le grip : croissant de lune, éclair, bandes
        motif("lune", lune(0.0, -0.33, 0.085), 0.011, "sk_neon")
        motif("eclair", eclair(0.0, 0.06, 0.13), 0.011, "sk_neon_v")
        for k in range(3):
            y = 0.34 + k * 0.045
            w = 0.1 - k * 0.018
            motif("bande", [(-w, y), (0, y + 0.03), (w, y), (w, y + 0.018), (0, y + 0.048), (-w, y + 0.018)], 0.011, "sk_neon")
        # dessous : grandes vagues et lune
        for k, m in enumerate(["sk_onde", "sk_lilas", "sk_neon_v"]):
            y0 = -0.12 + k * 0.13
            pts = [(-0.135, y0), (-0.07, y0 - 0.06), (0.0, y0), (0.07, y0 - 0.06), (0.135, y0), (0.135, y0 + 0.05), (0.07, y0 - 0.01), (0.0, y0 + 0.05), (-0.07, y0 - 0.01), (-0.135, y0 + 0.05)]
            motif("vague", pts, -0.027, m, True)
        motif("lune_b", lune(-0.02, -0.36, 0.09), -0.027, "sk_neon", True)
        # tubes de néon sous les bords
        for s in (-1, 1):
            lp_tube("neon", (s * 0.128, -0.33, H - 0.03), (s * 0.128, 0.33, H - 0.03), 0.009, "sk_neon" if s < 0 else "sk_neon_v", n=6)
        # trucks
        for s in (-1, 1):
            y = s * 0.3
            lp_bloc("embase", (0, y, H - 0.036), (0.1, 0.15, 0.018), "sk_acier")
            lp_bloc("pivot", (0, y, H - 0.062), (0.05, 0.07, 0.045), "sk_pli", effile=1.5)
            lp_tube("axe", (-0.15, y, 0.058), (0.15, y, 0.058), 0.012, "sk_acier", n=8)
            lp_bloc("bras", (0, y, 0.07), (0.17, 0.045, 0.036), "sk_acier", effile=0.8)
            for x in (-0.03, 0.03):
                for d in (-0.045, 0.045):
                    lp_tube("vis", (x, y + d, H + 0.008), (x, y + d, H + 0.016), 0.009, "sk_acier", n=6)
    i = 0
    for s in (-1, 1):
        for c in (-1, 1):
            p = (c * 0.135, s * 0.3, 0.058)
            with Piece("roue_%d" % i, p):
                lp_tube("gomme", (p[0] - 0.029, p[1], p[2]), (p[0] + 0.029, p[1], p[2]), 0.058, "sk_roue", n=12)
                lp_tube("moyeu", (p[0] + c * 0.026, p[1], p[2]), (p[0] + c * 0.034, p[1], p[2]), 0.032, "sk_neon_v", n=6)
                lp_bloc("rayon", (p[0] + c * 0.034, p[1], p[2]), (0.006, 0.1, 0.016), "sk_onde")
            i += 1


def crochet():
    with Piece("crochet", (0, 0, 0)):
        lp_tube("tige", (0, 0.22, 0), (0, -0.05, 0), 0.03, "sk_acier", n=8)
        lp_boule("noeud", (0, 0.02, 0), 0.055, "sk_pli")
        lp_cone("pointe", (0, -0.03, 0), (0, -0.2, 0), 0.035, "sk_neon", n=6)
        for k in range(3):
            a = k * math.tau / 3
            d = V((math.cos(a), 0, math.sin(a)))
            p0, p1, p2 = V((0, -0.02, 0)), d * 0.13 + V((0, -0.09, 0)), d * 0.17 + V((0, 0.06, 0))
            lp_cone("bras", p0, p1, 0.026, "sk_acier", n=6, r2=0.022)
            lp_cone("griffe", p1, p2, 0.024, "sk_neon_v", n=6)


os.makedirs(OUT, exist_ok=True)
for fn, nom in ((planche, "skate"), (crochet, "crochet")):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats_lp()
    PARTS.clear()
    PIECES.clear()
    fn()
    objs = list(PIECES.values())
    exporter(objs, os.path.join(OUT, nom + ".glb"))
    print("SKATE", nom, sum(len(o.data.polygons) for o in objs), "faces")
    if RENDUS:
        os.makedirs(RENDUS, exist_ok=True)
        mn, mx = boite_englobante(objs)
        studio(taille=(700, 420), echantillons=16)
        for vue, (haut_, ang) in enumerate(((0.55, -40.0), (-0.35, -40.0))):
            camera((mn + mx) * 0.5, (mx - mn).length * 1.5, haut_, angle_deg=ang, focale=50)
            rendre(os.path.join(RENDUS, "%s_%d.png" % (nom, vue)))
