# Kit du MONDE À L'ENVERS : ascenseur d'immeuble, biomes, tours suspendues tête en bas, véhicules volants, mobilier de rue.
#   blender -b --factory-startup --python make_envers.py -- <dossier .glb> [<dossier des rendus>]      (SEUL=a,b : seulement ceux-là)
#
# Façade vers -Y (Godot +Z). Les tours et l'arche pendent : leur origine est en HAUT (au plafond), elles descendent en z négatif.
# Matières « ev_facade_* » : fenêtres dessinées en jeu par shaders/facade.gdshader. « ev_vitre » devient du verre.
import bpy, bmesh, sys, os, math, random
from mathutils import Vector
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from lowpoly_base import *
from lowpoly_base import _fin

ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = ARGS[0]
RENDUS = ARGS[1] if len(ARGS) > 1 else ""

COULEURS.update({"ev_nuit": (0.045, 0.04, 0.14), "ev_acier_f": (0.1, 0.11, 0.24), "ev_acier": (0.33, 0.38, 0.6), "ev_clair": (0.72, 0.78, 0.98),
    "ev_bleu": (0.08, 0.2, 0.85), "ev_ciel": (0.2, 0.55, 1.0), "ev_violet": (0.34, 0.1, 0.8), "ev_lilas": (0.62, 0.42, 1.0), "ev_beton": (0.2, 0.2, 0.36),
    "ev_vitre": (0.35, 0.65, 1.0), "ev_facade_a": (0.07, 0.09, 0.3), "ev_facade_b": (0.13, 0.07, 0.32), "ev_facade_c": (0.05, 0.16, 0.36), "ev_bois": (0.16, 0.12, 0.3),
    "ev_holo": (0.3, 0.7, 1.0)})
# ascenseur d'immeuble : rien de spectaculaire, exprès
COULEURS.update({"im_inox": (0.5, 0.53, 0.57), "im_inox_c": (0.63, 0.66, 0.7), "im_inox_f": (0.27, 0.29, 0.33), "im_chrome": (0.8, 0.83, 0.86), "im_bois": (0.5, 0.29, 0.15),
    "im_lino": (0.2, 0.23, 0.26), "im_miroir": (0.5, 0.63, 0.7), "im_reflet": (0.86, 0.92, 0.95), "im_noir": (0.025, 0.027, 0.035), "im_crepi": (0.74, 0.66, 0.5),
    "im_beton": (0.4, 0.4, 0.39), "im_dalle": (0.52, 0.51, 0.48), "im_bleu": (0.07, 0.16, 0.34), "im_rouge": (0.7, 0.06, 0.05), "im_rouge_b": (0.55, 0.22, 0.12),
    "im_vert": (0.1, 0.36, 0.14), "im_paille": (0.3, 0.2, 0.1)})
# biomes de la ville renversée
COULEURS.update({"fo_tronc": (0.13, 0.08, 0.3), "fo_mousse": (0.02, 0.22, 0.26), "fo_a": (0.02, 0.33, 0.42), "fo_b": (0.07, 0.15, 0.62), "fo_c": (0.3, 0.1, 0.66), "fo_pied": (0.55, 0.6, 0.95),
    "po_coque": (0.05, 0.1, 0.42), "po_corail": (0.85, 0.26, 0.38), "po_bois": (0.24, 0.16, 0.42),
    "us_fer": (0.15, 0.14, 0.3), "us_fer_c": (0.33, 0.3, 0.5), "us_rouille": (0.42, 0.18, 0.36), "us_fumee": (0.36, 0.27, 0.5),
    "la_bois": (0.7, 0.1, 0.27), "la_toit": (0.1, 0.075, 0.3), "la_mur": (0.8, 0.68, 0.9), "la_rose": (0.86, 0.38, 0.82), "la_rose_b": (0.6, 0.28, 0.86),
    "fr_glace": (0.42, 0.66, 1.0), "fr_neige": (0.9, 0.95, 1.0), "fr_fond": (0.2, 0.36, 0.9), "ci_roche": (0.2, 0.17, 0.38), "ci_roche_f": (0.11, 0.09, 0.25), "ci_panneau": (0.08, 0.14, 0.75)})
LUEURS.update({"fo_lueur": (0.15, 1.0, 0.68), "cr_a": (0.95, 0.3, 0.9), "cr_b": (0.3, 0.45, 1.0), "cr_c": (0.62, 0.26, 1.0), "cr_d": (0.7, 0.88, 1.0),
    "us_ambre": (1.0, 0.45, 0.1), "us_rouge": (1.0, 0.16, 0.12), "la_lueur": (1.0, 0.4, 0.25), "la_lueur_b": (1.0, 0.75, 0.42), "fr_lueur": (0.45, 1.0, 0.88)})
FORCE.update({"cr_a": 0.5, "cr_b": 0.5, "cr_c": 0.5, "cr_d": 0.7, "fo_lueur": 1.7, "us_ambre": 1.8, "us_rouge": 1.8, "la_lueur": 1.5, "la_lueur_b": 1.6, "fr_lueur": 1.6})
LUEURS.update({"im_neon": (1.0, 0.98, 0.9), "im_neon_f": (0.95, 0.85, 0.6), "im_voyant": (1.0, 0.45, 0.08)})
LUEURS.update({"ev_cyan": (0.2, 0.85, 1.0), "ev_neon": (0.12, 0.35, 1.0), "ev_neon_v": (0.55, 0.14, 1.0), "ev_mauve": (0.85, 0.3, 1.0), "ev_lune": (0.8, 0.88, 1.0)})
FORCE.update({k: 1.8 for k in ("ev_cyan", "ev_neon", "ev_neon_v", "ev_mauve", "ev_lune")})
R = random.Random(5)
bloc, tube, cone = lp_bloc, lp_tube, lp_cone


def prisme(nom, z0, z1, r0, r1, mat, n=6, tour0=0.0, tour1=0.0, sx=1.0, sy=1.0, cx=0.0, cy=0.0):
    """tronçon de tour : n côtés, rayon et rotation différents en bas et en haut"""
    bm = bmesh.new()
    an = []
    for z, r, t in ((z0, r0, tour0), (z1, r1, tour1)):
        an.append([bm.verts.new((cx + math.cos(t + (k + 0.5) * math.tau / n) * r * sx, cy + math.sin(t + (k + 0.5) * math.tau / n) * r * sy, z)) for k in range(n)])
    for k in range(n):
        q = (k + 1) % n
        bm.faces.new((an[0][k], an[0][q], an[1][q], an[1][k]))
    bm.faces.new(an[0])
    bm.faces.new(an[1])
    return _fin(nom, bm, mat)


def profil(nom, pts, x0, x1, mat, axe="x"):
    """contour extrudé en largeur : pts = [(avant-arrière y, hauteur z)]"""
    bm = bmesh.new()
    a = [bm.verts.new((x0, y, z)) for y, z in pts]
    b = [bm.verts.new((x1, y, z)) for y, z in pts]
    n = len(pts)
    for k in range(n):
        bm.faces.new((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]))
    bm.faces.new(a)
    bm.faces.new(b)
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
    return _fin(nom, bm, mat)


def anneau(nom, z, r, ep, mat, n=12, haut=1.0):
    for k in range(n):
        a, b = k * math.tau / n, (k + 1) * math.tau / n
        m = (a + b) * 0.5
        bloc(nom, (math.cos(m) * r * math.cos(math.pi / n), math.sin(m) * r * math.cos(math.pi / n), z), (2 * r * math.sin(math.pi / n) + ep * 0.4, ep, haut), mat, rot=(0, 0, m + math.pi / 2))


# ---------------------------------------------------------------- ascenseur

def cabine():
    """cabine d'immeuble, toute simple : 3 x 3 m, inox, stratifié bois, miroir, main courante, néon ; portes à l'avant (-Y)"""
    with Piece("cabine", (0, 0, 0)):
        bloc("sol", (0, 0, 0.06), (3.0, 3.0, 0.12), "im_inox_f")
        bloc("lino", (0, 0, 0.125), (2.8, 2.8, 0.02), "im_lino")
        for s in (-1, 1):                  # parois : stratifié en bas, inox en haut, plinthe
            bloc("paroi", (s * 1.46, 0, 1.5), (0.08, 3.0, 2.8), "im_inox")
            for y in (-0.7, 0.7):
                bloc("panneau", (s * 1.4, y, 0.62), (0.05, 1.3, 0.8), "im_bois")
                bloc("panneau", (s * 1.4, y, 1.85), (0.05, 1.3, 1.45), "im_bois")
            bloc("plinthe", (s * 1.39, 0, 0.17), (0.05, 2.8, 0.1), "im_inox_f")
            tube("main", (s * 1.3, -1.2, 1.06), (s * 1.3, 1.2, 1.06), 0.03, "im_chrome")
            for y in (-1.0, 0.0, 1.0):
                tube("patte", (s * 1.42, y, 1.06), (s * 1.3, y, 1.06), 0.022, "im_chrome")
        bloc("paroi", (0, 1.46, 1.5), (3.0, 0.08, 2.8), "im_inox")
        bloc("panneau", (0, 1.4, 0.62), (2.7, 0.05, 0.8), "im_bois")
        bloc("plinthe", (0, 1.39, 0.17), (2.8, 0.05, 0.1), "im_inox_f")
        bloc("cadre", (0, 1.405, 1.88), (2.3, 0.04, 1.42), "im_inox_f")
        bloc("miroir", (0, 1.385, 1.88), (2.2, 0.03, 1.32), "im_miroir")
        for x, l in ((-0.45, 0.16), (-0.15, 0.06), (0.62, 0.1)):
            bloc("reflet", (x, 1.367, 1.88), (l, 0.012, 1.2), "im_reflet", rot=(0, 0.42, 0))
        tube("main", (-1.2, 1.3, 1.06), (1.2, 1.3, 1.06), 0.03, "im_chrome")
        # façade : deux trumeaux et un bandeau au-dessus des portes
        for s in (-1, 1):
            bloc("trumeau", (s * 1.21, -1.44, 1.5), (0.58, 0.1, 2.8), "im_inox")
        bloc("bandeau", (0, -1.44, 2.64), (1.9, 0.1, 0.5), "im_inox")
        bloc("afficheur", (0, -1.375, 2.64), (0.62, 0.04, 0.26), "im_noir")
        bloc("seuil", (0, -1.46, 0.13), (1.9, 0.14, 0.03), "im_chrome")
        bloc("plafond", (0, 0, 2.94), (3.0, 3.0, 0.12), "im_inox_f")
        for x in (-0.6, 0.6):
            bloc("neon", (x, 0, 2.865), (0.5, 2.0, 0.04), "im_neon")
        # colonne de boutons
        bloc("colonne", (1.36, -0.98, 1.42), (0.06, 0.36, 1.25), "im_inox_f")
        for k in range(5):
            for j in range(2):
                tube("bouton", (1.33, -1.06 + j * 0.16, 1.02 + k * 0.17), (1.305, -1.06 + j * 0.16, 1.02 + k * 0.17), 0.05, "im_voyant" if (k == 0 and j == 0) else "im_chrome", n=8)
        tube("alarme", (1.33, -0.98, 1.92), (1.305, -0.98, 1.92), 0.06, "im_rouge", n=8)
        # dehors : caisson nu, poutrelles, treuil et câbles
        for z in (0.35, 1.5, 2.65):
            for s in (-1, 1):
                bloc("raidisseur", (s * 1.52, 0, z), (0.06, 3.0, 0.1), "im_inox_f")
            bloc("raidisseur", (0, 1.52, z), (3.0, 0.06, 0.1), "im_inox_f")
        for x in (-0.95, 0.95):
            bloc("longeron", (x, 0, 3.06), (0.16, 3.0, 0.14), "im_noir")
        bloc("treuil", (0, 0, 3.2), (1.9, 0.4, 0.2), "im_noir")
        for x in (-0.35, 0.0, 0.35):
            tube("poulie", (x, -0.16, 3.42), (x, 0.16, 3.42), 0.16, "im_chrome", n=10)
        bloc("dessous", (0, 0, -0.12), (2.6, 2.6, 0.24), "im_noir")
    for s, nom in ((-1, "porte_g"), (1, "porte_d")):
        with Piece(nom, (0, 0, 0)):
            x = s * 0.46
            bloc("vantail", (x, -1.46, 1.27), (0.91, 0.06, 2.26), "im_inox_c")
            bloc("chant", (s * 0.02, -1.465, 1.27), (0.035, 0.07, 2.26), "im_noir")
            bloc("hublot", (x, -1.465, 1.6), (0.2, 0.075, 0.86), "im_noir")
            bloc("vitre", (x, -1.465, 1.6), (0.13, 0.085, 0.78), "im_neon_f")
            bloc("bas", (x, -1.465, 0.28), (0.86, 0.07, 0.22), "im_inox_f")


def station():
    """l'entrée au village : un bout de palier d'immeuble, crépi beige, toit plat, porte inox, boîtes aux lettres"""
    with Piece("station", (0, 0, 0)):
        bloc("socle", (0, -0.6, -0.55), (7.0, 7.6, 1.1), "im_beton")
        bloc("dalle", (0, -0.6, 0.0), (6.7, 7.3, 0.06), "im_dalle")
        for k in range(1, 5):
            bloc("joint", (0, -4.2 + k * 1.46, 0.031), (6.7, 0.04, 0.01), "im_beton")
        for x in (-1.7, 0.0, 1.7):
            bloc("joint", (x, -0.6, 0.031), (0.04, 7.3, 0.01), "im_beton")
        # murs
        bloc("fond", (0, 1.95, 1.95), (4.9, 0.4, 3.9), "im_crepi")
        for s in (-1, 1):
            bloc("mur", (s * 2.1, 0.0, 1.95), (0.7, 3.6, 3.9), "im_crepi")
            bloc("jambage", (s * 1.62, -1.72, 1.95), (1.36, 0.3, 3.9), "im_crepi")
            bloc("soubassement", (s * 1.75, -1.89, 0.3), (1.52, 0.06, 0.6), "im_beton")
            bloc("soubassement", (s * 2.47, 0.1, 0.3), (0.06, 4.0, 0.6), "im_beton")
            bloc("chambranle", (s * 1.02, -1.83, 1.27), (0.16, 0.22, 2.5), "im_inox")
        bloc("linteau", (0, -1.72, 3.2), (1.9, 0.3, 1.4), "im_crepi")
        bloc("chambranle", (0, -1.83, 2.55), (2.2, 0.22, 0.16), "im_inox")
        bloc("seuil", (0, -1.72, 0.05), (1.9, 0.36, 0.06), "im_chrome")
        bloc("afficheur", (0, -1.89, 2.86), (0.7, 0.06, 0.3), "im_noir")
        bloc("plaque", (0, -1.885, 3.3), (1.75, 0.04, 0.32), "im_bleu")
        # toit plat, acrotère, petite casquette au-dessus de la porte
        bloc("toit", (0, 0.05, 3.95), (5.2, 4.3, 0.16), "im_beton")
        bloc("gravier", (0, 0.05, 4.05), (4.8, 3.9, 0.06), "im_dalle")
        for s in (-1, 1):
            bloc("acrotere", (s * 2.52, 0.05, 4.12), (0.16, 4.3, 0.22), "im_beton")
        for y in (-2.02, 2.12):
            bloc("acrotere", (0, y, 4.12), (5.2, 0.16, 0.22), "im_beton")
        bloc("casquette", (0, -2.35, 3.62), (3.0, 1.1, 0.12), "im_beton")
        bloc("machinerie", (0.7, 0.6, 4.45), (1.7, 1.5, 0.8), "im_crepi")
        bloc("grille", (0.7, -0.17, 4.48), (1.0, 0.05, 0.42), "im_noir")
        for k in range(4):
            bloc("lame", (0.7, -0.2, 4.34 + k * 0.095), (0.96, 0.04, 0.03), "im_inox", rot=(0.5, 0, 0))
        bloc("plafonnier", (0, -2.35, 3.53), (0.5, 0.5, 0.07), "im_neon")
        # bouton d'appel
        bloc("platine", (1.42, -1.89, 1.25), (0.2, 0.05, 0.42), "im_inox_c")
        tube("bouton", (1.42, -1.9, 1.33), (1.42, -1.945, 1.33), 0.06, "im_voyant", n=10)
        tube("bouton", (1.42, -1.9, 1.17), (1.42, -1.945, 1.17), 0.05, "im_chrome", n=10)
        # boîtes aux lettres
        bloc("boites", (-1.95, -1.95, 1.5), (0.95, 0.2, 0.86), "im_inox_f")
        for j in range(3):
            for k in range(2):
                c = (-2.17 + k * 0.45, -2.06, 1.22 + j * 0.28)
                bloc("boite", c, (0.41, 0.04, 0.24), "im_inox_c")
                bloc("fente", (c[0], c[1] - 0.02, c[2] + 0.06), (0.26, 0.02, 0.025), "im_noir")
                bloc("nom", (c[0] - 0.06, c[1] - 0.02, c[2] - 0.05), (0.18, 0.02, 0.05), "im_reflet")
        # plante en pot, paillasson, poubelle
        prisme("pot", 0.03, 0.5, 0.22, 0.3, "im_rouge_b", 8, cx=2.35, cy=-2.4)
        for k in range(9):
            t = k * 2.4
            cone("feuille", (2.35, -2.4, 0.45), (2.35 + math.cos(t) * (0.25 + 0.03 * k), -2.4 + math.sin(t) * (0.25 + 0.03 * k), 1.0 + 0.09 * k), 0.09, "im_vert", n=5)
        bloc("paillasson", (0, -2.55, 0.045), (1.5, 0.8, 0.04), "im_paille")


def distributeur():
    """distributeur de boissons, tout en néon"""
    with Piece("distributeur", (0, 0, 0)):
        bloc("corps", (0, 0, 1.0), (1.15, 0.75, 1.94), "ev_bleu")
        bloc("haut", (0, 0, 2.02), (1.2, 0.8, 0.1), "ev_nuit")
        bloc("pied", (0, 0, 0.05), (1.0, 0.65, 0.1), "ev_nuit")
        bloc("vitrine", (-0.08, -0.38, 1.42), (0.88, 0.04, 0.88), "ev_lune")
        cs = ["ev_bleu", "ev_violet", "ev_ciel", "ev_lilas", "ev_nuit"]
        for j in range(3):
            for k in range(5):
                tube("canette", (-0.44 + k * 0.18, -0.43, 1.1 + j * 0.28), (-0.44 + k * 0.18, -0.43, 1.28 + j * 0.28), 0.058, cs[(k + j * 2) % 5], n=7)
            bloc("tablette", (-0.08, -0.43, 1.08 + j * 0.28), (0.88, 0.12, 0.025), "ev_acier")
            bloc("prix", (-0.08, -0.5, 1.08 + j * 0.28), (0.84, 0.02, 0.03), "ev_neon")
        bloc("monnaie", (0.48, -0.39, 1.2), (0.13, 0.05, 0.4), "ev_acier_f")
        bloc("fente", (0.48, -0.42, 1.32), (0.07, 0.02, 0.05), "ev_mauve")
        bloc("trappe", (-0.08, -0.39, 0.5), (0.8, 0.04, 0.26), "ev_nuit")
        bloc("vague", (0, -0.385, 0.8), (1.14, 0.02, 0.1), "ev_cyan")


# ---------------------------------------------------------------- tours suspendues

def aiguille(z, l, x=0.0, y=0.0, r=1.2):
    cone("antenne", (x, y, z), (x, y, z - l), r, "ev_acier", n=5)
    bloc("feu", (x, y, z - l), (r * 1.3, r * 1.3, r * 1.3), "ev_mauve")


def tour_a():
    """gradins : trois pavés de plus en plus fins, arêtes de néon"""
    with Piece("tour", (0, 0, 0)):
        z = 6.0
        for i, (w, h, m) in enumerate(((58, 150, "ev_facade_a"), (44, 110, "ev_facade_b"), (28, 84, "ev_facade_a"))):
            bloc("corps", (0, 0, z - h / 2), (w, w * 0.8, h), m)
            for sx in (-1, 1):
                for sy in (-1, 1):
                    bloc("arete", (sx * w / 2, sy * w * 0.4, z - h / 2), (1.6, 1.6, h), "ev_nuit" if i != 1 else ("ev_neon" if sx > 0 else "ev_neon_v"))
            z -= h
            bloc("rebord", (0, 0, z), (w + 4, w * 0.8 + 4, 5), "ev_nuit")
            bloc("filet", (0, 0, z - 1), (w + 4.8, w * 0.8 + 4.8, 1.0), "ev_cyan")
            # appareils sous le rebord
            for k in range(5):
                bloc("clim", (R.uniform(-w * 0.4, w * 0.4), R.uniform(-w * 0.3, w * 0.3), z - 5), (5, 4, 6), "ev_beton")
        aiguille(z, 60)
        aiguille(z, 34, 8, 6, 0.8)


def tour_b():
    """hexagone vrillé, une bague de lumière à chaque étage de la vrille"""
    with Piece("tour", (0, 0, 0)):
        n = 11
        for k in range(n):
            z1, z0 = 6 - k * 34, 6 - (k + 1) * 34
            r1, r0 = 32 - k * 1.5, 32 - (k + 1) * 1.5
            prisme("corps", z0, z1, r0, r1, "ev_facade_b" if k % 3 else "ev_facade_c", 6, (k + 1) * 0.16, k * 0.16)
            if k % 2:
                prisme("bague", z0 - 1, z0 + 1, r0 + 1.6, r0 + 1.6, "ev_neon_v" if k % 4 == 1 else "ev_cyan", 6, (k + 1) * 0.16, (k + 1) * 0.16)
        aiguille(6 - n * 34, 55, r=2.0)


def tour_c():
    """jumelles reliées par des passerelles"""
    with Piece("tour", (0, 0, 0)):
        for s, h, m in ((-1, 330, "ev_facade_a"), (1, 270, "ev_facade_c")):
            bloc("corps", (s * 22, 0, 6 - h / 2), (24, 34, h), m)
            bloc("nervure", (s * 22, -17.6, 6 - h / 2), (5, 1.6, h), "ev_nuit")
            bloc("ligne", (s * 22, -18.6, 6 - h / 2), (1.2, 0.8, h - 6), "ev_neon" if s < 0 else "ev_neon_v")
            bloc("ligne", (s * 22, 17.6, 6 - h / 2), (1.2, 0.8, h - 6), "ev_cyan")
            bloc("coiffe", (s * 22, 0, 6 - h), (27, 37, 6), "ev_nuit")
            aiguille(6 - h - 3, 40, s * 22, 0, 1.4)
        for k in range(4):
            z = -50 - k * 54
            bloc("passerelle", (0, 0, z), (22, 9, 8), "ev_facade_b")
            bloc("filet", (0, 0, z - 4.4), (22, 9.6, 0.9), "ev_cyan" if k % 2 else "ev_mauve")


def tour_d():
    """capsules : un noyau hérissé de logements préfabriqués à hublot"""
    with Piece("tour", (0, 0, 0)):
        bloc("noyau", (0, 0, -140), (26, 26, 292), "ev_nuit")
        for z in range(18):
            for f in range(4):
                a = f * math.pi / 2
                for j in (-1, 1):
                    if R.random() < 0.13:
                        continue
                    d = 17 + R.choice((0, 0, 3, 6))
                    u = j * 7.6
                    c = (math.cos(a) * d - math.sin(a) * u, math.sin(a) * d + math.cos(a) * u, -8 - z * 15.6 - R.choice((0, 2)))
                    m = R.choice(("ev_acier", "ev_acier", "ev_clair", "ev_ciel", "ev_lilas", "ev_beton"))
                    bloc("capsule", c, (12, 13.6, 12.6), m, rot=(0, 0, a))
                    h = (c[0] + math.cos(a) * 6.0, c[1] + math.sin(a) * 6.0, c[2])
                    e = (c[0] + math.cos(a) * 6.5, c[1] + math.sin(a) * 6.5, c[2])
                    tube("hublot", h, e, 4.2, "ev_cyan" if R.random() < 0.5 else ("ev_lune" if R.random() < 0.4 else ("ev_neon_v" if R.random() < 0.5 else "ev_nuit")), n=10)
        for s in (-1, 1):
            tube("tuyau", (s * 13.5, 13.5, 4), (s * 13.5, 13.5, -300), 1.3, "ev_acier")
        aiguille(-286, 46, r=2.2)


def tour_e():
    """cristal : longue aiguille à facettes, anneaux flottants"""
    with Piece("tour", (0, 0, 0)):
        prisme("corps", -120, 6, 30, 22, "ev_facade_c", 5, 0.2, 0.0)
        prisme("corps", -270, -120, 20, 30, "ev_facade_a", 5, 0.55, 0.2)
        prisme("corps", -410, -270, 1.5, 20, "ev_facade_b", 5, 1.1, 0.55)
        for z, r in ((-120, 31), (-270, 21)):
            prisme("ceinture", z - 2.5, z + 2.5, r, r, "ev_nuit", 5, 0.2 if z == -120 else 0.55, 0.2 if z == -120 else 0.55)
            prisme("ceinture", z - 0.7, z + 0.7, r + 0.7, r + 0.7, "ev_neon", 5, 0.2 if z == -120 else 0.55, 0.2 if z == -120 else 0.55)
        for z, r, m in ((-185, 42, "ev_cyan"), (-225, 36, "ev_neon"), (-330, 27, "ev_neon_v")):
            anneau("anneau", z, r, 1.6, m, 14, 2.4)
        aiguille(-408, 26, r=0.9)


def tour_f():
    """pagode retournée : ses toits s'ouvrent vers le bas"""
    with Piece("tour", (0, 0, 0)):
        z = 6.0
        for i in range(7):
            w, h = 46 - i * 5, 40
            bloc("corps", (0, 0, z - h / 2), (w, w, h), "ev_facade_b" if i % 2 else "ev_facade_a")
            z -= h
            # toit à l'envers : évasé au-dessus, pointes relevées vers le bas
            prisme("toit", z - 3, z + 5, (w + 20) * 0.7071, (w + 1) * 0.7071, "ev_nuit", 4)
            prisme("rive", z - 4.2, z - 3, (w + 21) * 0.7071, (w + 21) * 0.7071, ("ev_cyan", "ev_neon", "ev_neon_v")[i % 3], 4)
            for sx in (-1, 1):
                for sy in (-1, 1):
                    e = (w + 20) / 2
                    cone("corne", (sx * e, sy * e, z - 1), (sx * (e + 4), sy * (e + 4), z - 9), 1.3, "ev_nuit", n=4)
                    bloc("lanterne", (sx * (e - 1), sy * (e - 1), z - 7.5), (2.4, 2.4, 4), "ev_lune")
        for k in range(6):
            prisme("fleche", z - 14 - k * 7, z - 10 - k * 7, 5 - k * 0.6, 5 - k * 0.6, "ev_neon_v" if k % 2 else "ev_acier", 8)
        tube("mat", (0, 0, z), (0, 0, z - 62), 1.1, "ev_acier")


# ---------------------------------------------------------------- véhicules volants (avant vers -Y)

def tuyere(x, y, z, r=0.3, m="ev_cyan"):
    tube("tuyere", (x, y, z), (x, y + 0.3, z), r, "ev_nuit", n=8)
    tube("flamme", (x, y + 0.28, z), (x, y + 0.36, z), r * 0.72, m, n=8)


def socle_vol(x, y, r=0.42):
    prisme("coussin", -0.12, 0.1, r * 0.8, r, "ev_nuit", 8, cx=x, cy=y)
    prisme("coussin_l", -0.17, -0.12, r * 0.62, r * 0.7, "ev_neon", 8, cx=x, cy=y)


def aero_auto():
    """berline aérienne"""
    with Piece("vehicule", (0, 0, 0)):
        profil("caisse", [(-2.35, 0.3), (-2.3, 0.62), (-1.2, 0.85), (1.9, 0.98), (2.3, 0.85), (2.35, 0.35), (1.8, 0.1), (-1.9, 0.1)], -0.95, 0.95, "ev_bleu")
        profil("bas", [(-2.42, 0.22), (-2.4, 0.4), (2.42, 0.46), (2.4, 0.2)], -1.0, 1.0, "ev_nuit")
        profil("bulle", [(-1.15, 0.84), (-0.45, 1.32), (0.85, 1.36), (1.6, 0.98)], -0.74, 0.74, "ev_nuit")
        bloc("toit", (0, 0.2, 1.36), (1.2, 1.1, 0.06), "ev_bleu")
        bloc("phare", (0, -2.36, 0.55), (1.7, 0.05, 0.09), "ev_lune")
        bloc("feu", (0, 2.36, 0.72), (1.75, 0.05, 0.1), "ev_mauve")
        for s in (-1, 1):
            bloc("aile", (s * 0.95, 1.95, 1.2), (0.07, 0.7, 0.55), "ev_ciel", rot=(0.35, 0, 0))
            tuyere(s * 0.55, 2.3, 0.45, 0.19)
            for y in (-1.45, 1.35):
                socle_vol(s * 0.86, y)
            bloc("filet", (s * 1.0, 0, 0.45), (0.03, 3.6, 0.05), "ev_cyan")


def aero_camion():
    """camion de livraison tout en caisse, façade décorée"""
    with Piece("vehicule", (0, 0, 0)):
        bloc("chassis", (0, 0.3, 0.25), (2.3, 7.2, 0.4), "ev_nuit")
        bloc("caisse", (0, 1.3, 1.85), (2.4, 5.0, 2.8), "ev_violet")
        for z in (0.55, 3.15):
            bloc("filet", (0, 1.3, z), (2.46, 5.06, 0.1), "ev_cyan")
        for s in (-1, 1):
            for k in range(4):              # chevrons peints
                bloc("chevron", (s * 1.22, 0.0 + k * 0.95, 1.55), (0.03, 0.26, 1.1), "ev_lilas" if k % 2 else "ev_ciel", rot=(0.6, 0, 0))
                bloc("chevron", (s * 1.22, 0.0 + k * 0.95, 2.35), (0.03, 0.26, 1.1), "ev_lilas" if k % 2 else "ev_ciel", rot=(-0.6, 0, 0))
        profil("cabine", [(-3.5, 0.4), (-3.4, 1.3), (-2.7, 2.35), (-1.35, 2.45), (-1.35, 0.4)], -1.12, 1.12, "ev_bleu")
        profil("pare_brise", [(-3.45, 1.32), (-2.82, 2.24), (-2.76, 2.18), (-3.38, 1.26)], -0.98, 0.98, "ev_nuit")
        bloc("visiere", (0, -2.5, 2.62), (2.3, 0.9, 0.42), "ev_nuit")
        for k in range(5):
            bloc("lampe", (-0.8 + k * 0.4, -2.97, 2.62), (0.22, 0.04, 0.2), "ev_lune" if k % 2 else "ev_mauve")
        bloc("phare", (0, -3.52, 0.75), (1.9, 0.05, 0.16), "ev_lune")
        for s in (-1, 1):
            tuyere(s * 0.7, 3.85, 0.7, 0.3, "ev_neon_v")
            for y in (-2.6, 0.6, 3.0):
                socle_vol(s * 1.05, y, 0.55)


def aero_moto():
    """moto volante et son pilote"""
    with Piece("vehicule", (0, 0, 0)):
        profil("corps", [(-1.35, 0.35), (-1.0, 0.75), (-0.1, 0.85), (0.4, 0.62), (1.2, 0.85), (1.25, 0.5), (0.4, 0.2), (-0.9, 0.18)], -0.2, 0.2, "ev_violet")
        bloc("carene", (0, -0.95, 0.52), (0.5, 0.7, 0.3), "ev_nuit", rot=(0.25, 0, 0))
        bloc("phare", (0, -1.36, 0.55), (0.34, 0.05, 0.1), "ev_lune")
        for s in (-1, 1):
            bloc("aileron", (s * 0.38, 0.75, 0.42), (0.4, 0.5, 0.05), "ev_cyan")
            tuyere(s * 0.22, 1.1, 0.42, 0.13, "ev_neon_v")
        tube("guidon", (-0.4, -0.62, 0.98), (0.4, -0.62, 0.98), 0.03, "ev_acier")
        # pilote
        bloc("buste", (0, 0.05, 1.18), (0.42, 0.3, 0.62), "ev_nuit", rot=(0.55, 0, 0))
        lp_boule("casque", (0, -0.18, 1.62), 0.2, "ev_ciel", sub=1)
        bloc("visiere", (0, -0.34, 1.6), (0.26, 0.08, 0.1), "ev_mauve")
        for s in (-1, 1):
            tube("bras", (s * 0.24, -0.05, 1.35), (s * 0.34, -0.6, 1.0), 0.065, "ev_nuit")
            tube("jambe", (s * 0.18, 0.25, 0.85), (s * 0.3, 0.05, 0.38), 0.09, "ev_bleu")
        socle_vol(0, -0.9, 0.3)
        socle_vol(0, 0.7, 0.34)


def aero_bus():
    """navette de transport en commun, longue et vitrée"""
    with Piece("vehicule", (0, 0, 0)):
        profil("caisse", [(-5.4, 0.4), (-5.2, 1.7), (-4.4, 2.7), (4.9, 2.7), (5.3, 2.2), (5.3, 0.4)], -1.3, 1.3, "ev_clair")
        bloc("bas", (0, 0, 0.42), (2.7, 10.6, 0.4), "ev_bleu")
        for s in (-1, 1):
            bloc("baie", (s * 1.31, 0.3, 1.75), (0.04, 8.8, 0.95), "ev_cyan")
            for k in range(8):
                bloc("montant", (s * 1.33, -4.0 + k * 1.22, 1.75), (0.05, 0.13, 1.0), "ev_clair")
            bloc("ligne", (s * 1.36, 0, 0.75), (0.04, 10.2, 0.1), "ev_neon_v")
            tuyere(s * 0.8, 5.25, 0.9, 0.3)
            for y in (-3.8, 0, 3.8):
                socle_vol(s * 1.15, y, 0.6)
        bloc("pare_brise", (0, -5.02, 1.95), (2.2, 0.1, 1.0), "ev_nuit", rot=(-0.68, 0, 0))
        bloc("girouette", (0, -4.5, 2.75), (1.9, 0.5, 0.3), "ev_mauve")
        bloc("phare", (0, -5.42, 0.85), (2.1, 0.06, 0.12), "ev_lune")


def wagon():
    """wagon du monorail suspendu : l'origine est au rail, la rame pend dessous"""
    with Piece("wagon", (0, 0, 0)):
        for y in (-4.0, 4.0):
            bloc("chariot", (0, y, -0.1), (1.1, 1.8, 0.9), "ev_nuit")
            bloc("bras", (0, y, -0.95), (0.35, 0.7, 1.1), "ev_acier")
        profil("caisse", [(-7.2, -4.6), (-7.5, -3.2), (-6.8, -1.5), (6.8, -1.5), (7.5, -3.2), (7.2, -4.6)], -1.45, 1.45, "ev_clair")
        bloc("toit", (0, 0, -1.42), (2.5, 13.2, 0.2), "ev_bleu")
        bloc("jupe", (0, 0, -4.55), (2.96, 14.2, 0.36), "ev_bleu")
        for s in (-1, 1):
            bloc("baie", (s * 1.46, 0, -2.75), (0.05, 12.6, 1.15), "ev_lune")
            for k in range(9):
                bloc("montant", (s * 1.49, -6.0 + k * 1.5, -2.75), (0.05, 0.3 if k % 3 == 1 else 0.12, 1.25), "ev_bleu" if k % 3 == 1 else "ev_clair")
            bloc("ligne", (s * 1.5, 0, -3.75), (0.04, 14.0, 0.14), "ev_neon_v")
        for s in (-1, 1):
            bloc("nez", (0, s * 7.33, -2.9), (2.4, 0.2, 1.1), "ev_nuit", rot=(s * 0.16, 0, 0))
            bloc("phares", (0, s * 7.42, -3.9), (2.2, 0.12, 0.16), "ev_lune")


# ---------------------------------------------------------------- mobilier

def arche():
    """portique de passage : pend du plafond par deux bras, ouverture de 20 m (origine : la route, au milieu)"""
    with Piece("arche", (0, 0, 0)):
        for s in (-1, 1):
            bloc("jambe", (s * 10.6, 0, 5.2), (1.1, 1.5, 11.6), "ev_nuit", effile=0.8)
            bloc("filet", (s * 9.98, -0.3, 5.0), (0.1, 0.3, 9.4), "ev_cyan" if s < 0 else "ev_neon_v")
            bloc("bras", (s * 8.0, 0, 11.6), (5.6, 1.2, 0.8), "ev_acier_f", rot=(0, s * 0.35, 0))
            tube("cable", (s * 5.0, 0, 12.4), (s * 7.0, 0, 60), 0.12, "ev_acier")
        bloc("linteau", (0, 0, 11.2), (17, 1.3, 2.0), "ev_nuit")
        for z in (10.1, 12.3):
            bloc("filet", (0, -0.68, z), (16.4, 0.08, 0.16), "ev_cyan" if z < 11 else "ev_neon_v")
        for k in range(7):
            s = k - 3
            bloc("feu", (s * 2.5, -0.7, 9.7), (0.5, 0.12, 0.5), "ev_lune" if k % 2 else "ev_mauve")


def lampadaire():
    with Piece("lampadaire", (0, 0, 0)):
        bloc("pied", (0, 0, 0.2), (0.4, 0.4, 0.4), "ev_acier")
        tube("mat", (0, 0, 0), (0, 0, 5.0), 0.09, "ev_nuit")
        tube("col", (0, 0, 5.0), (0, -1.5, 5.7), 0.08, "ev_nuit")
        bloc("tete", (0, -1.7, 5.68), (0.4, 1.1, 0.14), "ev_nuit")
        bloc("lampe", (0, -1.7, 5.58), (0.28, 0.9, 0.06), "ev_lune")
        bloc("bague", (0, 0, 2.6), (0.24, 0.24, 0.5), "ev_neon_v")


def virage():
    """panneau de virage : trois chevrons lumineux qui pointent vers +X (Godot +X)"""
    with Piece("virage", (0, 0, 0)):
        for x in (-1.4, 1.4):
            tube("pied", (x, 0, 0), (x, 0, 1.2), 0.08, "ev_acier")
        bloc("panneau", (0, 0, 1.9), (4.2, 0.18, 1.5), "ev_nuit")
        for k in range(3):
            for s in (-1, 1):
                bloc("chevron", (-1.25 + k * 1.2, -0.12, 1.9 + s * 0.27), (0.95, 0.06, 0.2), ("ev_neon", "ev_neon_v", "ev_cyan")[k], rot=(0, s * 0.85, 0))


def yatai():
    """échoppe de nouilles : comptoir, auvent, rideau, tabourets"""
    with Piece("yatai", (0, 0, 0)):
        bloc("comptoir", (0, -0.6, 0.55), (4.0, 0.7, 1.1), "ev_bois")
        bloc("plateau", (0, -0.75, 1.13), (4.3, 1.1, 0.1), "ev_lilas")
        bloc("fond", (0, 1.3, 1.4), (4.0, 0.15, 2.8), "ev_nuit")
        for s in (-1, 1):
            bloc("poteau", (s * 1.95, -0.6, 1.5), (0.14, 0.14, 3.0), "ev_nuit")
            bloc("cote", (s * 1.95, 0.45, 0.8), (0.1, 1.8, 1.6), "ev_bois")
            lp_boule("lanterne", (s * 2.25, -1.55, 2.35), 0.3, "ev_mauve" if s < 0 else "ev_cyan", sz=1.3, sub=1)
        profil("auvent", [(-1.75, 2.78), (-1.7, 2.95), (0.0, 3.45), (1.5, 3.1), (1.5, 2.95), (0.0, 3.28)], -2.4, 2.4, "ev_bleu")
        bloc("rive", (0, -1.75, 2.84), (4.8, 0.06, 0.12), "ev_cyan")
        for k in range(5):
            bloc("rideau", (-1.52 + k * 0.76, -1.45, 2.42), (0.7, 0.04, 0.62), "ev_violet" if k % 2 else "ev_bleu", rot=(0.06, 0, 0))
        bloc("etagere", (0, 1.15, 1.9), (3.6, 0.3, 0.07), "ev_lune")
        for k in range(8):
            tube("bouteille", (-1.6 + k * 0.45, 1.12, 1.94), (-1.6 + k * 0.45, 1.12, 2.3), 0.08, ("ev_ciel", "ev_lilas", "ev_clair")[k % 3], n=6)
        prisme("marmite", 1.18, 1.62, 0.32, 0.36, "ev_acier", 10, cx=1.1, cy=-0.5)
        for k in range(3):
            prisme("bol", 1.18, 1.36, 0.12, 0.2, "ev_clair", 8, cx=-1.3 + k * 0.85, cy=-0.95)
        for k in range(4):
            tube("tabouret", (-1.5 + k, -1.95, 0), (-1.5 + k, -1.95, 0.62), 0.05, "ev_acier")
            prisme("assise", 0.62, 0.74, 0.23, 0.23, "ev_ciel" if k % 2 else "ev_lilas", 8, cx=-1.5 + k, cy=-1.95)


def koi():
    """carpe géante en hologramme (60 m) : nage en jeu par le shader, tête vers -Y"""
    with Piece("koi", (0, 0, 0)):
        ys = [-30, -27, -21, -13, -4, 6, 15, 22]
        rs = [0.8, 4.0, 6.6, 8.2, 8.4, 6.6, 3.8, 1.6]
        bm = bmesh.new()
        an = []
        n = 10
        for y, r in zip(ys, rs):
            an.append([bm.verts.new((math.cos(k * math.tau / n) * r * 0.78, y, math.sin(k * math.tau / n) * r)) for k in range(n)])
        for i in range(len(ys) - 1):
            for k in range(n):
                bm.faces.new((an[i][k], an[i][(k + 1) % n], an[i + 1][(k + 1) % n], an[i + 1][k]))
        bm.faces.new(an[0])
        bm.faces.new(an[-1])
        _fin("corps", bm, "ev_holo")

        def nageoire(pts, mat="ev_holo"):
            b = bmesh.new()
            v = [b.verts.new(p) for p in pts]
            for k in range(1, len(v) - 1):
                b.faces.new((v[0], v[k], v[k + 1]))
            _fin("nageoire", b, mat)
        for s in (-1, 1):
            nageoire([(0, 20, 0), (s * 0.6, 30, s * 13), (s * 1.5, 37, s * 17), (s * 1.0, 35, s * 6), (0, 28, 0)])
            nageoire([(s * 5, -15, -3), (s * 17, -9, -9), (s * 21, -1, -11), (s * 13, -4, -7), (s * 5.5, -8, -4)])
            nageoire([(s * 3, 6, -5), (s * 9, 12, -11), (s * 5, 13, -7), (s * 2.5, 11, -5)])
            tube("barbillon", (s * 2, -28, -2), (s * 5, -33, -7), 0.25, "ev_holo", n=4)
            lp_boule("oeil", (s * 4.4, -24, 2.2), 1.0, "ev_lune", sub=1)
        nageoire([(0, -12, 7.4), (0, -5, 15), (0, 5, 13.5), (0, 11, 7), (0, 8, 5.5)])


# ---------------------------------------------------------------- biomes : tout pend du plafond (origine en haut), sauf mention contraire

def boule(nom, c, r, mat, sz=1.0, sub=1, bruit=0.12):
    lp_boule(nom, c, r, mat, sz=sz, sub=sub, bruit=bruit, graine=R.random() * 99)


def racines(r, n=7, h=16, mat="fo_tronc"):
    """le pied d'un arbre géant, agrippé au plafond"""
    for k in range(n):
        t = k * math.tau / n + R.uniform(-0.2, 0.2)
        cone("racine", (math.cos(t) * r * 0.5, math.sin(t) * r * 0.5, -h), (math.cos(t) * r * 3.2, math.sin(t) * r * 3.2, 5), r * 0.55, mat, n=5, r2=r * 0.25)


def _arbre(L, r, feuilles, mats):
    prisme("tronc", -L * 0.45, 6, r * 0.78, r * 1.25, "fo_tronc", 8, 0.5, 0.0)
    prisme("tronc", -L * 0.86, -L * 0.44, r * 0.45, r * 0.8, "fo_tronc", 8, 1.0, 0.5)
    racines(r)
    for k in range(9):                     # branches et leurs boules de feuilles
        t = k * 2.4
        z = -L * (0.5 + 0.045 * k)
        d = feuilles * (0.75 - 0.03 * k)
        e = (math.cos(t) * d, math.sin(t) * d, z - feuilles * 0.35)
        cone("branche", (0, 0, z), e, r * 0.3, "fo_tronc", n=5, r2=r * 0.12)
        boule("feuillage", (e[0], e[1], e[2] - 3), feuilles * R.uniform(0.34, 0.5), mats[k % len(mats)], sz=0.75)
        boule("fruit", (e[0] * 1.15, e[1] * 1.15, e[2] - feuilles * 0.42), feuilles * 0.055, "fo_lueur", bruit=0)
    boule("cime", (0, 0, -L * 0.95), feuilles * 0.72, mats[0], sz=0.85)
    boule("cime", (feuilles * 0.2, feuilles * 0.1, -L * 1.06), feuilles * 0.45, mats[1], sz=0.9)
    # champignons-étagères lumineux le long du tronc
    for k in range(10):
        t, z = k * 2.1, -L * (0.08 + 0.04 * k)
        q = r * (1.2 - 0.045 * k)
        prisme("etagere", z - 0.9, z + 0.9, r * 0.5, r * 0.28, "fo_lueur" if k % 3 == 0 else "fo_mousse", 7, cx=math.cos(t) * q, cy=math.sin(t) * q)


def arbre_a():
    with Piece("arbre_a", (0, 0, 0)):
        _arbre(205, 6.0, 27, ("fo_a", "fo_b", "fo_c"))


def arbre_monde():
    """le grand arbre : la route s'enroule autour de son tronc"""
    with Piece("arbre_monde", (0, 0, 0)):
        prisme("tronc", -150, 8, 12, 19, "fo_tronc", 10, 0.6, 0.0)
        prisme("tronc", -330, -148, 7, 12.3, "fo_tronc", 10, 1.3, 0.6)
        racines(16, 9, 26)
        for k in range(26):
            t, z = k * 1.55, -30 - k * 10.5
            q = 15.5 - k * 0.3
            prisme("etagere", z - 0.8, z + 0.8, 5.4, 3.0, "fo_lueur" if k % 3 == 0 else ("fo_mousse" if k % 3 == 1 else "fo_c"), 8, cx=math.cos(t) * q, cy=math.sin(t) * q)
        for k in range(12):
            t = k * 2.4
            z = -262 - k * 6
            e = (math.cos(t) * 40, math.sin(t) * 40, z - 16)
            cone("branche", (0, 0, z), e, 3.2, "fo_tronc", n=6, r2=1.2)
            boule("feuillage", (e[0], e[1], e[2] - 6), R.uniform(15, 21), ("fo_a", "fo_b", "fo_c")[k % 3], sz=0.7)
            boule("fruit", (e[0] * 1.1, e[1] * 1.1, e[2] - 20), 2.0, "fo_lueur", bruit=0)
        boule("cime", (0, 0, -352), 32, "fo_a", sz=0.8, sub=2)


def arbre_b():
    """conifère à l'envers : jupes de branches de plus en plus petites vers le bas"""
    with Piece("arbre_b", (0, 0, 0)):
        prisme("tronc", -70, 6, 4.2, 5.4, "fo_tronc", 7)
        racines(5, 6, 12)
        n = 9
        for k in range(n):
            z = -58 - k * 17
            r = 25 - k * 2.5
            prisme("jupe", z - 21, z, r * 0.22, r, ("fo_b", "fo_a", "fo_c")[k % 3], 9, k * 0.35 + 0.25, k * 0.35)
            for j in range(3):
                t = j * math.tau / 3 + k * 0.7
                boule("lampion", (math.cos(t) * r * 0.93, math.sin(t) * r * 0.93, z - 2.5), 1.0, "fo_lueur", bruit=0)
        cone("pointe", (0, 0, -205), (0, 0, -228), 3.2, "fo_lueur", n=6)


def champignon():
    """champignons géants, chapeau vers le bas, lamelles lumineuses au-dessus"""
    with Piece("champignon", (0, 0, 0)):
        for x, y, L, r in ((0, 0, 190, 25), (24, 8, 140, 15), (-15, 20, 110, 11)):
            prisme("pied", -L * 0.5, 5, r * 0.15, r * 0.24, "fo_pied", 8, cx=x, cy=y)
            prisme("pied", -L, -L * 0.5, r * 0.2, r * 0.15, "fo_pied", 8, cx=x, cy=y)
            prisme("lamelles", -L - r * 0.1, -L + r * 0.05, r * 0.92, r * 0.25, "fo_lueur", 12, cx=x, cy=y)
            prisme("chapeau", -L - r * 0.32, -L - r * 0.1, r * 0.8, r, "fo_c", 12, cx=x, cy=y)
            prisme("chapeau", -L - r * 0.62, -L - r * 0.32, r * 0.3, r * 0.8, "fo_c", 12, cx=x, cy=y)
            for k in range(7):
                t = k * 2.4
                d = r * (0.35 + 0.06 * k)
                boule("tache", (x + math.cos(t) * d, y + math.sin(t) * d, -L - r * (0.56 - 0.05 * k)), r * 0.09, "fo_lueur", bruit=0, sz=0.6)


def liane():
    """liane lumineuse : 200 m, bas à -200"""
    with Piece("liane", (0, 0, 0)):
        x = y = 0.0
        for k in range(20):
            nx, ny = R.uniform(-1, 1), R.uniform(-1, 1)
            tube("tige", (x, y, -k * 10), (nx, ny, -(k + 1) * 10), 0.2, "fo_mousse", n=5)
            x, y = nx, ny
            if k > 6:
                for j in range(3):
                    t = R.random() * math.tau
                    cone("feuille", (x, y, -(k + 1) * 10 + j * 3), (x + math.cos(t) * 1.9, y + math.sin(t) * 1.9, -(k + 1) * 10 + j * 3 - 1.3), 0.5, ("fo_a", "fo_b", "fo_c")[j], n=4)
                boule("bulbe", (x, y, -(k + 1) * 10 - 0.5), 0.5, "fo_lueur", bruit=0, sz=1.4)


def _pointe(a, b, r, mat, n=6):
    """cristal : prisme hexagonal terminé en pointe"""
    A, Bv = Vector(a), Vector(b)
    m = A.lerp(Bv, 0.78)
    cone("cristal", a, tuple(m), r, mat, n=n, r2=r * 1.12)
    cone("cristal", tuple(m), b, r * 1.12, mat, n=n)


def cristaux_a():
    """grande gerbe de cristaux"""
    with Piece("cristaux_a", (0, 0, 0)):
        ms = ("cr_b", "cr_c", "cr_a", "cr_b", "cr_d", "cr_c")
        _pointe((0, 0, 8), (3, -2, -185), 9.5, "cr_c")
        for k in range(10):
            t = k * 2.4
            L = R.uniform(50, 135)
            i = R.uniform(0.12, 0.42)
            _pointe((math.cos(t) * 6, math.sin(t) * 6, 8), (math.cos(t) * (8 + L * i), math.sin(t) * (8 + L * i), -L), R.uniform(3.4, 6.5), ms[k % 6])


def cristaux_b():
    """aiguilles serrées et bloc brisé"""
    with Piece("cristaux_b", (0, 0, 0)):
        prisme("roche", -14, 8, 12, 24, "ci_roche", 8)
        for k in range(9):
            t = k * 2.4
            d = 4 + k * 1.3
            _pointe((math.cos(t) * d, math.sin(t) * d, 2), (math.cos(t) * d * 1.25, math.sin(t) * d * 1.25, -165 + k * 13), 4.6 - k * 0.25, ("cr_a", "cr_b", "cr_c", "cr_d")[k % 4])
        for k in range(5):                 # éclats en suspension
            t = k * 1.4
            _pointe((math.cos(t) * 19, math.sin(t) * 19, -95 - k * 12), (math.cos(t) * 20, math.sin(t) * 20, -112 - k * 12), 1.8, "cr_d")


def pointe():
    """cristal fin, bas à -200"""
    with Piece("pointe", (0, 0, 0)):
        _pointe((0, 0, 0), (0, 0, -200), 1.5, "cr_c")
        _pointe((1.2, 0.4, 0), (2.4, 0.8, -183), 0.9, "cr_b")
        _pointe((-0.9, 0.8, 0), (-1.9, 1.7, -190), 0.8, "cr_a")


def cargo():
    """porte-conteneurs amarré à la mer du plafond : 120 m, pont vers le bas, z = 0 à la ligne de flottaison"""
    with Piece("cargo", (0, 0, 0)):
        pts = [(-62, 0), (-52, 11), (45, 11), (60, 10), (60, -10), (45, -11), (-52, -11)]
        bm = bmesh.new()
        h = [bm.verts.new((x, y * 0.82, 9)) for y, x in pts]
        b_ = [bm.verts.new((x, y * (1.06 if y < 0 else 1.0), -13)) for y, x in pts]
        for k in range(len(pts)):
            q = (k + 1) % len(pts)
            bm.faces.new((h[k], h[q], b_[q], b_[k]))
        bm.faces.new(h)
        bm.faces.new(b_)
        _fin("coque", bm, "po_coque")
        bloc("bande", (0, 2, -2.2), (22.6, 92, 1.6), "po_corail")
        for s in (-1, 1):
            bloc("filet", (s * 11.3, 2, -12.4), (0.6, 92, 0.7), "ev_cyan")
        cs = ("ev_bleu", "ev_violet", "ev_ciel", "ev_lilas", "po_corail", "ev_clair")
        for j in range(6):
            for i in range(3):
                for z in range(R.randint(1, 4)):
                    bloc("conteneur", (-6.8 + i * 6.8, -40 + j * 13.5, -16.4 - z * 6.4), (6.3, 12.4, 6.0), R.choice(cs))
        bloc("chateau", (0, 48, -26), (19, 10, 26), "ev_clair")
        bloc("passerelle", (0, 47, -41), (25, 9, 5), "ev_nuit")
        bloc("vitres", (0, 42.2, -41), (23, 0.6, 2.4), "ev_lune")
        for z in (-19, -25, -31):
            bloc("hublots", (0, 42.8, z), (15, 0.5, 1.5), "ev_cyan")
        tube("cheminee", (0, 54, -38), (0, 56, -52), 3.0, "po_corail", n=8)
        tube("mat", (0, -52, -13), (0, -52, -34), 0.7, "ev_acier")
        bloc("feu", (0, -52, -35), (2, 2, 2), "us_rouge")


def voilier():
    """voilier de 40 m, voiles gonflées, tête en bas"""
    with Piece("voilier", (0, 0, 0)):
        prisme("coque", -5, 3, 8.5, 5.0, "po_bois", 6, sx=0.62, sy=1.9)
        bloc("lisse", (0, 0, -5.2), (8.6, 26, 0.8), "ev_lilas")
        tube("mat", (0, -1, -5), (0, -1, -46), 0.5, "ev_clair")
        tube("bome", (0, -1, -9), (3, 14, -9), 0.35, "ev_clair")
        for pts, m in (([(0.4, -0.5, -10), (3, 14, -10), (0.4, -0.5, -45)], "la_mur"), ([(0, -1.5, -42), (-2.5, -9, -12), (0, -16, -7)], "ev_ciel")):
            b = bmesh.new()
            b.faces.new([b.verts.new(p) for p in pts])
            g = bmesh.ops.solidify(b, geom=b.faces[:], thickness=0.3)
            _fin("voile", b, m)
        boule("fanal", (0, -1, -47), 1.0, "ev_lune", bruit=0)
        boule("lanterne", (0, 12, -7.5), 0.9, "la_lueur_b", bruit=0)


def phare():
    """phare : rocher accroché à la mer, tour à bandes, lanterne en bas"""
    with Piece("phare", (0, 0, 0)):
        prisme("rocher", -16, 6, 10, 26, "ci_roche", 8)
        for k in range(6):
            t = k * 1.05
            boule("rocher", (math.cos(t) * 17, math.sin(t) * 17, -3), 7, "ci_roche_f")
        n = 7
        for k in range(n):
            prisme("tour", -16 - (k + 1) * 12, -16 - k * 12, 8.4 - (k + 1) * 0.55, 8.4 - k * 0.55, "ev_clair" if k % 2 else "po_coque", 10)
        prisme("galerie", -103, -100, 8.5, 7, "ev_nuit", 10)
        prisme("lanterne", -113, -103, 4.4, 4.4, "ev_lune", 8)
        for k in range(8):
            t = (k + 0.5) * math.tau / 8
            tube("montant", (math.cos(t) * 4.6, math.sin(t) * 4.6, -103), (math.cos(t) * 4.6, math.sin(t) * 4.6, -113), 0.35, "ev_nuit", n=4)
        cone("toit", (0, 0, -113), (0, 0, -122), 6.2, "po_corail", n=10)
        for s in (0, 1):                   # deux pinceaux de lumière
            b = bmesh.new()
            d = 1 if s else -1
            v = [b.verts.new(p) for p in ((d * 4.5, -1.2, -107), (d * 4.5, 1.2, -107), (d * 70, 10, -101), (d * 70, -10, -101), (d * 70, 10, -114), (d * 70, -10, -114), (d * 4.5, 0, -109.5))]
            b.faces.new((v[0], v[1], v[2], v[3]))
            b.faces.new((v[1], v[6], v[4], v[2]))
            b.faces.new((v[6], v[0], v[3], v[5]))
            _fin("pinceau", b, "ev_holo")


def grue():
    """portique à conteneurs : quatre jambes, flèche, conteneur au bout du câble"""
    with Piece("grue", (0, 0, 0)):
        bloc("quai", (0, 0, 0), (46, 34, 9), "ev_beton")
        bloc("filet", (0, 0, -4.8), (46.6, 34.6, 0.8), "ev_neon")
        for x in (-14, 14):
            for y in (-11, 11):
                bloc("jambe", (x, y, -46), (3.2, 3.2, 84), "ev_ciel")
            bloc("traverse", (x, 0, -34), (2.4, 22, 2.4), "ev_ciel")
            tube("croix", (x, -11, -36), (x, 11, -84), 0.8, "ev_clair", n=4)
            tube("croix", (x, 11, -36), (x, -11, -84), 0.8, "ev_clair", n=4)
        bloc("poutre", (0, 0, -90), (34, 6, 7), "ev_bleu")
        bloc("fleche", (0, -22, -96), (7, 96, 4.5), "ev_ciel")
        bloc("filet", (0, -22, -98.6), (7.6, 96, 0.7), "ev_cyan")
        bloc("cabine", (0, -30, -102), (6, 6, 6), "ev_clair")
        bloc("vitre", (0, -33.1, -102), (5, 0.4, 3), "ev_lune")
        for x in (-2, 2):
            tube("cable", (x, -52, -90), (x, -52, -62), 0.3, "ev_nuit", n=4)
        bloc("conteneur", (0, -52, -58), (6.2, 13, 6.2), "po_corail")
        bloc("feu", (0, -69, -99.5), (2, 2, 2), "us_rouge")


def crochet():
    """chaîne et crochet de levage, bas à -200"""
    with Piece("crochet", (0, 0, 0)):
        tube("cable", (-0.4, 0, 0), (-0.4, 0, -190), 0.14, "ev_nuit", n=4)
        tube("cable", (0.4, 0, 0), (0.4, 0, -190), 0.14, "ev_nuit", n=4)
        bloc("moufle", (0, 0, -191), (2.2, 1.1, 3.0), "ev_acier")
        bloc("bande", (0, 0, -191), (2.3, 1.2, 0.6), "us_ambre")
        pts = [(0, -192.5), (0.0, -195), (1.0, -197), (0.6, -199), (-0.7, -199.6), (-1.7, -198.4), (-1.6, -197)]
        for k in range(len(pts) - 1):
            tube("croc", (pts[k][0], 0, pts[k][1]), (pts[k + 1][0], 0, pts[k + 1][1]), 0.36, "ev_clair", n=6)


def usine_a():
    """bloc d'usine : volumes, tuyaux, cheminées, hublots de four"""
    with Piece("usine_a", (0, 0, 0)):
        bloc("corps", (0, 0, -40), (46, 36, 92), "ev_facade_b")
        bloc("corps", (6, 4, -100), (30, 26, 40), "us_fer")
        for z in (-20, -52, -84):
            bloc("ceinture", (0, 0, z), (48.5, 38.5, 3), "us_fer_c")
        for k in range(4):
            tube("four", (-16.5 + k * 11, -18.2, -68), (-16.5 + k * 11, -19.4, -68), 3.6, "us_ambre", n=10)
            tube("cadre", (-16.5 + k * 11, -18.0, -68), (-16.5 + k * 11, -18.9, -68), 4.6, "us_fer_c", n=10)
        for x, y, L, r in ((-15, 8, 70, 4.2), (-15, -7, 52, 3.4), (14, 10, 46, 3.8)):
            z0 = -86 if x < 0 else -120
            prisme("cheminee", z0 - L, z0, r * 0.8, r, "us_rouille", 9, cx=x, cy=y)
            prisme("bague", z0 - L + 6, z0 - L + 9, r, r, "us_rouge", 9, cx=x, cy=y)
            prisme("bouche", z0 - L - 0.6, z0 - L, r * 0.7, r * 0.7, "us_ambre", 9, cx=x, cy=y)
            for j in range(3):
                boule("fumee", (x + j * 3.0, y + j * 1.5, z0 - L - 6 - j * 9), r * (1.1 + j * 0.45), "us_fumee")
        for s in (-1, 1):
            for k in range(3):
                x = s * (25.5 + k * 1.2)
                tube("tuyau", (x, -12 + k * 10, 4), (x, -12 + k * 10, -96 + k * 16), 1.5, ("us_fer_c", "us_rouille", "ev_violet")[k], n=8)
                tube("coude", (x, -12 + k * 10, -96 + k * 16), (s * 14, -12 + k * 10, -96 + k * 16), 1.5, ("us_fer_c", "us_rouille", "ev_violet")[k], n=8)


def cheminee():
    """tour de refroidissement : hyperboloïde, gueule rougeoyante vers le bas, panache"""
    with Piece("cheminee", (0, 0, 0)):
        rs = [30, 26, 22.5, 20, 19, 19.6, 21.5]
        for k in range(6):
            prisme("coque", 6 - (k + 1) * 24, 6 - k * 24, rs[k + 1], rs[k], "us_fer" if k % 2 else "us_fer_c", 14)
            prisme("joint", 5 - (k + 1) * 24, 7 - (k + 1) * 24, rs[k + 1] + 0.8, rs[k + 1] + 0.8, "us_rouille" if k % 2 else "ev_neon_v", 14)
        prisme("gueule", -139.4, -138, 19.5, 19.5, "us_ambre", 14)
        for k in range(6):
            t = k * 2.2
            boule("panache", (math.cos(t) * 7 + k * 2, math.sin(t) * 7, -148 - k * 7), 13 + k * 1.6, "us_fumee", sz=0.8)
        for k in range(12):
            t = k * math.tau / 12
            tube("pied", (math.cos(t) * 31, math.sin(t) * 31, 6), (math.cos(t + 0.26) * 27.5, math.sin(t + 0.26) * 27.5, -14), 0.9, "us_fer_c", n=4)


def reservoir():
    """sphères de gaz et passerelles"""
    with Piece("reservoir", (0, 0, 0)):
        for x, y, z, r in ((0, 0, -118, 19), (30, 10, -84, 13), (-24, 18, -74, 12)):
            boule("cuve", (x, y, z), r, "us_fer_c", sub=2, bruit=0)
            prisme("ceinture", z - 1.2, z + 1.2, r + 0.9, r + 0.9, "us_ambre", 14, cx=x, cy=y)
            for k in range(6):
                t = k * math.tau / 6
                tube("jambe", (x + math.cos(t) * r * 0.95, y + math.sin(t) * r * 0.95, z), (x + math.cos(t) * r * 1.1, y + math.sin(t) * r * 1.1, 6), 0.9, "us_rouille", n=5)
        tube("passerelle", (0, 0, -100), (30, 10, -74), 1.6, "ev_violet")
        tube("passerelle", (0, 0, -102), (-24, 18, -66), 1.6, "ev_violet")
        cone("event", (0, 0, -136), (0, 0, -156), 2.2, "us_rouille", n=7, r2=1.4)
        bloc("feu", (0, 0, -157), (3, 3, 3), "us_rouge")


def pagode():
    """pagode de bois retournée : cinq toits, lanternes, balcons"""
    with Piece("pagode", (0, 0, 0)):
        z = 6.0
        prisme("socle", -8, 8, 30, 34, "ci_roche", 4)
        for i in range(6):
            w, h = 36 - i * 4.4, 30 - i * 1.4
            bloc("mur", (0, 0, z - h / 2), (w, w, h), "la_mur" if i % 2 else "la_bois")
            for s in (-1, 1):
                for k in range(3):
                    for ax in (0, 1):
                        u = (k - 1) * w * 0.3
                        c = (u, s * (w / 2 + 0.2), z - h * 0.5) if ax == 0 else (s * (w / 2 + 0.2), u, z - h * 0.5)
                        bloc("fenetre", c, (w * 0.18, 0.6, h * 0.42) if ax == 0 else (0.6, w * 0.18, h * 0.42), "la_lueur_b")
            z -= h
            prisme("toit", z - 3.5, z + 6, (w + 19) * 0.7071, (w - 2) * 0.7071, "la_toit", 4)
            prisme("rive", z - 4.6, z - 3.5, (w + 20) * 0.7071, (w + 20) * 0.7071, "la_bois", 4)
            e = (w + 19) / 2
            for sx in (-1, 1):
                for sy in (-1, 1):
                    cone("corne", (sx * e, sy * e, z - 2), (sx * (e + 4.5), sy * (e + 4.5), z - 10), 1.2, "la_bois", n=4)
                    boule("lanterne", (sx * (e - 0.5), sy * (e - 0.5), z - 8.5), 1.9, "la_lueur", bruit=0, sz=1.25)
        tube("fleche", (0, 0, z), (0, 0, z - 34), 0.9, "la_bois")
        for k in range(6):
            prisme("disque", z - 9 - k * 4, z - 7.8 - k * 4, 3.6 - k * 0.4, 3.6 - k * 0.4, "la_lueur_b", 8)


def cerisier():
    """cerisier géant retourné, nuages de fleurs"""
    with Piece("cerisier", (0, 0, 0)):
        prisme("tronc", -90, 6, 4.4, 7.5, "fo_tronc", 7, 0.6, 0.0)
        racines(6.5, 7, 15)
        for k in range(11):
            t = k * 2.4
            z = -70 - k * 9
            d = 25 - k * 0.8
            e = (math.cos(t) * d, math.sin(t) * d, z - 24)
            m = (math.cos(t + 0.4) * d * 0.5, math.sin(t + 0.4) * d * 0.5, z - 6)
            cone("branche", (0, 0, z), m, 2.4, "fo_tronc", n=5, r2=1.6)
            cone("branche", m, e, 1.6, "fo_tronc", n=5, r2=0.7)
            boule("fleurs", (e[0], e[1], e[2] - 2), R.uniform(9, 13.5), "la_rose" if k % 3 else "la_rose_b", sz=0.62)
            if k % 2:
                boule("lanterne", (e[0], e[1], e[2] - 12), 1.5, "la_lueur", bruit=0, sz=1.3)
        cone("tronc", (0, 0, -90), (3, 2, -176), 4.4, "fo_tronc", n=7, r2=1.6)
        boule("fleurs", (3, 2, -182), 16, "la_rose", sz=0.65)


def guirlande():
    """chapelet de lanternes, bas à -200"""
    with Piece("guirlande", (0, 0, 0)):
        tube("fil", (0, 0, 0), (0, 0, -198), 0.09, "ev_nuit", n=4)
        for k in range(9):
            z = -112 - k * 10.6
            boule("lanterne", (0, 0, z), 1.35, "la_lueur" if k % 2 else "la_lueur_b", bruit=0, sz=1.2)
            for d in (-1.7, 1.7):
                prisme("coiffe", z + d - 0.18, z + d + 0.18, 0.7, 0.7, "la_toit", 8)


def glacon_a():
    """pan de glacier : longues lames de glace, congère au plafond"""
    with Piece("glacon_a", (0, 0, 0)):
        prisme("congere", -10, 8, 24, 34, "fr_neige", 9)
        for k in range(11):
            t = k * 2.4
            d = 0 if k == 0 else 7 + k * 1.5
            L = 178 if k == 0 else R.uniform(55, 140)
            x, y = math.cos(t) * d, math.sin(t) * d
            r = 10.5 if k == 0 else R.uniform(4.2, 7.5)
            cone("glace", (x, y, -6), (x * 1.05, y * 1.05, -L * 0.55), r, ("fr_glace", "fr_fond", "fr_glace")[k % 3], n=6, r2=r * 0.55)
            cone("glace", (x * 1.05, y * 1.05, -L * 0.55), (x, y, -L), r * 0.55, "fr_glace" if k % 2 else "fr_neige", n=6)


def glacon_b():
    """banquise brisée en étages, crevasses lumineuses"""
    with Piece("glacon_b", (0, 0, 0)):
        z = 8
        for k, (r, h) in enumerate(((31, 34), (24, 38), (17, 40), (10, 34))):
            prisme("glace", z - h, z, r * 0.86, r, "fr_glace" if k % 2 else "fr_fond", 7, k * 0.5 + 0.25, k * 0.5)
            prisme("neige", z - 2.5, z + 2.5, r + 1.4, r + 2.2, "fr_neige", 7, k * 0.5, k * 0.5)
            prisme("lueur", z - h - 0.5, z - h + 1.2, r * 0.9, r * 0.9, "fr_lueur", 7, k * 0.5 + 0.25, k * 0.5 + 0.25)
            z -= h
        cone("glace", (0, 0, z), (2, 0, z - 32), 8, "fr_glace", n=6)


def station_froid():
    """base polaire sur pylône, dômes et parabole"""
    with Piece("station_froid", (0, 0, 0)):
        for x in (-7, 7):
            for y in (-7, 7):
                tube("pylone", (x * 1.5, y * 1.5, 6), (x * 0.7, y * 0.7, -92), 1.1, "ev_acier", n=5)
        for k in range(5):
            z = -10 - k * 17
            w = 9.6 - k * 1.0
            for a, b in (((-w, -w), (w, -w)), ((w, -w), (w, w)), ((w, w), (-w, w)), ((-w, w), (-w, -w))):
                tube("croix", (a[0], a[1], z), (b[0], b[1], z - 12), 0.5, "ev_clair", n=4)
        prisme("module", -108, -92, 17, 17, "fr_neige", 8)
        prisme("bande", -102, -99, 17.3, 17.3, "po_corail", 8)
        prisme("vitres", -97.5, -95, 17.2, 17.2, "fr_lueur", 8)
        boule("dome", (0, 0, -110), 11, "ev_clair", sub=2, bruit=0)
        for x, y in ((-26, 0), (26, 6)):
            tube("tunnel", (x * 0.5, y * 0.5, -100), (x, y, -100), 2.6, "ev_acier", n=8)
            boule("dome", (x, y, -100), 8, "fr_neige", sub=2, bruit=0)
            prisme("vitres", -101, -99, 8.2, 8.2, "fr_lueur", 12, cx=x, cy=y)
        cone("parabole", (6, 0, -121), (9, -7, -130), 1.2, "ev_clair", n=10, r2=7)
        bloc("feu", (0, 0, -124), (2, 2, 3), "us_rouge")


def stalactite():
    """glaçon fin, bas à -200"""
    with Piece("stalactite", (0, 0, 0)):
        cone("glace", (0, 0, 0), (0, 0, -140), 2.2, "fr_fond", n=6, r2=1.3)
        cone("glace", (0, 0, -140), (0, 0, -200), 1.3, "fr_glace", n=6)
        cone("glace", (1.4, 0.6, 0), (1.5, 0.6, -176), 1.1, "fr_neige", n=5)


def asteroide():
    """rocher flottant qui porte un morceau de ville (origine au centre)"""
    with Piece("asteroide", (0, 0, 0)):
        lp_boule("roche", (0, 0, 0), 26, "ci_roche", sx=1.25, sz=0.7, sub=2, bruit=0.16, graine=3)
        for k in range(5):
            t = k * 1.35
            boule("roche", (math.cos(t) * 24, math.sin(t) * 19, R.uniform(-6, 6)), R.uniform(7, 11), "ci_roche_f")
        for x, y, w, h in ((-8, 2, 13, 46), (8, -6, 10, 32), (6, 10, 11, 58), (-16, -9, 8, 22)):
            bloc("tour", (x, y, -12 - h / 2), (w, w, h), "ev_facade_a" if h > 40 else "ev_facade_b")
            bloc("rive", (x, y, -12 - h), (w + 1.4, w + 1.4, 1.6), "ev_neon_v" if x < 0 else "ev_cyan")
        for k in range(4):                 # chaînes brisées vers le haut
            t = k * 1.6 + 0.4
            tube("chaine", (math.cos(t) * 13, math.sin(t) * 11, 14), (math.cos(t) * 17, math.sin(t) * 15, 44 - k * 6), 0.8, "ev_acier", n=5)
        _pointe((18, 6, 10), (24, 8, 32), 3.2, "cr_c")
        _pointe((-18, -4, 10), (-22, -6, 26), 2.6, "cr_b")


def station_orbite():
    """station en anneau (origine au centre)"""
    with Piece("station_orbite", (0, 0, 0)):
        n = 16
        for k in range(n):
            t, u = k * math.tau / n, (k + 1) * math.tau / n
            a, b = (math.cos(t) * 36, math.sin(t) * 36, 0), (math.cos(u) * 36, math.sin(u) * 36, 0)
            tube("anneau", a, b, 4.2, "ev_clair" if k % 4 else "ev_violet", n=8)
            m = (t + u) / 2
            bloc("vitre", (math.cos(m) * 40.0, math.sin(m) * 40.0, 0), (0.7, 7, 2.2), "ev_cyan", rot=(0, 0, m))
        for k in range(4):
            t = k * math.pi / 2
            tube("rayon", (math.cos(t) * 8, math.sin(t) * 8, 0), (math.cos(t) * 33, math.sin(t) * 33, 0), 1.6, "ev_acier")
        prisme("moyeu", -22, 22, 8, 8, "ev_acier_f", 10)
        for z in (-14, 0, 14):
            prisme("bague", z - 1, z + 1, 8.6, 8.6, "ev_neon_v", 10)
        boule("dome", (0, 0, -24), 8, "ev_lune", sub=2, bruit=0)
        cone("antenne", (0, 0, 22), (0, 0, 46), 1.0, "ev_clair")


def satellite():
    """satellite à grands panneaux (origine au centre)"""
    with Piece("satellite", (0, 0, 0)):
        prisme("corps", -9, 9, 5.5, 5.5, "ev_clair", 8)
        prisme("bague", -2, 2, 5.9, 5.9, "ev_mauve", 8)
        for s in (-1, 1):
            tube("bras", (s * 5, 0, 0), (s * 34, 0, 0), 0.5, "ev_acier")
            for k in range(3):
                bloc("panneau", (s * (12.5 + k * 9), 0, 0), (8, 0.5, 15), "ci_panneau")
                for j in (-1, 0, 1):
                    bloc("trame", (s * (12.5 + k * 9), 0, j * 4.8), (8.1, 0.7, 0.3), "ev_ciel")
        cone("parabole", (0, -5, -4), (0, -12, -9), 1.0, "ev_clair", n=12, r2=7)
        tube("cornet", (0, -8, -6), (0, -16, -12), 0.4, "ev_mauve")


# ---------------------------------------------------------------- portiques des biomes (origine : la route, au milieu ; ouverture 20 m)

def arche_racines():
    with Piece("arche_racines", (0, 0, 0)):
        for s in (-1, 1):
            p = [(s * 11.5, 0, -3), (s * 11.0, 0.8, 4), (s * 9.6, -0.5, 9), (s * 5.5, 0.6, 12.6), (0, 0, 13.6)]
            for k in range(4):
                tube("racine", p[k], p[k + 1], 1.25 - 0.12 * k, "fo_tronc", n=7)
                q = [(a[0] * 1.03, a[1] + 1.4 * (-1) ** k, a[2] + 0.6) for a in (p[k], p[k + 1])]
                tube("racine", q[0], q[1], 0.5, "fo_mousse", n=5)
            cone("racine", p[2], (s * 14, 2, 17), 0.7, "fo_tronc", n=5)
        for k in range(8):
            x = -8.4 + k * 2.4
            L = 1.6 + 1.5 * ((k * 7) % 3)
            z = 13.4 - abs(x) * 0.42
            tube("liane", (x, 0, z), (x, 0, z - L), 0.08, "fo_mousse", n=4)
            boule("bulbe", (x, 0, z - L - 0.4), 0.42, "fo_lueur", bruit=0, sz=1.4)
        for k in range(5):
            boule("feuillage", (-9 + k * 4.5, 0.4, 14.2 - abs(k - 2) * 1.1), 2.3, ("fo_a", "fo_c", "fo_b")[k % 3])


def arche_cristal():
    with Piece("arche_cristal", (0, 0, 0)):
        for s in (-1, 1):
            _pointe((s * 12.5, 0, -4), (s * 5.5, 0.5, 16.5), 1.6, "cr_c")
            _pointe((s * 13.5, 1.6, -4), (s * 10.5, 2.4, 12), 1.2, "cr_b")
            _pointe((s * 13.2, -1.6, -4), (s * 9.8, -2.6, 9), 1.0, "cr_a")
            _pointe((s * 14.5, 0, -2), (s * 18.5, 0.4, 13), 1.3, "cr_d")
        _pointe((-6, 1.2, 19), (0.5, 0.2, 11.6), 1.3, "cr_a")
        _pointe((6.5, 0.4, 20), (1.5, 0, 12.2), 1.1, "cr_b")


def arche_port():
    """deux piles de conteneurs et un troisième en travers"""
    with Piece("arche_port", (0, 0, 0)):
        for s in (-1, 1):
            for z, m in ((0.4, "ev_bleu" if s < 0 else "ev_violet"), (4.8, "po_corail" if s > 0 else "ev_ciel"), (9.2, "ev_lilas" if s < 0 else "ev_bleu")):
                bloc("conteneur", (s * 12.3, 0, z), (4.0, 9.0, 4.2), m)
                for k in range(4):
                    bloc("nervure", (s * 10.25, -3.3 + k * 2.2, z), (0.16, 0.5, 3.6), "ev_nuit")
        bloc("conteneur", (0, 0, 13.6), (22, 4.6, 4.2), "ev_ciel")
        for k in range(9):
            bloc("nervure", (-8.8 + k * 2.2, -2.36, 13.6), (0.5, 0.16, 3.6), "ev_nuit")
        bloc("filet", (0, -2.4, 11.4), (20, 0.2, 0.25), "ev_cyan")
        for x in (-7, 0, 7):
            bloc("projecteur", (x, -2.6, 11.2), (1.4, 0.7, 0.7), "ev_lune")


def arche_usine():
    """grand anneau de tuyaux et roue dentée"""
    with Piece("arche_usine", (0, 0, 0)):
        n = 18
        for k in range(n):
            t, u = k * math.tau / n, (k + 1) * math.tau / n
            a, b = (math.cos(t) * 12.6, 0, 3.2 + math.sin(t) * 12.6), (math.cos(u) * 12.6, 0, 3.2 + math.sin(u) * 12.6)
            tube("tuyau", a, b, 0.95, "us_rouille" if k % 3 else "us_fer_c", n=7)
            m = (t + u) / 2
            bloc("dent", (math.cos(m) * 14.2, 0, 3.2 + math.sin(m) * 14.2), (2.2, 1.6, 2.0), "us_fer", rot=(0, -m, 0))
            if k % 2 == 0 and math.sin(m) > -0.1:
                bloc("lampe", (math.cos(m) * 11.5, -0.6, 3.2 + math.sin(m) * 11.5), (0.4, 0.4, 1.7), "us_ambre", rot=(0, -m, 0))
        for s in (-1, 1):
            bloc("gyro", (s * 9.0, -0.8, 11.5), (0.9, 0.9, 0.9), "us_rouge")


def torii():
    with Piece("torii", (0, 0, 0)):
        for s in (-1, 1):
            cone("pilier", (s * 11.2, 0, -3), (s * 10.2, 0, 12.5), 0.95, "la_bois", n=10, r2=0.8)
            prisme("base", -3, 0.6, 1.4, 1.3, "la_toit", 10, cx=s * 11.1)
            cone("linteau", (0, 0, 13.6), (s * 15.4, 0, 14.8), 1.0, "la_bois", n=4, r2=1.05)
            cone("faite", (0, 0, 14.5), (s * 16.4, 0, 15.9), 0.75, "la_toit", n=4, r2=0.85)
            boule("lanterne", (s * 8.3, 0, 8.6), 0.95, "la_lueur", bruit=0, sz=1.25)
            tube("fil", (s * 8.3, 0, 9.6), (s * 8.3, 0, 10.6), 0.07, "la_toit", n=4)
        bloc("traverse", (0, 0, 10.9), (23.5, 0.9, 1.0), "la_bois")
        bloc("cartouche", (0, -0.5, 12.3), (2.0, 0.5, 2.4), "la_toit")
        bloc("plaque", (0, -0.8, 12.3), (1.4, 0.15, 1.8), "la_lueur_b")


def arche_glace():
    with Piece("arche_glace", (0, 0, 0)):
        n = 9
        for k in range(n):
            t, u = math.pi * k / n, math.pi * (k + 1) / n
            a, b = (math.cos(t) * 12.2, 0, -1 + math.sin(t) * 14), (math.cos(u) * 12.2, 0, -1 + math.sin(u) * 14)
            cone("glace", a, b, 1.7 + 0.5 * (k % 2), "fr_glace" if k % 2 else "fr_fond", n=6, r2=1.7 + 0.5 * ((k + 1) % 2))
            m = (t + u) / 2
            boule("neige", (math.cos(m) * 13.6, 0, -1 + math.sin(m) * 15.6), 1.8, "fr_neige", sz=0.7)
            if 0.5 < m < 2.7:
                x = math.cos(m) * 10.8
                z = -1 + math.sin(m) * 12.4
                cone("glacon", (x, 0, z), (x, 0, z - 2.2 - (k % 3)), 0.4, "fr_lueur" if k % 3 == 0 else "fr_neige", n=5)
        for s in (-1, 1):
            boule("congere", (s * 12.6, 0, -1.5), 3.2, "fr_neige", sz=0.7)


def arche_ciel():
    """anneau brisé en suspension : segments et étoiles"""
    with Piece("arche_ciel", (0, 0, 0)):
        n = 14
        for k in range(n):
            m = (k + 0.5) * math.tau / n
            d = 13.0 + (k % 3) * 0.5
            bloc("segment", (math.cos(m) * d, 0, 3.5 + math.sin(m) * d), (1.3, 1.7, 4.4), "ev_clair" if k % 3 else "ev_violet", rot=(0, -m, 0))
            bloc("fil", (math.cos(m) * (d - 0.85), 0, 3.5 + math.sin(m) * (d - 0.85)), (0.25, 0.5, 3.8), "ev_cyan" if k % 2 else "ev_mauve", rot=(0, -m, 0))


# ---------------------------------------------------------------- petits décors posés au bord de la route (origine : le parapet ; vers -Y : la route)

def bord_foret():
    with Piece("bord_foret", (0, 0, 0)):
        boule("mousse", (0, 0.6, -0.2), 1.2, "fo_mousse", sz=0.6)
        for x, y, h, r in ((0, 0.4, 2.4, 1.0), (1.3, 0.8, 1.5, 0.65), (-1.2, 0.9, 1.1, 0.5)):
            tube("pied", (x, y, -0.3), (x, y, h), r * 0.2, "fo_pied", n=6)
            prisme("lamelles", h - 0.12, h + 0.05, r * 0.4, r * 0.95, "fo_lueur", 9, cx=x, cy=y)
            cone("chapeau", (x, y, h), (x, y, h + r * 0.75), r, "fo_c", n=9, r2=r * 0.3)
        for k in range(5):
            t = k * 1.3
            cone("fougere", (0.6 - k * 0.3, 0.9, 0), (0.6 - k * 0.3 + math.cos(t) * 1.3, 0.9 + math.sin(t) * 0.8, 1.5), 0.22, "fo_a", n=4)


def bord_cristal():
    with Piece("bord_cristal", (0, 0, 0)):
        for k in range(6):
            t = k * 1.31
            L = (3.6, 2.0, 2.6, 1.5, 2.2, 1.7)[k]
            d = 0.0 if k == 0 else 0.45
            _pointe((math.cos(t) * d, 0.6 + math.sin(t) * d, -0.4), (math.cos(t) * d * (1 + L * 0.55), 0.6 + math.sin(t) * d * (1 + L * 0.55), L), 0.42 if k == 0 else 0.28, ("cr_a", "cr_b", "cr_c", "cr_d", "cr_b", "cr_c")[k])


def bord_port():
    """bollard, bouée et lampe de quai"""
    with Piece("bord_port", (0, 0, 0)):
        prisme("bitte", -0.3, 0.9, 0.42, 0.34, "ev_nuit", 8, cy=0.5)
        prisme("bitte", 0.9, 1.2, 0.62, 0.62, "ev_acier", 8, cy=0.5)
        tube("mat", (1.5, 0.6, -0.3), (1.5, 0.6, 3.6), 0.09, "ev_acier")
        boule("lampe", (1.5, 0.6, 3.8), 0.36, "ev_lune", bruit=0)
        n = 10
        for k in range(n):
            t, u = k * math.tau / n, (k + 1) * math.tau / n
            tube("bouee", (1.5 + math.cos(t) * 0.55, 0.42, 1.7 + math.sin(t) * 0.55), (1.5 + math.cos(u) * 0.55, 0.42, 1.7 + math.sin(u) * 0.55), 0.15, "po_corail" if k % 5 < 3 else "ev_clair", n=5)


def bord_usine():
    with Piece("bord_usine", (0, 0, 0)):
        for k in range(3):
            y = 0.5 + k * 0.45
            tube("tuyau", (-2.6, y, 0.4 + k * 0.25), (2.6, y, 0.4 + k * 0.25), 0.2, ("us_rouille", "us_fer_c", "ev_violet")[k], n=7)
        tube("vanne", (0.8, 0.5, 0.4), (0.8, 0.5, 1.3), 0.12, "us_fer_c")
        anneau_v = 8
        for k in range(anneau_v):
            t, u = k * math.tau / anneau_v, (k + 1) * math.tau / anneau_v
            tube("volant", (0.8 + math.cos(t) * 0.45, 0.5 + math.sin(t) * 0.45, 1.3), (0.8 + math.cos(u) * 0.45, 0.5 + math.sin(u) * 0.45, 1.3), 0.07, "us_rouge", n=4)
        tube("mat", (-1.4, 0.9, 0), (-1.4, 0.9, 2.6), 0.12, "us_fer")
        bloc("gyro", (-1.4, 0.9, 2.8), (0.5, 0.5, 0.5), "us_ambre")


def bord_lanterne():
    """lanterne de pierre et petit prunier"""
    with Piece("bord_lanterne", (0, 0, 0)):
        prisme("base", -0.3, 0.3, 0.62, 0.55, "ci_roche", 6, cy=0.6)
        prisme("fut", 0.3, 1.5, 0.24, 0.26, "ci_roche", 6, cy=0.6)
        prisme("table", 1.5, 1.75, 0.52, 0.4, "ci_roche", 6, cy=0.6)
        prisme("feu", 1.75, 2.35, 0.36, 0.36, "la_lueur_b", 6, cy=0.6)
        cone("toit", (0, 0.6, 2.35), (0, 0.6, 3.05), 0.85, "la_toit", n=6)
        tube("tronc", (1.7, 0.9, -0.3), (1.9, 0.9, 1.7), 0.16, "fo_tronc")
        boule("fleurs", (1.9, 0.9, 2.3), 0.95, "la_rose", sz=0.75)
        boule("fleurs", (2.6, 0.9, 1.9), 0.55, "la_rose_b", sz=0.75)


def bord_glace():
    with Piece("bord_glace", (0, 0, 0)):
        boule("congere", (0, 0.8, -0.1), 1.5, "fr_neige", sz=0.55)
        for x, h, r in ((-0.6, 2.6, 0.42), (0.5, 3.4, 0.5), (1.4, 1.6, 0.34)):
            cone("glace", (x, 0.8, 0), (x * 1.25, 0.9, h), r, "fr_glace" if h > 2 else "fr_fond", n=5)
        boule("lueur", (-1.4, 0.7, 0.75), 0.24, "fr_lueur", bruit=0)


def bord_ciel():
    """balise : une étoile sur son pied"""
    with Piece("bord_ciel", (0, 0, 0)):
        tube("pied", (0, 0.5, -0.3), (0, 0.5, 2.2), 0.08, "ev_acier")
        for a, b in (((0, 0.5, 2.7), (0, 0.5, 3.9)), ((0, 0.5, 2.7), (0, 0.5, 1.5)), ((0, 0.5, 2.7), (1.0, 0.5, 2.7)), ((0, 0.5, 2.7), (-1.0, 0.5, 2.7))):
            cone("branche", a, b, 0.32, "ev_lune", n=4)


OBJETS = [cabine, station, distributeur, tour_a, tour_b, tour_c, tour_d, tour_e, tour_f, aero_auto, aero_camion, aero_moto, aero_bus, wagon,
          arche, lampadaire, virage, yatai, koi,
          arbre_a, arbre_monde, arbre_b, champignon, liane, cristaux_a, cristaux_b, pointe, cargo, voilier, phare, grue, crochet, usine_a, cheminee, reservoir,
          pagode, cerisier, guirlande, glacon_a, glacon_b, station_froid, stalactite, asteroide, station_orbite, satellite,
          arche_racines, arche_cristal, arche_port, arche_usine, torii, arche_glace, arche_ciel,
          bord_foret, bord_cristal, bord_port, bord_usine, bord_lanterne, bord_glace, bord_ciel]
os.makedirs(OUT, exist_ok=True)
for fn in OBJETS:
    if os.environ.get("SEUL") and fn.__name__ not in os.environ["SEUL"].split(","):
        continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats_lp()
    PARTS.clear()
    PIECES.clear()
    fn()
    objs = list(PIECES.values())
    exporter(objs, os.path.join(OUT, fn.__name__ + ".glb"))
    print("ENVERS", fn.__name__, len(objs), "pièces", sum(len(o.data.polygons) for o in objs), "faces")
    if RENDUS:
        os.makedirs(RENDUS, exist_ok=True)
        mn, mx = boite_englobante(objs)
        studio(taille=(420, 420), echantillons=6)
        k = 8.0 / max((mx - mn).length, 0.1)     # le studio est fait pour de petits objets
        for o in objs:
            o.scale = (k, k, k)
            o.location *= k
        bpy.context.view_layer.update()
        mn, mx = boite_englobante(objs)
        for o in objs:
            o.location.z -= mn.z
        bpy.context.view_layer.update()
        c = (mn + mx) * 0.5
        c.z -= mn.z
        camera(c, 8.0 * 1.75, (mx - mn).z * 0.3, angle_deg=-32.0, focale=50)
        rendre(os.path.join(RENDUS, fn.__name__ + ".png"))
