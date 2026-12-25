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


def sanglier():
    """sanglier furieux : épaules énormes, crinière hérissée, défenses, petit derrière"""
    with Piece("corps", (0, 0, 0.55)):
        lp_boule("epaules", (0, -0.2, 0.68), 0.42, "lp_brun", sx=0.9, sy=1.0, sub=1, bruit=0.08, graine=1)
        lp_boule("croupe", (0, 0.36, 0.56), 0.3, "lp_brun", sx=0.85, sy=1.3, sub=1, bruit=0.06, graine=2)
        for k in range(7):
            y = -0.52 + k * 0.17
            lp_cone("crin", (0, y, 0.98 - k * 0.05), (0, y + 0.14, 1.34 - k * 0.085), 0.09, "lp_noir", n=4)
        for s in (-1, 1):
            lp_bloc("boue", (s * 0.3, 0.1, 0.38), (0.16, 0.5, 0.12), "lp_ecorce_f", rot=(0, s * 0.5, 0))
    with Piece("tete", (0, -0.5, 0.68)):
        lp_cone("hure", (0, -0.46, 0.7), (0, -1.02, 0.5), 0.29, "lp_brun", n=6, r2=0.13)
        lp_cone("groin", (0, -1.0, 0.51), (0, -1.1, 0.48), 0.14, "lp_rose", n=6, r2=0.13)
        for s in (-1, 1):
            lp_bloc("narine", (s * 0.05, -1.11, 0.48), (0.04, 0.02, 0.06), "lp_noir")
            lp_cone("defense", (s * 0.13, -0.88, 0.45), (s * 0.27, -1.08, 0.56), 0.055, "lp_os", n=5, r2=0.035)
            lp_cone("pointe", (s * 0.265, -1.07, 0.55), (s * 0.24, -1.1, 0.84), 0.037, "lp_os", n=5)
            lp_bloc("oeil", (s * 0.17, -0.77, 0.76), (0.04, 0.08, 0.05), "lp_braise", rot=(0.4, 0, 0))
            lp_cone("oreille", (s * 0.18, -0.5, 0.88), (s * 0.34, -0.42, 1.12), 0.09, "lp_noir", n=4)
    with Piece("queue", (0, 0.72, 0.62)):
        lp_cone("queue", (0, 0.72, 0.62), (0.05, 0.95, 0.8), 0.03, "lp_brun", n=4, r2=0.02)
        lp_boule("toupet", (0.05, 0.97, 0.83), 0.06, "lp_noir", sub=0)
    for nom, y in (("patte_a", -0.3), ("patte_ar", 0.45)):
        for s, c in ((-1, "g"), (1, "d")):
            with Piece(nom + c, (s * 0.22, y, 0.45)):
                lp_cone("cuisse", (s * 0.22, y, 0.48), (s * 0.22, y, 0.12), 0.12, "lp_brun", n=5, r2=0.06)
                lp_bloc("sabot", (s * 0.22, y - 0.03, 0.06), (0.12, 0.16, 0.12), "lp_noir", effile=0.8)


def souche():
    """souche hargneuse : on dirait un vieux tronc coupé… jusqu'à ce qu'elle ouvre les yeux"""
    with Piece("corps", (0, 0, 0.2)):
        lp_cone("tronc", (0, 0, 0.14), (0, 0, 0.8), 0.36, "lp_ecorce", n=9, r2=0.29)
        for k in range(7):
            a = k / 7 * math.tau + 0.2
            lp_cone("racine", (math.cos(a) * 0.26, math.sin(a) * 0.26, 0.3), (math.cos(a) * 0.56, math.sin(a) * 0.56, 0.1), 0.1, "lp_ecorce", n=4)
            if k % 2:
                lp_bloc("strie", (math.cos(a) * 0.32, math.sin(a) * 0.32, 0.55), (0.05, 0.05, 0.4), "lp_ecorce_f", rot=(0, 0, a))
        lp_boule("mousse", (0.24, 0.12, 0.74), 0.15, "lp_feuille", sz=0.5, sub=1, bruit=0.2, graine=3)
        for s in (-1, 1):
            lp_bloc("orbite", (s * 0.12, -0.3, 0.6), (0.15, 0.09, 0.12), "lp_ecorce_f", rot=(0, s * -0.35, 0))
            lp_bloc("oeil", (s * 0.12, -0.35, 0.59), (0.08, 0.03, 0.05), "lp_oeil", rot=(0, s * -0.35, 0))
        lp_bloc("bouche", (0, -0.32, 0.38), (0.34, 0.08, 0.13), "lp_noir")
        for k in range(5):
            lp_cone("dent", (-0.13 + k * 0.065, -0.36, 0.32 if k % 2 else 0.44), (-0.13 + k * 0.065, -0.37, 0.4 if k % 2 else 0.36), 0.03, "lp_creme", n=3)
    with Piece("tete", (0, 0, 0.8)):
        lp_cone("coupe", (0, 0, 0.79), (0, 0, 0.84), 0.31, "lp_ecorce", n=9, r2=0.3)
        lp_cone("bois", (0, 0, 0.835), (0, 0, 0.86), 0.25, "lp_sable", n=9, r2=0.25)
        lp_cone("cerne", (0, 0, 0.86), (0, 0, 0.868), 0.14, "lp_brun", n=9, r2=0.14)
        lp_cone("pousse", (0.03, 0, 0.86), (0.08, 0, 1.12), 0.025, "lp_vert", n=4, r2=0.015)
        for s in (-1, 1):
            lp_boule("feuille", (0.08 + s * 0.09, 0, 1.14), 0.09, "lp_feuille", sy=0.5, sz=0.35, sub=0)
    for s, n in ((-1, "g"), (1, "d")):
        with Piece("bras_" + n, (s * 0.28, 0, 0.62)):
            lp_cone("branche", (s * 0.26, 0, 0.62), (s * 0.58, -0.04, 0.46), 0.075, "lp_ecorce", n=5, r2=0.055)
            lp_cone("avant", (s * 0.57, -0.04, 0.47), (s * 0.66, -0.2, 0.2), 0.06, "lp_ecorce", n=5, r2=0.045)
            for k in range(3):
                lp_cone("griffe", (s * 0.66, -0.2, 0.2), (s * (0.6 + k * 0.08), -0.32, 0.06), 0.035, "lp_ecorce_f", n=4)
            lp_boule("feuille", (s * 0.5, 0.05, 0.6), 0.08, "lp_feuille", sz=0.5, sub=0)
        with Piece("pied_" + n, (s * 0.16, 0, 0.18)):
            lp_cone("racine", (s * 0.16, 0, 0.2), (s * 0.2, -0.1, 0.02), 0.12, "lp_ecorce_f", n=5, r2=0.08)


def crapaud():
    """crapaud des marais : goitre qui gonfle, gros yeux, pustules, bouche immense"""
    with Piece("corps", (0, 0.05, 0.35)):
        lp_boule("dos", (0, 0.1, 0.46), 0.42, "lp_boue", sx=1.05, sy=1.1, sz=0.82, sub=2, bruit=0.03, graine=1)
        rnd = random.Random(8)
        for k in range(11):
            a, e = rnd.uniform(0, math.pi), rnd.uniform(0.3, 1.1)
            lp_boule("pustule", (math.cos(a) * math.cos(e) * 0.44, 0.1 + math.sin(a) * math.cos(e) * 0.46, 0.46 + math.sin(e) * 0.34), rnd.uniform(0.045, 0.075), "lp_acide" if k % 3 == 0 else "lp_vert_fonce", sub=0)
    with Piece("tete", (0, -0.22, 0.5)):
        lp_boule("crane", (0, -0.34, 0.58), 0.36, "lp_boue", sx=1.12, sy=0.85, sz=0.6, sub=2)
        lp_bloc("bouche", (0, -0.46, 0.5), (0.68, 0.36, 0.035), "lp_noir")
        for s in (-1, 1):
            lp_boule("paupiere", (s * 0.22, -0.34, 0.8), 0.14, "lp_boue", sub=1)
            lp_boule("oeil", (s * 0.23, -0.4, 0.82), 0.115, "lp_or", sub=1)
            lp_bloc("pupille", (s * 0.235, -0.505, 0.82), (0.14, 0.03, 0.035), "lp_noir")
    with Piece("echarpe", (0, -0.4, 0.4)):
        lp_boule("goitre", (0, -0.42, 0.36), 0.25, "lp_creme", sx=1.15, sy=0.8, sz=0.65, sub=1)
    for s, c in ((-1, "g"), (1, "d")):
        with Piece("patte_a" + c, (s * 0.32, -0.25, 0.32)):
            lp_cone("bras", (s * 0.32, -0.22, 0.34), (s * 0.44, -0.38, 0.06), 0.09, "lp_boue", n=5, r2=0.065)
            for k in range(3):
                lp_bloc("doigt", (s * (0.38 + k * 0.07), -0.47, 0.03), (0.05, 0.16, 0.05), "lp_vert_fonce", rot=(0, 0, s * (k - 1) * -0.4))
        with Piece("patte_ar" + c, (s * 0.36, 0.32, 0.32)):
            lp_boule("cuisse", (s * 0.44, 0.3, 0.3), 0.2, "lp_boue", sx=0.7, sy=1.2, sub=1)
            lp_bloc("palme", (s * 0.52, 0.12, 0.04), (0.2, 0.4, 0.07), "lp_vert_fonce", effile=0.7)


def cactus():
    """cactus danseur : chapeau de paille, fleur, moustache, maracas au bout des bras"""
    with Piece("corps", (0, 0, 0.25)):
        lp_cone("tronc", (0, 0, 0.2), (0, 0, 1.12), 0.25, "lp_vert", n=8, r2=0.27)
        for k in range(8):
            a = (k + 0.5) / 8 * math.tau
            lp_bloc("cote", (math.cos(a) * 0.245, math.sin(a) * 0.245, 0.66), (0.05, 0.05, 0.88), "lp_vert_fonce", rot=(0, 0, a))
            for z in (0.4, 0.72, 1.0):
                lp_cone("epine", (math.cos(a) * 0.26, math.sin(a) * 0.26, z), (math.cos(a) * 0.4, math.sin(a) * 0.4, z + 0.05), 0.02, "lp_creme", n=3)
    with Piece("tete", (0, 0, 1.12)):
        lp_boule("crane", (0, 0, 1.18), 0.28, "lp_vert", sz=0.85, sub=1)
        for s in (-1, 1):
            oeil("oeil", (s * 0.1, -0.24, 1.2), 0.055, fache=0.45, cote=-s)
            lp_cone("moustache", (s * 0.01, -0.29, 1.08), (s * 0.2, -0.27, 1.12), 0.045, "lp_noir", n=4)
        lp_cone("bord", (0, 0, 1.36), (0, 0, 1.4), 0.46, "lp_sable", n=10, r2=0.5)
        lp_cone("calotte", (0, 0, 1.38), (0, 0, 1.66), 0.24, "lp_sable", n=8, r2=0.13)
        lp_cone("ruban", (0, 0, 1.4), (0, 0, 1.47), 0.245, "lp_rouge", n=8, r2=0.225)
        lp_boule("fleur", (0.2, -0.16, 1.5), 0.08, "lp_rose", sub=0)
    for s, n in ((-1, "g"), (1, "d")):
        with Piece("bras_" + n, (s * 0.24, 0, 0.78)):
            lp_cone("bras", (s * 0.22, 0, 0.78), (s * 0.5, 0, 0.74), 0.09, "lp_vert", n=6, r2=0.1)
            lp_cone("avant", (s * 0.48, 0, 0.72), (s * 0.52, -0.02, 1.02), 0.1, "lp_vert", n=6, r2=0.09)
            lp_tube("manche", (s * 0.52, -0.02, 1.0), (s * 0.54, -0.04, 1.2), 0.025, "lp_brun", n=4)
            lp_boule("maraca", (s * 0.55, -0.05, 1.29), 0.11, "lp_rouge", sz=1.25, sub=1)
            lp_cone("raie", (s * 0.55, -0.05, 1.27), (s * 0.55, -0.05, 1.31), 0.113, "lp_jaune", n=8, r2=0.113)
        with Piece("pied_" + n, (s * 0.13, 0, 0.24)):
            lp_cone("pied", (s * 0.13, -0.02, 0.0), (s * 0.13, 0, 0.26), 0.13, "lp_vert_fonce", n=6, r2=0.1)


def bonhomme():
    """bonhomme de givre : boules de neige, carotte, bras en brindilles, seau rouillé, sourire en charbon"""
    with Piece("corps", (0, 0, 0.3)):
        lp_boule("bas", (0, 0, 0.36), 0.4, "lp_blanc", sz=0.88, sub=2, bruit=0.03, graine=1)
        lp_boule("milieu", (0, 0, 0.84), 0.29, "lp_blanc", sub=2, bruit=0.03, graine=2)
        for z in (0.74, 0.86, 0.97):
            lp_boule("bouton", (0, -0.29, z), 0.035, "lp_noir", sub=0)
        lp_cone("echarpe", (0, 0, 1.03), (0, 0, 1.14), 0.23, "lp_rouge", n=8, r2=0.21)
        lp_bloc("pan", (0.14, -0.24, 0.92), (0.11, 0.05, 0.32), "lp_rouge", rot=(-0.15, 0.15, 0))
        for k in range(5):
            a = k / 5 * math.tau
            lp_cone("stalactite", (math.cos(a) * 0.24, math.sin(a) * 0.24, 0.68), (math.cos(a) * 0.3, math.sin(a) * 0.3, 0.5), 0.045, "lp_glace", n=4)
    with Piece("tete", (0, 0, 1.12)):
        lp_boule("tete", (0, 0, 1.3), 0.23, "lp_blanc", sub=2, bruit=0.02, graine=3)
        lp_cone("nez", (0, -0.2, 1.3), (0, -0.5, 1.27), 0.05, "lp_orange", n=5)
        for s in (-1, 1):
            lp_boule("oeil", (s * 0.085, -0.2, 1.38), 0.038, "lp_magie", sub=0)
            lp_bloc("sourcil", (s * 0.09, -0.21, 1.44), (0.11, 0.03, 0.03), "lp_brun", rot=(0, s * -0.4, 0))
        for k in range(5):
            a = -0.9 + k * 0.45
            lp_boule("dent", (math.sin(a) * 0.12, -0.21 + abs(a) * 0.02, 1.215 - math.cos(a) * 0.03 + abs(a) * 0.02), 0.022, "lp_noir", sub=0)
        lp_cone("seau", (0.02, 0.02, 1.47), (0.05, 0.05, 1.75), 0.2, "lp_gris", n=8, r2=0.15)
        lp_cone("cercle", (0.02, 0.02, 1.47), (0.022, 0.022, 1.51), 0.22, "lp_automne", n=8, r2=0.21)
    for s, n in ((-1, "g"), (1, "d")):
        with Piece("bras_" + n, (s * 0.26, 0, 0.92)):
            lp_cone("branche", (s * 0.24, 0, 0.92), (s * 0.68, -0.06, 1.05), 0.035, "lp_ecorce", n=4, r2=0.025)
            for k in range(3):
                lp_cone("doigt", (s * 0.66, -0.06, 1.05), (s * (0.76 + 0.03 * k), -0.12 + 0.06 * k, 1.0 + k * 0.1), 0.018, "lp_ecorce", n=3)


def tortue():
    """tortue volcan : carapace de basalte, cratère et coulées de lave, bec"""
    with Piece("corps", (0, 0, 0.4)):
        lp_cone("carapace", (0, 0.05, 0.32), (0, 0.05, 0.8), 0.72, "lp_noir", n=9, r2=0.42)
        lp_cone("volcan", (0, 0.05, 0.78), (0, 0.05, 1.18), 0.42, "lp_gris", n=8, r2=0.2)
        lp_cone("cratere", (0, 0.05, 1.15), (0, 0.05, 1.2), 0.16, "lp_lave", n=8, r2=0.15)
        lp_cone("ventre", (0, 0.05, 0.24), (0, 0.05, 0.34), 0.6, "lp_sable", n=9, r2=0.7)
        for k in range(6):
            a = k / 6 * math.tau + 0.3
            c, s_ = math.cos(a), math.sin(a)
            lp_tube("lave", (c * 0.2, 0.05 + s_ * 0.2, 1.16), (c * 0.44, 0.05 + s_ * 0.44, 0.8), 0.035, "lp_lave", n=4)
            if k % 2:
                lp_tube("lave", (c * 0.44, 0.05 + s_ * 0.44, 0.8), (c * 0.7, 0.05 + s_ * 0.7, 0.42), 0.03, "lp_lave", n=4)
            a += 0.5
            lp_boule("ecaille", (math.cos(a) * 0.58, 0.05 + math.sin(a) * 0.58, 0.58), 0.17, "lp_gris", sz=0.8, sub=0)
    with Piece("tete", (0, -0.6, 0.42)):
        lp_tube("cou", (0, -0.52, 0.4), (0, -0.86, 0.5), 0.14, "lp_sable", n=6)
        lp_boule("tete", (0, -0.98, 0.56), 0.21, "lp_sable", sy=1.15, sz=0.85, sub=1)
        lp_cone("bec", (0, -1.1, 0.53), (0, -1.28, 0.44), 0.12, "lp_noir", n=4)
        for s in (-1, 1):
            lp_bloc("oeil", (s * 0.16, -1.06, 0.64), (0.05, 0.08, 0.05), "lp_braise", rot=(0.3, 0, 0))
            lp_bloc("sourcil", (s * 0.15, -1.04, 0.71), (0.12, 0.2, 0.06), "lp_brun", rot=(0.35, 0, 0))
    with Piece("queue", (0, 0.7, 0.36)):
        lp_cone("queue", (0, 0.68, 0.36), (0, 1.05, 0.2), 0.1, "lp_sable", n=5)
    for nom, y in (("patte_a", -0.38), ("patte_ar", 0.46)):
        for s, c in ((-1, "g"), (1, "d")):
            with Piece(nom + c, (s * 0.46, y, 0.34)):
                lp_cone("patte", (s * 0.46, y, 0.38), (s * 0.58, y - 0.02, 0.0), 0.17, "lp_sable", n=6, r2=0.15)
                for k in range(3):
                    lp_cone("griffe", (s * 0.58 + (k - 1) * 0.08, y - 0.12, 0.05), (s * 0.58 + (k - 1) * 0.09, y - 0.24, 0.02), 0.03, "lp_noir", n=3)


def feu_follet():
    """feu follet : flamme turquoise coiffée d'un masque de bois, petites mains de braise"""
    with Piece("corps", (0, 0, 0.95)):
        lp_boule("coeur", (0, 0, 0.98), 0.25, "lp_follet", sz=1.05, sub=1)
        lp_cone("bas", (0, 0, 0.86), (0.05, 0.1, 0.42), 0.19, "lp_follet", n=6)
    with Piece("tete", (0, 0, 1.05)):
        for k, (x, y, h, r) in enumerate(((0, 0.03, 0.62, 0.17), (-0.13, 0.05, 0.42, 0.11), (0.14, 0.04, 0.46, 0.11), (0.02, 0.15, 0.4, 0.1))):
            lp_cone("flamme", (x, y, 1.08), (x * 1.6 + 0.04, y + 0.1, 1.08 + h), r, "lp_follet", n=5)
    with Piece("echarpe", (0, -0.2, 1.0)):
        lp_boule("masque", (0, -0.2, 1.0), 0.23, "lp_creme", sy=0.4, sz=1.15, sub=1)
        for s in (-1, 1):
            lp_bloc("oeil", (s * 0.085, -0.29, 1.06), (0.1, 0.05, 0.05), "lp_noir", rot=(0, s * -0.45, 0))
            lp_bloc("trait", (s * 0.12, -0.27, 0.92), (0.03, 0.04, 0.16), "lp_rouge")
            lp_cone("corne", (s * 0.1, -0.2, 1.2), (s * 0.2, -0.24, 1.42), 0.045, "lp_rouge", n=4)
        lp_bloc("bouche", (0, -0.29, 0.87), (0.13, 0.04, 0.03), "lp_noir")
    for s, n in ((-1, "g"), (1, "d")):
        with Piece("bras_" + n, (s * 0.34, 0, 0.92)):
            lp_boule("main", (s * 0.42, -0.06, 0.88), 0.085, "lp_follet", sub=0)
            lp_cone("trainee", (s * 0.42, -0.04, 0.88), (s * 0.46, 0.16, 0.84), 0.06, "lp_follet", n=4)


def corbeau():
    """corbeau pillard : grand bec, houppe ébouriffée, œil fou, foulard volé"""
    with Piece("corps", (0, 0, 1.0)):
        lp_boule("corps", (0, 0.05, 1.0), 0.23, "lp_noir", sy=1.45, sz=0.95, sub=1)
        lp_cone("foulard", (0, -0.2, 1.05), (0, -0.26, 1.14), 0.17, "lp_rouge", n=7, r2=0.15)
        lp_cone("pan", (0.05, -0.27, 1.02), (0.1, -0.3, 0.8), 0.07, "lp_rouge", n=3)
    with Piece("tete", (0, -0.24, 1.14)):
        lp_boule("tete", (0, -0.33, 1.24), 0.17, "lp_noir", sub=1)
        lp_cone("bec_h", (0, -0.44, 1.24), (0, -0.82, 1.13), 0.085, "lp_or", n=4)
        lp_cone("bec_b", (0, -0.44, 1.18), (0, -0.7, 1.1), 0.05, "lp_orange", n=4)
        for s in (-1, 1):
            lp_boule("oeil", (s * 0.11, -0.43, 1.29), 0.06, "lp_blanc", sub=1)
            lp_boule("iris", (s * 0.135, -0.475, 1.29), 0.028, "lp_rouge", sub=0)
        for k in range(3):
            lp_cone("houppe", (0, -0.3 + k * 0.05, 1.38), ((k - 1) * 0.08, -0.16 + k * 0.06, 1.56), 0.045, "lp_noir", n=3)
    for s, n in ((-1, "g"), (1, "d")):
        with Piece("aile_" + n, (s * 0.18, 0, 1.08)):
            for k in range(5):
                a = math.radians(-8 + k * 17)
                L = 0.82 - k * 0.1
                lp_bloc("plume", (s * (0.2 + math.cos(a) * L * 0.5), 0.02 + math.sin(a) * L * 0.5, 1.08 - k * 0.008), (L, 0.16, 0.025), "lp_noir" if k % 2 == 0 else "lp_gris", rot=(0, 0, s * a))
    with Piece("queue", (0, 0.32, 1.0)):
        for k in range(3):
            lp_bloc("plume", ((k - 1) * 0.08, 0.5, 0.99), (0.09, 0.4, 0.025), "lp_noir", rot=(0.1, 0, (1 - k) * 0.22))
    for s, n in ((-1, "g"), (1, "d")):
        with Piece("pied_" + n, (s * 0.08, 0.05, 0.84)):
            lp_tube("patte", (s * 0.08, 0.05, 0.84), (s * 0.08, 0.0, 0.64), 0.02, "lp_or", n=4)
            for k in range(3):
                lp_cone("serre", (s * 0.08, 0.0, 0.65), (s * 0.08 + (k - 1) * 0.07, -0.1, 0.6), 0.018, "lp_or", n=3)


def chauve_souris():
    """chauve-souris des galeries : oreilles démesurées, petit corps rond, ailes déchirées"""
    with Piece("corps", (0, 0, 1.0)):
        lp_boule("corps", (0, 0, 1.0), 0.22, "lp_violet", sy=0.95, sz=1.15, sub=1)
        lp_boule("ventre", (0, -0.1, 0.96), 0.16, "lp_creme", sy=0.8, sz=1.1, sub=1)
        for s in (-1, 1):
            lp_cone("patte", (s * 0.08, 0, 0.8), (s * 0.1, -0.04, 0.68), 0.03, "lp_noir", n=4)
    with Piece("tete", (0, -0.04, 1.18)):
        lp_boule("tete", (0, -0.08, 1.3), 0.19, "lp_violet", sx=1.1, sub=1)
        for s in (-1, 1):
            lp_cone("oreille", (s * 0.12, -0.04, 1.42), (s * 0.3, 0.02, 1.82), 0.12, "lp_violet", n=4)
            lp_cone("pavillon", (s * 0.13, -0.09, 1.44), (s * 0.28, -0.04, 1.74), 0.075, "lp_rose", n=4)
            lp_boule("oeil", (s * 0.085, -0.245, 1.33), 0.05, "lp_oeil", sy=0.5, sub=1)
            lp_cone("croc", (s * 0.045, -0.26, 1.2), (s * 0.045, -0.28, 1.1), 0.02, "lp_blanc", n=4)
        lp_boule("museau", (0, -0.27, 1.24), 0.05, "lp_rose", sub=0)
    for s, n in ((-1, "g"), (1, "d")):
        with Piece("aile_" + n, (s * 0.16, 0, 1.08)):
            lp_aile("voile", (s * 0.16, 0.02, 1.02), s, "lp_bleu_nuit", envergure=0.92)
            for k in range(3):
                a = math.radians(-20 + k * 35)
                lp_cone("doigt", (s * 0.16, 0.0, 1.08), (s * (0.16 + math.cos(a) * 0.86), 0.0, 1.1 + math.sin(a) * 0.72), 0.026, "lp_violet", n=4, r2=0.01)


def araignee():
    """araignée des givres : gros abdomen rayé, huit yeux, pattes en compas"""
    with Piece("corps", (0, 0, 0.5)):
        lp_boule("thorax", (0, -0.05, 0.52), 0.27, "lp_encre_c", sy=1.05, sz=0.8, sub=1)
        lp_boule("abdomen", (0, 0.5, 0.68), 0.42, "lp_encre_c", sy=1.15, sz=0.95, sub=2, bruit=0.03, graine=4)
        for k in range(3):
            lp_bloc("raie", (0, 0.36 + k * 0.17, 1.03 - k * 0.045), (0.42 - k * 0.1, 0.07, 0.09), "lp_glace", rot=(-0.25 * k, 0, 0))
        lp_cone("filiere", (0, 0.92, 0.66), (0, 1.08, 0.6), 0.09, "lp_glace", n=5)
    with Piece("tete", (0, -0.28, 0.54)):
        lp_boule("tete", (0, -0.38, 0.56), 0.19, "lp_encre_c", sub=1)
        for s in (-1, 1):
            for k, (x, z, r) in enumerate(((0.06, 0.64, 0.055), (0.145, 0.66, 0.038), (0.05, 0.54, 0.028), (0.12, 0.555, 0.024))):
                lp_boule("oeil", (s * x, -0.53 + 0.02 * k, z), r, "lp_rubis", sub=1)
            lp_cone("chelicere", (s * 0.07, -0.5, 0.48), (s * 0.05, -0.62, 0.28), 0.05, "lp_glace", n=4)
    for k in range(4):
        for s, n in ((-1, "g"), (1, "d")):
            y = -0.22 + k * 0.12
            a = math.radians(-48 + k * 32)
            dx, dy = math.cos(a), math.sin(a)
            with Piece("patte%d_%s" % (k, n), (s * 0.18, y, 0.52)):
                g = (s * (0.18 + dx * 0.52), y + dy * 0.52, 0.98)
                b = (s * (0.18 + dx * 1.0), y + dy * 1.0, 0.0)
                lp_cone("cuisse", (s * 0.18, y, 0.52), g, 0.05, "lp_encre_c", n=5, r2=0.04)
                lp_cone("tibia", g, b, 0.042, "lp_encre_c", n=5, r2=0.012)
                lp_boule("genou", g, 0.055, "lp_glace", sub=0)


def taupe():
    """taupe minière : casque à lampe, lunettes, mains énormes, ceinture de dynamite"""
    with Piece("corps", (0, 0, 0.4)):
        lp_boule("corps", (0, 0.02, 0.5), 0.36, "lp_ecorce", sy=0.95, sz=1.15, sub=2, bruit=0.02, graine=3)
        lp_cone("salopette", (0, 0.02, 0.2), (0, 0.02, 0.5), 0.33, "lp_bleu", n=8, r2=0.37)
        for s in (-1, 1):
            lp_bloc("bretelle", (s * 0.16, -0.28, 0.62), (0.07, 0.09, 0.28), "lp_bleu", rot=(-0.25, 0, 0))
        for k in range(3):
            lp_tube("dynamite", (-0.12 + k * 0.12, -0.39, 0.3), (-0.12 + k * 0.12, -0.39, 0.5), 0.045, "lp_rouge", n=6)
    with Piece("tete", (0, -0.06, 0.8)):
        lp_boule("tete", (0, -0.08, 0.92), 0.25, "lp_ecorce", sub=1)
        lp_cone("museau", (0, -0.24, 0.9), (0, -0.52, 0.86), 0.13, "lp_ecorce", n=6, r2=0.06)
        lp_boule("nez", (0, -0.54, 0.86), 0.075, "lp_rose", sub=1)
        for s in (-1, 1):
            lp_tube("lunette", (s * 0.11, -0.25, 0.99), (s * 0.11, -0.33, 0.99), 0.085, "lp_or", n=8)
            lp_tube("verre", (s * 0.11, -0.33, 0.99), (s * 0.11, -0.345, 0.99), 0.065, "lp_noir", n=8)
            lp_bloc("dent", (s * 0.03, -0.4, 0.77), (0.05, 0.03, 0.09), "lp_blanc")
            for k in range(2):
                lp_tube("moustache", (s * 0.06, -0.48, 0.85 + k * 0.03), (s * 0.26, -0.5, 0.82 + k * 0.09), 0.008, "lp_noir", n=3)
        lp_cone("casque", (0, -0.05, 1.05), (0, -0.05, 1.27), 0.28, "lp_jaune", n=8, r2=0.14)
        lp_cone("bord", (0, -0.08, 1.03), (0, -0.08, 1.08), 0.34, "lp_jaune", n=8, r2=0.32)
        lp_tube("lampe", (0, -0.27, 1.15), (0, -0.36, 1.15), 0.075, "lp_gris", n=6)
        lp_tube("feu", (0, -0.36, 1.15), (0, -0.375, 1.15), 0.06, "lp_oeil", n=6)
    for s, n in ((-1, "g"), (1, "d")):
        with Piece("bras_" + n, (s * 0.32, 0, 0.62)):
            lp_cone("bras", (s * 0.32, 0, 0.62), (s * 0.5, -0.1, 0.44), 0.1, "lp_ecorce", n=5, r2=0.08)
            lp_boule("main", (s * 0.54, -0.14, 0.38), 0.15, "lp_rose", sy=0.6, sub=1)
            for k in range(4):
                lp_cone("griffe", (s * (0.44 + k * 0.07), -0.2, 0.34), (s * (0.43 + k * 0.08), -0.28, 0.16), 0.03, "lp_os", n=4)
        with Piece("pied_" + n, (s * 0.15, 0, 0.2)):
            lp_bloc("botte", (s * 0.16, -0.04, 0.09), (0.18, 0.3, 0.18), "lp_brun", effile=0.8)


def abeille():
    """abeille des blés : ronde, rayée, l'air vexé, dard trop grand pour elle"""
    with Piece("corps", (0, 0, 1.0)):
        lp_boule("thorax", (0, -0.02, 1.02), 0.2, "lp_jaune", sub=1)
        for k, (y, r, m) in enumerate(((0.16, 0.23, "lp_noir"), (0.29, 0.22, "lp_jaune"), (0.41, 0.17, "lp_noir"), (0.51, 0.11, "lp_jaune"))):
            lp_boule("anneau", (0, y, 1.0 - k * 0.035), r, m, sy=0.6, sub=1)
        for s in (-1, 1):
            for k in range(3):
                lp_tube("patte", (s * 0.1, -0.08 + k * 0.1, 0.86), (s * 0.17, -0.06 + k * 0.12, 0.7), 0.016, "lp_noir", n=4)
    with Piece("queue", (0, 0.52, 0.9)):
        lp_cone("dard", (0, 0.54, 0.9), (0, 0.9, 0.76), 0.065, "lp_noir", n=5)
        lp_boule("goutte", (0, 0.92, 0.75), 0.035, "lp_acide", sub=0)
    with Piece("tete", (0, -0.18, 1.04)):
        lp_boule("tete", (0, -0.28, 1.08), 0.18, "lp_jaune", sub=1)
        for s in (-1, 1):
            oeil("oeil", (s * 0.095, -0.41, 1.11), 0.07, fache=0.5, cote=-s)
            lp_cone("antenne", (s * 0.06, -0.3, 1.24), (s * 0.15, -0.42, 1.44), 0.018, "lp_noir", n=4, r2=0.012)
            lp_boule("bout", (s * 0.15, -0.43, 1.45), 0.035, "lp_noir", sub=0)
        lp_bloc("bouche", (0, -0.445, 0.985), (0.1, 0.03, 0.025), "lp_noir")
    for s, n in ((-1, "g"), (1, "d")):
        with Piece("aile_" + n, (s * 0.08, 0.02, 1.2)):
            lp_boule("grande", (s * 0.38, 0.08, 1.24), 0.3, "lp_glace", sy=0.55, sz=0.06, sub=1)
            lp_boule("petite", (s * 0.27, 0.27, 1.21), 0.19, "lp_glace", sy=0.55, sz=0.06, sub=1)


def crabe():
    """crabe des berges : une pince énorme, une petite, carapace couverte de coquillages"""
    with Piece("corps", (0, 0, 0.42)):
        lp_boule("carapace", (0, 0, 0.5), 0.46, "lp_rouge", sx=1.25, sy=0.9, sz=0.62, sub=2, bruit=0.03, graine=6)
        lp_boule("dessous", (0, 0, 0.4), 0.42, "lp_creme", sx=1.15, sy=0.85, sz=0.45, sub=1)
        for x, y, r in ((-0.22, 0.05, 0.1), (0.1, 0.18, 0.08), (0.27, -0.03, 0.06)):
            lp_cone("bernacle", (x, y, 0.72), (x * 1.1, y, 0.9), r, "lp_os", n=6, r2=r * 0.5)
        lp_bloc("bouche", (0, -0.41, 0.42), (0.24, 0.04, 0.05), "lp_noir")
    with Piece("tete", (0, -0.25, 0.68)):
        for s in (-1, 1):
            lp_tube("tige", (s * 0.12, -0.26, 0.68), (s * 0.16, -0.32, 0.95), 0.03, "lp_rouge", n=5)
            lp_boule("oeil", (s * 0.16, -0.33, 1.0), 0.09, "lp_blanc", sub=1)
            lp_boule("pupille", (s * 0.16, -0.405, 1.0), 0.04, "lp_noir", sub=1)
    for s, n, k in ((-1, "g", 0.62), (1, "d", 1.15)):
        with Piece("bras_" + n, (s * 0.46, -0.2, 0.48)):
            lp_cone("bras", (s * 0.46, -0.2, 0.48), (s * 0.72, -0.42, 0.55), 0.09, "lp_rouge", n=5, r2=0.08)
            lp_boule("pince", (s * 0.76, -0.42 - 0.24 * k, 0.6), 0.27 * k, "lp_rouge", sx=0.75, sy=1.15, sz=0.7, sub=1)
            lp_cone("doigt", (s * (0.76 + 0.09 * k), -0.42 - 0.42 * k, 0.6), (s * (0.76 - 0.02 * k), -0.42 - 0.8 * k, 0.6), 0.12 * k, "lp_orange", n=5)
            lp_cone("doigt2", (s * (0.76 - 0.11 * k), -0.42 - 0.4 * k, 0.6), (s * (0.76 - 0.07 * k), -0.42 - 0.72 * k, 0.6), 0.08 * k, "lp_orange", n=5)
    for k in range(3):
        for s, n in ((-1, "g"), (1, "d")):
            y = -0.02 + k * 0.16
            with Piece("patte%d_%s" % (k, n), (s * 0.44, y, 0.42)):
                lp_cone("cuisse", (s * 0.44, y, 0.42), (s * 0.78, y + 0.06 * k, 0.55), 0.055, "lp_rouge", n=5, r2=0.045)
                lp_cone("tibia", (s * 0.78, y + 0.06 * k, 0.55), (s * 0.95, y + 0.1 * k, 0.0), 0.045, "lp_orange", n=5, r2=0.015)


def meduse():
    """méduse des brumes : cloche luisante, filaments, trois taches comme un visage"""
    with Piece("corps", (0, 0, 1.25)):
        lp_boule("cloche", (0, 0, 1.36), 0.44, "lp_rose", sz=0.78, sub=2)
        lp_cone("jupe", (0, 0, 1.18), (0, 0, 1.34), 0.52, "lp_violet", n=10, r2=0.43)
        lp_boule("lueur", (0, 0, 1.2), 0.24, "lp_magie", sz=0.7, sub=1)
        for x, z, r in ((-0.15, 1.42, 0.065), (0.15, 1.42, 0.065), (0, 1.29, 0.05)):
            lp_boule("tache", (x, -0.40 + abs(x) * 0.18, z), r, "lp_encre", sy=0.5, sz=1.25, sub=1)
        for k in range(5):
            a = k * 1.256 + 0.5
            lp_boule("perle", (math.cos(a) * 0.24, 0.05 + math.sin(a) * 0.2, 1.66), 0.04, "lp_magie", sub=0)
    for k in range(6):
        a = k * math.tau / 6 + 0.5
        x, y = math.cos(a) * 0.3, math.sin(a) * 0.3
        with Piece("fil%d" % k, (x, y, 1.18)):
            L = 0.55 if k % 2 else 0.75
            lp_cone("fil", (x, y, 1.2), (x * 1.15, y * 1.15, 1.2 - L), 0.05, "lp_rose" if k % 2 else "lp_violet", n=5, r2=0.012)
            lp_boule("bout", (x * 1.15, y * 1.15, 1.2 - L), 0.04, "lp_magie", sub=0)


def mimique():
    """coffre mimique : un coffre comme les autres… avec des dents, une langue et deux yeux"""
    with Piece("corps", (0, 0, 0.0)):
        lp_bloc("caisse", (0, 0, 0.3), (0.95, 0.62, 0.5), "lp_brun")
        for x in (-0.36, 0.36):
            lp_bloc("ferrure", (x, 0, 0.3), (0.1, 0.66, 0.53), "lp_or")
        lp_bloc("fond", (0, 0, 0.553), (0.84, 0.5, 0.02), "lp_encre")
        for k in range(6):
            lp_cone("dent", (-0.36 + k * 0.144, -0.27, 0.54), (-0.36 + k * 0.144, -0.28, 0.72), 0.055, "lp_os", n=4)
    with Piece("tete", (0, 0.3, 0.56)):
        lp_bloc("couvercle", (0, 0, 0.66), (0.95, 0.62, 0.2), "lp_brun")
        lp_bloc("dessus", (0, 0, 0.8), (0.9, 0.5, 0.1), "lp_brun", effile=0.85)
        for x in (-0.36, 0.36):
            lp_bloc("ferrure", (x, 0, 0.7), (0.1, 0.66, 0.28), "lp_or")
        lp_bloc("serrure", (0, -0.33, 0.62), (0.16, 0.05, 0.2), "lp_or")
        lp_bloc("trou", (0, -0.36, 0.62), (0.04, 0.02, 0.09), "lp_encre")
        for k in range(5):
            lp_cone("croc", (-0.29 + k * 0.144, -0.27, 0.57), (-0.29 + k * 0.144, -0.28, 0.42), 0.05, "lp_os", n=4)
    with Piece("yeux", (0, 0.0, 0.6)):
        for s in (-1, 1):
            lp_boule("oeil", (s * 0.18, 0.05, 0.6), 0.1, "lp_oeil", sub=1)
            lp_boule("pupille", (s * 0.18, -0.045, 0.6), 0.04, "lp_encre", sub=1)
    with Piece("langue", (0, 0.05, 0.56)):
        lp_bloc("langue", (0, -0.24, 0.57), (0.3, 0.58, 0.05), "lp_rouge")
        lp_bloc("pointe", (0, -0.58, 0.5), (0.24, 0.2, 0.05), "lp_rouge", rot=(0.8, 0, 0))
    for nom, y in (("patte_a", -0.2), ("patte_ar", 0.2)):
        for s, c in ((-1, "g"), (1, "d")):
            with Piece(nom + c, (s * 0.34, y, 0.08)):
                lp_cone("patte", (s * 0.34, y, 0.1), (s * 0.36, y - 0.03, -0.12), 0.08, "lp_ecorce_f", n=5, r2=0.05)


CREATURES = [heros_mage, gobelin, champignon, oeil_volant, cristallin, slime, loup, scorpion, squelette, epouvantail, gardien, gemme,
             sanglier, souche, crapaud, cactus, bonhomme, tortue, feu_follet, corbeau,
             chauve_souris, araignee, taupe, abeille, crabe, meduse, mimique]
produire(CREATURES, OUT, RENDUS, ["gemme"])
