# Véhicules de classes (Vespa, Moto) + Stand FKC dans Blender 5.2, sans interface :
#   blender -b --factory-startup --python make_extras.py -- <dossier_sortie>
# Repère Blender : Z vers le haut, avant vers -Y (export_yup=True -> -Z dans Godot).

import bpy, bmesh, sys, os, math
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from lowpoly_base import *

ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = ARGS[0]

EXTRA_MATS = {
    "v_menthe": (0.42, 0.85, 0.72, 0.35, 0.15, (0, 0, 0), 0.0),
    "v_creme": (0.96, 0.94, 0.86, 0.40, 0.05, (0, 0, 0), 0.0),
    "v_cuir": (0.42, 0.22, 0.10, 0.65, 0.05, (0, 0, 0), 0.0),
    "v_noir": (0.10, 0.10, 0.12, 0.55, 0.25, (0, 0, 0), 0.0),
    "v_chrome": (0.78, 0.82, 0.86, 0.18, 0.85, (0, 0, 0), 0.0),
    "v_violet": (0.48, 0.18, 0.68, 0.30, 0.35, (0, 0, 0), 0.0),
    "v_phare": (1.0, 0.96, 0.75, 0.10, 0.0, (1.0, 0.95, 0.72), 3.0),
    "v_rouge": (0.86, 0.10, 0.12, 0.38, 0.05, (0, 0, 0), 0.0),
    "v_rouge_em": (0.98, 0.16, 0.14, 0.20, 0.0, (0.98, 0.16, 0.14), 2.2),
    "v_blanc": (0.96, 0.96, 0.97, 0.45, 0.0, (0, 0, 0), 0.0),
    "v_or": (1.0, 0.82, 0.24, 0.30, 0.45, (1.0, 0.80, 0.22), 0.8),
    "v_vitre": (0.14, 0.24, 0.34, 0.15, 0.25, (0.2, 0.35, 0.45), 0.3),
}


def creer_mats():
    for k, (r, g, b, rough, metal, em, em_s) in EXTRA_MATS.items():
        m = bpy.data.materials.new(k)
        m.use_nodes = True
        bsdf = m.node_tree.nodes.get("Principled BSDF")
        bsdf.inputs["Base Color"].default_value = (r, g, b, 1.0)
        bsdf.inputs["Roughness"].default_value = rough
        bsdf.inputs["Metallic"].default_value = metal
        if em_s > 0.0:
            bsdf.inputs["Emission Color"].default_value = (*em, 1.0)
            bsdf.inputs["Emission Strength"].default_value = em_s
        M[k] = m


def exporter(nom):
    bpy.ops.object.select_all(action="DESELECT")
    for o in PARTS:
        o.select_set(True)
    bpy.context.view_layer.objects.active = PARTS[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = nom
    chemin = os.path.join(OUT, nom + ".glb")
    bpy.ops.export_scene.gltf(
        filepath=chemin,
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_yup=True,
        export_materials="EXPORT",
        export_animations=False,
    )
    print("EXTRA", nom, len(obj.data.polygons), "faces")


def roue(y, z, r=0.28, large=0.12):
    lp_tube("pneu", (-large * 0.5, y, z), (large * 0.5, y, z), r, "v_noir", n=14)
    lp_tube("jante", (-large * 0.56, y, z), (large * 0.56, y, z), r * 0.58, "v_chrome", n=10)


def faire_vespa():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    creer_mats()
    PARTS.clear()
    # 2 roues rétro + plancher plat + carrosserie arrière arrondie
    roue(-0.68, 0.25, 0.25, 0.13)
    roue(0.62, 0.25, 0.25, 0.14)
    # Garde-boue avant
    lp_boule("garde_boue", (0, -0.68, 0.42), 0.22, "v_menthe", sx=0.75, sy=1.15, sz=0.65, sub=1)
    # Plancher
    lp_bloc("plancher", (0, -0.05, 0.22), (0.46, 0.92, 0.07), "v_creme")
    # Tablier avant galbé
    lp_bloc("tablier", (0, -0.52, 0.64), (0.50, 0.12, 0.78), "v_menthe", rot=(0.18, 0, 0), effile=0.82)
    lp_bloc("nez_vespa", (0, -0.58, 0.62), (0.14, 0.10, 0.44), "v_chrome", rot=(0.18, 0, 0))
    # Colonne & guidon + phare rond
    lp_tube("colonne", (0, -0.52, 0.45), (0, -0.44, 1.06), 0.055, "v_menthe", n=8)
    lp_bloc("guidon_tete", (0, -0.44, 1.08), (0.64, 0.14, 0.12), "v_menthe")
    lp_tube("poignees", (-0.40, -0.42, 1.08), (0.40, -0.42, 1.08), 0.032, "v_noir", n=8)
    lp_tube("phare_corps", (0, -0.52, 1.10), (0, -0.59, 1.10), 0.11, "v_chrome", n=12)
    lp_tube("phare_verre", (0, -0.58, 1.10), (0, -0.61, 1.10), 0.095, "v_phare", n=12)
    # Coque arrière Vespa (coques latérales rondes)
    lp_boule("coque_arr", (0, 0.52, 0.48), 0.36, "v_menthe", sx=0.92, sy=1.45, sz=0.72, sub=1)
    # Selle en cuir marron
    lp_bloc("selle", (0, 0.34, 0.76), (0.36, 0.64, 0.14), "v_cuir", effile=0.85)
    # Feu arrière + porte-bagages chromé
    lp_bloc("feu_arr", (0, 0.98, 0.56), (0.12, 0.08, 0.10), "v_rouge_em")
    lp_bloc("porte_bag", (0, 0.96, 0.70), (0.32, 0.24, 0.04), "v_chrome")
    exporter("vehicule_vespa")


def faire_moto():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    creer_mats()
    PARTS.clear()
    roue(-0.88, 0.32, 0.32, 0.14)
    roue(0.76, 0.32, 0.32, 0.18)
    # Châssis & bloc moteur
    lp_bloc("moteur", (0, 0.0, 0.38), (0.38, 0.85, 0.40), "v_noir")
    lp_bloc("cylindres", (0, -0.05, 0.48), (0.44, 0.42, 0.26), "v_chrome")
    # Réservoir sombre & violet
    lp_boule("reservoir", (0, -0.22, 0.78), 0.26, "v_violet", sx=0.88, sy=1.45, sz=0.72, sub=1)
    # Selle basse
    lp_bloc("selle_m", (0, 0.35, 0.66), (0.32, 0.58, 0.12), "v_noir", rot=(-0.12, 0, 0))
    # Fourche avant inclinée style chopper
    for sx in (-0.12, 0.12):
        lp_tube("fourche", (sx, -0.88, 0.32), (sx, -0.45, 1.02), 0.032, "v_chrome", n=8)
    lp_tube("guidon_m", (-0.42, -0.42, 1.08), (0.42, -0.42, 1.08), 0.028, "v_chrome", n=8)
    lp_tube("phare_m", (0, -0.60, 0.90), (0, -0.72, 0.90), 0.11, "v_phare", n=10)
    # Double pot d'échappement chromé
    for sx in (-0.24, 0.24):
        lp_tube("pot", (sx, -0.1, 0.24), (sx, 0.95, 0.32), 0.048, "v_chrome", n=8)
    exporter("vehicule_moto")


def lettre_bloc(pts_blocs, x0, y0, z0, mat):
    for dx, dz, sx, sz in pts_blocs:
        lp_bloc("lettre", (x0 + dx, y0, z0 + dz), (sx, 0.14, sz), mat)


def faire_fkc():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    creer_mats()
    PARTS.clear()
    # Socle & murs du stand fast-food FKC (façade vers -Y)
    lp_bloc("sol_fkc", (0, 0, 0.12), (7.6, 5.8, 0.24), "v_noir")
    lp_bloc("corps_fkc", (0, 0.2, 2.0), (7.0, 5.0, 3.6), "v_blanc")
    # Bandes rouges verticales emblématiques sur les côtés et la façade
    for sx in (-3.2, -1.8, 1.8, 3.2):
        lp_bloc("bande_r", (sx, -2.32, 2.0), (0.55, 0.08, 3.55), "v_rouge")
    # Bandeau supérieur rouge
    lp_bloc("bandeau_fkc", (0, 0.2, 3.85), (7.4, 5.4, 0.65), "v_rouge")
    lp_bloc("toit_fkc", (0, 0.2, 4.25), (7.2, 5.2, 0.22), "v_noir")
    # Comptoir de service + vitre + auvent rayé
    lp_bloc("comptoir", (0, -2.55, 0.72), (3.6, 0.75, 1.15), "v_rouge")
    lp_bloc("comptoir_top", (0, -2.55, 1.32), (3.8, 0.85, 0.10), "v_blanc")
    lp_bloc("vitrine", (0, -2.32, 2.25), (3.2, 0.12, 1.65), "v_vitre")
    for i in range(7):
        col = "v_rouge" if i % 2 == 0 else "v_blanc"
        lp_bloc("auvent", (-2.7 + i * 0.9, -2.85, 3.25), (0.9, 1.2, 0.16), col, rot=(0.25, 0, 0))
    # Seau géant FKC sur le toit !
    lp_cone("seau_base", (0, 0.0, 4.35), (0, 0.0, 6.45), 1.05, "v_blanc", n=14, r2=1.42)
    for k in range(6):
        a = k * math.pi / 3.0
        lp_bloc("seau_bande", (math.cos(a) * 1.24, math.sin(a) * 1.24, 5.4), (0.36, 0.12, 2.02), "v_rouge", rot=(0, 0, a + math.pi * 0.5))
    lp_cone("seau_bord", (0, 0.0, 6.38), (0, 0.0, 6.56), 1.48, "v_rouge", n=14, r2=1.50)
    # Morceaux de poulet croustillants dorés qui dépassent du seau !
    for pos_p in [(-0.5, 0.2, 6.65), (0.45, -0.2, 6.72), (0.0, 0.35, 6.82), (-0.25, -0.4, 6.62), (0.55, 0.35, 6.58)]:
        lp_boule("poulet", pos_p, 0.42, "v_or", sx=1.2, sy=0.9, sz=0.75, sub=1)
    # Lettres 3D lumineuses "F K C" sur le bandeau avant
    # F
    lettre_bloc([(-0.22, 0.0, 0.14, 0.62), (0.04, 0.24, 0.46, 0.14), (0.0, 0.02, 0.38, 0.12)], -1.15, -2.55, 3.85, "v_or")
    # K
    lettre_bloc([(-0.22, 0.0, 0.14, 0.62), (0.05, 0.14, 0.36, 0.14), (0.08, -0.14, 0.38, 0.14)], 0.0, -2.55, 3.85, "v_or")
    # C
    lettre_bloc([(-0.22, 0.0, 0.14, 0.62), (0.04, 0.24, 0.46, 0.14), (0.04, -0.24, 0.46, 0.14)], 1.15, -2.55, 3.85, "v_or")
    exporter("fkc_stand")


os.makedirs(OUT, exist_ok=True)
faire_vespa()
faire_moto()
faire_fkc()
