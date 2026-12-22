# Héros jouable (designs originaux), low poly dessin animé, AVEC SQUELETTE, dans Blender, sans interface :
#   blender -b --factory-startup --python make_heros.py -- <dossier .glb> [<dossier des rendus>]
#
# Un squelette (armature) de 16 os : hanches, torse, tete, echarpe, bras/avbras/main gauche et droite,
# cuisse/jambe/pied gauche et droite. Chaque morceau du corps est attaché à un seul os (peau « rigide » :
# poids 1), ce qui garde les facettes nettes du style low poly et rend l'animation très simple : on tourne
# les os, dans Blender (actions) comme dans Godot (par code, scripts/monde/heros.gd).
# Repère Blender : Z vers le haut, face vers −Y ; gauche du personnage = +X.
# Variantes de tenue selon la classe : aventurier (toutes les autres classes), magicien, athlete, scientifique.

import bpy, bmesh, sys, os, math, random
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from lowpoly_base import *
from lowpoly_base import _fin

ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = ARGS[0]
RENDUS = ARGS[1] if len(ARGS) > 1 else ""

HEROS = {"h_peau": (0.98, 0.76, 0.6), "h_cheveux": (0.45, 0.24, 0.12), "h_roux": (0.95, 0.42, 0.12), "h_tunique": (0.3, 0.62, 0.3),
         "h_pantalon": (0.4, 0.3, 0.22), "h_bottes": (0.3, 0.18, 0.1), "h_echarpe": (0.9, 0.2, 0.18), "h_violet": (0.45, 0.25, 0.8),
         "h_violet_f": (0.28, 0.14, 0.55), "h_or": (1.0, 0.78, 0.2), "h_bois": (0.5, 0.32, 0.16), "h_turquoise": (0.15, 0.78, 0.7),
         "h_short": (0.15, 0.2, 0.35), "h_basket": (0.97, 0.97, 0.97), "h_blouse": (0.94, 0.95, 0.97), "h_metal": (0.55, 0.58, 0.62),
         "h_metal_f": (0.25, 0.27, 0.3), "h_verre": (0.4, 0.8, 1.0), "h_ceinture": (0.25, 0.15, 0.08), "h_bleu": (0.2, 0.4, 0.85)}


def mats_heros():
    mats_lp()
    for k, c in HEROS.items():
        m = bpy.data.materials.new(k)
        m.use_nodes = True
        b = m.node_tree.nodes.get("Principled BSDF")
        b.inputs["Base Color"].default_value = (*c, 1)
        b.inputs["Roughness"].default_value = 0.8
        M[k] = m


# os : nom -> (tête, queue, parent)
OS = {
    "hanches": ((0, 0, 0.82), (0, 0, 0.98), None),
    "torse": ((0, 0, 0.98), (0, 0, 1.28), "hanches"),
    "tete": ((0, 0, 1.3), (0, 0, 1.62), "torse"),
    "echarpe": ((0, 0.1, 1.27), (0, 0.36, 1.12), "torse"),
}
for s, c in ((1, "g"), (-1, "d")):
    OS["bras_" + c] = ((s * 0.19, 0, 1.24), (s * 0.36, 0, 1.02), "torse")
    OS["avbras_" + c] = ((s * 0.36, 0, 1.02), (s * 0.45, -0.02, 0.82), "bras_" + c)
    OS["main_" + c] = ((s * 0.45, -0.02, 0.82), (s * 0.48, -0.03, 0.72), "avbras_" + c)
    OS["cuisse_" + c] = ((s * 0.1, 0, 0.82), (s * 0.11, 0, 0.47), "hanches")
    OS["jambe_" + c] = ((s * 0.11, 0, 0.47), (s * 0.11, 0.01, 0.11), "cuisse_" + c)
    OS["pied_" + c] = ((s * 0.11, 0.01, 0.11), (s * 0.11, -0.14, 0.04), "jambe_" + c)

ATTACHES = {}       # objet -> os


class Os:
    """tout ce qui est créé dans le bloc est attaché (poids 1) à cet os"""
    def __init__(self, nom):
        self.nom = nom

    def __enter__(self):
        self.debut = len(PARTS)

    def __exit__(self, *a):
        for o in PARTS[self.debut:]:
            ATTACHES[o.name] = self.nom


def squelette():
    bpy.ops.object.armature_add(enter_editmode=True, location=(0, 0, 0))
    arm = bpy.context.object
    arm.name = "squelette"
    arm.data.name = "squelette"
    eb = arm.data.edit_bones
    for b in list(eb):
        eb.remove(b)
    for nom, (t, q, p) in OS.items():
        b = eb.new(nom)
        b.head = t
        b.tail = q
        b.roll = 0.0
    for nom, (t, q, p) in OS.items():
        if p:
            eb[nom].parent = eb[p]
            eb[nom].use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    return arm


def corps(tunique, pantalon, bottes, cheveux):
    with Os("hanches"):
        lp_boule("bassin", (0, 0, 0.86), 0.17, pantalon, sx=1.15, sy=0.85, sz=0.7)
        lp_cone("ceinture", (0, 0, 0.9), (0, 0, 0.96), 0.2, "h_ceinture", n=8, r2=0.2)
        lp_bloc("boucle", (0, -0.19, 0.93), (0.08, 0.03, 0.06), "h_or")
    with Os("torse"):
        lp_cone("torse", (0, 0, 0.94), (0, 0, 1.28), 0.19, tunique, n=8, r2=0.23)
        lp_boule("epaules", (0, 0, 1.22), 0.22, tunique, sx=1.2, sy=0.75, sz=0.45)
        lp_cone("col", (0, 0, 1.25), (0, 0, 1.33), 0.17, "h_echarpe", n=8, r2=0.14)
    with Os("echarpe"):
        lp_bloc("echarpe", (0.02, 0.22, 1.2), (0.12, 0.3, 0.035), "h_echarpe", rot=(0.45, 0, 0.05))
        lp_bloc("frange", (0.03, 0.37, 1.13), (0.12, 0.05, 0.02), "h_or", rot=(0.45, 0, 0.05))
    with Os("tete"):
        lp_boule("tete", (0, -0.01, 1.47), 0.2, "h_peau", sx=1.05, sy=0.95, sz=1.0, sub=2)
        for s in (-1, 1):
            lp_boule("oeil", (s * 0.075, -0.175, 1.5), 0.056, "lp_blanc", sy=0.45, sub=1)
            lp_boule("pupille", (s * 0.072, -0.2, 1.5), 0.033, "lp_noir", sy=0.4, sub=1)
            lp_boule("reflet", (s * 0.062, -0.215, 1.515), 0.011, "lp_blanc", sub=1)
            lp_bloc("sourcil", (s * 0.08, -0.18, 1.57), (0.07, 0.02, 0.018), cheveux, rot=(0, -s * 0.15, 0))
            lp_boule("oreille", (s * 0.205, 0, 1.47), 0.05, "h_peau", sx=0.5, sub=1)
            lp_boule("joue", (s * 0.11, -0.16, 1.43), 0.03, "lp_rose", sy=0.3, sub=1)
        lp_boule("nez", (0, -0.2, 1.46), 0.025, "h_peau", sub=1)
        lp_bloc("bouche", (0, -0.185, 1.395), (0.06, 0.02, 0.015), "lp_noir")
        lp_boule("cheveux", (0, 0.02, 1.58), 0.2, cheveux, sx=1.08, sy=1.02, sz=0.6, sub=1)
        for k in range(6):
            a = k * 0.55 - 1.4
            lp_cone("meche", (math.sin(a) * 0.12, -0.05 + math.cos(a) * 0.08, 1.6), (math.sin(a) * 0.2, -0.1 + math.cos(a) * 0.12, 1.75 - abs(a) * 0.05),
                    0.06, cheveux, n=4)
        lp_boule("frange", (0.03, -0.14, 1.58), 0.09, cheveux, sx=1.4, sy=0.6, sz=0.5, sub=1)
    for s, c in ((1, "g"), (-1, "d")):
        with Os("bras_" + c):
            lp_cone("bras", (s * 0.19, 0, 1.24), (s * 0.36, 0, 1.02), 0.068, tunique, n=6, r2=0.055)
        with Os("avbras_" + c):
            lp_cone("avbras", (s * 0.36, 0, 1.02), (s * 0.45, -0.02, 0.84), 0.052, "h_peau", n=6, r2=0.045)
        with Os("main_" + c):
            lp_boule("main", (s * 0.47, -0.025, 0.79), 0.062, "h_peau", sub=1)
            lp_boule("pouce", (s * 0.44, -0.07, 0.81), 0.025, "h_peau", sub=1)
        with Os("cuisse_" + c):
            lp_cone("cuisse", (s * 0.1, 0, 0.84), (s * 0.11, 0, 0.47), 0.085, pantalon, n=6, r2=0.07)
        with Os("jambe_" + c):
            lp_cone("jambe", (s * 0.11, 0, 0.47), (s * 0.11, 0.01, 0.13), 0.068, pantalon, n=6, r2=0.06)
            lp_cone("tige", (s * 0.11, 0.01, 0.3), (s * 0.11, 0.01, 0.1), 0.075, bottes, n=6, r2=0.07)
        with Os("pied_" + c):
            lp_bloc("pied", (s * 0.11, -0.05, 0.05), (0.13, 0.27, 0.1), bottes, effile=0.85)


def aventurier():
    corps("h_tunique", "h_pantalon", "h_bottes", "h_cheveux")
    with Os("hanches"):
        lp_bloc("bourse", (0.18, -0.08, 0.86), (0.08, 0.06, 0.1), "h_bois")
    with Os("main_d"):
        lp_tube("epee", (-0.48, -0.06, 0.8), (-0.48, -0.5, 0.8), 0.018, "h_metal", n=4)
        lp_bloc("garde", (-0.48, -0.1, 0.8), (0.16, 0.03, 0.04), "h_or")


def magicien():
    corps("h_violet", "h_violet_f", "h_bottes", "lp_blanc")
    with Os("hanches"):
        lp_cone("robe", (0, 0, 0.5), (0, 0, 0.94), 0.27, "h_violet", n=8, r2=0.19)
        lp_cone("ourlet", (0, 0, 0.5), (0, 0, 0.55), 0.275, "h_or", n=8, r2=0.27)
    with Os("tete"):
        lp_cone("bord", (0, 0.01, 1.6), (0, 0.01, 1.63), 0.34, "h_violet_f", n=10, r2=0.33)
        lp_cone("chapeau", (0, 0.01, 1.62), (0.1, 0.16, 2.08), 0.2, "h_violet", n=8)
        lp_cone("ruban", (0, 0.01, 1.63), (0, 0.02, 1.69), 0.195, "h_or", n=8, r2=0.18)
        lp_boule("etoile", (0.07, -0.16, 1.78), 0.035, "lp_jaune", sub=1)
        lp_cone("barbe", (0, -0.15, 1.4), (0, -0.2, 1.18), 0.11, "lp_blanc", n=5)
    with Os("main_d"):
        lp_tube("baton", (-0.48, -0.03, 0.35), (-0.48, -0.03, 1.5), 0.025, "h_bois", n=5)
        lp_boule("noeud", (-0.48, -0.03, 1.5), 0.05, "h_bois", sub=1)
        cristal = lp_cone("cristal", (-0.48, -0.03, 1.5), (-0.48, -0.03, 1.72), 0.06, "lp_magie", n=5)


def athlete():
    corps("h_turquoise", "h_short", "h_basket", "h_roux")
    with Os("tete"):
        lp_cone("bandeau", (0, -0.005, 1.53), (0, -0.005, 1.58), 0.207, "lp_rouge", n=10, r2=0.205)
        lp_bloc("noeud", (0, 0.2, 1.555), (0.05, 0.12, 0.03), "lp_rouge", rot=(0.6, 0, 0))
    with Os("torse"):
        lp_bloc("dossard", (0, -0.215, 1.1), (0.14, 0.02, 0.12), "lp_blanc")
        lp_bloc("numero", (0, -0.225, 1.1), (0.06, 0.015, 0.08), "lp_noir")
    for s, c in ((1, "g"), (-1, "d")):
        with Os("avbras_" + c):
            lp_cone("poignet", (s * 0.435, -0.018, 0.87), (s * 0.445, -0.02, 0.84), 0.055, "lp_rouge", n=6, r2=0.052)
        with Os("pied_" + c):
            lp_bloc("semelle", (s * 0.11, -0.05, 0.015), (0.14, 0.29, 0.03), "lp_rouge")


def scientifique():
    corps("h_blouse", "h_short", "h_bottes", "lp_noir")
    with Os("hanches"):
        for s in (-1, 1):
            lp_bloc("pan", (s * 0.12, 0.03, 0.66), (0.17, 0.3, 0.42), "h_blouse", rot=(0.08, 0, s * 0.08))
    with Os("tete"):
        for s in (-1, 1):
            lp_cone("lunette", (s * 0.075, -0.17, 1.6), (s * 0.075, -0.22, 1.6), 0.05, "h_metal_f", n=8, r2=0.05)
            lp_cone("verre", (s * 0.075, -0.221, 1.6), (s * 0.075, -0.225, 1.6), 0.038, "h_verre", n=8, r2=0.038)
        lp_cone("sangle", (0, 0, 1.585), (0, 0, 1.615), 0.205, "h_metal_f", n=10, r2=0.205)
    with Os("torse"):
        lp_bloc("poche", (0.1, -0.215, 1.12), (0.08, 0.02, 0.07), "h_bleu")
        # réacteur dorsal : deux réservoirs, tuyères, mini-mitrailleuses
        lp_bloc("harnais", (0, 0.2, 1.12), (0.3, 0.08, 0.3), "h_metal_f")
        for s in (-1, 1):
            lp_cone("reservoir", (s * 0.1, 0.28, 0.92), (s * 0.1, 0.28, 1.32), 0.085, "h_metal", n=8, r2=0.085)
            lp_boule("dome", (s * 0.1, 0.28, 1.32), 0.085, "lp_rouge", sz=0.6, sub=1)
            lp_cone("tuyere", (s * 0.1, 0.28, 0.92), (s * 0.1, 0.28, 0.82), 0.05, "h_metal_f", n=8, r2=0.075)
            lp_tube("canon", (s * 0.24, 0.24, 1.05), (s * 0.24, 0.24, 0.72), 0.035, "h_metal_f", n=6)
            lp_cone("bouche", (s * 0.24, 0.24, 0.72), (s * 0.24, 0.24, 0.68), 0.045, "h_metal", n=6, r2=0.045)
            lp_bloc("support", (s * 0.18, 0.24, 1.02), (0.12, 0.05, 0.05), "h_metal_f")


VARIANTES = {"heros_aventurier": aventurier, "heros_magicien": magicien, "heros_athlete": athlete, "heros_scientifique": scientifique}

os.makedirs(OUT, exist_ok=True)
for nom, fn in VARIANTES.items():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats_heros()
    PARTS.clear()
    ATTACHES.clear()
    fn()
    morceaux = list(PARTS)
    # chaque morceau : un groupe de sommets au nom de son os, poids 1
    for o in morceaux:
        vg = o.vertex_groups.new(name=ATTACHES[o.name])
        vg.add([v.index for v in o.data.vertices], 1.0, "REPLACE")
    bpy.ops.object.select_all(action="DESELECT")
    for o in morceaux:
        o.select_set(True)
    bpy.context.view_layer.objects.active = morceaux[0]
    bpy.ops.object.join()
    corps_obj = bpy.context.active_object
    corps_obj.name = "corps"
    arm = squelette()
    corps_obj.parent = arm
    md = corps_obj.modifiers.new("squelette", "ARMATURE")
    md.object = arm
    bpy.ops.object.select_all(action="DESELECT")
    arm.select_set(True)
    corps_obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, nom + ".glb"), export_format="GLB", use_selection=True, export_apply=True,
                              export_yup=True, export_materials="EXPORT", export_animations=False, export_skins=True)
    print("HEROS", nom, len(corps_obj.data.polygons), "faces,", len(arm.data.bones), "os")
    if RENDUS:
        os.makedirs(RENDUS, exist_ok=True)
        studio(taille=(500, 700), echantillons=24)
        camera(V((0, 0, 1.0)), 3.6, 0.35, angle_deg=-25.0, focale=50)
        rendre(os.path.join(RENDUS, nom + ".png"))
