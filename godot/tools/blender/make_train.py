# Locomotive SNCF BB-26000 Sybic + 2 voitures Corail, low-poly stylisé dans Blender, sans interface :
#   blender -b --factory-startup --python make_train.py -- <chemin_sortie.glb>
# Repère Blender : Z vers le haut, avant du train vers -Y (export_yup=True -> -Z dans Godot).

import bpy, bmesh, sys, os, math
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from lowpoly_base import *

ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = ARGS[0]

TRAIN_MATS = {
    "t_beton": (0.58, 0.61, 0.66, 0.45, 0.18, (0, 0, 0), 0.0),
    "t_corail": (0.82, 0.84, 0.87, 0.38, 0.12, (0, 0, 0), 0.0),
    "t_orange": (0.98, 0.40, 0.07, 0.35, 0.10, (0.98, 0.40, 0.07), 0.35),
    "t_anthracite": (0.17, 0.19, 0.23, 0.50, 0.25, (0, 0, 0), 0.0),
    "t_chassis": (0.10, 0.11, 0.14, 0.60, 0.40, (0, 0, 0), 0.0),
    "t_metal": (0.48, 0.52, 0.56, 0.30, 0.70, (0, 0, 0), 0.0),
    "t_vitre": (0.10, 0.20, 0.32, 0.12, 0.35, (0.15, 0.30, 0.45), 0.25),
    "t_phare": (1.0, 0.96, 0.75, 0.10, 0.0, (1.0, 0.95, 0.70), 3.5),
    "t_rouge": (0.95, 0.12, 0.10, 0.20, 0.0, (0.95, 0.12, 0.10), 1.8),
}


def creer_mats():
    for k, (r, g, b, rough, metal, em, em_s) in TRAIN_MATS.items():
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


def prisme_nez(nom, y_base, sens, mat):
    """Nez profilé incliné façon BB-26000 Sybic (sens = -1 avant, +1 arrière)."""
    me = bpy.data.meshes.new(nom)
    bm = bmesh.new()
    w = 1.44
    w_haut = 1.30
    y0 = y_base
    y_mil = y_base + sens * 0.78
    y_haut = y_base + sens * 0.36
    y_bas = y_base + sens * 0.65
    # 4 tranches verticales pour un vrai profil Sybic
    z0, z1, z2, z3 = 0.85, 1.75, 2.88, 3.38
    verts = [
        bm.verts.new((-w, y0, z0)), bm.verts.new((w, y0, z0)),
        bm.verts.new((-w, y_bas, z0)), bm.verts.new((w, y_bas, z0)),
        bm.verts.new((-w, y0, z1)), bm.verts.new((w, y0, z1)),
        bm.verts.new((-w * 0.96, y_mil, z1)), bm.verts.new((w * 0.96, y_mil, z1)),
        bm.verts.new((-w_haut, y0, z2)), bm.verts.new((w_haut, y0, z2)),
        bm.verts.new((-w_haut * 0.94, y_haut, z2)), bm.verts.new((w_haut * 0.94, y_haut, z2)),
        bm.verts.new((-w_haut * 0.82, y0, z3)), bm.verts.new((w_haut * 0.82, y0, z3)),
        bm.verts.new((-w_haut * 0.78, y_haut * 0.5 + y0 * 0.5, z3)), bm.verts.new((w_haut * 0.78, y_haut * 0.5 + y0 * 0.5, z3)),
    ]
    bmesh.ops.convex_hull(bm, input=verts)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(nom, me)
    bpy.context.collection.objects.link(o)
    o.data.materials.append(M[mat])
    PARTS.append(o)
    return o


def bogie(yc, empattement=2.2):
    """Un bogie ferroviaire complet (châssis, suspensions, 2 essieux, 4 roues)."""
    lp_bloc("bogie_cadre", (0, yc, 0.55), (2.25, empattement + 0.9, 0.32), "t_chassis")
    for sx in (-1.05, 1.05):
        lp_bloc("bogie_flanc", (sx, yc, 0.52), (0.22, empattement + 1.0, 0.42), "t_anthracite")
        lp_bloc("ressort", (sx * 1.02, yc, 0.76), (0.24, 0.55, 0.24), "t_metal")
    for dy in (-empattement * 0.5, empattement * 0.5):
        y = yc + dy
        lp_tube("essieu", (-1.15, y, 0.44), (1.15, y, 0.44), 0.08, "t_chassis", n=8)
        for sx in (-0.92, 0.92):
            lp_tube("roue", (sx - 0.08, y, 0.44), (sx + 0.08, y, 0.44), 0.44, "t_metal", n=14)
            lp_tube("boudin", (sx - 0.10, y, 0.44), (sx - 0.06, y, 0.44), 0.48, "t_chassis", n=14)


def pantographe(yc):
    """Pantographe articulé réaliste sur le toit de la BB-26000."""
    z0 = 3.50
    for sx in (-0.45, 0.45):
        for dy in (-0.35, 0.35):
            lp_cone("isolateur", (sx, yc + dy, z0 - 0.05), (sx, yc + dy, z0 + 0.14), 0.07, "t_orange", n=6, r2=0.05)
    lp_bloc("panto_base", (0, yc, z0 + 0.14), (1.0, 0.8, 0.08), "t_anthracite")
    # bras inférieur incliné vers l'arrière, puis bras supérieur vers l'avant
    lp_tube("panto_b1", (0, yc - 0.25, z0 + 0.18), (0, yc + 0.65, z0 + 0.72), 0.045, "t_metal", n=6)
    for sx in (-0.28, 0.28):
        lp_tube("panto_b2", (sx * 0.4, yc + 0.65, z0 + 0.72), (sx, yc - 0.15, z0 + 1.24), 0.032, "t_metal", n=6)
    # archet de captage
    lp_bloc("archet", (0, yc - 0.15, z0 + 1.28), (1.65, 0.18, 0.06), "t_anthracite")
    lp_bloc("archet_bande", (0, yc - 0.15, z0 + 1.32), (1.45, 0.10, 0.03), "t_metal")


def construire_bb26000():
    """Locomotive SNCF BB-26000 Sybic centrée autour de Y = 0 (longueur ~11,2 m)."""
    # Châssis & jupes
    lp_bloc("loco_chassis", (0, 0, 0.82), (2.75, 10.2, 0.38), "t_chassis")
    lp_bloc("loco_coffre", (0, 0, 0.68), (2.25, 3.6, 0.45), "t_anthracite")
    # Caisse principale gris béton
    lp_bloc("loco_caisse", (0, 0, 2.02), (2.88, 9.6, 2.10), "t_beton")
    # Toit galbé gris foncé
    lp_bloc("loco_toit", (0, 0, 3.24), (2.58, 9.5, 0.42), "t_anthracite", effile=0.86)
    # Bande gris foncé des persiennes + bande orange Sybic emblématique
    lp_bloc("loco_bande_haut", (0, 0, 2.52), (2.92, 9.55, 0.62), "t_anthracite")
    lp_bloc("loco_bande_orange", (0, 0, 1.72), (2.94, 9.65, 0.46), "t_orange")
    # Persiennes latérales en relief
    for sx in (-1.47, 1.47):
        for k in range(5):
            yk = -2.4 + k * 1.2
            lp_bloc("persienne", (sx, yk, 2.52), (0.06, 0.88, 0.50), "t_metal")
        # Portes de cabine
        for dy in (-3.85, 3.85):
            lp_bloc("porte_cab", (sx, dy, 1.98), (0.05, 0.68, 1.75), "t_anthracite")
            lp_bloc("vitre_cab", (sx * 1.005, dy, 2.50), (0.04, 0.56, 0.52), "t_vitre")
    # Nez profilés avant (-Y) et arrière (+Y)
    prisme_nez("nez_avant", -4.75, -1.0, "t_beton")
    prisme_nez("nez_arriere", 4.75, 1.0, "t_beton")
    # Chevrons orange + pare-brises + phares + tampons sur les deux faces
    for sens in (-1.0, 1.0):
        y_face = sens * 5.45
        lp_bloc("bande_nez", (0, sens * 5.38, 1.72), (2.78, 0.34, 0.46), "t_orange")
        # Pare-brise panoramique incliné
        lp_bloc("parebrise", (0, sens * 5.26, 2.48), (2.32, 0.16, 0.72), "t_vitre", rot=(sens * 0.34, 0, 0))
        # Phares principaux + fanal supérieur
        mat_p = "t_phare" if sens < 0 else "t_rouge"
        for sx in (-0.88, 0.88):
            lp_bloc("phare_cadre", (sx, sens * 5.52, 1.32), (0.52, 0.14, 0.30), "t_chassis")
            lp_bloc("phare", (sx, sens * 5.58, 1.32), (0.38, 0.10, 0.22), mat_p)
            # Tampons ronds
            lp_tube("tampon_tige", (sx * 1.02, sens * 5.25, 0.98), (sx * 1.02, sens * 5.75, 0.98), 0.11, "t_chassis", n=8)
            lp_tube("tampon_plat", (sx * 1.02, sens * 5.73, 0.98), (sx * 1.02, sens * 5.80, 0.98), 0.24, "t_anthracite", n=10)
        lp_bloc("fanal", (0, sens * 5.06, 3.04), (0.34, 0.14, 0.22), mat_p)
        # Chasse-obstacles sous le nez
        lp_bloc("chasse_obs", (0, sens * 5.40, 0.56), (2.30, 0.35, 0.34), "t_chassis", effile=0.78)
    # 2 pantographes + ligne de toiture
    pantographe(-2.7)
    pantographe(2.7)
    lp_tube("cable_ht", (0, -2.7, 3.56), (0, 2.7, 3.56), 0.04, "t_orange", n=6)
    # 2 bogies
    bogie(-3.1, 2.1)
    bogie(3.1, 2.1)


def construire_corail(yc):
    """Une vraie voiture SNCF Corail (caisse gris clair, bandeau fenêtres gris foncé, portes orange Corail)."""
    L = 11.4
    # Châssis & jupes aérodynamiques
    lp_bloc("corail_chassis", (0, yc, 0.82), (2.72, L, 0.36), "t_chassis")
    lp_bloc("corail_jupe", (0, yc, 0.72), (2.52, 5.2, 0.38), "t_anthracite")
    # Caisse gris clair Corail
    lp_bloc("corail_caisse", (0, yc, 2.02), (2.86, L, 2.08), "t_corail")
    # Toit galbé gris foncé
    lp_bloc("corail_toit", (0, yc, 3.22), (2.60, L + 0.06, 0.38), "t_anthracite", effile=0.84)
    # Bandeau continu des fenêtres gris anthracite
    lp_bloc("corail_bandeau", (0, yc, 2.34), (2.90, L - 1.9, 0.78), "t_anthracite")
    # Rangée de 7 fenêtres vitrées de chaque côté
    for sx in (-1.46, 1.46):
        for k in range(7):
            yk = yc - 3.9 + k * 1.3
            lp_bloc("fenetre", (sx, yk, 2.34), (0.05, 0.96, 0.62), "t_vitre")
        # Portes coulissantes orange Corail aux deux extrémités
        for dy in (-L * 0.5 + 0.62, L * 0.5 - 0.62):
            lp_bloc("porte_corail", (sx, yc + dy, 1.96), (0.06, 0.94, 1.88), "t_orange")
            lp_bloc("hublot_porte", (sx * 1.006, yc + dy, 2.36), (0.04, 0.42, 0.62), "t_vitre")
    # Bogies Y32
    bogie(yc - 3.8, 2.0)
    bogie(yc + 3.8, 2.0)


def soufflet(yc):
    """Soufflet d'intercirculation en caoutchouc noir entre deux véhicules."""
    lp_bloc("soufflet", (0, yc, 1.95), (1.85, 0.95, 2.15), "t_chassis")


bpy.ops.wm.read_factory_settings(use_empty=True)
creer_mats()
PARTS.clear()
construire_bb26000()
soufflet(6.05)
construire_corail(12.2)
soufflet(18.35)
construire_corail(24.5)

bpy.ops.object.select_all(action="DESELECT")
for o in PARTS:
    o.select_set(True)
bpy.context.view_layer.objects.active = PARTS[0]
bpy.ops.object.join()
train_obj = bpy.context.active_object
train_obj.name = "bb26000_corail"

os.makedirs(os.path.dirname(os.path.abspath(OUT)), exist_ok=True)
bpy.ops.export_scene.gltf(
    filepath=OUT,
    export_format="GLB",
    use_selection=True,
    export_apply=True,
    export_yup=True,
    export_materials="EXPORT",
    export_animations=False,
)
print("TRAIN", OUT, len(train_obj.data.polygons), "faces")
