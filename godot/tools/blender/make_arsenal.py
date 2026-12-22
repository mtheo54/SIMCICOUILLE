# Fabrique l'arsenal de l'arène dans Blender, sans interface : bâtons de mage, armes à feu, monstres.
#   blender -b --factory-startup --python make_arsenal.py -- <dossier .glb> [<dossier des rendus>] [familles…]
# familles : batons flingues monstres (toutes par défaut). Chaque objet est exporté en .glb (Z vers le haut
# dans Blender, Y vers le haut dans Godot) et, si un dossier de rendus est donné, photographié en studio.
# Tout est construit par géométrie (profils tournés, lofts, balayages de sections, bruit), aucune image.

import bpy, sys, os, math, random
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from outils_geo import *

ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = ARGS[0]
RENDUS = ARGS[1] if len(ARGS) > 1 and not ARGS[1] in ("batons", "flingues", "monstres") and not ARGS[1].startswith("seul=") else ""
FAMILLES = [a for a in ARGS[1:] if a in ("batons", "flingues", "monstres")] or ["batons", "flingues", "monstres"]
SEULS = [a for a in ARGS[1:] if a.startswith("seul=")]
SEULS = SEULS[0][5:].split(",") if SEULS else []


# ============================================================================= bâtons de mage
# Debout, pied en z = 0, environ 1,85 m.

def baton_gandalf():
    """bâton de pèlerin noueux : bois tordu, nœuds, branches qui se referment en cage autour d'un cristal"""
    random.seed(3)
    tige = courbe((0, 0, 0), (0.03, -0.02, 0.8), (0, 0, 1.52), n=40, bruit=0.025, graine=1.3)
    sweep("tige", tige, round_sec(12), "bois_noueux", scale=lambda t: (0.024 - 0.006 * t, 0.022 - 0.005 * t))
    for k in range(7):
        t = random.uniform(0.1, 0.92)
        p = tige[int(t * (len(tige) - 1))]
        a = random.uniform(0, math.tau)
        bosse("noeud", p + V((math.cos(a), math.sin(a), 0)) * 0.012, 0.022, "bois_noueux", rugosite=0.35, sz=1.6, graine=k)
    wrap("cuir", 1.0, 1.2, 0.023, "cuir_brun", turns=7)
    revolve("ferrule", [(0.0, -0.005), (0.02, -0.005), (0.026, 0.02), (0.022, 0.05)], "bronze", n=20)
    # quatre branches qui partent du haut, s'écartent puis se referment au-dessus du cristal
    haut = tige[-1]
    for i in range(4):
        a = i / 4 * math.tau + 0.4
        dx, dy = math.cos(a), math.sin(a)
        p0 = haut
        p1 = haut + V((dx * 0.16, dy * 0.16, 0.16))
        p2 = haut + V((dx * 0.02 - dy * 0.05, dy * 0.02 + dx * 0.05, 0.36))
        br = courbe(p0, p1, p2, n=26, bruit=0.012, graine=i * 2.1)
        sweep("branche", br, round_sec(8), "bois_noueux", scale=lambda t: (0.016 * (1 - t) + 0.003, 0.015 * (1 - t) + 0.003))
    c = haut + V((0, 0, 0.17))
    cristal("cristal", c, 0.05, 0.2, rot=0.3)
    sphere("coeur", c, 0.022, "lueur_blanc", n=12)


def baton_cristal():
    """bâton elfique : bois pâle cerclé d'argent, croissant de lune, cristal flottant et anneaux en orbite"""
    revolve("tige", [(0.001, 0.0), (0.014, 0.01), (0.017, 0.4), (0.015, 1.2), (0.016, 1.5), (0.012, 1.58)], "bois_clair", n=24)
    for z in (0.35, 0.9, 1.25, 1.52):
        ring("bague", z, 0.017, 0.006, "argent", n=24)
    # croissant de lune ouvert vers le haut
    cz = 1.75
    pts = [V((math.cos(a) * 0.14, 0, cz + math.sin(a) * 0.14)) for a in [math.radians(200 + 140 * t / 30) for t in range(31)]]
    sweep("croissant", pts, round_sec(10), "argent", scale=lambda t: (0.004 + 0.016 * math.sin(t * math.pi), 0.004 + 0.012 * math.sin(t * math.pi)),
          up=V((0, 1, 0)))
    revolve("col", [(0.012, 1.58), (0.022, 1.61), (0.012, 1.64)], "argent", n=24)
    cristal("cristal", (0, 0, cz + 0.02), 0.035, 0.2, rot=0.5)
    sphere("lueur", (0, 0, cz + 0.02), 0.016, "lueur_cyan", n=12)
    for k, (rx, ry) in enumerate(((0.45, 0.0), (-0.3, 0.6))):
        o = ring("orbite", 0, 0.09 + k * 0.02, 0.0025, "lueur_cyan", n=40)
        o.rotation_euler = (rx, ry, 0)
        o.location = (0, 0, cz + 0.02)


def baton_os():
    """bâton de nécromancien : vertèbres empilées, crâne cornu aux yeux violets, griffes qui tiennent un orbe"""
    z = 0.04
    i = 0
    while z < 1.42:
        revolve("vertebre", [(0.012, z), (0.024, z + 0.012), (0.026, z + 0.03), (0.022, z + 0.048), (0.012, z + 0.058)], "os", n=16)
        if i % 2 == 0:
            for s in (-1, 1):
                boxm("apophyse", (s * 0.03, 0, z + 0.03), (0.026, 0.01, 0.012), "os", rot=(0, s * 0.3, 0), bevel=0.004)
        z += 0.064
        i += 1
    revolve("ame", [(0.009, 0.0), (0.009, 1.45)], "cuir_noir", n=10)
    cz = 1.55
    bosse("crane", (0, 0, cz), 0.075, "os", rugosite=0.06, sy=1.12, sz=1.0, graine=2.0)
    bosse("machoire", (0, -0.045, cz - 0.07), 0.045, "os", rugosite=0.08, sx=1.0, sy=0.8, sz=0.6, graine=4.0)
    for s in (-1, 1):
        sphere("orbite", (s * 0.028, -0.062, cz + 0.005), 0.022, "cuir_noir", sy=0.6, n=12)
        sphere("oeil", (s * 0.028, -0.07, cz + 0.005), 0.009, "lueur_violet", n=10)
        corne = courbe((s * 0.06, 0, cz + 0.03), (s * 0.15, 0.02, cz + 0.08), (s * 0.11, -0.02, cz + 0.2), n=20)
        sweep("corne", corne, round_sec(10), "corne", scale=lambda t: (0.022 * (1 - t) + 0.002, 0.022 * (1 - t) + 0.002))
    for k in range(5):
        dent = (k - 2) * 0.012
        boxm("dent", (dent, -0.075, cz - 0.05), (0.008, 0.006, 0.014), "os", bevel=0.002)
    # griffes en côtes qui tiennent l'orbe au-dessus du crâne
    oz = cz + 0.2
    for k in range(4):
        a = k / 4 * math.tau + 0.78
        d = V((math.cos(a), math.sin(a), 0))
        g = courbe(V((0, 0, cz + 0.06)) + d * 0.03, V((0, 0, oz - 0.04)) + d * 0.09, V((0, 0, oz + 0.05)) + d * 0.02, n=18)
        sweep("griffe", g, round_sec(8), "os", scale=lambda t: (0.008 * (1 - t) + 0.002, 0.008 * (1 - t) + 0.002))
    sphere("orbe", (0, 0, oz), 0.042, "lueur_violet", n=20)


def baton_runique():
    """bâton d'archimage : bois sombre spiralé d'or, collerette, halo de runes, orbe d'énergie et éclats de cristal"""
    revolve("tige", [(0.001, 0.0), (0.016, 0.012), (0.019, 0.5), (0.018, 1.45), (0.024, 1.5)], "bois_sombre", n=24)
    wrap("spirale", 0.15, 1.42, 0.019, "or", turns=9)
    for z in (0.08, 0.6, 1.1):
        ring("bande", z, 0.02, 0.007, "or", n=24)
    revolve("collerette", [(0.022, 1.48), (0.04, 1.53), (0.06, 1.6), (0.045, 1.63), (0.02, 1.62)], "or", n=32)
    cz = 1.78
    halo = ring("halo", 0, 0.14, 0.008, "or", n=48)
    halo.rotation_euler = (math.radians(90), 0, 0)
    halo.location = (0, 0, cz)
    for k in range(10):
        a = k / 10 * math.tau
        boxm("rune", (math.cos(a) * 0.14, 0, cz + math.sin(a) * 0.14), (0.016, 0.022, 0.02), "lueur_or", rot=(0, -a, 0), bevel=0.002)
    for k in range(3):
        a = k / 3 * math.tau
        boxm("rayon", (math.cos(a) * 0.075, 0, cz + math.sin(a) * 0.075), (0.11, 0.008, 0.008), "or", rot=(0, -a, 0), bevel=0.002)
    sphere("orbe", (0, 0, cz), 0.05, "lueur_bleu", n=24)
    for k in range(3):
        a = k / 3 * math.tau + 0.5
        cristal("eclat", (math.cos(a) * 0.05, math.sin(a) * 0.05, 1.66), 0.014, 0.09, rot=a)
    revolve("pointe", [(0.003, cz + 0.14), (0.012, cz + 0.16), (0.001, cz + 0.27)], "or", n=16)


# ============================================================================= armes à feu
# À plat : canon vers +X, crosse vers -X, poignée vers -Z. Tailles réelles.

def revolver():
    """revolver à six coups : canon octogonal, barillet cannelé, crosse en bois, chien, pontet"""
    revolve("canon", [(0.0115, 0.055), (0.0115, 0.2), (0.0125, 0.2), (0.0125, 0.205)], "acier_noir", n=8, axis="X", at=V((0, 0, 0.03)))
    revolve("ame", [(0.005, 0.19), (0.005, 0.207)], "cuir_noir", n=12, axis="X", at=V((0, 0, 0.03)))
    boxm("guidon", (0.198, 0, 0.044), (0.008, 0.003, 0.006), "acier_noir")
    boxm("sous_canon", (0.125, 0, 0.017), (0.14, 0.012, 0.012), "acier_noir")
    revolve("barillet", [(0.008, -0.002), (0.027, 0.002), (0.028, 0.026), (0.027, 0.05), (0.008, 0.054)], "acier", n=36, axis="X", at=V((0, 0, 0.022)))
    for k in range(6):
        a = k / 6 * math.tau
        boxm("cannelure", (0.026, math.cos(a) * 0.028, 0.022 + math.sin(a) * 0.028), (0.03, 0.006, 0.006), "acier_noir", rot=(a, 0, 0), bevel=0.001)
        sphere("chambre", (0.0545, math.cos(a) * 0.017, 0.022 + math.sin(a) * 0.017), 0.0045, "cuivre", sx=0.3, n=8)
    slab("carcasse", [(-0.03, -0.012), (0.058, -0.012), (0.058, 0.045), (0.0, 0.05), (-0.035, 0.03)], 0.02, "acier_noir", plane="XZ", bevel=0.003)
    slab("crosse", [(-0.03, -0.008), (-0.01, -0.012), (-0.04, -0.11), (-0.075, -0.115), (-0.072, -0.08), (-0.045, 0.012)], 0.03, "bois", plane="XZ",
         bevel=0.006)
    for s in (-1, 1):
        sphere("vis", (-0.045, s * 0.016, -0.05), 0.004, "or", sy=0.3, n=8)
    slab("chien", [(-0.03, 0.035), (-0.045, 0.06), (-0.052, 0.055), (-0.04, 0.03)], 0.007, "acier", plane="XZ", bevel=0.0015)
    pontet = courbe((0.03, 0, -0.012), (0.015, 0, -0.06), (-0.025, 0, -0.012), n=16)
    sweep("pontet", pontet, round_sec(8), "acier_noir", scale=lambda t: (0.003, 0.003), up=V((0, 1, 0)))
    slab("detente", [(0.006, -0.01), (0.0, -0.035), (-0.006, -0.033), (-0.002, -0.01)], 0.005, "acier", plane="XZ", bevel=0.001)


def fusil_assaut():
    """fusil d'assaut : boîtier, garde-main à rail, canon et frein de bouche, chargeur courbe, lunette, crosse"""
    boxm("boitier", (0.0, 0, 0.02), (0.26, 0.04, 0.06), "polymere", bevel=0.005)
    boxm("rail", (0.0, 0, 0.055), (0.24, 0.022, 0.008), "acier_noir", bevel=0.001)
    for k in range(14):
        boxm("cran", (-0.11 + k * 0.017, 0, 0.061), (0.008, 0.024, 0.004), "acier_noir", bevel=0.0)
    boxm("garde_main", (0.23, 0, 0.02), (0.2, 0.045, 0.05), "polymere", bevel=0.008)
    for k in range(5):
        boxm("event", (0.17 + k * 0.03, 0.0228, 0.02), (0.016, 0.002, 0.026), "acier_noir", bevel=0.0)
        boxm("event", (0.17 + k * 0.03, -0.0228, 0.02), (0.016, 0.002, 0.026), "acier_noir", bevel=0.0)
    revolve("canon", [(0.009, 0.33), (0.009, 0.48), (0.014, 0.48), (0.014, 0.53)], "acier_noir", n=16, axis="X", at=V((0, 0, 0.025)))
    for k in range(3):
        boxm("frein", (0.495 + k * 0.012, 0, 0.025), (0.005, 0.03, 0.006), "acier_noir", bevel=0.0)
    chargeur = [(0.035, -0.01), (0.075, -0.01), (0.095, -0.12), (0.06, -0.135)]
    slab("chargeur", chargeur, 0.03, "acier_noir", plane="XZ", bevel=0.004)
    slab("poignee", [(-0.05, -0.008), (-0.02, -0.008), (-0.04, -0.11), (-0.075, -0.105)], 0.032, "polymere", plane="XZ", bevel=0.006)
    pontet = courbe((0.02, 0, -0.01), (0.0, 0, -0.05), (-0.03, 0, -0.01), n=12)
    sweep("pontet", pontet, round_sec(6), "polymere", scale=lambda t: (0.004, 0.004), up=V((0, 1, 0)))
    slab("crosse", [(-0.13, 0.04), (-0.13, -0.0), (-0.34, -0.05), (-0.37, -0.05), (-0.37, 0.05), (-0.3, 0.05)], 0.036, "polymere", plane="XZ", bevel=0.006)
    boxm("plaque_couche", (-0.372, 0, 0.0), (0.012, 0.04, 0.105), "cuir_noir", bevel=0.004)
    revolve("lunette", [(0.0, -0.08), (0.02, -0.08), (0.017, -0.06), (0.014, -0.05), (0.014, 0.06), (0.019, 0.08), (0.021, 0.1), (0.0, 0.1)], "acier_noir",
            n=24, axis="X", at=V((0.0, 0, 0.1)))
    sphere("verre", (0.1, 0, 0.1), 0.017, "lueur_rouge", sx=0.15, n=12)
    for x in (-0.04, 0.05):
        boxm("collier", (x, 0, 0.075), (0.012, 0.026, 0.035), "acier_noir", bevel=0.002)


def fusil_pompe():
    """fusil à pompe : canon et magasin tubulaire, pompe en bois rainurée, boîtier gravé, crosse en bois"""
    revolve("canon", [(0.011, 0.1), (0.011, 0.6), (0.012, 0.6)], "acier_noir", n=20, axis="X", at=V((0, 0, 0.04)))
    revolve("magasin", [(0.01, 0.1), (0.01, 0.52), (0.011, 0.53)], "acier", n=20, axis="X", at=V((0, 0, 0.012)))
    revolve("pompe", [(0.016, 0.24), (0.021, 0.25), (0.021, 0.4), (0.016, 0.41)], "bois", n=24, axis="X", at=V((0, 0, 0.018)))
    for k in range(7):
        ring("rainure", 0.26 + k * 0.021, 0.021, 0.0025, "bois_sombre", n=24, at=V((0, 0, 0.018)), axis="X")
    boxm("boitier", (0.03, 0, 0.026), (0.15, 0.036, 0.062), "acier_noir", bevel=0.006)
    for k in range(3):
        boxm("gravure", (-0.01 + k * 0.035, 0.0185, 0.03), (0.022, 0.001, 0.028), "or", bevel=0.0)
    boxm("ejection", (0.05, -0.0185, 0.04), (0.04, 0.002, 0.016), "cuir_noir", bevel=0.0)
    pontet = courbe((0.02, 0, -0.006), (0.0, 0, -0.045), (-0.03, 0, -0.006), n=12)
    sweep("pontet", pontet, round_sec(6), "acier_noir", scale=lambda t: (0.004, 0.004), up=V((0, 1, 0)))
    slab("crosse", [(-0.045, 0.05), (-0.045, -0.005), (-0.09, -0.06), (-0.37, -0.075), (-0.37, 0.04), (-0.15, 0.045)], 0.04, "bois", plane="XZ",
         bevel=0.008)
    boxm("plaque", (-0.372, 0, -0.018), (0.012, 0.042, 0.118), "cuir_noir", bevel=0.004)
    boxm("guidon", (0.595, 0, 0.054), (0.006, 0.004, 0.006), "or")


def blaster_arcane():
    """arme magitech : coque profilée, bobines lumineuses, cartouche de cristal, ailettes, poignée gainée"""
    rings = []
    for i in range(25):
        t = i / 24
        x = lerp(-0.12, 0.26, t)
        h = 0.03 + 0.02 * math.sin(t * math.pi) - 0.012 * t
        w = 0.022 + 0.012 * math.sin(t * math.pi)
        rings.append([V((x, math.cos(a) * w, 0.03 + math.sin(a) * h)) for a in [k / 16 * math.tau for k in range(16)]])
    loft("coque", rings, "argent")
    revolve("canon", [(0.008, 0.24), (0.01, 0.34), (0.014, 0.34), (0.006, 0.36)], "acier_noir", n=16, axis="X", at=V((0, 0, 0.03)))
    for k in range(4):
        ring("bobine", 0.27 + k * 0.018, 0.016, 0.004, "lueur_cyan", n=24, at=V((0, 0, 0.03)), axis="X")
    cristal("cartouche", (0.02, 0, 0.075), 0.016, 0.07, rot=0.0).rotation_euler = (0, math.radians(90), 0)
    boxm("support", (0.02, 0, 0.062), (0.08, 0.016, 0.012), "acier_noir", bevel=0.003)
    for s in (-1, 1):
        slab("ailette", [(-0.08, 0.0), (0.06, 0.0), (0.0, 0.035), (-0.1, 0.04)], 0.004, "or", plane="XY", offset=0.04, bevel=0.0015)
        o = PARTS[-1]
        o.rotation_euler = (s * math.radians(70), 0, 0)
        o.location = (0, s * 0.02, 0.03)
    slab("poignee", [(-0.06, 0.005), (-0.025, 0.005), (-0.045, -0.1), (-0.08, -0.095)], 0.03, "polymere", plane="XZ", bevel=0.006)
    wrap_pts = courbe((-0.043, 0, -0.01), (-0.05, 0, -0.05), (-0.062, 0, -0.09), n=6)
    for p in wrap_pts:
        ring("gaine", 0, 0.017, 0.003, "cuir_noir", n=16).location = p
    revolve("capteur", [(0.0, -0.13), (0.02, -0.13), (0.024, -0.1), (0.0, -0.1)], "lueur_cyan", n=20, axis="X", at=V((0, 0, 0.03)))


# ============================================================================= monstres
# Debout sur le sol (z = 0), face vers -Y.

def golem():
    """golem de pierre : blocs de roche bosselés, mousse, fissures de lave runique, cœur lumineux"""
    random.seed(7)
    bosse("bassin", (0, 0, 1.05), 0.36, "roche", rugosite=0.32, sx=1.2, sy=0.9, sz=0.7, graine=1, subdiv=4)
    bosse("torse", (0, 0, 1.7), 0.55, "roche", rugosite=0.3, sx=1.25, sy=0.85, sz=0.85, graine=2, subdiv=4)
    sphere("coeur", (0, -0.42, 1.72), 0.11, "lueur_orange", n=16)
    bosse("tete", (0, -0.12, 2.32), 0.22, "roche", rugosite=0.25, sx=1.1, sz=0.85, graine=3)
    for s in (-1, 1):
        sphere("oeil", (s * 0.08, -0.31, 2.34), 0.03, "lueur_orange", n=10)
        bosse("epaule", (s * 0.72, 0, 2.0), 0.3, "roche", rugosite=0.25, graine=4 + s)
        bosse("bras", (s * 0.85, -0.05, 1.5), 0.22, "roche", rugosite=0.25, sz=1.6, graine=6 + s)
        bosse("poing", (s * 0.9, -0.12, 0.95), 0.28, "roche", rugosite=0.3, graine=8 + s)
        bosse("cuisse", (s * 0.28, 0, 0.62), 0.24, "roche", rugosite=0.2, sz=1.3, graine=10 + s)
        bosse("pied", (s * 0.32, -0.08, 0.16), 0.24, "roche", rugosite=0.2, sy=1.3, sz=0.65, graine=12 + s)
        for k in range(3):
            bosse("mousse", (s * random.uniform(0.5, 0.8), random.uniform(-0.1, 0.2), random.uniform(2.05, 2.25)), 0.09, "mousse", rugosite=0.5,
                  sz=0.5, graine=20 + k + s * 3)
    # fissures runiques sur le torse
    for k in range(6):
        a = random.uniform(-1.0, 1.0)
        z = random.uniform(1.45, 2.0)
        boxm("fissure", (a * 0.4, -0.44 + abs(a) * 0.14, z), (0.18, 0.04, 0.03), "lueur_orange", rot=(0, random.uniform(-1, 1), a * 0.4), bevel=0.0)


def araignee():
    """araignée des ombres : abdomen marqué, céphalothorax, huit pattes articulées, chélicères, yeux rouges"""
    bosse("abdomen", (0, 0.55, 0.7), 0.45, "chitine", rugosite=0.06, sy=1.25, sz=0.85, graine=1)
    for k in range(5):
        sphere("marque", (0, 0.4 + k * 0.12, 1.08 - abs(k - 2) * 0.04), 0.045 - abs(k - 2) * 0.008, "lueur_rouge", sz=0.35, n=10)
    bosse("thorax", (0, -0.05, 0.62), 0.28, "chitine", rugosite=0.06, sy=1.1, sz=0.75, graine=2)
    bosse("tete", (0, -0.33, 0.6), 0.16, "chitine", rugosite=0.05, graine=3)
    for k, (x, z, r) in enumerate(((-0.06, 0.7, 0.03), (0.06, 0.7, 0.03), (-0.12, 0.66, 0.02), (0.12, 0.66, 0.02), (-0.03, 0.64, 0.018),
                                   (0.03, 0.64, 0.018), (-0.09, 0.61, 0.014), (0.09, 0.61, 0.014))):
        sphere("oeil", (x, -0.45, z), r, "lueur_rouge", n=10)
    for s in (-1, 1):
        c = courbe((s * 0.06, -0.45, 0.52), (s * 0.08, -0.56, 0.4), (s * 0.03, -0.52, 0.28), n=12)
        sweep("crochet", c, round_sec(8), "corne", scale=lambda t: (0.03 * (1 - t) + 0.004, 0.03 * (1 - t) + 0.004))
        for i in range(4):
            a = math.radians(-40 + i * 30)
            base = V((s * 0.2, -0.18 + i * 0.12, 0.6))
            dirn = V((s * math.cos(a), math.sin(a) * 0.6, 0))
            genou = base + dirn * 0.55 + V((0, 0, 0.45))
            pied = base + dirn * 1.15 + V((0, 0, -0.6))
            seg1 = courbe(base, (base + genou) * 0.5 + V((0, 0, 0.1)), genou, n=10)
            seg2 = courbe(genou, (genou + pied) * 0.5 + dirn * 0.08, pied, n=10)
            sweep("patte", seg1, round_sec(8), "chitine", scale=lambda t: (0.05 - 0.015 * t, 0.05 - 0.015 * t))
            sweep("patte", seg2, round_sec(8), "chitine", scale=lambda t: (0.035 * (1 - t) + 0.006, 0.035 * (1 - t) + 0.006))
            sphere("articulation", genou, 0.045, "lueur_rouge" if i == 0 else "chitine", n=10)


def slime():
    """slime géant : masse gélatineuse translucide (métaboules), bulles et os à l'intérieur, gros yeux"""
    mb = bpy.data.metaballs.new("gelee")
    mb.resolution = 0.06
    mb.render_resolution = 0.05
    o = bpy.data.objects.new("gelee", mb)
    bpy.context.collection.objects.link(o)
    for (x, y, z, r) in ((0, 0, 0.45, 0.62), (0.32, 0.1, 0.3, 0.42), (-0.35, 0.05, 0.28, 0.4), (0.05, -0.15, 0.85, 0.38), (0.1, 0.35, 0.25, 0.4),
                         (-0.2, -0.3, 0.2, 0.3)):
        e = mb.elements.new()
        e.co = (x, y, z)
        e.radius = r
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.ops.object.convert(target="MESH")
    o = bpy.context.active_object
    o.data.materials.clear()
    o.data.materials.append(M["slime"])
    for p in o.data.polygons:
        p.use_smooth = True
    PARTS.append(o)
    for s in (-1, 1):
        sphere("oeil", (s * 0.16, -0.48, 0.82), 0.11, "os", n=18)
        sphere("pupille", (s * 0.16, -0.58, 0.83), 0.045, "cuir_noir", sy=0.5, n=12)
    random.seed(4)
    for k in range(14):
        sphere("bulle", (random.uniform(-0.4, 0.4), random.uniform(-0.25, 0.3), random.uniform(0.15, 0.75)), random.uniform(0.02, 0.06), "lueur_vert",
               n=8)
    bosse("crane_avale", (0.18, 0.1, 0.35), 0.1, "os", rugosite=0.1, graine=5)
    sweep("os_avale", courbe((-0.3, 0.0, 0.3), (-0.1, 0.1, 0.42), (0.05, 0.05, 0.28), n=10), round_sec(8), "os", scale=lambda t: (0.02, 0.02))


def bete_cornue():
    """bête cornue à quatre pattes : torse massif, bosse d'épaules, pattes musclées à griffes, cornes, crocs, crête"""
    f = "fourrure"
    bosse("bassin", (0, 0.65, 1.0), 0.36, f, rugosite=0.12, sx=1.0, sy=1.1, sz=0.9, graine=1)
    bosse("ventre", (0, 0.15, 1.02), 0.42, f, rugosite=0.1, sx=1.05, sy=1.25, sz=0.95, graine=2)
    bosse("epaules", (0, -0.35, 1.18), 0.5, f, rugosite=0.12, sx=1.15, sy=1.0, sz=1.0, graine=3)
    bosse("cou", (0, -0.75, 1.28), 0.28, f, rugosite=0.1, sz=1.1, graine=4)
    bosse("tete", (0, -1.0, 1.32), 0.26, f, rugosite=0.08, sy=1.2, sz=0.95, graine=5)
    bosse("museau", (0, -1.27, 1.22), 0.16, f, rugosite=0.06, sx=1.1, sy=1.1, sz=0.85, graine=6)
    sphere("truffe", (0, -1.42, 1.25), 0.05, "cuir_noir", sx=1.3, n=12)
    sweep("queue", courbe((0, 0.95, 1.1), (0, 1.35, 1.2), (0, 1.55, 0.85), n=16), round_sec(10), f, scale=lambda t: (0.09 * (1 - t) + 0.02, 0.09 * (1 - t) + 0.02))
    for s_ in (-1, 1):
        # pattes avant : épaule -> coude -> poignet -> sol
        e = V((s_ * 0.36, -0.4, 1.05))
        c = V((s_ * 0.4, -0.5, 0.55))
        p_ = V((s_ * 0.38, -0.55, 0.12))
        sweep("bras", courbe(e, (e + c) * 0.5 + V((s_ * 0.05, 0, 0)), c, n=10), round_sec(12), f, scale=lambda t: (0.2 - 0.07 * t, 0.2 - 0.07 * t))
        sweep("avant_bras", courbe(c, (c + p_) * 0.5, p_, n=10), round_sec(12), f, scale=lambda t: (0.13 - 0.03 * t, 0.13 - 0.03 * t))
        bosse("patte", p_ + V((0, -0.06, -0.04)), 0.13, f, rugosite=0.08, sy=1.3, sz=0.6, graine=10 + s_)
        # pattes arrière : hanche -> genou (vers l'avant) -> jarret (vers l'arrière) -> sol
        h = V((s_ * 0.32, 0.7, 0.95))
        g = V((s_ * 0.36, 0.55, 0.6))
        j = V((s_ * 0.36, 0.85, 0.3))
        q = V((s_ * 0.36, 0.78, 0.1))
        sweep("cuisse", courbe(h, (h + g) * 0.5 + V((s_ * 0.04, 0, 0)), g, n=10), round_sec(12), f, scale=lambda t: (0.22 - 0.08 * t, 0.22 - 0.08 * t))
        sweep("jambe", courbe(g, (g + j) * 0.5, j, n=10), round_sec(12), f, scale=lambda t: (0.13 - 0.03 * t, 0.13 - 0.03 * t))
        sweep("canon", courbe(j, (j + q) * 0.5, q, n=8), round_sec(10), f, scale=lambda t: (0.1, 0.1))
        bosse("patte", q + V((0, -0.06, -0.03)), 0.12, f, rugosite=0.08, sy=1.3, sz=0.6, graine=12 + s_)
        for k in range(3):
            for base in (p_, q):
                cristal("griffe", base + V(((k - 1) * 0.06, -0.2, -0.04)), 0.02, 0.1, mat="corne", rot=0.0).rotation_euler = (math.radians(70), 0, 0)
        corne = courbe((s_ * 0.14, -0.95, 1.52), (s_ * 0.5, -0.8, 1.75), (s_ * 0.4, -1.25, 1.95), n=22)
        sweep("corne", corne, round_sec(10), "corne", scale=lambda t: (0.08 * (1 - t) + 0.006, 0.08 * (1 - t) + 0.006))
        sphere("oeil", (s_ * 0.13, -1.2, 1.4), 0.04, "lueur_or", n=10)
        for k in range(2):
            x = s_ * (0.07 + k * 0.05)
            c2 = courbe((x, -1.36 + k * 0.05, 1.16), (x, -1.39 + k * 0.05, 1.04), (x * 0.9, -1.34 + k * 0.05, 0.96), n=8)
            sweep("croc", c2, round_sec(6), "os", scale=lambda t: (0.024 * (1 - t) + 0.002, 0.024 * (1 - t) + 0.002))
    for k in range(8):
        y = -0.7 + k * 0.2
        z = 1.62 - abs(y + 0.3) * 0.35
        cristal("piquant", (0, y, z), 0.05, 0.34 - abs(k - 3) * 0.03, mat="corne")


# ============================================================================= fabrication

FAMILLE = {
    "batons": [baton_gandalf, baton_cristal, baton_os, baton_runique],
    "flingues": [revolver, fusil_assaut, fusil_pompe, blaster_arcane],
    "monstres": [golem, araignee, slime, bete_cornue],
}
CADRAGE = {   # angle autour de l'objet, hauteur relative de la caméra
    "batons": (-30.0, 0.15),
    "flingues": (-20.0, 0.35),
    "monstres": (-35.0, 0.3),
}

for fam in FAMILLES:
    dossier = os.path.join(OUT, fam)
    os.makedirs(dossier, exist_ok=True)
    for fn in FAMILLE[fam]:
        if SEULS and fn.__name__ not in SEULS:
            continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        mats_arsenal()
        PARTS.clear()
        fn()
        o = joindre(fn.__name__)
        exporter([o], os.path.join(dossier, fn.__name__ + ".glb"))
        print("ARSENAL", fam, fn.__name__, len(o.data.polygons), "faces")
        if RENDUS:
            os.makedirs(RENDUS, exist_ok=True)
            mn, mx = boite_englobante([o])
            if fam == "flingues":
                # les armes à feu sont posées sur un socle à hauteur d'œil, à plat, un peu tournées
                o.location.z += 0.6
                o.rotation_euler = (0, 0, math.radians(8))
                bpy.context.view_layer.update()
                mn, mx = boite_englobante([o])
            centre = (mn + mx) * 0.5
            taille = max((mx - mn).length, 0.2)
            studio(echantillons=40)
            angle, h = CADRAGE[fam]
            distance = taille * 1.55
            camera(centre, distance, (mx - mn).z * h + (0.05 if fam == "flingues" else 0.0), angle_deg=angle)
            rendre(os.path.join(RENDUS, fam + "_" + fn.__name__ + ".png"))
            if fam == "batons":
                # gros plan sur la tête du bâton
                tete = V((0, 0, mx.z - 0.22))
                camera(tete, 0.95, 0.12, angle_deg=-25.0)
                bpy.context.scene.render.resolution_x, bpy.context.scene.render.resolution_y = (700, 900)
                rendre(os.path.join(RENDUS, fam + "_" + fn.__name__ + "_tete.png"))
