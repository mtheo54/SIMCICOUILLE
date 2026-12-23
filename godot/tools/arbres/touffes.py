"""Planche des touffes d'herbe : python3 tools/arbres/touffes.py
Quatre cases de 256 : touffe (texture CC0 de FabinhoSC, livrée avec SimpleGrassTextured), touffe basse, fleurs, épis (dessins originaux).
L'herbe est enregistrée en gris (teintée par le shader), les fleurs gardent leurs couleurs."""
import math
import random
from PIL import Image, ImageDraw
random.seed(5)
D = "assets/monde/herbe/"
src = Image.open(D + "touffe_cc0.png").convert("RGBA")
px = src.load()
for y in range(256):
    for x in range(256):
        r, g, b, a = px[x, y]
        v = min(255, int(40 + g * 1.02))
        px[x, y] = (v, v, v, a)
K = 4
out = Image.new("RGBA", (1024, 256), (170, 170, 170, 0))
def poser(im, i):
    out.paste(im, (i * 256, 0))
poser(src, 0)
bas = src.transpose(Image.FLIP_LEFT_RIGHT).resize((256, 190), Image.LANCZOS)
c = Image.new("RGBA", (256, 256), (170, 170, 170, 0)); c.paste(bas, (0, 66)); poser(c, 1)
def tige(d, x0, x1, h, larg=3):
    pts = [(x0 + (x1 - x0) * t * t, 256 - h * t) for t in [i / 14 for i in range(15)]]
    for i in range(14):
        v = int(110 + 90 * i / 14)
        d.line([(pts[i][0] * K, pts[i][1] * K), (pts[i + 1][0] * K, pts[i + 1][1] * K)], fill=(v, v, v, 255), width=int(larg * K))
    return pts[-1]
def fleurs():
    f = Image.new("RGBA", (256 * K, 256 * K), (170, 170, 170, 0)); d = ImageDraw.Draw(f)
    for i, coul in enumerate([(255, 240, 222), (255, 205, 70), (255, 140, 190), (170, 140, 255), (255, 240, 222), (255, 120, 90)]):
        x0 = 60 + i * 26; x, y = tige(d, x0, x0 + random.uniform(-34, 34), random.uniform(120, 225)); r = random.uniform(6.5, 9)
        for p in range(6):
            a = p * math.tau / 6 + i; px_, py = x + math.cos(a) * r, y + math.sin(a) * r * .8
            d.ellipse([(px_ - r * .62) * K, (py - r * .55) * K, (px_ + r * .62) * K, (py + r * .55) * K], fill=(*coul, 255))
        d.ellipse([(x - r * .5) * K, (y - r * .45) * K, (x + r * .5) * K, (y + r * .45) * K], fill=(250, 190, 40, 255) if coul[1] != 205 else (190, 110, 30, 255))
    f = f.resize((256, 256), Image.LANCZOS); base = c.copy(); base.alpha_composite(f); return base
poser(fleurs(), 2)
def epis():
    f = Image.new("RGBA", (256 * K, 256 * K), (170, 170, 170, 0)); d = ImageDraw.Draw(f)
    for i in range(11):
        x0 = 40 + i * 17; x1 = x0 + random.uniform(-40, 40); h = random.uniform(150, 235); x, y = tige(d, x0, x1, h, 2.6)
        p = (x1 - x0) * 2 / h
        for k in range(8):
            r = 1.2 + 2.2 * math.sin(math.pi * (k + 1) / 9)
            for c_ in (-1, 1):
                gx, gy = x - p * k * 5 + c_ * r, y + k * 5.5 + (2.5 if c_ > 0 else 0)
                v = random.randint(190, 250)
                d.ellipse([(gx - r) * K, (gy - 3.6) * K, (gx + r) * K, (gy + 3.6) * K], fill=(v, v, v, 255))
        d.line([(x * K, y * K), ((x + p * 9) * K, (y - 11) * K)], fill=(215, 215, 215, 255), width=6)
    return f.resize((256, 256), Image.LANCZOS)
poser(epis(), 3)
# couleur sous le vide : gris clair, pas de liseré noir
fond = Image.new("RGBA", out.size, (170, 170, 170, 255)); fond.alpha_composite(out); fond.putalpha(out.getchannel("A")); fond.save(D + "touffes.png")
