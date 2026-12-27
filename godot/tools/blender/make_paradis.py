# Paradis en ruine & Familiers personnels par classe (100% DA low-poly cel-shaded Onirique) :
#   - garde_fantome.glb     : Sentinelle spectrale du Paradis en ruine (hallebarde solaire, halo brisé)
#   - paradis_arche.glb     : Arche solaire brisée en marbre et or (décor du parcours céleste)
#   - familier_abeille.glb  : Abeille dodue fleurie (Blumenmann / floriste)
#   - familier_chouette.glb : Chouette arcanique à chapeau pointu (Magicien)
#   - familier_corbeau.glb  : Corbeau bandit à bandana rouge (Hors-la-loi)
#   - familier_lion.glb     : Lionceau doré à crinière flamboyante (Combattant)
# Usage : blender -b --factory-startup --python make_paradis.py -- <dossier sortie>

import bpy, bmesh, sys, os, math
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from lowpoly_base import *
from lowpoly_base import _fin

ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = ARGS[0]

MATS = {
    "pr_marbre": (0.88, 0.85, 0.78, 0.48, 0.05, (0, 0, 0), 0.0),
    "pr_marbre_f": (0.58, 0.56, 0.64, 0.58, 0.05, (0, 0, 0), 0.0),
    "pr_obs": (0.12, 0.13, 0.20, 0.36, 0.30, (0, 0, 0), 0.0),
    "pr_or": (0.92, 0.66, 0.14, 0.26, 0.78, (0, 0, 0), 0.0),
    "pr_soleil": (1.0, 0.74, 0.18, 0.22, 0.0, (1.0, 0.68, 0.16), 1.3),
    "pr_spectre": (0.48, 0.84, 1.0, 0.25, 0.0, (0.38, 0.78, 1.0), 0.95),
    "pr_spectre_f": (0.20, 0.42, 0.68, 0.42, 0.0, (0.16, 0.36, 0.62), 0.45),
    "pr_noir": (0.09, 0.09, 0.12, 0.58, 0.15, (0, 0, 0), 0.0),
    "pr_charbon": (0.20, 0.21, 0.26, 0.62, 0.10, (0, 0, 0), 0.0),
    "pr_blanc": (0.92, 0.92, 0.95, 0.48, 0.0, (0, 0, 0), 0.0),
    "pr_creme": (0.90, 0.84, 0.72, 0.55, 0.0, (0, 0, 0), 0.0),
    "pr_jaune": (0.94, 0.74, 0.14, 0.52, 0.0, (0, 0, 0), 0.0),
    "pr_ambre": (0.86, 0.42, 0.10, 0.58, 0.0, (0, 0, 0), 0.0),
    "pr_rose": (0.94, 0.42, 0.66, 0.52, 0.0, (0, 0, 0), 0.0),
    "pr_violet": (0.42, 0.24, 0.72, 0.56, 0.0, (0, 0, 0), 0.0),
    "pr_violet_f": (0.22, 0.12, 0.42, 0.62, 0.0, (0, 0, 0), 0.0),
    "pr_rouge": (0.82, 0.14, 0.16, 0.55, 0.0, (0, 0, 0), 0.0),
    "pr_rouge_em": (1.0, 0.22, 0.18, 0.22, 0.0, (1.0, 0.22, 0.18), 1.5),
}


def mats_pr():
    for k, (r, g, b, rough, metal, em, em_s) in MATS.items():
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


def exporter_pr(nom):
    bpy.ops.object.select_all(action="DESELECT")
    for o in PARTS:
        o.select_set(True)
    bpy.context.view_layer.objects.active = PARTS[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = nom
    bpy.ops.export_scene.gltf(
        filepath=os.path.join(OUT, nom + ".glb"),
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_yup=True,
        export_materials="EXPORT",
        export_animations=False,
    )
    print("PARADIS", nom, len(obj.data.polygons), "faces")


def pave_b(nom, c, s, mat, b=0.03, rot=(0, 0, 0)):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = V((v.co.x * s[0], v.co.y * s[1], v.co.z * s[2]))
    if b > 0.0:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=b, segments=1, affect="EDGES", clamp_overlap=True)
    R = Matrix.Rotation(rot[2], 4, "Z") @ Matrix.Rotation(rot[1], 4, "Y") @ Matrix.Rotation(rot[0], 4, "X")
    for v in bm.verts:
        v.co = (R @ v.co) + V(c)
    return _fin(nom, bm, mat)


# ---------------------------------------------------------------- 1. GARDE FANTÔME (Ennemi du Paradis en ruine)
def garde_fantome():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats_pr()
    PARTS.clear()
    # Bas du corps spectral flottant (lambeaux effilés au lieu de jambes : glisse à une vitesse folle)
    lp_cone("robe_main", (0, 0, 0.25), (0, 0, 1.32), 0.16, "pr_spectre_f", n=8, r2=0.38)
    for k in range(5):
        a = k * math.tau / 5.0
        lp_cone("lambeau", (math.cos(a) * 0.28, math.sin(a) * 0.22, 0.12 + (k % 2) * 0.15), (math.cos(a) * 0.22, math.sin(a) * 0.18, 0.92), 0.04, "pr_spectre", n=4, r2=0.14)
    # Cuirasse obsidienne & or
    pave_b("cuirasse", (0, 0, 1.56), (0.68, 0.44, 0.72), "pr_obs", b=0.07)
    pave_b("tabard", (0, -0.23, 1.24), (0.30, 0.06, 0.68), "pr_or", b=0.02)
    lp_boule("coeur_spec", (0, -0.25, 1.62), 0.11, "pr_spectre", sy=0.5, sub=1)
    # Épaulières ailées en or + cape flottante dans le dos
    for sx in (-1.0, 1.0):
        pave_b("epauliere", (sx * 0.48, 0, 1.82), (0.32, 0.36, 0.24), "pr_or", b=0.04, rot=(0, sx * -0.35, 0))
        lp_cone("pique_ep", (sx * 0.54, 0, 1.92), (sx * 0.72, 0.08, 2.24), 0.07, "pr_or", n=4, r2=0.01)
        lp_cone("bras_g", (sx * 0.44, 0, 1.72), (sx * 0.58, -0.24, 1.24), 0.09, "pr_obs", n=6, r2=0.07)
        lp_boule("gant_g", (sx * 0.60, -0.30, 1.18), 0.10, "pr_or", sub=1)
    pave_b("cape", (0, 0.28, 1.38), (0.66, 0.08, 1.24), "pr_spectre_f", b=0.02, rot=(0.18, 0, 0))
    # Heaume spectral couronné + yeux azur lumineux + demi-halo doré brisé
    lp_cone("heaume", (0, 0, 1.94), (0, 0, 2.48), 0.24, "pr_obs", n=8, r2=0.16)
    pave_b("visiere", (0, -0.20, 2.16), (0.28, 0.08, 0.10), "pr_noir", b=0.015)
    for sx in (-0.07, 0.07):
        lp_boule("oeil_g", (sx, -0.245, 2.16), 0.036, "pr_spectre", sy=0.5, sub=1)
    for k in range(7):
        ang = math.radians(-105 + k * 35)
        if k == 4:
            continue  # halo brisé !
        px, pz = math.sin(ang) * 0.56, 2.34 + math.cos(ang) * 0.56
        lp_cone("halo_p", (px * 0.86, 0.18, 2.34 + math.cos(ang) * 0.48), (px * 1.14, 0.18, 2.34 + math.cos(ang) * 0.64), 0.06, "pr_soleil", n=4, r2=0.02)
    # Grande hallebarde solaire tenue en main droite (-X)
    lp_tube("hampe", (-0.60, -0.32, 0.20), (-0.60, -0.58, 2.86), 0.038, "pr_or", n=6)
    lp_cone("pointe_h", (-0.60, -0.58, 2.82), (-0.60, -0.66, 3.45), 0.095, "pr_spectre", n=4, r2=0.01)
    pave_b("croissant_h", (-0.60, -0.78, 2.74), (0.06, 0.44, 0.62), "pr_soleil", b=0.02, rot=(0.25, 0, 0))
    exporter_pr("garde_fantome")


# ---------------------------------------------------------------- 2. ARCHE DU PARADIS EN RUINE
def paradis_arche():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats_pr()
    PARTS.clear()
    for sx in (-1.0, 1.0):
        pave_b("socle", (sx * 4.4, 0, 0.6), (2.2, 2.2, 1.2), "pr_marbre_f", b=0.08)
        lp_cone("col", (sx * 4.4, 0, 1.2), (sx * 4.4, 0, 7.2 if sx < 0 else 5.8), 0.88, "pr_marbre", n=10, r2=0.72)
        pave_b("chap", (sx * 4.4, 0, 7.4 if sx < 0 else 6.0), (2.1, 2.1, 0.65), "pr_or", b=0.06)
    # Arche brisée en haut (segment gauche complet, droite effondrée)
    for k in range(5):
        a = math.radians(-85 + k * 24)
        px, pz = math.sin(a) * 4.4, 7.2 + math.cos(a) * 3.4
        pave_b("voussoir", (px, 0, pz), (1.45, 1.55, 0.92), "pr_marbre" if k % 2 == 0 else "pr_or", b=0.06, rot=(0, -a, 0))
    exporter_pr("paradis_arche")


# ---------------------------------------------------------------- 3. FAMILIER ABEILLE FLEURIE (Blumenmann)
def familier_abeille():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats_pr()
    PARTS.clear()
    # Corps dodu rayé or & noir
    lp_boule("ab_corps", (0, 0.04, 0.0), 0.175, "pr_jaune", sx=0.95, sy=1.22, sz=0.92, sub=1)
    for dy, r in ((-0.04, 0.165), (0.09, 0.158)):
        lp_tube("ab_ray", (0, dy - 0.03, 0.0), (0, dy + 0.03, 0.0), r, "pr_noir", n=10)
    lp_cone("ab_dard", (0, 0.24, -0.02), (0, 0.34, -0.04), 0.055, "pr_noir", n=6, r2=0.008)
    # Grands yeux mignons + antennes + petite fleur rose posée sur la tête !
    for sx in (-1.0, 1.0):
        lp_boule("ab_oeil", (sx * 0.085, -0.155, 0.05), 0.042, "pr_noir", sy=0.55, sub=1)
        lp_boule("ab_ref", (sx * 0.075, -0.175, 0.065), 0.015, "pr_blanc", sub=1)
        lp_tube("ab_ant", (sx * 0.05, -0.11, 0.14), (sx * 0.09, -0.19, 0.26), 0.012, "pr_noir", n=4)
        lp_boule("ab_ant_b", (sx * 0.09, -0.19, 0.265), 0.022, "pr_jaune", sub=1)
        # Ailes blanches inclinées reliées au dos
        pave_b("ab_aile", (sx * 0.19, 0.04, 0.16), (0.24, 0.14, 0.024), "pr_blanc", b=0.01, rot=(0.2, sx * -0.45, sx * 0.25))
    # Petite fleur rose pastel 3D sur son front (rappel cagoule de Blumenmann)
    for k in range(5):
        a = k * math.tau / 5.0
        lp_boule("ab_fl_p", (math.cos(a) * 0.052, -0.02 + math.sin(a) * 0.032, 0.185), 0.028, "pr_rose", sub=1)
    lp_boule("ab_fl_c", (0.0, -0.02, 0.198), 0.024, "pr_soleil", sub=1)
    exporter_pr("familier_abeille")


# ---------------------------------------------------------------- 4. FAMILIER CHOUETTE ARCANIQUE (Magicien)
def familier_chouette():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats_pr()
    PARTS.clear()
    lp_boule("ch_corps", (0, 0.02, 0.0), 0.17, "pr_violet", sx=0.95, sy=0.95, sz=1.18, sub=1)
    lp_boule("ch_ventre", (0, -0.09, -0.02), 0.115, "pr_creme", sx=0.9, sy=0.58, sz=0.92, sub=1)
    lp_cone("ch_bec", (0, -0.15, 0.08), (0, -0.23, 0.06), 0.038, "pr_jaune", n=4, r2=0.008)
    for sx in (-1.0, 1.0):
        lp_boule("ch_oeil", (sx * 0.075, -0.145, 0.12), 0.048, "pr_soleil", sy=0.45, sub=1)
        lp_boule("ch_pup", (sx * 0.072, -0.168, 0.12), 0.024, "pr_noir", sy=0.4, sub=1)
        pave_b("ch_aile", (sx * 0.19, 0.04, 0.02), (0.18, 0.14, 0.22), "pr_violet_f", b=0.02, rot=(0.2, sx * -0.45, sx * 0.2))
    # Petit chapeau pointu de magicien + bande dorée
    lp_cone("ch_bord", (0, 0.0, 0.19), (0, 0.0, 0.22), 0.21, "pr_violet_f", n=10, r2=0.20)
    lp_cone("ch_bande", (0, 0.0, 0.21), (0, 0.0, 0.25), 0.125, "pr_or", n=10, r2=0.115)
    lp_cone("ch_pte", (0, 0.0, 0.24), (0.04, 0.06, 0.48), 0.12, "pr_violet_f", n=8, r2=0.015)
    exporter_pr("familier_chouette")


# ---------------------------------------------------------------- 5. FAMILIER CORBEAU BANDIT (Hors-la-loi)
def familier_corbeau():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats_pr()
    PARTS.clear()
    lp_boule("cb_corps", (0, 0.06, 0.0), 0.145, "pr_charbon", sx=0.82, sy=1.35, sz=0.85, sub=1)
    lp_boule("cb_tete", (0, -0.15, 0.11), 0.115, "pr_noir", sub=1)
    lp_cone("cb_bec", (0, -0.22, 0.10), (0, -0.38, 0.07), 0.046, "pr_charbon", n=5, r2=0.008)
    # Bandana rouge bandit autour du cou !
    lp_cone("cb_band", (0, -0.09, 0.01), (0, -0.09, 0.08), 0.125, "pr_rouge", n=8, r2=0.115)
    lp_cone("cb_noeud", (0, 0.04, 0.04), (0.06, 0.22, -0.02), 0.036, "pr_rouge", n=4, r2=0.01)
    for sx in (-1.0, 1.0):
        lp_boule("cb_oeil", (sx * 0.065, -0.23, 0.135), 0.028, "pr_rouge_em", sub=1)
        pave_b("cb_aile", (sx * 0.20, 0.06, 0.06), (0.28, 0.16, 0.03), "pr_noir", b=0.01, rot=(0.25, sx * -0.45, sx * 0.18))
    lp_cone("cb_queue", (0, 0.22, -0.02), (0, 0.44, 0.04), 0.085, "pr_noir", n=5, r2=0.02)
    exporter_pr("familier_corbeau")


# ---------------------------------------------------------------- 6. FAMILIER LIONCEAU DORÉ (Combattant)
def familier_lion():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats_pr()
    PARTS.clear()
    lp_boule("li_corps", (0, 0.08, -0.02), 0.155, "pr_jaune", sx=0.88, sy=1.32, sz=0.82, sub=1)
    # Crinière ambre flamboyante en couronne
    for k in range(8):
        a = k * math.tau / 8.0
        lp_cone("li_crin", (math.cos(a) * 0.10, -0.10, 0.10 + math.sin(a) * 0.10),
                (math.cos(a) * 0.23, -0.04, 0.10 + math.sin(a) * 0.22), 0.075, "pr_ambre", n=4, r2=0.015)
    lp_boule("li_tete", (0, -0.16, 0.11), 0.135, "pr_jaune", sub=1)
    lp_boule("li_museau", (0, -0.27, 0.075), 0.062, "pr_creme", sx=1.1, sy=0.72, sz=0.72, sub=1)
    lp_boule("li_nez", (0, -0.31, 0.095), 0.024, "pr_noir", sub=1)
    for sx in (-1.0, 1.0):
        lp_boule("li_oeil", (sx * 0.06, -0.27, 0.135), 0.032, "pr_noir", sy=0.45, sub=1)
        lp_boule("li_ref", (sx * 0.052, -0.285, 0.146), 0.010, "pr_blanc", sub=1)
        pave_b("li_aile", (sx * 0.22, 0.08, 0.10), (0.24, 0.14, 0.03), "pr_or", b=0.01, rot=(0.2, sx * -0.45, sx * 0.25))
    lp_tube("li_q", (0, 0.25, 0.0), (0, 0.44, 0.12), 0.028, "pr_jaune", n=6)
    lp_boule("li_qt", (0, 0.46, 0.14), 0.052, "pr_ambre", sub=1)
    exporter_pr("familier_lion")


os.makedirs(OUT, exist_ok=True)
garde_fantome()
paradis_arche()
familier_abeille()
familier_chouette()
familier_corbeau()
familier_lion()
