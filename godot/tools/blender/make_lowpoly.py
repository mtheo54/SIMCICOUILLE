# Bestiaire low poly de l'arène (designs originaux), dans Blender, sans interface :
#   blender -b --factory-startup --python make_lowpoly.py -- <dossier .glb> [<dossier des rendus>]
#
# Style : peu de faces, facettes plates (pas de lissage), couleurs vives et franches, silhouettes lisibles de loin,
# grosses têtes et petits pieds. Chaque créature est exportée en PIÈCES SÉPARÉES (corps, tete, bras_g, bras_d,
# pied_g, pied_d, aile_g, aile_d, queue, arme…) dont l'origine est posée sur l'articulation : Godot les anime
# par code (rebond, dandinement, battement d'ailes, écrasement / étirement), sans squelette.
# Repère Blender : Z vers le haut, face vers −Y.

import bpy, bmesh, sys, os, math, random
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from outils_geo import *

ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = ARGS[0]
RENDUS = ARGS[1] if len(ARGS) > 1 else ""

from lowpoly_base import *


# ----------------------------------------------------------------------------- créatures (designs originaux)

def heros_mage():
    """le héros : petit mage trapu, grand chapeau pointu à bord tordu, écharpe qui flotte, bâton à cristal"""
    with Piece("corps", (0, 0, 0.42)):
        lp_cone("robe", (0, 0, 0.18), (0, 0, 0.78), 0.3, "lp_bleu", n=7, r2=0.17)
        lp_bloc("ceinture", (0, 0, 0.5), (0.42, 0.36, 0.06), "lp_brun")
        lp_bloc("boucle", (0, -0.19, 0.5), (0.08, 0.03, 0.07), "lp_jaune")
        lp_bloc("echarpe", (0, 0, 0.78), (0.34, 0.3, 0.08), "lp_rouge")
    with Piece("echarpe", (0.05, 0.14, 0.78)):
        lp_bloc("pan", (0.06, 0.3, 0.66), (0.09, 0.3, 0.04), "lp_rouge", rot=(0.6, 0, 0.2))
    with Piece("tete", (0, 0, 0.8)):
        lp_boule("visage", (0, 0, 0.98), 0.2, "lp_peau", sz=0.95, sub=1)
        lp_boule("barbe", (0, -0.1, 0.88), 0.14, "lp_blanc", sx=1.1, sz=1.2, sub=1, bruit=0.12, graine=2)
        lp_cone("nez", (0, -0.16, 0.98), (0, -0.27, 0.96), 0.045, "lp_peau", n=4)
        oeil("oeil_g", (-0.075, -0.15, 1.04), 0.04)
        oeil("oeil_d", (0.075, -0.15, 1.04), 0.04)
        lp_cone("bord", (0, 0, 1.1), (0, 0, 1.13), 0.38, "lp_bleu_nuit", n=8, r2=0.36)
        lp_cone("chapeau", (0, 0, 1.12), (0.08, 0.12, 1.62), 0.2, "lp_bleu_nuit", n=7)
        lp_cone("pointe", (0.07, 0.11, 1.58), (0.24, 0.2, 1.7), 0.05, "lp_bleu_nuit", n=5)
        for k in range(4):
            a = k / 4 * math.tau + 0.4
            lp_boule("etoile", (math.cos(a) * 0.15, math.sin(a) * 0.15, 1.28), 0.025, "lp_jaune", sub=0)
    for s, n in ((-1, "g"), (1, "d")):
        with Piece("bras_" + n, (s * 0.2, 0, 0.72)):
            lp_cone("manche", (s * 0.2, 0, 0.72), (s * 0.36, -0.02, 0.5), 0.09, "lp_bleu", n=5, r2=0.06)
            lp_boule("main", (s * 0.37, -0.03, 0.46), 0.06, "lp_peau", sub=0)
            for k in range(3):
                # doigts (comptent à la première personne : la main gauche lance les sorts)
                lp_bloc("doigt", (s * (0.37 + (k - 1) * 0.025), -0.08, 0.43), (0.02, 0.06, 0.02), "lp_peau")
        if n == "d":
            # le bâton est une pièce à part, pivot dans la main : la vue à la première personne l'anime seule
            with Piece("baton", (s * 0.37, -0.03, 0.46)):
                lp_tube("baton", (s * 0.37, -0.03, 0.0), (s * 0.37, -0.03, 1.15), 0.025, "lp_brun", n=5)
                lp_bloc("crosse", (s * 0.37, -0.03, 1.17), (0.08, 0.08, 0.08), "lp_brun", rot=(0.5, 0.4, 0.3))
                lp_boule("cristal", (s * 0.37, -0.03, 1.25), 0.07, "lp_magie", sz=1.5, sub=0)
                for k in range(3):
                    a = k / 3 * math.tau
                    lp_cone("griffe", (s * 0.37 + math.cos(a) * 0.04, -0.03 + math.sin(a) * 0.04, 1.15), (s * 0.37 + math.cos(a) * 0.07, -0.03 + math.sin(a) * 0.07, 1.33), 0.015, "lp_brun", n=3)
        with Piece("pied_" + n, (s * 0.12, 0, 0.18)):
            lp_bloc("botte", (s * 0.12, -0.04, 0.07), (0.13, 0.2, 0.14), "lp_brun", effile=0.8)
            lp_tube("jambe", (s * 0.12, 0, 0.12), (s * 0.12, 0, 0.22), 0.05, "lp_bleu_nuit", n=5)


def gobelin():
    """gobelin trapu : grosses oreilles, dents du bas, gourdin cloué, pagne"""
    with Piece("corps", (0, 0, 0.35)):
        lp_boule("ventre", (0, 0, 0.42), 0.26, "lp_vert", sx=1.05, sy=0.9, sz=0.95, sub=1)
        lp_bloc("pagne", (0, 0, 0.26), (0.46, 0.4, 0.14), "lp_brun", effile=1.15)
    with Piece("tete", (0, 0, 0.62)):
        lp_boule("crane", (0, -0.03, 0.78), 0.22, "lp_vert", sx=1.1, sz=0.9, sub=1)
        for s in (-1, 1):
            lp_cone("oreille", (s * 0.2, 0, 0.82), (s * 0.48, 0.06, 0.95), 0.08, "lp_vert", n=4)
            oeil("oeil", (s * 0.08, -0.2, 0.83), 0.045, iris="lp_rouge", fache=0.45, cote=-s)
            lp_cone("dent", (s * 0.08, -0.2, 0.66), (s * 0.08, -0.22, 0.74), 0.025, "lp_creme", n=4)
        lp_cone("nez", (0, -0.21, 0.77), (0, -0.33, 0.74), 0.06, "lp_vert_fonce", n=4)
        lp_bloc("bouche", (0, -0.2, 0.68), (0.2, 0.04, 0.05), "lp_noir")
    for s, n in ((-1, "g"), (1, "d")):
        with Piece("bras_" + n, (s * 0.24, 0, 0.5)):
            lp_cone("bras", (s * 0.24, 0, 0.5), (s * 0.4, -0.05, 0.3), 0.07, "lp_vert", n=5, r2=0.05)
            lp_boule("poing", (s * 0.42, -0.06, 0.26), 0.07, "lp_vert_fonce", sub=0)
            if n == "d":
                lp_cone("gourdin", (s * 0.42, -0.08, 0.24), (s * 0.48, -0.25, 0.78), 0.05, "lp_brun", n=6, r2=0.1)
                for k in range(3):
                    lp_cone("clou", (s * 0.48, -0.22 + k * 0.01, 0.62 + k * 0.06), (s * (0.6 + 0.02 * k), -0.24, 0.64 + k * 0.06), 0.015, "lp_gris", n=3)
        with Piece("pied_" + n, (s * 0.12, 0, 0.2)):
            lp_tube("jambe", (s * 0.12, 0, 0.12), (s * 0.12, 0, 0.24), 0.06, "lp_vert", n=5)
            lp_bloc("pied", (s * 0.13, -0.05, 0.05), (0.14, 0.22, 0.1), "lp_vert_fonce", effile=0.7)


def champignon():
    """champignon bondissant : chapeau à pois, tige-corps, mine renfrognée, petits pieds"""
    with Piece("corps", (0, 0, 0.1)):
        lp_cone("tige", (0, 0, 0.08), (0, 0, 0.5), 0.2, "lp_creme", n=7, r2=0.16)
        oeil("oeil_g", (-0.07, -0.17, 0.36), 0.045, fache=0.5, cote=1)
        oeil("oeil_d", (0.07, -0.17, 0.36), 0.045, fache=0.5, cote=-1)
        lp_bloc("bouche", (0, -0.18, 0.25), (0.08, 0.03, 0.03), "lp_noir")
    with Piece("tete", (0, 0, 0.5)):
        lp_boule("chapeau", (0, 0, 0.58), 0.36, "lp_rouge", sz=0.55, sub=1)
        lp_cone("dessous", (0, 0, 0.5), (0, 0, 0.53), 0.34, "lp_creme", n=10, r2=0.3)
        rnd = random.Random(5)
        for k in range(7):
            a = k / 7 * math.tau + rnd.uniform(-0.2, 0.2)
            d = rnd.uniform(0.15, 0.26)
            lp_boule("pois", (math.cos(a) * d, math.sin(a) * d, 0.58 + (0.36 - d) * 0.5), 0.05, "lp_blanc", sz=0.5, sub=0)
        lp_boule("pois", (0, 0, 0.78), 0.06, "lp_blanc", sz=0.4, sub=0)
    for s, n in ((-1, "g"), (1, "d")):
        with Piece("pied_" + n, (s * 0.1, 0, 0.1)):
            lp_bloc("pied", (s * 0.1, -0.04, 0.04), (0.11, 0.16, 0.08), "lp_brun", effile=0.8)


def oeil_volant():
    """œil volant : globe géant veiné, ailes de chauve-souris, petite queue en pointe, il plane"""
    with Piece("corps", (0, 0, 1.0)):
        lp_boule("globe", (0, 0, 1.0), 0.3, "lp_violet", sub=1)
        lp_boule("blanc", (0, -0.16, 1.0), 0.22, "lp_blanc", sy=0.55, sub=1)
        lp_boule("iris", (0, -0.27, 1.0), 0.11, "lp_jaune", sy=0.4, sub=1)
        lp_boule("pupille", (0, -0.31, 1.0), 0.05, "lp_noir", sy=0.4, sx=0.5, sz=1.4, sub=0)
        lp_bloc("paupiere", (0, -0.2, 1.17), (0.42, 0.2, 0.08), "lp_violet", rot=(0.3, 0, 0))
        for k in range(5):
            a = k / 5 * math.tau
            lp_cone("pic", (math.cos(a) * 0.2, 0.15, 1.0 + math.sin(a) * 0.2), (math.cos(a) * 0.32, 0.3, 1.0 + math.sin(a) * 0.32), 0.04, "lp_rose", n=3)
    for s, n in ((-1, "g"), (1, "d")):
        with Piece("aile_" + n, (s * 0.25, 0.05, 1.05)):
            lp_aile("aile", (s * 0.25, 0.05, 1.05), s, "lp_noir", envergure=0.55)
    with Piece("queue", (0, 0.25, 0.9)):
        lp_cone("queue", (0, 0.25, 0.9), (0, 0.6, 0.65), 0.07, "lp_violet", n=4)
        lp_cone("dard", (0, 0.58, 0.66), (0, 0.72, 0.56), 0.06, "lp_rose", n=3)


def cristallin():
    """petit golem de cristal : blocs de roche, éclats violets lumineux, gros poings, cœur qui brille"""
    with Piece("corps", (0, 0, 0.45)):
        lp_boule("torse", (0, 0, 0.55), 0.3, "lp_gris", sx=1.15, sy=0.9, sub=1, bruit=0.12, graine=1)
        lp_boule("coeur", (0, -0.26, 0.58), 0.07, "lp_cristal", sub=0)
        for k, (x, z) in enumerate(((-0.18, 0.8), (0.05, 0.85), (0.22, 0.78))):
            lp_cone("eclat", (x, 0.05, z - 0.08), (x * 1.3, 0.12, z + 0.22 + 0.05 * k), 0.07, "lp_cristal", n=4)
    with Piece("tete", (0, -0.05, 0.78)):
        lp_boule("tete", (0, -0.12, 0.86), 0.15, "lp_gris", sub=1, bruit=0.15, graine=3)
        lp_bloc("yeux", (0, -0.26, 0.88), (0.18, 0.04, 0.04), "lp_oeil")
    for s, n in ((-1, "g"), (1, "d")):
        with Piece("bras_" + n, (s * 0.32, 0, 0.66)):
            lp_boule("epaule", (s * 0.36, 0, 0.66), 0.12, "lp_gris", sub=0)
            lp_tube("bras", (s * 0.38, 0, 0.6), (s * 0.42, -0.04, 0.32), 0.07, "lp_gris", n=5)
            lp_boule("poing", (s * 0.43, -0.06, 0.26), 0.15, "lp_gris", sub=1, bruit=0.1, graine=4 + s)
            lp_cone("eclat", (s * 0.45, -0.02, 0.34), (s * 0.62, 0.0, 0.42), 0.04, "lp_cristal", n=4)
        with Piece("pied_" + n, (s * 0.15, 0, 0.28)):
            lp_bloc("jambe", (s * 0.15, 0, 0.13), (0.17, 0.2, 0.26), "lp_gris", effile=1.15)


def slime():
    """gelée des marais : dôme translucide qui a avalé un crâne et une épée"""
    with Piece("corps", (0, 0, 0.0)):
        lp_boule("dome", (0, 0, 0.36), 0.5, "lp_vert", sx=1.1, sy=1.1, sz=0.85, sub=2, bruit=0.06, graine=3)
        lp_cone("flaque", (0, 0, 0.0), (0, 0, 0.12), 0.66, "lp_vert_fonce", n=9, r2=0.5)
        lp_boule("bulle", (0.3, -0.2, 0.7), 0.1, "lp_vert", sub=1)
        lp_boule("bulle2", (-0.26, 0.2, 0.74), 0.07, "lp_vert", sub=1)
        lp_tube("lame", (-0.15, 0.1, 0.55), (0.35, 0.3, 1.12), 0.035, "lp_gris", n=4)
        lp_bloc("garde", (0.25, 0.26, 1.0), (0.22, 0.05, 0.05), "lp_brun", rot=(0, 0.7, 0))
        for s in (-1, 1):
            lp_boule("oeil", (s * 0.17, -0.45, 0.48), 0.1, "lp_blanc", sy=0.5, sub=1)
            lp_boule("pupille", (s * 0.15, -0.51, 0.47), 0.05, "lp_noir", sy=0.5, sub=1)
        lp_bloc("bouche", (0, -0.52, 0.28), (0.3, 0.05, 0.07), "lp_noir")
        lp_cone("dent", (-0.08, -0.53, 0.31), (-0.08, -0.54, 0.2), 0.035, "lp_blanc", n=4)


def loup():
    """loup d'ombre : échine hérissée, yeux de braise"""
    with Piece("corps", (0, 0, 0.62)):
        lp_boule("poitrail", (0, -0.25, 0.68), 0.34, "lp_gris", sx=0.85, sy=1.1, sz=1.0, sub=1, bruit=0.08, graine=1)
        lp_boule("croupe", (0, 0.32, 0.62), 0.26, "lp_gris", sx=0.85, sy=1.4, sub=1, bruit=0.08, graine=2)
        for k in range(6):
            y = -0.45 + k * 0.17
            lp_cone("poil", (0, y, 0.85 - k * 0.02), (0, y + 0.16, 1.16 - abs(k - 1.5) * 0.06), 0.09, "lp_noir", n=4)
    with Piece("tete", (0, -0.5, 0.82)):
        lp_boule("tete", (0, -0.64, 0.88), 0.22, "lp_gris", sy=1.1, sub=1)
        lp_cone("museau", (0, -0.72, 0.84), (0, -1.05, 0.76), 0.13, "lp_gris", n=5, r2=0.06)
        lp_bloc("machoire", (0, -0.86, 0.71), (0.13, 0.28, 0.05), "lp_noir", rot=(0.12, 0, 0))
        lp_boule("truffe", (0, -1.06, 0.78), 0.045, "lp_noir", sub=1)
        for s in (-1, 1):
            lp_cone("oreille", (s * 0.12, -0.58, 1.03), (s * 0.17, -0.52, 1.32), 0.08, "lp_noir", n=4)
            lp_bloc("oeil", (s * 0.11, -0.81, 0.95), (0.08, 0.04, 0.035), "lp_braise", rot=(0, s * 0.4, 0))
            for k in range(2):
                lp_cone("croc", (s * 0.06, -0.92 - k * 0.07, 0.78), (s * 0.06, -0.93 - k * 0.07, 0.67), 0.022, "lp_blanc", n=4)
    with Piece("queue", (0, 0.62, 0.7)):
        lp_cone("queue", (0, 0.62, 0.7), (0, 1.12, 0.5), 0.1, "lp_noir", n=5)
    for nom, y in (("patte_a", -0.35), ("patte_ar", 0.42)):
        for s, c in ((-1, "g"), (1, "d")):
            with Piece(nom + c, (s * 0.2, y, 0.55)):
                lp_cone("cuisse", (s * 0.2, y, 0.6), (s * 0.22, y + 0.05, 0.28), 0.1, "lp_gris", n=5, r2=0.06)
                lp_cone("jambe", (s * 0.22, y + 0.05, 0.3), (s * 0.22, y - 0.02, 0.03), 0.055, "lp_noir", n=5, r2=0.045)
                lp_bloc("griffes", (s * 0.22, y - 0.08, 0.03), (0.13, 0.16, 0.06), "lp_noir")


def scorpion():
    """scorpion des dunes : carapace, pinces, dard luisant au-dessus de la tête"""
    with Piece("corps", (0, 0, 0.34)):
        for k in range(4):
            lp_boule("plaque", (0, -0.25 + k * 0.24, 0.38 - k * 0.015), 0.36 - k * 0.045, "lp_brun" if k % 2 else "lp_orange", sy=0.6, sz=0.55, sub=1)
        for s in (-1, 1):
            for k in range(2):
                y = -0.05 + k * 0.22
                lp_tube("patte", (s * 0.25, y, 0.36), (s * 0.6, y + 0.05, 0.46), 0.035, "lp_brun", n=4)
                lp_tube("patte2", (s * 0.6, y + 0.05, 0.46), (s * 0.78, y + 0.1, 0.0), 0.03, "lp_brun", n=4)
    with Piece("tete", (0, -0.4, 0.38)):
        lp_boule("tete", (0, -0.5, 0.38), 0.2, "lp_orange", sz=0.7, sub=1)
        for s in (-1, 1):
            lp_boule("oeil", (s * 0.08, -0.64, 0.48), 0.04, "lp_oeil", sub=1)
            lp_cone("mandibule", (s * 0.06, -0.65, 0.34), (s * 0.02, -0.8, 0.28), 0.035, "lp_noir", n=4)
    for s, c in ((-1, "g"), (1, "d")):
        with Piece("bras_" + c, (s * 0.26, -0.4, 0.36)):
            lp_tube("bras", (s * 0.26, -0.4, 0.36), (s * 0.58, -0.62, 0.42), 0.055, "lp_brun", n=5)
            lp_boule("pince", (s * 0.6, -0.8, 0.42), 0.17, "lp_orange", sy=1.3, sz=0.7, sub=1)
            lp_cone("doigt", (s * 0.66, -0.95, 0.44), (s * 0.56, -1.22, 0.42), 0.07, "lp_brun", n=4)
            lp_cone("doigt2", (s * 0.52, -0.93, 0.42), (s * 0.5, -1.16, 0.4), 0.05, "lp_brun", n=4)
    with Piece("queue", (0, 0.5, 0.36)):
        pts = [V((0, 0.5, 0.36)), V((0, 0.82, 0.62)), V((0, 0.86, 0.98)), V((0, 0.62, 1.26)), V((0, 0.28, 1.36))]
        for k, (a, b) in enumerate(zip(pts, pts[1:])):
            lp_tube("anneau", a, b, 0.11 - k * 0.013, "lp_orange" if k % 2 else "lp_brun", n=6)
        lp_boule("venin", (0, 0.2, 1.36), 0.12, "lp_vert", sub=1)
        lp_cone("dard", (0, 0.14, 1.32), (0, -0.08, 1.12), 0.05, "lp_oeil", n=4)


def squelette():
    """squelette des neiges : os, casque cabossé, bouclier, hache rouillée"""
    with Piece("corps", (0, 0, 0.72)):
        lp_tube("colonne", (0, 0.02, 0.66), (0, 0.02, 1.2), 0.05, "lp_creme", n=5)
        lp_bloc("bassin", (0, 0, 0.7), (0.3, 0.16, 0.12), "lp_creme", effile=0.8)
        for k in range(3):
            lp_bloc("cote", (0, -0.02, 0.9 + k * 0.11), (0.36 + k * 0.03, 0.22, 0.055), "lp_creme")
        lp_bloc("haillon", (0, -0.1, 0.6), (0.26, 0.03, 0.26), "lp_rouge", rot=(0.1, 0, 0.05))
        lp_bloc("epaules", (0, 0, 1.22), (0.52, 0.12, 0.08), "lp_creme")
    with Piece("tete", (0, 0, 1.26)):
        lp_boule("crane", (0, -0.02, 1.46), 0.2, "lp_creme", sz=1.05, sub=1)
        lp_bloc("machoire", (0, -0.09, 1.29), (0.2, 0.16, 0.08), "lp_creme")
        for s in (-1, 1):
            lp_boule("orbite", (s * 0.08, -0.18, 1.47), 0.058, "lp_noir", sy=0.5, sub=1)
            lp_boule("lueur", (s * 0.08, -0.205, 1.47), 0.024, "lp_magie", sub=1)
            lp_cone("corne", (s * 0.18, 0, 1.58), (s * 0.36, -0.03, 1.78), 0.05, "lp_brun", n=4)
        lp_cone("casque", (0, 0, 1.53), (0, 0, 1.76), 0.225, "lp_gris", n=7, r2=0.09)
    for s, c in ((-1, "g"), (1, "d")):
        with Piece("bras_" + c, (s * 0.27, 0, 1.2)):
            lp_tube("humerus", (s * 0.27, 0, 1.2), (s * 0.36, 0, 0.95), 0.036, "lp_creme", n=4)
            lp_tube("radius", (s * 0.36, 0, 0.95), (s * 0.38, -0.12, 0.72), 0.03, "lp_creme", n=4)
            lp_boule("main", (s * 0.38, -0.14, 0.7), 0.05, "lp_creme", sub=1)
            if s > 0:
                lp_tube("manche", (0.38, -0.14, 0.42), (0.38, -0.14, 1.12), 0.028, "lp_brun", n=5)
                lp_bloc("fer", (0.38, -0.28, 1.02), (0.05, 0.26, 0.24), "lp_gris", effile=0.7)
            else:
                lp_cone("bouclier", (-0.42, -0.2, 0.78), (-0.44, -0.26, 0.78), 0.27, "lp_brun", n=8, r2=0.24)
                lp_boule("umbo", (-0.44, -0.27, 0.78), 0.07, "lp_gris", sub=1)
        with Piece("pied_" + c, (s * 0.11, 0, 0.66)):
            lp_tube("femur", (s * 0.11, 0, 0.66), (s * 0.12, -0.03, 0.36), 0.04, "lp_creme", n=4)
            lp_tube("tibia", (s * 0.12, -0.03, 0.36), (s * 0.12, 0.02, 0.07), 0.034, "lp_creme", n=4)
            lp_bloc("pied", (s * 0.12, -0.05, 0.035), (0.1, 0.22, 0.07), "lp_creme")


def epouvantail():
    """épouvantail des champs : sac cousu, chapeau crevé, faux"""
    with Piece("corps", (0, 0, 0.45)):
        lp_tube("piquet", (0, 0, 0.0), (0, 0, 0.75), 0.06, "lp_brun", n=5)
        lp_cone("manteau", (0, 0, 0.5), (0, 0, 1.25), 0.34, "lp_bleu_nuit", n=6, r2=0.2)
        for k in range(7):
            a = k * 0.9
            lp_cone("paille", (math.cos(a) * 0.22, math.sin(a) * 0.22, 0.55), (math.cos(a) * 0.4, math.sin(a) * 0.4, 0.25), 0.05, "lp_jaune", n=3)
        lp_bloc("piece", (0.1, -0.27, 0.85), (0.16, 0.04, 0.18), "lp_rouge", rot=(0.15, 0.2, 0))
    with Piece("tete", (0, 0, 1.24)):
        lp_boule("sac", (0, 0, 1.45), 0.24, "lp_creme", sz=1.1, sub=1, bruit=0.08, graine=5)
        lp_cone("bord", (0, 0, 1.6), (0, 0, 1.64), 0.42, "lp_brun", n=8, r2=0.4)
        lp_cone("chapeau", (0, 0, 1.63), (0.14, 0.1, 2.05), 0.22, "lp_brun", n=6)
        for s in (-1, 1):
            lp_boule("oeil", (s * 0.09, -0.21, 1.5), 0.05, "lp_braise", sy=0.5, sub=1)
        for k in range(5):
            lp_bloc("couture", (-0.12 + k * 0.06, -0.225, 1.36 + abs(k - 2) * 0.02), (0.015, 0.03, 0.07), "lp_noir")
    for s, c in ((-1, "g"), (1, "d")):
        with Piece("bras_" + c, (s * 0.2, 0, 1.18)):
            lp_tube("manche", (s * 0.2, 0, 1.18), (s * 0.72, -0.05, 1.12), 0.08, "lp_bleu_nuit", n=5)
            for k in range(3):
                lp_cone("paille", (s * 0.7, -0.05, 1.12), (s * 0.92, -0.05 + (k - 1) * 0.09, 1.06), 0.04, "lp_jaune", n=3)
            if s > 0:
                lp_tube("hampe", (0.74, -0.08, 0.35), (0.74, -0.08, 1.75), 0.03, "lp_brun", n=5)
                lp_cone("faux", (0.74, -0.1, 1.7), (0.74, -0.85, 1.42), 0.09, "lp_gris", n=3)


def gardien():
    """gardien de sanctuaire (boss) : statue de pierre fendue, cœur de cristal, mousse, épée brisée"""
    with Piece("corps", (0, 0, 1.0)):
        lp_bloc("bassin", (0, 0, 1.0), (0.8, 0.55, 0.4), "lp_gris", effile=0.9)
        lp_bloc("torse", (0, 0, 1.75), (1.3, 0.75, 1.15), "lp_gris", effile=1.15)
        lp_boule("coeur", (0, -0.4, 1.8), 0.24, "lp_cristal", sub=1)
        for k in range(6):
            a = k * 1.05
            lp_bloc("eclat", (math.cos(a) * 0.36, -0.4, 1.8 + math.sin(a) * 0.36), (0.16, 0.12, 0.1), "lp_noir", rot=(0, -a, 0))
        lp_boule("mousse", (0.4, 0.1, 2.32), 0.36, "lp_vert_fonce", sz=0.35, sub=1, bruit=0.2, graine=4)
        lp_boule("mousse2", (-0.45, 0.25, 1.5), 0.25, "lp_vert_fonce", sy=0.6, sub=1, bruit=0.2, graine=6)
    with Piece("tete", (0, -0.05, 2.35)):
        lp_bloc("tete", (0, -0.1, 2.62), (0.5, 0.5, 0.52), "lp_gris", effile=0.85)
        lp_bloc("fente", (0, -0.36, 2.64), (0.36, 0.06, 0.08), "lp_magie")
        lp_bloc("cimier", (0, 0, 3.0), (0.12, 0.6, 0.36), "lp_noir", effile=0.7)
        for s in (-1, 1):
            lp_cone("corne", (s * 0.24, -0.05, 2.75), (s * 0.62, -0.15, 3.1), 0.09, "lp_noir", n=4)
    for s, c in ((-1, "g"), (1, "d")):
        with Piece("bras_" + c, (s * 0.8, 0, 2.15)):
            lp_boule("epaule", (s * 0.86, 0, 2.18), 0.36, "lp_noir", sub=1, bruit=0.1, graine=s)
            lp_bloc("bras", (s * 0.95, 0, 1.7), (0.36, 0.4, 0.7), "lp_gris")
            lp_bloc("avant", (s * 0.98, -0.08, 1.12), (0.46, 0.5, 0.62), "lp_gris", effile=0.85)
            lp_boule("poing", (s * 0.98, -0.12, 0.76), 0.28, "lp_noir", sub=1)
            if s > 0:
                lp_bloc("lame", (0.98, -1.0, 0.76), (0.1, 1.7, 0.36), "lp_gris")
                lp_bloc("rune", (0.98, -0.95, 0.76), (0.12, 1.1, 0.07), "lp_magie")
        with Piece("pied_" + c, (s * 0.28, 0, 0.9)):
            lp_bloc("cuisse", (s * 0.3, 0, 0.66), (0.4, 0.44, 0.5), "lp_gris")
            lp_bloc("pied", (s * 0.32, -0.06, 0.22), (0.5, 0.64, 0.44), "lp_noir", effile=0.85)


def gemme():
    """gemme d'expérience que lâchent les monstres"""
    with Piece("corps", (0, 0, 0.0)):
        lp_cone("haut", (0, 0, 0.0), (0, 0, 0.12), 0.07, "lp_cyan", n=4)
        lp_cone("bas", (0, 0, 0.0), (0, 0, -0.08), 0.07, "lp_cyan", n=4)


CREATURES = [heros_mage, gobelin, champignon, oeil_volant, cristallin, slime, loup, scorpion, squelette, epouvantail, gardien, gemme]

os.makedirs(OUT, exist_ok=True)
for fn in CREATURES:
    if os.environ.get("SEUL") and fn.__name__ not in os.environ["SEUL"].split(","):
        continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats_lp()
    PARTS.clear()
    PIECES.clear()
    fn()
    objs = list(PIECES.values())
    exporter(objs, os.path.join(OUT, fn.__name__ + ".glb"))
    print("LOWPOLY", fn.__name__, len(objs), "pièces", sum(len(o.data.polygons) for o in objs), "faces")
    if RENDUS and fn.__name__ != "gemme":
        os.makedirs(RENDUS, exist_ok=True)
        mn, mx = boite_englobante(objs)
        studio(taille=(700, 700), echantillons=32)
        centre = (mn + mx) * 0.5
        camera(centre, max((mx - mn).length, 0.5) * 2.1, (mx - mn).z * 0.35, angle_deg=-30.0, focale=50)
        rendre(os.path.join(RENDUS, "lowpoly_" + fn.__name__ + ".png"))
