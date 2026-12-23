# Base commune du style low poly (bestiaire, monde) : matériaux aux couleurs franches, primitives à facettes
# plates et pièces à pivot. Importé par make_lowpoly.py et make_monde.py.

import bpy, bmesh, sys, os, math, random
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from outils_geo import *

COULEURS = {
    "lp_vert": (0.32, 0.72, 0.22), "lp_vert_fonce": (0.12, 0.38, 0.12), "lp_rouge": (0.85, 0.16, 0.12),
    "lp_creme": (0.95, 0.88, 0.7), "lp_brun": (0.45, 0.26, 0.12), "lp_bleu": (0.18, 0.38, 0.9), "lp_bleu_nuit": (0.1, 0.12, 0.35),
    "lp_violet": (0.5, 0.22, 0.75), "lp_rose": (0.95, 0.5, 0.65), "lp_jaune": (1.0, 0.8, 0.15), "lp_blanc": (0.95, 0.95, 0.95),
    "lp_noir": (0.04, 0.04, 0.05), "lp_gris": (0.45, 0.47, 0.52), "lp_peau": (0.95, 0.72, 0.55), "lp_orange": (1.0, 0.5, 0.1),
    "lp_cyan": (0.3, 0.9, 1.0),
    "lp_encre": (0.012, 0.012, 0.016), "lp_encre_c": (0.05, 0.05, 0.065), "lp_sable": (0.82, 0.62, 0.36), "lp_glace": (0.62, 0.82, 0.95),
    "lp_ecorce": (0.3, 0.19, 0.11), "lp_ecorce_f": (0.16, 0.1, 0.07), "lp_feuille": (0.2, 0.55, 0.16), "lp_automne": (0.85, 0.36, 0.08),
    "lp_boue": (0.36, 0.42, 0.16), "lp_os": (0.86, 0.82, 0.68), "lp_or": (0.95, 0.66, 0.12),
}
LUEURS = {"lp_oeil": (1.0, 0.95, 0.4), "lp_magie": (0.4, 0.85, 1.0), "lp_cristal": (0.65, 0.4, 1.0), "lp_braise": (1.0, 0.4, 0.1),
          "lp_rubis": (1.0, 0.05, 0.08), "lp_lave": (1.0, 0.28, 0.02), "lp_follet": (0.25, 0.95, 0.85), "lp_acide": (0.6, 1.0, 0.1)}

FORCE = {"lp_follet": 0.55, "lp_lave": 0.8, "lp_rubis": 1.6, "lp_acide": 0.5}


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
        b.inputs["Emission Strength"].default_value = FORCE.get(k, 3.0)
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
    """tout ce qui est créé dans le bloc forme une pièce, dont l'origine est posée sur le pivot ;
    porteur : nom d'une pièce déjà faite qui l'emmène (l'avant-bras suit le bras)"""
    def __init__(self, nom, pivot, porteur=""):
        self.nom, self.pivot, self.porteur = nom, V(pivot), porteur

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
        if self.porteur:
            bpy.context.view_layer.update()
            o.parent = PIECES[self.porteur]
            o.matrix_parent_inverse = PIECES[self.porteur].matrix_world.inverted()




def produire(creatures, dossier, rendus="", sans_rendu=()):
    """fabrique chaque créature (variable SEUL : seulement celles-là), l'exporte et, au besoin, en fait un rendu"""
    os.makedirs(dossier, exist_ok=True)
    for fn in creatures:
        if os.environ.get("SEUL") and fn.__name__ not in os.environ["SEUL"].split(","):
            continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        mats_lp()
        PARTS.clear()
        PIECES.clear()
        fn()
        objs = list(PIECES.values())
        exporter(objs, os.path.join(dossier, fn.__name__ + ".glb"))
        print("LOWPOLY", fn.__name__, len(objs), "pièces", sum(len(o.data.polygons) for o in objs), "faces")
        if rendus and fn.__name__ not in sans_rendu:
            os.makedirs(rendus, exist_ok=True)
            mn, mx = boite_englobante(objs)
            studio(taille=(500, 500), echantillons=8)
            centre = (mn + mx) * 0.5
            camera(centre, max((mx - mn).length, 0.5) * 2.1, (mx - mn).z * 0.35, angle_deg=-30.0, focale=50)
            rendre(os.path.join(rendus, "lowpoly_" + fn.__name__ + ".png"))
