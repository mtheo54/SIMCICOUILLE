# Prépare les modèles Poly Haven (CC0, https://polyhaven.com) pour le jeu, dans Blender sans interface :
#   blender -b --factory-startup --python prep_polyhaven.py -- <dossier des glTF téléchargés> <dossier de sortie>
# Pour chaque variante : on garde les objets voulus, on les fusionne, on réduit le nombre de triangles
# (photogrammétrie : la finesse est déjà dans les normal maps), on pose l'origine au centre de la base,
# puis on exporte un .glb qui embarque ses textures 1K.

import bpy, sys, os, glob
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
SRC, OUT = args[0], args[1]
os.makedirs(OUT, exist_ok=True)

# nom de sortie : (modèle source, objets à garder (préfixes exacts), triangles visés)
JOBS = {
    "banc": ("painted_wooden_bench", ["painted_wooden_bench"], 0),
    "poubelle": ("metal_trash_can", ["metal_trash_can", "metal_trash_can_handle_left", "metal_trash_can_handle_right", "metal_trash_can_lid"], 0),
    "poubelle_rouillee": ("metal_trash_can", ["metal_trash_can_rust", "metal_trash_can_rust_handle_left", "metal_trash_can_rust_handle_right", "metal_trash_can_rust_lid"], 0),
    "borne_incendie": ("fire_hydrant", ["fire_hydrant", "fire_hydrant_cap_01", "fire_hydrant_cap_02", "fire_hydrant_cap_03", "fire_hydrant_chain"], 9000),
    "borne_incendie_usee": ("fire_hydrant", ["fire_hydrant_aged", "fire_hydrant_cap_01_aged", "fire_hydrant_cap_02_aged", "fire_hydrant_cap_03_aged", "fire_hydrant_chain_aged"], 9000),
    "lampadaire_ancien": ("street_lamp_01", ["street_lamp_01"], 9000),
    "souche": ("tree_stump_01", ["tree_stump_01"], 5000),
    "rocher": ("boulder_01", ["boulder_01"], 5000),
    "rocher_long": ("namaqualand_boulder_02", ["boulder_02"], 5000),
    "buisson_rampant": ("shrub_04", ["shrub_04"], 4000),
}
for s in "abcd":
    JOBS["buisson_" + s] = ("shrub_02", ["shrub_02_" + s], 3500)
    JOBS["fougere_" + s] = ("fern_02", ["fern_02_" + s], 0)
for k in range(1, 7):
    JOBS["roche_mousse_%d" % k] = ("rock_moss_set_01", ["rock_moss_set_01_rock%02d" % k], 3000)
for k in range(7, 14):
    JOBS["roche_mousse_%d" % k] = ("rock_moss_set_02", ["rock_moss_set_02_rock%02d" % k], 3000)

for name, (src, keep, target) in JOBS.items():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    f = glob.glob(os.path.join(SRC, src, "*.gltf"))[0]
    bpy.ops.import_scene.gltf(filepath=f)
    objs = [o for o in bpy.data.objects if o.type == "MESH"]
    kept = [o for o in objs if o.name in keep]
    for o in objs:
        if o not in kept:
            bpy.data.objects.remove(o, do_unlink=True)
    for o in [o for o in bpy.data.objects if o.type != "MESH"]:
        # les parents vides : on garde la transformation des enfants
        for c in o.children:
            mw = c.matrix_world.copy()
            c.parent = None
            c.matrix_world = mw
        bpy.data.objects.remove(o, do_unlink=True)
    bpy.ops.object.select_all(action="DESELECT")
    for o in kept:
        o.select_set(True)
    bpy.context.view_layer.objects.active = kept[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if len(kept) > 1:
        bpy.ops.object.join()
    o = bpy.context.active_object
    o.name = name
    # on triangule d'abord : le ratio de réduction se calcule alors sur le vrai nombre de triangles
    md = o.modifiers.new("tri", "TRIANGULATE")
    bpy.ops.object.modifier_apply(modifier=md.name)
    tris = len(o.data.polygons)
    if target and tris > target:
        md = o.modifiers.new("dec", "DECIMATE")
        md.ratio = target / tris
        md.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier=md.name)
    # origine : centre de la base
    vs = [v.co for v in o.data.vertices]
    mn = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
    mx = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
    off = Vector(((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mn.z))
    for v in o.data.vertices:
        v.co -= off
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", use_selection=True,
                              export_apply=True, export_yup=True, export_materials="EXPORT", export_animations=False,
                              export_image_format="AUTO")
    after = sum(len(p.vertices) - 2 for p in o.data.polygons)
    print("PROP", name, tris, "->", after, "tri", tuple(round(x, 2) for x in (mx - mn)))
