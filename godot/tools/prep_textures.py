"""Prépare les textures du jeu Godot à partir des matériaux CC0 d'ambientCG (https://ambientcg.com).

Usage : python godot/tools/prep_textures.py <dossier où les zip ambientCG 1K-JPG sont décompressés>
Chaque matériau est attendu dans <dossier>/<Id>/<Id>_1K-JPG_*.jpg.

Sorties (godot/assets/textures/) :
- terrain/<nom>_alb_h.png  : couleur RGB + hauteur en alpha (format attendu par Terrain3D)
- terrain/<nom>_nrm_r.png  : normale OpenGL RGB + rugosité en alpha
- <nom>_color.jpg, <nom>_normal.jpg, <nom>_rough.jpg : matériaux classiques (routes, place, écorce)
- foliage/leaves_beech.png, foliage/leaves_fir.png, foliage/grass_blades.png : cartes de feuillage composées
"""
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter

SRC = Path(sys.argv[1])
OUT = Path(__file__).resolve().parents[1] / 'assets' / 'textures'
(OUT / 'terrain').mkdir(parents=True, exist_ok=True)
(OUT / 'foliage').mkdir(parents=True, exist_ok=True)
random.seed(7)


def mat(asset, kind):
    return Image.open(SRC / asset / f'{asset}_1K-JPG_{kind}.jpg')


# --- Terrain : paquets couleur + hauteur, normale + rugosité ---
TERRAIN = {'grass': 'Grass004', 'rock': 'Rock030', 'forest': 'Ground037', 'gravel': 'Gravel023'}
for name, asset in TERRAIN.items():
    col = mat(asset, 'Color').convert('RGB')
    disp = mat(asset, 'Displacement').convert('L').resize(col.size)
    nrm = mat(asset, 'NormalGL').convert('RGB').resize(col.size)
    rough = mat(asset, 'Roughness').convert('L').resize(col.size)
    Image.merge('RGBA', (*col.split(), disp)).save(OUT / 'terrain' / f'{name}_alb_h.png', optimize=True)
    Image.merge('RGBA', (*nrm.split(), rough)).save(OUT / 'terrain' / f'{name}_nrm_r.png', optimize=True)
    print('terrain', name)

# --- Matériaux classiques ---
CLASSIC = {'asphalt': 'Asphalt033', 'paving': 'PavingStones070', 'bark': 'Bark014'}
for name, asset in CLASSIC.items():
    mat(asset, 'Color').convert('RGB').save(OUT / f'{name}_color.jpg', quality=90)
    mat(asset, 'NormalGL').convert('RGB').save(OUT / f'{name}_normal.jpg', quality=92)
    mat(asset, 'Roughness').convert('L').save(OUT / f'{name}_rough.jpg', quality=90)
    print('matériau', name)


def cutouts(asset, boxes):
    """Découpe les feuilles d'un atlas ambientCG (couleur + opacité) en images RGBA."""
    col = mat(asset, 'Color').convert('RGB')
    op = mat(asset, 'Opacity').convert('L').resize(col.size)
    rgba = Image.merge('RGBA', (*col.split(), op))
    out = []
    for b in boxes:
        piece = rgba.crop(b)
        bbox = piece.getchannel('A').point(lambda v: 255 if v > 40 else 0).getbbox()
        if bbox:
            out.append(piece.crop(bbox))
    return out


def vary(leaf, k):
    """Variation de teinte et de luminosité d'une feuille."""
    r, g, b, a = leaf.split()
    rgb = Image.merge('RGB', (r, g, b))
    rgb = ImageEnhance.Brightness(rgb).enhance(k)
    rgb = ImageEnhance.Color(rgb).enhance(random.uniform(.85, 1.1))
    return Image.merge('RGBA', (*rgb.split(), a))


def paste(dst, img, cx, cy):
    dst.alpha_composite(img, (int(cx - img.width / 2), int(cy - img.height / 2)))


# --- Grappe de feuilles de hêtre (arbres feuillus) ---
S = 1024
beech = cutouts('LeafSet024', [(x * 341, y * 341, x * 341 + 341, y * 341 + 341) for y in range(3) for x in range(3)])
card = Image.new('RGBA', (S, S), (0, 0, 0, 0))
d = ImageDraw.Draw(card)
twigs = []
for i in range(13):  # petites branches qui partent du bas vers l'extérieur
    a = math.radians(-90 + (i / 12 - .5) * 150 + random.uniform(-8, 8))
    L = random.uniform(.5, .72) * S
    x0, y0 = S / 2 + random.uniform(-20, 20), S * .97
    x1, y1 = x0 + math.cos(a) * L, y0 + math.sin(a) * L
    d.line([(x0, y0), (x1, y1)], fill=(72, 52, 36, 255), width=6)
    twigs.append((x0, y0, x1, y1))
for n in range(420):  # feuilles le long des branches, de plus en plus denses vers les bouts
    x0, y0, x1, y1 = random.choice(twigs)
    t = random.uniform(.2, 1.0) ** .7
    cx, cy = x0 + (x1 - x0) * t + random.uniform(-55, 55), y0 + (y1 - y0) * t + random.uniform(-55, 55)
    if math.hypot(cx - S / 2, cy - S / 2) > S * .47:
        continue
    leaf = vary(random.choice(beech), random.uniform(.72, 1.12))
    sc = random.uniform(.2, .3)
    leaf = leaf.resize((int(leaf.width * sc), int(leaf.height * sc)), Image.LANCZOS)
    ang = math.degrees(math.atan2(cy - y0, cx - x0)) + 90 + random.uniform(-50, 50)
    leaf = leaf.rotate(-ang, resample=Image.BICUBIC, expand=True)
    paste(card, leaf, cx, cy)
card.save(OUT / 'foliage' / 'leaves_beech.png', optimize=True)
print('feuillage hêtre')

# --- Branche de sapin (conifères) : rameaux disposés le long d'un axe horizontal ---
fir = cutouts('LeafSet019', [(0, 0, 1024, 300), (0, 300, 1024, 640), (0, 640, 1024, 1024)])
card = Image.new('RGBA', (S, S // 2), (0, 0, 0, 0))
d = ImageDraw.Draw(card)
d.line([(0, S // 4), (S, S // 4)], fill=(70, 50, 34, 255), width=9)
for n in range(26):
    t = n / 25
    sprig = vary(random.choice(fir), random.uniform(.7, 1.05))
    sc = .42 + .2 * (1 - t)
    sprig = sprig.resize((int(sprig.width * sc), int(sprig.height * sc)), Image.LANCZOS)
    side = -1 if n % 2 else 1
    sprig = sprig.rotate(side * random.uniform(20, 45), resample=Image.BICUBIC, expand=True)
    paste(card, sprig, 60 + t * (S - 200), S // 4 + side * random.uniform(10, 60))
card.save(OUT / 'foliage' / 'leaves_fir.png', optimize=True)
print('feuillage sapin')

# --- Touffe d'herbe (brins dessinés) ---
G = 512
grass = Image.new('RGBA', (G, G), (0, 0, 0, 0))
d = ImageDraw.Draw(grass)
for n in range(260):
    x = random.uniform(10, G - 10)
    h = random.uniform(.45, .98) * G
    w = random.uniform(5, 11)
    bend = random.uniform(-.25, .25) * h
    g = random.randint(95, 165)
    base = (int(g * .42), g, int(g * .3), 255)
    tip = (int(g * .75), min(255, g + 40), int(g * .4), 255)
    steps = 8
    for s in range(steps):  # brin effilé, du pied à la pointe
        t0, t1 = s / steps, (s + 1) / steps
        cx0, cx1 = x + bend * t0 * t0, x + bend * t1 * t1
        w0, w1 = w * (1 - t0), w * (1 - t1)
        y0, y1 = G - t0 * h, G - t1 * h
        c = tuple(int(base[i] + (tip[i] - base[i]) * t1) for i in range(4))
        d.polygon([(cx0 - w0 / 2, y0), (cx0 + w0 / 2, y0), (cx1 + w1 / 2, y1), (cx1 - w1 / 2, y1)], fill=c)
grass.save(OUT / 'foliage' / 'grass_blades.png', optimize=True)
print('herbe')
