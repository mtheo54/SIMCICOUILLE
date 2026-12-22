# Design des personnages et des armures, dans Blender, sans interface :
#   blender -b --factory-startup --python make_personnages.py -- <dossier .glb> [<dossier des rendus>] [designs…]
# designs : magicien guerrier paladin scientifique athlete (tous par défaut).
#
# Les armures sont ajustées sur le vrai corps du personnage (assets/chars/male.gltf / female.gltf) :
# on découpe le maillage en tranches le long de chaque os, on mesure le rayon du corps dans chaque direction,
# puis on construit une coque un peu plus large (plastron, brassards, jambières, manches, robe…).
# Chaque pièce est rattachée à son os : elle suit le personnage quand il bouge. Les pièces sont exportées
# par design dans <dossier>/armures/<design>.glb, un objet par os nommé « <design>__<os> », pour les
# accrocher dans Godot avec des BoneAttachment3D.

import bpy, sys, os, math, random
import numpy as np
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from outils_geo import *

ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = ARGS[0]
NOMS = ("magicien", "guerrier", "paladin", "scientifique", "athlete")
RENDUS = ARGS[1] if len(ARGS) > 1 and ARGS[1] not in NOMS else ""
DESIGNS = [a for a in ARGS[1:] if a in NOMS] or list(NOMS)
RACINE = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
ARSENAL = os.path.join(RACINE, "assets", "arsenal")

CORPS = None      # tableau numpy des sommets du corps (repère du monde, pose de repos)
OS = {}           # os -> (tête, queue)
ARM = None
PIECES = []       # (objet, os)


# ----------------------------------------------------------------------------- chargement

def charger(sexe):
    global CORPS, ARM
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats_arsenal()
    PARTS.clear()
    PIECES.clear()
    bpy.ops.import_scene.gltf(filepath=os.path.join(RACINE, "assets", "chars", "female.gltf" if sexe == "f" else "male.gltf"))
    for o in list(bpy.context.scene.objects):
        if o.type == "MESH" and o.parent is None:
            bpy.data.objects.remove(o)
    ARM = [o for o in bpy.context.scene.objects if o.type == "ARMATURE"][0]
    # l'import applique une animation (accroupi) : on revient à la pose de repos (T-pose)
    ARM.animation_data_clear()
    for pb in ARM.pose.bones:
        pb.matrix_basis = Matrix.Identity(4)
    bpy.context.view_layer.update()
    corps = max([o for o in bpy.context.scene.objects if o.type == "MESH"], key=lambda o: len(o.data.vertices))
    corps.data.materials.clear()
    corps.data.materials.append(M["peau"])
    for o in bpy.context.scene.objects:
        if o.type == "MESH" and o != corps:
            o.data.materials.clear()
            o.data.materials.append(M["cuir_noir"])
    mw = corps.matrix_world
    CORPS = np.array([tuple(mw @ v.co) for v in corps.data.vertices])
    OS.clear()
    for b in ARM.data.bones:
        OS[b.name] = (ARM.matrix_world @ b.head_local, ARM.matrix_world @ b.tail_local)
    return corps


class Os:
    """regroupe les pièces créées dans le bloc et les rattache à un os"""
    def __init__(self, nom):
        self.nom = nom

    def __enter__(self):
        self.debut = len(PARTS)

    def __exit__(self, *a):
        for o in PARTS[self.debut:]:
            PIECES.append((o, self.nom))


# ----------------------------------------------------------------------------- coques ajustées au corps

def _repere(u):
    ref = V((0, 0, 1)) if abs(u.z) < 0.9 else V((0, -1, 0))
    e1 = (ref - u * ref.dot(u)).normalized()
    e2 = u.cross(e1).normalized()
    return e1, e2


def coque(nom, A, B, t0, t1, mat, decal=0.02, n_tr=14, n_ang=28, rmax=0.3, filtre=None, evase=None, cap=False, pas=0.014,
          garder=None, lissage=2, centre_dyn=False):
    """coque autour du corps entre deux points (A → B), de t0 à t1 (fractions de la longueur) ;
    evase(t) : élargissement en plus ; garder(angle) : faux pour ouvrir la coque (dos, devant…) ;
    filtre(x, y, z) -> masque numpy des sommets à prendre en compte"""
    A, B = V(A), V(B)
    u = (B - A)
    L = u.length
    u.normalize()
    e1, e2 = _repere(u)
    q = CORPS - np.array(A)
    su = q @ np.array(u)
    s1 = q @ np.array(e1)
    s2 = q @ np.array(e2)
    masque = np.ones(len(CORPS), bool) if filtre is None else filtre(CORPS[:, 0], CORPS[:, 1], CORPS[:, 2])
    angles = np.linspace(0, math.tau, n_ang, endpoint=False)
    anneaux = []
    precedent = None
    for i in range(n_tr):
        t = lerp(t0, t1, i / max(n_tr - 1, 1))
        s = t * L
        sel = masque & (np.abs(su - s) < pas) & (np.hypot(s1, s2) < rmax)
        if sel.sum() < 6:
            r = precedent if precedent is not None else (np.full(n_ang, 0.05), 0.0, 0.0)
        else:
            a1, a2 = s1[sel], s2[sel]
            cx, cy = (a1.mean(), a2.mean()) if centre_dyn else (0.0, 0.0)
            ang = np.arctan2(a2 - cy, a1 - cx) % math.tau
            rad = np.hypot(a1 - cx, a2 - cy)
            rr = np.zeros(n_ang)
            for k, a in enumerate(angles):
                d = np.abs((ang - a + math.pi) % math.tau - math.pi)
                m = d < (math.pi / n_ang * 1.6)
                rr[k] = rad[m].max() if m.any() else np.nan
            # trous : on interpole entre voisins
            if np.isnan(rr).all():
                rr[:] = 0.05
            idx = np.arange(n_ang)
            ok = ~np.isnan(rr)
            rr = np.interp(idx, idx[ok], rr[ok], period=n_ang)
            for _ in range(lissage):
                rr = (np.roll(rr, 1) + rr * 2 + np.roll(rr, -1)) / 4
            r = (rr, cx, cy)
        precedent = r
        rr, cx, cy = r
        e = evase(t) if evase else 0.0
        anneau = []
        for k, a in enumerate(angles):
            d = rr[k] + decal + e
            anneau.append(A + u * s + e1 * (cx + math.cos(a) * d) + e2 * (cy + math.sin(a) * d))
        anneaux.append(anneau)
    if garder is not None:
        # coque ouverte : on ne garde que les secteurs voulus (loft non fermé)
        keep = [k for k, a in enumerate(angles) if garder(a, e1, e2)]
        anneaux = [[an[k] for k in keep] for an in anneaux]
        return loft(nom, anneaux, mat, cap0=False, cap1=False, closed=False)
    return loft(nom, anneaux, mat, cap0=cap, cap1=cap)


def membre(os_nom):
    a, b = OS[os_nom]
    return a, b


def tete_info():
    h = CORPS[CORPS[:, 2] > OS["Head"][0].z - 0.02]
    centre = V((float(h[:, 0].mean()), float(h[:, 1].mean()), float((h[:, 2].min() + h[:, 2].max()) * 0.5)))
    haut = float(h[:, 2].max())
    devant = float(h[(np.abs(h[:, 0]) < 0.03) & (h[:, 2] < centre.z)][:, 1].min()) if ((np.abs(h[:, 0]) < 0.03) & (h[:, 2] < centre.z)).any() else centre.y - 0.1
    crane = h[h[:, 2] > centre.z - 0.04]
    rayon = float(np.percentile(np.linalg.norm(crane - np.array(centre), axis=1), 92))
    return centre, haut, devant, rayon


def torse(nom, z0, z1, mat, decal=0.025, **kw):
    """coque du tronc entre deux hauteurs (bras exclus)"""
    filtre = lambda x, y, z: ~((np.abs(x) > 0.2) & (z > 1.3))
    return coque(nom, (0, 0, z0), (0, 0, z1), 0.0, 1.0, mat, decal=decal, rmax=0.3, filtre=filtre, centre_dyn=True, **kw)


def sous_tenue(mat_haut, mat_bas, manches=True):
    with Os("spine_02"):
        torse("tunique", 0.93, 1.5, mat_haut, decal=0.014, n_tr=18)
    if manches:
        for c in ("l", "r"):
            with Os("upperarm_" + c):
                a, b = membre("upperarm_" + c)
                coque("manche", a, b, -0.02, 1.0, mat_haut, decal=0.012, rmax=0.12)
            with Os("lowerarm_" + c):
                a, b = membre("lowerarm_" + c)
                coque("manche", a, b, -0.1, 0.95, mat_haut, decal=0.012, rmax=0.1)
    for c in ("l", "r"):
        with Os("thigh_" + c):
            a, b = membre("thigh_" + c)
            coque("jambe", a, b, -0.03, 1.0, mat_bas, decal=0.014, rmax=0.16, filtre=(lambda x, y, z, s=(1 if c == "l" else -1): x * s > 0.005))
        with Os("calf_" + c):
            a, b = membre("calf_" + c)
            coque("jambe", a, b, -0.06, 0.93, mat_bas, decal=0.014, rmax=0.12)
        with Os("foot_" + c):
            a, b = OS["foot_" + c]
            boxm("botte", ((a.x + b.x) / 2, (a.y + b.y) / 2 - 0.01, 0.05), (0.11, 0.27, 0.1), "cuir_noir", bevel=0.03)


# ----------------------------------------------------------------------------- pièces d'armure

def epauliere(c, mat, lames=3, liseret=None):
    a, b = membre("upperarm_" + c)
    s = 1 if c == "l" else -1
    with Os("upperarm_" + c):
        for k in range(lames):
            coque("epauliere", a, b, -0.12 + k * 0.1, 0.12 + k * 0.1, mat, decal=0.045 - k * 0.008 + 0.012, n_tr=6, rmax=0.15,
                  garder=lambda ang, e1, e2: math.sin(ang) * e2.z + math.cos(ang) * e1.z > -0.35, evase=lambda t: 0.02 * t)
        sphere("dome", a + V((s * 0.02, 0, 0.05)), 0.11, mat, sx=1.1, sy=1.0, sz=0.55, n=20)
        if liseret:
            ring("liseret", 0, 0.115, 0.006, liseret, n=32).location = a + V((s * 0.02, 0, 0.05))


def brassard(c, mat, t0=0.3, t1=0.95, decal=0.02):
    with Os("lowerarm_" + c):
        a, b = membre("lowerarm_" + c)
        coque("brassard", a, b, t0, t1, mat, decal=decal, rmax=0.1, n_tr=8, evase=lambda t: 0.012 * t)
        sphere("cubitiere", a, 0.055, mat, n=16)


def gantelet(c, mat):
    with Os("hand_" + c):
        a, b = OS["hand_" + c]
        d = (b - a).normalized()
        boxm("gantelet", a + d * 0.05, (0.11 if abs(d.x) > 0.5 else 0.07, 0.07, 0.04), mat, bevel=0.012)


def jambiere(c, mat, genou=True):
    with Os("calf_" + c):
        a, b = membre("calf_" + c)
        coque("greve", a, b, 0.08, 0.9, mat, decal=0.02, rmax=0.12, n_tr=10)
        if genou:
            sphere("genouillere", a + V((0, -0.06, 0.0)), 0.07, mat, sy=0.7, n=18)
    with Os("thigh_" + c):
        a, b = membre("thigh_" + c)
        s = 1 if c == "l" else -1
        coque("cuissard", a, b, 0.25, 0.92, mat, decal=0.022, rmax=0.16, n_tr=8,
              filtre=(lambda x, y, z, s=s: x * s > 0.005), garder=lambda ang, e1, e2: math.cos(ang) * e1.y + math.sin(ang) * e2.y < 0.3)
    with Os("foot_" + c):
        a, b = OS["foot_" + c]
        boxm("soleret", ((a.x + b.x) / 2, (a.y + b.y) / 2 - 0.01, 0.06), (0.12, 0.28, 0.1), mat, bevel=0.035)


def casque(mat, visiere=True, cimier=None):
    c, haut, devant, r = tete_info()
    with Os("Head"):
        sphere("casque", c + V((0, 0.01, 0.025)), r + 0.03, mat, sz=1.05, n=28)
        if visiere:
            # visière : plaque bombée devant le visage, avec une fente pour les yeux
            pts = [(-0.11, -0.09), (0.11, -0.09), (0.12, 0.02), (0.0, 0.07), (-0.12, 0.02)]
            slab("visiere", pts, 0.02, mat, plane="XZ", offset=0.0, bevel=0.006)
            o = PARTS[-1]
            o.location = V((0, devant - 0.03, c.z - 0.01))
            boxm("fente", (0, devant - 0.045, c.z + 0.02), (0.17, 0.02, 0.018), "cuir_noir", bevel=0.002)
        ring("bordure", 0, r + 0.032, 0.012, "or" if mat != "or" else "acier", n=40).location = c + V((0, 0.01, -0.03))
        if cimier:
            pts = courbe(c + V((0, -0.08, r + 0.02)), c + V((0, 0.05, r + 0.16)), c + V((0, 0.2, r - 0.05)), n=20)
            sweep("cimier", pts, [(-1, -0.3), (1, -0.3), (1, 0.3), (-1, 0.3)], cimier, scale=lambda t: (0.03 * (1 - t * 0.5), 0.012), up=V((1, 0, 0)))


def tassettes(mat, z=0.95, n=5, longueur=0.2):
    with Os("pelvis"):
        for k in range(n):
            a = math.radians(-65 + k * 130 / (n - 1)) - math.pi / 2
            p = V((math.cos(a) * 0.2, math.sin(a) * 0.15, z - longueur / 2))
            boxm("tassette", p, (0.09, 0.015, longueur), mat, rot=(0.12, 0, a + math.pi / 2), bevel=0.006)


def cape(mat, longueur=1.25):
    with Os("spine_03"):
        rings = []
        for i in range(12):
            t = i / 11
            z = 1.5 - t * longueur
            w = 0.24 + 0.16 * t
            y = 0.17 + 0.1 * t
            rings.append([V((x, y + 0.04 * math.cos(x * 9) + 0.0 * x, z)) for x in np.linspace(-w, w, 14)])
        loft("cape", rings, mat, cap0=False, cap1=False, closed=False)


# ----------------------------------------------------------------------------- designs

def d_magicien():
    charger("m")
    sous_tenue("tissu_gris", "tissu_gris", manches=False)
    c, haut, devant, r = tete_info()
    with Os("spine_03"):
        torse("robe_haut", 1.0, 1.55, "tissu_gris", decal=0.03, n_tr=12)
        torse("etole", 1.38, 1.56, "tissu_bleu", decal=0.05, n_tr=6, evase=lambda t: 0.02 * (1 - t))
    with Os("pelvis"):
        # jupe de la robe : ellipses qui s'évasent jusqu'aux chevilles, ourlet ondulé
        rings = []
        for i in range(16):
            t = i / 15
            z = 1.02 - t * 0.98
            rx, ry = lerp(0.2, 0.44, t ** 0.8), lerp(0.16, 0.36, t ** 0.8)
            ring_ = []
            for k in range(40):
                a = k / 40 * math.tau
                onde = 0.025 * t * math.sin(a * 7 + 1.3)
                ring_.append(V((math.cos(a) * (rx + onde), math.sin(a) * (ry + onde) + 0.02, z + (0.03 * t * math.sin(a * 5) if i == 15 else 0))))
            rings.append(ring_)
        loft("robe_bas", rings, "tissu_gris", cap0=False, cap1=False)
        ring("ceinture", 0, 0.205, 0.03, "cuir_brun", n=40).location = (0, 0.02, 1.02)
        boxm("boucle", (0, -0.17, 1.02), (0.06, 0.02, 0.05), "argent", bevel=0.005)
        sweep("cordon", courbe((0.05, -0.17, 0.99), (0.08, -0.2, 0.8), (0.06, -0.18, 0.62), n=12), round_sec(6), "cuir_brun", scale=lambda t: (0.008, 0.008))
    for cote in ("l", "r"):
        with Os("upperarm_" + cote):
            a, b = membre("upperarm_" + cote)
            coque("manche", a, b, -0.05, 1.0, "tissu_gris", decal=0.025, rmax=0.13, n_tr=8)
        with Os("lowerarm_" + cote):
            a, b = membre("lowerarm_" + cote)
            coque("manche", a, b, -0.12, 0.92, "tissu_gris", decal=0.03, rmax=0.1, n_tr=10, evase=lambda t: 0.055 * t * t)
    with Os("Head"):
        # chapeau pointu à large bord, pointe affaissée
        revolve("bord", [(0.08, 0.0), (0.3, -0.035), (0.34, -0.05), (0.3, -0.03), (0.08, 0.012)], "tissu_gris", n=48, at=c + V((0, 0.01, r * 0.55)))
        pointe = courbe(c + V((0, 0.01, r * 0.55)), c + V((0, 0.06, r * 0.55 + 0.42)), c + V((0, 0.28, r * 0.55 + 0.38)), n=24)
        sweep("chapeau", pointe, round_sec(20), "tissu_gris", scale=lambda t: ((1 - t) * 0.13 + 0.006, (1 - t) * 0.13 + 0.006))
        ring("ruban", 0, 0.128, 0.018, "tissu_bleu", n=40).location = c + V((0, 0.01, r * 0.62))
        # longue barbe blanche
        barbe = courbe(V((0, devant + 0.03, c.z - 0.06)), V((0, devant - 0.04, c.z - 0.28)), V((0, devant + 0.02, c.z - 0.55)), n=20)
        sweep("barbe", barbe, round_sec(16), "tissu_blanc", scale=lambda t: (0.11 * (1 - t) ** 0.6 + 0.015, 0.06 * (1 - t) + 0.012))
        for s in (-1, 1):
            sweep("moustache", courbe(V((0, devant - 0.005, c.z - 0.035)), V((s * 0.05, devant - 0.01, c.z - 0.05)), V((s * 0.07, devant + 0.0, c.z - 0.11)), n=10),
                  round_sec(8), "tissu_blanc", scale=lambda t: (0.014 * (1 - t) + 0.004, 0.01))
            sphere("sourcil", (s * 0.035, devant + 0.012, c.z + 0.04), 0.022, "tissu_blanc", sz=0.45, sy=0.6, n=10)
    return {"main": ("batons", "baton_gandalf"), "pose": "baton"}


def d_guerrier():
    charger("m")
    sous_tenue("tissu_rouge", "cuir_brun")
    with Os("spine_03"):
        torse("plastron", 1.08, 1.52, "acier", decal=0.04, n_tr=14, evase=lambda t: 0.012 * math.sin(t * math.pi))
        ring("gorgerin", 0, 0.085, 0.03, "acier", n=32).location = (0, 0.02, 1.53)
        sphere("blason", (0, -0.165, 1.36), 0.06, "or", sy=0.25, n=16)
    with Os("spine_01"):
        for k in range(3):
            torse("lame", 0.97 + k * 0.05, 1.03 + k * 0.05, "acier", decal=0.035 + k * 0.004, n_tr=3)
    tassettes("acier")
    cape("tissu_rouge")
    for c in ("l", "r"):
        epauliere(c, "acier", liseret="or")
        brassard(c, "acier")
        gantelet(c, "acier")
        jambiere(c, "acier")
    casque("acier", visiere=True, cimier="tissu_rouge")
    return {"main": ("weapons", "epee_fournaise"), "pose": "epee"}


def d_paladin():
    charger("m")
    sous_tenue("tissu_blanc", "cuir_noir")
    with Os("spine_03"):
        torse("plastron", 1.08, 1.52, "acier_noir", decal=0.04, n_tr=14, evase=lambda t: 0.012 * math.sin(t * math.pi))
        ring("gorgerin", 0, 0.085, 0.03, "or", n=32).location = (0, 0.02, 1.53)
        cristal("coeur", (0, -0.18, 1.36), 0.04, 0.12, mat="cristal")
        sphere("lueur", (0, -0.17, 1.36), 0.02, "lueur_bleu", n=10)
        for k in range(6):
            a = k / 6 * math.tau
            boxm("rune", (math.cos(a) * 0.075, -0.17, 1.36 + math.sin(a) * 0.075), (0.02, 0.01, 0.028), "lueur_bleu", rot=(0, -a, 0), bevel=0.002)
    with Os("pelvis"):
        # tabard blanc devant et derrière
        for s in (-1, 1):
            slab("tabard", [(-0.13, 0.0), (0.13, 0.0), (0.1, -0.5), (0.0, -0.56), (-0.1, -0.5)], 0.01, "tissu_blanc", plane="XZ", offset=0.0, bevel=0.003)
            o = PARTS[-1]
            o.location = (0, s * 0.17, 1.0)
            # soleil runique brodé d'or
            sphere("soleil", (0, s * 0.178, 0.8), 0.04, "or", sy=0.15, n=16)
            for k in range(8):
                a = k / 8 * math.tau
                boxm("rayon", (math.cos(a) * 0.07, s * 0.178, 0.8 + math.sin(a) * 0.07), (0.045, 0.005, 0.012), "or", rot=(0, -a, 0), bevel=0.001)
    tassettes("acier_noir", n=4)
    for c in ("l", "r"):
        epauliere(c, "acier_noir", lames=3, liseret="lueur_bleu")
        brassard(c, "acier_noir")
        gantelet(c, "or")
        jambiere(c, "acier_noir")
    casque("acier_noir", visiere=False, cimier="or")
    cape("tissu_bleu", longueur=1.3)
    return {"main": ("batons", "baton_runique"), "pose": "baton"}


def d_scientifique():
    charger("f")
    sous_tenue("tissu_bleu", "polymere")
    c, haut, devant, r = tete_info()
    with Os("spine_03"):
        torse("blouse_haut", 0.98, 1.52, "tissu_blanc", decal=0.03, n_tr=14,
              garder=lambda ang, e1, e2: not (abs(math.atan2(math.sin(ang) * e2.y + math.cos(ang) * e1.y, math.sin(ang) * e2.x + math.cos(ang) * e1.x) + math.pi / 2) < 0.22))
    with Os("pelvis"):
        rings = []
        for i in range(10):
            t = i / 9
            z = 0.99 - t * 0.48
            rx, ry = lerp(0.19, 0.27, t), lerp(0.15, 0.22, t)
            rings.append([V((math.cos(a) * rx, math.sin(a) * ry + 0.02, z)) for a in np.linspace(-math.pi / 2 + 0.35, 1.5 * math.pi - 0.35, 30)])
        loft("blouse_bas", rings, "tissu_blanc", cap0=False, cap1=False, closed=False)
        ring("ceinture", 0, 0.19, 0.02, "cuir_noir", n=36).location = (0, 0.02, 1.0)
        for k in range(4):
            a = math.radians(200 + k * 22)
            p = V((math.cos(a) * 0.21, math.sin(a) * 0.17 + 0.02, 0.97))
            revolve("fiole", [(0.0, -0.05), (0.018, -0.045), (0.018, 0.02), (0.008, 0.03), (0.008, 0.05)], "cristal", n=12, at=p)
            revolve("liquide", [(0.0, -0.045), (0.015, -0.04), (0.015, 0.0)], ["lueur_vert", "lueur_cyan", "lueur_violet", "lueur_orange"][k], n=12, at=p)
    with Os("spine_02"):
        revolve("reservoir", [(0.0, 1.06), (0.07, 1.08), (0.075, 1.42), (0.0, 1.46)], "acier", n=24, at=V((0, 0.2, 0)))
        revolve("verre", [(0.06, 1.15), (0.062, 1.35)], "cristal", n=24, at=V((0, 0.2, 0)))
        revolve("fluide", [(0.0, 1.16), (0.05, 1.16), (0.05, 1.33), (0.0, 1.33)], "lueur_cyan", n=20, at=V((0, 0.2, 0)))
        sweep("tuyau", courbe((0.05, 0.2, 1.42), (0.22, 0.1, 1.5), (0.28, 0.06, 1.42), n=16), round_sec(8), "polymere", scale=lambda t: (0.014, 0.014))
    for cote in ("l", "r"):
        with Os("upperarm_" + cote):
            a, b = membre("upperarm_" + cote)
            coque("manche", a, b, -0.05, 1.0, "tissu_blanc", decal=0.022, rmax=0.12, n_tr=8)
        with Os("lowerarm_" + cote):
            a, b = membre("lowerarm_" + cote)
            coque("manche", a, b, -0.1, 0.7, "tissu_blanc", decal=0.022, rmax=0.1, n_tr=8)
            coque("gant", a, b, 0.72, 1.0, "polymere", decal=0.012, rmax=0.1, n_tr=4)
    with Os("Head"):
        # cheveux courts (casque de cheveux à l'arrière et au-dessus) et lunettes de laboratoire relevées sur le front
        coque("cheveux", (c.x, c.y, c.z - 0.13), (c.x, c.y, haut + 0.02), 0.2, 1.0, "cuir_brun", decal=0.015, rmax=0.2, n_tr=10,
              garder=lambda ang, e1, e2: (math.cos(ang) * e1.y + math.sin(ang) * e2.y) > -0.25)
        for s in (-1, 1):
            o = ring("lunette", 0, 0.032, 0.012, "acier_noir", n=24, axis="Y", at=V((s * 0.045, devant - 0.0, c.z + 0.075)))
            sphere("verre", (s * 0.045, devant - 0.008, c.z + 0.075), 0.03, "lueur_cyan", sy=0.3, n=12)
        ring("sangle", 0, r * 0.93, 0.01, "polymere", n=40).location = (c.x, c.y + 0.005, c.z + 0.07)
    return {"main": ("flingues", "blaster_arcane"), "pose": "arme"}


def d_athlete():
    charger("f")
    sous_tenue("tissu_vert", "polymere", manches=False)
    c, haut, devant, r = tete_info()
    for cote in ("l", "r"):
        brassard(cote, "cuir_brun", t0=0.4, t1=0.9, decal=0.014)
        with Os("calf_" + cote):
            a, b = membre("calf_" + cote)
            coque("protege_tibia", a, b, 0.1, 0.7, "cuir_brun", decal=0.016, rmax=0.12, n_tr=6,
                  garder=lambda ang, e1, e2: math.cos(ang) * e1.y + math.sin(ang) * e2.y < 0.2)
            sphere("genouillere", a + V((0, -0.06, 0.0)), 0.06, "polymere", sy=0.7, n=16)
    epauliere("l", "cuir_brun", lames=2)
    with Os("spine_03"):
        sweep("bandouliere", courbe((0.17, -0.1, 1.5), (0.0, -0.19, 1.25), (-0.18, -0.12, 1.02), n=16), [(-1, -0.2), (1, -0.2), (1, 0.2), (-1, 0.2)], "cuir_brun",
              scale=lambda t: (0.03, 0.01), up=V((0, -1, 0)))
        sweep("bandouliere_dos", courbe((0.17, 0.12, 1.5), (0.0, 0.2, 1.25), (-0.18, 0.13, 1.02), n=16), [(-1, -0.2), (1, -0.2), (1, 0.2), (-1, 0.2)], "cuir_brun",
              scale=lambda t: (0.03, 0.01), up=V((0, 1, 0)))
    with Os("Head"):
        ring("bandeau", 0, r * 0.95, 0.02, "tissu_rouge", n=40).location = (c.x, c.y + 0.0, c.z + 0.04)
        sweep("queue_bandeau", courbe((c.x, c.y + r * 0.9, c.z + 0.04), (c.x + 0.05, c.y + r + 0.12, c.z - 0.05), (c.x - 0.03, c.y + r + 0.15, c.z - 0.2), n=12),
              [(-1, -0.15), (1, -0.15), (1, 0.15), (-1, 0.15)], "tissu_rouge", scale=lambda t: (0.02, 0.008), up=V((1, 0, 0)))
        coque("cheveux", (c.x, c.y, c.z - 0.13), (c.x, c.y, haut + 0.02), 0.25, 1.0, "bois_sombre", decal=0.012, rmax=0.2, n_tr=10,
              garder=lambda ang, e1, e2: (math.cos(ang) * e1.y + math.sin(ang) * e2.y) > -0.3)
        sweep("couette", courbe((c.x, c.y + r * 0.85, c.z + 0.05), (c.x, c.y + r + 0.12, c.z - 0.05), (c.x, c.y + r + 0.05, c.z - 0.3), n=14), round_sec(10),
              "bois_sombre", scale=lambda t: (0.045 * (1 - t) + 0.01, 0.04 * (1 - t) + 0.01))
    return {"main": None, "pose": "libre"}


# ----------------------------------------------------------------------------- pose, armes, export, rendu

def tourner_os(nom, angle_deg, axe):
    pb = ARM.pose.bones[nom]
    m = pb.matrix.copy()
    t = m.to_translation()
    R = Matrix.Translation(t) @ Matrix.Rotation(math.radians(angle_deg), 4, axe) @ Matrix.Translation(-t)
    pb.matrix = R @ m
    bpy.context.view_layer.update()


def poser(genre):
    # bras le long du corps, coudes un peu pliés ; le bras droit tient l'objet
    tourner_os("upperarm_l", 70, "Y")
    tourner_os("upperarm_r", -70, "Y")
    tourner_os("lowerarm_l", -12, "X")
    if genre == "baton":
        tourner_os("upperarm_r", -25, "X")
        tourner_os("lowerarm_r", -55, "X")
    elif genre in ("epee", "arme"):
        tourner_os("upperarm_r", -20, "X")
        tourner_os("lowerarm_r", -75, "X")
    else:
        tourner_os("lowerarm_r", -12, "X")


def main_monde():
    pb = ARM.pose.bones["hand_r"]
    return ARM.matrix_world @ pb.matrix


def prendre(spec, genre):
    if not spec:
        return None
    dossier, nom = spec
    chemin = os.path.join(RACINE, "assets", dossier, nom + ".glb") if dossier == "weapons" else os.path.join(ARSENAL, dossier, nom + ".glb")
    avant = set(bpy.context.scene.objects)
    bpy.ops.import_scene.gltf(filepath=chemin)
    objs = [o for o in bpy.context.scene.objects if o not in avant and o.type == "MESH"]
    o = objs[0]
    mn, mx = boite_englobante([o])
    mh = main_monde()
    p = mh.to_translation() + (mh.to_3x3() @ V((0, 0.04, 0)))
    if genre == "baton":
        # debout, la main serre le bâton aux deux tiers
        o.rotation_euler = (math.radians(-6), math.radians(4), 0)
        o.location = V((p.x - 0.02, p.y - 0.03, p.z - 1.05))
    elif genre == "epee":
        # lame pointée vers l'avant et le haut, poignée dans la main
        longueur = mx.z - mn.z
        o.rotation_euler = (math.radians(55), 0, 0)
        bpy.context.view_layer.update()
        q = o.matrix_world.to_3x3() @ V((0, 0, mn.z + longueur * 0.08))
        o.location = p - q
    else:
        # arme à feu : canon vers l'avant (−Y)
        o.rotation_euler = (0, 0, math.radians(-90))
        o.location = p + V((0, -0.02, 0.03))
    bpy.context.view_layer.update()
    mw = o.matrix_world.copy()
    o.parent = ARM
    o.parent_type = "BONE"
    o.parent_bone = "hand_r"
    o.matrix_world = mw
    return o


def assembler_et_exporter(nom):
    """une pièce par os, rattachée à son os ; export des pièces seules (sans le corps)"""
    par_os = {}
    for o, b in PIECES:
        par_os.setdefault(b, []).append(o)
    objets = []
    for b, objs in par_os.items():
        bpy.ops.object.select_all(action="DESELECT")
        for o in objs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        if len(objs) > 1:
            bpy.ops.object.join()
        o = bpy.context.active_object
        o.name = "%s__%s" % (nom, b)
        objets.append(o)
    PARTS.clear()
    dossier = os.path.join(OUT, "armures")
    os.makedirs(dossier, exist_ok=True)
    exporter(objets, os.path.join(dossier, nom + ".glb"))
    for o in objets:
        mw = o.matrix_world.copy()
        b = o.name.split("__")[1]
        o.parent = ARM
        o.parent_type = "BONE"
        o.parent_bone = b
        o.matrix_world = mw
    n = sum(len(o.data.polygons) for o in objets)
    print("DESIGN", nom, len(objets), "pièces", n, "faces")
    return objets


for nom in DESIGNS:
    info = globals()["d_" + nom]()
    assembler_et_exporter(nom)
    if RENDUS:
        os.makedirs(RENDUS, exist_ok=True)
        poser(info["pose"])
        prendre(info["main"], info["pose"])
        studio(taille=(720, 1000), echantillons=48)
        camera(V((0, 0, 1.0)), 3.6, 0.35, angle_deg=-28.0, focale=55)
        rendre(os.path.join(RENDUS, "perso_" + nom + ".png"))
        camera(V((0, 0, 1.0)), 3.6, 0.35, angle_deg=150.0, focale=55)
        rendre(os.path.join(RENDUS, "perso_" + nom + "_dos.png"))
