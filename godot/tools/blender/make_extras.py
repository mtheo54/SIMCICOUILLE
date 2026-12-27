# Modèles 3D low-poly dans la DA d'Onirique (facettes plates, normales propres, silhouettes nettes) :
#   - vehicule_frigo.glb     : vrai frigo vintage lourd couché sur le dos, SANS roues ni guidon (surf/glissade + étincelles)
#   - vehicule_vespa.glb     : Vespa rétro affinée (tablier galbé, coques lisses, selle cuir, phare rond, rétros)
#   - vehicule_moto.glb      : Moto chopper/cruiser stylisée (fourche inclinée, moteur V-twin, réservoir goutte, pots)
#   - vehicule_gyropode.glb  : Gyropode de patrouille (garde-boue, console profilée, gyrophare intégré)
#   - vehicule_hoverboard.glb: Hoverboard plasma biseauté (anneaux répulseurs, ailettes, veines néon)
#   - vehicule_nuage.glb     : Nuage céleste tourbillonnant écarlate & or (couches superposées)
#   - vehicule_jet.glb       : Mini jet-board à ailes delta, prise d'air et tuyère lumineuse
#   - vehicule_brancard.glb  : Brancard médical turbo (cadre tubulaire, matelas, oreiller, sangle, croix intégrée)
#   - familier_chat.glb      : Chat ailé doré (style faune d'Onirique, ailes à plumes inclinées)
#   - familier_dragon.glb    : Mini-dragon (style bestiaire, vraies ailes en éventail, cornes, ventre doré)
#   - familier_drone.glb     : Drone compagnon sphérique à visière cyan et propulseurs latéraux
#   - fkc_stand.glb          : Restaurant FKC (enseigne "FKC" corrigée, toit mansardé rayé, vitrines, seau)
#   - arme_ak47.glb          : AK-47 low-poly propre (crosse bois, chargeur banane, tube de gaz, mire)
# Repère Blender : Z vers le haut, avant vers -Y (export_yup=True -> +Z dans Godot).

import bpy, bmesh, sys, os, math
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from lowpoly_base import *

ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = ARGS[0]
SEUL = set(os.environ.get("SEUL", "").split(",")) - {""}

EXTRA_MATS = {
    "v_menthe": (0.24, 0.72, 0.60, 0.35, 0.12, (0, 0, 0), 0.0),
    "v_menthe_f": (0.14, 0.44, 0.36, 0.45, 0.10, (0, 0, 0), 0.0),
    "v_creme": (0.88, 0.84, 0.74, 0.42, 0.04, (0, 0, 0), 0.0),
    "v_ivoire": (0.90, 0.87, 0.80, 0.32, 0.08, (0, 0, 0), 0.0),
    "v_givre": (0.68, 0.88, 0.98, 0.25, 0.12, (0.45, 0.78, 1.0), 0.45),
    "v_cuir": (0.42, 0.22, 0.10, 0.65, 0.04, (0, 0, 0), 0.0),
    "v_noir": (0.08, 0.08, 0.10, 0.55, 0.18, (0, 0, 0), 0.0),
    "v_acier": (0.18, 0.20, 0.24, 0.36, 0.72, (0, 0, 0), 0.0),
    "v_metal_b": (0.56, 0.60, 0.66, 0.30, 0.82, (0, 0, 0), 0.0),
    "v_chrome": (0.82, 0.86, 0.92, 0.18, 0.90, (0, 0, 0), 0.0),
    "v_jean": (0.18, 0.26, 0.44, 0.65, 0.08, (0, 0, 0), 0.0),
    "v_violet": (0.46, 0.18, 0.68, 0.30, 0.32, (0, 0, 0), 0.0),
    "v_violet_f": (0.24, 0.10, 0.38, 0.38, 0.25, (0, 0, 0), 0.0),
    "v_phare": (1.0, 0.96, 0.76, 0.10, 0.0, (1.0, 0.95, 0.72), 2.8),
    "v_cyan_em": (0.26, 0.90, 1.0, 0.15, 0.0, (0.26, 0.90, 1.0), 2.6),
    "v_bleu_em": (0.22, 0.55, 1.0, 0.18, 0.0, (0.22, 0.55, 1.0), 2.2),
    "v_rouge": (0.82, 0.12, 0.13, 0.42, 0.05, (0, 0, 0), 0.0),
    "v_rouge_f": (0.52, 0.07, 0.08, 0.52, 0.05, (0, 0, 0), 0.0),
    "v_rouge_em": (0.98, 0.18, 0.16, 0.20, 0.0, (0.98, 0.18, 0.16), 2.2),
    "v_blanc": (0.95, 0.95, 0.96, 0.48, 0.0, (0, 0, 0), 0.0),
    "v_rose": (0.96, 0.68, 0.78, 0.52, 0.0, (0, 0, 0), 0.0),
    "v_or": (0.96, 0.74, 0.18, 0.30, 0.48, (0, 0, 0), 0.0),
    "v_or_em": (1.0, 0.80, 0.25, 0.22, 0.20, (1.0, 0.78, 0.24), 1.4),
    "v_vitre": (0.16, 0.28, 0.42, 0.14, 0.25, (0.18, 0.32, 0.46), 0.22),
    "v_bois": (0.48, 0.26, 0.11, 0.70, 0.0, (0, 0, 0), 0.0),
    "v_brique": (0.54, 0.24, 0.16, 0.82, 0.0, (0, 0, 0), 0.0),
    "v_vert": (0.28, 0.68, 0.38, 0.65, 0.0, (0, 0, 0), 0.0),
    "v_beton": (0.76, 0.74, 0.70, 0.88, 0.0, (0, 0, 0), 0.0),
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


def exporter_extra(nom):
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


def lancer(nom, fn):
    if SEUL and nom not in SEUL:
        return
    bpy.ops.wm.read_factory_settings(use_empty=True)
    creer_mats()
    PARTS.clear()
    fn()
    exporter_extra(nom)


def pave_biseaute(nom, c, s, mat, b=0.04, rot=(0, 0, 0)):
    """Pavé low-poly aux arêtes chanfreinées (bevel plat) — silhouette bien plus riche qu'un cube."""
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


def _fin(nom, bm, mat):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return new_obj(nom, bm, mat, smooth=False)


def roue(y, z, r=0.28, large=0.12, mat_jante="v_chrome"):
    lp_tube("pneu", (-large * 0.5, y, z), (large * 0.5, y, z), r, "v_noir", n=16)
    lp_tube("jante", (-large * 0.54, y, z), (large * 0.54, y, z), r * 0.62, mat_jante, n=12)
    lp_tube("moyeu", (-large * 0.60, y, z), (large * 0.60, y, z), r * 0.24, "v_noir", n=8)
    for k in range(3):
        a = k * math.pi / 3.0
        lp_bloc("rayon", (0, y, z), (large * 1.12, r * 1.18, 0.025), "v_noir", rot=(a, 0, 0))


def fleur_3d(c, n_vec, taille=0.055, mat_pet="v_rose", mat_centre="v_or"):
    n_vec = V(n_vec).normalized()
    up_ref = V((0, 0, 1)) if abs(n_vec.z) < 0.9 else V((0, 1, 0))
    u = up_ref.cross(n_vec).normalized()
    v = n_vec.cross(u).normalized()
    base = V(c) + n_vec * 0.008
    for k in range(5):
        a = k * math.tau / 5.0
        p = base + (u * math.cos(a) + v * math.sin(a)) * taille * 0.72
        lp_boule("fl_p", tuple(p), taille * 0.52, mat_pet, sub=1)
    lp_boule("fl_c", tuple(base + n_vec * taille * 0.36), taille * 0.36, mat_centre, sub=1)


# ------------------------------------------------------------------------------ 1. FRIGO-LUGE (Blumenmann)
def frigo_vehicule():
    """Vrai réfrigérateur vintage lourd couché sur le dos : AUCUNE roue, AUCUN guidon.
    Il glisse sur ses patins métalliques et la grille arrière (étincelles en jeu)."""
    # Semelle / patins de glisse en acier brossé qui frottent le sol
    for sx in (-0.34, 0.34):
        pave_biseaute("patin", (sx, 0.0, 0.03), (0.10, 1.56, 0.06), "v_acier", b=0.012)
    # Grille de condenseur arrière en acier + tubes serpentins (visible sur les bords bas)
    pave_biseaute("dos_grille", (0.0, 0.0, 0.08), (0.76, 1.48, 0.06), "v_noir", b=0.015)
    for k in range(5):
        yy = -0.56 + k * 0.28
        lp_tube("tube_f", (-0.43, yy, 0.09), (0.43, yy, 0.09), 0.018, "v_metal_b", n=6)
    # Caisse principale rétro vert menthe biseautée (couchée à plat : longueur sur Y = 1.66 m, largeur 0.86 m)
    pave_biseaute("caisse", (0.0, 0.0, 0.27), (0.86, 1.66, 0.34), "v_menthe", b=0.065)
    # Bande chromée de ceinture sur le côté
    pave_biseaute("bande_c", (0.0, 0.0, 0.39), (0.885, 1.64, 0.03), "v_chrome", b=0.008)
    # Double porte sur le dessus (zone congélateur à l'avant -Y, grande porte à l'arrière +Y)
    pave_biseaute("porte_cong", (0.0, -0.52, 0.455), (0.80, 0.56, 0.09), "v_ivoire", b=0.045)
    pave_biseaute("porte_main", (0.0, 0.29, 0.455), (0.80, 1.00, 0.09), "v_ivoire", b=0.045)
    # Joint gris fin entre les deux portes + charnières chromées latérales
    pave_biseaute("joint_portes", (0.0, -0.225, 0.43), (0.81, 0.04, 0.06), "v_noir", b=0.005)
    for yy in (-0.68, -0.34, 0.0, 0.62):
        pave_biseaute("charniere", (-0.435, yy, 0.42), (0.04, 0.08, 0.06), "v_chrome", b=0.008)
    # Poignées rétro chromées plates sur le bord droit (ne gênent pas les pieds sur le dessus)
    for yy, L in ((-0.52, 0.28), (0.14, 0.42)):
        pave_biseaute("poignee_b", (0.37, yy, 0.485), (0.06, L, 0.04), "v_chrome", b=0.012)
        for dy in (-L * 0.36, L * 0.36):
            pave_biseaute("poignee_p", (0.37, yy + dy, 0.46), (0.045, 0.045, 0.05), "v_metal_b", b=0.008)
    # Bandeau glacé / évents de froid à l'arrière (+Y) qui brillent légèrement
    pave_biseaute("grille_ar", (0.0, 0.835, 0.27), (0.68, 0.04, 0.14), "v_metal_b", b=0.01)
    pave_biseaute("givre_ar", (0.0, 0.85, 0.27), (0.56, 0.03, 0.08), "v_givre", b=0.008)
    # Plaque pare-choc avant en acier brossé (c'est l'avant qui fend la route et fait des étincelles !)
    pave_biseaute("pare_choc_av", (0.0, -0.83, 0.14), (0.82, 0.08, 0.14), "v_metal_b", b=0.025)
    # Petits badges / autocollants fleurs pastel 3D sur les flancs (rappel cagoule de Blumenmann)
    fleur_3d((0.435, -0.52, 0.28), (1, 0, 0), 0.055, "v_rose", "v_or")
    fleur_3d((0.435, 0.15, 0.27), (1, 0, 0), 0.065, "v_rose", "v_or")
    fleur_3d((-0.435, -0.45, 0.27), (-1, 0, 0), 0.058, "v_rose", "v_or")
    fleur_3d((-0.435, 0.35, 0.28), (-1, 0, 0), 0.062, "v_rose", "v_or")
    fleur_3d((-0.24, -0.60, 0.50), (0, 0, 1), 0.048, "v_rose", "v_or")
    fleur_3d((-0.20, 0.56, 0.50), (0, 0, 1), 0.052, "v_rose", "v_or")


# ------------------------------------------------------------------------------ 2. VESPA RÉTRO (Ingénieur)
def vespa():
    roue(-0.68, 0.25, 0.25, 0.13)
    roue(0.62, 0.25, 0.25, 0.14)
    # Garde-boue avant profilé
    pave_biseaute("gb_av", (0, -0.68, 0.43), (0.20, 0.44, 0.18), "v_menthe", b=0.065)
    lp_tube("fourche_v", (0, -0.68, 0.25), (0, -0.52, 0.68), 0.04, "v_chrome", n=8)
    # Plancher plat + baguettes antidérapantes chromées
    pave_biseaute("plancher", (0, -0.02, 0.21), (0.48, 0.88, 0.07), "v_creme", b=0.02)
    for sx in (-0.16, 0.0, 0.16):
        lp_bloc("baguette", (sx, -0.02, 0.25), (0.026, 0.78, 0.014), "v_chrome")
    # Tablier avant galbé + cravate chromée
    pave_biseaute("tablier", (0, -0.49, 0.63), (0.54, 0.14, 0.78), "v_menthe", b=0.05, rot=(0.18, 0, 0))
    pave_biseaute("tablier_bas", (0, -0.40, 0.30), (0.50, 0.24, 0.22), "v_menthe", b=0.04, rot=(0.12, 0, 0))
    pave_biseaute("cravate", (0, -0.585, 0.62), (0.11, 0.06, 0.46), "v_chrome", b=0.022, rot=(0.18, 0, 0))
    # Colonne, tête de guidon, poignées, leviers, rétroviseurs & phare rond chromé
    lp_tube("colonne", (0, -0.50, 0.48), (0, -0.43, 1.04), 0.055, "v_menthe", n=10)
    pave_biseaute("tete_guidon", (0, -0.43, 1.07), (0.48, 0.18, 0.13), "v_menthe", b=0.045)
    lp_tube("poignees", (-0.42, -0.41, 1.07), (0.42, -0.41, 1.07), 0.030, "v_noir", n=8)
    for sx in (-0.28, 0.28):
        lp_tube("retro_tige", (sx, -0.42, 1.12), (sx * 1.28, -0.44, 1.26), 0.013, "v_chrome", n=6)
        pave_biseaute("retro", (sx * 1.30, -0.44, 1.28), (0.11, 0.04, 0.09), "v_chrome", b=0.02)
    lp_tube("phare_c", (0, -0.49, 1.08), (0, -0.58, 1.08), 0.105, "v_chrome", n=12)
    lp_tube("phare_v", (0, -0.57, 1.08), (0, -0.60, 1.08), 0.088, "v_phare", n=12)
    # Coques arrière effilées classiques (2 ailes lisses au lieu d'une boule bosselée)
    pave_biseaute("corps_ar", (0, 0.48, 0.48), (0.50, 0.88, 0.42), "v_menthe", b=0.11)
    for sx in (-0.23, 0.23):
        pave_biseaute("aile_ar", (sx, 0.50, 0.44), (0.20, 0.80, 0.34), "v_menthe_f", b=0.09)
    # Selle cuir biplace propre + sangle
    pave_biseaute("selle", (0, 0.33, 0.75), (0.34, 0.64, 0.15), "v_cuir", b=0.055)
    pave_biseaute("selle_sangle", (0, 0.32, 0.76), (0.355, 0.05, 0.16), "v_noir", b=0.01)
    # Feu arrière, porte-bagages chromé & pot latéral
    pave_biseaute("feu_ar", (0, 0.92, 0.54), (0.12, 0.08, 0.09), "v_rouge_em", b=0.02)
    pave_biseaute("porte_bag", (0, 0.92, 0.68), (0.32, 0.22, 0.035), "v_chrome", b=0.01)
    lp_tube("pot_v", (0.28, 0.20, 0.22), (0.30, 0.80, 0.24), 0.042, "v_metal_b", n=8)


# ------------------------------------------------------------------------------ 3. MOTO CRUISER (Hors-la-loi)
def moto():
    roue(-0.88, 0.31, 0.31, 0.14)
    roue(0.76, 0.31, 0.31, 0.19)
    # Garde-boue avant & arrière
    pave_biseaute("gb_av_m", (0, -0.82, 0.54), (0.17, 0.42, 0.12), "v_noir", b=0.04, rot=(0.45, 0, 0))
    pave_biseaute("gb_ar_m", (0, 0.76, 0.58), (0.23, 0.52, 0.16), "v_violet_f", b=0.055, rot=(-0.22, 0, 0))
    pave_biseaute("feu_ar_m", (0, 1.00, 0.52), (0.12, 0.06, 0.07), "v_rouge_em", b=0.015)
    # Cadre tubulaire + bloc moteur V-twin + ailettes
    pave_biseaute("cadre", (0, -0.06, 0.50), (0.26, 0.92, 0.24), "v_noir", b=0.035)
    lp_tube("cadre_av", (0, -0.44, 0.88), (0, -0.10, 0.34), 0.045, "v_noir", n=6)
    pave_biseaute("carter", (0, 0.04, 0.32), (0.34, 0.54, 0.22), "v_acier", b=0.04)
    for dy, ang in ((-0.12, -0.38), (0.12, 0.38)):
        pave_biseaute("cyl", (0, dy, 0.50), (0.30, 0.18, 0.28), "v_metal_b", b=0.025, rot=(ang, 0, 0))
        pave_biseaute("cyl_c", (0, dy + (0.04 if dy > 0 else -0.04), 0.62), (0.31, 0.19, 0.06), "v_chrome", b=0.015, rot=(ang, 0, 0))
    # Réservoir goutte d'eau sculpté violet métallique + bande noire
    pave_biseaute("reservoir", (0, -0.22, 0.78), (0.40, 0.68, 0.26), "v_violet", b=0.095, rot=(0.14, 0, 0))
    pave_biseaute("res_bande", (0, -0.22, 0.885), (0.09, 0.58, 0.05), "v_chrome", b=0.015, rot=(0.14, 0, 0))
    # Selle basse bobber cuir sombre
    pave_biseaute("selle_m", (0, 0.34, 0.64), (0.30, 0.52, 0.12), "v_cuir", b=0.045)
    # Fourche chopper inclinée, double tés, guidon cruiser, phare chromé
    for sx in (-0.12, 0.12):
        lp_tube("fourche", (sx, -0.88, 0.31), (sx, -0.45, 1.00), 0.032, "v_chrome", n=8)
    pave_biseaute("te_haut", (0, -0.46, 0.96), (0.30, 0.10, 0.045), "v_acier", b=0.01)
    pave_biseaute("te_bas", (0, -0.58, 0.76), (0.30, 0.10, 0.045), "v_acier", b=0.01)
    lp_tube("guidon_m", (-0.42, -0.38, 1.07), (0.42, -0.38, 1.07), 0.026, "v_chrome", n=8)
    for sx in (-0.16, 0.16):
        lp_tube("riser", (sx, -0.45, 0.98), (sx, -0.38, 1.07), 0.020, "v_chrome", n=6)
    lp_tube("phare_m", (0, -0.55, 0.84), (0, -0.68, 0.84), 0.11, "v_chrome", n=12)
    lp_tube("phare_mv", (0, -0.67, 0.84), (0, -0.70, 0.84), 0.092, "v_phare", n=12)
    # Double pots d'échappement chromés fuyants
    for sx in (-0.23, 0.23):
        lp_tube("pot_c", (sx, -0.14, 0.34), (sx, 0.08, 0.24), 0.034, "v_chrome", n=8)
        lp_tube("pot", (sx, 0.08, 0.24), (sx, 0.98, 0.31), 0.048, "v_chrome", n=10)
        lp_tube("pot_b", (sx, 0.96, 0.31), (sx, 1.01, 0.315), 0.036, "v_noir", n=8)


# ------------------------------------------------------------------------------ 4. GYROPODE POLICE (Policier)
def gyropode():
    for sx in (-0.37, 0.37):
        lp_tube("g_pneu", (sx - 0.06, 0, 0.24), (sx + 0.06, 0, 0.24), 0.24, "v_noir", n=16)
        lp_tube("g_jante", (sx - 0.068, 0, 0.24), (sx + 0.068, 0, 0.24), 0.15, "v_metal_b", n=12)
        pave_biseaute("g_garde", (sx, 0, 0.42), (0.16, 0.50, 0.16), "v_jean", b=0.055)
    # Plateforme texturée antidérapante + pare-chocs avant
    pave_biseaute("g_plat", (0, 0.0, 0.21), (0.60, 0.48, 0.10), "v_jean", b=0.025)
    pave_biseaute("g_tapis", (0, 0.02, 0.265), (0.50, 0.38, 0.02), "v_noir", b=0.006)
    pave_biseaute("g_av", (0, -0.25, 0.32), (0.48, 0.16, 0.24), "v_blanc", b=0.045)
    pave_biseaute("g_phare", (0, -0.34, 0.35), (0.28, 0.04, 0.07), "v_phare", b=0.01)
    # Colonne profilée + console police + guidon + gyrophare intégré
    pave_biseaute("g_col", (0, -0.18, 0.68), (0.14, 0.10, 0.72), "v_acier", b=0.025, rot=(0.08, 0, 0))
    pave_biseaute("g_console", (0, -0.21, 1.06), (0.34, 0.16, 0.12), "v_jean", b=0.03)
    lp_tube("g_guidon", (-0.36, -0.20, 1.07), (0.36, -0.20, 1.07), 0.028, "v_noir", n=8)
    for sx in (-0.32, 0.32):
        pave_biseaute("g_garde_m", (sx, -0.26, 1.07), (0.12, 0.09, 0.08), "v_blanc", b=0.02)
    pave_biseaute("g_gyro_socle", (0, -0.21, 1.13), (0.32, 0.11, 0.04), "v_noir", b=0.01)
    pave_biseaute("g_gyro_b", (-0.085, -0.21, 1.17), (0.14, 0.09, 0.07), "v_bleu_em", b=0.025)
    pave_biseaute("g_gyro_r", (0.085, -0.21, 1.17), (0.14, 0.09, 0.07), "v_rouge_em", b=0.025)


# ------------------------------------------------------------------------------ 5. HOVERBOARD PLASMA (Scientifique)
def hoverboard():
    # Châssis profilé biseauté avec pont central et bords latéraux blancs sci-fi
    pave_biseaute("hb_coque", (0, 0, 0.15), (0.44, 1.18, 0.085), "v_acier", b=0.03)
    pave_biseaute("hb_nez", (0, -0.58, 0.18), (0.34, 0.24, 0.07), "v_blanc", b=0.028, rot=(-0.22, 0, 0))
    pave_biseaute("hb_queue", (0, 0.58, 0.17), (0.36, 0.22, 0.07), "v_blanc", b=0.028, rot=(0.18, 0, 0))
    pave_biseaute("hb_grip", (0, 0, 0.195), (0.32, 0.88, 0.02), "v_noir", b=0.008)
    for sx in (-0.21, 0.21):
        lp_tube("hb_veine", (sx, -0.44, 0.16), (sx, 0.44, 0.16), 0.014, "v_cyan_em", n=6)
    for dy in (-0.36, 0.36):
        lp_cone("hb_turb", (0, dy, 0.045), (0, dy, 0.12), 0.16, "v_chrome", n=12, r2=0.19)
        lp_cone("hb_lum", (0, dy, 0.035), (0, dy, 0.055), 0.12, "v_cyan_em", n=12, r2=0.13)
    for sx in (-0.26, 0.26):
        pave_biseaute("hb_ailette", (sx, 0.34, 0.17), (0.14, 0.40, 0.035), "v_blanc", b=0.012, rot=(0, sx * 0.55, sx * 0.25))


# ------------------------------------------------------------------------------ 6. NUAGE CÉLESTE (Samouraï)
def nuage():
    # Volutes superposées sculptées façon estampe japonaise (rouge laque + liseré or)
    puffs = [
        ((0.0, 0.0, 0.14), 0.28, (1.15, 2.15, 0.46), "v_rouge"),
        ((0.0, -0.48, 0.17), 0.23, (1.05, 1.25, 0.52), "v_rouge"),
        ((0.0, 0.52, 0.13), 0.21, (1.15, 1.35, 0.44), "v_rouge_f"),
        ((-0.26, -0.06, 0.15), 0.21, (0.95, 1.35, 0.52), "v_rouge"),
        ((0.26, -0.06, 0.15), 0.21, (0.95, 1.35, 0.52), "v_rouge"),
        ((-0.22, 0.36, 0.12), 0.17, (1.0, 1.1, 0.46), "v_rouge_f"),
        ((0.22, 0.36, 0.12), 0.17, (1.0, 1.1, 0.46), "v_rouge_f"),
        ((0.0, -0.22, 0.22), 0.16, (1.2, 1.6, 0.32), "v_or_em"),
    ]
    for c, r, (sx, sy, sz), m in puffs:
        lp_boule("n_vol", c, r, m, sx=sx, sy=sy, sz=sz, sub=1)
    # Spirales dorées latérales
    for sx in (-0.34, 0.34):
        lp_tube("n_vol_or", (sx, -0.34, 0.18), (sx, 0.22, 0.15), 0.028, "v_or_em", n=6)


# ------------------------------------------------------------------------------ 7. JET-BOARD (Pilote)
def jet():
    pave_biseaute("j_corps", (0, 0.02, 0.19), (0.34, 0.98, 0.16), "v_blanc", b=0.055)
    lp_cone("j_nez", (0, -0.44, 0.19), (0, -0.94, 0.17), 0.16, "v_or", n=8, r2=0.04)
    pave_biseaute("j_cockpit", (0, -0.22, 0.27), (0.20, 0.44, 0.09), "v_vitre", b=0.035)
    # Ailes delta profilées
    for sx in (-1.0, 1.0):
        pave_biseaute("j_aile", (sx * 0.44, 0.18, 0.17), (0.64, 0.42, 0.045), "v_rouge", b=0.015, rot=(0, 0, sx * -0.28))
        pave_biseaute("j_winglet", (sx * 0.72, 0.30, 0.24), (0.045, 0.22, 0.18), "v_or", b=0.012, rot=(0.25, sx * 0.3, 0))
        lp_cone("j_tuyere", (sx * 0.14, 0.46, 0.18), (sx * 0.14, 0.66, 0.18), 0.095, "v_acier", n=10, r2=0.075)
        lp_cone("j_flamme", (sx * 0.14, 0.64, 0.18), (sx * 0.14, 0.72, 0.18), 0.068, "v_phare", n=10, r2=0.02)


# ------------------------------------------------------------------------------ 8. BRANCARD TURBO (Médecin)
def brancard():
    # 4 roulettes pivotantes propres
    for sx in (-0.28, 0.28):
        for dy in (-0.54, 0.54):
            lp_tube("br_roue", (sx - 0.04, dy, 0.075), (sx + 0.04, dy, 0.075), 0.075, "v_noir", n=12)
            lp_tube("br_jante", (sx - 0.046, dy, 0.075), (sx + 0.046, dy, 0.075), 0.04, "v_chrome", n=8)
            lp_tube("br_pied", (sx, dy, 0.08), (sx, dy, 0.24), 0.024, "v_chrome", n=6)
    # Cadre tubulaire croisé
    pave_biseaute("br_cadre", (0, 0, 0.25), (0.60, 1.38, 0.06), "v_metal_b", b=0.018)
    for sx in (-0.24, 0.24):
        lp_tube("br_croix_f", (sx, -0.50, 0.10), (sx, 0.50, 0.25), 0.018, "v_chrome", n=6)
    # Matelas blanc cassé épais + oreiller + couverture menthe + croix rouge bien lisible
    pave_biseaute("br_matelas", (0, 0.0, 0.32), (0.56, 1.30, 0.11), "v_creme", b=0.04)
    pave_biseaute("br_oreiller", (0, -0.44, 0.39), (0.44, 0.24, 0.08), "v_blanc", b=0.03)
    pave_biseaute("br_couv", (0, 0.30, 0.335), (0.58, 0.46, 0.10), "v_menthe", b=0.03)
    # Croix rouge bien nette sur la face avant du matelas & latérale
    pave_biseaute("br_c1", (0, -0.10, 0.388), (0.28, 0.08, 0.022), "v_rouge", b=0.004)
    pave_biseaute("br_c2", (0, -0.10, 0.388), (0.08, 0.28, 0.022), "v_rouge", b=0.004)
    # Barres latérales chromées + mini réacteurs arrière
    for sx in (-0.30, 0.30):
        lp_tube("br_barre", (sx, -0.50, 0.44), (sx, 0.50, 0.44), 0.018, "v_chrome", n=6)
        for dy in (-0.36, 0.36):
            lp_tube("br_mont", (sx, dy, 0.27), (sx, dy, 0.44), 0.016, "v_chrome", n=6)
    for sx in (-0.18, 0.18):
        lp_cone("br_turbo", (sx, 0.62, 0.22), (sx, 0.78, 0.22), 0.075, "v_acier", n=10, r2=0.055)
        lp_cone("br_flamme", (sx, 0.76, 0.22), (sx, 0.84, 0.22), 0.05, "v_cyan_em", n=8, r2=0.015)


# ------------------------------------------------------------------------------ 9. FAMILIER CHAT AILÉ (FURRY)
def familier_chat():
    # Style faune d'Onirique : facettes nettes, museau mignon, vraies ailes à plumes inclinées
    lp_boule("fc_corps", (0, 0.09, -0.02), 0.155, "v_or", sx=0.88, sy=1.32, sz=0.80, sub=1)
    lp_boule("fc_poitrail", (0, -0.05, -0.04), 0.115, "v_creme", sx=0.88, sy=0.82, sz=0.85, sub=1)
    lp_boule("fc_tete", (0, -0.17, 0.11), 0.155, "v_or", sx=1.10, sy=0.94, sz=0.92, sub=1)
    lp_boule("fc_museau", (0, -0.30, 0.075), 0.068, "v_creme", sx=1.15, sy=0.72, sz=0.72, sub=1)
    lp_boule("fc_nez", (0, -0.34, 0.09), 0.022, "v_rose", sub=1)
    lp_tube("fc_collier", (0, -0.11, 0.02), (0, -0.12, 0.05), 0.115, "v_rouge", n=8)
    lp_boule("fc_grelot", (0, -0.21, -0.02), 0.032, "v_or_em", sub=1)
    for sx in (-1.0, 1.0):
        lp_cone("fc_oreille", (sx * 0.09, -0.16, 0.22), (sx * 0.135, -0.15, 0.37), 0.064, "v_or", n=4, r2=0.008)
        lp_cone("fc_or_in", (sx * 0.09, -0.185, 0.23), (sx * 0.125, -0.175, 0.335), 0.036, "v_rose", n=4, r2=0.005)
        lp_boule("fc_oeil", (sx * 0.068, -0.29, 0.135), 0.038, "v_blanc", sy=0.45, sub=1)
        lp_boule("fc_pup", (sx * 0.066, -0.312, 0.135), 0.024, "v_noir", sy=0.4, sub=1)
        lp_boule("fc_ref", (sx * 0.056, -0.324, 0.146), 0.009, "v_blanc", sub=1)
        # Vraies ailes à plumes reliées à l'épaule du chat (bras + 3 rémiges qui se chevauchent)
        lp_tube("fc_aile_os", (sx * 0.08, 0.02, 0.04), (sx * 0.28, 0.10, 0.17), 0.022, "v_creme", n=5)
        for k in range(3):
            pave_biseaute("fc_plume", (sx * (0.19 + k * 0.065), 0.08 + k * 0.045, 0.12 - k * 0.02),
                          (0.18 - k * 0.015, 0.13, 0.028), "v_blanc", b=0.01, rot=(0.24, sx * -0.40, sx * (-0.32 - k * 0.14)))
    # Queue gracieuse recourbée
    lp_tube("fc_q1", (0, 0.26, -0.02), (0, 0.38, 0.08), 0.034, "v_or", n=6)
    lp_tube("fc_q2", (0, 0.38, 0.08), (0, 0.41, 0.24), 0.028, "v_creme", n=6)


# ------------------------------------------------------------------------------ 10. FAMILIER DRAGON (Samouraï/Combattant)
def familier_dragon():
    # Corps souple, museau cornu, crête dorsale, vraies ailes de chauve-souris à membrane en éventail
    lp_boule("fd_corps", (0, 0.06, 0.0), 0.15, "v_rouge", sx=0.82, sy=1.42, sz=0.78, sub=1)
    lp_boule("fd_ventre", (0, 0.05, -0.055), 0.12, "v_or", sx=0.72, sy=1.28, sz=0.52, sub=1)
    lp_cone("fd_cou", (0, -0.09, 0.04), (0, -0.18, 0.15), 0.085, "v_rouge", n=6, r2=0.068)
    lp_boule("fd_tete", (0, -0.22, 0.17), 0.115, "v_rouge", sx=0.92, sy=1.18, sz=0.85, sub=1)
    lp_cone("fd_museau", (0, -0.28, 0.155), (0, -0.42, 0.135), 0.068, "v_rouge_f", n=6, r2=0.038)
    for k in range(3):
        lp_cone("fd_crete", (0, -0.04 + k * 0.13, 0.10 - k * 0.015), (0, 0.0 + k * 0.14, 0.20 - k * 0.015), 0.028, "v_or", n=4, r2=0.005)
    for sx in (-1.0, 1.0):
        lp_cone("fd_corne", (sx * 0.065, -0.19, 0.24), (sx * 0.12, -0.07, 0.38), 0.026, "v_or", n=5, r2=0.006)
        lp_boule("fd_oeil", (sx * 0.068, -0.31, 0.195), 0.026, "v_phare", sub=1)
        # Vraies ailes en éventail (membranes triangulaires + os)
        racine = (sx * 0.09, 0.0, 0.08)
        coude = (sx * 0.24, 0.04, 0.26)
        lp_tube("fd_os1", racine, coude, 0.018, "v_or", n=5)
        bm = bmesh.new()
        pts = [V(racine), V(coude), V((sx * 0.44, 0.16, 0.28)), V((sx * 0.38, 0.22, 0.12)), V((sx * 0.24, 0.20, 0.04))]
        vs = [bm.verts.new(p) for p in pts]
        for k in range(1, len(vs) - 1):
            bm.faces.new((vs[0], vs[k], vs[k + 1]))
        o = _fin("fd_aile", bm, "v_or")
        o.data.materials[0].use_backface_culling = False
        lp_tube("fd_os2", coude, (sx * 0.44, 0.16, 0.28), 0.014, "v_rouge_f", n=5)
    lp_cone("fd_q1", (0, 0.24, -0.01), (0, 0.56, 0.08), 0.055, "v_rouge", n=6, r2=0.016)
    lp_cone("fd_q2", (0, 0.52, 0.07), (0, 0.66, 0.10), 0.045, "v_or", n=4, r2=0.004)


# ------------------------------------------------------------------------------ 11. FAMILIER DRONE (Autres classes)
def familier_drone():
    lp_boule("dr_coque", (0, 0, 0.0), 0.20, "v_blanc", sub=2)
    lp_tube("dr_bande", (-0.01, -0.19, 0.0), (-0.01, 0.19, 0.0), 0.155, "v_acier", n=12)
    # Visière frontale sombre + œil cyan brillant
    pave_biseaute("dr_vis", (0, -0.175, 0.02), (0.20, 0.09, 0.11), "v_noir", b=0.028)
    lp_boule("dr_oeil", (0, -0.22, 0.02), 0.048, "v_cyan_em", sy=0.5, sub=1)
    # Antenne + anneaux propulseurs latéraux
    lp_tube("dr_ant", (0.06, 0.06, 0.18), (0.09, 0.10, 0.34), 0.012, "v_metal_b", n=6)
    lp_boule("dr_tip", (0.09, 0.10, 0.35), 0.024, "v_cyan_em", sub=1)
    for sx in (-0.26, 0.26):
        lp_tube("dr_bras", (sx * 0.7, 0.0, 0.0), (sx, 0.0, 0.0), 0.024, "v_metal_b", n=6)
        lp_cone("dr_pod", (sx, 0.0, 0.08), (sx, 0.0, -0.06), 0.075, "v_acier", n=10, r2=0.065)
        lp_cone("dr_glow", (sx, 0.0, -0.055), (sx, 0.0, -0.085), 0.052, "v_cyan_em", n=8, r2=0.02)


# ------------------------------------------------------------------------------ 12. RESTAURANT FKC (corrigé "FKC" !)
def lettre_bloc(pts_blocs, x0, y0, z0, mat):
    for dx, dz, sx, sz, rot_y in pts_blocs:
        lp_bloc("lettre", (x0 + dx, y0, z0 + dz), (sx, 0.14, sz), mat, rot=(0, rot_y, 0))


def fkc_stand():
    # Trottoir béton propre + bordure
    pave_biseaute("trottoir", (0, -0.3, 0.12), (10.6, 8.2, 0.24), "v_beton", b=0.04)
    pave_biseaute("bordure", (0, -4.4, 0.08), (10.8, 0.26, 0.16), "v_acier", b=0.02)
    # Soubassement brique chaude + murs crème/blancs
    pave_biseaute("soubassement", (0, 0.2, 0.70), (9.0, 6.4, 0.96), "v_brique", b=0.03)
    pave_biseaute("murs_fkc", (0, 0.2, 2.55), (8.8, 6.2, 2.86), "v_blanc", b=0.04)
    # Grandes baies vitrées panoramiques + montants noirs fins
    lp_bloc("baie_av_g", (-2.6, -2.92, 2.15), (2.4, 0.12, 1.92), "v_vitre")
    lp_bloc("baie_av_d", (2.6, -2.92, 2.15), (2.4, 0.12, 1.92), "v_vitre")
    for sx in (-3.8, -2.6, -1.4, 1.4, 2.6, 3.8):
        lp_bloc("montant", (sx, -2.96, 2.15), (0.09, 0.14, 2.02), "v_noir")
    lp_bloc("traverse_g", (-2.6, -2.96, 2.75), (2.46, 0.14, 0.08), "v_noir")
    lp_bloc("traverse_d", (2.6, -2.96, 2.75), (2.46, 0.14, 0.08), "v_noir")
    # Double porte d'entrée vitrée + poignées chromées (décalées pour zéro z-fighting !)
    lp_bloc("porte_cadre", (0, -2.95, 1.72), (2.1, 0.14, 2.75), "v_noir")
    lp_bloc("porte_vitre", (0, -3.025, 1.72), (1.84, 0.06, 2.46), "v_vitre")
    lp_bloc("porte_mil", (0, -3.065, 1.72), (0.08, 0.06, 2.52), "v_noir")
    for sx in (-0.14, 0.14):
        lp_tube("poignee_p", (sx, -3.11, 1.40), (sx, -3.11, 1.85), 0.024, "v_chrome", n=6)
    # Baies latérales + guichet drive
    for sx in (-4.42, 4.42):
        lp_bloc("baie_lat", (sx, 0.2, 2.15), (0.12, 3.8, 1.85), "v_vitre")
    pave_biseaute("auvent_drive", (4.95, 0.2, 3.15), (1.4, 3.2, 0.16), "v_rouge", b=0.03, rot=(0, 0.12, 0))
    # Corniche blanche + auvent d'entrée rouge
    pave_biseaute("corniche_bas", (0, 0.2, 3.92), (9.4, 6.8, 0.22), "v_blanc", b=0.03)
    pave_biseaute("auvent_av", (0, -3.55, 3.35), (4.6, 1.35, 0.18), "v_rouge", b=0.03, rot=(0.14, 0, 0))
    # Toit mansardé rayé rouge & blanc
    lp_bloc("toit_mansard", (0, 0.2, 4.55), (9.0, 6.4, 1.15), "v_blanc", effile=0.80)
    for i in range(9):
        if i % 2 == 0:
            x_b = -3.8 + i * 0.95
            lp_bloc("rayure_av", (x_b, -2.72, 4.55), (0.48, 0.14, 1.12), "v_rouge", rot=(-0.22, 0, 0))
            lp_bloc("rayure_ar", (x_b, 3.12, 4.55), (0.48, 0.14, 1.12), "v_rouge", rot=(0.22, 0, 0))
    pave_biseaute("toit_plat", (0, 0.2, 5.16), (7.4, 5.2, 0.18), "v_acier", b=0.03)
    # Enseigne frontale rouge + vraies lettres "F K C" lisibles !
    pave_biseaute("panneau_fkc", (0, -3.12, 4.55), (3.6, 0.24, 0.98), "v_rouge", b=0.04)
    # F
    lettre_bloc([(-0.22, 0.0, 0.14, 0.62, 0.0), (0.04, 0.24, 0.46, 0.14, 0.0), (0.0, 0.02, 0.36, 0.12, 0.0)], -1.02, -3.27, 4.55, "v_blanc")
    # K (barre verticale + 2 diagonales ouvertes vers la droite !)
    lettre_bloc([(-0.22, 0.0, 0.14, 0.62, 0.0), (0.04, 0.15, 0.13, 0.44, 0.78), (0.04, -0.15, 0.13, 0.44, -0.78)], 0.0, -3.27, 4.55, "v_blanc")
    # C (bien ouvert à droite pour rester net avec l'encre toon)
    lettre_bloc([(-0.22, 0.0, 0.13, 0.62, 0.0), (0.05, 0.245, 0.44, 0.12, 0.0), (0.05, -0.245, 0.44, 0.12, 0.0)], 1.04, -3.28, 4.55, "v_blanc")
    # Seau iconique rayé rouge & blanc sur le toit
    lp_cone("socle_seau", (0, 0.2, 5.20), (0, 0.2, 5.55), 0.72, "v_acier", n=12, r2=0.62)
    lp_cone("seau_base", (0, 0.2, 5.50), (0, 0.2, 7.25), 0.92, "v_blanc", n=16, r2=1.24)
    for k in range(6):
        a = k * math.pi / 3.0
        lp_bloc("seau_bande", (math.cos(a) * 1.09, 0.2 + math.sin(a) * 1.09, 6.38), (0.30, 0.10, 1.72), "v_rouge", rot=(0, 0, a + math.pi * 0.5))
    lp_cone("seau_bord", (0, 0.2, 7.18), (0, 0.2, 7.36), 1.30, "v_rouge", n=16, r2=1.32)


# ------------------------------------------------------------------------------ 13. AK-47
def ak47():
    pave_biseaute("crosse", (0, 0.28, -0.02), (0.06, 0.34, 0.105), "v_bois", b=0.015, rot=(0.12, 0, 0))
    pave_biseaute("boitier", (0, -0.02, 0.01), (0.072, 0.34, 0.105), "v_acier", b=0.015)
    pave_biseaute("poignee", (0, 0.08, -0.11), (0.052, 0.068, 0.145), "v_bois", b=0.01, rot=(-0.28, 0, 0))
    pave_biseaute("garde_main", (0, -0.32, 0.01), (0.066, 0.28, 0.092), "v_bois", b=0.015)
    lp_tube("canon", (0, -0.44, 0.025), (0, -0.88, 0.025), 0.019, "v_acier", n=8)
    lp_tube("tube_gaz", (0, -0.18, 0.070), (0, -0.58, 0.070), 0.016, "v_acier", n=8)
    pave_biseaute("mire", (0, -0.83, 0.065), (0.024, 0.032, 0.065), "v_acier", b=0.005)
    pave_biseaute("charg_1", (0, -0.14, -0.12), (0.054, 0.088, 0.15), "v_acier", b=0.01, rot=(0.18, 0, 0))
    pave_biseaute("charg_2", (0, -0.20, -0.24), (0.050, 0.082, 0.14), "v_acier", b=0.01, rot=(0.45, 0, 0))


os.makedirs(OUT, exist_ok=True)
for nom, fn in [
    ("vehicule_frigo", frigo_vehicule),
    ("vehicule_vespa", vespa),
    ("vehicule_moto", moto),
    ("vehicule_gyropode", gyropode),
    ("vehicule_hoverboard", hoverboard),
    ("vehicule_nuage", nuage),
    ("vehicule_jet", jet),
    ("vehicule_brancard", brancard),
    ("familier_chat", familier_chat),
    ("familier_dragon", familier_dragon),
    ("familier_drone", familier_drone),
    ("fkc_stand", fkc_stand),
    ("arme_ak47", ak47),
]:
    lancer(nom, fn)
