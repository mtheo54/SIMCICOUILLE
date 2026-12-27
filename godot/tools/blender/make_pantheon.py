# Chapitre 2 — Panthéon du Roi Soleil (DA low-poly cel-shaded d'Onirique) :
#   - pantheon_autel.glb : portail-autel céleste (marbre, or solaire, arche flottante) sur la place du marché
#   - arene_pantheon.glb : arène céleste flottante dédiée (sol mosaïque solaire R=32m, colonnes, arches,
#                          anneau doré suspendu et Trône du Roi Soleil relégué à la 2e place !)
# Usage : blender -b --factory-startup --python make_pantheon.py -- <dossier sortie>

import bpy, bmesh, sys, os, math
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from lowpoly_base import *
from lowpoly_base import _fin

ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = ARGS[0]

PM = {
    "pa_marbre": (0.90, 0.87, 0.80, 0.45, 0.05, (0, 0, 0), 0.0),
    "pa_marbre_f": (0.68, 0.66, 0.72, 0.58, 0.05, (0, 0, 0), 0.0),
    "pa_obsidienne": (0.14, 0.15, 0.24, 0.35, 0.22, (0, 0, 0), 0.0),
    "pa_or": (0.92, 0.68, 0.16, 0.26, 0.78, (0, 0, 0), 0.0),
    "pa_or_f": (0.62, 0.40, 0.08, 0.38, 0.65, (0, 0, 0), 0.0),
    "pa_soleil": (1.0, 0.78, 0.22, 0.18, 0.0, (1.0, 0.72, 0.18), 1.6),
    "pa_azur": (0.28, 0.64, 0.96, 0.22, 0.0, (0.28, 0.64, 0.96), 1.1),
    "pa_velours": (0.72, 0.12, 0.18, 0.78, 0.0, (0, 0, 0), 0.0),
}


def mats_pan():
    for k, (r, g, b, rough, metal, em, em_s) in PM.items():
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


def anneau(nom, c, R, r, mat, seg=24, tube_seg=6, rot=(0, 0, 0)):
    bm = bmesh.new()
    rings = []
    Rm = Matrix.Rotation(rot[2], 4, "Z") @ Matrix.Rotation(rot[1], 4, "Y") @ Matrix.Rotation(rot[0], 4, "X")
    for i in range(seg):
        a = i * math.tau / seg
        ca, sa = math.cos(a), math.sin(a)
        ring_v = []
        for j in range(tube_seg):
            b = j * math.tau / tube_seg
            cb, sb = math.cos(b), math.sin(b)
            p = V(((R + r * cb) * ca, (R + r * cb) * sa, r * sb))
            ring_v.append(bm.verts.new((Rm @ p) + V(c)))
        rings.append(ring_v)
    for i in range(seg):
        r0, r1 = rings[i], rings[(i + 1) % seg]
        for j in range(tube_seg):
            bm.faces.new((r0[j], r1[j], r1[(j + 1) % tube_seg], r0[(j + 1) % tube_seg]))
    return _fin(nom, bm, mat)


def exporter_p(nom):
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
    print("PANTHEON", nom, len(obj.data.polygons), "faces")


def pantheon_autel():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats_pan()
    PARTS.clear()
    # Socle à degrés en marbre et or
    lp_cone("marche1", (0, 0, 0.0), (0, 0, 0.24), 2.55, "pa_marbre_f", n=12, r2=2.40)
    lp_cone("marche2", (0, 0, 0.24), (0, 0, 0.48), 2.05, "pa_marbre", n=12, r2=1.92)
    lp_cone("mosa", (0, 0, 0.48), (0, 0, 0.54), 1.65, "pa_or", n=12, r2=1.62)
    lp_cone("pied", (0, 0, 0.54), (0, 0, 1.38), 0.72, "pa_obsidienne", n=8, r2=0.52)
    lp_cone("chap", (0, 0, 1.38), (0, 0, 1.56), 0.85, "pa_or", n=8, r2=0.72)
    # Arche solaire flottante & 2 obélisques encadrants
    for sx in (-1.75, 1.75):
        lp_cone("ob_base", (sx, 0, 0.46), (sx, 0, 0.76), 0.36, "pa_or_f", n=4, r2=0.30)
        lp_cone("ob_fut", (sx, 0, 0.76), (sx, 0, 3.05), 0.28, "pa_marbre", n=4, r2=0.14)
        lp_cone("ob_pte", (sx, 0, 3.05), (sx, 0, 3.55), 0.14, "pa_or", n=4, r2=0.01)
    anneau("arche_or", (0, 0, 2.75), 1.55, 0.13, "pa_or", seg=20, tube_seg=6, rot=(math.pi * 0.5, 0, 0))
    anneau("arche_in", (0, 0, 2.75), 1.24, 0.05, "pa_soleil", seg=20, tube_seg=5, rot=(math.pi * 0.5, 0, 0))
    # Cristal solaire central (losange octogonal flottant)
    lp_cone("cr_bas", (0, 0, 2.08), (0, 0, 2.72), 0.04, "pa_soleil", n=8, r2=0.42)
    lp_cone("cr_haut", (0, 0, 2.72), (0, 0, 3.38), 0.42, "pa_soleil", n=8, r2=0.04)
    exporter_p("pantheon_autel")


def arene_pantheon():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats_pan()
    PARTS.clear()
    R = 32.0
    # Soubassement céleste inversé (île sanctuaire en marbre & obsidienne)
    lp_cone("dessous_1", (0, 0, -14.0), (0, 0, -1.6), 7.5, "pa_obsidienne", n=16, r2=30.0)
    lp_cone("dessous_2", (0, 0, -1.6), (0, 0, -0.02), 30.8, "pa_marbre_f", n=24, r2=R + 1.2)
    # Grand sol plat circulaire à z = 0
    lp_cone("sol_base", (0, 0, -0.15), (0, 0, 0.0), R, "pa_marbre", n=32, r2=R)
    # Mosaïque solaire au centre : anneaux d'or et d'obsidienne + 12 rayons
    lp_cone("mosa_obs", (0, 0, 0.01), (0, 0, 0.03), 14.5, "pa_obsidienne", n=24, r2=14.5)
    lp_cone("mosa_mid", (0, 0, 0.02), (0, 0, 0.04), 12.6, "pa_marbre", n=24, r2=12.6)
    lp_cone("mosa_coeur", (0, 0, 0.03), (0, 0, 0.05), 4.6, "pa_or", n=16, r2=4.6)
    lp_cone("mosa_oeil", (0, 0, 0.04), (0, 0, 0.06), 2.2, "pa_soleil", n=16, r2=2.2)
    for k in range(12):
        a = k * math.tau / 12.0
        ca, sa = math.cos(a), math.sin(a)
        lp_bloc("rayon", (ca * 19.0, sa * 19.0, 0.03), (18.5, 0.95 if k % 2 == 0 else 0.55, 0.05), "pa_or", rot=(0, 0, a))
    # Bordure / balustrade basse dorée
    anneau("bord_or", (0, 0, 0.55), R - 0.5, 0.55, "pa_or_f", seg=32, tube_seg=6)
    # 12 colonnes monumentales (alternant entières & brisées pour l'histoire du Panthéon)
    for k in range(12):
        a = k * math.tau / 12.0 + math.pi / 12.0
        cx, cy = math.cos(a) * (R - 2.6), math.sin(a) * (R - 2.6)
        h = 14.5 if k % 3 != 1 else (9.5 if k % 2 == 0 else 11.8)
        lp_bloc("col_base", (cx, cy, 0.65), (2.7, 2.7, 1.3), "pa_marbre_f", rot=(0, 0, a))
        lp_cone("col_fut", (cx, cy, 1.3), (cx, cy, h), 1.05, "pa_marbre", n=10, r2=0.86)
        lp_bloc("col_chap", (cx, cy, h + 0.55), (2.6, 2.6, 1.1), "pa_or", rot=(0, 0, a))
        # Braseros solaires chauds sur chaque socle impair
        if k % 2 == 0:
            bx, by = math.cos(a) * (R - 6.0), math.sin(a) * (R - 6.0)
            lp_cone("br_pied", (bx, by, 0.0), (bx, by, 1.8), 0.72, "pa_obsidienne", n=6, r2=0.52)
            lp_cone("br_vasque", (bx, by, 1.8), (bx, by, 2.3), 0.85, "pa_or", n=8, r2=1.12)
            lp_cone("br_flamme", (bx, by, 2.25), (bx, by, 3.6), 0.62, "pa_soleil", n=6, r2=0.08)
    # Grand Trône du Roi Soleil au nord (+Y Blender => -Z Godot) :
    # Deux marches : la 1re place VIDE (détrônée !), le Trône Solaire posé sur la 2e place à côté !
    lp_bloc("podium_1", (0.0, 22.8, 0.9), (6.5, 5.2, 1.8), "pa_marbre_f")
    lp_bloc("podium_1_or", (0.0, 22.8, 1.85), (5.8, 4.6, 0.16), "pa_or")
    # Chiffre "1" stylisé doré (simple pilier vide) vs Trône du Roi Soleil en "2e place" à droite
    lp_bloc("podium_2", (7.8, 22.2, 0.62), (5.6, 4.8, 1.24), "pa_obsidienne")
    lp_bloc("podium_2_tapis", (7.8, 22.2, 1.28), (3.8, 4.4, 0.14), "pa_velours")
    # Siège du Roi Soleil sur le podium n° 2
    lp_bloc("trone_assise", (7.8, 23.0, 2.0), (2.4, 2.0, 1.3), "pa_or")
    lp_bloc("trone_dos", (7.8, 24.0, 4.2), (2.8, 0.65, 4.8), "pa_or")
    lp_bloc("trone_vel", (7.8, 23.62, 4.1), (2.0, 0.25, 3.8), "pa_velours")
    for k in range(7):
        ang = math.radians(-75 + k * 25)
        rx = 7.8 + math.sin(ang) * 2.8
        rz = 6.0 + math.cos(ang) * 1.9
        lp_cone("trone_rayon", (7.8, 24.2, 5.8), (rx, 24.2, rz), 0.24, "pa_soleil", n=4, r2=0.03)
    # Immense anneau céleste doré flottant derrière les podiums
    anneau("halo_grand", (0.0, 25.5, 16.5), 14.5, 0.72, "pa_or", seg=32, tube_seg=6, rot=(math.pi * 0.5, 0, 0))
    anneau("halo_int", (0.0, 25.5, 16.5), 11.8, 0.30, "pa_soleil", seg=32, tube_seg=5, rot=(math.pi * 0.5, 0, 0))
    anneau("halo_azur", (0.0, 0.0, 26.0), 22.0, 0.26, "pa_azur", seg=36, tube_seg=5, rot=(0.14, 0, 0))
    # Éclats flottants dorés autour de l'arène
    for k in range(8):
        a = k * math.tau / 8.0
        fx, fy = math.cos(a) * (R + 4.5), math.sin(a) * (R + 4.5)
        fz = 5.5 + (k % 3) * 3.8
        lp_cone("eclat_b", (fx, fy, fz - 1.8), (fx, fy, fz), 0.15, "pa_or", n=6, r2=0.95)
        lp_cone("eclat_h", (fx, fy, fz), (fx, fy, fz + 2.2), 0.95, "pa_soleil", n=6, r2=0.12)
    exporter_p("arene_pantheon")


os.makedirs(OUT, exist_ok=True)
pantheon_autel()
arene_pantheon()
