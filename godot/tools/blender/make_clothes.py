# Fabrique les vêtements des personnages dans Blender (sans interface) :
#   blender -b --factory-startup --python make_clothes.py -- <dossier assets/chars>
# Pour chaque sexe et chaque vêtement : on reprend la zone du corps qu'il couvre, on la subdivise,
# on efface l'anatomie (lissage), on l'écarte du corps (plus ample vers les ourlets), on vérifie qu'aucun
# point ne rentre dans la peau, on donne une épaisseur au tissu (ourlets visibles), on ajoute un col
# aux chemises et vestes, et on garde les poids des os pour que le vêtement suive les animations.
# La jupe est un tube évasé construit autour des hanches, ses poids sont copiés du corps.
# Chaque vêtement est exporté en glb (squelette + maillage) dans <dossier>/clothes/.
# Par sommet : COLOR = codage bras / jambe / pied du corps, alpha = 1 devant ; UV2 = (hauteur au repos, x au repos).

import bpy, bmesh, sys, os, math
from mathutils import Vector
from mathutils.bvhtree import BVHTree

argv = sys.argv[sys.argv.index("--") + 1:]
CHARS = argv[0]
OUT = os.path.join(CHARS, "clothes")
os.makedirs(OUT, exist_ok=True)


def smooth01(a, b, x):
    if a == b:
        return 1.0 if x >= a else 0.0
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


NECK = [1.0]      # distance horizontale du sommet à l'axe du cou (remplie avant chaque test)
NECK_R = 0.085


def decode(c, h):
    at = -1.0 if c[0] < 0.05 else (c[0] - 0.1) / 0.75
    lt = -1.0 if c[1] < 0.05 else (c[1] - 0.1) / 0.75
    return h, at, lt, c[2]


# --------------------------------------------------------------------------- vêtements
# region(h, at, lt, foot, W, N) -> bool ; ease(h, at, lt, W, N) -> écart au corps (m)
def top(sleeve, drop, base, flare, neck_drop=0.0):
    def region(h, at, lt, ft, W, N):
        if at > -0.5:
            return at <= sleeve
        if lt > -0.5:
            return lt < 0.06 and h >= W - drop
        if h > N - neck_drop:
            # haut des épaules (trapèzes) : couvert, sauf le cou lui-même
            return neck_drop == 0.0 and h <= N + 0.06 and NECK[0] > NECK_R
        return W - drop <= h
    def ease(h, at, lt, W, N):
        if at > -0.5:
            return base + flare * 0.7 * smooth01(0.0, max(sleeve, 0.1), at)
        return base + flare * smooth01(W + 0.2, W - drop, h)
    return region, ease


def bottom(length, base, flare, taper=False):
    def region(h, at, lt, ft, W, N):
        if at > -0.5 or ft > 0.5:
            return False
        if lt > -0.5:
            return lt <= length
        return h <= W + 0.035
    def ease(h, at, lt, W, N):
        if lt > -0.5:
            k = smooth01(0.1, length, lt)
            e = base + flare * k
            if taper:
                e -= (base + flare - 0.006) * smooth01(length - 0.1, length, lt)
            return e
        return base
    return region, ease


def shoes_region(h, at, lt, ft, W, N):
    return ft > 0.5 or (lt > -0.5 and lt >= 0.93)


def shoes_ease(h, at, lt, W, N):
    return 0.007 + 0.006 * smooth01(0.06, 0.0, h)


GARMENTS = {
    "tshirt": dict(fn=top(0.42, 0.08, 0.011, 0.014), solid=0.004),
    "debardeur": dict(fn=top(-2.0, 0.07, 0.008, 0.012, neck_drop=0.05), solid=0.003),
    "sweat": dict(fn=top(1.0, 0.11, 0.014, 0.01), solid=0.007, smooth=14),
    "chemise": dict(fn=top(0.98, 0.1, 0.012, 0.01), solid=0.003, collar=0.035),
    "veste": dict(fn=top(1.0, 0.17, 0.022, 0.012), solid=0.009, collar=0.05, smooth=14),
    "jean": dict(fn=bottom(0.94, 0.009, 0.006), solid=0.004, smooth=22),
    "jogging": dict(fn=bottom(0.96, 0.014, 0.006, taper=True), solid=0.005, smooth=22),
    "short": dict(fn=bottom(0.42, 0.016, 0.014), solid=0.004, smooth=22),
    "chaussures": dict(fn=(shoes_region, shoes_ease), solid=0.006),
}


# --------------------------------------------------------------------------- outils
def load(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    body = max((o for o in bpy.data.objects if o.type == "MESH"), key=lambda o: len(o.data.vertices))
    for o in list(bpy.data.objects):
        if o not in (arm, body):
            bpy.data.objects.remove(o, do_unlink=True)
    return arm, body


def bone_z(arm, name):
    return (arm.matrix_world @ arm.data.bones[name].head_local).z


def vertex_data(me):
    """par sommet : (h, at, lt, pied) d'après la couleur et l'UV2 (coins -> sommets)"""
    col = me.color_attributes["Color"]
    uv2 = me.uv_layers["UVMap.001"]
    out = [None] * len(me.vertices)
    for li, loop in enumerate(me.loops):
        if out[loop.vertex_index] is None:
            c = col.data[li].color
            out[loop.vertex_index] = decode(c, uv2.data[li].uv[0])
    return out


def select_only(*objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]


def remove_armature_mod(o):
    for m in list(o.modifiers):
        o.modifiers.remove(m)


def clean_weights(o):
    """au plus 4 os par sommet, poids qui font 1 (sinon le glTF tire les sommets vers l'origine)"""
    select_only(o)
    bpy.ops.object.mode_set(mode="WEIGHT_PAINT")
    bpy.ops.object.vertex_group_clean(group_select_mode="ALL", limit=0.01)
    bpy.ops.object.vertex_group_limit_total(group_select_mode="ALL", limit=4)
    bpy.ops.object.vertex_group_normalize_all(group_select_mode="ALL", lock_active=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    bad = sum(1 for v in o.data.vertices if not v.groups)
    if bad:
        print("  sommets sans os :", bad)


def add_armature_mod(o, arm):
    clean_weights(o)
    m = o.modifiers.new("Armature", "ARMATURE")
    m.object = arm


def pin_group(o, rings=2):
    """groupe « lisse » : 0 sur les bords (ourlets), 1 ailleurs -> le lissage ne fait pas reculer les ourlets"""
    me = o.data
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.verts.ensure_lookup_table()
    w = [1.0] * len(bm.verts)
    ring = {v.index for v in bm.verts if v.is_boundary}
    seen = set(ring)
    for r in range(rings + 1):
        for i in ring:
            w[i] = min(w[i], r / (rings + 1.0))
        nxt = set()
        for i in ring:
            for e in bm.verts[i].link_edges:
                j = e.other_vert(bm.verts[i]).index
                if j not in seen:
                    seen.add(j)
                    nxt.add(j)
        ring = nxt
    bm.free()
    vg = o.vertex_groups.get("lisse") or o.vertex_groups.new(name="lisse")
    for i, x in enumerate(w):
        vg.add([i], x, "REPLACE")
    return vg.name


def apply_mod(o, typ, **kw):
    m = o.modifiers.new(typ.lower(), typ)
    for k, v in kw.items():
        setattr(m, k, v)
    select_only(o)
    bpy.ops.object.modifier_apply(modifier=m.name)


def body_tree(body):
    bm = bmesh.new()
    bm.from_mesh(body.data)
    bm.transform(body.matrix_world)
    bm.normal_update()
    tree = BVHTree.FromBMesh(bm)
    return tree, bm


def write_rest_attrs(o, front_sign):
    """UV2 = (hauteur, x) au repos ; alpha de la couleur = 1 devant"""
    me = o.data
    uv2 = me.uv_layers["UVMap.001"]
    col = me.color_attributes["Color"]
    mw = o.matrix_world
    for li, loop in enumerate(me.loops):
        p = mw @ me.vertices[loop.vertex_index].co
        uv2.data[li].uv = (p.z, 1.0 - p.x)
        c = list(col.data[li].color)
        c[3] = 1.0 if p.y * front_sign > 0 else 0.0
        col.data[li].color = c


def cloth_uv(o):
    """projection « cube » à l'échelle réelle : 1 unité UV = 1 m de tissu"""
    select_only(o)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    o.data.uv_layers.active = o.data.uv_layers["UVMap"]
    bpy.ops.uv.cube_project(cube_size=2.0, correct_aspect=False, scale_to_bounds=False)
    bpy.ops.object.mode_set(mode="OBJECT")


def push_out(o, tree, ease_of, min_gap):
    """écarte chaque sommet du corps : écart voulu, jamais moins de min_gap"""
    mw = o.matrix_world
    inv = mw.inverted()
    me = o.data
    for i, v in enumerate(me.vertices):
        p = mw @ v.co
        loc, nrm, _, dist = tree.find_nearest(p)
        if loc is None:
            continue
        want = ease_of[i]
        side = (p - loc).dot(nrm)
        target = loc + nrm * max(want, min_gap)
        if side < want:
            v.co = inv @ target


def collar(o, height, out):
    """col : on remonte l'ourlet du cou (la boucle de bord la plus haute)"""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bound = [e for e in bm.edges if e.is_boundary]
    if not bound:
        return
    zmax = max(max(v.co.z for v in e.verts) for e in bound)
    neck = [e for e in bound if min(v.co.z for v in e.verts) > zmax - 0.12 and all(abs(v.co.x) < 0.14 for v in e.verts)]
    if not neck:
        bm.free()
        return
    c = Vector((0, 0, 0))
    vs = {v for e in neck for v in e.verts}
    for v in vs:
        c += v.co
    c /= len(vs)
    ret = bmesh.ops.extrude_edge_only(bm, edges=neck)
    for v in [e for e in ret["geom"] if isinstance(e, bmesh.types.BMVert)]:
        d = v.co - c
        d.z = 0
        if d.length > 0:
            d.normalize()
        v.co += Vector((0, 0, height)) + d * out
    bm.to_mesh(o.data)
    bm.free()


def make_garment(arm, body, key, spec, W, N, tree, front_sign):
    region, ease = spec["fn"]
    me = body.data
    vd = vertex_data(me)
    # 1. copie des faces couvertes
    select_only(body)
    bpy.ops.object.duplicate()
    g = bpy.context.active_object
    g.name = key
    gm = g.data
    neck_c = arm.matrix_world @ arm.data.bones["neck_01"].head_local
    dist = [math.hypot(v.co.x - neck_c.x, v.co.y - neck_c.y) for v in gm.vertices]
    def inside(vi):
        NECK[0] = dist[vi]
        return region(*vd[vi], W, N)
    keep = [all(inside(vi) for vi in p.vertices) for p in gm.polygons]
    bm = bmesh.new()
    bm.from_mesh(gm)
    bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[f for f, k in zip(bm.faces, keep) if not k], context="FACES")
    bm.to_mesh(gm)
    bm.free()
    if len(gm.polygons) == 0:
        bpy.data.objects.remove(g, do_unlink=True)
        return None
    if gm.has_custom_normals:
        select_only(g)
        bpy.ops.mesh.customdata_custom_splitnormals_clear()
    for m in g.data.materials:
        pass
    g.data.materials.clear()
    remove_armature_mod(g)
    # 2. subdivision + lissage (on efface les muscles, le nombril…)
    apply_mod(g, "SUBSURF", levels=1, render_levels=1, uv_smooth="PRESERVE_BOUNDARIES")
    apply_mod(g, "SMOOTH", factor=0.5, iterations=spec.get("smooth", 10), vertex_group=pin_group(g))
    # 3. écart au corps (ample vers les ourlets)
    vd2 = vertex_data(g.data)
    eases = [ease(*vd2[i][:3], W, N) for i in range(len(g.data.vertices))]
    push_out(g, tree, eases, 0.005)
    # lissage léger puis seconde vérification
    apply_mod(g, "SMOOTH", factor=0.4, iterations=3, vertex_group=pin_group(g))
    push_out(g, tree, [e * 0.85 for e in eases], 0.004)
    if spec.get("collar"):
        collar(g, spec["collar"], 0.008)
    g.vertex_groups.remove(g.vertex_groups["lisse"])
    write_rest_attrs(g, front_sign)
    cloth_uv(g)
    # 4. épaisseur du tissu (ourlets)
    apply_mod(g, "SOLIDIFY", thickness=spec["solid"], offset=-1.0, use_rim=True, use_even_offset=False, thickness_clamp=1.0)
    select_only(g)
    bpy.ops.object.shade_smooth()
    add_armature_mod(g, arm)
    return g


def make_skirt(arm, body, W, front_sign, hem_h):
    """jupe : tube évasé autour des hanches, des hanches jusqu'au-dessus du genou"""
    me = body.data
    vd = vertex_data(me)
    mw = body.matrix_world
    pts = [(mw @ v.co, vd[i]) for i, v in enumerate(me.vertices)]
    seg, rows = 40, 12
    top_h = W + 0.03
    cx = sum(p.x for p, d in pts if abs(p.z - top_h) < 0.03 and d[1] < -0.5) / max(1, sum(1 for p, d in pts if abs(p.z - top_h) < 0.03 and d[1] < -0.5))
    cy = sum(p.y for p, d in pts if abs(p.z - top_h) < 0.03 and d[1] < -0.5) / max(1, sum(1 for p, d in pts if abs(p.z - top_h) < 0.03 and d[1] < -0.5))
    radii = []
    for r in range(rows + 1):
        z = top_h + (hem_h - top_h) * r / rows
        ring = [0.0] * seg
        for p, d in pts:
            if abs(p.z - z) < 0.025 and d[1] < -0.5:
                a = math.atan2(p.y - cy, p.x - cx)
                k = int((a + math.pi) / (2 * math.pi) * seg) % seg
                ring[k] = max(ring[k], math.hypot(p.x - cx, p.y - cy))
        # trous éventuels -> voisins
        for _ in range(3):
            ring = [ring[k] if ring[k] > 0 else max(ring[k - 1], ring[(k + 1) % seg]) for k in range(seg)]
        ring = [max(ring[k - 1], ring[k], ring[(k + 1) % seg]) for k in range(seg)]
        if radii:
            ring = [max(ring[k], radii[-1][k]) for k in range(seg)]   # jamais plus serré en descendant
        radii.append(ring)
    bm = bmesh.new()
    vrows = []
    for r, ring in enumerate(radii):
        z = top_h + (hem_h - top_h) * r / rows
        t = r / rows
        row = []
        for k in range(seg):
            a = -math.pi + (k + 0.5) / seg * 2 * math.pi
            rr = ring[k] + 0.012 + 0.045 * t * t
            row.append(bm.verts.new((cx + math.cos(a) * rr, cy + math.sin(a) * rr, z)))
        vrows.append(row)
    for r in range(rows):
        for k in range(seg):
            a, b = vrows[r][k], vrows[r][(k + 1) % seg]
            c, d = vrows[r + 1][(k + 1) % seg], vrows[r + 1][k]
            bm.faces.new((a, d, c, b))
    bm.normal_update()
    mesh = bpy.data.meshes.new("jupe")
    bm.to_mesh(mesh)
    bm.free()
    g = bpy.data.objects.new("jupe", mesh)
    bpy.context.collection.objects.link(g)
    mesh.uv_layers.new(name="UVMap")
    mesh.uv_layers.new(name="UVMap.001")
    ca = mesh.color_attributes.new("Color", "BYTE_COLOR", "CORNER")
    for li in range(len(mesh.loops)):
        ca.data[li].color = (0.0, 0.0, 0.0, 1.0)
    for vg in body.vertex_groups:
        g.vertex_groups.new(name=vg.name)
    g.parent = arm
    g.matrix_parent_inverse = arm.matrix_world.inverted()
    # poids copiés du corps, puis rapprochés du bassin vers l'ourlet (moins d'étirement entre les jambes)
    dt = g.modifiers.new("dt", "DATA_TRANSFER")
    dt.object = body
    dt.use_vert_data = True
    dt.data_types_verts = {"VGROUP_WEIGHTS"}
    dt.vert_mapping = "POLYINTERP_NEAREST"
    dt.layers_vgroup_select_src = "ALL"
    dt.layers_vgroup_select_dst = "NAME"
    select_only(g)
    bpy.ops.object.datalayout_transfer(modifier=dt.name)
    bpy.ops.object.modifier_apply(modifier=dt.name)
    pel = g.vertex_groups["pelvis"].index
    for v in mesh.vertices:
        t = max(0.0, min(1.0, (top_h - v.co.z) / (top_h - hem_h)))
        k = 0.15 + 0.4 * t
        ws = {gr.group: gr.weight for gr in v.groups}
        tot = sum(ws.values()) or 1.0
        for gi, w in ws.items():
            g.vertex_groups[gi].add([v.index], w / tot * (1 - k), "REPLACE")
        g.vertex_groups[pel].add([v.index], ws.get(pel, 0.0) / tot * (1 - k) + k, "REPLACE")
    write_rest_attrs(g, front_sign)
    cloth_uv(g)
    apply_mod(g, "SUBSURF", levels=1, render_levels=1)
    apply_mod(g, "SOLIDIFY", thickness=0.004, offset=-1.0, use_rim=True, use_even_offset=False, thickness_clamp=1.0)
    select_only(g)
    bpy.ops.object.shade_smooth()
    add_armature_mod(g, arm)
    return g


def export(arm, g, path):
    select_only(g, arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.export_scene.gltf(
        filepath=path, export_format="GLB", use_selection=True,
        export_animations=False, export_skins=True, export_materials="NONE",
        export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_apply=False,
        export_yup=True, export_texcoords=True, export_normals=True, export_tangents=False)


for sex, fname in (("m", "male.gltf"), ("f", "female.gltf")):
    arm, body = load(os.path.join(CHARS, fname))
    W = bone_z(arm, "spine_02") - 0.02
    N = bone_z(arm, "neck_01") - 0.015
    knee = bone_z(arm, "calf_l")
    # devant = côté du nez (le point le plus en avant de la tête)
    head = [body.matrix_world @ v.co for v in body.data.vertices if (body.matrix_world @ v.co).z > N + 0.12]
    ymin, ymax = min(p.y for p in head), max(p.y for p in head)
    cy = sum(p.y for p in head) / len(head)
    front_sign = 1.0 if ymax - cy > cy - ymin else -1.0
    tree, tbm = body_tree(body)
    print("SEXE", sex, "taille", round(W, 3), "cou", round(N, 3), "genou", round(knee, 3), "devant", front_sign)
    for key, spec in GARMENTS.items():
        g = make_garment(arm, body, key, spec, W, N, tree, front_sign)
        if g is None:
            print("  vide :", key)
            continue
        export(arm, g, os.path.join(OUT, "%s_%s.glb" % (sex, key)))
        far = max((g.matrix_world @ v.co - Vector((0, 0, 1))).length for v in g.data.vertices)
        print("  ", key, len(g.data.vertices), "sommets, plus loin", round(far, 2))
        bpy.data.objects.remove(g, do_unlink=True)
    if sex == "f":
        g = make_skirt(arm, body, W, front_sign, knee + 0.1)
        export(arm, g, os.path.join(OUT, "f_jupe.glb"))
        print("   jupe", len(g.data.vertices), "sommets")
    tbm.free()
