# Modèles 3D low-poly stylisés (style Onirique, non cubique) dans Blender 5.2 :
#   - vehicule_vespa.glb, vehicule_moto.glb, fkc_stand.glb (améliorés)
#   - pnj_gerard.glb (doudoune noire matelassée, barbe grise, style make_heros)
#   - pnj_fkc.glb (employé FKC en uniforme rouge/blanc + casquette + tablier)
#   - arme_ak47.glb (AK-47 low-poly détaillée)
# Repère Blender : Z vers le haut, avant vers -Y (export_yup=True -> +Z dans Godot).

import bpy, bmesh, sys, os, math
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from lowpoly_base import *

ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = ARGS[0]

EXTRA_MATS = {
    "v_menthe": (0.36, 0.84, 0.72, 0.30, 0.18, (0, 0, 0), 0.0),
    "v_creme": (0.96, 0.94, 0.86, 0.38, 0.05, (0, 0, 0), 0.0),
    "v_cuir": (0.42, 0.22, 0.10, 0.62, 0.05, (0, 0, 0), 0.0),
    "v_noir": (0.10, 0.10, 0.12, 0.52, 0.22, (0, 0, 0), 0.0),
    "v_doudoune": (0.08, 0.09, 0.11, 0.42, 0.08, (0, 0, 0), 0.0),
    "v_jean": (0.20, 0.24, 0.34, 0.75, 0.0, (0, 0, 0), 0.0),
    "v_peau": (0.94, 0.74, 0.58, 0.75, 0.0, (0, 0, 0), 0.0),
    "v_barbe": (0.58, 0.58, 0.61, 0.85, 0.0, (0, 0, 0), 0.0),
    "v_cheveux": (0.32, 0.20, 0.12, 0.80, 0.0, (0, 0, 0), 0.0),
    "v_rose": (0.95, 0.55, 0.58, 0.75, 0.0, (0, 0, 0), 0.0),
    "v_chrome": (0.80, 0.84, 0.88, 0.16, 0.88, (0, 0, 0), 0.0),
    "v_violet": (0.48, 0.18, 0.68, 0.28, 0.35, (0, 0, 0), 0.0),
    "v_phare": (1.0, 0.96, 0.75, 0.10, 0.0, (1.0, 0.95, 0.72), 3.0),
    "v_rouge": (0.86, 0.10, 0.12, 0.38, 0.05, (0, 0, 0), 0.0),
    "v_rouge_em": (0.98, 0.16, 0.14, 0.20, 0.0, (0.98, 0.16, 0.14), 2.2),
    "v_blanc": (0.96, 0.96, 0.97, 0.45, 0.0, (0, 0, 0), 0.0),
    "v_or": (1.0, 0.82, 0.24, 0.30, 0.45, (1.0, 0.80, 0.22), 0.8),
    "v_vitre": (0.16, 0.28, 0.40, 0.12, 0.28, (0.2, 0.35, 0.45), 0.3),
    "v_bois": (0.50, 0.27, 0.11, 0.68, 0.0, (0, 0, 0), 0.0),
    "v_acier": (0.16, 0.17, 0.20, 0.35, 0.75, (0, 0, 0), 0.0),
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
    lp_tube("pneu", (-large * 0.5, y, z), (large * 0.5, y, z), r, "v_noir", n=16)
    lp_tube("jante", (-large * 0.56, y, z), (large * 0.56, y, z), r * 0.58, "v_chrome", n=12)
    lp_tube("moyeu", (-large * 0.62, y, z), (large * 0.62, y, z), r * 0.22, "v_noir", n=8)


def faire_vespa():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    creer_mats()
    PARTS.clear()
    roue(-0.70, 0.26, 0.26, 0.14)
    roue(0.64, 0.26, 0.26, 0.15)
    # Garde-boue avant arrondi + fourche
    lp_boule("garde_boue", (0, -0.70, 0.43), 0.23, "v_menthe", sx=0.78, sy=1.2, sz=0.65, sub=2)
    lp_tube("fourche_v", (0, -0.70, 0.26), (0, -0.54, 0.65), 0.045, "v_chrome", n=8)
    # Plancher plat avec baguettes chromées
    lp_bloc("plancher", (0, -0.05, 0.22), (0.48, 0.94, 0.07), "v_creme")
    for sx in (-0.16, 0.0, 0.16):
        lp_bloc("baguette", (sx, -0.05, 0.26), (0.03, 0.82, 0.015), "v_chrome")
    # Tablier avant galbé + cravate chromée
    lp_bloc("tablier", (0, -0.54, 0.64), (0.54, 0.13, 0.78), "v_menthe", rot=(0.18, 0, 0), effile=0.80)
    lp_boule("cravate", (0, -0.61, 0.64), 0.11, "v_chrome", sx=0.65, sy=0.55, sz=2.1, sub=1)
    # Colonne, guidon, rétroviseurs & phare rond
    lp_tube("colonne", (0, -0.54, 0.45), (0, -0.46, 1.06), 0.058, "v_menthe", n=10)
    lp_boule("guidon_tete", (0, -0.46, 1.08), 0.14, "v_menthe", sx=2.3, sy=0.75, sz=0.65, sub=1)
    lp_tube("poignees", (-0.42, -0.43, 1.08), (0.42, -0.43, 1.08), 0.034, "v_noir", n=8)
    for sx in (-0.30, 0.30):
        lp_tube("retro_tige", (sx, -0.46, 1.12), (sx * 1.25, -0.48, 1.26), 0.014, "v_chrome", n=6)
        lp_boule("retro", (sx * 1.25, -0.48, 1.28), 0.065, "v_chrome", sy=0.45, sub=1)
    lp_tube("phare_corps", (0, -0.54, 1.10), (0, -0.62, 1.10), 0.115, "v_chrome", n=14)
    lp_tube("phare_verre", (0, -0.61, 1.10), (0, -0.64, 1.10), 0.098, "v_phare", n=14)
    # Coque arrière galbée (ailes rondes de Vespa)
    lp_boule("coque_arr", (0, 0.50, 0.49), 0.37, "v_menthe", sx=0.95, sy=1.48, sz=0.72, sub=2)
    # Selle cuir biplace bien sculptée
    lp_boule("selle", (0, 0.32, 0.77), 0.24, "v_cuir", sx=0.88, sy=1.55, sz=0.42, sub=1)
    # Feu arrière + porte-bagages chromé
    lp_bloc("feu_arr", (0, 0.99, 0.56), (0.12, 0.08, 0.10), "v_rouge_em")
    lp_bloc("porte_bag", (0, 0.97, 0.70), (0.34, 0.24, 0.04), "v_chrome")
    exporter("vehicule_vespa")


def faire_moto():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    creer_mats()
    PARTS.clear()
    roue(-0.88, 0.32, 0.32, 0.15)
    roue(0.76, 0.32, 0.32, 0.19)
    lp_bloc("moteur", (0, 0.0, 0.38), (0.38, 0.85, 0.40), "v_noir")
    lp_bloc("cylindres", (0, -0.05, 0.48), (0.46, 0.44, 0.28), "v_chrome")
    lp_boule("reservoir", (0, -0.22, 0.78), 0.27, "v_violet", sx=0.90, sy=1.48, sz=0.72, sub=2)
    lp_boule("selle_m", (0, 0.34, 0.67), 0.20, "v_noir", sx=0.88, sy=1.45, sz=0.38, sub=1)
    for sx in (-0.12, 0.12):
        lp_tube("fourche", (sx, -0.88, 0.32), (sx, -0.45, 1.02), 0.034, "v_chrome", n=8)
    lp_tube("guidon_m", (-0.44, -0.42, 1.08), (0.44, -0.42, 1.08), 0.030, "v_chrome", n=8)
    lp_tube("phare_m", (0, -0.60, 0.90), (0, -0.73, 0.90), 0.115, "v_phare", n=12)
    for sx in (-0.25, 0.25):
        lp_tube("pot", (sx, -0.1, 0.24), (sx, 0.96, 0.32), 0.05, "v_chrome", n=10)
    exporter("vehicule_moto")


def lettre_bloc(pts_blocs, x0, y0, z0, mat):
    for dx, dz, sx, sz in pts_blocs:
        lp_bloc("lettre", (x0 + dx, y0, z0 + dz), (sx, 0.14, sz), mat)


def faire_fkc():
    """Vrai restaurant fast-food low-poly façon KFC (façade brique/vitrée, toit mansardé rayé rouge & blanc, seau sur le toit)."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    creer_mats()
    PARTS.clear()
    # Trottoir béton + marches d'entrée
    lp_bloc("trottoir", (0, -0.3, 0.12), (10.6, 8.2, 0.24), "v_creme")
    lp_bloc("bordure", (0, -4.4, 0.08), (10.8, 0.25, 0.16), "v_acier")
    # Soubassement brique/bois sombre + murs blancs propres
    lp_bloc("soubassement", (0, 0.2, 0.70), (9.0, 6.4, 0.95), "v_cuir")
    lp_bloc("murs_fkc", (0, 0.2, 2.55), (8.8, 6.2, 2.85), "v_blanc")
    # Grandes baies vitrées panoramiques sur la façade (-Y) et les côtés avec montants noirs
    lp_bloc("baie_av_g", (-2.6, -2.92, 2.15), (2.4, 0.12, 1.95), "v_vitre")
    lp_bloc("baie_av_d", (2.6, -2.92, 2.15), (2.4, 0.12, 1.95), "v_vitre")
    for sx in (-3.8, -2.6, -1.4, 1.4, 2.6, 3.8):
        lp_bloc("montant", (sx, -2.96, 2.15), (0.10, 0.14, 2.05), "v_noir")
    # Double porte d'entrée vitrée au centre + poignées chrome + comptoir intérieur visible
    lp_bloc("porte_cadre", (0, -2.95, 1.72), (2.1, 0.16, 2.75), "v_noir")
    lp_bloc("porte_vitre", (0, -2.97, 1.72), (1.85, 0.12, 2.45), "v_vitre")
    for sx in (-0.12, 0.12):
        lp_tube("poignee_p", (sx, -3.08, 1.40), (sx, -3.08, 1.85), 0.025, "v_chrome", n=6)
    # Baies latérales + guichet drive sur le côté droit
    for sx in (-4.42, 4.42):
        lp_bloc("baie_lat", (sx, 0.2, 2.15), (0.12, 3.8, 1.85), "v_vitre")
    lp_bloc("auvent_drive", (4.95, 0.2, 3.15), (1.4, 3.2, 0.16), "v_rouge", rot=(0, 0.12, 0))
    # Bandeau supérieur rouge + auvent d'entrée
    lp_bloc("corniche_bas", (0, 0.2, 3.92), (9.4, 6.8, 0.22), "v_blanc")
    lp_bloc("auvent_av", (0, -3.55, 3.35), (4.6, 1.35, 0.18), "v_rouge", rot=(0.14, 0, 0))
    # Toit mansardé incliné emblématique rayé rouge & blanc !
    lp_bloc("toit_mansard", (0, 0.2, 4.55), (9.0, 6.4, 1.15), "v_blanc", effile=0.80)
    for i in range(9):
        if i % 2 == 0:
            x_b = -3.8 + i * 0.95
            lp_bloc("rayure_av", (x_b, -2.72, 4.55), (0.48, 0.14, 1.12), "v_rouge", rot=(-0.22, 0, 0))
            lp_bloc("rayure_ar", (x_b, 3.12, 4.55), (0.48, 0.14, 1.12), "v_rouge", rot=(0.22, 0, 0))
    lp_bloc("toit_plat", (0, 0.2, 5.16), (7.4, 5.2, 0.16), "v_acier")
    # Enseigne frontale rouge propre + lettres 3D blanches "F K C"
    lp_bloc("panneau_fkc", (0, -3.12, 4.55), (3.4, 0.22, 0.95), "v_rouge")
    lettre_bloc([(-0.22, 0.0, 0.14, 0.62), (0.04, 0.24, 0.46, 0.14), (0.0, 0.02, 0.38, 0.12)], -0.95, -3.26, 4.55, "v_blanc")
    lettre_bloc([(-0.22, 0.0, 0.14, 0.62), (0.05, 0.14, 0.36, 0.14), (0.08, -0.14, 0.38, 0.14)], 0.0, -3.26, 4.55, "v_blanc")
    lettre_bloc([(-0.22, 0.0, 0.14, 0.62), (0.04, 0.24, 0.46, 0.14), (0.04, -0.24, 0.46, 0.14)], 0.95, -3.26, 4.55, "v_blanc")
    # Seau iconique sur le toit (proportions propres, style enseigne KFC classique)
    lp_cone("socle_seau", (0, 0.2, 5.20), (0, 0.2, 5.55), 0.72, "v_acier", n=12, r2=0.62)
    lp_cone("seau_base", (0, 0.2, 5.50), (0, 0.2, 7.25), 0.92, "v_blanc", n=16, r2=1.24)
    for k in range(6):
        a = k * math.pi / 3.0
        lp_bloc("seau_bande", (math.cos(a) * 1.09, 0.2 + math.sin(a) * 1.09, 6.38), (0.30, 0.10, 1.72), "v_rouge", rot=(0, 0, a + math.pi * 0.5))
    lp_cone("seau_bord", (0, 0.2, 7.18), (0, 0.2, 7.36), 1.30, "v_rouge", n=16, r2=1.32)
    exporter("fkc_stand")


def perso_base(tunique, pantalon, bottes, cheveux, doudoune=False, fkc=False):
    """Vrai personnage low-poly stylisé Onirique (proportions et formes arrondies de make_heros.py)."""
    # Bassin & ceinture
    lp_boule("bassin", (0, 0, 0.86), 0.17, pantalon, sx=1.15, sy=0.88, sz=0.72, sub=1)
    lp_cone("ceinture", (0, 0, 0.89), (0, 0, 0.95), 0.195, "v_noir", n=10, r2=0.195)
    # Torse
    if doudoune:
        # Vraie doudoune noire matelassée en boudins arrondis !
        for z, r in [(0.96, 0.22), (1.06, 0.24), (1.16, 0.25), (1.25, 0.21)]:
            lp_boule("boudin", (0, 0, z), r, tunique, sx=1.12, sy=0.88, sz=0.42, sub=1)
        lp_cone("col_doud", (0, 0, 1.26), (0, 0, 1.35), 0.18, tunique, n=10, r2=0.16)
        lp_bloc("zip", (0, -0.21, 1.11), (0.025, 0.03, 0.36), "v_chrome")
    else:
        lp_cone("torse", (0, 0, 0.94), (0, 0, 1.28), 0.19, tunique, n=10, r2=0.23)
        lp_boule("epaules", (0, 0, 1.22), 0.22, tunique, sx=1.18, sy=0.78, sz=0.46, sub=1)
        if fkc:
            # Tablier blanc + col blanc + noeud papillon noir FKC
            lp_cone("tablier", (0, -0.02, 0.62), (0, -0.02, 1.18), 0.21, "v_blanc", n=10, r2=0.18)
            lp_bloc("noeud", (0, -0.21, 1.26), (0.09, 0.03, 0.045), "v_noir")
    # Tête expressive style Onirique
    lp_boule("tete", (0, -0.01, 1.47), 0.20, "v_peau", sx=1.04, sy=0.96, sz=1.0, sub=2)
    for s in (-1, 1):
        lp_boule("oeil", (s * 0.072, -0.178, 1.50), 0.052, "v_blanc", sy=0.45, sub=1)
        lp_boule("pupille", (s * 0.070, -0.202, 1.50), 0.030, "v_noir", sy=0.40, sub=1)
        lp_bloc("sourcil", (s * 0.078, -0.184, 1.565), (0.072, 0.022, 0.018), cheveux, rot=(0, -s * (0.22 if doudoune else 0.10), 0))
        lp_boule("oreille", (s * 0.202, 0, 1.47), 0.048, "v_peau", sx=0.5, sub=1)
        lp_boule("joue", (s * 0.105, -0.162, 1.43), 0.028, "v_rose", sy=0.3, sub=1)
    lp_boule("nez", (0, -0.202, 1.46), 0.028, "v_peau", sub=1)
    lp_bloc("bouche", (0, -0.188, 1.395), (0.058, 0.02, 0.015), "v_noir")
    if doudoune:
        # Gérard : dégarni sur le dessus, couronne de cheveux gris sur les côtés + barbe grise fournie
        lp_boule("cheveux_ar", (0, 0.05, 1.54), 0.19, cheveux, sx=1.06, sy=0.85, sz=0.55, sub=1)
        lp_boule("barbe", (0, -0.15, 1.38), 0.125, cheveux, sx=1.18, sy=0.72, sz=0.78, sub=1)
        lp_boule("moustache", (0, -0.205, 1.425), 0.048, cheveux, sx=1.65, sy=0.48, sz=0.42, sub=1)
    elif fkc:
        # Employé FKC : cheveux courts + casquette rouge & visière blanche
        lp_boule("cheveux_f", (0, 0.02, 1.56), 0.195, cheveux, sx=1.06, sy=1.0, sz=0.55, sub=1)
        lp_cone("casq", (0, 0.01, 1.58), (0, 0.01, 1.69), 0.215, "v_rouge", n=12, r2=0.19)
        lp_bloc("visiere_f", (0, -0.20, 1.59), (0.26, 0.16, 0.024), "v_blanc", rot=(0.15, 0, 0), effile=0.78)
        lp_boule("badge_f", (0, -0.215, 1.64), 0.032, "v_or", sy=0.4, sub=1)
    # Bras, mains, jambes, bottes
    for s in (-1, 1):
        lp_cone("bras", (s * 0.20, 0, 1.24), (s * 0.34, -0.02, 1.00), 0.075 if doudoune else 0.065, tunique, n=8, r2=0.06)
        lp_cone("avbras", (s * 0.34, -0.02, 1.00), (s * 0.38, -0.08, 0.82), 0.062 if doudoune else 0.050, tunique if doudoune else "v_peau", n=8, r2=0.048)
        lp_boule("main", (s * 0.39, -0.09, 0.78), 0.058, "v_peau", sub=1)
        lp_cone("cuisse", (s * 0.10, 0, 0.84), (s * 0.11, 0, 0.46), 0.088, pantalon, n=8, r2=0.072)
        lp_cone("jambe", (s * 0.11, 0, 0.46), (s * 0.11, 0.01, 0.12), 0.070, pantalon, n=8, r2=0.060)
        lp_bloc("pied", (s * 0.11, -0.05, 0.05), (0.13, 0.26, 0.10), bottes, effile=0.84)


def faire_gerard():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    creer_mats()
    PARTS.clear()
    perso_base("v_doudoune", "v_jean", "v_noir", "v_barbe", doudoune=True, fkc=False)
    exporter("pnj_gerard")


def faire_employe_fkc():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    creer_mats()
    PARTS.clear()
    perso_base("v_rouge", "v_noir", "v_noir", "v_cheveux", doudoune=False, fkc=True)
    exporter("pnj_fkc")


def faire_ak47():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    creer_mats()
    PARTS.clear()
    # Avant vers -Y (devient +Z dans Godot)
    lp_bloc("crosse", (0, 0.28, -0.03), (0.065, 0.34, 0.11), "v_bois", rot=(0.12, 0, 0), effile=0.85)
    lp_bloc("boitier", (0, -0.02, 0.0), (0.075, 0.34, 0.11), "v_acier")
    lp_bloc("poignee", (0, 0.08, -0.12), (0.055, 0.07, 0.15), "v_bois", rot=(-0.28, 0, 0))
    lp_bloc("garde_main", (0, -0.32, 0.0), (0.068, 0.28, 0.095), "v_bois")
    lp_tube("canon", (0, -0.44, 0.02), (0, -0.86, 0.02), 0.020, "v_acier", n=8)
    lp_tube("tube_gaz", (0, -0.18, 0.065), (0, -0.58, 0.065), 0.016, "v_acier", n=8)
    lp_bloc("mire", (0, -0.82, 0.06), (0.025, 0.03, 0.065), "v_acier")
    # Chargeur banane incurvé
    lp_bloc("charg_1", (0, -0.14, -0.14), (0.055, 0.09, 0.16), "v_acier", rot=(0.18, 0, 0))
    lp_bloc("charg_2", (0, -0.20, -0.27), (0.052, 0.085, 0.15), "v_acier", rot=(0.45, 0, 0))
    exporter("arme_ak47")


def faire_hoverboard():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    creer_mats()
    PARTS.clear()
    # Planche futuriste galbée (avant vers -Y -> +Z Godot)
    lp_boule("hb_corps", (0, 0, 0.14), 0.24, "v_acier", sx=1.05, sy=2.65, sz=0.22, sub=2)
    lp_boule("hb_bande", (0, 0, 0.16), 0.18, "v_vitre", sx=0.85, sy=2.1, sz=0.16, sub=1)
    for dy in (-0.42, 0.42):
        lp_cone("hb_turb", (0, dy, 0.04), (0, dy, 0.13), 0.17, "v_chrome", n=12, r2=0.19)
        lp_boule("hb_lum", (0, dy, 0.05), 0.14, "v_phare", sz=0.35, sub=1)
    for sx in (-0.24, 0.24):
        lp_bloc("hb_ailette", (sx, 0.18, 0.15), (0.08, 0.42, 0.04), "v_chrome", rot=(0, sx * 0.6, 0))
    exporter("vehicule_hoverboard")


def faire_gyropode():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    creer_mats()
    PARTS.clear()
    # Deux grandes roues latérales + plateforme + colonne + guidon + gyrophare
    for sx in (-0.36, 0.36):
        lp_tube("g_pneu", (sx - 0.06, 0, 0.24), (sx + 0.06, 0, 0.24), 0.24, "v_noir", n=16)
        lp_tube("g_jante", (sx - 0.07, 0, 0.24), (sx + 0.07, 0, 0.24), 0.14, "v_chrome", n=12)
        lp_boule("g_garde", (sx, 0, 0.34), 0.18, "v_jean", sx=0.55, sy=1.35, sz=0.65, sub=1)
    lp_bloc("g_plat", (0, 0, 0.20), (0.58, 0.46, 0.09), "v_jean")
    lp_tube("g_col", (0, -0.14, 0.24), (0, -0.20, 1.06), 0.045, "v_chrome", n=10)
    lp_tube("g_guidon", (-0.34, -0.20, 1.06), (0.34, -0.20, 1.06), 0.028, "v_noir", n=8)
    lp_bloc("g_gyro_b", (-0.11, -0.22, 1.14), (0.14, 0.10, 0.09), "v_vitre")
    lp_bloc("g_gyro_r", (0.11, -0.22, 1.14), (0.14, 0.10, 0.09), "v_rouge_em")
    exporter("vehicule_gyropode")


def faire_nuage():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    creer_mats()
    PARTS.clear()
    # Planche nuage céleste écarlate & or pour Samouraï
    for pos, r, sx, sy in [
        ((0, 0, 0.15), 0.28, 1.2, 2.2),
        ((0, -0.45, 0.18), 0.22, 1.0, 1.2),
        ((0, 0.48, 0.14), 0.24, 1.1, 1.3),
        ((-0.22, 0.12, 0.14), 0.18, 0.9, 1.2),
        ((0.22, 0.12, 0.14), 0.18, 0.9, 1.2),
    ]:
        lp_boule("nuage", pos, r, "v_rouge", sx=sx, sy=sy, sz=0.45, sub=2)
    lp_boule("nuage_or", (0, 0, 0.22), 0.20, "v_or", sx=0.95, sy=2.0, sz=0.22, sub=1)
    exporter("vehicule_nuage")


def faire_jet():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    creer_mats()
    PARTS.clear()
    # Mini jet-board supersonique pour Pilote
    lp_cone("jet_nez", (0, -0.10, 0.18), (0, -0.88, 0.18), 0.20, "v_or", n=12, r2=0.04)
    lp_cone("jet_corps", (0, 0.62, 0.18), (0, -0.10, 0.18), 0.18, "v_blanc", n=12, r2=0.20)
    lp_bloc("jet_ailes", (0, 0.18, 0.17), (1.28, 0.46, 0.05), "v_rouge", effile=0.72)
    for sx in (-0.28, 0.28):
        lp_bloc("jet_derive", (sx, 0.46, 0.28), (0.04, 0.26, 0.20), "v_or", rot=(0.25, 0, sx * -0.4))
    lp_cone("jet_tuyere", (0, 0.62, 0.18), (0, 0.78, 0.18), 0.15, "v_acier", n=12, r2=0.12)
    lp_boule("jet_flamme", (0, 0.80, 0.18), 0.12, "v_phare", sy=1.6, sub=1)
    exporter("vehicule_jet")


def faire_brancard():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    creer_mats()
    PARTS.clear()
    # Brancard turbo médical avec roulettes, barres chromées, matelas blanc et croix rouge
    lp_bloc("br_cadre", (0, 0, 0.22), (0.58, 1.38, 0.07), "v_chrome")
    lp_boule("br_matelas", (0, 0, 0.28), 0.28, "v_blanc", sx=1.0, sy=2.35, sz=0.22, sub=1)
    lp_bloc("br_croix1", (0, -0.25, 0.34), (0.28, 0.08, 0.02), "v_rouge_em")
    lp_bloc("br_croix2", (0, -0.25, 0.34), (0.08, 0.28, 0.02), "v_rouge_em")
    for sx in (-0.28, 0.28):
        lp_tube("br_barre", (sx, -0.58, 0.34), (sx, 0.58, 0.34), 0.02, "v_chrome", n=6)
        for dy in (-0.52, 0.52):
            lp_tube("br_pied", (sx, dy, 0.08), (sx, dy, 0.22), 0.022, "v_chrome", n=6)
            lp_tube("br_roue", (sx - 0.04, dy, 0.07), (sx + 0.04, dy, 0.07), 0.07, "v_noir", n=10)
    exporter("vehicule_brancard")


def faire_familier_chat():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    creer_mats()
    PARTS.clear()
    lp_boule("fc_corps", (0, 0.08, 0.0), 0.17, "v_or", sx=0.88, sy=1.25, sz=0.82, sub=2)
    lp_boule("fc_tete", (0, -0.14, 0.10), 0.16, "v_or", sx=1.08, sy=0.95, sz=0.92, sub=2)
    for sx in (-0.09, 0.09):
        lp_cone("fc_oreille", (sx, -0.14, 0.22), (sx * 1.35, -0.14, 0.36), 0.065, "v_or", n=6, r2=0.01)
        lp_boule("fc_oeil", (sx * 0.65, -0.27, 0.12), 0.036, "v_noir", sy=0.4, sub=1)
        lp_boule("fc_reflet", (sx * 0.60, -0.285, 0.13), 0.012, "v_blanc", sub=1)
        lp_boule("fc_aile", (sx * 2.4, 0.08, 0.10), 0.13, "v_blanc", sx=1.35, sy=0.75, sz=0.22, sub=1)
    lp_boule("fc_nez", (0, -0.29, 0.07), 0.02, "v_rose", sub=1)
    lp_tube("fc_queue", (0, 0.26, 0.02), (0, 0.42, 0.16), 0.035, "v_or", n=8)
    exporter("familier_chat")


def faire_familier_dragon():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    creer_mats()
    PARTS.clear()
    lp_boule("fd_corps", (0, 0.08, 0.0), 0.16, "v_rouge", sx=0.85, sy=1.45, sz=0.78, sub=2)
    lp_boule("fd_tete", (0, -0.18, 0.10), 0.13, "v_rouge", sx=0.92, sy=1.25, sz=0.85, sub=2)
    lp_boule("fd_ventre", (0, 0.06, -0.05), 0.13, "v_or", sx=0.75, sy=1.3, sz=0.55, sub=1)
    for sx in (-0.07, 0.07):
        lp_cone("fd_corne", (sx, -0.14, 0.19), (sx * 1.5, -0.06, 0.32), 0.032, "v_or", n=6, r2=0.008)
        lp_boule("fd_oeil", (sx * 0.85, -0.29, 0.12), 0.028, "v_phare", sub=1)
        lp_bloc("fd_aile", (sx * 3.4, 0.06, 0.12), (0.38, 0.24, 0.03), "v_or", rot=(0.15, 0, sx * 0.5))
    lp_cone("fd_queue", (0, 0.28, 0.0), (0, 0.56, 0.06), 0.055, "v_rouge", n=8, r2=0.012)
    exporter("familier_dragon")


def faire_familier_drone():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    creer_mats()
    PARTS.clear()
    lp_boule("dr_corps", (0, 0, 0), 0.19, "v_acier", sub=2)
    lp_boule("dr_coque", (0, 0.02, 0.06), 0.18, "v_blanc", sx=1.05, sy=1.05, sz=0.65, sub=2)
    lp_boule("dr_oeil", (0, -0.17, 0.0), 0.085, "v_vitre", sy=0.5, sub=1)
    lp_boule("dr_coeur", (0, -0.20, 0.0), 0.042, "v_phare", sub=1)
    for sx in (-0.26, 0.26):
        lp_boule("dr_aile", (sx, 0.02, 0.04), 0.09, "v_chrome", sx=0.45, sy=1.35, sz=0.85, sub=1)
    exporter("familier_drone")


def faire_frigo_vehicule():
    """Vrai réfrigérateur rétro pastel monté sur 4 roulettes avec porte entrouverte pleine de fleurs (avant vers -Y -> +Z Godot)."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    creer_mats()
    PARTS.clear()
    # 4 roulettes sous le frigo couché
    for sx in (-0.34, 0.34):
        for dy in (-0.52, 0.52):
            lp_tube("fr_roue", (sx - 0.05, dy, 0.12), (sx + 0.05, dy, 0.12), 0.12, "v_noir", n=12)
            lp_tube("fr_jante", (sx - 0.06, dy, 0.12), (sx + 0.06, dy, 0.12), 0.065, "v_chrome", n=8)
    # Caisse principale du frigo rétro blanc/menthe couché
    lp_bloc("fr_corps", (0, 0.0, 0.44), (0.82, 1.45, 0.54), "v_creme")
    lp_bloc("fr_bord", (0, 0.0, 0.72), (0.84, 1.47, 0.06), "v_menthe")
    # Poignée chromée sur le devant + guidon
    lp_tube("fr_poignee", (-0.26, -0.74, 0.52), (0.26, -0.74, 0.52), 0.03, "v_chrome", n=8)
    lp_tube("fr_col", (0, -0.58, 0.72), (0, -0.55, 1.12), 0.038, "v_chrome", n=8)
    lp_tube("fr_guidon", (-0.36, -0.55, 1.12), (0.36, -0.55, 1.12), 0.026, "v_noir", n=8)
    # Fleurs colorées qui débordent à l'avant et à l'arrière du frigo !
    for fx, fy, fz, col in [
        (-0.22, -0.76, 0.62, "v_rose"), (0.20, -0.76, 0.64, "v_or"), (0.0, -0.78, 0.58, "v_blanc"),
        (-0.24, 0.74, 0.60, "v_or"), (0.24, 0.74, 0.60, "v_rose"), (0.0, 0.76, 0.64, "v_menthe"),
    ]:
        lp_boule("fr_fl", (fx, fy, fz), 0.11, col, sub=1)
        lp_boule("fr_fl_c", (fx, fy + (-0.06 if fy < 0 else 0.06), fz), 0.05, "v_or", sub=1)
    exporter("vehicule_frigo")


os.makedirs(OUT, exist_ok=True)
faire_vespa()
faire_moto()
faire_fkc()
faire_gerard()
faire_employe_fkc()
faire_ak47()
faire_hoverboard()
faire_gyropode()
faire_nuage()
faire_jet()
faire_brancard()
faire_familier_chat()
faire_familier_dragon()
faire_familier_drone()
faire_frigo_vehicule()
