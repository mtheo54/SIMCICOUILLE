# Bestiaire low poly de l'arène (designs originaux), dans Blender, sans interface :
#   blender -b --factory-startup --python make_lowpoly.py -- <dossier .glb> [<dossier des rendus>]
#
# Style : peu de faces, facettes plates (pas de lissage), couleurs vives et franches, silhouettes lisibles de loin,
# grosses têtes et petits pieds. Chaque créature est exportée en PIÈCES SÉPARÉES (corps, tete, bras_g, bras_d,
# pied_g, pied_d, aile_g, aile_d, queue, arme…) dont l'origine est posée sur l'articulation : Godot les anime
# par code (rebond, dandinement, battement d'ailes, écrasement / étirement), sans squelette.
# Repère Blender : Z vers le haut, face vers −Y.

import bpy, bmesh, sys, os, math, random
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from outils_geo import *

ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = ARGS[0]
RENDUS = ARGS[1] if len(ARGS) > 1 else ""

COULEURS = {
    "lp_vert": (0.32, 0.72, 0.22), "lp_vert_fonce": (0.12, 0.38, 0.12), "lp_rouge": (0.85, 0.16, 0.12),
    "lp_creme": (0.95, 0.88, 0.7), "lp_brun": (0.45, 0.26, 0.12), "lp_bleu": (0.18, 0.38, 0.9), "lp_bleu_nuit": (0.1, 0.12, 0.35),
    "lp_violet": (0.5, 0.22, 0.75), "lp_rose": (0.95, 0.5, 0.65), "lp_jaune": (1.0, 0.8, 0.15), "lp_blanc": (0.95, 0.95, 0.95),
    "lp_noir": (0.04, 0.04, 0.05), "lp_gris": (0.45, 0.47, 0.52), "lp_peau": (0.95, 0.72, 0.55), "lp_orange": (1.0, 0.5, 0.1),
    "lp_cyan": (0.3, 0.9, 1.0),
}
LUEURS = {"lp_oeil": (1.0, 0.95, 0.4), "lp_magie": (0.4, 0.85, 1.0), "lp_cristal": (0.65, 0.4, 1.0), "lp_braise": (1.0, 0.4, 0.1)}


def mats_lp():
    mats_arsenal()
    for k, c in COULEURS.items():
        m = bpy.data.materials.new(k)
        m.use_nodes = True
        b = m.node_tree.nodes.get("Principled BSDF")
        b.inputs["Base Color"].default_value = (*c, 1)
        b.inputs["Roughness"].default_value = 0.75
        M[k] = m
    for k, c in LUEURS.items():
        m = bpy.data.materials.new(k)
        m.use_nodes = True
        b = m.node_tree.nodes.get("Principled BSDF")
        b.inputs["Base Color"].default_value = (*c, 1)
        b.inputs["Emission Color"].default_value = (*c, 1)
        b.inputs["Emission Strength"].default_value = 3.0
        M[k] = m


# ----------------------------------------------------------------------------- primitives low poly (facettes plates)

def _fin(nom, bm, mat):
    # normales vers l'extérieur partout (indispensable au contour « coque inversée » du rendu dessin animé)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return new_obj(nom, bm, mat, smooth=False)


def lp_boule(nom, c, r, mat, sx=1.0, sy=1.0, sz=1.0, sub=1, bruit=0.0, graine=0.0):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1.0)
    rnd = random.Random(graine)
    for v in bm.verts:
        k = 1.0 + (rnd.uniform(-1, 1) * bruit if bruit else 0.0)
        v.co = V((v.co.x * sx, v.co.y * sy, v.co.z * sz)) * r * k + V(c)
    return _fin(nom, bm, mat)


def lp_bloc(nom, c, s, mat, rot=(0, 0, 0), effile=1.0):
    """pavé, éventuellement effilé vers le haut (effile < 1)"""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        k = effile if v.co.z > 0 else 1.0
        v.co = V((v.co.x * s[0] * k, v.co.y * s[1] * k, v.co.z * s[2]))
    R = Matrix.Rotation(rot[2], 4, "Z") @ Matrix.Rotation(rot[1], 4, "Y") @ Matrix.Rotation(rot[0], 4, "X")
    for v in bm.verts:
        v.co = (R @ v.co) + V(c)
    return _fin(nom, bm, mat)


def lp_cone(nom, base, sommet, r, mat, n=6, r2=0.0):
    base, sommet = V(base), V(sommet)
    u = (sommet - base)
    L = u.length
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=True, segments=n, radius1=r, radius2=r2, depth=L)
    q = V((0, 0, 1)).rotation_difference(u.normalized())
    for v in bm.verts:
        v.co = (q @ v.co) + (base + sommet) * 0.5
    return _fin(nom, bm, mat)


def lp_tube(nom, a, b, r, mat, n=6):
    return lp_cone(nom, a, b, r, mat, n=n, r2=r)


def lp_aile(nom, racine, s, mat, envergure=0.6):
    """aile de chauve-souris : éventail de triangles (épaisseur nulle, deux faces)"""
    racine = V(racine)
    bm = bmesh.new()
    pts = [racine]
    for k in range(5):
        a = math.radians(-25 + k * 20)
        L = envergure * (1.0 if k % 2 == 0 else 0.75)
        pts.append(racine + V((s * math.cos(a) * L, 0.05 * k - 0.1, math.sin(a) * L * 0.9 + 0.12)))
    vs = [bm.verts.new(p) for p in pts]
    for k in range(1, len(vs) - 1):
        bm.faces.new((vs[0], vs[k], vs[k + 1]))
    o = _fin(nom, bm, mat)
    o.data.materials[0].use_backface_culling = False
    return o


def oeil(nom, c, r, iris="lp_noir", fache=0.0, cote=1):
    """œil en deux pièces (blanc + pupille) ; fache > 0 ajoute un sourcil incliné"""
    lp_boule(nom, c, r, "lp_blanc", sy=0.6, sub=1)
    lp_boule(nom + "_pupille", V(c) + V((0, -r * 0.55, 0)), r * 0.45, iris, sy=0.5, sub=1)
    if fache:
        lp_bloc(nom + "_sourcil", V(c) + V((0, -r * 0.4, r * 1.05)), (r * 2.0, r * 0.4, r * 0.35), "lp_noir", rot=(0, cote * fache, 0))


# ----------------------------------------------------------------------------- pièces et pivots

PIECES = {}


class Piece:
    """tout ce qui est créé dans le bloc forme une pièce, dont l'origine est posée sur le pivot"""
    def __init__(self, nom, pivot):
        self.nom, self.pivot = nom, V(pivot)

    def __enter__(self):
        self.debut = len(PARTS)

    def __exit__(self, *a):
        objs = PARTS[self.debut:]
        del PARTS[self.debut:]
        bpy.ops.object.select_all(action="DESELECT")
        for o in objs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        if len(objs) > 1:
            bpy.ops.object.join()
        o = bpy.context.active_object
        o.name = self.nom
        bpy.context.scene.cursor.location = self.pivot
        bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
        PIECES[self.nom] = o


# ----------------------------------------------------------------------------- créatures (designs originaux)

def heros_mage():
    """le héros : petit mage trapu, grand chapeau pointu à bord tordu, écharpe qui flotte, bâton à cristal"""
    with Piece("corps", (0, 0, 0.42)):
        lp_cone("robe", (0, 0, 0.18), (0, 0, 0.78), 0.3, "lp_bleu", n=7, r2=0.17)
        lp_bloc("ceinture", (0, 0, 0.5), (0.42, 0.36, 0.06), "lp_brun")
        lp_bloc("boucle", (0, -0.19, 0.5), (0.08, 0.03, 0.07), "lp_jaune")
        lp_bloc("echarpe", (0, 0, 0.78), (0.34, 0.3, 0.08), "lp_rouge")
    with Piece("echarpe", (0.05, 0.14, 0.78)):
        lp_bloc("pan", (0.06, 0.3, 0.66), (0.09, 0.3, 0.04), "lp_rouge", rot=(0.6, 0, 0.2))
    with Piece("tete", (0, 0, 0.8)):
        lp_boule("visage", (0, 0, 0.98), 0.2, "lp_peau", sz=0.95, sub=1)
        lp_boule("barbe", (0, -0.1, 0.88), 0.14, "lp_blanc", sx=1.1, sz=1.2, sub=1, bruit=0.12, graine=2)
        lp_cone("nez", (0, -0.16, 0.98), (0, -0.27, 0.96), 0.045, "lp_peau", n=4)
        oeil("oeil_g", (-0.075, -0.15, 1.04), 0.04)
        oeil("oeil_d", (0.075, -0.15, 1.04), 0.04)
        lp_cone("bord", (0, 0, 1.1), (0, 0, 1.13), 0.38, "lp_bleu_nuit", n=8, r2=0.36)
        lp_cone("chapeau", (0, 0, 1.12), (0.08, 0.12, 1.62), 0.2, "lp_bleu_nuit", n=7)
        lp_cone("pointe", (0.07, 0.11, 1.58), (0.24, 0.2, 1.7), 0.05, "lp_bleu_nuit", n=5)
        for k in range(4):
            a = k / 4 * math.tau + 0.4
            lp_boule("etoile", (math.cos(a) * 0.15, math.sin(a) * 0.15, 1.28), 0.025, "lp_jaune", sub=0)
    for s, n in ((-1, "g"), (1, "d")):
        with Piece("bras_" + n, (s * 0.2, 0, 0.72)):
            lp_cone("manche", (s * 0.2, 0, 0.72), (s * 0.36, -0.02, 0.5), 0.09, "lp_bleu", n=5, r2=0.06)
            lp_boule("main", (s * 0.37, -0.03, 0.46), 0.06, "lp_peau", sub=0)
            for k in range(3):
                # doigts (comptent à la première personne : la main gauche lance les sorts)
                lp_bloc("doigt", (s * (0.37 + (k - 1) * 0.025), -0.08, 0.43), (0.02, 0.06, 0.02), "lp_peau")
        if n == "d":
            # le bâton est une pièce à part, pivot dans la main : la vue à la première personne l'anime seule
            with Piece("baton", (s * 0.37, -0.03, 0.46)):
                lp_tube("baton", (s * 0.37, -0.03, 0.0), (s * 0.37, -0.03, 1.15), 0.025, "lp_brun", n=5)
                lp_bloc("crosse", (s * 0.37, -0.03, 1.17), (0.08, 0.08, 0.08), "lp_brun", rot=(0.5, 0.4, 0.3))
                lp_boule("cristal", (s * 0.37, -0.03, 1.25), 0.07, "lp_magie", sz=1.5, sub=0)
                for k in range(3):
                    a = k / 3 * math.tau
                    lp_cone("griffe", (s * 0.37 + math.cos(a) * 0.04, -0.03 + math.sin(a) * 0.04, 1.15), (s * 0.37 + math.cos(a) * 0.07, -0.03 + math.sin(a) * 0.07, 1.33), 0.015, "lp_brun", n=3)
        with Piece("pied_" + n, (s * 0.12, 0, 0.18)):
            lp_bloc("botte", (s * 0.12, -0.04, 0.07), (0.13, 0.2, 0.14), "lp_brun", effile=0.8)
            lp_tube("jambe", (s * 0.12, 0, 0.12), (s * 0.12, 0, 0.22), 0.05, "lp_bleu_nuit", n=5)


def gobelin():
    """gobelin trapu : grosses oreilles, dents du bas, gourdin cloué, pagne"""
    with Piece("corps", (0, 0, 0.35)):
        lp_boule("ventre", (0, 0, 0.42), 0.26, "lp_vert", sx=1.05, sy=0.9, sz=0.95, sub=1)
        lp_bloc("pagne", (0, 0, 0.26), (0.46, 0.4, 0.14), "lp_brun", effile=1.15)
    with Piece("tete", (0, 0, 0.62)):
        lp_boule("crane", (0, -0.03, 0.78), 0.22, "lp_vert", sx=1.1, sz=0.9, sub=1)
        for s in (-1, 1):
            lp_cone("oreille", (s * 0.2, 0, 0.82), (s * 0.48, 0.06, 0.95), 0.08, "lp_vert", n=4)
            oeil("oeil", (s * 0.08, -0.2, 0.83), 0.045, iris="lp_rouge", fache=0.45, cote=-s)
            lp_cone("dent", (s * 0.08, -0.2, 0.66), (s * 0.08, -0.22, 0.74), 0.025, "lp_creme", n=4)
        lp_cone("nez", (0, -0.21, 0.77), (0, -0.33, 0.74), 0.06, "lp_vert_fonce", n=4)
        lp_bloc("bouche", (0, -0.2, 0.68), (0.2, 0.04, 0.05), "lp_noir")
    for s, n in ((-1, "g"), (1, "d")):
        with Piece("bras_" + n, (s * 0.24, 0, 0.5)):
            lp_cone("bras", (s * 0.24, 0, 0.5), (s * 0.4, -0.05, 0.3), 0.07, "lp_vert", n=5, r2=0.05)
            lp_boule("poing", (s * 0.42, -0.06, 0.26), 0.07, "lp_vert_fonce", sub=0)
            if n == "d":
                lp_cone("gourdin", (s * 0.42, -0.08, 0.24), (s * 0.48, -0.25, 0.78), 0.05, "lp_brun", n=6, r2=0.1)
                for k in range(3):
                    lp_cone("clou", (s * 0.48, -0.22 + k * 0.01, 0.62 + k * 0.06), (s * (0.6 + 0.02 * k), -0.24, 0.64 + k * 0.06), 0.015, "lp_gris", n=3)
        with Piece("pied_" + n, (s * 0.12, 0, 0.2)):
            lp_tube("jambe", (s * 0.12, 0, 0.12), (s * 0.12, 0, 0.24), 0.06, "lp_vert", n=5)
            lp_bloc("pied", (s * 0.13, -0.05, 0.05), (0.14, 0.22, 0.1), "lp_vert_fonce", effile=0.7)


def champignon():
    """champignon bondissant : chapeau à pois, tige-corps, mine renfrognée, petits pieds"""
    with Piece("corps", (0, 0, 0.1)):
        lp_cone("tige", (0, 0, 0.08), (0, 0, 0.5), 0.2, "lp_creme", n=7, r2=0.16)
        oeil("oeil_g", (-0.07, -0.17, 0.36), 0.045, fache=0.5, cote=1)
        oeil("oeil_d", (0.07, -0.17, 0.36), 0.045, fache=0.5, cote=-1)
        lp_bloc("bouche", (0, -0.18, 0.25), (0.08, 0.03, 0.03), "lp_noir")
    with Piece("tete", (0, 0, 0.5)):
        lp_boule("chapeau", (0, 0, 0.58), 0.36, "lp_rouge", sz=0.55, sub=1)
        lp_cone("dessous", (0, 0, 0.5), (0, 0, 0.53), 0.34, "lp_creme", n=10, r2=0.3)
        rnd = random.Random(5)
        for k in range(7):
            a = k / 7 * math.tau + rnd.uniform(-0.2, 0.2)
            d = rnd.uniform(0.15, 0.26)
            lp_boule("pois", (math.cos(a) * d, math.sin(a) * d, 0.58 + (0.36 - d) * 0.5), 0.05, "lp_blanc", sz=0.5, sub=0)
        lp_boule("pois", (0, 0, 0.78), 0.06, "lp_blanc", sz=0.4, sub=0)
    for s, n in ((-1, "g"), (1, "d")):
        with Piece("pied_" + n, (s * 0.1, 0, 0.1)):
            lp_bloc("pied", (s * 0.1, -0.04, 0.04), (0.11, 0.16, 0.08), "lp_brun", effile=0.8)


def oeil_volant():
    """œil volant : globe géant veiné, ailes de chauve-souris, petite queue en pointe, il plane"""
    with Piece("corps", (0, 0, 1.0)):
        lp_boule("globe", (0, 0, 1.0), 0.3, "lp_violet", sub=1)
        lp_boule("blanc", (0, -0.16, 1.0), 0.22, "lp_blanc", sy=0.55, sub=1)
        lp_boule("iris", (0, -0.27, 1.0), 0.11, "lp_jaune", sy=0.4, sub=1)
        lp_boule("pupille", (0, -0.31, 1.0), 0.05, "lp_noir", sy=0.4, sx=0.5, sz=1.4, sub=0)
        lp_bloc("paupiere", (0, -0.2, 1.17), (0.42, 0.2, 0.08), "lp_violet", rot=(0.3, 0, 0))
        for k in range(5):
            a = k / 5 * math.tau
            lp_cone("pic", (math.cos(a) * 0.2, 0.15, 1.0 + math.sin(a) * 0.2), (math.cos(a) * 0.32, 0.3, 1.0 + math.sin(a) * 0.32), 0.04, "lp_rose", n=3)
    for s, n in ((-1, "g"), (1, "d")):
        with Piece("aile_" + n, (s * 0.25, 0.05, 1.05)):
            lp_aile("aile", (s * 0.25, 0.05, 1.05), s, "lp_noir", envergure=0.55)
    with Piece("queue", (0, 0.25, 0.9)):
        lp_cone("queue", (0, 0.25, 0.9), (0, 0.6, 0.65), 0.07, "lp_violet", n=4)
        lp_cone("dard", (0, 0.58, 0.66), (0, 0.72, 0.56), 0.06, "lp_rose", n=3)


def cristallin():
    """petit golem de cristal : blocs de roche, éclats violets lumineux, gros poings, cœur qui brille"""
    with Piece("corps", (0, 0, 0.45)):
        lp_boule("torse", (0, 0, 0.55), 0.3, "lp_gris", sx=1.15, sy=0.9, sub=1, bruit=0.12, graine=1)
        lp_boule("coeur", (0, -0.26, 0.58), 0.07, "lp_cristal", sub=0)
        for k, (x, z) in enumerate(((-0.18, 0.8), (0.05, 0.85), (0.22, 0.78))):
            lp_cone("eclat", (x, 0.05, z - 0.08), (x * 1.3, 0.12, z + 0.22 + 0.05 * k), 0.07, "lp_cristal", n=4)
    with Piece("tete", (0, -0.05, 0.78)):
        lp_boule("tete", (0, -0.12, 0.86), 0.15, "lp_gris", sub=1, bruit=0.15, graine=3)
        lp_bloc("yeux", (0, -0.26, 0.88), (0.18, 0.04, 0.04), "lp_oeil")
    for s, n in ((-1, "g"), (1, "d")):
        with Piece("bras_" + n, (s * 0.32, 0, 0.66)):
            lp_boule("epaule", (s * 0.36, 0, 0.66), 0.12, "lp_gris", sub=0)
            lp_tube("bras", (s * 0.38, 0, 0.6), (s * 0.42, -0.04, 0.32), 0.07, "lp_gris", n=5)
            lp_boule("poing", (s * 0.43, -0.06, 0.26), 0.15, "lp_gris", sub=1, bruit=0.1, graine=4 + s)
            lp_cone("eclat", (s * 0.45, -0.02, 0.34), (s * 0.62, 0.0, 0.42), 0.04, "lp_cristal", n=4)
        with Piece("pied_" + n, (s * 0.15, 0, 0.28)):
            lp_bloc("jambe", (s * 0.15, 0, 0.13), (0.17, 0.2, 0.26), "lp_gris", effile=1.15)


def gemme():
    """gemme d'expérience que lâchent les monstres"""
    with Piece("corps", (0, 0, 0.0)):
        lp_cone("haut", (0, 0, 0.0), (0, 0, 0.12), 0.07, "lp_cyan", n=4)
        lp_cone("bas", (0, 0, 0.0), (0, 0, -0.08), 0.07, "lp_cyan", n=4)


CREATURES = [heros_mage, gobelin, champignon, oeil_volant, cristallin, gemme]

os.makedirs(OUT, exist_ok=True)
for fn in CREATURES:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats_lp()
    PARTS.clear()
    PIECES.clear()
    fn()
    objs = list(PIECES.values())
    exporter(objs, os.path.join(OUT, fn.__name__ + ".glb"))
    print("LOWPOLY", fn.__name__, len(objs), "pièces", sum(len(o.data.polygons) for o in objs), "faces")
    if RENDUS and fn.__name__ != "gemme":
        os.makedirs(RENDUS, exist_ok=True)
        mn, mx = boite_englobante(objs)
        studio(taille=(700, 700), echantillons=32)
        centre = (mn + mx) * 0.5
        camera(centre, max((mx - mn).length, 0.5) * 2.1, (mx - mn).z * 0.35, angle_deg=-30.0, focale=50)
        rendre(os.path.join(RENDUS, "lowpoly_" + fn.__name__ + ".png"))
