"""Bouquets de feuilles des arbres simplifiés : python3 tools/arbres/bouquets.py
Beaucoup de petits rameaux sur une carte, pour que les grandes cartes ne montrent pas de feuilles géantes."""
import math
import random
from PIL import Image
def bouquet(src, dst, n, part):
    random.seed(7)
    r = Image.open(src).convert("RGBA"); T = 256; im = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    r = r.resize((int(T * part * r.width / r.height), int(T * part)), Image.LANCZOS)
    for i in range(n):
        d = math.sqrt((i + .5) / n) * T * 0.36; a = i * 2.39996
        x, y = T / 2 + math.cos(a) * d, T / 2 + math.sin(a) * d
        k = r.rotate(-math.degrees(a) - 90 + random.uniform(-40, 40), expand=True, resample=Image.BICUBIC)
        im.alpha_composite(k, (max(0, min(T - k.width, int(x - k.width / 2))), max(0, min(T - k.height, int(y - k.height / 2)))))
    # couleur moyenne sous les parties vides : pas de liseré noir dans les mipmaps
    px = [im.getpixel((x, y)) for y in range(T) for x in range(T)]
    m = [sum(p[c] * p[3] for p in px) // max(1, sum(p[3] for p in px)) for c in range(3)]
    f = Image.new("RGBA", (T, T), (*m, 255)); f.alpha_composite(im); f.putalpha(im.getchannel("A")); f.save(dst)
bouquet("addons/cosmo_tree_gen/textures/branchlet_01.png", "assets/monde/arbres/bouquet.png", 22, 0.34)
bouquet("assets/monde/arbres/aiguilles.png", "assets/monde/arbres/bouquet_aiguilles.png", 24, 0.36)
