# Modèles 3D des fleurs d'attaque du Blumenmann (style low-poly DA d'Onirique) :
#   - fleur_magique.glb : grosse fleur stylisée qui plane / tournoie dans les airs (rose pastel, cœur or lumineux)
#   - fleur_touffe.glb  : touffe de 3 fleurs à tiges & feuilles qui poussent du sol (soin + dégâts en zone)
# Usage : blender -b --factory-startup --python make_fleurs.py -- <dossier sortie>

import bpy, bmesh, sys, os, math
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from lowpoly_base import *
from lowpoly_base import _fin

ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = ARGS[0]

FM = {
    "fl_rose": (0.98, 0.60, 0.76, 0.45, (0.98, 0.52, 0.70), 0.35),
    "fl_rose_p": (0.99, 0.78, 0.86, 0.42, (0.98, 0.68, 0.80), 0.25),
    "fl_blanc": (0.98, 0.96, 0.94, 0.42, (0.95, 0.92, 0.98), 0.20),
    "fl_or": (1.0, 0.82, 0.24, 0.28, (1.0, 0.78, 0.22), 1.4),
    "fl_tige": (0.22, 0.62, 0.30, 0.72, (0, 0, 0), 0.0),
    "fl_feuille": (0.30, 0.76, 0.40, 0.65, (0.25, 0.75, 0.42), 0.15),
}


def mats_fleurs():
    for k, (r, g, b, rough, em, em_s) in FM.items():
        m = bpy.data.materials.new(k)
        m.use_nodes = True
        bsdf = m.node_tree.nodes.get("Principled BSDF")
        bsdf.inputs["Base Color"].default_value = (r, g, b, 1.0)
        bsdf.inputs["Roughness"].default_value = rough
        if em_s > 0.0:
            bsdf.inputs["Emission Color"].default_value = (*em, 1.0)
            bsdf.inputs["Emission Strength"].default_value = em_s
        M[k] = m


def corolle(centre, normal, rayon, mat_pet, nb=5):
    c = V(centre)
    n = V(normal).normalized()
    up_ref = V((0, 0, 1)) if abs(n.z) < 0.9 else V((0, 1, 0))
    u = up_ref.cross(n).normalized()
    v = n.cross(u).normalized()
    for k in range(nb):
        a = k * math.tau / nb
        d = u * math.cos(a) + v * math.sin(a)
        p = c + d * (rayon * 0.62) + n * (rayon * 0.08)
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1.0)
        for vtx in bm.verts:
            # pétale légèrement allongé et aplati
            loc = V((vtx.co.x * rayon * 0.42, vtx.co.y * rayon * 0.56, vtx.co.z * rayon * 0.18))
            ax_side = n.cross(d).normalized()
            vtx.co = p + ax_side * loc.x + d * loc.y + n * loc.z
        _fin("petale", bm, mat_pet)
    lp_boule("coeur", tuple(c + n * rayon * 0.22), rayon * 0.30, "fl_or", sz=0.65, sub=1)


def exporter_f(nom):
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
    print("FLEUR", nom, len(obj.data.polygons), "faces")


def fleur_magique():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats_fleurs()
    PARTS.clear()
    corolle((0, 0, 0.0), (0, 0, 1), 0.36, "fl_rose_p", 5)
    # calice vert discret sous la fleur
    lp_cone("calice", (0, 0, -0.09), (0, 0, -0.01), 0.08, "fl_tige", n=5, r2=0.14)
    exporter_f("fleur_magique")


def fleur_touffe():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats_fleurs()
    PARTS.clear()
    # 3 tiges de hauteurs et orientations variées + feuilles basales
    tiges = [
        ((0.0, 0.0, 0.0), (0.04, -0.03, 0.92), 0.32, "fl_rose"),
        ((-0.24, 0.14, 0.0), (-0.34, 0.20, 0.64), 0.25, "fl_rose_p"),
        ((0.26, 0.10, 0.0), (0.36, 0.14, 0.72), 0.27, "fl_blanc"),
    ]
    for base, top, r, mat_p in tiges:
        lp_cone("tige", base, top, 0.032, "fl_tige", n=5, r2=0.022)
        n = (V(top) - V(base)) + V((0, 0, 0.45))
        corolle(top, n, r, mat_p, 5)
    # Feuilles vertes au pied
    for k in range(5):
        a = k * math.tau / 5.0 + 0.3
        dx, dy = math.cos(a), math.sin(a)
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1.0)
        for vtx in bm.verts:
            x, y, z = vtx.co.x * 0.13, vtx.co.y * 0.28, vtx.co.z * 0.04
            vtx.co = V((dx * (0.20 + y) - dy * x, dy * (0.20 + y) + dx * x, 0.12 + z + max(y, 0.0) * 0.35))
        _fin("feuille", bm, "fl_feuille")
    exporter_f("fleur_touffe")


os.makedirs(OUT, exist_ok=True)
fleur_magique()
fleur_touffe()
