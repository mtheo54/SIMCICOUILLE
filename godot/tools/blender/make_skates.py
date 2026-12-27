# Les skates personnalisés, un par classe (le conducteur roule sur son train : make_train.py).
# Usage : blender -b --factory-startup --python make_skates.py -- <godot/assets/monde>      SEUL=grimoire,jet pour n'en refaire que certains
# L'avant regarde -Y (= +Z dans Godot), origine au sol sous le milieu. Les pièces « roue_N » restent séparées : le jeu les fait tourner.
# La hauteur où se posent les pieds est dans skate.gd (PONTS) : la changer ici, c'est la changer là-bas.
import bpy, bmesh, sys, os, math
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from lowpoly_base import *

OUT = sys.argv[sys.argv.index("--") + 1]
SEUL = set(os.environ.get("SEUL", "").split(",")) - {""}

C = {
    "k_menthe": (0.22, 0.70, 0.58), "k_menthe_f": (0.10, 0.42, 0.35), "k_creme": (0.92, 0.85, 0.68), "k_ivoire": (0.93, 0.89, 0.80),
    "k_cuir": (0.40, 0.18, 0.08), "k_cuir_f": (0.22, 0.09, 0.05), "k_noir": (0.045, 0.045, 0.06), "k_gris": (0.22, 0.24, 0.29),
    "k_acier": (0.50, 0.54, 0.61), "k_chrome": (0.80, 0.84, 0.90), "k_marine": (0.10, 0.17, 0.40), "k_violet": (0.36, 0.12, 0.62),
    "k_violet_f": (0.17, 0.06, 0.33), "k_rouge": (0.80, 0.08, 0.10), "k_rouge_f": (0.42, 0.03, 0.06), "k_blanc": (0.95, 0.95, 0.97),
    "k_rose": (1.0, 0.42, 0.58), "k_rose_c": (1.0, 0.70, 0.78), "k_or": (1.0, 0.66, 0.10), "k_or_f": (0.72, 0.38, 0.04), "k_jaune": (1.0, 0.72, 0.05),
    "k_orange": (0.98, 0.38, 0.05), "k_bois": (0.55, 0.31, 0.14), "k_bois_c": (0.80, 0.56, 0.30), "k_ecorce": (0.26, 0.14, 0.07),
    "k_vert": (0.22, 0.52, 0.16), "k_vert_c": (0.50, 0.76, 0.22), "k_bleu": (0.12, 0.40, 0.95), "k_turquoise": (0.05, 0.72, 0.66),
    "k_vitre": (0.10, 0.24, 0.40), "k_corde": (0.80, 0.66, 0.40), "k_givre": (0.70, 0.90, 1.0),
}
E = {"k_phare": (1.0, 0.88, 0.55, 0.9), "k_cyan_em": (0.15, 0.85, 1.0, 1.3), "k_bleu_em": (0.10, 0.35, 1.0, 1.4), "k_rouge_em": (1.0, 0.08, 0.06, 1.2),
     "k_or_em": (1.0, 0.66, 0.12, 0.9), "k_violet_em": (0.66, 0.25, 1.0, 1.4), "k_orange_em": (1.0, 0.36, 0.04, 1.2), "k_feu": (1.0, 0.45, 0.08, 1.5)}


def mats():
    for k, c in list(C.items()) + [(k, c[:3]) for k, c in E.items()]:
        m = bpy.data.materials.new(k)
        m.use_nodes = True
        b = m.node_tree.nodes.get("Principled BSDF")
        b.inputs["Base Color"].default_value = (*c, 1)
        b.inputs["Roughness"].default_value = 0.5
        if k in E:
            b.inputs["Emission Color"].default_value = (*c, 1)
            b.inputs["Emission Strength"].default_value = E[k][3]
        M[k] = m


# ---------------------------------------------------------------- formes

def _f(bm, mat):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return new_obj("p", bm, mat, smooth=False)


def _tourne(bm, rot, c):
    R = Matrix.Rotation(rot[2], 4, "Z") @ Matrix.Rotation(rot[1], 4, "Y") @ Matrix.Rotation(rot[0], 4, "X")
    for v in bm.verts:
        v.co = (R @ v.co) + V(c)


def decoupe(pts, a, b, mat, axe="z", biseau=0.0, rot=(0, 0, 0), c=(0, 0, 0), courbe=None):
    """contour plein, épais de a à b le long de l'axe. axe x : points (y, z) ; axe y : points (x, z) ; axe z : points (x, y)"""
    bm = bmesh.new()
    def pos(p, h):
        return {"x": (h, p[0], p[1]), "y": (p[0], h, p[1]), "z": (p[0], p[1], h)}[axe]
    bas = [bm.verts.new(pos(p, a)) for p in pts]
    hau = [bm.verts.new(pos(p, b)) for p in pts]
    bm.faces.new(bas)
    bm.faces.new(list(reversed(hau)))
    for i in range(len(pts)):
        j = (i + 1) % len(pts)
        bm.faces.new((bas[i], bas[j], hau[j], hau[i]))
    if biseau:
        ar = [e for e in bm.edges if (e.verts[0] in bas) == (e.verts[1] in bas)]
        bmesh.ops.bevel(bm, geom=ar, offset=biseau, segments=1, affect="EDGES", clamp_overlap=True)
    if courbe:                                  # on recoupe en bandes avant de plier, sinon les grandes faces se tordent
        for d, pas in {"x": [], "y": [(0, 0.08), (2, 0.12)], "z": [(1, 0.09), (0, 0.11)]}[axe]:
            xs = [v.co[d] for v in bm.verts]
            q = math.floor(min(xs) / pas) + 1
            while q * pas < max(xs) - 0.001:
                n_ = V([1.0 if i == d else 0.0 for i in range(3)])
                bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=n_ * (q * pas + 0.0007), plane_no=n_)
                q += 1
        for v in bm.verts:
            v.co = V(courbe(v.co.x, v.co.y, v.co.z))
    _tourne(bm, rot, c)
    return _f(bm, mat)


def pave(c, s, mat, b=0.02, rot=(0, 0, 0)):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = V((v.co.x * s[0], v.co.y * s[1], v.co.z * s[2]))
    if b:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=b, segments=1, affect="EDGES", clamp_overlap=True)
    _tourne(bm, rot, c)
    return _f(bm, mat)


def fuseau(secs, mat, n=12, p=2.0, axe="y", bas=None):
    """corps galbé : sections (position le long de l'axe, demi-largeur, demi-hauteur, centre z[, centre x]) ; p > 2 : plus carré ; bas : coupe plate"""
    bm = bmesh.new()
    lignes = []
    for s in secs:
        y, rx, rz, cz = s[:4]
        cx = s[4] if len(s) > 4 else 0.0
        l = []
        for i in range(n):
            t = math.tau * (i + 0.5) / n
            ct, st = math.cos(t), math.sin(t)
            x = cx + rx * math.copysign(abs(ct) ** (2.0 / p), ct)
            z = cz + rz * math.copysign(abs(st) ** (2.0 / p), st)
            if bas is not None:
                z = max(z, bas)
            l.append(bm.verts.new((x, y, z) if axe == "y" else (y, x, z)))
        lignes.append(l)
    for a, b in zip(lignes, lignes[1:]):
        for k in range(n):
            bm.faces.new((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]))
    bm.faces.new(lignes[0])
    bm.faces.new(list(reversed(lignes[-1])))
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=0.0004)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges[:], dist=0.0004)
    return _f(bm, mat)


def chemin(pts, r, mat, n=8, ferme=False, plat=1.0):
    """tuyau qui suit des points ; r : rayon ou liste de rayons"""
    pts = [V(p) for p in pts]
    N = len(pts)
    rs = r if isinstance(r, (list, tuple)) else [r] * N
    bm = bmesh.new()
    lignes = []
    u = None
    for i, p in enumerate(pts):
        if ferme:
            d = (pts[(i + 1) % N] - pts[i - 1]).normalized()
        else:
            d = (pts[min(i + 1, N - 1)] - pts[max(i - 1, 0)]).normalized()
        if u is None:
            u = V((0, 0, 1)) if abs(d.z) < 0.9 else V((0, 1, 0))
        u = (u - d * u.dot(d)).normalized()
        w = d.cross(u)
        lignes.append([bm.verts.new(p + (u * math.cos(math.tau * k / n) * plat + w * math.sin(math.tau * k / n)) * rs[i]) for k in range(n)])
    paires = list(zip(lignes, lignes[1:])) + ([(lignes[-1], lignes[0])] if ferme else [])
    for a, b in paires:
        for k in range(n):
            bm.faces.new((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]))
    if not ferme:
        bm.faces.new(lignes[0])
        bm.faces.new(list(reversed(lignes[-1])))
    return _f(bm, mat)


def disque(a, b, r, mat, n=16, r2=None):
    return lp_cone("p", a, b, r, mat, n=n, r2=r if r2 is None else r2)


def boule(c, r, mat, sx=1, sy=1, sz=1, sub=2):
    return lp_boule("p", c, r, mat, sx=sx, sy=sy, sz=sz, sub=sub)


def rond(cx, cy, r, n=16, a0=0.0, a1=math.tau, bout=False):
    m = n if a1 - a0 >= math.tau - 0.001 else n - 1
    return [(cx + r * math.cos(a0 + (a1 - a0) * i / m), cy + r * math.sin(a0 + (a1 - a0) * i / m)) for i in range(n)]


def arrondi(l, L, r, n=5, cx=0.0, cy=0.0):
    """rectangle l x L aux coins ronds"""
    p = []
    for sx, sy, a in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        for i in range(n):
            t = math.radians(a + 90.0 * i / (n - 1))
            p.append((cx + sx * (l / 2 - r) + r * math.cos(t), cy + sy * (L / 2 - r) + r * math.sin(t)))
    return p


def etoile(cx, cy, r, k=0.45, n=5, a=-90):
    return [(cx + (r if i % 2 == 0 else r * k) * math.cos(math.radians(a + 180.0 * i / n)), cy + (r if i % 2 == 0 else r * k) * math.sin(math.radians(a + 180.0 * i / n))) for i in range(2 * n)]


def couronne(cx, cy, r, ep, z0, z1, mat, a0=0.0, a1=360.0, n=20):
    """anneau plat, ou arc, posé à l'horizontale"""
    A0, A1 = math.radians(a0), math.radians(a1)
    if a1 - a0 >= 360:
        for k in range(2):
            m = math.pi
            decoupe(rond(cx, cy, r, n // 2, k * m, (k + 1) * m) + list(reversed(rond(cx, cy, r - ep, n // 2, k * m, (k + 1) * m))), z0, z1, mat)
    else:
        decoupe(rond(cx, cy, r, n, A0, A1) + list(reversed(rond(cx, cy, r - ep, n, A0, A1))), z0, z1, mat)


def pneu(x, y, z, r, large, mat):
    """pneu aux flancs arrondis, couché sur l'axe x"""
    prof = [(-0.5, 0.70), (-0.5, 0.88), (-0.30, 1.0), (0.30, 1.0), (0.5, 0.88), (0.5, 0.70)]
    bm = bmesh.new()
    n = 20
    ls = [[bm.verts.new((x + a * large, y + b * r * math.cos(math.tau * i / n), z + b * r * math.sin(math.tau * i / n))) for a, b in prof] for i in range(n)]
    for i in range(n):
        a, b = ls[i], ls[(i + 1) % n]
        for k in range(6):
            bm.faces.new((a[k], a[(k + 1) % 6], b[(k + 1) % 6], b[k]))
    return _f(bm, mat)


def essieu(i, y, z, r, xs, large, gomme="k_noir", jante="k_chrome", rayons=5, moyeu=None, flanc=None):
    """les roues d'un même axe, en une pièce qui tourne"""
    with Piece("roue_%d" % i, (0, y, z)):
        for x in xs:
            pneu(x, y, z, r, large, gomme)
            if flanc:
                for s in (-1, 1):
                    pneu(x + s * large * 0.5, y, z, r * 0.86, large * 0.08, flanc)
            pneu(x, y, z, r * 0.72, large * 0.9, jante)
            disque((x - large * 0.52, y, z), (x + large * 0.52, y, z), r * 0.2, moyeu or jante, n=8)
            for k in range(rayons):
                a = math.tau * k / rayons
                pave((x, y + math.cos(a) * r * 0.36, z + math.sin(a) * r * 0.36), (large * 0.5, r * 0.62, r * 0.13), jante, b=0.0, rot=(a, 0, 0))


def petites_roues(mat, moyeu, z=0.062, xs=(-0.15, 0.15), ys=(-0.33, 0.33), r=0.062, axe="k_acier", haut_=0.12):
    """les quatre roues d'une planche, avec leurs trucks"""
    for i, y in enumerate(ys):
        pave((0, y, haut_), (0.13, 0.17, 0.02), axe, b=0.006)
        pave((0, y, (haut_ + z) / 2), (0.07, 0.08, haut_ - z), axe, b=0.012)
        chemin([(xs[0], y, z), (xs[1], y, z)], 0.014, axe, n=8)
        with Piece("roue_%d" % i, (0, y, z)):
            for x in xs:
                s = 1 if x > 0 else -1
                fuseau([(x - 0.036, r * 0.86, r * 0.86, z, y), (x - 0.022, r, r, z, y), (x + 0.022, r, r, z, y), (x + 0.036, r * 0.86, r * 0.86, z, y)], mat, n=14, axe="x")
                disque((x + s * 0.034, y, z), (x + s * 0.043, y, z), r * 0.55, moyeu, n=10)
                for k in range(5):
                    a = math.tau * k / 5
                    pave((x + s * 0.040, y + math.cos(a) * r * 0.5, z + math.sin(a) * r * 0.5), (0.010, r * 0.42, r * 0.16), moyeu, b=0.0, rot=(a, 0, 0))


def vis(x, y, z, mat="k_acier", r=0.013):
    disque((x, y, z - 0.004), (x, y, z + 0.007), r, mat, n=6)


def spirale(cx, cy, cz, r, tours, mat, ep=0.03, sens=1, axe="x", n=22, a0=0.0):
    """volute : s'enroule vers le centre"""
    p, rr = [], []
    for i in range(n):
        u = i / (n - 1)
        a = a0 + sens * tours * math.tau * u
        q = r * (1.0 - 0.86 * u)
        a_, b_ = q * math.cos(a), q * math.sin(a)
        p.append((cx, cy + a_, cz + b_) if axe == "x" else (cx + a_, cy + b_, cz))
        rr.append(ep * (1.0 - 0.45 * u))
    return chemin(p, rr, mat, n=6)


def fleur(c, nz, r, pet="k_rose_c", coeur="k_or"):
    nz = V(nz).normalized()
    u = (V((0, 0, 1)) if abs(nz.z) < 0.9 else V((0, 1, 0))).cross(nz).normalized()
    v = nz.cross(u)
    for k in range(5):
        a = math.tau * k / 5
        q = V(c) + (u * math.cos(a) + v * math.sin(a)) * r * 0.62
        disque(q - nz * 0.004, q + nz * 0.014, r * 0.46, pet, n=8, r2=r * 0.36)
    disque(V(c), V(c) + nz * 0.026, r * 0.32, coeur, n=8, r2=r * 0.2)


# ================================================================ les nouveaux

def grimoire():
    """Magicien : un gros livre de sorts fermé qui flotte, dos à gauche, signet au vent"""
    L, l = 1.20, 0.60
    for z0, z1 in ((0.030, 0.060), (0.135, 0.165)):
        decoupe(arrondi(l, L, 0.05), z0, z1, "k_violet", biseau=0.008)
    pave((0.012, 0, 0.0975), (l - 0.055, L - 0.07, 0.078), "k_ivoire", b=0.006)
    for k in range(4):                          # la tranche des pages
        pave((0.014, 0, 0.074 + k * 0.016), (l - 0.047, L - 0.062, 0.004), "k_creme", b=0.0)
    fuseau([(-L / 2, 0.045, 0.069, 0.0975, -l / 2), (L / 2, 0.045, 0.069, 0.0975, -l / 2)], "k_violet_f", n=12)
    for y in (-0.42, -0.14, 0.14, 0.42):        # nerfs du dos
        fuseau([(y - 0.022, 0.055, 0.079, 0.0975, -l / 2), (y + 0.022, 0.055, 0.079, 0.0975, -l / 2)], "k_or", n=12)
    for sx in (-1, 1):                          # coins en or
        for sy in (-1, 1):
            x, y = sx * (l / 2 + 0.004), sy * (L / 2 + 0.004)
            for z0, z1 in ((0.024, 0.064), (0.131, 0.172)):
                decoupe([(x, y), (x - sx * 0.15, y), (x - sx * 0.11, y - sy * 0.05), (x - sx * 0.05, y - sy * 0.11), (x, y - sy * 0.15)], z0, z1, "k_or", biseau=0.004)
            boule((x - sx * 0.04, y - sy * 0.04, 0.174), 0.018, "k_violet_em", sub=1)
    # le filet d'or et le grand sceau de la couverture
    for s in (-1, 1):
        pave((s * 0.225, 0, 0.167), (0.012, L - 0.34, 0.008), "k_or", b=0.0)
        pave((0, s * 0.525, 0.167), (l - 0.34, 0.012, 0.008), "k_or", b=0.0)
    couronne(0, 0, 0.19, 0.018, 0.164, 0.172, "k_or")
    decoupe(etoile(0, 0, 0.165, 0.42, 5), 0.164, 0.174, "k_violet_em")
    for s in (-1, 1):
        couronne(0, s * 0.37, 0.075, 0.03, 0.164, 0.172, "k_or", 40 if s < 0 else 220, 320 if s < 0 else 500, 14)
        decoupe(etoile(0.02, s * 0.37, 0.028, 0.4, 4), 0.164, 0.173, "k_or_em")
    # fermoirs sur la tranche
    for y in (-0.26, 0.26):
        pave((l / 2 - 0.02, y, 0.0975), (0.07, 0.075, 0.155), "k_or", b=0.012)
        boule((l / 2 + 0.018, y, 0.0975), 0.024, "k_violet_em", sx=0.6, sub=1)
    # signet rouge qui flotte derrière
    pts = [(0.08 + 0.03 * math.sin(i * 1.1), L / 2 - 0.02 + i * 0.055, 0.10 + 0.022 * math.sin(i * 1.4)) for i in range(8)]
    chemin(pts, [0.030] * 7 + [0.012], "k_rouge", n=6, plat=0.18)


def planche_chat():
    """FURRY : une planche en forme de chat, oreilles devant, queue rayée en l'air derrière"""
    def pente(x, y, z):
        k = max(0.0, abs(y) - 0.42)
        return (x, y, z + k * k * 1.1)
    corps = [(0.13, 0.60), (0.165, 0.50), (0.17, 0.2), (0.15, 0.0), (0.165, -0.22), (0.21, -0.36), (0.235, -0.48), (0.215, -0.60), (0.15, -0.69), (0.06, -0.73)]
    tour = corps + [(-x, y) for x, y in reversed(corps)]
    grip = [(x * 0.86, y * 0.965 - 0.004) for x, y in tour]
    decoupe(tour, 0.118, 0.136, "k_rose", biseau=0.006, courbe=pente)
    decoupe([(x * 1.02, y * 1.01) for x, y in tour], 0.136, 0.158, "k_blanc", biseau=0.008, courbe=pente)
    decoupe([p for p in grip if p[1] > -0.34] + [], 0.156, 0.165, "k_noir", courbe=pente)
    # la tête : oreilles, yeux plissés, museau, moustaches
    for s in (-1, 1):
        b = [(s * 0.07, 0.0), (s * 0.215, 0.0), (s * 0.19, 0.18)]
        decoupe(b, -0.50, -0.43, "k_blanc", axe="y", biseau=0.012, c=(0, 0, 0.15))
        decoupe([(s * 0.105, 0.02), (s * 0.19, 0.02), (s * 0.178, 0.125)], -0.512, -0.49, "k_rose", axe="y", c=(0, 0, 0.155))
        o = [(s * 0.105 + 0.042 * math.cos(t), -0.545 - 0.030 * math.sin(t), 0.187) for t in [math.pi * i / 6 for i in range(7)]]
        chemin(o, 0.009, "k_noir", n=6)
        for k in range(3):
            chemin([(s * 0.16, -0.635 + k * 0.03, 0.195), (s * 0.31, -0.67 + k * 0.055, 0.205 + 0.01 * k)], [0.006, 0.003], "k_noir", n=5)
        o = [(s * (0.022 + 0.022 * math.cos(t)), -0.672 - 0.018 * math.sin(t), 0.224) for t in [math.pi * i / 5 for i in range(6)]]
        chemin(o, 0.007, "k_noir", n=5)
        boule((s * 0.165, -0.60, 0.19), 0.026, "k_rose_c", sz=0.35, sub=1)
    decoupe([(-0.024, -0.655), (0.024, -0.655), (0, -0.632)], 0.212, 0.232, "k_rose", biseau=0.004)
    # empreintes de pattes sur le grip
    for x, y, r in ((0.0, 0.0, 1.0), (-0.05, -0.22, 0.75), (0.05, 0.24, 0.75)):
        decoupe(rond(x, y + 0.012 * r, 0.042 * r, 10), 0.163, 0.170, "k_rose", courbe=pente)
        for a in (-140, -108, -72, -40):
            decoupe(rond(x + 0.066 * r * math.cos(math.radians(a)), y + 0.010 + 0.066 * r * math.sin(math.radians(a)), 0.017 * r, 8), 0.163, 0.170, "k_rose_c", courbe=pente)
    # la queue rayée
    q = [(0, 0.55, 0.16), (0.0, 0.66, 0.17), (0.01, 0.76, 0.21), (0.03, 0.83, 0.29), (0.05, 0.85, 0.38), (0.055, 0.82, 0.47), (0.04, 0.77, 0.54), (0.015, 0.76, 0.60), (-0.02, 0.79, 0.64)]
    r = [0.045, 0.05, 0.054, 0.058, 0.060, 0.060, 0.056, 0.046, 0.020]
    for i in range(8):
        chemin([q[i], q[i + 1]], [r[i], r[i + 1]], "k_blanc" if i % 2 == 0 else "k_rose", n=9)
    petites_roues("k_rose_c", "k_rose", xs=(-0.155, 0.155))


def palette():
    """Artiste : une palette de peintre, couleurs qui débordent, deux pinceaux en aileron"""
    # contour en haricot, trou du pouce compris (deux moitiés cousues autour du trou)
    def bord(t):
        a = math.radians(t)
        r = 1.0 + 0.10 * math.cos(2 * a) - 0.20 * math.exp(-((t - 0) / 26.0) ** 2)
        return (0.285 * r * math.cos(a), 0.62 * (1.0 + 0.04 * math.sin(3 * a)) * math.sin(a))
    ext = [bord(t) for t in range(-180, 180, 10)]
    trou = lambda n, a0, a1: rond(0.13, -0.40, 0.052, n, math.radians(a0), math.radians(a1))
    for z0, z1, m, k in ((0.110, 0.126, "k_bois", 0.985), (0.126, 0.158, "k_bois_c", 1.0)):
        bm = bmesh.new()
        faces = []
        for z in (z0, z1):
            e = [bm.verts.new((x * k, y * k, z)) for x, y in ext]
            i_ = [bm.verts.new((x, y, z)) for x, y in trou(13, 0, 360)[:12]]
            ar = [bm.edges.new((l[j], l[(j + 1) % len(l)])) for l in (e, i_) for j in range(len(l))]
            bmesh.ops.triangle_fill(bm, edges=ar, use_beauty=True)
            faces.append((e, i_))
        for l0, l1 in zip(*faces):
            for j in range(len(l0)):
                q = (j + 1) % len(l0)
                bm.faces.new((l0[j], l0[q], l1[q], l1[j]))
        _f(bm, m)
    # antidérapant sous les pieds
    decoupe(arrondi(0.27, 0.50, 0.08, cx=-0.05, cy=0.03), 0.157, 0.165, "k_ivoire")
    # les tas de peinture, brillants, et leurs coulures
    tas = [(-0.19, -0.44, "k_rouge", 0.075), (-0.055, -0.535, "k_orange", 0.066), (-0.235, -0.27, "k_jaune", 0.058), (-0.10, 0.51, "k_vert_c", 0.068), (0.08, 0.535, "k_bleu", 0.064), (0.20, 0.42, "k_violet", 0.066), (0.22, 0.27, "k_rose", 0.052)]
    for i, (x, y, m, r) in enumerate(tas):
        decoupe([(x + r * (1.12 + 0.16 * math.sin(k * 2.4 + i)) * math.cos(math.tau * k / 12), y + r * (1.12 + 0.16 * math.sin(k * 2.4 + i)) * math.sin(math.tau * k / 12)) for k in range(12)], 0.157, 0.170, m, biseau=0.005)
        boule((x, y, 0.172), r * 0.74, m, sz=0.46)
        boule((x - r * 0.18, y - r * 0.25, 0.172 + r * 0.32), r * 0.17, "k_blanc", sz=0.5, sub=1)
        d = V((x / 0.285, y / 0.62, 0)).normalized()
        e = V((x, y, 0)) + V((d.x, d.y, 0)) * 0.10
        chemin([(x, y, 0.166), (e.x, e.y, 0.163), (e.x + d.x * 0.022, e.y + d.y * 0.022, 0.13), (e.x + d.x * 0.022, e.y + d.y * 0.022, 0.085 - 0.012 * (i % 3))], [r * 0.5, r * 0.42, r * 0.24, r * 0.32], m, n=7)
    # deux pinceaux croisés, plantés à l'arrière
    for s, m in ((-1, "k_turquoise"), (1, "k_rose")):
        a, b = V((s * 0.09, 0.40, 0.15)), V((-s * 0.13, 0.93, 0.56))
        d = (b - a).normalized()
        chemin([a, a + d * 0.12, a + d * 0.40], [0.015, 0.024, 0.017], "k_rouge" if s < 0 else "k_bleu", n=8)
        chemin([a + d * 0.39, a + d * 0.52], [0.022, 0.030], "k_chrome", n=8)
        chemin([a + d * 0.51, a + d * 0.59, a + d * 0.66, a + d * 0.74], [0.031, 0.043, 0.032, 0.005], m, n=8)
    petites_roues("k_jaune", "k_bleu", xs=(-0.16, 0.16), ys=(-0.30, 0.30))


def basket():
    """Athlète : une basket géante ouverte, ailes au talon"""
    demi = [(0.0, 0.70), (0.12, 0.685), (0.19, 0.61), (0.205, 0.45), (0.185, 0.2), (0.19, -0.05), (0.235, -0.3), (0.255, -0.5), (0.225, -0.68), (0.14, -0.79), (0.0, -0.825)]
    tour = demi + [(-x, y) for x, y in reversed(demi[1:-1])]
    ech = lambda k, dy=0.0: [(x * k, y * k + dy) for x, y in tour]
    nez = lambda x, y, z: (x, y, z + max(0.0, -y - 0.5) ** 2 * 0.7)
    decoupe(ech(0.99), 0.090, 0.112, "k_orange", biseau=0.008, courbe=nez)
    decoupe(ech(1.04), 0.112, 0.150, "k_blanc", biseau=0.012, courbe=nez)
    decoupe(ech(1.048), 0.126, 0.136, "k_turquoise", courbe=nez)
    decoupe(ech(0.90), 0.148, 0.165, "k_noir", courbe=nez)
    # l'empeigne : un bourrelet qui monte au talon et vers les orteils
    haut = lambda y: 0.20 + 0.19 * max(0.0, (y - 0.25) / 0.45) ** 1.6 + 0.12 * max(0.0, (-y - 0.25) / 0.3) ** 1.2
    bm = bmesh.new()
    P = []
    N = len(tour)
    for x, y in tour:
        yc = min(y, 0.9)
        h = haut(yc) if y > -0.52 else haut(-0.52)
        P.append([bm.verts.new((x * a, y * a, b + nez(0, y, 0)[2])) for a, b in ((1.0, 0.145), (1.02, (0.145 + h) / 2), (0.95, h), (0.86, h - 0.004), (0.86, 0.15))])
    for i in range(N):
        a, b = P[i], P[(i + 1) % N]
        for k in range(5):
            bm.faces.new((a[k], a[(k + 1) % 5], b[(k + 1) % 5], b[k]))
    _f(bm, "k_turquoise")
    # le bout : coque blanche, dessus fermé et lacets
    fuseau([(-0.872, 0.05, 0.03, 0.22), (-0.845, 0.16, 0.10, 0.225), (-0.77, 0.235, 0.145, 0.23), (-0.67, 0.272, 0.172, 0.23), (-0.585, 0.280, 0.186, 0.23)], "k_blanc", n=14, p=2.4, bas=0.15)
    fuseau([(-0.60, 0.262, 0.172, 0.225), (-0.50, 0.258, 0.186, 0.225), (-0.42, 0.232, 0.200, 0.225), (-0.385, 0.215, 0.185, 0.225)], "k_turquoise", n=14, p=2.4, bas=0.15)
    for k, y in enumerate((-0.565, -0.505, -0.445)):
        z = 0.402 + k * 0.012
        for s in (-1, 1):
            chemin([(s * 0.115, y - 0.018, z - 0.012), (0, y + 0.004, z + 0.012), (-s * 0.115, y + 0.026, z - 0.004)], 0.013, "k_blanc", n=6)
            disque((s * 0.125, y, z - 0.03), (s * 0.128, y, z + 0.006), 0.017, "k_orange", n=8)
    for s in (-1, 1):                           # boucles du nœud
        chemin([(0, -0.40, 0.435), (s * 0.07, -0.375, 0.475), (s * 0.13, -0.385, 0.465), (s * 0.12, -0.41, 0.435), (0, -0.40, 0.432)], 0.012, "k_blanc", n=6)
        chemin([(0, -0.40, 0.435), (s * 0.10, -0.33, 0.42), (s * 0.15, -0.27, 0.36)], 0.011, "k_blanc", n=6)
        # éclair sur le flanc
        ec = [(-0.30, 0.225), (0.02, 0.215), (0.0, 0.195), (0.30, 0.225), (0.05, 0.165), (0.06, 0.185), (-0.30, 0.19)]
        decoupe(ec, 0.0, 0.014, "k_orange", axe="x", rot=(0, 0, 0), c=(s * 0.205 - (0.014 if s < 0 else 0), 0.02, 0.0), courbe=lambda x, y, z, s=s: (x + s * (0.045 * max(0.0, -y - 0.05) / 0.25 - 0.004), y, z))
        # aile au talon : trois plumes
        for k in range(4):
            a = math.radians(18 + 19 * k)
            Lp = 0.40 - 0.06 * k
            pl = [(0, -0.028), (Lp * 0.55, -0.045), (Lp, 0.0), (Lp * 0.6, 0.040), (0, 0.028)]
            pts = [(0.47 + u * math.cos(a) - w * math.sin(a), 0.25 + u * math.sin(a) + w * math.cos(a)) for u, w in pl]
            x0 = s * (0.215 + 0.013 * k)
            decoupe(pts, x0 - 0.010, x0 + 0.010, "k_blanc" if k % 2 == 0 else "k_or", axe="x", biseau=0.004)
        disque((s * 0.20, 0.47, 0.25), (s * 0.275, 0.47, 0.25), 0.042, "k_or", n=10)
    chemin([(0, 0.66, 0.36), (0, 0.735, 0.40), (0, 0.735, 0.47), (0, 0.67, 0.45)], 0.016, "k_orange", n=6)
    petites_roues("k_orange", "k_blanc", xs=(-0.165, 0.165), ys=(-0.42, 0.40), haut_=0.10)


def bulldozer():
    """Bâtisseur : un petit engin à chenilles, lame devant, gyrophare derrière"""
    for s in (-1, 1):
        x = s * 0.245
        R, a, b = 0.105, -0.40, 0.42
        st = rond(b, 0.107, R, 9, -math.pi / 2, math.pi / 2) + rond(a, 0.107, R, 9, math.pi / 2, 3 * math.pi / 2)
        decoupe(st, x - 0.062, x + 0.062, "k_noir", axe="x", biseau=0.008)
        # patins de la chenille, tout autour
        P = 2 * (b - a) + math.tau * R
        for k in range(26):
            u = P * k / 26
            L = b - a
            if u < L:
                y, z, t = a + u, 0.107 + R, 0.0
            elif u < L + math.pi * R:
                t = (u - L) / R
                y, z = b + R * math.sin(t), 0.107 + R * math.cos(t)
            elif u < 2 * L + math.pi * R:
                y, z, t = b - (u - L - math.pi * R), 0.107 - R, 0.0
            else:
                t = math.pi + (u - 2 * L - math.pi * R) / R
                y, z = a + R * math.sin(t), 0.107 + R * math.cos(t)
            pave((x, y, z), (0.138, 0.040, 0.020), "k_gris", b=0.004, rot=(-t, 0, 0))
        pave((s * 0.245, 0.01, 0.222), (0.165, 0.92, 0.022), "k_jaune", b=0.008)
        for k in range(3):
            disque((s * 0.300, -0.17 + k * 0.18, 0.062), (s * 0.316, -0.17 + k * 0.18, 0.062), 0.034, "k_acier", n=10)
    for i, y in enumerate((-0.40, 0.42)):
        with Piece("roue_%d" % i, (0, y, 0.107)):
            for s in (-1, 1):
                disque((s * 0.300, y, 0.107), (s * 0.318, y, 0.107), 0.078, "k_jaune", n=12)
                for k in range(6):
                    q = math.tau * k / 6
                    disque((s * 0.314, y + 0.05 * math.cos(q), 0.107 + 0.05 * math.sin(q)), (s * 0.324, y + 0.05 * math.cos(q), 0.107 + 0.05 * math.sin(q)), 0.012, "k_noir", n=6)
    # caisse et plateau en tôle larmée
    pave((0, 0.01, 0.145), (0.37, 0.96, 0.13), "k_jaune", b=0.02)
    pave((0, 0.0, 0.215), (0.40, 0.80, 0.022), "k_gris", b=0.006)
    for i in range(9):
        for j in range(4):
            pave((-0.135 + j * 0.09, -0.32 + i * 0.08, 0.229), (0.038, 0.011, 0.008), "k_acier", b=0.0, rot=(0, 0, 0.7 if (i + j) % 2 else -0.7))
    # la lame, courbe, avec sa bande rayée
    arc = [(-0.70 - 0.075 * math.sin(math.pi * k / 7) * -1, 0.03 + 0.36 * k / 7) for k in range(8)]
    decoupe(arc + [(y + 0.030, z) for y, z in reversed(arc)], -0.43, 0.43, "k_jaune", axe="x", biseau=0.006)
    pave((0, -0.705, 0.035), (0.88, 0.045, 0.045), "k_acier", b=0.008)
    for k in range(7):
        x = -0.36 + k * 0.12
        decoupe([(x - 0.045, 0.335), (x + 0.005, 0.335), (x + 0.045, 0.40), (x - 0.005, 0.40)], -0.708, -0.655, "k_noir", axe="y")
    for s in (-1, 1):
        pave((s * 0.43, -0.655, 0.20), (0.022, 0.12, 0.36), "k_jaune", b=0.006)
        chemin([(s * 0.155, -0.36, 0.13), (s * 0.155, -0.62, 0.12)], 0.030, "k_gris", n=8)
        chemin([(s * 0.10, -0.40, 0.20), (s * 0.10, -0.52, 0.235)], 0.026, "k_acier", n=8)
        chemin([(s * 0.10, -0.50, 0.23), (s * 0.10, -0.63, 0.27)], 0.014, "k_chrome", n=8)
        disque((s * 0.13, -0.475, 0.185), (s * 0.13, -0.50, 0.185), 0.034, "k_phare", n=10)
    # moteur à l'arrière : grille, cheminée, gyrophare
    pave((0, 0.60, 0.235), (0.36, 0.24, 0.23), "k_jaune", b=0.035)
    for k in range(4):
        pave((0, 0.723, 0.17 + k * 0.038), (0.26, 0.012, 0.018), "k_noir", b=0.0)
    chemin([(-0.11, 0.60, 0.33), (-0.11, 0.60, 0.50), (-0.11, 0.645, 0.545)], [0.024, 0.024, 0.028], "k_acier", n=8)
    disque((0.10, 0.60, 0.345), (0.10, 0.60, 0.365), 0.048, "k_noir", n=10)
    fuseau_z = [(0.365, 0.040), (0.41, 0.040), (0.435, 0.022)]
    for (z0, r0), (z1, r1) in zip(fuseau_z, fuseau_z[1:]):
        disque((0.10, 0.60, z0), (0.10, 0.60, z1), r0, "k_orange_em", n=10, r2=r1)


def bouclier():
    """Combattant : un grand écu qui glisse sur deux patins, une épée en travers"""
    demi = [(0.0, -0.80), (0.11, -0.66), (0.215, -0.47), (0.295, -0.24), (0.325, 0.02), (0.325, 0.34), (0.30, 0.52), (0.16, 0.555), (0.0, 0.60)]
    tour = demi + [(-x, y) for x, y in reversed(demi[1:-1])]
    ech = lambda k: [(x * k, (y + 0.03) * k - 0.03) for x, y in tour]
    bombe = lambda x, y, z: (x, y, z - 0.30 * x * x + max(0.0, -y - 0.45) ** 2 * 0.9)
    decoupe(ech(1.0), 0.115, 0.170, "k_or", biseau=0.016, courbe=bombe)
    # quatre quartiers, rouge et sombre
    dem = [(x * 0.87, (y + 0.03) * 0.89 - 0.03) for x, y in demi]
    droite_av = [(0.0, -0.735)] + dem[1:4] + [(dem[4][0], -0.02), (0.0, -0.02)]
    droite_ar = [(0.0, -0.02), (dem[4][0], -0.02)] + dem[5:]
    for s in (-1, 1):
        for q, m in ((droite_av, "k_rouge" if s > 0 else "k_rouge_f"), (droite_ar, "k_rouge_f" if s > 0 else "k_rouge")):
            decoupe([(s * x, y) for x, y in q], 0.166, 0.177, m, courbe=bombe)
    # l'épée d'acier au milieu
    decoupe([(0, -0.62), (0.036, -0.54), (0.036, 0.20), (-0.036, 0.20), (-0.036, -0.54)], 0.174, 0.186, "k_chrome", biseau=0.004, courbe=bombe)
    pave((0, -0.18, 0.187), (0.010, 0.72, 0.006), "k_acier", b=0.0)
    decoupe([(-0.15, 0.185), (-0.165, 0.225), (-0.13, 0.245), (0.13, 0.245), (0.165, 0.225), (0.15, 0.185)], 0.172, 0.194, "k_or", biseau=0.006, courbe=bombe)
    pave((0, 0.33, 0.182), (0.040, 0.17, 0.022), "k_cuir", b=0.006)
    for k in range(4):
        pave((0, 0.27 + k * 0.038, 0.186), (0.046, 0.010, 0.022), "k_or", b=0.0)
    boule((0, 0.435, 0.183), 0.036, "k_rouge_em", sz=0.55, sub=1)
    for x, y in [(0.285, 0.44), (0.303, 0.22), (0.303, 0.0), (0.268, -0.22), (0.19, -0.44), (0.09, -0.63)]:
        for s in (-1, 1):
            boule((s * x, y, 0.166 - 0.30 * x * x + max(0, -y - 0.45) ** 2 * 0.9), 0.017, "k_chrome", sub=1)
    # une tête de bélier d'acier à la pointe
    lp_cone("p", (0, -0.76, 0.185), (0, -1.00, 0.23), 0.060, "k_acier", n=6, r2=0.0)
    for s in (-1, 1):
        lp_cone("p", (s * 0.13, -0.66, 0.15), (s * 0.24, -0.86, 0.18), 0.036, "k_acier", n=6, r2=0.0)
        # patins de luge et montants
        chemin([(s * 0.17, -0.66, 0.15), (s * 0.18, -0.58, 0.07), (s * 0.18, -0.48, 0.028), (s * 0.18, -0.3, 0.022), (s * 0.18, 0.52, 0.022), (s * 0.18, 0.60, 0.035)], 0.022, "k_acier", n=6)
        for y in (-0.30, 0.05, 0.40):
            chemin([(s * 0.18, y, 0.03), (s * 0.15, y, 0.12)], 0.018, "k_gris", n=6)
    # l'étendard déchiré qui vole derrière
    chemin([(0, 0.55, 0.13), (0, 0.63, 0.30), (0, 0.66, 0.62)], 0.016, "k_bois", n=6)
    lp_cone("p", (0, 0.66, 0.61), (0, 0.665, 0.70), 0.026, "k_or", n=6)
    fl = [(0.67, 0.60), (0.80, 0.585), (0.94, 0.60), (1.08, 0.57), (0.98, 0.52), (1.05, 0.47), (0.92, 0.44), (0.96, 0.39), (0.80, 0.40), (0.66, 0.40)]
    decoupe(fl, -0.007, 0.007, "k_rouge", axe="x", courbe=lambda x, y, z: (x + 0.05 * math.sin((y - 0.67) * 13), y, z))


def lingot():
    """Entrepreneur : un lingot d'or poinçonné sur roues, liasses à l'arrière, diamants en phares"""
    def barre(z0, z1, l0, l1, L0, L1, mat, b=0.012):
        bm = bmesh.new()
        q = [[bm.verts.new((sx * l / 2, sy * L / 2, z)) for sx, sy in ((1, 1), (-1, 1), (-1, -1), (1, -1))] for z, l, L in ((z0, l0, L0), (z1, l1, L1))]
        bm.faces.new(q[0]); bm.faces.new(list(reversed(q[1])))
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((q[0][i], q[0][j], q[1][j], q[1][i]))
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=b, segments=2, affect="EDGES", clamp_overlap=True)
        return _f(bm, mat)
    barre(0.085, 0.190, 0.50, 0.38, 1.24, 1.10, "k_or", 0.016)
    barre(0.186, 0.196, 0.325, 0.31, 1.03, 1.015, "k_or_f", 0.003)
    barre(0.190, 0.200, 0.300, 0.300, 0.995, 0.995, "k_or", 0.003)
    # le poinçon : un euro dans son cercle, et « 999 »
    couronne(0, 0, 0.135, 0.014, 0.198, 0.207, "k_or_f")
    couronne(0, 0.012, 0.086, 0.024, 0.198, 0.208, "k_or_f", 130, 410, 16)
    for dy in (-0.016, 0.022):
        pave((0.028, dy, 0.203), (0.11, 0.015, 0.010), "k_or_f", b=0.0)
    for s in (-1, 1):
        for k in range(3):
            x = -0.075 + k * 0.075
            couronne(x, s * 0.355 - 0.012, 0.026, 0.010, 0.198, 0.206, "k_or_f", 0, 360, 12)
            pave((x + 0.021, s * 0.355 + 0.016, 0.202), (0.010, 0.055, 0.008), "k_or_f", b=0.0)
    # diamants à l'avant
    for x in (-0.13, 0.13):
        disque((x, -0.575, 0.137), (x, -0.625, 0.137), 0.044, "k_chrome", n=8)
        disque((x, -0.62, 0.137), (x, -0.640, 0.137), 0.046, "k_givre", n=8, r2=0.030)
        lp_cone("p", (x, -0.60, 0.137), (x, -0.63, 0.137), 0.046, "k_cyan_em", n=8, r2=0.046)
    pave((0, -0.60, 0.115), (0.10, 0.03, 0.045), "k_chrome", b=0.006)
    # liasses de billets sanglées à l'arrière
    for k, (x, r) in enumerate(((-0.09, 0.08), (0.095, -0.12), (0.0, 0.03))):
        z = 0.228 if k < 2 else 0.292
        pave((x, 0.415, z), (0.155, 0.27, 0.062), "k_vert_c", b=0.006, rot=(0, 0, r))
        for j in range(2):
            pave((x, 0.415, z - 0.012 + j * 0.024), (0.160, 0.275, 0.005), "k_vert", b=0.0, rot=(0, 0, r))
        pave((x, 0.415, z), (0.163, 0.060, 0.068), "k_ivoire", b=0.004, rot=(0, 0, r))
    for i in range(5):                          # quelques pièces
        x, y = 0.112 * (-1 if i % 2 else 1), -0.40 + i * 0.012
        disque((x, y, 0.200 + 0.012 * (i // 2)), (x, y, 0.211 + 0.012 * (i // 2)), 0.036, "k_jaune", n=12)
    petites_roues("k_noir", "k_or", xs=(-0.205, 0.205), ys=(-0.37, 0.37), r=0.066, z=0.066, axe="k_chrome", haut_=0.092)


def radeau():
    """Survivaliste : des rondins ficelés sur des roues de bois, lanterne devant, sac de couchage derrière"""
    for k in range(5):
        x = -0.208 + k * 0.104
        d = 0.025 * ((k * 7) % 3 - 1)
        r = 0.054 + 0.003 * ((k * 5) % 3)
        fuseau([(-0.60 + d, r * 0.94, r * 0.94, 0.108, x), (-0.585 + d, r, r, 0.108, x), (0.0, r * 1.03, r, 0.108, x), (0.565 + d, r, r, 0.108, x), (0.58 + d, r * 0.94, r * 0.94, 0.108, x)], "k_bois" if k % 2 else "k_ecorce", n=10)
        for s, y in ((-1, -0.603 + d), (1, 0.583 + d)):
            disque((x, y, 0.108), (x, y + s * 0.006, 0.108), r * 0.80, "k_bois_c", n=10)
            disque((x, y + s * 0.005, 0.108), (x, y + s * 0.010, 0.108), r * 0.40, "k_bois", n=8)
    for y in (-0.36, 0.36):                     # traverses et cordes
        for dy in (-0.028, 0.0, 0.028):
            chemin([(-0.275, y + dy, 0.108), (-0.262, y + dy, 0.165), (0.0, y + dy, 0.172), (0.262, y + dy, 0.165), (0.275, y + dy, 0.108), (0.262, y + dy, 0.052), (-0.262, y + dy, 0.052)], 0.0125, "k_corde", n=6, ferme=True)
    chemin([(0.27, -0.36, 0.13), (0.315, -0.30, 0.10), (0.32, -0.20, 0.09), (0.31, -0.14, 0.12)], 0.010, "k_corde", n=6)
    # planche de pont
    for i, y in enumerate((-0.20, -0.07, 0.06, 0.19)):
        pave((0, y, 0.168), (0.40 + 0.02 * (i % 2), 0.115, 0.022), "k_bois_c", b=0.006, rot=(0, 0, 0.02 * (-1) ** i))
        for s in (-1, 1):
            vis(s * 0.17, y, 0.180, "k_gris", 0.010)
    # la lanterne sur sa perche
    chemin([(-0.21, -0.50, 0.12), (-0.215, -0.55, 0.36), (-0.20, -0.62, 0.56), (-0.17, -0.71, 0.62), (-0.15, -0.77, 0.60)], [0.020, 0.018, 0.016, 0.014, 0.010], "k_ecorce", n=6)
    L = (-0.15, -0.77)
    disque((*L, 0.555), (*L, 0.59), 0.050, "k_gris", n=8, r2=0.016)
    disque((*L, 0.45), (*L, 0.555), 0.036, "k_feu", n=8)
    disque((*L, 0.43), (*L, 0.452), 0.050, "k_gris", n=8)
    for k in range(4):
        a = math.tau * k / 4 + 0.4
        chemin([(L[0] + 0.043 * math.cos(a), L[1] + 0.043 * math.sin(a), 0.44), (L[0] + 0.043 * math.cos(a), L[1] + 0.043 * math.sin(a), 0.565)], 0.006, "k_gris", n=5)
    # sac de couchage, hache, champignons et feuilles
    chemin([(-0.20, 0.47, 0.235), (0.20, 0.47, 0.235)], 0.078, "k_vert", n=12)
    for x in (-0.203, 0.203):
        disque((x - 0.004, 0.47, 0.235), (x + 0.004, 0.47, 0.235), 0.060, "k_vert_c", n=12)
        spirale(x * 1.03, 0.47, 0.235, 0.050, 1.6, "k_vert", ep=0.008, n=18)
    for x in (-0.11, 0.11):
        pneu(x, 0.47, 0.235, 0.084, 0.030, "k_cuir")
    chemin([(0.235, 0.10, 0.185), (0.245, 0.60, 0.20)], 0.014, "k_bois_c", n=6)
    decoupe([(0.51, 0.18), (0.60, 0.19), (0.63, 0.30), (0.555, 0.325), (0.49, 0.30)], 0.232, 0.256, "k_acier", axe="x", biseau=0.006)
    for x, y, r in ((0.22, -0.50, 0.045), (0.165, -0.535, 0.030), (0.245, -0.44, 0.026)):
        disque((x, y, 0.13), (x, y, 0.16 + r), r * 0.35, "k_ivoire", n=7)
        boule((x, y, 0.16 + r), r, "k_rouge", sz=0.62, sub=1)
        boule((x - r * 0.35, y - r * 0.4, 0.16 + r * 1.42), r * 0.20, "k_blanc", sub=1)
    for i, (x, y, a) in enumerate(((-0.05, -0.53, 0.3), (0.04, -0.50, 2.2), (-0.24, 0.30, 1.2), (0.02, -0.57, 4.3))):
        f = [(0, 0), (0.035, 0.028), (0.085, 0.022), (0.12, 0), (0.085, -0.022), (0.035, -0.028)]
        decoupe([(x + u * math.cos(a) - w * math.sin(a), y + u * math.sin(a) + w * math.cos(a)) for u, w in f], 0.163, 0.171, "k_vert_c" if i % 2 else "k_vert")
    for i, y in enumerate((-0.36, 0.36)):       # rondelles de bois en guise de roues
        with Piece("roue_%d" % i, (0, y, 0.088)):
            for s in (-1, 1):
                x = s * 0.318
                disque((x - 0.030, y, 0.088), (x + 0.030, y, 0.088), 0.088, "k_ecorce", n=14)
                disque((x + s * 0.028, y, 0.088), (x + s * 0.036, y, 0.088), 0.074, "k_bois_c", n=14)
                pneu(x + s * 0.034, y, 0.088, 0.054, 0.010, "k_bois")
                disque((x + s * 0.030, y, 0.088), (x + s * 0.050, y, 0.088), 0.018, "k_gris", n=6)
                decoupe([(y + 0.02, 0.094), (y + 0.076, 0.100), (y + 0.02, 0.086)], x + s * 0.035 - 0.004, x + s * 0.035 + 0.004, "k_ecorce", axe="x")


# ================================================================ ceux d'avant, refaits

def frigo():
    """Blumenmann : le vieux réfrigérateur couché sur le dos, sans roues ; il glisse sur ses patins"""
    for s in (-1, 1):
        chemin([(s * 0.33, -0.86, 0.13), (s * 0.33, -0.78, 0.045), (s * 0.33, -0.66, 0.028), (s * 0.33, 0.74, 0.028), (s * 0.33, 0.82, 0.05)], 0.028, "k_acier", n=8)
    pave((0, 0, 0.085), (0.74, 1.46, 0.05), "k_noir", b=0.012)
    for k in range(7):
        chemin([(-0.42, -0.60 + k * 0.20, 0.085), (0.42, -0.60 + k * 0.20, 0.085)], 0.014, "k_acier", n=6)
    # caisse galbée : coins ronds, comme dans les années cinquante
    decoupe(arrondi(0.88, 1.68, 0.12, 6), 0.105, 0.425, "k_menthe", biseau=0.035)
    decoupe(arrondi(0.895, 1.695, 0.125, 6), 0.345, 0.368, "k_chrome")
    decoupe(arrondi(0.895, 1.695, 0.125, 6), 0.150, 0.162, "k_chrome")
    # les deux portes bombées et leur joint
    decoupe(arrondi(0.80, 1.60, 0.10, 6), 0.42, 0.436, "k_noir")
    for y, L in ((-0.545, 0.49), (0.255, 1.07)):
        decoupe(arrondi(0.81, L, 0.09, 6, cy=y), 0.434, 0.500, "k_ivoire", biseau=0.028)
        decoupe(arrondi(0.66, L - 0.15, 0.06, 5, cy=y), 0.499, 0.506, "k_creme")
    for y in (-0.70, -0.38, -0.20, 0.70):
        pave((-0.415, y, 0.455), (0.05, 0.085, 0.06), "k_chrome", b=0.014)
    for y, L in ((-0.545, 0.26), (0.02, 0.34)):  # poignées en arc
        chemin([(0.365, y - L / 2, 0.492), (0.372, y - L * 0.42, 0.532), (0.372, y + L * 0.42, 0.532), (0.365, y + L / 2, 0.492)], 0.019, "k_chrome", n=8)
    # l'écusson chromé, les aimants, une carte postale
    decoupe(etoile(-0.24, -0.72, 0.045, 0.45, 5), 0.504, 0.518, "k_chrome")
    pave((-0.215, 0.60, 0.510), (0.17, 0.12, 0.007), "k_blanc", b=0.0, rot=(0, 0, 0.2))
    pave((-0.215, 0.60, 0.514), (0.14, 0.09, 0.005), "k_bleu", b=0.0, rot=(0, 0, 0.2))
    disque((-0.22, 0.65, 0.512), (-0.22, 0.65, 0.528), 0.020, "k_rouge", n=10)
    decoupe([(0.20, 0.62), (0.235, 0.655), (0.27, 0.62), (0.235, 0.565)], 0.504, 0.520, "k_rouge", biseau=0.004)
    disque((0.24, 0.48, 0.505), (0.24, 0.48, 0.519), 0.028, "k_jaune", n=12)
    # le froid qui fuit derrière, et les glaçons
    pave((0, 0.845, 0.27), (0.64, 0.03, 0.15), "k_acier", b=0.008)
    for k in range(5):
        pave((0, 0.862, 0.215 + k * 0.028), (0.54, 0.014, 0.012), "k_cyan_em", b=0.0)
    for k in range(9):
        x = -0.38 + k * 0.095
        L = 0.07 + 0.05 * ((k * 5) % 3)
        lp_cone("p", (x, -0.835, 0.345), (x, -0.845, 0.345 - L), 0.022, "k_givre", n=6, r2=0.0)
    for s in (-1, 1):
        for k in range(5):
            y = -0.30 + k * 0.24
            L = 0.05 + 0.04 * ((k * 7 + s) % 3)
            lp_cone("p", (s * 0.448, y, 0.345), (s * 0.45, y, 0.345 - L), 0.020, "k_givre", n=6, r2=0.0)
    pave((0, -0.85, 0.16), (0.70, 0.05, 0.10), "k_chrome", b=0.02)
    # les fleurs de Blumenmann
    for c, n, r in (((0.445, -0.55, 0.25), (1, 0, 0), 0.085), ((0.445, 0.62, 0.25), (1, 0, 0), 0.10), ((-0.445, -0.55, 0.25), (-1, 0, 0), 0.10), ((-0.445, 0.62, 0.25), (-1, 0, 0), 0.085),
                    ((0.235, -0.72, 0.506), (0, 0, 1), 0.065), ((-0.27, -0.40, 0.506), (0, 0, 1), 0.055), ((0.06, 0.70, 0.506), (0, 0, 1), 0.060)):
        fleur(c, n, r)


def vespa():
    """Ingénieur : un scooter rond des années soixante"""
    essieu(0, -0.68, 0.25, 0.25, (0,), 0.12, jante="k_creme", rayons=5, moyeu="k_chrome", flanc="k_blanc")
    essieu(1, 0.62, 0.25, 0.25, (0,), 0.13, jante="k_creme", rayons=5, moyeu="k_chrome", flanc="k_blanc")
    # garde-boue avant en goutte
    fuseau([(-0.97, 0.02, 0.03, 0.40), (-0.92, 0.075, 0.09, 0.42), (-0.78, 0.115, 0.145, 0.44), (-0.62, 0.115, 0.145, 0.45), (-0.50, 0.075, 0.10, 0.47), (-0.44, 0.02, 0.03, 0.48)], "k_menthe", n=12, bas=0.36)
    chemin([(0, -0.95, 0.445), (0, -0.88, 0.525), (0, -0.70, 0.60), (0, -0.58, 0.595)], [0.008, 0.016, 0.016, 0.008], "k_chrome", n=6)
    chemin([(0.085, -0.68, 0.25), (0.085, -0.56, 0.55)], 0.022, "k_chrome", n=8)
    # tablier galbé, vu de face en écusson ; il s'incurve autour des jambes
    ecu = [(0.0, 0.98), (0.14, 0.975), (0.235, 0.90), (0.275, 0.76), (0.27, 0.55), (0.235, 0.36), (0.20, 0.235)]
    ecu = ecu + [(-x, z) for x, z in reversed(ecu[1:])]
    creux = lambda x, y, z: (x, y + 2.0 * x * x - (0.98 - z) * 0.16 + max(0.0, 0.45 - z) * 0.55, z)
    decoupe(ecu, -0.435, -0.400, "k_menthe", axe="y", biseau=0.010, courbe=creux)
    decoupe([(x * 0.88, 0.60 + (z - 0.60) * 0.90) for x, z in ecu], -0.402, -0.394, "k_creme", axe="y", courbe=creux)
    bord = [creux(x, -0.418, z) for x, z in ecu]
    chemin(bord, 0.014, "k_chrome", n=6)
    # cravate et klaxon
    fuseau([(-0.60, 0.030, 0.05, 0.86), (-0.585, 0.055, 0.13, 0.80), (-0.53, 0.06, 0.24, 0.70), (-0.48, 0.05, 0.22, 0.68)], "k_menthe_f", n=10)
    for k in range(3):
        pave((0, -0.600 + 0.012 * k, 0.76 - k * 0.045), (0.075, 0.02, 0.016), "k_chrome", b=0.0)
    # plancher
    decoupe([(-0.19, -0.42), (0.19, -0.42), (0.235, -0.2), (0.235, 0.16), (0.20, 0.24), (-0.20, 0.24), (-0.235, 0.16), (-0.235, -0.2)], 0.175, 0.235, "k_menthe", biseau=0.014)
    for x in (-0.15, -0.075, 0.0, 0.075, 0.15):
        pave((x, -0.09, 0.241), (0.030, 0.56, 0.014), "k_noir", b=0.004)
    # coque arrière : deux flancs renflés
    fuseau([(0.10, 0.10, 0.13, 0.42), (0.18, 0.165, 0.22, 0.46), (0.40, 0.175, 0.25, 0.475), (0.70, 0.15, 0.215, 0.475), (0.90, 0.085, 0.13, 0.47), (0.98, 0.02, 0.04, 0.46)], "k_menthe", n=14, p=2.5, bas=0.30)
    for s in (-1, 1):
        fuseau([(0.16, 0.02, 0.03, 0.40, s * 0.155), (0.24, 0.085, 0.125, 0.405, s * 0.165), (0.42, 0.115, 0.165, 0.41, s * 0.170), (0.62, 0.105, 0.15, 0.42, s * 0.160), (0.80, 0.065, 0.095, 0.435, s * 0.135), (0.92, 0.015, 0.02, 0.45, s * 0.10)], "k_menthe", n=12)
        chemin([(s * 0.262, 0.22, 0.43), (s * 0.288, 0.42, 0.44), (s * 0.262, 0.64, 0.45), (s * 0.185, 0.84, 0.455)], [0.006, 0.011, 0.010, 0.005], "k_chrome", n=6)
        for k in range(3):
            pave((s * 0.283, 0.37 + k * 0.055, 0.385), (0.014, 0.026, 0.055), "k_menthe_f", b=0.004, rot=(0.3, 0, 0))
        # rétroviseurs ronds
        chemin([(s * 0.25, -0.42, 1.09), (s * 0.30, -0.44, 1.20), (s * 0.36, -0.44, 1.25)], 0.010, "k_chrome", n=6)
        disque((s * 0.385, -0.465, 1.27), (s * 0.385, -0.435, 1.27), 0.058, "k_chrome", n=12)
        disque((s * 0.385, -0.436, 1.27), (s * 0.385, -0.430, 1.27), 0.047, "k_vitre", n=12)
        # poignées, leviers, clignotants
        chemin([(s * 0.23, -0.415, 1.065), (s * 0.40, -0.385, 1.06)], 0.030, "k_noir", n=8)
        chemin([(s * 0.23, -0.46, 1.06), (s * 0.38, -0.445, 1.045)], 0.009, "k_chrome", n=6)
        disque((s * 0.215, -0.50, 1.035), (s * 0.215, -0.52, 1.035), 0.024, "k_orange_em", n=8)
    # selle : assise, passepoil, creux entre deux places
    fuseau([(0.03, 0.07, 0.025, 0.755), (0.07, 0.135, 0.055, 0.75), (0.24, 0.165, 0.062, 0.755), (0.36, 0.16, 0.052, 0.752), (0.46, 0.165, 0.072, 0.765), (0.62, 0.150, 0.070, 0.772), (0.70, 0.08, 0.03, 0.77)], "k_cuir", n=12, p=2.8)
    decoupe(arrondi(0.33, 0.66, 0.12, 5, cy=0.365), 0.700, 0.718, "k_creme")
    # guidon et phare
    chemin([(0, -0.52, 0.55), (0, -0.44, 1.03)], 0.048, "k_menthe", n=10)
    fuseau([(-0.25, 0.045, 0.045, 1.065, -0.42), (-0.12, 0.075, 0.068, 1.075, -0.43), (0.0, 0.10, 0.082, 1.08, -0.44), (0.12, 0.075, 0.068, 1.075, -0.43), (0.25, 0.045, 0.045, 1.065, -0.42)], "k_menthe", n=10, axe="x")
    disque((0, -0.50, 1.085), (0, -0.555, 1.085), 0.085, "k_chrome", n=14)
    disque((0, -0.553, 1.085), (0, -0.572, 1.085), 0.070, "k_phare", n=14, r2=0.055)
    disque((0, -0.42, 1.15), (0, -0.38, 1.17), 0.045, "k_blanc", n=12)
    # feu, porte-bagages, clé à molette sanglée, pot
    pave((0, 0.975, 0.50), (0.10, 0.05, 0.07), "k_chrome", b=0.014)
    pave((0, 1.000, 0.50), (0.075, 0.025, 0.05), "k_rouge_em", b=0.010)
    for x in (-0.10, 0.0, 0.10):
        chemin([(x, 0.70, 0.70), (x, 0.80, 0.735), (x, 1.02, 0.735)], 0.010, "k_chrome", n=6)
    for y in (0.82, 0.92, 1.02):
        chemin([(-0.12, y, 0.737), (0.12, y, 0.737)], 0.009, "k_chrome", n=6)
    pave((0, 0.915, 0.795), (0.27, 0.19, 0.105), "k_cuir", b=0.02)
    for x in (-0.075, 0.075):
        pave((x, 0.915, 0.797), (0.028, 0.20, 0.112), "k_cuir_f", b=0.006)
    pave((0, 0.815, 0.80), (0.05, 0.012, 0.03), "k_or", b=0.004)
    chemin([(0.17, 0.30, 0.22), (0.19, 0.55, 0.17), (0.20, 0.72, 0.17)], [0.022, 0.024, 0.045], "k_gris", n=8)
    chemin([(0.20, 0.70, 0.17), (0.205, 0.93, 0.185)], 0.046, "k_chrome", n=10)


def moto():
    """Hors-la-loi : un gros chopper noir et violet"""
    essieu(0, -0.90, 0.33, 0.33, (0,), 0.10, jante="k_chrome", rayons=8)
    essieu(1, 0.76, 0.33, 0.33, (0,), 0.20, jante="k_chrome", rayons=6)
    # garde-boue en arc, qui épousent les roues
    for y, z, R, l, a0, a1, m in ((-0.90, 0.33, 0.375, 0.13, 35, 125, "k_violet"), (0.76, 0.33, 0.385, 0.24, -5, 128, "k_violet")):
        p = [(y + R * math.cos(math.radians(a)), z + R * math.sin(math.radians(a))) for a in [a0 + (a1 - a0) * i / 9 for i in range(10)]]
        q = [(y + (R + 0.022) * math.cos(math.radians(a)), z + (R + 0.022) * math.sin(math.radians(a))) for a in [a0 + (a1 - a0) * i / 9 for i in range(10)]]
        decoupe(p + list(reversed(q)), -l / 2, l / 2, m, axe="x", biseau=0.006)
        decoupe([(a[0] * 1.0, a[1] + 0.0) for a in q] + [(y + (R + 0.030) * math.cos(math.radians(a)), z + (R + 0.030) * math.sin(math.radians(a))) for a in [a1 - (a1 - a0) * i / 9 for i in range(10)]], -0.018, 0.018, "k_chrome", axe="x")
    # cadre
    for s in (-1, 1):
        chemin([(s * 0.05, -0.47, 0.90), (s * 0.11, -0.36, 0.50), (s * 0.12, -0.24, 0.22), (s * 0.12, 0.30, 0.20), (s * 0.12, 0.52, 0.30), (s * 0.13, 0.76, 0.33)], 0.024, "k_noir", n=8)
        chemin([(s * 0.04, -0.45, 0.93), (s * 0.09, 0.05, 0.70), (s * 0.12, 0.40, 0.55), (s * 0.13, 0.74, 0.35)], 0.022, "k_noir", n=8)
        # amortisseurs à ressort
        chemin([(s * 0.155, 0.70, 0.36), (s * 0.145, 0.54, 0.66)], 0.016, "k_chrome", n=6)
        for k in range(6):
            t = 0.2 + 0.11 * k
            pneu_c = (s * (0.155 - 0.01 * t), 0.70 - 0.16 * t, 0.36 + 0.30 * t)
            disque((pneu_c[0], pneu_c[1] + 0.004, pneu_c[2] - 0.008), (pneu_c[0], pneu_c[1] - 0.004, pneu_c[2] + 0.008), 0.034, "k_rouge", n=8)
    # moteur en V : carter, cylindres à ailettes, culasses, filtre
    fuseau([(-0.20, 0.10, 0.08, 0.30), (-0.14, 0.15, 0.115, 0.31), (0.16, 0.15, 0.115, 0.31), (0.24, 0.10, 0.08, 0.31)], "k_gris", n=12, p=3)
    for s in (-1, 1):
        disque((s * 0.145, 0.08, 0.31), (s * 0.172, 0.08, 0.31), 0.088, "k_chrome", n=14)
        disque((s * 0.170, 0.08, 0.31), (s * 0.180, 0.08, 0.31), 0.045, "k_violet", n=10)
    for a in (-0.42, 0.42):
        d = V((0, math.sin(a), math.cos(a)))
        o = V((0, 0.03, 0.36))
        for k in range(6):
            c_ = o + d * (0.05 + k * 0.032)
            disque(c_ - d * 0.009, c_ + d * 0.009, 0.098, "k_acier", n=12)
        disque(o, o + d * 0.24, 0.078, "k_noir", n=12)
        disque(o + d * 0.235, o + d * 0.29, 0.100, "k_chrome", n=12, r2=0.07)
    disque((0.10, 0.03, 0.56), (0.17, 0.03, 0.56), 0.062, "k_chrome", n=12)
    # réservoir en goutte, flammes sur les flancs
    fuseau([(-0.50, 0.045, 0.04, 0.88), (-0.45, 0.115, 0.085, 0.865), (-0.33, 0.165, 0.118, 0.845), (-0.18, 0.165, 0.112, 0.815), (0.0, 0.115, 0.078, 0.77), (0.13, 0.05, 0.035, 0.735)], "k_violet", n=14)
    for s in (-1, 1):
        fl = [(-0.45, 0.02), (-0.30, 0.045), (-0.16, 0.03), (-0.26, 0.018), (-0.10, 0.0), (-0.26, -0.012), (-0.18, -0.04), (-0.33, -0.032), (-0.45, -0.025)]
        def colle(x, y, z, s=s):
            u = (y + 0.30) / 0.35
            return (s * (0.166 - 0.055 * u * u) + (x if s > 0 else -x), y, z + 0.835 - (y + 0.30) * 0.17)
        decoupe(fl, 0.0, 0.010, "k_orange", axe="x", courbe=colle)
    chemin([(0, -0.48, 0.92), (0, -0.33, 0.968), (0, -0.18, 0.932), (0, 0.02, 0.85)], [0.010, 0.018, 0.018, 0.008], "k_chrome", n=6)
    disque((0, -0.30, 0.955), (0, -0.303, 0.985), 0.034, "k_chrome", n=10)
    # selle creuse et dossier
    fuseau([(0.10, 0.05, 0.025, 0.69), (0.15, 0.115, 0.045, 0.675), (0.28, 0.165, 0.048, 0.655), (0.42, 0.175, 0.055, 0.665), (0.50, 0.15, 0.070, 0.70), (0.56, 0.08, 0.05, 0.735)], "k_cuir_f", n=12, p=2.6)
    chemin([(-0.09, 0.62, 0.60), (-0.09, 0.74, 0.98), (0, 0.77, 1.05), (0.09, 0.74, 0.98), (0.09, 0.62, 0.60)], 0.014, "k_chrome", n=6)
    pave((0, 0.715, 0.90), (0.14, 0.05, 0.15), "k_cuir_f", b=0.02, rot=(-0.28, 0, 0))
    # sacoches à franges
    for s in (-1, 1):
        pave((s * 0.235, 0.66, 0.52), (0.10, 0.30, 0.20), "k_cuir", b=0.025)
        pave((s * 0.240, 0.66, 0.585), (0.112, 0.315, 0.09), "k_cuir_f", b=0.020)
        for y in (0.59, 0.73):
            pave((s * 0.297, y, 0.535), (0.010, 0.026, 0.10), "k_cuir", b=0.0)
            disque((s * 0.296, y, 0.50), (s * 0.306, y, 0.50), 0.013, "k_chrome", n=8)
    # fourche longue, phare, guidon haut
    for s in (-1, 1):
        chemin([(s * 0.095, -0.90, 0.33), (s * 0.095, -0.66, 0.64)], 0.032, "k_chrome", n=8)
        chemin([(s * 0.095, -0.67, 0.63), (s * 0.095, -0.43, 0.97)], 0.022, "k_acier", n=8)
        chemin([(s * 0.06, -0.44, 0.98), (s * 0.10, -0.46, 1.10), (s * 0.24, -0.44, 1.14), (s * 0.34, -0.38, 1.09), (s * 0.45, -0.33, 1.07)], 0.016, "k_chrome", n=8)
        chemin([(s * 0.33, -0.385, 1.093), (s * 0.455, -0.327, 1.068)], 0.027, "k_noir", n=8)
        for k in range(4):                      # franges de cuir au bout du guidon
            chemin([(s * 0.455, -0.327, 1.065), (s * (0.47 + 0.01 * k), -0.29 + 0.035 * k, 0.95 - 0.02 * (k % 2))], [0.008, 0.004], "k_cuir", n=5)
    for y, z in ((-0.63, 0.70), (-0.45, 0.955)):
        pave((0, y, z), (0.27, 0.075, 0.035), "k_gris", b=0.010, rot=(0.62, 0, 0))
    fuseau([(-0.80, 0.088, 0.088, 0.80), (-0.76, 0.098, 0.098, 0.80), (-0.68, 0.085, 0.085, 0.80), (-0.60, 0.03, 0.03, 0.80)], "k_chrome", n=14)
    disque((0, -0.798, 0.80), (0, -0.815, 0.80), 0.076, "k_phare", n=14, r2=0.060)
    # échappements en flûte, repose-pieds, feu, plaque
    for s in (-1, 1):
        for k, z in enumerate((0.20, 0.265)):
            chemin([(s * 0.12, -0.10 + k * 0.2, 0.47), (s * 0.20, -0.13 + k * 0.2, 0.36), (s * 0.215, 0.02 + k * 0.15, z), (s * 0.215, 0.45, z), (s * 0.215, 0.95 - k * 0.08, z + 0.02), (s * 0.215, 1.05 - k * 0.08, z + 0.05)], [0.024, 0.024, 0.026, 0.030, 0.034, 0.046], "k_chrome", n=10)
        chemin([(s * 0.12, -0.30, 0.30), (s * 0.26, -0.32, 0.30)], 0.018, "k_noir", n=6)
    pave((0, 1.10, 0.62), (0.10, 0.04, 0.06), "k_rouge_em", b=0.014)
    decoupe(etoile(0, 0, 0.045, 0.45, 5, 90), 1.135, 1.146, "k_or", axe="y", c=(0, 0, 0.52))
    pave((0, 1.128, 0.52), (0.15, 0.014, 0.11), "k_noir", b=0.004)


def gyropode():
    """Policier : deux grosses roues, un tablier blindé et sa rampe bleue et rouge"""
    essieu(0, 0, 0.26, 0.26, (-0.385, 0.385), 0.12, jante="k_chrome", rayons=6, moyeu="k_bleu")
    for s in (-1, 1):
        p = [(0.30 * math.cos(math.radians(a)), 0.26 + 0.30 * math.sin(math.radians(a))) for a in range(20, 161, 14)]
        q = [(0.335 * math.cos(math.radians(a)), 0.26 + 0.335 * math.sin(math.radians(a))) for a in range(160, 19, -14)]
        decoupe(p + q, s * 0.385 - 0.085, s * 0.385 + 0.085, "k_marine", axe="x", biseau=0.010)
        decoupe([(a * 1.0, b + 0.012) for a, b in q] + [(a * 0.99, b + 0.004) for a, b in reversed(q)], s * 0.385 - 0.02, s * 0.385 + 0.02, "k_blanc", axe="x")
    # plateau antidérapant
    decoupe(arrondi(0.58, 0.52, 0.08), 0.19, 0.262, "k_marine", biseau=0.014)
    decoupe(arrondi(0.48, 0.42, 0.05), 0.260, 0.275, "k_noir")
    for k in range(5):
        pave((0, -0.14 + k * 0.07, 0.277), (0.40, 0.018, 0.006), "k_gris", b=0.0)
    # tablier : bouclier blanc à damier, phares, écusson
    b = [(0.0, 0.92), (0.15, 0.90), (0.215, 0.80), (0.235, 0.55), (0.215, 0.34), (0.15, 0.20)]
    b = b + [(-x, z) for x, z in reversed(b[1:])]
    creux = lambda x, y, z: (x, y + 1.7 * x * x + (z - 0.2) * 0.10, z)
    decoupe(b, -0.335, -0.300, "k_blanc", axe="y", biseau=0.010, courbe=creux)
    decoupe([(x * 0.90, 0.55 + (z - 0.55) * 0.92) for x, z in b], -0.302, -0.292, "k_marine", axe="y", courbe=creux)
    for i in range(6):
        for j in range(2):
            x = -0.1875 + i * 0.075
            decoupe([(x - 0.0375, 0.40 + j * 0.045), (x + 0.0375, 0.40 + j * 0.045), (x + 0.0375, 0.445 + j * 0.045), (x - 0.0375, 0.445 + j * 0.045)], -0.342, -0.330, "k_bleu" if (i + j) % 2 else "k_marine", axe="y", courbe=creux)
    decoupe(etoile(0, 0.66, 0.085, 0.5, 6, 90), -0.350, -0.330, "k_or", axe="y", biseau=0.004, courbe=creux)
    decoupe(rond(0, 0.66, 0.034, 10), -0.358, -0.340, "k_bleu", axe="y", courbe=creux)
    for s in (-1, 1):
        disque((s * 0.13, -0.285, 0.285), (s * 0.13, -0.315, 0.285), 0.044, "k_chrome", n=12)
        disque((s * 0.13, -0.313, 0.285), (s * 0.13, -0.328, 0.285), 0.034, "k_phare", n=12)
    chemin([(-0.26, -0.30, 0.14), (0.0, -0.40, 0.14), (0.26, -0.30, 0.14)], 0.024, "k_chrome", n=8)
    # colonne, pupitre, guidon
    chemin([(0, -0.24, 0.30), (0, -0.20, 1.10)], 0.040, "k_gris", n=10)
    pave((0, -0.205, 1.135), (0.32, 0.17, 0.10), "k_marine", b=0.026, rot=(0.25, 0, 0))
    pave((0, -0.170, 1.185), (0.15, 0.09, 0.012), "k_cyan_em", b=0.004, rot=(0.25, 0, 0))
    for s in (-1, 1):
        chemin([(s * 0.13, -0.20, 1.13), (s * 0.24, -0.19, 1.14), (s * 0.40, -0.14, 1.13)], 0.020, "k_chrome", n=8)
        chemin([(s * 0.27, -0.183, 1.138), (s * 0.41, -0.137, 1.13)], 0.030, "k_noir", n=8)
    # la rampe : bleue d'un côté, rouge de l'autre
    pave((0, -0.275, 1.215), (0.36, 0.09, 0.022), "k_gris", b=0.006)
    for s, m in ((-1, "k_bleu_em"), (1, "k_rouge_em")):
        fuseau([(s * 0.025, 0.040, 0.036, 1.245, -0.275), (s * 0.15, 0.040, 0.036, 1.245, -0.275), (s * 0.178, 0.022, 0.020, 1.238, -0.275)], m, n=10, axe="x")
    disque((0, -0.275, 1.222), (0, -0.275, 1.275), 0.026, "k_chrome", n=10)
    # antenne et sirène
    chemin([(0.18, 0.21, 0.26), (0.20, 0.25, 0.75), (0.205, 0.30, 1.05)], [0.012, 0.007, 0.004], "k_noir", n=5)
    boule((0.205, 0.30, 1.055), 0.020, "k_rouge_em", sub=1)
    pave((-0.14, 0.245, 0.32), (0.17, 0.10, 0.12), "k_blanc", b=0.018)
    pave((-0.14, 0.298, 0.32), (0.10, 0.012, 0.028), "k_bleu", b=0.0)


def hoverboard():
    """Scientifique : une planche à plasma, deux anneaux qui la portent, une fiole en réacteur"""
    demi = [(0.0, -0.80), (0.07, -0.74), (0.13, -0.60), (0.17, -0.42), (0.155, -0.18), (0.145, 0.0), (0.155, 0.2), (0.20, 0.42), (0.21, 0.58), (0.13, 0.64), (0.0, 0.62)]
    tour = demi + [(-x, y) for x, y in reversed(demi[1:-1])]
    nez = lambda x, y, z: (x, y, z + max(0.0, -y - 0.42) ** 2 * 0.9)
    ech = lambda k: [(x * k, (y + 0.05) * k - 0.05) for x, y in tour]
    decoupe(ech(0.92), 0.105, 0.128, "k_gris", biseau=0.010, courbe=nez)
    decoupe(ech(0.99), 0.126, 0.138, "k_cyan_em", courbe=nez)
    decoupe(ech(1.02), 0.136, 0.166, "k_blanc", biseau=0.010, courbe=nez)
    decoupe([(x * 0.74, (y + 0.05) * 0.80 - 0.02) for x, y in tour], 0.165, 0.174, "k_noir", courbe=nez)
    for k in range(3):                          # chevrons lumineux sur l'antidérapant
        y = -0.10 + k * 0.12
        decoupe([(-0.075, y + 0.045), (0, y), (0.075, y + 0.045), (0.075, y + 0.068), (0, y + 0.023), (-0.075, y + 0.068)], 0.172, 0.178, "k_cyan_em")
    # deux anneaux de sustentation portés par des bras
    for y in (-0.36, 0.40):
        for s in (-1, 1):
            c_ = (s * 0.285, y, 0.10)
            chemin([(c_[0] + 0.105 * math.cos(math.tau * i / 18), c_[1] + 0.105 * math.sin(math.tau * i / 18), c_[2]) for i in range(18)], 0.028, "k_blanc", n=8, ferme=True)
            chemin([(c_[0] + 0.105 * math.cos(math.tau * i / 18), c_[1] + 0.105 * math.sin(math.tau * i / 18), c_[2] - 0.026) for i in range(18)], 0.012, "k_cyan_em", n=6, ferme=True)
            disque((*c_[:2], 0.085), (*c_[:2], 0.120), 0.032, "k_acier", n=10)
            for k in range(3):
                a = math.tau * k / 3 + 0.5
                pave((c_[0] + 0.055 * math.cos(a), c_[1] + 0.055 * math.sin(a), 0.10), (0.10, 0.030, 0.010), "k_acier", b=0.0, rot=(0.35, 0, a))
            chemin([(s * 0.12, y, 0.125), (s * 0.19, y, 0.115)], 0.026, "k_gris", n=8)
    # la fiole de plasma, couchée à l'arrière
    disque((0, 0.50, 0.235), (0, 0.545, 0.235), 0.062, "k_acier", n=12)
    fuseau([(0.545, 0.040, 0.040, 0.235), (0.57, 0.066, 0.066, 0.235), (0.68, 0.070, 0.070, 0.235), (0.74, 0.040, 0.040, 0.235)], "k_cyan_em", n=12)
    for a in (45, 135, 225, 315):
        x, z = 0.076 * math.cos(math.radians(a)), 0.235 + 0.076 * math.sin(math.radians(a))
        chemin([(x * 0.85, 0.53, 0.235 + (z - 0.235) * 0.85), (x, 0.60, z), (x * 0.7, 0.75, 0.235 + (z - 0.235) * 0.7)], 0.010, "k_blanc", n=6)
    disque((0, 0.735, 0.235), (0, 0.775, 0.235), 0.050, "k_acier", n=12, r2=0.062)
    pave((0, 0.52, 0.185), (0.10, 0.09, 0.05), "k_gris", b=0.010)
    for s, m in ((-1, "k_rouge"), (1, "k_jaune")):
        chemin([(s * 0.045, 0.50, 0.235), (s * 0.11, 0.42, 0.225), (s * 0.13, 0.30, 0.172)], 0.010, m, n=6)
    chemin([(-0.15, 0.55, 0.16), (-0.16, 0.57, 0.36)], [0.008, 0.005], "k_acier", n=5)
    boule((-0.16, 0.57, 0.372), 0.020, "k_rouge_em", sub=1)


def nuage():
    """Samouraï : un nuage d'estampe, volutes dessinées sur le pourtour, traîne effilée"""
    # le corps : des boules serrées, aplaties, rouge laque
    for x, y, r, m in ((0, -0.10, 0.27, "k_rouge"), (0, 0.18, 0.25, "k_rouge"), (0, -0.40, 0.22, "k_rouge"), (-0.17, -0.24, 0.19, "k_rouge"), (0.17, -0.22, 0.19, "k_rouge"), (-0.19, 0.08, 0.19, "k_rouge"), (0.19, 0.10, 0.19, "k_rouge"),
                       (-0.12, 0.36, 0.17, "k_rouge_f"), (0.13, 0.38, 0.17, "k_rouge_f"), (0, 0.52, 0.14, "k_rouge_f")):
        boule((x, y, 0.105), r, m, sz=0.066 / r * (1.0 if m == "k_rouge" else 0.86))
    decoupe([(0.17 * math.cos(math.tau * i / 18) * (1 + 0.06 * math.cos(6 * math.tau * i / 18)), -0.02 + 0.40 * math.sin(math.tau * i / 18)) for i in range(18)], 0.150, 0.172, "k_rouge_f", biseau=0.008)
    # bouffées rondes tout autour, chacune avec sa volute claire dessinée dessus
    for s in (-1, 1):
        for y, r, k in ((-0.50, 0.150, 1), (-0.20, 0.180, -1), (0.14, 0.165, 1), (0.42, 0.130, -1)):
            x = s * (0.27 - 0.30 * (y + 0.1) ** 2)
            boule((x, y, 0.115), r, "k_rouge" if y < 0.3 else "k_rouge_f", sz=0.62)
            n0 = len(PARTS)
            spirale(0, 0, 0, r * 0.66, 1.5, "k_blanc", ep=r * 0.15, sens=s * k, axe="z", a0=1.2, n=22)
            spirale(0, 0, r * 0.05, r * 0.66, 1.5, "k_or_em", ep=r * 0.085, sens=s * k, axe="z", a0=1.2, n=22)
            for o in PARTS[n0:]:                # la volute épouse la boule, penchée vers l'extérieur
                for v in o.data.vertices:
                    d2 = v.co.x ** 2 + v.co.y ** 2
                    h = 0.62 * math.sqrt(max(r * r - d2, 0.0))
                    q = V((v.co.x + s * r * 0.20, v.co.y, 0))
                    h = 0.62 * math.sqrt(max(r * r - q.x ** 2 - q.y ** 2, 0.0))
                    v.co = V((x + q.x, y + q.y, 0.115 + h + v.co.z))
    # la proue s'enroule comme une vague
    p, rr = [], []
    for i in range(20):
        u = i / 19.0
        a = -0.5 * math.pi - 1.35 * math.tau * u
        q = 0.135 * (1.0 - 0.80 * u)
        p.append((0, -0.62 + q * math.cos(a), 0.225 + q * math.sin(a)))
        rr.append(0.062 * (1.0 - 0.62 * u))
    chemin([(0, -0.30, 0.10), (0, -0.46, 0.095)] + p, [0.09, 0.075] + rr, "k_rouge", n=9, plat=1.0)
    for sx in (-1, 1):
        chemin([(sx * (r + 0.001), y, z) for (_, y, z), r in zip(p, rr)], [r * 0.30 for r in rr], "k_or_em", n=6)
    for x, dz, L, m in ((0.0, 0.03, 0.62, "k_rouge"), (-0.13, 0.0, 0.42, "k_rouge_f"), (0.14, 0.0, 0.46, "k_rouge_f")):
        chemin([(x, 0.45, 0.10), (x * 1.15 + 0.03, 0.45 + L * 0.4, 0.125 + dz), (x * 1.1 - 0.03, 0.45 + L * 0.75, 0.115 + dz * 2), (x, 0.45 + L, 0.15 + dz * 3)], [0.085, 0.060, 0.032, 0.004], m, n=8)
    for x in (-0.055, 0.06):
        chemin([(x, 0.42, 0.165), (x * 1.3, 0.66, 0.165), (x * 0.6, 0.86, 0.18)], [0.016, 0.013, 0.003], "k_or_em", n=6)
    # perles d'or qui l'accompagnent
    for x, y, z, r in ((0.36, -0.42, 0.24, 0.022), (-0.38, 0.30, 0.22, 0.026), (0.34, 0.52, 0.18, 0.018), (-0.30, -0.62, 0.20, 0.018)):
        boule((x, y, z), r, "k_or_em", sub=1)


def jet():
    """Pilote : un vieux chasseur réduit, ouïes de requin, cocardes, deux tuyères"""
    fuseau([(-0.98, 0.012, 0.012, 0.165), (-0.90, 0.055, 0.045, 0.17), (-0.72, 0.105, 0.072, 0.175), (-0.45, 0.145, 0.085, 0.175), (-0.1, 0.165, 0.085, 0.170), (0.35, 0.155, 0.080, 0.170), (0.60, 0.125, 0.070, 0.175)], "k_acier", n=14, p=2.6)
    fuseau([(-0.995, 0.006, 0.006, 0.165), (-0.90, 0.060, 0.050, 0.17), (-0.80, 0.092, 0.069, 0.174)], "k_rouge", n=14, p=2.6)
    # bouche de requin et yeux
    for s in (-1, 1):
        for k in range(5):
            y = -0.76 + k * 0.052
            x = 0.098 + k * 0.0085
            decoupe([(y - 0.026, 0.172), (y + 0.026, 0.172), (y, 0.128)], x - 0.012, x + 0.012, "k_blanc", axe="x", c=(0, 0, 0)) if s > 0 else decoupe([(y - 0.026, 0.172), (y + 0.026, 0.172), (y, 0.128)], -x - 0.012, -x + 0.012, "k_blanc", axe="x")
        disque((s * 0.098, -0.70, 0.208), (s * 0.122, -0.70, 0.213), 0.026, "k_blanc", n=10)
        disque((s * 0.118, -0.705, 0.211), (s * 0.128, -0.705, 0.214), 0.012, "k_noir", n=8)
        # aile en flèche : saumon rouge, cocarde, missile
        a = [(0.13, -0.18), (0.62, 0.22), (0.66, 0.38), (0.60, 0.40), (0.13, 0.34)]
        decoupe([(s * x, y) for x, y in a], 0.150, 0.178, "k_acier", biseau=0.008)
        decoupe([(s * x, y) for x, y in ((0.53, 0.145), (0.625, 0.218), (0.668, 0.385), (0.60, 0.408), (0.53, 0.392))], 0.146, 0.182, "k_rouge", biseau=0.006)
        for r, m, z in ((0.075, "k_bleu", 0.183), (0.050, "k_blanc", 0.186), (0.026, "k_rouge", 0.189)):
            decoupe(rond(s * 0.39, 0.195, r, 14), 0.176, z, m)
        fuseau([(-0.14, 0.004, 0.004, 0.115, s * 0.50), (-0.05, 0.028, 0.028, 0.115, s * 0.50), (0.30, 0.028, 0.028, 0.115, s * 0.50), (0.34, 0.018, 0.018, 0.115, s * 0.50)], "k_blanc", n=8)
        for t in (0, 90):
            pave((s * 0.50, 0.29, 0.115), (0.11, 0.06, 0.008), "k_rouge", b=0.0, rot=(0, math.radians(t + 45), 0))
        # empennage et tuyères
        decoupe([(0.34, 0.20), (0.60, 0.46), (0.70, 0.46), (0.64, 0.19)], s * 0.12 - 0.011, s * 0.12 + 0.011, "k_rouge", axe="x", biseau=0.005, courbe=lambda x, y, z, s=s: (x + s * (z - 0.2) * 0.28, y, z))
        disque((s * 0.075, 0.55, 0.17), (s * 0.075, 0.70, 0.17), 0.066, "k_gris", n=12, r2=0.056)
        disque((s * 0.075, 0.69, 0.17), (s * 0.075, 0.708, 0.17), 0.060, "k_orange_em", n=12, r2=0.046)
        lp_cone("p", (s * 0.075, 0.70, 0.17), (s * 0.075, 0.88, 0.17), 0.042, "k_feu", n=10, r2=0.0)
        # entrées d'air
        pave((s * 0.165, -0.20, 0.165), (0.075, 0.30, 0.095), "k_acier", b=0.018)
        pave((s * 0.167, -0.352, 0.165), (0.050, 0.012, 0.068), "k_noir", b=0.0)
    # verrière repliée devant, plateau antidérapant, rivets
    fuseau([(-0.60, 0.012, 0.008, 0.25), (-0.54, 0.060, 0.048, 0.245), (-0.44, 0.075, 0.070, 0.245), (-0.36, 0.055, 0.050, 0.25), (-0.33, 0.015, 0.012, 0.25)], "k_vitre", n=10)
    chemin([(-0.074, -0.44, 0.25), (-0.055, -0.445, 0.30), (0, -0.445, 0.318), (0.055, -0.445, 0.30), (0.074, -0.44, 0.25)], 0.010, "k_chrome", n=6)
    decoupe(arrondi(0.24, 0.78, 0.07, 5, cy=0.10), 0.246, 0.262, "k_noir")
    for k in range(4):
        pave((0, -0.16 + k * 0.17, 0.264), (0.17, 0.018, 0.006), "k_jaune", b=0.0)


def brancard():
    """Médecin : un brancard de course, perfusion au vent, deux bouteilles d'oxygène en réacteurs"""
    for i, y in enumerate((-0.54, 0.54)):
        essieu(i, y, 0.09, 0.09, (-0.30, 0.30), 0.055, jante="k_chrome", rayons=4, moyeu="k_rouge")
        for s in (-1, 1):
            for d in (-1, 1):
                chemin([(s * 0.30 + d * 0.036, y, 0.09), (s * 0.30 + d * 0.036, y, 0.185)], 0.009, "k_acier", n=5)
            pave((s * 0.30, y, 0.195), (0.095, 0.06, 0.028), "k_acier", b=0.006)
            chemin([(s * 0.30, y, 0.20), (s * 0.27, y * 0.86, 0.265)], 0.020, "k_chrome", n=8)
    # croisillons
    for s in (-1, 1):
        chemin([(s * 0.26, -0.42, 0.13), (s * 0.26, 0.42, 0.26)], 0.014, "k_acier", n=6)
        chemin([(s * 0.25, 0.42, 0.13), (s * 0.25, -0.42, 0.26)], 0.014, "k_acier", n=6)
        disque((s * 0.235, 0, 0.195), (s * 0.282, 0, 0.195), 0.024, "k_rouge", n=8)
    chemin([(-0.255, 0.42, 0.13), (0.255, 0.42, 0.13)], 0.012, "k_acier", n=6)
    chemin([(-0.255, -0.42, 0.13), (0.255, -0.42, 0.13)], 0.012, "k_acier", n=6)
    # cadre, matelas capitonné, tête relevée
    decoupe(arrondi(0.62, 1.40, 0.10, 6), 0.255, 0.290, "k_chrome", biseau=0.010)
    decoupe(arrondi(0.57, 0.94, 0.06, 5, cy=0.20), 0.288, 0.375, "k_blanc", biseau=0.024)
    pave((0, -0.48, 0.385), (0.56, 0.44, 0.085), "k_blanc", b=0.026, rot=(-0.24, 0, 0))
    fuseau([(-0.21, 0.050, 0.030, 0.455, -0.52), (-0.17, 0.095, 0.045, 0.460, -0.52), (0.17, 0.095, 0.045, 0.460, -0.52), (0.21, 0.050, 0.030, 0.455, -0.52)], "k_menthe", n=10, p=2.8, axe="x")
    # drap bordé, plis, sangles à boucle, grande croix
    decoupe(arrondi(0.60, 0.44, 0.05, 4, cy=0.455), 0.300, 0.384, "k_menthe", biseau=0.018)
    pave((0, 0.245, 0.380), (0.585, 0.05, 0.022), "k_blanc", b=0.008)
    for y in (0.36, 0.58):
        pave((0, y, 0.342), (0.625, 0.045, 0.094), "k_rouge", b=0.008)
        pave((0.10, y, 0.391), (0.06, 0.062, 0.010), "k_chrome", b=0.003)
    for s in ((0.27, 0.085), (0.085, 0.27)):
        pave((0, 0.05, 0.379), (*s, 0.012), "k_rouge", b=0.004)
    # barrières
    for s in (-1, 1):
        chemin([(s * 0.315, -0.22, 0.28), (s * 0.325, -0.20, 0.41), (s * 0.325, -0.12, 0.46), (s * 0.325, 0.38, 0.46), (s * 0.325, 0.46, 0.41), (s * 0.315, 0.48, 0.28)], 0.015, "k_chrome", n=8)
        for y in (0.0, 0.13, 0.26):
            chemin([(s * 0.318, y, 0.28), (s * 0.325, y, 0.46)], 0.009, "k_chrome", n=6)
    # potence et poche de perfusion
    chemin([(0.27, 0.62, 0.27), (0.275, 0.66, 0.92), (0.26, 0.68, 1.02), (0.18, 0.69, 1.045), (0.13, 0.69, 1.02)], 0.012, "k_chrome", n=6)
    fuseau([(0.085, 0.020, 0.05, 0.90, 0.69), (0.10, 0.030, 0.075, 0.90, 0.69), (0.16, 0.030, 0.075, 0.90, 0.69), (0.175, 0.020, 0.05, 0.90, 0.69)], "k_givre", n=10, p=3, axe="x")
    pave((0.13, 0.69, 0.865), (0.075, 0.066, 0.07), "k_rouge", b=0.008)
    chemin([(0.13, 0.69, 0.985), (0.13, 0.69, 1.02)], 0.010, "k_chrome", n=6)
    chemin([(0.13, 0.69, 0.83), (0.12, 0.66, 0.68), (0.17, 0.62, 0.52), (0.14, 0.55, 0.39)], 0.007, "k_blanc", n=5)
    # bouteilles d'oxygène : elles poussent
    for s in (-1, 1):
        fuseau([(0.42, 0.018, 0.018, 0.185, s * 0.135), (0.46, 0.058, 0.058, 0.185, s * 0.135), (0.74, 0.058, 0.058, 0.185, s * 0.135), (0.78, 0.032, 0.032, 0.185, s * 0.135)], "k_vert_c", n=12)
        disque((s * 0.135, 0.54, 0.185), (s * 0.135, 0.58, 0.185), 0.061, "k_blanc", n=12)
        disque((s * 0.135, 0.77, 0.185), (s * 0.135, 0.84, 0.185), 0.034, "k_acier", n=10, r2=0.055)
        lp_cone("p", (s * 0.135, 0.83, 0.185), (s * 0.135, 0.98, 0.185), 0.040, "k_cyan_em", n=10, r2=0.0)
    # gyrophare devant, sur l'arceau
    chemin([(-0.27, -0.62, 0.28), (-0.27, -0.73, 0.42), (-0.20, -0.76, 0.46), (0.20, -0.76, 0.46), (0.27, -0.73, 0.42), (0.27, -0.62, 0.28)], 0.018, "k_chrome", n=8)
    for x, m in ((-0.10, "k_bleu_em"), (0.10, "k_rouge_em")):
        disque((x, -0.76, 0.47), (x, -0.76, 0.525), 0.038, m, n=10, r2=0.028)


# ---------------------------------------------------------------- export

def produire_un(nom, fn):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats()
    PARTS.clear()
    PIECES.clear()
    fn()
    bpy.ops.object.select_all(action="DESELECT")
    for o in PARTS:
        o.select_set(True)
    bpy.context.view_layer.objects.active = PARTS[0]
    bpy.ops.object.join()
    corps = bpy.context.active_object
    corps.name = "corps"
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "vehicule_%s.glb" % nom), export_format="GLB", use_selection=True, export_apply=True, export_yup=True, export_materials="EXPORT", export_animations=False)
    print("SKATE", nom, sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in bpy.data.objects if o.type == "MESH"), "triangles", len(corps.data.materials), "matières")


for f in (grimoire, planche_chat, palette, basket, bulldozer, bouclier, lingot, radeau, frigo, vespa, moto, gyropode, hoverboard, nuage, jet, brancard):
    if not SEUL or f.__name__ in SEUL:
        produire_un(f.__name__, f)
