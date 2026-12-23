# Les quinze tableaux de l'introduction, montés avec les modèles du jeu et rendus par Cycles (couleur + profondeur).
# SEUL=ville,ryu BROUILLON=1 blender -b --factory-startup --python tools/intro/tableaux.py -- DOSSIER
# Ensuite : peindre.py (matière de peinture, brume, étalonnage) les pose dans assets/intro/.
import bpy, bmesh, math, os, random, sys, time
from mathutils import Euler, Vector, Matrix, noise

ICI = os.path.dirname(os.path.abspath(__file__)); A = os.path.join(ICI, "../../assets/")
SORTIE = sys.argv[sys.argv.index("--") + 1]
BROUILLON = "BROUILLON" in os.environ
SEUL = [s for s in os.environ.get("SEUL", "").split(",") if s]
C = bpy.context; D = bpy.data
modeles = {}
tour = 0                                 # change à chaque tableau : les maillages en cache ne survivent pas à un fichier neuf

# ---------------------------------------------------------------- outils
def vider():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    modeles.clear()

def mat(nom, c=(0.5, 0.5, 0.5), rug=0.8, emi=None, force=1.0, metal=0.0):
    m = D.materials.get(nom)
    if m: return m
    m = D.materials.new(nom); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*c, 1); b.inputs["Roughness"].default_value = rug; b.inputs["Metallic"].default_value = metal
    if emi: b.inputs["Emission Color"].default_value = (*emi, 1); b.inputs["Emission Strength"].default_value = force
    return m

def fenetres(nom, base, allume, part=0.45, force=3.0, pas=(3.2, 3.4)):
    """Façade procédurale : des fenêtres allumées, chacune sa teinte. Coordonnées monde (x + y, z)."""
    m = D.materials.new(nom); m.use_nodes = True; t = m.node_tree; n = t.nodes; l = t.links
    b = n["Principled BSDF"]; b.inputs["Base Color"].default_value = (*base, 1); b.inputs["Roughness"].default_value = 0.35
    geo = n.new("ShaderNodeNewGeometry"); sx = n.new("ShaderNodeSeparateXYZ"); l.new(geo.outputs["Position"], sx.inputs[0])
    def ma(op, a, c=None):
        x = n.new("ShaderNodeMath"); x.operation = op
        for i, v in enumerate((a, c)):
            if v is None: continue
            if isinstance(v, (int, float)): x.inputs[i].default_value = v
            else: l.new(v, x.inputs[i])
        return x.outputs[0]
    u = ma("DIVIDE", ma("ADD", sx.outputs[0], sx.outputs[1]), pas[0]); v = ma("DIVIDE", sx.outputs[2], pas[1])
    fu, fv = ma("FRACT", u), ma("FRACT", v)
    dedans = ma("MULTIPLY", ma("MULTIPLY", ma("GREATER_THAN", fu, 0.2), ma("LESS_THAN", fu, 0.8)), ma("MULTIPLY", ma("GREATER_THAN", fv, 0.25), ma("LESS_THAN", fv, 0.78)))
    co = n.new("ShaderNodeCombineXYZ"); l.new(ma("FLOOR", u), co.inputs[0]); l.new(ma("FLOOR", v), co.inputs[1])
    w = n.new("ShaderNodeTexWhiteNoise"); w.noise_dimensions = "2D"; l.new(co.outputs[0], w.inputs["Vector"])
    on = ma("MULTIPLY", dedans, ma("LESS_THAN", w.outputs["Value"], part))
    r = n.new("ShaderNodeValToRGB"); r.color_ramp.interpolation = "CONSTANT"; e = r.color_ramp.elements
    e[0].color = (*allume[0], 1); e[1].position = part * 0.5; e[1].color = (*allume[1], 1)
    x = e.new(part * 0.85); x.color = (*allume[2], 1)
    l.new(w.outputs["Value"], r.inputs[0]); l.new(r.outputs[0], b.inputs["Emission Color"]); l.new(ma("MULTIPLY", on, force), b.inputs["Emission Strength"])
    return m

def charger(f):
    if f not in modeles:
        avant = set(D.objects); bpy.ops.import_scene.gltf(filepath=A + f)
        neufs = [o for o in D.objects if o not in avant]
        for o in neufs: o.hide_render = True; o.hide_viewport = False
        modeles[f] = [(o, o.matrix_world.copy()) for o in neufs if o.type == "MESH" and o.name.split(".")[0] not in ("col", "Icosphere")]
        C.view_layer.update()
        modeles[f] = [(o, o.matrix_world.copy()) for o, _ in modeles[f]]
    return modeles[f]

def poser(f, p, rz=0.0, e=1.0, matiere=None, pieces=None, base=None, sauf=()):
    """Copie d'un modèle du jeu. base : matrice complète à la place de position, angle, échelle."""
    M = base if base is not None else Matrix.Translation(p) @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Scale(e, 4)
    r = []
    for o, mw in charger(f):
        nom = o.name.split(".")[0]
        if (pieces and nom not in pieces) or nom in sauf: continue
        k = o.copy(); k.animation_data_clear() if k.animation_data else None
        k.parent = None; C.collection.objects.link(k); k.hide_render = False; k.matrix_basis = M @ mw
        for mo in list(k.modifiers): k.modifiers.remove(mo)
        if matiere:
            k.data = k.data.copy(); k.data.materials.clear(); k.data.materials.append(matiere)
            for q in k.data.polygons: q.material_index = 0
        r.append(k)
    return r

def remat(objs, regles):
    """Remplace des matières par leur nom (début) dans des copies"""
    for o in objs:
        o.data = o.data.copy()
        for i, m in enumerate(o.data.materials):
            for k, v in regles.items():
                if m and m.name.startswith(k): o.data.materials[i] = v

formes = {}
def forme(op, m, location=(0, 0, 0), rotation=(0, 0, 0), **k):
    """Forme simple ; son maillage n'est fait qu'une fois (les opérateurs de Blender ralentissent avec la scène)"""
    cle = (op, m.name, tuple(sorted(k.items())))
    if cle not in formes or formes[cle][1] != tour:
        bm = bmesh.new(); g = op.replace("primitive_", "").replace("_add", "")
        if g == "cube": bmesh.ops.create_cube(bm, size=k["size"])
        elif g == "cylinder": bmesh.ops.create_cone(bm, cap_ends=True, segments=k["vertices"], radius1=k["radius"], radius2=k["radius"], depth=k["depth"])
        elif g == "cone": bmesh.ops.create_cone(bm, cap_ends=True, segments=k["vertices"], radius1=k["radius1"], radius2=k["radius2"], depth=k["depth"])
        elif g == "uv_sphere": bmesh.ops.create_uvsphere(bm, u_segments=k.get("segments", 32), v_segments=k.get("ring_count", 16), radius=k["radius"])
        elif g == "ico_sphere": bmesh.ops.create_icosphere(bm, subdivisions=k.get("subdivisions", 2), radius=k["radius"])
        elif g == "torus":
            n, q, R, r = k["major_segments"], k["minor_segments"], k["major_radius"], k["minor_radius"]
            v = [[bm.verts.new(((R + r * math.cos(j * math.tau / q)) * math.cos(i * math.tau / n), (R + r * math.cos(j * math.tau / q)) * math.sin(i * math.tau / n), r * math.sin(j * math.tau / q))) for j in range(q)] for i in range(n)]
            for i in range(n):
                for j in range(q): bm.faces.new((v[i][j], v[(i + 1) % n][j], v[(i + 1) % n][(j + 1) % q], v[i][(j + 1) % q]))
        if g in ("uv_sphere", "torus", "cone"):
            for f in bm.faces: f.smooth = True
        me = D.meshes.new(g); bm.to_mesh(me); bm.free(); me.materials.append(m); formes[cle] = (me, tour)
    o = D.objects.new(op, formes[cle][0]); C.collection.objects.link(o)
    o.matrix_basis = Matrix.Translation(location) @ Euler(rotation).to_matrix().to_4x4(); return o

def boite(c, t, m, rot=(0, 0, 0)):
    o = forme("primitive_cube_add", m, size=1); o.matrix_basis = Matrix.Translation(c) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Diagonal((*t, 1)); return o

def lampe(genre, p, vers=None, c=(1, 1, 1), w=1000, taille=1.0, angle=45):
    d = D.lights.new("l", genre); d.color = c; d.energy = w
    if genre == "SUN": d.angle = math.radians(taille)
    elif genre == "AREA": d.size = taille
    else: d.shadow_soft_size = taille
    if genre == "SPOT": d.spot_size = math.radians(angle); d.spot_blend = 0.6
    o = D.objects.new("l", d); C.collection.objects.link(o); o.location = p
    if vers is not None: o.rotation_euler = (Vector(vers) - Vector(p)).to_track_quat("-Z", "Y").to_euler()
    return o

def camera(p, vers, focale=35, roulis=0.0, fin=6000):
    d = D.cameras.new("c"); d.lens = focale; d.clip_end = fin; o = D.objects.new("c", d); C.collection.objects.link(o)
    o.location = p; o.rotation_euler = ((Vector(vers) - Vector(p)).to_track_quat("-Z", "Y").to_matrix() @ Matrix.Rotation(roulis, 3, "Z")).to_euler(); C.scene.camera = o

def ciel(haut, bas, force=1.0, milieu=0.5):
    w = D.worlds.new("w"); C.scene.world = w; w.use_nodes = True; n = w.node_tree.nodes; l = w.node_tree.links
    g = n.new("ShaderNodeTexCoord"); s = n.new("ShaderNodeSeparateXYZ"); r = n.new("ShaderNodeValToRGB")
    l.new(g.outputs["Generated"], s.inputs[0]); l.new(s.outputs[2], r.inputs[0])
    e = r.color_ramp.elements; e[0].position = 0.0; e[0].color = (*bas, 1); e[1].position = milieu; e[1].color = (*haut, 1)
    l.new(r.outputs[0], n["Background"].inputs[0]); n["Background"].inputs[1].default_value = force

def terrain(l, p, n, h, m, cx=0.0, cy=0.0, graine=0.0):
    """Grille en relief : h(x, y) rend la hauteur"""
    V = [(cx + (i / n - 0.5) * l, cy + (j / n - 0.5) * p, 0) for j in range(n + 1) for i in range(n + 1)]
    V = [(x, y, h(x, y)) for x, y, _ in V]
    F = [(a, a + 1, a + n + 2, a + n + 1) for j in range(n) for i in range(n) for a in [j * (n + 1) + i]]
    me = D.meshes.new("t"); me.from_pydata(V, [], F); me.materials.append(m); o = D.objects.new("t", me); C.collection.objects.link(o); return o

def bruit(x, y, e, o=4): return noise.fractal(Vector((x / e, y / e, 3.7)), 1.0, 2.0, o)

def chaine(f, pts, corps, tete, queue=None, e=1.0, matiere=None, fin=0.5, roul=0.0, machoire=0.35, sens=1.0):
    """Un corps de serpent le long d'une courbe : la tête au premier point"""
    P = [Vector(p) for p in pts]; Q = []
    for i in range(len(P) - 1):                        # Catmull-Rom
        a, b, c, d = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, len(P) - 1)]
        for k in range(24):
            t = k / 24; Q.append(0.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    s = [0.0]
    for i in range(1, len(Q)): s.append(s[-1] + (Q[i] - Q[i - 1]).length)
    def a_dist(x):
        for i in range(1, len(Q)):
            if s[i] >= x: return Q[i - 1].lerp(Q[i], (x - s[i - 1]) / max(s[i] - s[i - 1], 1e-6)), (Q[i] - Q[i - 1]).normalized()
        return Q[-1], (Q[-1] - Q[-2]).normalized()
    D_ = [0.0]
    while D_[-1] < s[-1]: D_.append(D_[-1] + corps * e * (1.0 - (1.0 - fin) * (D_[-1] / s[-1]) ** 1.6))
    n = len(D_) - 1; R = []
    for i in range(n + 1):
        u = min(D_[i] / s[-1], 1.0); p, d = a_dist(min(D_[i], s[-1])); k = e * (1.0 - (1.0 - fin) * u ** 1.6)
        av = -d * sens                                 # vers l'avant du corps
        y = -av; x = y.cross(Vector((0, 0, 1)));  x = x.normalized() if x.length > 0.01 else Vector((1, 0, 0)); z = x.cross(y)
        M = Matrix.Translation(p) @ Matrix((x, y, z)).transposed().to_4x4() @ Matrix.Rotation(roul, 4, "Y") @ Matrix.Scale(k, 4)
        if i == 0:
            R += poser(f, None, base=M, pieces=["tete"], matiere=matiere)
            R += poser(f, None, base=M @ tete @ Matrix.Rotation(machoire, 4, "X"), pieces=["machoire"], matiere=matiere)
        elif i == n and queue: R += poser(f, None, base=M, pieces=["queue"], matiere=matiere)
        else: R += poser(f, None, base=M, pieces=["seg"], matiere=matiere)
    return R

def rendre(nom, expo=0.0):
    t1 = time.time(); s = C.scene; s.render.engine = "CYCLES"; s.cycles.device = "CPU"; s.cycles.samples = 12 if BROUILLON else 40; s.cycles.use_denoising = True
    s.cycles.max_bounces = 4; s.cycles.sample_clamp_indirect = 4; s.render.threads_mode = "FIXED"; s.render.threads = int(os.environ.get("FILS", "4"))
    s.render.resolution_x, s.render.resolution_y = (480, 270) if BROUILLON else (1600, 900); s.render.resolution_percentage = 100
    s.view_settings.view_transform = "Filmic" if "Filmic" in [i.identifier for i in s.view_settings.bl_rna.properties["view_transform"].enum_items] else "AgX"; s.view_settings.exposure = expo
    C.view_layer.use_pass_z = True
    s.render.image_settings.media_type = "MULTI_LAYER_IMAGE" if hasattr(s.render.image_settings, "media_type") else "IMAGE"
    s.render.image_settings.file_format = "OPEN_EXR_MULTILAYER"; s.render.image_settings.color_depth = "32"
    s.render.filepath = os.path.join(SORTIE, nom + ".exr"); bpy.ops.render.render(write_still=True)
    print("##", nom, "%.1f s" % (time.time() - t1), flush=True)

# ---------------------------------------------------------------- morceaux communs
NUIT_H, NUIT_B = (0.006, 0.007, 0.03), (0.05, 0.035, 0.16)
def tours(liste, force=3.0, part=0.42):
    f = [fenetres("f%d" % i, (0.012, 0.014, 0.03), c, part, force) for i, c in enumerate([((1.0, 0.62, 0.25), (0.35, 0.55, 1.0), (0.75, 0.35, 1.0)), ((0.3, 0.6, 1.0), (1.0, 0.75, 0.45), (0.4, 0.3, 1.0))])]
    noir = mat("tour_noir", (0.015, 0.017, 0.035), 0.5)
    for i, (k, x, y, z, rz) in enumerate(liste):
        remat(poser("cite/modeles/tour_%s.glb" % k, (x, y, z), rz), {"fac": f[i % 2], "beton": noir, "carrelage": noir, "acier": noir, "alu": noir, "peint": noir})

def reveil(p, R, rz=0.0, heure=(11, 58), lueur=6.0, coeur=(1.0, 0.16, 0.1)):
    """Le Réveil : une horloge haute comme un quartier. Cadran, couronnes dentées, cloches, aiguilles, un œil rouge."""
    M = Matrix.Translation(p) @ Matrix.Rotation(rz, 4, "Z"); objs = []
    fer = mat("r_fer", (0.03, 0.03, 0.045), 0.38, metal=0.9); cuivre = mat("r_cuivre", (0.2, 0.1, 0.045), 0.35, metal=1.0)
    feu = mat("r_feu", (0, 0, 0), emi=(1.0, 0.72, 0.42), force=lueur); rouge = mat("r_rouge", (0, 0, 0), emi=coeur, force=lueur * 3)
    cadran = mat("r_cadran", (0.02, 0.018, 0.035), 0.5, emi=(0.10, 0.05, 0.22), force=0.5)
    def aj(o, L): o.matrix_basis = M @ L @ o.matrix_basis; objs.append(o); return o
    T = Matrix.Rotation(math.pi / 2, 4, "X")           # le cadran regarde −Y
    I = Matrix.Identity(4)
    aj(forme("primitive_cylinder_add", cadran, radius=R * 0.93, depth=R * 0.08, vertices=96, location=(0, 0, 0)), T)
    for r, e, m in [(0.97, 0.055, fer), (0.8, 0.018, cuivre), (0.52, 0.02, cuivre), (0.2, 0.035, fer), (1.1, 0.03, cuivre)]:
        aj(forme("primitive_torus_add", m, major_radius=R * r, minor_radius=R * e, major_segments=120, minor_segments=8, location=(0, 0, R * 0.05)), T)
    for i in range(60):                                # graduations de feu
        a = i * math.tau / 60; g = i % 5 == 0; l = R * (0.13 if g else 0.045)
        o = boite((0, 0, 0), (R * (0.02 if g else 0.008), l, R * 0.02), feu)
        aj(o, T @ Matrix.Rotation(a, 4, "Z") @ Matrix.Translation((0, R * 0.79 - l * 0.5 + R * 0.06, R * 0.07)))
    for i in range(48):                                # denture
        o = boite((0, 0, 0), (R * 0.055, R * 0.1, R * 0.12), fer)
        aj(o, T @ Matrix.Rotation(i * math.tau / 48, 4, "Z") @ Matrix.Translation((0, R * 1.05, 0)))
    for a, l, e in [((heure[0] + heure[1] / 60) / 12, 0.42, 0.035), (heure[1] / 60, 0.7, 0.022)]:
        o = boite((0, 0, 0), (R * e * 2, R * l, R * 0.02), feu)
        aj(o, T @ Matrix.Rotation(-a * math.tau, 4, "Z") @ Matrix.Translation((0, R * l * 0.5, R * 0.1)))
    aj(forme("primitive_uv_sphere_add", rouge, radius=R * 0.17, location=(0, 0, 0)), Matrix.Translation((0, -R * 0.1, 0)))
    aj(forme("primitive_uv_sphere_add", mat("r_pupille", (0, 0, 0), 0.2), radius=R * 0.07, location=(0, 0, 0)), Matrix.Translation((0, -R * 0.24, 0)))
    for s in (-1, 1):                                  # deux cloches et leurs bras
        aj(forme("primitive_uv_sphere_add", cuivre, radius=R * 0.34, segments=32, ring_count=16, location=(0, 0, 0)), Matrix.Translation((s * R * 0.72, R * 0.1, R * 1.08)))
        for k in range(4): aj(boite((0, 0, 0), (R * 0.07, R * 0.07, R * 1.5), fer), Matrix.Translation((s * R * (0.55 + k * 0.17), R * 0.15, -R * 1.3)))
        aj(boite((0, 0, 0), (R * 0.05, R * 0.05, R * 2.6), fer), Matrix.Translation((s * R * 1.2, R * 0.15, -R * 0.2)))
    rng = random.Random(4)
    for i in range(16):                                # rouages dehors
        a = rng.uniform(0, math.tau); r = R * rng.uniform(0.12, 0.3); q = Vector((math.cos(a), 0, math.sin(a))) * R * rng.uniform(1.12, 1.35); q.y = R * rng.uniform(0.05, 0.3)
        aj(forme("primitive_torus_add", cuivre if i % 3 else fer, major_radius=r, minor_radius=r * 0.16, major_segments=24, minor_segments=6, location=(0, 0, 0)), Matrix.Translation(q) @ T)
        for k in range(12):
            o = boite((0, 0, 0), (r * 0.2, r * 0.3, r * 0.3), fer); aj(o, Matrix.Translation(q) @ T @ Matrix.Rotation(k * math.tau / 12, 4, "Z") @ Matrix.Translation((0, r * 1.15, 0)))
    c = M @ Vector((0, -R * 0.6, 0)); lampe("POINT", c, c=(1.0, 0.5, 0.3), w=R * R * 26, taille=R * 0.2)

def passant(p, h=1.7, rz=0.0, yeux=True, m=None, regard=0.5):
    """Un habitant : manteau, épaules, tête levée, deux yeux blancs grands ouverts"""
    m = m or mat("manteau", (0.02, 0.02, 0.035), 0.9); b = mat("yeux", (0, 0, 0), emi=(0.85, 0.92, 1.0), force=9)
    M = Matrix.Translation(p) @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Scale(h / 1.7, 4)
    def aj(o, L=Matrix.Identity(4)): o.matrix_basis = M @ L @ o.matrix_basis
    aj(forme("primitive_cone_add", m, vertices=9, radius1=0.33, radius2=0.17, depth=1.36, location=(0, 0, 0.68)))
    aj(forme("primitive_uv_sphere_add", m, segments=10, ring_count=6, radius=1, location=(0, 0, 0)), Matrix.Translation((0, 0, 1.30)) @ Matrix.Diagonal((0.27, 0.16, 0.13, 1)))
    for s in (-1, 1): aj(forme("primitive_cone_add", m, vertices=7, radius1=0.05, radius2=0.085, depth=0.72, location=(0, 0, 0)), Matrix.Translation((s * 0.285, 0, 0.98)) @ Matrix.Rotation(s * -0.1, 4, "Y"))
    T = Matrix.Translation((0, 0, 1.55)) @ Matrix.Rotation(-regard, 4, "X")
    aj(forme("primitive_ico_sphere_add", mat("peau_grise", (0.10, 0.10, 0.14), 0.8), subdivisions=2, radius=1, location=(0, 0, 0)), T @ Matrix.Diagonal((0.115, 0.13, 0.16, 1)))
    aj(forme("primitive_uv_sphere_add", m, segments=10, ring_count=6, radius=1, location=(0, 0, 0)), T @ Matrix.Translation((0, 0.035, 0.03)) @ Matrix.Diagonal((0.145, 0.135, 0.185, 1)))
    if yeux:
        for s in (-1, 1): aj(forme("primitive_uv_sphere_add", b, segments=8, ring_count=6, radius=1, location=(0, 0, 0)), T @ Matrix.Translation((s * 0.045, -0.118, 0.02)) @ Matrix.Diagonal((0.021, 0.02, 0.014, 1)))

def cercle_runes(p, r, c, force=8, normale=(0, -1, 0)):
    m = mat("rune_%s" % str(c), (0, 0, 0), emi=c, force=force); q = Vector(normale).to_track_quat("Z", "Y").to_matrix().to_4x4(); M = Matrix.Translation(p) @ q
    rng = random.Random(9)
    def aj(o, L=Matrix.Identity(4)): o.matrix_basis = M @ L @ o.matrix_basis
    for k, e in [(1.0, 0.012), (0.86, 0.007), (0.55, 0.009)]: aj(forme("primitive_torus_add", m, major_radius=r * k, minor_radius=r * e, major_segments=72, minor_segments=5))
    for i in range(18):
        L = Matrix.Rotation(i * math.tau / 18, 4, "Z") @ Matrix.Translation((0, r * 0.93, 0))
        for k in range(3): aj(boite((rng.uniform(-0.03, 0.03) * r, rng.uniform(-0.03, 0.03) * r, 0), (r * 0.01, r * rng.uniform(0.04, 0.1), r * 0.01), m, (0, 0, rng.choice([0, 0.8, -0.8, 1.57]))), L)
    for i in range(6):
        a, b = [Vector((math.cos(x), math.sin(x), 0)) * r * 0.86 for x in (i * math.tau / 6, (i + 2) * math.tau / 6)]
        o = boite((a + b) / 2, ((b - a).length, r * 0.009, r * 0.009), m, (0, 0, math.atan2(b.y - a.y, b.x - a.x))); aj(o)

# ---------------------------------------------------------------- les tableaux
def ville():
    ciel(NUIT_H, (0.09, 0.05, 0.26), 1.0, 0.45); rng = random.Random(3); L = []
    for j in range(9):
        for s in (-1, 1):
            for k in range(3): L.append(("abcdef"[rng.randrange(6)], s * (34 + k * 52 + rng.uniform(-3, 3)), 60 + j * 62, -j * 24 - rng.uniform(0, 40) - k * 5, rng.choice([0, 1.5708, 3.1416])))
    tours(L, 4.0, 0.5)
    boite((0, 300, -120), (28, 700, 1), mat("rue", (0.03, 0.03, 0.05), 0.15), (-0.37, 0, 0))
    for j in range(40):
        for s in (-1, 1): boite((s * 9, 20 + j * 15, 5 - j * 5.9), (0.5, 4, 0.4), mat("phare%d" % s, (0, 0, 0), emi=(1, .75, .5) if s > 0 else (1, .1, .08), force=14))
    reveil((0, 760, -70), 105, lueur=5.0); lampe("AREA", (0, 500, 300), (0, 300, -100), (0.3, 0.35, 1.0), 900000, 200)
    camera((3, -45, 78), (0, 420, -62), 30)

def reveil_t():
    ciel((0.01, 0.006, 0.03), (0.12, 0.04, 0.16), 1.0, 0.6); rng = random.Random(8)
    reveil((0, 60, 58), 44, lueur=7.0)
    tours([("abcdef"[i % 6], s * (74 + i * 26), 40 + i * 28, -70 + rng.uniform(-20, 10), 1.5708 * (i % 2)) for i in range(4) for s in (-1, 1)], 2.5)
    boite((0, 0, -0.5), (400, 260, 1), mat("dalle", (0.03, 0.028, 0.05), 0.12))
    for i in range(110):
        x = rng.uniform(-40, 40); y = rng.uniform(-34, 26)
        if abs(x) > 1.6: passant((x, y, 0), rng.uniform(1.5, 1.9), math.pi + rng.uniform(-0.15, 0.15), False)
    for s in (-1, 1): lampe("SPOT", (s * 60, 10, 4), (s * 14, 58, 70), (0.45, 0.4, 1.0), 380000, 3, 30)
    lampe("SPOT", (0, 30, 6), (0, 60, 60), (1.0, 0.3, 0.2), 250000, 3, 70)
    camera((-9, -46, 2.0), (0, 60, 45), 20)

def insomnie():
    ciel((0.004, 0.005, 0.02), (0.03, 0.03, 0.12), 1.0); rng = random.Random(5)
    boite((0, 0, -0.5), (200, 200, 1), mat("dalle", (0.03, 0.03, 0.05), 0.1))
    for j in range(13):
        for i in range(-9 - j, 10 + j): passant((i * 1.25 + rng.uniform(-0.22, 0.22) + (j % 2) * 0.6, j * 1.7 + rng.uniform(-0.3, 0.3), 0), rng.uniform(1.55, 1.92), rng.uniform(-0.12, 0.12), True, regard=rng.uniform(-0.08, 0.1))
    tours([("abcdef"[i], -110 + i * 44, 70 + (i % 2) * 20, -20, 0) for i in range(6)], 1.6)
    lampe("AREA", (0, 4, 16), (0, 6, 0), (0.5, 0.65, 1.0), 2600, 9); lampe("SPOT", (0, 40, 14), (0, 0, 1.5), (0.75, 0.35, 1.0), 26000, 1.5, 90)
    camera((0.3, -4.2, 1.72), (0, 8, 1.5), 32)

def chute():
    ciel((0.10, 0.09, 0.20), (0.004, 0.004, 0.016), 1.0, 0.9); rng = random.Random(12)
    choses = ["monde/maison_a.glb", "monde/moulin.glb", "monde/arbre_automne.glb", "monde/charrette.glb", "monde/eglise.glb", "monde/puits.glb", "monde/cerisier.glb", "monde/tonneau.glb", "monde/maison_c.glb", "monde/lanterne.glb", "monde/porte_ville.glb", "monde/tour.glb", "cite/modeles/velo.glb", "cite/modeles/canape.glb", "monde/caisse.glb"]
    for i in range(46):
        f = choses[i % len(choses)]; petit = any(k in f for k in ("tonneau", "caisse", "lanterne", "velo", "canape", "charrette", "puits"))
        y = rng.uniform(30, 120); x = rng.uniform(-0.6, 0.6) * y; z = rng.uniform(-0.1, 0.42) * y
        poser(f, None, base=Matrix.Translation((x, y, z)) @ Matrix.Rotation(rng.uniform(0, 6.28), 4, Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))).normalized()) @ Matrix.Scale(rng.uniform(1.4, 2.4) if petit else rng.uniform(0.45, 0.9), 4))
    for i in range(150):                               # le tas
        f = choses[rng.randrange(len(choses))]; petit = any(k in f for k in ("tonneau", "caisse", "lanterne", "velo", "canape", "charrette", "puits")); x = rng.gauss(0, 30); y = rng.uniform(26, 100)
        poser(f, None, base=Matrix.Translation((x, y, -30 + 16 * math.exp(-(x / 24) ** 2) + rng.uniform(-4, 2))) @ Matrix.Rotation(rng.uniform(0, 6.28), 4, Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))).normalized()) @ Matrix.Scale(2.0 if petit else 0.8, 4))
    lampe("SPOT", (0, 60, 150), (0, 58, -30), (0.75, 0.82, 1.0), 2200000, 6, 34); lampe("AREA", (-40, 0, 20), (0, 50, 0), (0.45, 0.35, 1.0), 6000, 30)
    camera((0, -4, -2), (0, 40, 3.5), 25)

def monde():
    ciel((0.06, 0.10, 0.30), (1.0, 0.52, 0.22), 1.1, 0.38); rng = random.Random(21)
    def h(x, y):
        v = max(0, 1 - ((x - 10) / 34) ** 2 - ((y - 120) / 34) ** 2) * 26
        m = max(0, (y - 170) / 200); return bruit(x, y, 60) * 7 + v + m * (60 + 90 * abs(bruit(x, y, 90, 5))) - 14 * math.exp(-((x + 22 + 14 * math.sin(y / 30)) / 11) ** 2) * (y < 170)
    g = D.materials.new("sol"); g.use_nodes = True; n = g.node_tree.nodes; l = g.node_tree.links; geo = n.new("ShaderNodeNewGeometry"); s = n.new("ShaderNodeSeparateXYZ"); r = n.new("ShaderNodeValToRGB"); mm = n.new("ShaderNodeMath"); mm.operation = "DIVIDE"; mm.inputs[1].default_value = 130
    l.new(geo.outputs["Position"], s.inputs[0]); l.new(s.outputs[2], mm.inputs[0]); l.new(mm.outputs[0], r.inputs[0]); l.new(r.outputs[0], n["Principled BSDF"].inputs["Base Color"])
    e = r.color_ramp.elements; e[0].color = (0.05, 0.11, 0.035, 1); e[1].position = 0.62; e[1].color = (0.9, 0.92, 1, 1); x = e.new(0.32); x.color = (0.16, 0.13, 0.14, 1); x = e.new(0.5); x.color = (0.2, 0.18, 0.2, 1)
    terrain(620, 560, 150, h, g, 0, 250); boite((-20, 80, -8.5), (260, 260, 0.2), mat("eau", (0.03, 0.09, 0.16), 0.04))
    poser("monde/donjon.glb", (10, 120, h(10, 120) - 1), 0.4, 1.0); poser("monde/tour.glb", (-6, 108, h(-6, 108) - 1), 0, 1.3); poser("monde/tour.glb", (27, 110, h(27, 110) - 1), 0, 1.3)
    for i in range(420):
        y = 8 + 190 * rng.random() ** 0.8; x = rng.uniform(-0.75, 0.75) * (y + 14); z = h(x, y)
        if z < -7.5 or (x - 10) ** 2 + (y - 120) ** 2 < 400 or (abs(x) < 7 and y < 34): continue
        poser("monde/" + rng.choice(["arbre_haut", "sapin", "arbre_rond", "arbre_automne", "cerisier", "sapin_neige" if z > 14 else "sapin"]) + ".glb", (x, y, z - 0.2), rng.uniform(0, 6), rng.uniform(1.0, 1.7))
    for i in range(16):
        a = rng.uniform(0, 6.28); poser("monde/maison_%s.glb" % "abc"[i % 3], (10 + math.cos(a) * rng.uniform(21, 30), 120 + math.sin(a) * 26, h(10 + math.cos(a) * 25, 120 + math.sin(a) * 26) - 1), a, 0.8)
    for p, e in [((-46, 130, 58), 2.2), ((52, 170, 74), 2.8), ((-8, 210, 96), 2.0), ((84, 120, 44), 1.4), ((-90, 210, 84), 2.6)]:
        poser("monde/ile_flottante.glb", p, rng.uniform(0, 6), e); poser("monde/cerisier.glb", (p[0], p[1], p[2]), 0, e * 1.6); poser("monde/sapin.glb", (p[0] + 4 * e, p[1] - 2 * e, p[2]), 0, e)
    lampe("SUN", (0, 0, 100), (-60, -46, 72), (1.0, 0.62, 0.34), 5.5, 1.5)
    camera((-3, -10, 17), (4, 120, 25), 27)

def faim():
    # la Nuit blanche : une déchirure en forme d'œil, sans pupille, d'où coulent des fils blancs
    ciel((0.006, 0.006, 0.022), (0.05, 0.05, 0.12), 1.0); rng = random.Random(17)
    terrain(500, 400, 90, lambda x, y: bruit(x, y, 50) * 5, mat("sol_n", (0.03, 0.035, 0.055), 0.95), 0, 150)
    b = mat("blanche", (0, 0, 0), emi=(0.9, 0.95, 1.0), force=5.5); f = mat("fil", (0, 0, 0), emi=(0.75, 0.85, 1.0), force=2.6)
    c = Vector((0, 230, 74)); n = 140; V = [tuple(c)]; F = []
    for i in range(n):
        a = i * math.tau / n; ca, sa = math.cos(a), math.sin(a); L = 78; H = 25
        d = 1 + 0.10 * noise.noise(Vector((ca * 5, sa * 5, 1))) + (0.16 * rng.random() if i % 2 else 0)
        V.append((c.x + ca * L * d, c.y, c.z + math.copysign(abs(sa) ** 1.5, sa) * H * d + ca * ca * 3)); F.append((0, i + 1, (i + 1) % n + 1))
    me = D.meshes.new("oeil"); me.from_pydata(V, [], F); me.materials.append(b); o = D.objects.new("oeil", me); C.collection.objects.link(o)
    def trait(P, e, m):
        for k in range(len(P) - 1):
            a, q = Vector(P[k]), Vector(P[k + 1]); d = q - a; l = e * (1 - k / len(P)) + 0.05
            x = forme("primitive_cube_add", m, size=1); x.matrix_basis = Matrix.Translation((a + q) / 2) @ d.to_track_quat("X", "Z").to_matrix().to_4x4() @ Matrix.Diagonal((d.length * 1.06, l, l, 1))
    for i in range(46):                                # craquelures du ciel
        a = i * math.tau / 46 + rng.uniform(-0.05, 0.05); p = c + Vector((math.cos(a) * 74, 0, math.sin(a) * 23)); P = [p]; r = rng.uniform(3, 9)
        for k in range(rng.randrange(4, 11)): a += rng.uniform(-0.5, 0.5); p = p + Vector((math.cos(a) * r * 1.4, 0, math.sin(a) * r)); P.append(p)
        trait(P, 0.9, f)
    for i in range(34):                                # les fils, jusque dans la forêt
        x = rng.gauss(0, 34); z = 56 + rng.uniform(-4, 4) - 0.0; y = 228; P = []; bas = Vector((x * rng.uniform(0.5, 1.5), rng.uniform(60, 170), 0))
        for k in range(15): t = k / 14; P.append((x + (bas.x - x) * t + 5 * math.sin(k * 1.3 + i) * t, y + (bas.y - y) * t ** 1.5, z * (1 - t) ** 1.25))
        trait(P, rng.uniform(0.5, 1.5), f)
        lampe("POINT", (bas.x, bas.y, 3), c=(0.75, 0.85, 1.0), w=9000, taille=1)
    s = mat("silh", (0.012, 0.012, 0.02), 1.0)
    for i in range(210):
        y = rng.uniform(16, 150); x = rng.uniform(-0.75, 0.75) * (y + 12)
        if abs(x) > 3 + y * 0.03: poser("monde/" + rng.choice(["sapin", "arbre_mort", "arbre_mort", "sapin"]) + ".glb", (x, y, bruit(x, y, 50) * 5 - 0.3), rng.uniform(0, 6), rng.uniform(0.9, 1.7), s)
    poser("monde/moulin.glb", (15, 52, bruit(15, 52, 50) * 5), 0.5, 1.0, s); poser("monde/maison_a.glb", (-12, 44, bruit(-12, 44, 50) * 5), 0.5, 1.0, s)
    lampe("AREA", (0, 215, 74), (0, 40, 0), (0.8, 0.88, 1.0), 200000, 60)
    camera((0, -9, 4.5), (0, 90, 25), 26)

def monstres():
    ciel((0.02, 0.006, 0.02), (0.7, 0.10, 0.06), 1.0, 0.5); rng = random.Random(31)
    terrain(500, 400, 90, lambda x, y: bruit(x, y, 40) * 4, mat("sol_n", (0.03, 0.02, 0.03), 0.95), 0, 150)
    s = mat("silh2", (0.014, 0.009, 0.014), 0.9)
    poser("arsenal/lowpoly/boss/yeti.glb", (-31, 92, 0), 0.3, 6.4, s); poser("arsenal/lowpoly/boss/chene.glb", (30, 100, 0), -0.2, 5.4, s); poser("arsenal/lowpoly/boss/kitsune.glb", (2, 130, 6), 0.0, 8.0, s)
    for i in range(150):
        y = rng.uniform(6, 80); x = rng.uniform(-0.8, 0.8) * (y + 10)
        if abs(x) > 2.5: poser("monde/" + rng.choice(["arbre_mort", "sapin", "arbre_mort"]) + ".glb", (x, y, bruit(x, y, 40) * 4 - 0.3), rng.uniform(0, 6), rng.uniform(0.7, 1.4), s)
    lampe("AREA", (0, 260, 60), (0, 60, 20), (1.0, 0.25, 0.12), 300000, 120)
    camera((0, -8, 3.2), (0, 90, 25), 24); C.view_layer.update(); M = C.scene.camera.matrix_world; k = 36 / 24
    for u, v, y, e in [(120, 118, 80, 0.55), (133, 119, 80, 0.55), (237, 152, 112, 0.5), (249, 152, 112, 0.5), (317, 137, 86, 0.75), (334, 139, 86, 0.75)]:   # des yeux, visés sur l'image
        d = M.to_3x3() @ Vector(((u / 480 - 0.5) * k, (0.5 - v / 270) * k * 270 / 480, -1)); q = M.translation + d * ((y - M.translation.y) / d.y)
        o = forme("primitive_uv_sphere_add", mat("oeil_f", (0, 0, 0), emi=(1.0, 0.7, 0.25), force=16), radius=1); o.matrix_basis = Matrix.Translation(q) @ Matrix.Diagonal((e, e * 0.4, e * 0.5, 1))

def grosh():
    ciel((0.01, 0.012, 0.03), (0.10, 0.09, 0.05), 0.8); rng = random.Random(2)
    boite((0, 0, -0.5), (200, 200, 1), mat("sol_n", (0.04, 0.035, 0.03), 0.95))
    poser("arsenal/lowpoly/boss/roi_gobelin.glb", (0, 0, 0), 0.25, 1.0)
    for i in range(26):
        a = rng.uniform(-2.0, 2.0); r = rng.uniform(7, 24); poser("monde/totem_gobelin.glb", (math.sin(a) * r, 4 + math.cos(a) * r, 0), a, rng.uniform(1.0, 1.7), mat("silh", (0.02, 0.018, 0.02), 1))
    for x, y in [(-6.2, 6), (6.6, 5), (-10, 14), (10.5, 12)]:
        forme("primitive_ico_sphere_add", mat("braise", (0, 0, 0), emi=(1, .45, .1), force=24), radius=0.22, location=(x, y, 2.4)); lampe("POINT", (x, y, 2.4), c=(1, .5, .16), w=420, taille=0.3)
    lampe("SPOT", (5, 7, 10), (0, 0, 3.5), (1.0, 0.3, 0.12), 5200, 0.6, 50); lampe("AREA", (-5, -5, 0.6), (0, 0, 3.6), (1.0, 0.5, 0.2), 120, 2); lampe("SPOT", (-6, 6, 9), (0, 0, 4), (0.45, 1.0, 0.4), 4200, 0.6, 50)
    camera((-0.6, -7.2, 1.0), (0.25, 0, 3.75), 30, 0.05)

def hydre():
    ciel((0.006, 0.02, 0.02), (0.08, 0.16, 0.05), 0.9, 0.6); rng = random.Random(6)
    boite((0, 0, -0.3), (200, 200, 0.4), mat("vase", (0.012, 0.02, 0.012), 0.05))
    f = "arsenal/lowpoly/boss/hydre.glb"; poser(f, (0, 6, -0.4), 0, 1.7, pieces=["corps"])
    for x, y, z, vx in [(0.2, -3.4, 8.6, 0), (-5.4, -1.6, 6.8, -1), (5.6, -2.0, 6.2, 1), (-8.4, 3.5, 10.2, -1.5), (8.0, 3.0, 10.6, 1.5)]:
        chaine(f, [(x, y - 1.5, z), (x * 1.02, y + 0.8, z + 0.9), (x * 0.9, y + 3.6, z + 0.2), (x * 0.45, 5.2, z * 0.5), (x * 0.18, 6.5, 1.2)], 0.62, Matrix.Translation((0, 0, 0)), e=1.35, fin=1.15, machoire=0.55)
    s = mat("silh", (0.008, 0.014, 0.01), 1)
    for i in range(40):
        a = rng.uniform(-1.4, 1.4); r = rng.uniform(16, 60); poser("monde/" + rng.choice(["arbre_mort", "saule", "arbre_sombre"]) + ".glb", (math.sin(a) * r, 6 + math.cos(a) * r, -0.3), a, rng.uniform(1.4, 2.6), s)
    lampe("AREA", (0, 26, 10), (0, 0, 5), (0.65, 1.0, 0.2), 9000, 14); lampe("AREA", (-9, -8, 1), (0, 0, 6), (0.75, 1.0, 0.3), 330, 4); lampe("AREA", (12, 4, 14), (0, 0, 7), (0.25, 0.55, 1.0), 2200, 4)
    camera((0.4, -16.5, 1.6), (0, 0, 7.4), 25, -0.04)

def ryu():
    ciel((0.006, 0.004, 0.014), (0.34, 0.025, 0.025), 1.0, 0.55); rng = random.Random(44)
    def h(x, y): return 30 * math.exp(-((x - 4) ** 2 + (y - 54) ** 2) / 300) + abs(bruit(x, y, 26, 5)) * 15 + max(0, (y - 90) / 6) - 16
    terrain(260, 200, 130, h, mat("roc", (0.03, 0.026, 0.036), 0.9), 0, 80)
    pts = [(-4.6, 5.5, 8.2), (-0.5, 9.5, 11.2), (6.5, 15, 13.2), (14.5, 25, 12.5), (18, 40, 14), (8, 54, 18), (-9, 52, 21), (-17, 40, 23), (-10, 27, 26), (6, 28, 30), (17, 40, 33), (12, 56, 38), (-6, 60, 43), (-22, 50, 47), (-34, 60, 50)]
    chaine("arsenal/lowpoly/boss/ryu.glb", pts, 1.45, Matrix.Identity(4), True, e=1.75, fin=0.45, machoire=0.55)
    lampe("AREA", (4, 110, 44), (0, 20, 20), (1.0, 0.12, 0.08), 150000, 50); lampe("AREA", (-13, 11, 15), (-3, 6, 8.5), (1.0, 0.16, 0.1), 2600, 4); lampe("AREA", (-13, -7, 3), (-3, 7, 9), (0.42, 0.5, 1.0), 900, 5); lampe("AREA", (20, 4, 24), (10, 26, 14), (0.4, 0.45, 1.0), 6000, 8)
    camera((-1.5, -10.5, 4.6), (0.6, 14, 12.6), 24, 0.05)

def veille():
    # deux mondes face à face : la ville en bas, le pays des rêves pendu au-dessus, tête en bas
    ciel((0.05, 0.03, 0.09), (0.05, 0.03, 0.09), 1.0); rng = random.Random(77)
    tours([("abcdef"[rng.randrange(6)], (i - 6) * 44 + rng.uniform(-6, 6), 200 + j * 60, -214 + rng.uniform(-26, 26) - j * 6, 1.5708 * rng.randrange(4)) for j in range(4) for i in range(13)], 5.0, 0.5)
    s = mat("silh", (0.05, 0.03, 0.045), 0.9); R = Matrix.Translation((0, 0, 66)) @ Matrix.Rotation(math.pi, 4, "Y")
    o = terrain(620, 420, 100, lambda x, y: bruit(x, y, 60) * 10 + 20 * math.exp(-((x) ** 2 + (y - 200) ** 2) / 1500), mat("sol_n", (0.05, 0.03, 0.045), 0.95), 0, 230); o.matrix_basis = R
    def haut(x, y): return bruit(x, y, 60) * 10 + 20 * math.exp(-(x ** 2 + (y - 200) ** 2) / 1500)
    poser("monde/donjon.glb", None, base=R @ Matrix.Translation((0, 196, haut(0, 196) - 1)) @ Matrix.Scale(1.5, 4), matiere=s)
    for i in range(330):
        y = rng.uniform(90, 330); x = rng.uniform(-0.8, 0.8) * y
        if x * x + (y - 196) ** 2 > 500: poser("monde/" + rng.choice(["sapin", "arbre_mort", "arbre_haut"]) + ".glb", None, base=R @ Matrix.Translation((x, y, haut(x, y) - 0.4)) @ Matrix.Rotation(rng.uniform(0, 6), 4, "Z") @ Matrix.Scale(rng.uniform(1.6, 2.6), 4), matiere=s)
    poser("cite/robots/colosse.glb", (-46, 118, -62), 0.5, 2.7, mat("robot_n", (0.02, 0.018, 0.03), 0.4, metal=0.6), sauf=("tete",)); poser("cite/robots/colosse.glb", (-46, 118, -62), 0.5, 2.7, pieces=["tete"])
    lampe("SPOT", (-44, 106, -14), (30, 230, -40), (1.0, 0.5, 0.2), 900000, 1, 24)
    lampe("AREA", (0, 420, 6), (0, 100, 0), (0.8, 0.35, 0.55), 1600000, 260); lampe("AREA", (0, 150, -110), (0, 190, 60), (0.4, 0.3, 1.0), 260000, 160)
    camera((0, -2, -2), (0, 200, -3), 25)

def endormi():
    # une façade de fenêtres allumées. Une seule est éteinte (elle s'éteint dans le jeu : voir intro.gdshader)
    ciel(NUIT_H, NUIT_B, 0.6); rng = random.Random(9); mur = mat("mur", (0.035, 0.035, 0.06), 0.85); cadre = mat("cadre", (0.01, 0.01, 0.018), 0.6)
    boite((0, 0.6, 0), (90, 1, 60), mur); T = [(1.0, 0.52, 0.18), (0.3, 0.5, 1.0), (1.0, 0.66, 0.32), (0.55, 0.28, 1.0)]
    for j in range(-6, 7):
        boite((0, -0.1, j * 3.3 - 1.62), (90, 0.5, 0.16), cadre)
        for i in range(-11, 12):
            x, z = i * 3.0, j * 3.3; c = T[rng.randrange(4)]
            vitre = boite((x, 0.02, z), (1.75, 0.1, 2.0), mat("v%d" % T.index(c), (0, 0, 0), emi=c, force=1.15))
            for q in [(x, z + 1.04, 1.95, 0.12), (x, z - 1.04, 1.95, 0.12), (x - 0.92, z, 0.12, 2.1), (x + 0.92, z, 0.12, 2.1), (x, z, 0.07, 2.0)]: boite((q[0], -0.08, q[1]), (q[2], 0.18, q[3]), cadre)
            if (i, j) != (0, 0) and rng.random() < 0.6:     # quelqu'un debout derrière la vitre, qui ne dort pas
                n = mat("ombre", (0, 0, 0), 1); w = rng.uniform(-0.35, 0.35); forme("primitive_uv_sphere_add", n, segments=12, ring_count=8, radius=0.2, location=(x + w, -0.02, z + 0.12)); boite((x + w, -0.02, z - 0.5), (0.62, 0.06, 0.95), n)
            if rng.random() < 0.3: boite((x + rng.choice([-1.45, 1.45]), -0.35, z - 0.8), (0.75, 0.55, 0.6), mat("clim", (0.09, 0.09, 0.12), 0.7))
    lampe("AREA", (-14, -20, 16), (0, 0, 0), (0.35, 0.4, 1.0), 2600, 12)
    camera((0, -21, 0), (0, 0, 0), 32)

def ames():
    ciel((0.006, 0.005, 0.02), (0.06, 0.035, 0.14), 0.7); boite((0, 0, -0.5), (80, 80, 1), mat("dalle", (0.03, 0.028, 0.045), 0.12))
    poser("heros/heros_magicien.glb", (-0.72, 0, 0), 0.45, 1.0); poser("heros/heros_aventurier.glb", (0.72, 0, 0), -0.45, 1.0)
    cercle_runes((0, 1.5, 1.25), 2.15, (0.3, 0.16, 1.0), 2.6); cercle_runes((-1.25, -0.85, 0.98), 0.3, (0.12, 0.4, 1.0), 6); cercle_runes((1.25, -0.85, 0.98), 0.3, (1.0, 0.3, 0.04), 6)
    lampe("POINT", (-1.25, -1.0, 1.0), c=(0.35, 0.6, 1.0), w=13, taille=0.12); lampe("POINT", (1.25, -1.0, 1.0), c=(1.0, 0.45, 0.12), w=13, taille=0.12)
    for s in (-1, 1): lampe("AREA", (s * 3, 2.4, 2.6), (s * 0.7, 0, 1.3), (0.45, 0.3, 1.0), 190, 1.0)
    camera((0, -4.6, 0.85), (0, 0, 1.12), 38)

def appel():                             # au bord du monde : la forêt, les monstres, et le gouffre d'où monte la lumière de la ville
    ciel((0.02, 0.025, 0.09), (0.55, 0.24, 0.34), 1.0, 0.45); rng = random.Random(55); s = mat("silh3", (0.025, 0.02, 0.05), 1)
    def h(x, y):
        g = math.hypot(x - 6, y - 96) / 46; t = -150 if g < 0.8 else (-150 + (g - 0.8) / 0.2 * 150 if g < 1 else 0)
        f = -26 + bruit(x, y, 40) * 6 + max(0, (y - 150) / 1.6) * (0.5 + abs(bruit(x, y, 70, 5))); return max(-160, f + t) if y > 16 else (0 if y < 7 else -max(0, (y - 7)) * 3)
    terrain(560, 460, 170, h, mat("sol_a", (0.05, 0.045, 0.09), 0.95), 0, 190)
    poser("heros/heros_magicien.glb", (0, 4.8, 0), math.pi + 0.1, 1.0)
    tours([("abcdef"[rng.randrange(6)], 6 + math.cos(a) * r, 96 + math.sin(a) * r, -236, 1.57 * rng.randrange(4)) for a, r in [(rng.uniform(0, 6.28), rng.uniform(0, 30)) for _ in range(9)]], 9.0, 0.6)
    lampe("AREA", (6, 96, -62), (6, 96, 40), (0.45, 0.35, 1.0), 130000, 60); lampe("POINT", (6, 80, -20), c=(0.5, 0.35, 1.0), w=130000, taille=20)
    for i in range(230):
        y = rng.uniform(26, 220); x = rng.uniform(-0.85, 0.85) * y
        if math.hypot(x - 6, y - 96) > 50: poser("monde/" + rng.choice(["sapin", "arbre_haut", "arbre_mort"]) + ".glb", (x, y, h(x, y) - 0.4), rng.uniform(0, 6), rng.uniform(1.2, 2.2), s)
    poser("arsenal/lowpoly/boss/yeti.glb", (-96, 190, 0), 0.6, 9, s); poser("arsenal/lowpoly/boss/roi_gobelin.glb", (100, 170, -14), -0.6, 7, s)
    chaine("arsenal/lowpoly/boss/ryu.glb", [(44, 170, 52), (30, 178, 58), (8, 186, 50), (-16, 192, 54), (-36, 200, 66), (-62, 206, 60), (-84, 212, 68)], 1.45, Matrix.Identity(4), True, e=3.4, matiere=s, fin=0.3)
    lampe("SUN", (0, 0, 0), (-30, -80, -18), (1.0, 0.5, 0.42), 3.2, 3); lampe("AREA", (3.5, 7.5, 3), (0, 4.8, 1.2), (0.6, 0.5, 1.0), 160, 1.5)
    camera((-1.3, -1.6, 3.5), (3.0, 60, -7.0), 23)

def nuit():
    ciel((0.004, 0.004, 0.014), (0.03, 0.02, 0.08), 1.0); reveil((0, 60, 0), 44, heure=(12, 0), lueur=2.2, coeur=(0.5, 0.45, 1.0))
    lampe("AREA", (-60, -30, 40), (0, 60, 0), (0.4, 0.4, 1.0), 260000, 40)
    camera((0, -62, 0), (0, 60, 0), 30)

T = {"ville": ville, "reveil": reveil_t, "insomnie": insomnie, "chute": chute, "monde": monde, "faim": faim, "monstres": monstres, "grosh": grosh, "hydre": hydre, "ryu": ryu, "veille": veille, "endormi": endormi, "ames": ames, "appel": appel, "nuit": nuit}
for n in SEUL or T:
    vider(); tour += 1; t0 = time.time(); T[n](); print("   monté en %.1f s" % (time.time() - t0)); rendre(n)
