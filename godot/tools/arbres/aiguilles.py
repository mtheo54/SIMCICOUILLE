"""Dessine le rameau de sapin (aiguilles) du feuillage : python3 tools/arbres/aiguilles.py. Dessin original."""
import math, random
from PIL import Image, ImageDraw
random.seed(4)
L, H, K = 192, 300, 4
im = Image.new("RGBA", (L * K, H * K), (52, 92, 58, 0)); d = ImageDraw.Draw(im)
def rameau(x0, y0, a, long, larg):
    n = int(long / 2.6)
    for i in range(n):
        t = i / n; x = x0 + math.cos(a) * long * t; y = y0 - math.sin(a) * long * t
        for c in (-1, 1):
            b = a + c * (0.85 - 0.35 * t) + random.uniform(-.12, .12); l = larg * (1 - t * 0.6) * random.uniform(.8, 1.1); v = random.randint(-16, 26)
            d.line([(x * K, y * K), ((x + math.cos(b) * l) * K, (y - math.sin(b) * l) * K)], fill=(60 + v, 108 + v, 66 + v, 255), width=int(3.0 * K))
    d.line([(x0 * K, y0 * K), ((x0 + math.cos(a) * long) * K, (y0 - math.sin(a) * long) * K)], fill=(84, 62, 42, 255), width=3 * K)
rameau(96, 298, math.pi / 2, 280, 26)
for i in range(7):
    t = i / 7
    for c in (-1, 1):
        rameau(96, 280 - t * 215, math.pi / 2 + c * (1.0 - 0.25 * t), 92 * (1 - t * 0.72), 17)
im.resize((L, H), Image.LANCZOS).save("assets/monde/arbres/aiguilles.png")
