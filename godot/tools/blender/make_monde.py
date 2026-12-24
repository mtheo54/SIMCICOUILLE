# Kit low poly du MONDE DU DESSUS (médiéval-fantastique), designs originaux, dans Blender, sans interface :
#   blender -b --factory-startup --python make_monde.py -- <dossier .glb> [<dossier des rendus>]
#
# Même style que le bestiaire (lowpoly_base.py) : facettes plates, couleurs franches, formes un peu de guingois
# (dessin animé). Chaque objet est un .glb dont l'origine est au centre de sa base (posé au sol en z = 0),
# façade vers −Y (Godot +Z). Le moulin a ses pales dans une pièce à part (« pales ») pour tourner en jeu.

import bpy, bmesh, sys, os, math, random
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from lowpoly_base import *
from lowpoly_base import _fin
from mathutils import Vector

ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = ARGS[0]
RENDUS = ARGS[1] if len(ARGS) > 1 else ""

MONDE = {
    "m_pierre": (0.5, 0.48, 0.46), "m_pierre_f": (0.34, 0.33, 0.35), "m_pierre_c": (0.64, 0.6, 0.53),
    "m_enduit": (0.9, 0.82, 0.66), "m_enduit_r": (0.9, 0.68, 0.56), "m_enduit_b": (0.7, 0.78, 0.86),
    "m_bois": (0.36, 0.22, 0.12), "m_bois_c": (0.62, 0.42, 0.24), "m_tuile": (0.78, 0.3, 0.18), "m_ardoise": (0.26, 0.32, 0.45),
    "m_chaume": (0.85, 0.68, 0.32), "m_vitre": (0.2, 0.3, 0.45), "m_volet_v": (0.25, 0.55, 0.35), "m_volet_b": (0.25, 0.42, 0.75),
    "m_volet_r": (0.7, 0.2, 0.2), "m_tissu_r": (0.85, 0.18, 0.15), "m_tissu_j": (1.0, 0.82, 0.25), "m_tissu_b": (0.2, 0.42, 0.85),
    "m_tissu_bl": (0.96, 0.94, 0.88), "m_feuille": (0.3, 0.62, 0.2), "m_feuille_c": (0.48, 0.75, 0.25), "m_feuille_f": (0.15, 0.4, 0.18),
    "m_feuille_o": (0.95, 0.52, 0.15), "m_sapin": (0.1, 0.36, 0.24), "m_tronc": (0.4, 0.27, 0.16), "m_tronc_g": (0.5, 0.46, 0.42),
    "m_neige": (0.95, 0.97, 1.0), "m_roche": (0.5, 0.5, 0.52), "m_roche_s": (0.85, 0.62, 0.38), "m_herbe": (0.35, 0.7, 0.25),
    "m_cactus": (0.3, 0.6, 0.3), "m_sable": (0.93, 0.8, 0.52), "m_pied_c": (0.95, 0.9, 0.8), "m_metal": (0.35, 0.36, 0.4),
    "m_noir": (0.03, 0.03, 0.04), "m_os": (0.86, 0.82, 0.7), "m_glace": (0.6, 0.82, 0.96), "m_or": (1.0, 0.75, 0.2), "m_eau": (0.3, 0.6, 0.9),
}
LUEURS_M = {"m_cristal": (0.55, 0.4, 1.0), "m_cristal_b": (0.35, 0.9, 1.0), "m_champi_v": (0.7, 0.3, 1.0), "m_champi_t": (0.2, 0.95, 0.85),
    "m_lanterne": (1.0, 0.8, 0.4), "m_vitrail": (0.9, 0.5, 0.95)}


def mats_monde():
    mats_lp()
    for tab, lueur in ((MONDE, False), (LUEURS_M, True)):
        for k, c in tab.items():
            m = bpy.data.materials.new(k)
            m.use_nodes = True
            b = m.node_tree.nodes.get("Principled BSDF")
            b.inputs["Base Color"].default_value = (*c, 1)
            b.inputs["Roughness"].default_value = 0.8
            if lueur:
                b.inputs["Emission Color"].default_value = (*c, 1)
                b.inputs["Emission Strength"].default_value = 2.5
            M[k] = m


R = random.Random(7)


def toit(nom, c, w, d, h, mat, debord=0.35, penche=0.0):
    """toit à deux pans (faîtage le long de Y), légèrement de guingois"""
    x0, y0, z0 = c
    w2, d2 = w * 0.5 + debord, d * 0.5 + debord
    bm = bmesh.new()
    a = [bm.verts.new((x0 - w2, y0 - d2, z0)), bm.verts.new((x0 + w2, y0 - d2, z0)), bm.verts.new((x0 + penche, y0 - d2, z0 + h))]
    b = [bm.verts.new((x0 - w2, y0 + d2, z0)), bm.verts.new((x0 + w2, y0 + d2, z0)), bm.verts.new((x0 - penche, y0 + d2, z0 + h * 1.04))]
    bm.faces.new((a[0], a[1], a[2]))
    bm.faces.new((b[2], b[1], b[0]))
    bm.faces.new((a[0], a[2], b[2], b[0]))
    bm.faces.new((a[1], b[1], b[2], a[2]))
    bm.faces.new((a[0], b[0], b[1], a[1]))
    return _fin(nom, bm, mat)


def fenetre(c, face, mat_volet, l=0.7, h=0.9):
    """fenêtre sur une façade : face = (nx, ny) normale sortante"""
    x, y, z = c
    nx, ny = face
    ep = 0.12
    if ny:
        lp_bloc("vitre", (x, y + ny * 0.03, z), (l, ep, h), "m_vitre")
        lp_bloc("cadre", (x, y + ny * 0.06, z - h * 0.55), (l * 1.2, ep, 0.12), "m_bois")
        for s in (-1, 1):
            lp_bloc("volet", (x + s * l * 0.78, y + ny * 0.05, z), (l * 0.45, ep * 0.6, h * 1.05), mat_volet, rot=(0, 0, s * ny * 0.25))
    else:
        lp_bloc("vitre", (x + nx * 0.03, y, z), (ep, l, h), "m_vitre")
        lp_bloc("cadre", (x + nx * 0.06, y, z - h * 0.55), (ep, l * 1.2, 0.12), "m_bois")


def porte(c, face, l=1.1, h=2.0, mat="m_bois"):
    x, y, z = c
    if face[1]:
        lp_bloc("porte", (x, y + face[1] * 0.05, z + h * 0.5), (l, 0.18, h), mat)
        lp_bloc("linteau", (x, y + face[1] * 0.1, z + h + 0.1), (l * 1.3, 0.22, 0.2), "m_pierre_f")
    else:
        lp_bloc("porte", (x + face[0] * 0.05, y, z + h * 0.5), (0.18, l, h), mat)


def creneaux(x0, x1, y, z, ep, n, mat="m_pierre", axe="x"):
    """merlons le long d'un mur"""
    for i in range(n):
        t = (i + 0.5) / n
        if axe == "x":
            lp_bloc("merlon", (x0 + (x1 - x0) * t, y, z + 0.45), ((x1 - x0) / n * 0.55, ep, 0.9), mat)
        else:
            lp_bloc("merlon", (y, x0 + (x1 - x0) * t, z + 0.45), (ep, (x1 - x0) / n * 0.55, 0.9), mat)


# ----------------------------------------------------------------------------- bâtiments

def _maison_colombages(w, d, etages, mat_enduit, mat_toit, mat_volet, graine):
    rnd = random.Random(graine)
    h0 = 2.8
    lp_bloc("rdc", (0, 0, h0 * 0.5), (w, d, h0), "m_pierre_c")
    z = h0
    ww, dd = w, d
    for e in range(etages):
        ww, dd = ww + 0.35, dd + 0.35          # encorbellement : chaque étage déborde
        h = 2.5
        lp_bloc("etage", (0, 0, z + h * 0.5), (ww, dd, h), mat_enduit)
        lp_bloc("solive", (0, 0, z + 0.08), (ww + 0.15, dd + 0.15, 0.16), "m_bois")
        # pans de bois sur les façades avant et arrière
        for ny in (-1, 1):
            yy = ny * (dd * 0.5 + 0.03)
            for k in range(4):
                xx = -ww * 0.5 + ww * k / 3.0
                lp_bloc("poteau", (xx, yy, z + h * 0.5), (0.16, 0.08, h), "m_bois")
            for k in range(3):
                xa = -ww * 0.5 + ww * (k + 0.5) / 3.0
                lp_bloc("croix", (xa, yy, z + h * 0.5), (0.13, 0.07, h * 1.05), "m_bois", rot=(0, (0.55 if (k + e) % 2 else -0.55), 0))
            fenetre((rnd.choice([-1, 1]) * ww * 0.17, ny * (dd * 0.5 + 0.04), z + h * 0.55), (0, ny), mat_volet, 0.55, 0.7)
        for nx in (-1, 1):
            lp_bloc("poteau_c", (nx * (ww * 0.5 + 0.03), 0, z + h * 0.5), (0.08, 0.16, h), "m_bois")
            fenetre((nx * (ww * 0.5 + 0.04), 0, z + h * 0.55), (nx, 0), mat_volet, 0.5, 0.65)
        z += h
    toit("toit", (0, 0, z), ww, dd, 2.4 + 0.4 * etages, mat_toit, 0.45, penche=rnd.uniform(-0.25, 0.25))
    lp_bloc("cheminee", (ww * 0.28, dd * 0.15, z + 1.9), (0.6, 0.6, 2.4), "m_pierre_f", rot=(0.05, -0.08, 0))
    porte((-w * 0.2, -d * 0.5, 0), (0, -1))
    fenetre((w * 0.25, -d * 0.5 - 0.02, 1.5), (0, -1), mat_volet, 0.6, 0.7)
    lp_bloc("marche", (-w * 0.2, -d * 0.5 - 0.35, 0.1), (1.4, 0.6, 0.2), "m_pierre_f")


def maison_a():
    with Piece("corps", (0, 0, 0)):
        _maison_colombages(5.5, 5.0, 1, "m_enduit", "m_tuile", "m_volet_v", 1)


def maison_b():
    with Piece("corps", (0, 0, 0)):
        _maison_colombages(5.0, 6.0, 2, "m_enduit_r", "m_ardoise", "m_volet_b", 2)


def maison_c():
    with Piece("corps", (0, 0, 0)):
        _maison_colombages(6.5, 5.0, 1, "m_enduit_b", "m_chaume", "m_volet_r", 3)


def maison_pierre():
    with Piece("corps", (0, 0, 0)):
        lp_bloc("murs", (0, 0, 2.2), (7.0, 5.5, 4.4), "m_pierre", effile=0.97)
        for k in range(7):
            lp_bloc("pierre", (R.uniform(-3.3, 3.3), -2.78, R.uniform(0.4, 4.0)), (R.uniform(0.5, 1.0), 0.1, R.uniform(0.3, 0.5)), "m_pierre_f")
        toit("toit", (0, 0, 4.4), 7.0, 5.5, 2.6, "m_ardoise", 0.4, penche=0.2)
        porte((1.6, -2.75, 0), (0, -1), 1.3, 2.2)
        fenetre((-1.6, -2.78, 2.6), (0, -1), "m_volet_v")
        fenetre((-1.6, 2.78, 2.6), (0, 1), "m_volet_v")
        lp_bloc("cheminee", (-2.6, 1.2, 6.3), (0.8, 0.8, 2.6), "m_pierre_f")
        lp_bloc("auvent", (1.6, -3.1, 2.6), (2.2, 1.0, 0.12), "m_bois_c", rot=(0.35, 0, 0))


def tour():
    """tour de rempart ronde, toit pointu"""
    with Piece("corps", (0, 0, 0)):
        lp_cone("fut", (0, 0, 0), (0, 0, 11), 3.4, "m_pierre", n=10, r2=3.0)
        lp_cone("cordon", (0, 0, 10.6), (0, 0, 11.4), 3.6, "m_pierre_f", n=10, r2=3.6)
        lp_cone("toit", (0, 0, 11.4), (0, 0, 17.5), 4.0, "m_tuile", n=10)
        lp_cone("epi", (0, 0, 17.3), (0, 0, 18.6), 0.12, "m_metal", n=4)
        lp_bloc("drapeau", (0.5, 0, 18.2), (0.9, 0.06, 0.55), "m_tissu_r")
        for k in range(4):
            a = k * math.pi * 0.5 + 0.4
            lp_bloc("meurtriere", (math.cos(a) * 3.25, math.sin(a) * 3.25, 6.0), (0.25, 0.25, 1.2), "m_pierre_f", rot=(0, 0, a))


def rempart():
    """tronçon de muraille de 12 m (le long de X), chemin de ronde, créneaux côté extérieur (−Y)"""
    with Piece("corps", (0, 0, 0)):
        lp_bloc("mur", (0, 0, 3.5), (12.0, 2.6, 7.0), "m_pierre")
        lp_bloc("talus", (0, -0.9, 0.6), (12.0, 1.2, 1.2), "m_pierre_f", effile=0.7)
        creneaux(-6.0, 6.0, -1.1, 7.0, 0.5, 6)
        lp_bloc("parapet", (0, 1.15, 7.3), (12.0, 0.3, 0.6), "m_pierre")
        for k in range(5):
            lp_bloc("pierre", (R.uniform(-5.5, 5.5), -1.32, R.uniform(1.0, 6.0)), (R.uniform(0.6, 1.2), 0.08, R.uniform(0.35, 0.6)), "m_pierre_f")


def porte_ville():
    """porte fortifiée : deux tours carrées, arche, herse, passage le long de Y"""
    with Piece("corps", (0, 0, 0)):
        for s in (-1, 1):
            lp_bloc("tour", (s * 4.2, 0, 6.0), (4.0, 5.0, 12.0), "m_pierre", effile=0.95)
            creneaux(s * 4.2 - 2.0, s * 4.2 + 2.0, -2.5, 12.0, 0.5, 3)
            lp_cone("toit", (s * 4.2, 0, 12.0), (s * 4.2, 0, 16.5), 3.2, "m_ardoise", n=4)
        lp_bloc("linteau", (0, 0, 9.0), (4.6, 5.0, 4.0), "m_pierre")
        creneaux(-2.2, 2.2, -2.5, 11.0, 0.5, 3)
        lp_bloc("herse", (0, -2.3, 6.0), (4.2, 0.15, 1.8), "m_metal")
        for k in range(5):
            lp_bloc("barreau", (-1.8 + k * 0.9, -2.3, 6.4), (0.14, 0.14, 1.6), "m_metal")
        lp_bloc("blason", (0, -2.56, 9.2), (1.4, 0.1, 1.6), "m_tissu_b")
        lp_bloc("blason_or", (0, -2.62, 9.3), (0.5, 0.06, 0.7), "m_or")


def donjon():
    """château : donjon carré, quatre tourelles, bannières"""
    with Piece("corps", (0, 0, 0)):
        lp_bloc("base", (0, 0, 1.5), (16.0, 16.0, 3.0), "m_pierre_f", effile=0.94)
        lp_bloc("donjon", (0, 0, 11.0), (12.0, 12.0, 17.0), "m_pierre_c", effile=0.96)
        for ax in (-1, 1):
            creneaux(-6.0, 6.0, ax * 5.9, 19.5, 0.6, 6)
            creneaux(-6.0, 6.0, ax * 5.9, 19.5, 0.6, 6, axe="y")
        for sx in (-1, 1):
            for sy in (-1, 1):
                x, y = sx * 6.2, sy * 6.2
                lp_cone("tourelle", (x, y, 3.0), (x, y, 23.0), 2.4, "m_pierre", n=8, r2=2.2)
                lp_cone("toit_t", (x, y, 23.0), (x, y, 29.0), 2.9, "m_ardoise", n=8)
                lp_bloc("banniere", (x + sx * 0.5, y - 2.3, 19.0), (1.2, 0.08, 3.2), "m_tissu_b" if sx > 0 else "m_tissu_r")
        lp_cone("toit_c", (0, 0, 19.5), (0, 0, 27.0), 5.0, "m_ardoise", n=4)
        lp_cone("mat", (0, 0, 26.5), (0, 0, 31.0), 0.1, "m_metal", n=4)
        lp_bloc("etendard", (0.9, 0, 30.3), (1.8, 0.06, 1.0), "m_tissu_j")
        porte((0, -6.0, 3.0), (0, -1), 2.6, 4.0)
        lp_bloc("escalier", (0, -9.0, 1.5), (3.2, 3.0, 3.0), "m_pierre_f", rot=(0.0, 0, 0), effile=0.6)
        for z in (8.0, 13.0):
            for x in (-3.0, 3.0):
                fenetre((x, -6.04, z), (0, -1), "m_volet_b", 0.8, 1.4)


def eglise():
    with Piece("corps", (0, 0, 0)):
        lp_bloc("nef", (0, 2.0, 4.0), (8.0, 14.0, 8.0), "m_pierre_c")
        toit("toit", (0, 2.0, 8.0), 8.0, 14.0, 5.0, "m_ardoise", 0.4)
        lp_bloc("clocher", (0, -6.5, 8.0), (5.0, 5.0, 16.0), "m_pierre_c")
        lp_bloc("abat_son", (0, -6.5, 14.0), (5.2, 5.2, 1.6), "m_bois")
        lp_cone("fleche", (0, -6.5, 16.0), (0, -6.5, 26.0), 3.4, "m_ardoise", n=4)
        lp_cone("croix_m", (0, -6.5, 25.8), (0, -6.5, 27.6), 0.08, "m_or", n=4)
        lp_bloc("croix_b", (0, -6.5, 27.0), (0.9, 0.1, 0.12), "m_or")
        lp_cone("rosace", (0, -9.05, 10.5), (0, -9.2, 10.5), 1.3, "m_vitrail", n=8, r2=1.3)
        porte((0, -9.0, 0), (0, -1), 1.8, 3.2)
        for k in range(3):
            for s in (-1, 1):
                lp_bloc("vitrail", (s * 4.03, -1.0 + k * 4.0, 4.5), (0.1, 1.0, 2.6), "m_vitrail")


def puits():
    with Piece("corps", (0, 0, 0)):
        lp_cone("margelle", (0, 0, 0), (0, 0, 1.0), 1.1, "m_pierre", n=8, r2=1.1)
        lp_cone("eau", (0, 0, 0.9), (0, 0, 0.95), 0.9, "m_eau", n=8, r2=0.9)
        for s in (-1, 1):
            lp_bloc("montant", (s * 0.95, 0, 1.8), (0.18, 0.18, 1.8), "m_bois")
        toit("toit", (0, 0, 2.7), 2.0, 1.2, 0.9, "m_tuile", 0.25)
        lp_tube("treuil", (-0.9, 0, 2.3), (0.9, 0, 2.3), 0.1, "m_bois_c")
        lp_cone("seau", (0.2, 0, 1.5), (0.2, 0, 1.85), 0.2, "m_bois_c", n=6, r2=0.24)


def moulin():
    with Piece("corps", (0, 0, 0)):
        lp_cone("tour", (0, 0, 0), (0, 0, 9.0), 3.3, "m_enduit", n=8, r2=2.5)
        lp_cone("toit", (0, 0, 9.0), (0, 0, 12.5), 3.0, "m_chaume", n=8)
        porte((0, -3.1, 0), (0, -1), 1.2, 2.1)
        fenetre((0, -2.75, 5.5), (0, -1), "m_volet_r", 0.6, 0.8)
        lp_tube("axe", (0, -2.0, 9.2), (0, -3.4, 9.2), 0.22, "m_bois")
    with Piece("pales", (0, -3.4, 9.2)):
        for k in range(4):
            a = k * math.pi * 0.5 + 0.3
            dx, dz = math.cos(a), math.sin(a)
            lp_bloc("bras", (dx * 3.6, -3.5, 9.2 + dz * 3.6), (0.22, 0.2, 7.4), "m_bois", rot=(0, -(a - math.pi * 0.5), 0))
            lp_bloc("toile", (dx * 4.2 - dz * 0.55, -3.55, 9.2 + dz * 4.2 + dx * 0.55), (1.1, 0.06, 5.2), "m_tissu_bl", rot=(0, -(a - math.pi * 0.5), 0))
        lp_cone("moyeu", (0, -3.3, 9.2), (0, -3.8, 9.2), 0.45, "m_bois_c", n=6)


def _echoppe(tissu):
    for sx in (-1, 1):
        for sy in (-1, 1):
            lp_bloc("poteau", (sx * 1.4, sy * 0.9, 1.25), (0.14, 0.14, 2.5), "m_bois")
    lp_bloc("comptoir", (0, -0.6, 0.5), (3.0, 0.8, 1.0), "m_bois_c")
    for k in range(5):
        lp_bloc("bande", (-1.6 + k * 0.8, -0.1, 2.6), (0.8, 2.6, 0.1), tissu if k % 2 == 0 else "m_tissu_bl", rot=(0.3, 0, 0))
    for k in range(3):
        lp_boule("marchandise", (-0.8 + k * 0.8, -0.6, 1.15), 0.22, R.choice(["lp_rouge", "lp_jaune", "lp_vert", "lp_orange"]))


def echoppe_r():
    with Piece("corps", (0, 0, 0)):
        _echoppe("m_tissu_r")


def echoppe_b():
    with Piece("corps", (0, 0, 0)):
        _echoppe("m_tissu_b")


def tonneau():
    with Piece("corps", (0, 0, 0)):
        lp_cone("fut", (0, 0, 0), (0, 0, 0.5), 0.36, "m_bois_c", n=8, r2=0.42)
        lp_cone("fut2", (0, 0, 0.5), (0, 0, 1.0), 0.42, "m_bois_c", n=8, r2=0.36)
        for z in (0.15, 0.85):
            lp_cone("cercle", (0, 0, z - 0.04), (0, 0, z + 0.04), 0.42, "m_metal", n=8, r2=0.42)


def caisse():
    with Piece("corps", (0, 0, 0)):
        lp_bloc("caisse", (0, 0, 0.45), (0.9, 0.9, 0.9), "m_bois_c")
        lp_bloc("planche", (0, -0.46, 0.45), (0.95, 0.05, 0.15), "m_bois", rot=(0, 0.75, 0))


def charrette():
    with Piece("corps", (0, 0, 0)):
        lp_bloc("plateau", (0, 0, 1.0), (1.8, 3.0, 0.2), "m_bois_c")
        for s in (-1, 1):
            lp_bloc("ridelle", (s * 0.88, 0, 1.35), (0.1, 3.0, 0.6), "m_bois")
            lp_cone("roue", (s * 1.0, 0.4, 0.7), (s * 1.12, 0.4, 0.7), 0.7, "m_bois", n=8, r2=0.7)
        lp_tube("brancard", (-0.5, -1.5, 0.95), (-0.5, -3.2, 0.7), 0.06, "m_bois")
        lp_tube("brancard2", (0.5, -1.5, 0.95), (0.5, -3.2, 0.7), 0.06, "m_bois")
        for k in range(4):
            lp_boule("foin", (R.uniform(-0.5, 0.5), R.uniform(-1.0, 1.0), 1.4), 0.45, "m_chaume", sz=0.6)


def lanterne():
    with Piece("corps", (0, 0, 0)):
        lp_tube("poteau", (0, 0, 0), (0, 0, 3.2), 0.08, "m_metal", n=5)
        lp_bloc("potence", (0.35, 0, 3.15), (0.8, 0.08, 0.08), "m_metal")
        lp_bloc("lanterne", (0.7, 0, 2.85), (0.3, 0.3, 0.4), "m_lanterne")
        lp_cone("chapeau", (0.7, 0, 3.05), (0.7, 0, 3.3), 0.25, "m_metal", n=4)


def tableau_quetes():
    """panneau d'annonces : deux poteaux, toit de tuiles, avis épinglés de travers, lanterne"""
    with Piece("corps", (0, 0, 0)):
        for s in (-1, 1):
            lp_bloc("poteau", (s * 1.35, 0, 1.35), (0.2, 0.2, 2.7), "m_bois")
            lp_bloc("pied", (s * 1.35, 0, 0.12), (0.4, 0.7, 0.24), "m_pierre")
        lp_bloc("planche", (0, 0, 1.65), (2.55, 0.12, 1.5), "m_bois_c")
        lp_bloc("cadre_b", (0, -0.05, 0.9), (2.7, 0.2, 0.14), "m_bois")
        lp_bloc("cadre_h", (0, -0.05, 2.42), (2.7, 0.2, 0.14), "m_bois")
        toit("toit", (0, 0, 2.62), 3.3, 1.1, 0.6, "m_tuile", 0.2)
        # avis : papiers de tailles et couleurs différentes, sceau de cire
        for x, z, l, h, m in ((-0.85, 1.85, 0.5, 0.66, "m_tissu_bl"), (-0.25, 1.45, 0.55, 0.5, "m_tissu_j"), (0.3, 1.95, 0.45, 0.55, "m_tissu_bl"),
                              (0.9, 1.6, 0.55, 0.75, "m_tissu_bl"), (-0.85, 1.2, 0.42, 0.34, "m_pied_c"), (0.32, 1.25, 0.4, 0.36, "m_tissu_bl")):
            lp_bloc("avis", (x, -0.085, z), (l, 0.03, h), m)
            lp_boule("sceau", (x + 0.02, -0.12, z - h * 0.32), 0.06, "m_tissu_r", sub=1)
        lp_bloc("potence", (1.6, -0.1, 2.35), (0.5, 0.08, 0.08), "m_metal")
        lp_bloc("lanterne", (1.8, -0.1, 2.08), (0.26, 0.26, 0.36), "m_lanterne")


# ----------------------------------------------------------------------------- nature

def _feuillu(r_couronne, h_tronc, mat, graine, boules=4):
    rnd = random.Random(graine)
    lp_cone("tronc", (0, 0, 0), (rnd.uniform(-0.2, 0.2), rnd.uniform(-0.2, 0.2), h_tronc), 0.35, "m_tronc", n=6, r2=0.18)
    lp_tube("branche", (0, 0, h_tronc * 0.6), (r_couronne * 0.5, 0, h_tronc * 0.9), 0.1, "m_tronc", n=4)
    for k in range(boules):
        a = k * 2.4
        rr = r_couronne * (0.45 if k else 0.0)
        lp_boule("feuilles", (math.cos(a) * rr, math.sin(a) * rr, h_tronc + r_couronne * (0.55 if k else 0.85)),
                 r_couronne * rnd.uniform(0.6, 0.85), mat, sz=0.85, sub=1, bruit=0.18, graine=graine + k)


def arbre_rond():
    with Piece("corps", (0, 0, 0)):
        _feuillu(2.2, 2.6, "m_feuille", 11)


def arbre_haut():
    with Piece("corps", (0, 0, 0)):
        _feuillu(1.7, 4.2, "m_feuille_c", 12, 3)


def arbre_automne():
    with Piece("corps", (0, 0, 0)):
        _feuillu(2.0, 3.0, "m_feuille_o", 13)


def arbre_sombre():
    with Piece("corps", (0, 0, 0)):
        _feuillu(2.6, 3.4, "m_feuille_f", 14, 5)


def _sapin(h, neige):
    lp_cone("tronc", (0, 0, 0), (0, 0, h * 0.3), 0.3, "m_tronc", n=5, r2=0.2)
    for k in range(3):
        z0 = h * (0.2 + k * 0.24)
        r = h * (0.32 - k * 0.08)
        lp_cone("etage", (0, 0, z0), (0, 0, z0 + h * 0.42), r, "m_sapin", n=7)
        if neige:
            lp_cone("neige", (0, 0, z0 + h * 0.26), (0, 0, z0 + h * 0.43), r * 0.42, "m_neige", n=7)


def sapin():
    with Piece("corps", (0, 0, 0)):
        _sapin(7.0, False)


def sapin_neige():
    with Piece("corps", (0, 0, 0)):
        _sapin(6.5, True)


def arbre_mort():
    with Piece("corps", (0, 0, 0)):
        lp_cone("tronc", (0, 0, 0), (0.2, 0, 4.0), 0.3, "m_tronc_g", n=5, r2=0.1)
        for k in range(4):
            a = k * 1.7
            z = 1.6 + k * 0.6
            lp_tube("branche", (0.1, 0, z), (math.cos(a) * 1.4, math.sin(a) * 1.4, z + 1.0), 0.07, "m_tronc_g", n=4)


def cactus():
    with Piece("corps", (0, 0, 0)):
        lp_tube("tige", (0, 0, 0), (0, 0, 3.0), 0.35, "m_cactus", n=6)
        lp_boule("haut", (0, 0, 3.0), 0.35, "m_cactus", sub=1)
        for s, z in ((1, 1.3), (-1, 1.8)):
            lp_tube("bras", (0, 0, z), (s * 0.8, 0, z), 0.22, "m_cactus", n=6)
            lp_tube("bras_h", (s * 0.8, 0, z), (s * 0.8, 0, z + 0.9), 0.22, "m_cactus", n=6)
        lp_boule("fleur", (0, 0, 3.35), 0.15, "lp_rose", sub=1)


def palmier():
    with Piece("corps", (0, 0, 0)):
        pts = [V((0, 0, 0)), V((0.4, 0, 2.0)), V((1.1, 0, 3.8)), V((1.4, 0, 5.0))]
        for a, b in zip(pts, pts[1:]):
            lp_tube("tronc", a, b, 0.22, "m_bois_c", n=6)
        for k in range(6):
            a = k * math.pi / 3
            lp_bloc("palme", (1.4 + math.cos(a) * 1.3, math.sin(a) * 1.3, 4.8), (2.6, 0.7, 0.08), "m_feuille_c", rot=(0, 0.35, a))


def buisson():
    with Piece("corps", (0, 0, 0)):
        for k in range(3):
            lp_boule("buisson", (R.uniform(-0.5, 0.5), R.uniform(-0.5, 0.5), 0.45), R.uniform(0.5, 0.75), "m_feuille", sz=0.75, sub=1, bruit=0.15, graine=k)
        for k in range(4):
            lp_boule("baie", (R.uniform(-0.6, 0.6), R.uniform(-0.6, 0.6), R.uniform(0.6, 0.9)), 0.1, "lp_rouge", sub=1)


def _rocher(mat, graine, s=1.0, neige=False):
    lp_boule("rocher", (0, 0, 0.5 * s), 1.1 * s, mat, sx=1.2, sz=0.75, sub=1, bruit=0.32, graine=graine)
    lp_boule("rocher2", (0.9 * s, 0.4 * s, 0.3 * s), 0.6 * s, mat, sub=1, bruit=0.3, graine=graine + 1)
    if neige:
        lp_boule("neige", (0, 0, 1.15 * s), 0.85 * s, "m_neige", sx=1.2, sz=0.35, sub=1, bruit=0.2, graine=graine + 2)


def rocher():
    with Piece("corps", (0, 0, 0)):
        _rocher("m_roche", 21)


def rocher_grand():
    with Piece("corps", (0, 0, 0)):
        _rocher("m_roche", 22, 2.6)


def rocher_desert():
    with Piece("corps", (0, 0, 0)):
        _rocher("m_roche_s", 23, 1.6)


def rocher_neige():
    with Piece("corps", (0, 0, 0)):
        _rocher("m_roche", 24, 1.8, True)


def roseaux():
    with Piece("corps", (0, 0, 0)):
        for k in range(7):
            x, y = R.uniform(-0.5, 0.5), R.uniform(-0.5, 0.5)
            lp_cone("tige", (x, y, 0), (x + R.uniform(-0.2, 0.2), y, R.uniform(1.2, 1.9)), 0.04, "m_feuille_c", n=3)
        for k in range(3):
            x, y = R.uniform(-0.4, 0.4), R.uniform(-0.4, 0.4)
            lp_tube("massette", (x, y, 1.5), (x, y, 1.8), 0.06, "m_bois", n=4)


def fleurs():
    with Piece("corps", (0, 0, 0)):
        for k in range(6):
            x, y = R.uniform(-0.6, 0.6), R.uniform(-0.6, 0.6)
            lp_cone("tige", (x, y, 0), (x, y, 0.45), 0.03, "m_feuille", n=3, r2=0.02)
            lp_boule("fleur", (x, y, 0.48), 0.09, R.choice(["lp_jaune", "lp_rose", "m_tissu_bl", "lp_violet"]), sub=1)


def herbe():
    with Piece("corps", (0, 0, 0)):
        for k in range(6):
            x, y = R.uniform(-0.35, 0.35), R.uniform(-0.35, 0.35)
            lp_cone("brin", (x, y, 0), (x * 1.6, y * 1.6, R.uniform(0.35, 0.6)), 0.06, "m_herbe", n=3)


def champi_geant():
    with Piece("corps", (0, 0, 0)):
        lp_cone("pied", (0, 0, 0), (0.3, 0, 4.0), 0.55, "m_pied_c", n=7, r2=0.4)
        lp_boule("chapeau", (0.3, 0, 4.2), 2.4, "m_champi_v", sz=0.45, sub=1)
        for k in range(6):
            a = k * 1.05
            lp_boule("point", (0.3 + math.cos(a) * 1.4, math.sin(a) * 1.4, 4.85), 0.28, "m_tissu_bl", sz=0.5, sub=1)


def champi_geant_t():
    with Piece("corps", (0, 0, 0)):
        lp_cone("pied", (0, 0, 0), (-0.2, 0.1, 2.6), 0.4, "m_pied_c", n=7, r2=0.3)
        lp_cone("chapeau", (-0.2, 0.1, 2.4), (-0.2, 0.1, 3.8), 1.8, "m_champi_t", n=8)


def cristaux():
    with Piece("corps", (0, 0, 0)):
        for k in range(5):
            a = k * 1.3
            r = 0.0 if k == 0 else 0.7
            h = 3.2 if k == 0 else R.uniform(1.4, 2.3)
            base = V((math.cos(a) * r, math.sin(a) * r, 0))
            tete = base + V((math.cos(a) * r * 0.5, math.sin(a) * r * 0.5, h))
            lp_cone("cristal", base, tete, 0.45 if k == 0 else 0.28, "m_cristal" if k % 2 == 0 else "m_cristal_b", n=5)


def ile_flottante():
    """île flottante : roche en pointe vers le bas, dessus herbeux (Godot y pose arbres et cristaux)"""
    with Piece("corps", (0, 0, 0)):
        lp_cone("dessous", (0, 0, 0), (0.6, -0.3, -11.0), 7.5, "m_roche", n=9)
        lp_cone("dessous2", (2.0, 1.0, -1.0), (3.0, 1.5, -7.0), 3.5, "m_roche_s", n=7)
        lp_cone("dessus", (0, 0, -0.6), (0, 0, 0.4), 7.8, "m_herbe", n=9, r2=7.4)
        for k in range(4):
            a = k * 1.6
            lp_cone("racine", (math.cos(a) * 4.0, math.sin(a) * 4.0, -2.0), (math.cos(a) * 5.0, math.sin(a) * 5.0, -6.5), 0.25, "m_tronc", n=4)
        lp_cone("cristal", (-1.5, 1.5, -10.0), (-1.8, 1.7, -13.0), 0.9, "m_cristal", n=5, r2=0.0)


# ----------------------------------------------------------------------------- flore dense (sous-bois, variétés)

def chene_geant():
    with Piece("corps", (0, 0, 0)):
        lp_cone("tronc", (0, 0, 0), (0.2, 0.1, 4.5), 0.85, "m_tronc", n=7, r2=0.45)
        for k in range(4):
            a = k * 1.57 + 0.4
            lp_cone("racine", (0, 0, 0.6), (math.cos(a) * 1.4, math.sin(a) * 1.4, -0.1), 0.35, "m_tronc", n=5, r2=0.12)
            lp_tube("branche", (0.1, 0, 3.6), (math.cos(a) * 2.6, math.sin(a) * 2.6, 5.6), 0.22, "m_tronc", n=5)
        for k in range(7):
            a = k * 0.9
            rr = 0.0 if k == 0 else 2.6
            lp_boule("feuilles", (math.cos(a) * rr, math.sin(a) * rr, 6.6 + (1.2 if k == 0 else R.uniform(-0.4, 0.6))), R.uniform(2.0, 2.7),
                     "m_feuille", sz=0.8, sub=1, bruit=0.18, graine=40 + k)


def bouleau():
    with Piece("corps", (0, 0, 0)):
        lp_cone("tronc", (0, 0, 0), (0.15, 0, 6.0), 0.2, "m_tissu_bl", n=6, r2=0.1)
        for k in range(6):
            lp_bloc("tache", (0.0, -0.2, 0.6 + k * 0.85), (0.22, 0.06, 0.1), "lp_noir", rot=(0, 0, k * 1.1))
        for k in range(4):
            lp_boule("feuilles", (R.uniform(-0.6, 0.6), R.uniform(-0.6, 0.6), 4.6 + k * 0.55), R.uniform(0.9, 1.3), "m_feuille_c", sz=1.1, sub=1, bruit=0.2, graine=50 + k)


def saule():
    with Piece("corps", (0, 0, 0)):
        lp_cone("tronc", (0, 0, 0), (0.3, 0, 3.4), 0.5, "m_tronc", n=6, r2=0.3)
        lp_boule("dome", (0.3, 0, 4.3), 2.6, "m_feuille_c", sz=0.6, sub=1, bruit=0.12, graine=60)
        for k in range(14):
            a = k * TAU_ / 14
            x, y = 0.3 + math.cos(a) * 2.4, math.sin(a) * 2.4
            lp_cone("rideau", (x, y, 4.2), (x * 1.08, y * 1.08, R.uniform(0.6, 1.6)), 0.45, "m_feuille", n=4, r2=0.12)


def cerisier():
    with Piece("corps", (0, 0, 0)):
        lp_cone("tronc", (0, 0, 0), (-0.3, 0, 2.8), 0.32, "m_tronc", n=6, r2=0.18)
        lp_tube("branche", (-0.2, 0, 2.2), (1.2, 0.3, 3.4), 0.12, "m_tronc", n=4)
        for k in range(5):
            a = k * 1.3
            lp_boule("fleurs", (math.cos(a) * 1.2, math.sin(a) * 1.2, 3.8 + R.uniform(-0.3, 0.5)), R.uniform(1.1, 1.5), "lp_rose", sz=0.8, sub=1, bruit=0.2, graine=70 + k)


def arbre_magique():
    with Piece("corps", (0, 0, 0)):
        pts = [V((0, 0, 0)), V((0.5, 0.2, 1.5)), V((-0.3, 0.1, 3.0)), V((0.4, -0.2, 4.4))]
        for a, b in zip(pts, pts[1:]):
            lp_tube("tronc", a, b, 0.35, "lp_violet", n=6)
        for k in range(5):
            a = k * 1.25
            lp_boule("feuilles", (0.4 + math.cos(a) * 1.5, -0.2 + math.sin(a) * 1.5, 4.8 + R.uniform(-0.4, 0.6)), R.uniform(0.9, 1.3),
                     "m_champi_t" if k % 2 else "m_cristal", sz=0.8, sub=1, bruit=0.2, graine=80 + k)


def fougere():
    """huit frondes qui montent puis retombent, avec leurs folioles de plus en plus petites ; chaque face est double"""
    with Piece("corps", (0, 0, 0)):
        for k in range(8):
            a = k * TAU_ / 8 + R.uniform(-0.25, 0.25)
            l = R.uniform(0.95, 1.25)
            haut = R.uniform(0.55, 0.85)
            d = Vector((math.cos(a), math.sin(a), 0))
            c = Vector((-d.y, d.x, 0))
            bm = bmesh.new()

            def pt(t):
                return d * (l * (0.06 + 0.94 * t)) + Vector((0, 0, 0.1 + haut * math.sin(min(t * 1.15, 1.0) * math.pi * 0.62) * 1.02 - 0.42 * max(t - 0.55, 0) ** 1.3))

            def face(*v):
                bm.faces.new([bm.verts.new(x) for x in v])
                bm.faces.new([bm.verts.new(x) for x in reversed(v)])
            n = 10
            for i in range(n):
                t0, t1 = i / n, (i + 1) / n
                p0, p1 = pt(t0), pt(t1)
                e0, e1 = 0.022 * (1 - t0) + 0.004, 0.022 * (1 - t1) + 0.004
                face(p0 - c * e0, p0 + c * e0, p1 + c * e1, p1 - c * e1)
                if i == 0:
                    continue
                g = 0.3 * math.sin(math.pi * (0.22 + 0.74 * t0)) + 0.03       # longueur des folioles
                av = (p1 - p0).normalized()
                for s in (-1, 1):
                    b = p0 + c * s * e0
                    bout = b + c * s * g + av * g * 0.45 - Vector((0, 0, g * 0.25))
                    m = b.lerp(bout, 0.45)
                    w = av * 0.07
                    if s > 0:
                        face(b, m - w, bout, m + w)
                    else:
                        face(b, m + w, bout, m - w)
            new_obj("fronde", bm, "m_feuille_f" if k % 3 == 0 else "m_feuille", smooth=False)      # sans recalculer les normales : chaque face a son envers


def souche():
    with Piece("corps", (0, 0, 0)):
        lp_cone("souche", (0, 0, 0), (0, 0, 0.7), 0.55, "m_tronc", n=7, r2=0.45)
        lp_cone("coeur", (0, 0, 0.69), (0, 0, 0.72), 0.4, "m_bois_c", n=7, r2=0.4)
        lp_boule("mousse", (0.3, 0.2, 0.5), 0.25, "m_feuille", sz=0.5, sub=1)
        lp_boule("champi", (-0.45, 0.1, 0.25), 0.12, "lp_rouge", sz=0.5, sub=1)


def tronc_couche():
    with Piece("corps", (0, 0, 0)):
        lp_tube("tronc", (-2.0, 0, 0.35), (2.0, 0.2, 0.4), 0.38, "m_tronc", n=7)
        lp_cone("bout", (2.0, 0.2, 0.4), (2.05, 0.2, 0.4), 0.38, "m_bois_c", n=7, r2=0.38)
        for k in range(3):
            lp_boule("mousse", (-1.2 + k * 1.1, 0.05, 0.72), 0.3, "m_feuille", sz=0.45, sub=1, graine=k)
        lp_tube("branche", (0.5, 0.1, 0.6), (0.9, -0.6, 1.2), 0.08, "m_tronc", n=4)


def champignons():
    with Piece("corps", (0, 0, 0)):
        for k in range(5):
            x, y = R.uniform(-0.35, 0.35), R.uniform(-0.35, 0.35)
            h = R.uniform(0.12, 0.3)
            lp_cone("pied", (x, y, 0), (x, y, h), 0.035, "m_pied_c", n=4)
            lp_cone("chapeau", (x, y, h - 0.03), (x, y, h + 0.08), R.uniform(0.07, 0.13), "lp_rouge" if k % 2 == 0 else "lp_orange", n=6)


def pierres():
    with Piece("corps", (0, 0, 0)):
        for k in range(5):
            lp_boule("pierre", (R.uniform(-0.6, 0.6), R.uniform(-0.6, 0.6), 0.05), R.uniform(0.1, 0.25), "m_roche", sz=0.6, sub=1, bruit=0.25, graine=90 + k)


def nenuphar():
    with Piece("corps", (0, 0, 0)):
        for k in range(3):
            x, y = R.uniform(-0.8, 0.8), R.uniform(-0.8, 0.8)
            lp_cone("feuille", (x, y, 0.0), (x, y, 0.03), R.uniform(0.3, 0.5), "m_feuille", n=7, r2=R.uniform(0.3, 0.5))
        lp_cone("fleur", (0.1, 0.1, 0.0), (0.1, 0.1, 0.22), 0.16, "lp_rose", n=5, r2=0.06)


def herbe_haute():
    with Piece("corps", (0, 0, 0)):
        for k in range(9):
            x, y = R.uniform(-0.4, 0.4), R.uniform(-0.4, 0.4)
            lp_cone("brin", (x, y, 0), (x * 1.8, y * 1.8, R.uniform(0.8, 1.4)), 0.05, "m_chaume" if k % 3 == 0 else "m_herbe", n=3)


def buisson_fleuri():
    with Piece("corps", (0, 0, 0)):
        for k in range(3):
            lp_boule("buisson", (R.uniform(-0.4, 0.4), R.uniform(-0.4, 0.4), 0.5), R.uniform(0.55, 0.75), "m_feuille_f", sz=0.8, sub=1, bruit=0.15, graine=100 + k)
        for k in range(8):
            lp_boule("fleur", (R.uniform(-0.7, 0.7), R.uniform(-0.7, 0.7), R.uniform(0.5, 1.05)), 0.11, R.choice(["lp_jaune", "m_tissu_bl", "lp_violet"]), sub=1)


# ----------------------------------------------------------------------------- sanctuaires oubliés

def autel():
    """dalle ronde à trois marches, socle fendu et coupe où apparaît le parchemin"""
    with Piece("corps", (0, 0, 0)):
        for k in range(3):
            lp_cone("marche", (0, 0, k * 0.28), (0, 0, k * 0.28 + 0.28), 3.0 - k * 0.6, "m_pierre" if k % 2 else "m_pierre_f", n=10, r2=2.95 - k * 0.6)
        lp_bloc("socle", (0, 0, 1.3), (0.95, 0.95, 1.0), "m_pierre", effile=0.8)
        lp_cone("coupe", (0, 0, 1.8), (0, 0, 2.05), 0.38, "m_or", n=8, r2=0.6)
        for k in range(5):
            a = k * TAU_ / 5
            lp_bloc("rune", (math.cos(a) * 1.55, math.sin(a) * 1.55, 0.86), (0.36, 0.12, 0.05), "m_cristal_b", rot=(0, 0, a))
        lp_boule("mousse", (1.4, 1.2, 0.5), 0.5, "m_feuille_f", sz=0.35, sub=1, bruit=0.2, graine=2)


def pilier_ruine():
    with Piece("corps", (0, 0, 0)):
        lp_bloc("base", (0, 0, 0.25), (1.3, 1.3, 0.5), "m_pierre_f")
        lp_cone("fut", (0, 0, 0.5), (0.1, 0, 3.6), 0.48, "m_pierre", n=8, r2=0.4)
        lp_cone("casse", (0.1, 0, 3.6), (0.3, 0.1, 4.3), 0.4, "m_pierre_c", n=6, r2=0.12)
        for k in range(3):
            lp_bloc("debris", (1.0 + k * 0.35, R.uniform(-0.8, 0.8), 0.18), (0.5, 0.4, 0.36), "m_pierre", rot=(0, 0.3, k))
        lp_boule("lierre", (-0.3, -0.3, 2.0), 0.4, "m_feuille", sx=0.7, sy=0.5, sz=1.5, sub=1, bruit=0.25, graine=8)


def arche_ruine():
    with Piece("corps", (0, 0, 0)):
        for s in (-1, 1):
            lp_bloc("pied", (s * 2.1, 0, 0.3), (1.3, 1.2, 0.6), "m_pierre_f")
            for k in range(4):
                lp_bloc("assise", (s * (2.1 + R.uniform(-0.05, 0.05)), 0, 1.05 + k * 0.9), (0.95, 0.9, 0.86), "m_pierre" if k % 2 else "m_pierre_c", rot=(0, 0, R.uniform(-0.06, 0.06)))
        for k in range(5):
            a = math.pi * (k + 0.5) / 7
            lp_bloc("claveau", (math.cos(a) * 2.1, 0, 4.4 + math.sin(a) * 1.7), (0.95, 0.9, 0.9), "m_pierre", rot=(0, -a, 0))
        lp_bloc("tombe", (-0.9, -1.2, 0.35), (1.0, 0.9, 0.8), "m_pierre", rot=(0.4, 0.2, 0.5))
        lp_boule("lierre", (2.2, -0.3, 3.2), 0.6, "m_feuille", sx=0.8, sy=0.5, sz=1.6, sub=1, bruit=0.25, graine=9)


def _torii(poteau, linteau, corde):
    with Piece("corps", (0, 0, 0)):
        for s in (-1, 1):
            lp_cone("socle", (s * 2.3, 0, 0), (s * 2.3, 0, 0.5), 0.55, "m_pierre_f", n=8, r2=0.48)
            lp_cone("poteau", (s * 2.3, 0, 0.4), (s * 2.12, 0, 5.4), 0.32, poteau, n=8, r2=0.27)
        lp_bloc("nuki", (0, 0, 4.2), (5.6, 0.28, 0.42), poteau)
        lp_bloc("plaque", (0, -0.05, 4.8), (0.7, 0.2, 0.75), linteau)
        lp_bloc("shimaki", (0, 0, 5.5), (6.2, 0.5, 0.36), poteau)
        for s in (-1, 1):
            lp_bloc("kasagi", (s * 1.85, 0, 5.92), (3.9, 0.72, 0.36), linteau, rot=(0, s * -0.11, 0))
        for k in range(7):
            x = -1.8 + k * 0.6
            z = 3.85 - math.cos(x * 0.75) * 0.35
            lp_boule("corde", (x, -0.2, z), 0.2, corde, sx=1.8, sub=1)
            if k % 2:
                lp_bloc("papier", (x, -0.3, z - 0.45), (0.2, 0.03, 0.6), "m_tissu_bl", rot=(0, 0.2, 0))


def torii_noir():
    _torii("m_noir", "m_noir", "m_tissu_r")


def torii_rouge():
    _torii("m_tissu_r", "m_noir", "m_tissu_bl")


def os_geant():
    """cage thoracique d'une bête immense, à demi enterrée"""
    with Piece("corps", (0, 0, 0)):
        for k in range(8):
            lp_boule("vertebre", (0, -3.6 + k * 1.0, 3.3 - abs(k - 3) * 0.28), 0.42, "m_os", sx=1.3, sub=1, bruit=0.08, graine=k)
        for k in range(6):
            y, h = -3.0 + k * 1.1, 3.2 - abs(k - 2.5) * 0.3
            for s in (-1, 1):
                p0 = V((s * 0.3, y, h))
                for (x, z, r) in ((1.7, h - 0.2, 0.2), (2.5, h * 0.5, 0.17), (2.1, -0.2, 0.09)):
                    p1 = V((s * x, y + 0.15, z))
                    lp_cone("cote", p0, p1, r + 0.03, "m_os", n=5, r2=r)
                    p0 = p1


def totem_gobelin():
    """totem de bois peint, crânes et fanions : territoire des gobelins"""
    with Piece("corps", (0, 0, 0)):
        for k, m in enumerate(("m_bois", "m_tissu_r", "m_bois_c")):
            z = 0.8 + k * 1.5
            lp_cone("bloc", (0, 0, z - 0.75), (0, 0, z + 0.72), 0.62 - k * 0.05, m, n=7, r2=0.56 - k * 0.05)
            for s in (-1, 1):
                lp_bloc("oeil", (s * 0.24, -0.55, z + 0.25), (0.2, 0.14, 0.14), "m_tissu_j", rot=(0, s * -0.4, 0))
                lp_cone("oreille", (s * 0.5, 0, z + 0.2), (s * 1.25, 0.1, z + 0.55), 0.2, m, n=4)
            lp_bloc("bouche", (0, -0.56, z - 0.2), (0.6, 0.14, 0.22), "m_noir")
            for j in range(4):
                lp_cone("dent", (-0.2 + j * 0.13, -0.62, z - 0.12), (-0.2 + j * 0.13, -0.64, z - 0.32), 0.06, "m_os", n=3)
        lp_boule("crane", (0, -0.05, 4.95), 0.42, "m_os", sub=1)
        for s in (-1, 1):
            lp_boule("orbite", (s * 0.16, -0.4, 5.0), 0.1, "m_noir", sub=0)
            lp_cone("corne", (s * 0.3, 0, 5.15), (s * 0.85, 0, 5.75), 0.12, "m_os", n=5)


def pic_glace():
    with Piece("corps", (0, 0, 0)):
        for x, y, h, r in ((0, 0, 5.2, 0.9), (1.0, 0.4, 3.2, 0.6), (-0.9, 0.5, 3.8, 0.65), (0.3, -0.9, 2.4, 0.5), (-0.6, -0.8, 1.7, 0.4)):
            lp_cone("pic", (x, y, -0.3), (x * 1.5, y * 1.5, h), r, "m_glace", n=6)


def parchemin():
    with Piece("corps", (0, 0, 0)):
        lp_tube("rouleau", (-0.32, 0, 0.32), (0.32, 0, 0.32), 0.075, "m_enduit", n=8)
        lp_tube("rouleau2", (-0.32, 0, -0.32), (0.32, 0, -0.32), 0.075, "m_enduit", n=8)
        lp_bloc("feuille", (0, 0, 0), (0.52, 0.03, 0.62), "m_enduit")
        for s in (-1, 1):
            for z in (-0.32, 0.32):
                lp_boule("bouton", (s * 0.38, 0, z), 0.07, "m_or", sub=1)
        lp_cone("sceau", (0, -0.02, 0), (0, -0.06, 0), 0.13, "m_cristal", n=6, r2=0.12)
        for k in range(3):
            lp_bloc("ligne", (0, -0.02, 0.2 - k * 0.06 if k < 2 else -0.2), (0.36, 0.02, 0.025), "m_bois")


TAU_ = math.tau


# ----------------------------------------------------------------------------- skatepark (bois, pierre et métal)

def _courbe(x0, x1, y0, sens, rayon, haut, mat, n=9):
    """quart de tuyau : surface courbe pleine, du sol (y0) vers sens * y, avec sa plate-forme derrière"""
    prof = []
    amax = math.acos(max(-1.0, 1.0 - haut / rayon))
    for k in range(n + 1):
        a = amax * k / n
        prof.append((y0 + sens * rayon * math.sin(a), rayon * (1.0 - math.cos(a))))
    yf = prof[-1][0] + sens * 1.5
    prof += [(yf, haut), (yf, -0.4), (y0, -0.4)]
    bm = bmesh.new()
    a = [bm.verts.new((x0, y, z)) for y, z in prof]
    b = [bm.verts.new((x1, y, z)) for y, z in prof]
    for i in range(len(prof)):
        j = (i + 1) % len(prof)
        bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(a)
    bm.faces.new(list(reversed(b)))
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
    _fin("courbe", bm, mat)
    return prof[n]


def demi_lune():
    """half-pipe : 10 m de large, deux courbes de 2,6 m, barres métalliques au sommet"""
    with Piece("corps", (0, 0, 0)):
        lp_bloc("fond", (0, 0, -0.17), (10, 5.0, 0.4), "m_bois_c")
        for s in (-1, 1):
            y, z = _courbe(-5, 5, s * 2.5, s, 3.0, 2.6, "m_bois_c")
            lp_tube("barre", (-5, y, z + 0.03), (5, y, z + 0.03), 0.07, "m_metal", n=8)
            for k in range(5):
                x = -4.9 + k * 2.45
                lp_bloc("joue", (x, y + s * 1.52, 1.1), (0.22, 0.12, 3.0), "m_bois")
            lp_bloc("bande", (0, y + s * 1.56, 2.2), (10.0, 0.06, 0.5), "m_tissu_b" if s < 0 else "m_cristal")


def tremplin():
    """petit tremplin en planches : 3 m de large, 1,3 m de haut (on monte vers -Y, l'avant)"""
    with Piece("corps", (0, 0, 0)):
        n = 7
        for k in range(n):
            y0, y1 = 2.0 - k * 4.0 / n, 2.0 - (k + 1) * 4.0 / n
            z0, z1 = 1.3 * (k / n) ** 1.45, 1.3 * ((k + 1) / n) ** 1.45
            a = math.atan2(z1 - z0, y0 - y1)
            lp_bloc("planche", (0, (y0 + y1) / 2, (z0 + z1) / 2 - 0.05), (3.0, math.hypot(y1 - y0, z1 - z0) + 0.02, 0.1), "m_bois_c" if k % 2 else "m_bois", rot=(-a, 0, 0))
        for s in (-1, 1):
            lp_bloc("pied", (s * 1.35, -1.8, 0.5), (0.18, 0.18, 1.3), "m_bois")
            lp_tube("etai", (s * 1.35, 0.9, 0.0), (s * 1.35, -1.8, 0.75), 0.06, "m_bois", n=6)
        lp_bloc("bande", (0, -1.93, 1.02), (3.0, 0.05, 0.3), "m_tissu_b")


def barre_skate():
    """barre droite de 8 m, hauteur 0,6 m, à faire glisser"""
    with Piece("corps", (0, 0, 0)):
        lp_tube("barre", (0, -4, 0.6), (0, 4, 0.6), 0.06, "m_metal", n=8)
        for k in range(4):
            y = -3.6 + k * 2.4
            lp_tube("pied", (0, y, -0.3), (0, y, 0.58), 0.045, "m_metal", n=6)
            lp_bloc("socle", (0, y, 0.0), (0.4, 0.4, 0.14), "m_pierre_f")
        for s in (-1, 1):
            lp_boule("bout", (0, s * 4, 0.6), 0.09, "m_cristal", sub=1)


def bloc_skate():
    """table : deux pentes, un plateau, une barre sur chaque bord"""
    with Piece("corps", (0, 0, 0)):
        bm = bmesh.new()
        prof = [(-5.0, -0.02), (-2.0, 0.95), (2.0, 0.95), (5.0, -0.02), (5.0, -0.4), (-5.0, -0.4)]
        a = [bm.verts.new((-2.2, y, z)) for y, z in prof]
        b = [bm.verts.new((2.2, y, z)) for y, z in prof]
        for i in range(6):
            j = (i + 1) % 6
            bm.faces.new((a[i], a[j], b[j], b[i]))
        for l in (a, list(reversed(b))):
            bm.faces.new((l[0], l[1], l[2], l[3]))
            bm.faces.new((l[0], l[3], l[4], l[5]))
        _fin("table", bm, "m_pierre_c")
        for s in (-1, 1):
            lp_tube("arete", (s * 2.2, -2, 0.97), (s * 2.2, 2, 0.97), 0.06, "m_metal", n=8)
            lp_bloc("bande", (s * 2.21, 0, 0.5), (0.05, 3.6, 0.3), "m_tissu_b" if s < 0 else "m_cristal")


# ----------------------------------------------------------------------------- Monsieur Lune, avant (services de nuit)

VEILLEUR = {"v_manteau": (0.085, 0.12, 0.3), "v_revers": (0.2, 0.26, 0.55), "v_visage": (0.93, 0.92, 0.85), "v_joue": (0.96, 0.66, 0.62), "v_echarpe": (0.93, 0.7, 0.2),
            "v_porte": (0.12, 0.32, 0.78), "v_cerne": (0.4, 0.36, 0.5), "v_fil": (0.03, 0.02, 0.03), "v_sang": (0.75, 0.1, 0.1), "v_chat": (0.16, 0.15, 0.2), "v_cuir": (0.4, 0.23, 0.12), "v_sourcil": (0.16, 0.2, 0.42)}
LUNE = (1.0, 0.93, 0.7)


def mats_veilleur():
    for k, c in list(VEILLEUR.items()) + [("m_lune", LUNE), ("m_globe", (0.3, 0.33, 0.42))]:
        m = bpy.data.materials.new(k)
        m.use_nodes = True
        b = m.node_tree.nodes.get("Principled BSDF")
        b.inputs["Base Color"].default_value = (*c, 1)
        b.inputs["Roughness"].default_value = 0.8
        if k == "m_lune":
            b.inputs["Emission Color"].default_value = (*c, 1)
            b.inputs["Emission Strength"].default_value = 1.4
        M[k] = m


def _trait(nom, pts, r, mat, n=5):
    for a, b in zip(pts, pts[1:]):
        lp_tube(nom, a, b, r, mat, n=n)
        lp_boule(nom, b, r * 1.02, mat)
    lp_boule(nom, pts[0], r * 1.02, mat)


def _croissant(nom, c, r, mat, ep=0.06, creux=0.45, n=14, ouvert=2.45):
    """croissant plat, creux vers +X, dans le plan XZ"""
    bm = bmesh.new()
    ext, inn = [], []
    for k in range(n + 1):
        a = math.pi + (-1 + 2 * k / n) * ouvert * 0.75
        e = V((math.cos(a), 0, math.sin(a))) * r
        w = creux * r * max(math.cos((k / n - 0.5) * math.pi), 0.0) ** 0.8 + 0.015 * r
        ext.append(e)
        inn.append(e * (1 - w / r))
    for y in (-ep, ep):
        for l in (ext, inn):
            for q in l:
                bm.verts.new(V(c) + q + V((0, y, 0)))
    bm.verts.ensure_lookup_table()
    m = n + 1
    v = bm.verts
    for k in range(n):
        bm.faces.new((v[k], v[k + 1], v[m + k + 1], v[m + k]))
        bm.faces.new((v[2 * m + k], v[3 * m + k], v[3 * m + k + 1], v[2 * m + k + 1]))
        bm.faces.new((v[k], v[2 * m + k], v[2 * m + k + 1], v[k + 1]))
        bm.faces.new((v[m + k], v[m + k + 1], v[3 * m + k + 1], v[3 * m + k]))
    for k in (0, n):
        bm.faces.new((v[k], v[m + k], v[3 * m + k], v[2 * m + k]))
    return _fin(nom, bm, mat)


def _lanterne_ronde(c, r):
    x, y, z = c
    lp_boule("globe", (x, y, z), r, "m_lune", sub=2)
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4
        pts = [(x + math.cos(a) * r * 1.06 * math.sin(t), y + math.sin(a) * r * 1.06 * math.sin(t), z + r * 1.06 * math.cos(t)) for t in (0.35, 0.95, 1.57, 2.2, 2.8)]
        _trait("cage", pts, r * 0.055, "m_metal", n=4)
    lp_cone("haut", (x, y, z + r * 0.92), (x, y, z + r * 1.4), r * 0.5, "v_porte", n=8, r2=r * 0.16)
    lp_cone("bas", (x, y, z - r * 1.16), (x, y, z - r * 0.9), r * 0.4, "v_porte", n=8, r2=r * 0.5)
    _trait("anse", [(x + r * 0.26 * math.cos(t), y, z + r * 1.5 + r * 0.26 * math.sin(t)) for t in (0, 0.8, 1.57, 2.34, 3.14, 4.0, 4.7, 5.5, 6.28)], r * 0.05, "m_metal", n=4)


def veilleur():
    """Monsieur Lune quand il était un homme : grand manteau de nuit, écharpe jaune, visage rond et pâle. Les pièces du visage
    s'échangent au fil des souvenirs : yeux, cernes, œil qui ne se ferme plus, bouche, fil."""
    mats_veilleur()
    with Piece("corps", (0, 0, 0)):
        for s in (-1, 1):
            lp_bloc("botte", (s * 0.17, -0.05, 0.1), (0.2, 0.4, 0.2), "v_cuir")
            lp_tube("jambe", (s * 0.17, 0, 0.15), (s * 0.15, 0, 0.6), 0.09, "lp_noir")
        lp_cone("jupe", (0, 0, 0.34), (0, 0, 1.05), 0.5, "v_manteau", n=10, r2=0.31)
        lp_cone("buste", (0, 0, 1.03), (0, 0, 1.52), 0.32, "v_manteau", n=10, r2=0.24)
        lp_cone("ourlet", (0, 0, 0.32), (0, 0, 0.4), 0.52, "v_revers", n=10, r2=0.5)
        lp_bloc("pan", (0, -0.385, 0.72), (0.06, 0.05, 0.7), "v_revers", rot=(-0.27, 0, 0))
        for k in range(4):
            lp_boule("bouton", (0.1, -0.31 - 0.045 * max(1.12 - (0.62 + k * 0.2), 0) * 8, 0.62 + k * 0.2), 0.032, "m_or")
        for s in (-1, 1):
            lp_bloc("revers", (s * 0.12, -0.27, 1.38), (0.14, 0.05, 0.26), "v_revers", rot=(-0.15, s * 0.45, 0))
        # écharpe
        for k in range(9):
            a = k * math.tau / 9
            lp_boule("echarpe", (math.cos(a) * 0.23, math.sin(a) * 0.21, 1.56 + 0.02 * math.sin(a * 2)), 0.13, "v_echarpe", sz=0.8)
        lp_bloc("pan_e", (-0.2, -0.27, 1.3), (0.16, 0.06, 0.46), "v_echarpe", rot=(-0.1, 0.12, 0))
        # sacoche à lettres
        lp_bloc("sacoche", (-0.44, -0.03, 0.78), (0.16, 0.42, 0.34), "v_cuir", rot=(0, -0.2, 0))
        lp_bloc("rabat", (-0.5, -0.03, 0.88), (0.1, 0.44, 0.16), "lp_brun", rot=(0, -0.2, 0))
        for k in range(3):
            lp_bloc("lettre", (-0.42, -0.12 + k * 0.1, 1.0), (0.02, 0.2, 0.16), "m_tissu_bl", rot=(0.2 * (k - 1), 0, 0))
        _trait("sangle", [(-0.4, -0.12, 0.95), (-0.2, -0.33, 1.15), (0.1, -0.31, 1.38), (0.27, -0.1, 1.52)], 0.025, "v_cuir", n=4)
    with Piece("tete", (0, 0, 1.62)):
        # tout rond, un peu en croissant : le menton et le front avancent
        o = lp_boule("tete", (0, 0, 2.02), 0.44, "v_visage", sx=0.96, sy=0.8, sz=1.06, sub=3)
        for v in o.data.vertices:
            h = (v.co.z - 2.02) / 0.46
            if v.co.y < 0:
                v.co.y -= 0.1 * abs(h) ** 2.2
        lp_cone("nez", (0, -0.33, 2.02), (0, -0.46, 1.99), 0.055, "v_joue", n=6, r2=0.025)
        for s in (-1, 1):
            lp_boule("oreille", (s * 0.42, 0.02, 2.0), 0.09, "v_visage", sx=0.5)
            lp_boule("joue", (s * 0.24, -0.325, 1.93), 0.065, "v_joue", sy=0.3)
        for k, (x, h, r) in enumerate(((-0.12, 0.16, 0.1), (0.0, 0.24, 0.11), (0.12, 0.17, 0.1), (0.05, 0.12, 0.14))):
            lp_cone("meche", (x * 0.8, 0.02, 2.4), (x * 1.7 + 0.05, -0.05 + 0.03 * k, 2.44 + h), r, "v_revers", n=5)
    def face(x, z):
        """point du visage : y de la surface"""
        d = max(1 - (x / 0.42) ** 2 - ((z - 2.02) / 0.466) ** 2, 0.02)
        return -0.352 * math.sqrt(d) - 0.1 * abs((z - 2.02) / 0.46) ** 2.2
    def arc(nom, x0, z0, l, f, r, mat, dy=0.012, n=6):
        pts = []
        for k in range(n + 1):
            u = -1 + 2 * k / n
            x, z = x0 + u * l, z0 + f * (1 - u * u)
            pts.append((x, face(x, z) - dy, z))
        _trait(nom, pts, r, mat, n=5)
    pv = (0, 0, 1.62)
    with Piece("yeux", pv):
        for s in (-1, 1):
            y = face(s * 0.15, 2.09)
            lp_boule("oeil", (s * 0.15, y + 0.01, 2.09), 0.07, "lp_noir", sx=0.8, sy=0.4, sz=1.15, sub=2)
            lp_boule("reflet", (s * 0.15 + 0.02, y - 0.022, 2.125), 0.02, "lp_blanc", sub=1)
    with Piece("yeux_doux", pv):
        for s in (-1, 1):
            arc("oeil", s * 0.15, 2.07, 0.075, 0.05, 0.018, "lp_noir")
    with Piece("sourcils", pv):
        for s in (-1, 1):
            arc("sourcil", s * 0.16, 2.21, 0.075, 0.025, 0.019, "v_sourcil")
    with Piece("cernes", pv):
        for s in (-1, 1):
            arc("cerne", s * 0.15, 2.0, 0.085, -0.035, 0.02, "v_cerne", dy=0.0)
            arc("cerne2", s * 0.155, 1.965, 0.06, -0.025, 0.012, "v_cerne", dy=0.0)
    with Piece("oeil_g", pv):
        # l'œil qui ne se ferme plus (à sa gauche)
        y = face(0.16, 2.09)
        lp_boule("bord", (0.16, y + 0.035, 2.09), 0.155, "v_cerne", sy=0.45, sub=2)
        lp_boule("blanc", (0.16, y - 0.005, 2.09), 0.132, "m_tissu_bl", sy=0.55, sub=2)
        lp_boule("iris", (0.155, y - 0.068, 2.085), 0.042, "v_sang", sy=0.35, sub=2)
        lp_boule("pupille", (0.155, y - 0.082, 2.085), 0.018, "lp_noir", sy=0.4, sub=1)
        for k in range(7):
            a = k * 0.9 + 0.4
            u = V((math.cos(a), 0, math.sin(a)))
            p0, p1 = V((0.16, y - 0.052, 2.09)) + u * 0.066, V((0.16, y - 0.012, 2.09)) + u * 0.118
            lp_tube("veine", p0, p1, 0.004, "v_sang", n=3)
    with Piece("oeil_d", pv):
        y = face(-0.15, 2.09)
        lp_boule("oeil", (-0.15, y + 0.01, 2.09), 0.06, "lp_noir", sx=0.8, sy=0.4, sz=1.1, sub=2)
    with Piece("sourire", pv):
        arc("bouche", 0, 1.87, 0.17, -0.075, 0.016, "lp_noir", n=8)
    with Piece("bouche", pv):
        arc("bouche", 0, 1.8, 0.12, -0.012, 0.015, "lp_noir", n=6)
    with Piece("rictus", pv):
        arc("bouche", 0, 1.86, 0.25, -0.1, 0.018, "lp_noir", n=10)
    with Piece("fils", pv):
        for k in range(8):
            u = -1 + 2 * k / 7
            x, z = u * 0.23, 1.86 - 0.1 * (1 - u * u)
            lp_tube("fil", (x - 0.012, face(x, z + 0.05) - 0.02, z + 0.05), (x + 0.012, face(x, z - 0.05) - 0.02, z - 0.05), 0.0095, "v_fil", n=4)
        z = 1.86
        lp_tube("bout", (0.24, face(0.24, z) - 0.02, z), (0.3, -0.42, z - 0.24), 0.007, "v_fil", n=4)
        lp_tube("aiguille", (0.3, -0.42, z - 0.24), (0.33, -0.4, z - 0.4), 0.009, "m_metal", n=4)
    with Piece("bras_g", (0.27, 0, 1.44)):
        lp_boule("epaule", (0.28, 0, 1.42), 0.13, "v_manteau")
        lp_tube("manche", (0.29, 0, 1.42), (0.44, -0.04, 0.98), 0.1, "v_manteau", n=8)
        lp_cone("revers", (0.42, -0.035, 1.04), (0.45, -0.045, 0.93), 0.115, "v_revers", n=8, r2=0.13)
        lp_boule("main", (0.46, -0.05, 0.86), 0.09, "v_visage", sub=2)
    with Piece("bras_d", (-0.27, 0, 1.44)):
        # le bras levé, la lanterne au bout de la perche
        lp_boule("epaule", (-0.28, 0, 1.42), 0.13, "v_manteau")
        lp_tube("bras", (-0.29, 0, 1.42), (-0.52, -0.08, 1.16), 0.1, "v_manteau", n=8)
        lp_boule("coude", (-0.52, -0.08, 1.16), 0.105, "v_manteau")
        lp_tube("avant", (-0.52, -0.08, 1.16), (-0.6, -0.36, 1.34), 0.095, "v_manteau", n=8)
        lp_cone("revers", (-0.585, -0.3, 1.3), (-0.61, -0.4, 1.365), 0.11, "v_revers", n=8, r2=0.125)
        lp_boule("main", (-0.62, -0.45, 1.4), 0.09, "v_visage", sub=2)
        lp_tube("perche", (-0.6, -0.42, 0.5), (-0.66, -0.52, 2.5), 0.03, "m_bois", n=6)
        _trait("crochet", [(-0.66, -0.52, 2.5), (-0.68, -0.6, 2.62), (-0.7, -0.74, 2.62), (-0.71, -0.82, 2.52)], 0.022, "m_metal", n=4)
    with Piece("lanterne", (-0.71, -0.82, 2.5)):
        _lanterne_ronde((-0.71, -0.82, 2.13), 0.22)


def veilleuse():
    """la lanterne de Monsieur Lune, seule"""
    mats_veilleur()
    with Piece("corps", (0, 0, 0)):
        _lanterne_ronde((0, 0, 0), 0.22)


def porte_bleue():
    """la loge de Monsieur Lune : une porte ronde et bleue, une enseigne en croissant, le courrier que personne n'a ouvert"""
    mats_veilleur()
    with Piece("corps", (0, 0, 0)):
        lp_bloc("socle", (0, 0.1, 0.12), (3.7, 3.3, 0.36), "m_pierre_f")
        lp_bloc("murs", (0, 0.2, 1.65), (3.2, 2.8, 2.8), "m_enduit_b", effile=0.96)
        for s in (-1, 1):
            lp_bloc("angle", (s * 1.56, -1.18, 1.65), (0.2, 0.2, 2.85), "m_bois", rot=(0, -s * 0.02, 0))
        lp_bloc("poutre", (0, -1.2, 2.95), (3.3, 0.2, 0.2), "m_bois")
        toit("toit", (0, 0.2, 3.0), 3.3, 2.9, 2.3, "m_ardoise", 0.4, 0.25)
        lp_bloc("cheminee", (1.0, 0.9, 4.5), (0.5, 0.5, 1.6), "m_pierre", rot=(0, 0.06, 0))
        # la porte ronde
        lp_cone("cadre", (-0.45, -1.1, 1.42), (-0.45, -1.36, 1.42), 1.08, "m_bois", n=16, r2=1.08)
        lp_cone("porte", (-0.45, -1.2, 1.42), (-0.45, -1.42, 1.42), 0.92, "v_porte", n=16, r2=0.92)
        for x in (-0.95, -0.62, -0.28, 0.05):
            lp_bloc("planche", (x, -1.425, 1.42), (0.03, 0.03, 1.5 if abs(x + 0.45) < 0.3 else 1.1), "v_manteau")
        lp_bloc("seuil", (-0.45, -1.55, 0.3), (1.7, 0.7, 0.24), "m_pierre_c")
        lp_boule("poignee", (0.18, -1.5, 1.36), 0.075, "m_or", sub=2)
        _croissant("judas", (-0.43, -1.45, 1.86), 0.24, "m_lune", ep=0.03)
        lp_bloc("mot", (-0.5, -1.45, 1.22), (0.5, 0.03, 0.62), "m_tissu_bl", rot=(0, 0.07, 0))
        for k in range(5):
            lp_bloc("ligne", (-0.5 + 0.03 * math.sin(k * 2.0), -1.47, 1.4 - k * 0.085), (0.34 - 0.05 * (k % 2), 0.012, 0.018), "lp_noir", rot=(0, 0.07, 0))
        lp_tube("clou", (-0.47, -1.44, 1.5), (-0.47, -1.55, 1.52), 0.025, "m_metal", n=5)
        # fenêtre éteinte et sa jardinière
        fenetre((1.0, -1.18, 1.75), (0, -1), "v_porte", 0.6, 0.8)
        # l'enseigne : un croissant qui pend
        lp_tube("potence", (1.62, -1.0, 3.0), (1.62, -2.3, 3.05), 0.05, "m_metal", n=5)
        lp_tube("chaine", (1.62, -2.15, 3.03), (1.62, -2.15, 2.72), 0.02, "m_metal", n=4)
    with Piece("pales_enseigne", (1.62, -2.15, 2.75)):
        _croissant("enseigne", (1.67, -2.15, 2.2), 0.52, "m_lune", ep=0.05)
        lp_boule("oeil", (1.3, -2.22, 2.32), 0.045, "lp_noir")
    with Piece("courrier", (0, 0, 0)):
        r = random.Random(4)
        for k in range(46):
            a, d = r.uniform(0, math.tau), r.uniform(0, 1) ** 0.6 * 0.95
            h = (1 - d) * 0.75
            lp_bloc("lettre", (0.75 + math.cos(a) * d * 0.75, -1.85 + math.sin(a) * d * 0.5, 0.08 + h * r.uniform(0.3, 1.0)), (0.34, 0.24, 0.03), r.choice(["m_tissu_bl", "m_pied_c", "m_tissu_j", "m_tissu_bl"]),
                    rot=(r.uniform(-0.5, 0.5), r.uniform(-0.5, 0.5), r.uniform(0, 3)))
        # le chat attend toujours
        lp_boule("chat", (-1.55, -1.75, 0.3), 0.26, "v_chat", sx=1.25, sz=0.75, sub=2)
        lp_boule("chat_t", (-1.27, -1.95, 0.32), 0.155, "v_chat", sub=2)
        for s in (-1, 1):
            lp_cone("oreille", (-1.27 + s * 0.08, -1.95, 0.42), (-1.27 + s * 0.11, -1.96, 0.56), 0.06, "v_chat", n=4)
        _trait("queue", [(-1.85, -1.7, 0.2), (-1.8, -2.0, 0.14), (-1.55, -2.08, 0.13), (-1.4, -2.05, 0.15)], 0.055, "v_chat", n=5)


def reverbere():
    """réverbère de la tournée : col de cygne et globe rond, éteint (la pièce « globe » s'allume en jeu)"""
    mats_veilleur()
    with Piece("corps", (0, 0, 0)):
        lp_cone("socle", (0, 0, 0), (0, 0, 0.5), 0.3, "m_metal", n=8, r2=0.16)
        lp_tube("fut", (0, 0, 0.4), (0, 0, 3.3), 0.075, "v_manteau", n=8)
        for z in (0.55, 1.9, 3.2):
            lp_tube("bague", (0, 0, z), (0, 0, z + 0.1), 0.115, "m_metal", n=8)
        _trait("col", [(0, 0, 3.3), (0.02, 0, 3.7), (0.2, 0, 4.0), (0.5, 0, 4.06), (0.74, 0, 3.86), (0.78, 0, 3.62)], 0.05, "v_manteau", n=6)
        _croissant("lune", (0.3, 0, 3.5), 0.26, "m_metal", ep=0.03)
        lp_cone("capot", (0.78, 0, 3.44), (0.78, 0, 3.66), 0.3, "m_metal", n=8, r2=0.08)
    with Piece("globe", (0.78, 0, 3.2)):
        lp_boule("globe", (0.78, 0, 3.2), 0.27, "m_globe", sub=2)


OBJETS_VEILLEUR = [veilleur, veilleuse, porte_bleue, reverbere]

OBJETS_FLORE = [chene_geant, bouleau, saule, cerisier, arbre_magique, fougere, souche, tronc_couche, champignons, pierres,
                nenuphar, herbe_haute, buisson_fleuri, autel, pilier_ruine, arche_ruine, parchemin,
                torii_noir, torii_rouge, os_geant, totem_gobelin, pic_glace,
                demi_lune, tremplin, barre_skate, bloc_skate]

OBJETS = [maison_a, maison_b, maison_c, maison_pierre, tour, rempart, porte_ville, donjon, eglise, puits, moulin,
          echoppe_r, echoppe_b, tableau_quetes, tonneau, caisse, charrette, lanterne,
          arbre_rond, arbre_haut, arbre_automne, arbre_sombre, sapin, sapin_neige, arbre_mort, cactus, palmier, buisson,
          rocher, rocher_grand, rocher_desert, rocher_neige, roseaux, fleurs, herbe, champi_geant, champi_geant_t, cristaux,
          ile_flottante] + OBJETS_FLORE + OBJETS_VEILLEUR

## objets qui ont une version simplifiée pour le lointain
LOD_POUR = {"arbre_rond", "arbre_haut", "arbre_automne", "arbre_sombre", "sapin", "sapin_neige", "arbre_mort", "cactus", "palmier",
            "buisson", "buisson_fleuri", "rocher", "rocher_grand", "rocher_desert", "rocher_neige", "champi_geant", "champi_geant_t",
            "cristaux", "chene_geant", "bouleau", "saule", "cerisier", "arbre_magique", "fougere", "souche", "tronc_couche"}

os.makedirs(OUT, exist_ok=True)
seul = os.environ.get("SEUL", "")
rendus = []
for fn in OBJETS:
    if seul and fn.__name__ not in seul.split(","):
        continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats_monde()
    PARTS.clear()
    PIECES.clear()
    fn()
    objs = list(PIECES.values())
    exporter(objs, os.path.join(OUT, fn.__name__ + ".glb"))
    print("MONDE", fn.__name__, len(objs), "pièces", sum(len(o.data.polygons) for o in objs), "faces")
    if fn.__name__ in LOD_POUR and len(objs) == 1:
        # version lointaine : ~35 % des faces (affichée au-delà de quelques dizaines de mètres, sans contour)
        o = objs[0]
        md = o.modifiers.new("lod", "DECIMATE")
        md.decimate_type = "COLLAPSE"
        md.ratio = 0.35
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.modifier_apply(modifier="lod")
        exporter([o], os.path.join(OUT, fn.__name__ + "_lod.glb"))
        print("   LOD", fn.__name__, len(o.data.polygons), "faces")
    if RENDUS:
        os.makedirs(RENDUS, exist_ok=True)
        mn, mx = boite_englobante(objs)
        studio(taille=(500, 500), echantillons=16)
        centre = (mn + mx) * 0.5
        camera(centre, max((mx - mn).length, 0.5) * 1.6, (mx - mn).z * 0.25, angle_deg=-32.0, focale=50)
        rendre(os.path.join(RENDUS, "monde_" + fn.__name__ + ".png"))
