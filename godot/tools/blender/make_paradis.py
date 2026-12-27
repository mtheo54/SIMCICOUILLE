# Designs poussés — Paradis en ruine & Familiers personnels (100% DA low-poly cel-shaded Onirique) :
#   - garde_fantome.glb        : Sentinelle spectrale menaçante (armure multicouche, rainures, rivets/vis,
#                                heaume cornu, halo solaire brisé + éclats, grande hallebarde gravée)
#   - paradis_arche.glb        : Arche solaire brisée en marbre, rainures, chapiteaux ornés et or
#   - familier_dragon_tete.glb : Tête du bébé Ryū (inspiré de Kokuryū dans make_boss.py : bois de cerf,
#                                crinière en flammes, moustaches, crocs, yeux rubis féroces)
#   - familier_dragon_seg.glb  : Segment écaillé du corps serpentin (tuiles superposées + crête dorsale)
#   - familier_dragon_queue.glb: Queue effilée à panache de flammes
#   - familier_dragon.glb      : Version statique complète (aperçu/fallback)
#   - familier_abeille.glb     : Abeille fleurie détaillée (abdomen segmenté, double ailes, couronne fleurie)
#   - familier_chouette.glb    : Chouette arcanique (plumes étagées, aigrettes, lunettes laiton, chapeau étoilé)
#   - familier_corbeau.glb     : Corbeau bandit (plumes d'ailes/queue, bandoulière rivetée, bandana flottant)
#   - familier_lion.glb        : Lionceau doré (double crinière, plastron doré, ailes à plumes, queue touffue)
# Usage : blender -b --factory-startup --python make_paradis.py -- <dossier sortie>

import bpy, bmesh, sys, os, math, random
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from lowpoly_base import *
from lowpoly_base import _fin

ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = ARGS[0]

MATS = {
    "pr_marbre": (0.86, 0.83, 0.76, 0.48, 0.05, (0, 0, 0), 0.0),
    "pr_marbre_f": (0.50, 0.48, 0.56, 0.58, 0.08, (0, 0, 0), 0.0),
    "pr_obs": (0.10, 0.11, 0.18, 0.32, 0.42, (0, 0, 0), 0.0),
    "pr_obs_c": (0.20, 0.22, 0.32, 0.38, 0.52, (0, 0, 0), 0.0),
    "pr_acier": (0.48, 0.52, 0.60, 0.28, 0.82, (0, 0, 0), 0.0),
    "pr_or": (0.90, 0.64, 0.14, 0.24, 0.84, (0, 0, 0), 0.0),
    "pr_or_f": (0.54, 0.34, 0.07, 0.38, 0.72, (0, 0, 0), 0.0),
    "pr_soleil": (1.0, 0.74, 0.18, 0.18, 0.0, (1.0, 0.66, 0.14), 1.4),
    "pr_spectre": (0.34, 0.86, 1.0, 0.20, 0.0, (0.28, 0.80, 1.0), 1.4),
    "pr_spectre_f": (0.12, 0.24, 0.44, 0.44, 0.0, (0.10, 0.22, 0.42), 0.5),
    "pr_vide": (0.04, 0.04, 0.07, 0.55, 0.20, (0, 0, 0), 0.0),
    "pr_ryu_n": (0.07, 0.06, 0.10, 0.42, 0.22, (0, 0, 0), 0.0),
    "pr_ryu_c": (0.16, 0.13, 0.20, 0.48, 0.28, (0, 0, 0), 0.0),
    "pr_ryu_or": (0.88, 0.56, 0.14, 0.30, 0.65, (0, 0, 0), 0.0),
    "pr_rubis": (1.0, 0.12, 0.16, 0.18, 0.0, (1.0, 0.10, 0.14), 1.8),
    "pr_os": (0.88, 0.84, 0.72, 0.52, 0.0, (0, 0, 0), 0.0),
    "pr_noir": (0.08, 0.08, 0.11, 0.58, 0.15, (0, 0, 0), 0.0),
    "pr_charbon": (0.18, 0.19, 0.24, 0.60, 0.15, (0, 0, 0), 0.0),
    "pr_blanc": (0.90, 0.90, 0.94, 0.48, 0.0, (0, 0, 0), 0.0),
    "pr_creme": (0.88, 0.82, 0.70, 0.55, 0.0, (0, 0, 0), 0.0),
    "pr_jaune": (0.94, 0.72, 0.14, 0.50, 0.0, (0, 0, 0), 0.0),
    "pr_ambre": (0.84, 0.38, 0.08, 0.56, 0.0, (0, 0, 0), 0.0),
    "pr_rose": (0.92, 0.38, 0.62, 0.50, 0.0, (0, 0, 0), 0.0),
    "pr_violet": (0.38, 0.20, 0.68, 0.52, 0.0, (0, 0, 0), 0.0),
    "pr_violet_f": (0.18, 0.10, 0.38, 0.60, 0.0, (0, 0, 0), 0.0),
    "pr_rouge": (0.78, 0.12, 0.14, 0.52, 0.0, (0, 0, 0), 0.0),
    "pr_cuir": (0.38, 0.20, 0.10, 0.65, 0.05, (0, 0, 0), 0.0),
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


def pave_b(nom, c, s, mat, b=0.025, rot=(0, 0, 0)):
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


def rivet(pos, r=0.022, mat="pr_or"):
    lp_boule("rivet", pos, r, mat, sub=0)


# ============================================================================== 1. GARDE FANTÔME (Ultra-détaillé & menaçant !)
def garde_fantome():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats_pr()
    PARTS.clear()
    # --- Voile spectral inférieur (double couche de lambeaux acérés + aura vide) ---
    lp_cone("noyau_bas", (0, 0, 0.30), (0, 0, 1.38), 0.14, "pr_vide", n=8, r2=0.34)
    for k in range(8):
        a = k * math.tau / 8.0
        r0 = 0.24 if k % 2 == 0 else 0.31
        z_bas = 0.06 if k % 2 == 0 else 0.22
        lp_cone("lambeau", (math.cos(a) * r0, math.sin(a) * r0 * 0.78, z_bas),
                (math.cos(a) * 0.26, math.sin(a) * 0.20, 1.18), 0.025, "pr_spectre" if k % 3 == 0 else "pr_spectre_f", n=4, r2=0.14)
    # --- Tassettes / plaques d'armure de hanche articulées avec rainures & rivets ---
    lp_cone("ceinturon", (0, 0, 1.16), (0, 0, 1.30), 0.36, "pr_obs_c", n=8, r2=0.38)
    lp_cone("ceint_or", (0, 0, 1.21), (0, 0, 1.26), 0.39, "pr_or_f", n=8, r2=0.39)
    for k in range(6):
        a = k * math.tau / 6.0
        px, py = math.sin(a) * 0.38, -math.cos(a) * 0.30
        pave_b("tas_1", (px, py, 1.04), (0.24, 0.055, 0.34), "pr_obs", b=0.015, rot=(0.16 * math.cos(a), 0.16 * math.sin(a), a))
        pave_b("tas_trim", (px * 1.04, py * 1.04, 0.89), (0.25, 0.04, 0.045), "pr_or", b=0.008, rot=(0.16 * math.cos(a), 0.16 * math.sin(a), a))
        rivet((px * 1.08, py * 1.08, 1.16), 0.022, "pr_or")
    # Tabard impérial déchiré avant & arrière
    pave_b("tabard", (0, -0.31, 0.92), (0.28, 0.04, 0.72), "pr_obs_c", b=0.012, rot=(0.06, 0, 0))
    for k in range(3):
        pave_b("tab_rain", (0, -0.335, 1.08 - k * 0.18), (0.18 - k * 0.04, 0.025, 0.035), "pr_or", b=0.006)
    pave_b("tab_sig", (0, -0.342, 1.08), (0.06, 0.025, 0.34), "pr_spectre", b=0.006)
    # --- Cuirasse lourde rainurée en V avec fente spectrale, vis & gorgerin ---
    pave_b("torse_base", (0, 0, 1.62), (0.76, 0.48, 0.72), "pr_obs", b=0.075)
    pave_b("torse_plastron", (0, -0.10, 1.66), (0.64, 0.36, 0.54), "pr_obs_c", b=0.06)
    # Rainures diagonales en chevrons + fente lumineuse centrale (cœur spectral)
    for sx in (-1.0, 1.0):
        for z_r, w_r in ((1.78, 0.24), (1.64, 0.21), (1.50, 0.18)):
            pave_b("rainure", (sx * 0.16, -0.285, z_r), (w_r, 0.035, 0.042), "pr_or", b=0.006, rot=(0, sx * 0.28, 0))
            rivet((sx * (0.16 + w_r * 0.48), -0.298, z_r + 0.02), 0.022, "pr_acier")
            rivet((sx * 0.27, -0.27, z_r - 0.03), 0.018, "pr_or")
    pave_b("fente_coeur", (0, -0.292, 1.66), (0.075, 0.04, 0.40), "pr_vide", b=0.008)
    pave_b("coeur_lum", (0, -0.305, 1.66), (0.042, 0.028, 0.32), "pr_spectre", b=0.006)
    # Gorgerin blindé à étages (protège le cou)
    lp_cone("gorgerin_1", (0, 0, 1.94), (0, 0, 2.08), 0.34, "pr_obs_c", n=8, r2=0.29)
    lp_cone("gorgerin_or", (0, 0, 2.04), (0, 0, 2.09), 0.31, "pr_or", n=8, r2=0.31)
    for k in range(6):
        a = k * math.tau / 6.0
        rivet((math.sin(a) * 0.31, -math.cos(a) * 0.31, 2.06), 0.020, "pr_acier")
    # --- Épaulières massives à triple lame superposée + pointes & rivets ---
    for sx in (-1.0, 1.0):
        for j in range(3):
            pave_b("ep_lame", (sx * (0.48 + j * 0.08), 0.0, 1.96 - j * 0.14), (0.34, 0.44 - j * 0.04, 0.16),
                   "pr_obs_c" if j == 1 else "pr_obs", b=0.03, rot=(0, sx * (-0.32 - j * 0.18), 0))
            pave_b("ep_bord", (sx * (0.50 + j * 0.09), -0.02, 1.90 - j * 0.14), (0.35, 0.46 - j * 0.04, 0.035),
                   "pr_or", b=0.008, rot=(0, sx * (-0.32 - j * 0.18), 0))
            rivet((sx * (0.56 + j * 0.08), -0.22 + j * 0.02, 1.95 - j * 0.14), 0.022, "pr_acier")
            rivet((sx * (0.56 + j * 0.08), 0.22 - j * 0.02, 1.95 - j * 0.14), 0.022, "pr_acier")
        lp_cone("ep_corne", (sx * 0.52, 0.02, 2.04), (sx * 0.86, 0.16, 2.52), 0.09, "pr_or", n=4, r2=0.01)
        # Bras segmentés + brassards rainurés + gantelets griffus
        lp_cone("bras", (sx * 0.48, 0, 1.72), (sx * 0.62, -0.18, 1.38), 0.105, "pr_obs", n=8, r2=0.088)
        lp_cone("coude", (sx * 0.62, -0.18, 1.38), (sx * 0.65, -0.20, 1.32), 0.115, "pr_or", n=6, r2=0.09)
        lp_cone("avbras", (sx * 0.62, -0.18, 1.36), (sx * 0.68, -0.44, 1.06), 0.095, "pr_obs_c", n=8, r2=0.075)
        for dy in (-0.26, -0.34):
            rivet((sx * 0.66, dy, 1.24 + (dy + 0.26) * 0.9), 0.018, "pr_or")
        lp_boule("gantelet", (sx * 0.69, -0.48, 1.02), 0.105, "pr_or_f", sub=1)
        for f_i in (-1, 0, 1):
            lp_cone("griffe", (sx * (0.69 + f_i * 0.04), -0.54, 0.98), (sx * (0.71 + f_i * 0.05), -0.62, 0.86), 0.024, "pr_acier", n=4, r2=0.005)
    # --- Double cape déchirée tombante dans le dos ---
    pave_b("cape_int", (0, 0.28, 1.36), (0.78, 0.07, 1.56), "pr_spectre_f", b=0.02, rot=(0.20, 0, 0))
    for sx in (-0.28, 0.28):
        pave_b("cape_ext", (sx, 0.34, 1.44), (0.34, 0.06, 1.38), "pr_obs", b=0.015, rot=(0.24, sx * 0.18, 0))
        pave_b("cape_or", (sx, 0.37, 1.98), (0.36, 0.04, 0.06), "pr_or", b=0.008, rot=(0.24, sx * 0.18, 0))
    # --- Grand Heaume impérial cornu + fente d'yeux menaçante + crête + halo brisé + éclats ---
    lp_cone("heaume_b", (0, 0, 2.08), (0, -0.02, 2.58), 0.26, "pr_obs", n=8, r2=0.20)
    lp_cone("heaume_c", (0, -0.02, 2.52), (0, -0.02, 2.74), 0.21, "pr_obs_c", n=8, r2=0.08)
    # Visière biseautée en bec avec fentes de respiration verticales & rivets !
    pave_b("vis_plaque", (0, -0.22, 2.26), (0.30, 0.11, 0.26), "pr_obs_c", b=0.022)
    pave_b("vis_croix_v", (0, -0.278, 2.26), (0.045, 0.03, 0.28), "pr_or", b=0.006)
    pave_b("vis_croix_h", (0, -0.278, 2.31), (0.32, 0.03, 0.042), "pr_or", b=0.006)
    pave_b("vis_fente", (0, -0.268, 2.31), (0.28, 0.03, 0.07), "pr_vide", b=0.005)
    for sx in (-1.0, 1.0):
        pave_b("oeil_g", (sx * 0.078, -0.284, 2.31), (0.072, 0.025, 0.030), "pr_spectre", b=0.004, rot=(0, sx * -0.22, 0))
        for k in range(3):
            pave_b("fente_resp", (sx * (0.055 + k * 0.036), -0.278, 2.18), (0.016, 0.025, 0.07), "pr_vide", b=0.002)
        rivet((sx * 0.14, -0.268, 2.40), 0.016, "pr_acier")
        # Cornes courbées royales sur le heaume
        lp_cone("corne_1", (sx * 0.17, -0.02, 2.52), (sx * 0.34, 0.08, 2.86), 0.068, "pr_or_f", n=5, r2=0.042)
        lp_cone("corne_2", (sx * 0.34, 0.08, 2.86), (sx * 0.42, 0.18, 3.22), 0.044, "pr_or", n=5, r2=0.008)
    # Crête dorsale du heaume
    pave_b("crete_h", (0, 0.04, 2.74), (0.06, 0.36, 0.24), "pr_or", b=0.012, rot=(-0.22, 0, 0))
    # Grand Halo Solaire brisé flottant derrière le heaume + 6 pointes rayonnantes + éclats
    for k in range(12):
        if k in (2, 7):
            continue  # brisé !
        a = k * math.tau / 12.0
        px, pz = math.sin(a) * 0.72, 2.44 + math.cos(a) * 0.72
        pave_b("halo_arc", (px, 0.24, pz), (0.28, 0.07, 0.10), "pr_or", b=0.012, rot=(0, a, 0))
        if k % 2 == 0:
            lp_cone("halo_pte", (math.sin(a) * 0.76, 0.24, 2.44 + math.cos(a) * 0.76),
                    (math.sin(a) * 1.12, 0.24, 2.44 + math.cos(a) * 1.12), 0.068, "pr_soleil", n=4, r2=0.01)
    # --- Grande Hallebarde Solaire gravée (tenue en main droite -X) ---
    lp_tube("hampe", (-0.68, -0.46, 0.10), (-0.68, -0.62, 3.16), 0.040, "pr_obs_c", n=6)
    for z_ring in (0.45, 1.05, 1.65, 2.28, 2.72):
        yy = -0.46 - (z_ring - 0.10) / 3.06 * 0.16
        lp_cone("bague", (-0.68, yy, z_ring - 0.04), (-0.68, yy, z_ring + 0.04), 0.060, "pr_or", n=6, r2=0.060)
    lp_cone("pommeau", (-0.68, -0.46, 0.14), (-0.68, -0.44, -0.22), 0.065, "pr_or", n=4, r2=0.012)
    # Collet orné + pointe spectrale longue + grande lame en croissant double + contre-pointe
    pave_b("collet_h", (-0.68, -0.61, 2.94), (0.14, 0.22, 0.26), "pr_or", b=0.02)
    rivet((-0.75, -0.62, 2.96), 0.020, "pr_acier")
    rivet((-0.61, -0.62, 2.96), 0.020, "pr_acier")
    lp_cone("pointe_h", (-0.68, -0.62, 3.06), (-0.68, -0.68, 3.88), 0.095, "pr_spectre", n=4, r2=0.008)
    pave_b("lame_1", (-0.68, -0.84, 2.94), (0.045, 0.44, 0.48), "pr_acier", b=0.014, rot=(0.25, 0, 0))
    pave_b("lame_tr", (-0.68, -1.04, 2.96), (0.030, 0.14, 0.72), "pr_spectre", b=0.008, rot=(0.15, 0, 0))
    pave_b("lame_g", (-0.68, -0.80, 2.94), (0.062, 0.18, 0.16), "pr_or", b=0.01)
    lp_cone("contre_p", (-0.68, -0.50, 2.96), (-0.68, -0.18, 3.04), 0.075, "pr_or", n=4, r2=0.008)
    exporter_pr("garde_fantome")


# ============================================================================== 2. ARCHE DU PARADIS EN RUINE (ornée)
def paradis_arche():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats_pr()
    PARTS.clear()
    for sx in (-1.0, 1.0):
        h = 7.4 if sx < 0 else 5.8
        pave_b("socle_1", (sx * 4.4, 0, 0.45), (2.5, 2.5, 0.9), "pr_marbre_f", b=0.08)
        pave_b("socle_2", (sx * 4.4, 0, 1.08), (2.05, 2.05, 0.36), "pr_or_f", b=0.04)
        lp_cone("col", (sx * 4.4, 0, 1.26), (sx * 4.4, 0, h), 0.88, "pr_marbre", n=10, r2=0.72)
        for z_b in (2.6, 4.4):
            lp_cone("bag_c", (sx * 4.4, 0, z_b - 0.12), (sx * 4.4, 0, z_b + 0.12), 0.90, "pr_or", n=10, r2=0.90)
        pave_b("chap", (sx * 4.4, 0, h + 0.34), (2.25, 2.25, 0.68), "pr_or", b=0.07)
    for k in range(5):
        a = math.radians(-85 + k * 24)
        px, pz = math.sin(a) * 4.4, 7.2 + math.cos(a) * 3.4
        pave_b("voussoir", (px, 0, pz), (1.48, 1.58, 0.94), "pr_marbre" if k % 2 == 0 else "pr_or", b=0.07, rot=(0, -a, 0))
    exporter_pr("paradis_arche")


# ============================================================================== 3. BÉBÉ DRAGON SERPENTIN (inspiré de Kokuryū !)
def _construire_tete_ryu():
    """Tête du bébé Ryū fidèle à Kokuryū (make_boss.py) : museau long, bois de cerf, crinière, moustaches, crocs, yeux rubis !"""
    lp_boule("crane", (0, -0.10, 0.04), 0.24, "pr_ryu_n", sx=0.95, sy=1.15, sz=0.80, sub=2, bruit=0.03, graine=1)
    lp_cone("museau", (0, -0.24, 0.04), (0, -0.68, -0.01), 0.17, "pr_ryu_n", n=8, r2=0.105)
    lp_boule("nez", (0, -0.68, 0.02), 0.12, "pr_ryu_n", sx=1.15, sy=0.72, sz=0.75, sub=1)
    lp_cone("machoire", (0, -0.18, -0.09), (0, -0.62, -0.13), 0.13, "pr_ryu_n", n=7, r2=0.08)
    lp_bloc("langue", (0, -0.42, -0.05), (0.085, 0.36, 0.022), "pr_rubis")
    for s in (-1.0, 1.0):
        lp_boule("naseau", (s * 0.068, -0.72, 0.08), 0.048, "pr_ryu_c", sub=1)
        lp_boule("trou", (s * 0.075, -0.76, 0.075), 0.020, "pr_rubis", sub=1)
        pave_b("arcade", (s * 0.135, -0.32, 0.17), (0.12, 0.22, 0.06), "pr_ryu_n", b=0.012, rot=(0.25, s * 0.35, s * -0.25))
        lp_boule("oeil", (s * 0.145, -0.35, 0.115), 0.052, "pr_rubis", sx=0.6, sy=1.3, sz=0.62, sub=1)
        lp_cone("sourcil", (s * 0.15, -0.26, 0.19), (s * 0.32, -0.02, 0.36), 0.036, "pr_ryu_or", n=4)
        # Bois de cerf ramifiés (signature de Kokuryū !)
        lp_cone("bois1", (s * 0.11, -0.10, 0.20), (s * 0.21, 0.18, 0.48), 0.042, "pr_ryu_or", n=5, r2=0.026)
        lp_cone("bois2", (s * 0.21, 0.18, 0.48), (s * 0.19, 0.44, 0.58), 0.026, "pr_ryu_or", n=5)
        lp_cone("and1", (s * 0.16, 0.06, 0.36), (s * 0.33, 0.08, 0.56), 0.024, "pr_ryu_or", n=4)
        lp_cone("oreille", (s * 0.18, -0.05, 0.14), (s * 0.38, 0.12, 0.18), 0.055, "pr_ryu_n", n=4)
        # Moustaches qui ondulent vers l'arrière
        p0 = V((s * 0.105, -0.68, 0.03))
        for k in range(5):
            p1 = p0 + V((s * (0.095 - k * 0.015), 0.04 + k * 0.04, math.sin(k * 1.2) * 0.075))
            lp_cone("moust", p0, p1, 0.019 - k * 0.0028, "pr_ryu_or", n=4, r2=0.016 - k * 0.0025)
            p0 = p1
        # Crocs acérés
        for k in range(4):
            yy = -0.64 + k * 0.075
            lp_cone("croc_h", (s * 0.095, yy, -0.04), (s * 0.10, yy - 0.01, -0.10 - (0.06 if k == 0 else 0.0)), 0.018, "pr_os", n=4)
    # Crinière en couronne enflammée rejetée en arrière
    rnd = random.Random(4)
    for k in range(14):
        a = k * math.tau / 14.0
        r = 0.20
        x, z = math.cos(a) * r, 0.04 + math.sin(a) * r
        L = rnd.uniform(0.28, 0.50) * (1.15 if math.sin(a) > 0 else 0.85)
        lp_cone("meche", (x, 0.0, z), (x * 1.75, L, z + (z - 0.04) * 0.72), 0.068, "pr_ryu_n" if k % 3 else "pr_rouge", n=4)


def _construire_seg_ryu(echelle=1.0, avec_pattes=False):
    lp_cone("seg_t", (0, 0.22 * echelle, 0), (0, -0.22 * echelle, 0), 0.18 * echelle, "pr_ryu_n", n=8, r2=0.18 * echelle)
    # Écailles en tuiles superposées + ventre doré/rouge sombre + crête dorsale
    for j in range(2):
        for k in range(5):
            a = math.radians(-10 + k * 200 / 4 + (20 if j % 2 else 0))
            yy = (0.11 - j * 0.16) * echelle
            pave_b("ecaille", (math.cos(a) * 0.17 * echelle, yy, math.sin(a) * 0.17 * echelle),
                   (0.04 * echelle, 0.16 * echelle, 0.12 * echelle), "pr_ryu_c" if (j + k) % 2 else "pr_ryu_n", b=0.006 * echelle, rot=(0, -a, 0))
    pave_b("ventre", (0, 0, -0.155 * echelle), (0.19 * echelle, 0.36 * echelle, 0.07 * echelle), "pr_ryu_or", b=0.012 * echelle)
    lp_cone("crete", (0, -0.05 * echelle, 0.16 * echelle), (0, 0.20 * echelle, 0.34 * echelle), 0.065 * echelle, "pr_rouge", n=4)
    if avec_pattes:
        for s in (-1.0, 1.0):
            lp_cone("p_br", (s * 0.14 * echelle, 0, -0.06 * echelle), (s * 0.32 * echelle, 0.12 * echelle, -0.24 * echelle), 0.065 * echelle, "pr_ryu_n", n=5, r2=0.042 * echelle)
            for k in range(3):
                a = (k - 1) * 0.45
                lp_cone("p_gr", (s * 0.32 * echelle, 0.12 * echelle, -0.24 * echelle),
                        (s * (0.36 + math.sin(a) * 0.10) * echelle, (0.04 - math.cos(a) * 0.06) * echelle, -0.34 * echelle), 0.025 * echelle, "pr_os", n=4)


def dragon_segments():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats_pr()
    PARTS.clear()
    _construire_tete_ryu()
    exporter_pr("familier_dragon_tete")

    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats_pr()
    PARTS.clear()
    _construire_seg_ryu(1.0, False)
    exporter_pr("familier_dragon_seg")

    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats_pr()
    PARTS.clear()
    _construire_seg_ryu(1.0, True)
    exporter_pr("familier_dragon_patte")

    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats_pr()
    PARTS.clear()
    lp_cone("q_bout", (0, -0.20, 0), (0, 0.42, 0.02), 0.16, "pr_ryu_n", n=7, r2=0.045)
    rnd = random.Random(9)
    for k in range(9):
        a = k * math.tau / 9.0
        lp_cone("q_pan", (math.cos(a) * 0.05, 0.34, math.sin(a) * 0.05),
                (math.cos(a) * 0.24, 0.84 + rnd.uniform(-0.1, 0.18), math.sin(a) * 0.24), 0.06, "pr_rouge" if k % 2 else "pr_ryu_or", n=4)
    exporter_pr("familier_dragon_queue")


def dragon_statique():
    """Version complète statique (si un écran/aperçu charge familier_dragon.glb seul)."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats_pr()
    PARTS.clear()
    # Courbe en S serpentin de la tête vers la queue
    _construire_tete_ryu()
    for i in range(5):
        u = float(i + 1)
        x = math.sin(u * 0.85) * 0.24
        y = 0.22 + u * 0.32
        z = math.cos(u * 0.7) * 0.10
        avant = len(PARTS)
        _construire_seg_ryu(1.0 - u * 0.08, i in (1, 3))
        for o in PARTS[avant:]:
            o.location += V((x, y, z))
    exporter_pr("familier_dragon")


# ============================================================================== 4. AUTRES FAMILIERS POUSSÉS
def familier_abeille():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats_pr()
    PARTS.clear()
    # Abdomen segmenté dodu rayé or & noir
    lp_boule("ab_tete", (0, -0.14, 0.02), 0.125, "pr_jaune", sx=1.08, sy=0.95, sz=1.0, sub=2)
    lp_boule("ab_thor", (0, 0.0, 0.0), 0.155, "pr_noir", sx=0.98, sy=0.92, sz=0.95, sub=2)
    lp_boule("ab_abd", (0, 0.18, -0.02), 0.175, "pr_jaune", sx=0.98, sy=1.18, sz=0.95, sub=2)
    for dy, r in ((0.11, 0.168), (0.23, 0.156)):
        lp_tube("ab_ray", (0, dy - 0.026, -0.02), (0, dy + 0.026, -0.02), r, "pr_noir", n=12)
    lp_cone("ab_dard", (0, 0.34, -0.04), (0, 0.44, -0.07), 0.052, "pr_noir", n=6, r2=0.008)
    for sx in (-1.0, 1.0):
        lp_boule("ab_oeil", (sx * 0.078, -0.23, 0.045), 0.044, "pr_noir", sy=0.52, sub=1)
        lp_boule("ab_ref", (sx * 0.070, -0.252, 0.062), 0.015, "pr_blanc", sub=1)
        lp_boule("ab_joue", (sx * 0.105, -0.215, -0.01), 0.026, "pr_rose", sy=0.35, sub=1)
        lp_tube("ab_ant", (sx * 0.05, -0.18, 0.12), (sx * 0.10, -0.26, 0.24), 0.012, "pr_noir", n=4)
        lp_boule("ab_ant_b", (sx * 0.10, -0.26, 0.248), 0.022, "pr_jaune", sub=1)
        # Double paire d'ailes nervurées reliées au thorax
        pave_b("ab_a1", (sx * 0.19, 0.0, 0.16), (0.27, 0.15, 0.020), "pr_blanc", b=0.008, rot=(0.24, sx * -0.45, sx * 0.28))
        pave_b("ab_a2", (sx * 0.15, 0.09, 0.13), (0.19, 0.11, 0.018), "pr_blanc", b=0.006, rot=(0.18, sx * -0.35, sx * 0.50))
        # Petites pattes repliées dessous
        lp_tube("ab_pat", (sx * 0.08, 0.02, -0.11), (sx * 0.12, 0.08, -0.19), 0.015, "pr_noir", n=4)
    # Couronne de fleur rose 3D + cœur doré
    for k in range(5):
        a = k * math.tau / 5.0
        lp_boule("ab_fl_p", (math.cos(a) * 0.055, -0.11 + math.sin(a) * 0.032, 0.155), 0.030, "pr_rose", sub=1)
    lp_boule("ab_fl_c", (0.0, -0.11, 0.172), 0.026, "pr_soleil", sub=1)
    exporter_pr("familier_abeille")


def familier_chouette():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats_pr()
    PARTS.clear()
    lp_boule("ch_corps", (0, 0.02, 0.0), 0.175, "pr_violet", sx=0.95, sy=0.95, sz=1.20, sub=2)
    lp_boule("ch_ventre", (0, -0.095, -0.02), 0.12, "pr_creme", sx=0.92, sy=0.58, sz=0.95, sub=1)
    lp_cone("ch_bec", (0, -0.16, 0.075), (0, -0.24, 0.055), 0.040, "pr_jaune", n=4, r2=0.008)
    for sx in (-1.0, 1.0):
        lp_boule("ch_oeil", (sx * 0.078, -0.15, 0.125), 0.050, "pr_soleil", sy=0.45, sub=1)
        lp_boule("ch_pup", (sx * 0.075, -0.173, 0.125), 0.025, "pr_noir", sy=0.4, sub=1)
        lp_cone("ch_aig", (sx * 0.10, -0.02, 0.16), (sx * 0.18, 0.02, 0.29), 0.045, "pr_violet_f", n=4, r2=0.008)
        # Plumes d'aile superposées
        for k in range(3):
            pave_b("ch_pl", (sx * (0.18 + k * 0.055), 0.04 + k * 0.02, 0.04 - k * 0.045),
                   (0.16, 0.13, 0.042), "pr_violet_f" if k % 2 == 0 else "pr_or_f", b=0.01, rot=(0.2, sx * -0.42, sx * (0.15 + k * 0.14)))
    # Chapeau pointu de magicien avec boucle dorée & étoile pendante
    lp_cone("ch_bord", (0, 0.0, 0.19), (0, 0.0, 0.225), 0.22, "pr_violet_f", n=12, r2=0.205)
    lp_cone("ch_bande", (0, 0.0, 0.215), (0, 0.0, 0.26), 0.13, "pr_or", n=10, r2=0.118)
    lp_cone("ch_pte", (0, 0.0, 0.25), (0.05, 0.07, 0.50), 0.122, "pr_violet_f", n=8, r2=0.015)
    lp_boule("ch_et", (0.05, 0.07, 0.51), 0.032, "pr_soleil", sub=1)
    exporter_pr("familier_chouette")


def familier_corbeau():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats_pr()
    PARTS.clear()
    lp_boule("cb_corps", (0, 0.06, 0.0), 0.148, "pr_charbon", sx=0.84, sy=1.38, sz=0.86, sub=2)
    lp_boule("cb_tete", (0, -0.15, 0.115), 0.118, "pr_noir", sub=2)
    lp_cone("cb_bec", (0, -0.22, 0.105), (0, -0.40, 0.065), 0.048, "pr_acier", n=5, r2=0.008)
    # Bandoulière cuir rivetée + bandana rouge flottant !
    pave_b("cb_band_c", (0, 0.0, 0.02), (0.26, 0.04, 0.22), "pr_cuir", b=0.008, rot=(0.45, 0.25, 0))
    rivet((0.10, -0.04, 0.06), 0.018, "pr_or")
    lp_cone("cb_band", (0, -0.09, 0.01), (0, -0.09, 0.085), 0.13, "pr_rouge", n=8, r2=0.118)
    for k in (-1, 1):
        pave_b("cb_noeud", (k * 0.045, 0.14, 0.03), (0.045, 0.18, 0.024), "pr_rouge", b=0.005, rot=(0.2, 0, k * 0.28))
    for sx in (-1.0, 1.0):
        lp_boule("cb_oeil", (sx * 0.068, -0.235, 0.14), 0.028, "pr_rubis", sub=1)
        for k in range(3):
            pave_b("cb_aile", (sx * (0.18 + k * 0.07), 0.06 + k * 0.04, 0.06 - k * 0.02),
                   (0.24, 0.14, 0.026), "pr_noir" if k % 2 == 0 else "pr_charbon", b=0.006, rot=(0.25, sx * -0.45, sx * (0.15 + k * 0.14)))
    for k in (-1, 0, 1):
        pave_b("cb_q", (k * 0.045, 0.34, 0.02), (0.055, 0.26, 0.024), "pr_noir", b=0.005, rot=(0.1, 0, k * 0.18))
    exporter_pr("familier_corbeau")


def familier_lion():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats_pr()
    PARTS.clear()
    lp_boule("li_corps", (0, 0.08, -0.02), 0.158, "pr_jaune", sx=0.88, sy=1.34, sz=0.82, sub=2)
    pave_b("li_plastron", (0, -0.06, -0.05), (0.18, 0.14, 0.12), "pr_or", b=0.02)
    rivet((0, -0.135, -0.04), 0.024, "pr_rubis")
    # Double crinière flamboyante superposée
    for rang, r_in, r_out, mat_m in ((10, 0.10, 0.25, "pr_ambre"), (8, 0.09, 0.19, "pr_jaune")):
        for k in range(rang):
            a = k * math.tau / rang + (0.2 if rang == 8 else 0.0)
            lp_cone("li_crin", (math.cos(a) * r_in, -0.11, 0.10 + math.sin(a) * r_in),
                    (math.cos(a) * r_out, -0.05, 0.10 + math.sin(a) * r_out), 0.072, mat_m, n=4, r2=0.014)
    lp_boule("li_tete", (0, -0.16, 0.11), 0.138, "pr_jaune", sub=2)
    lp_boule("li_museau", (0, -0.275, 0.075), 0.065, "pr_creme", sx=1.1, sy=0.72, sz=0.72, sub=1)
    lp_boule("li_nez", (0, -0.315, 0.095), 0.025, "pr_noir", sub=1)
    for sx in (-1.0, 1.0):
        lp_boule("li_oeil", (sx * 0.062, -0.275, 0.135), 0.032, "pr_noir", sy=0.45, sub=1)
        lp_boule("li_ref", (sx * 0.054, -0.290, 0.146), 0.010, "pr_blanc", sub=1)
        for k in range(3):
            pave_b("li_aile", (sx * (0.20 + k * 0.065), 0.08 + k * 0.03, 0.10 - k * 0.02),
                   (0.20, 0.12, 0.024), "pr_or" if k % 2 == 0 else "pr_creme", b=0.008, rot=(0.2, sx * -0.45, sx * (0.20 + k * 0.14)))
    lp_tube("li_q", (0, 0.25, 0.0), (0, 0.44, 0.12), 0.028, "pr_jaune", n=6)
    lp_boule("li_qt", (0, 0.46, 0.14), 0.054, "pr_ambre", sub=1)
    exporter_pr("familier_lion")


os.makedirs(OUT, exist_ok=True)
garde_fantome()
paradis_arche()
dragon_segments()
dragon_statique()
familier_abeille()
familier_chouette()
familier_corbeau()
familier_lion()
