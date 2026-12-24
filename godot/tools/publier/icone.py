"""Dessine l'icône du jeu et du téléchargeur : le chapeau du magicien sur un éclat de papier. python tools/publier/icone.py"""
import math, random
from pathlib import Path
from PIL import Image, ImageDraw

N = 1024
im = Image.new("RGBA", (N, N), (0, 0, 0, 0))
d = ImageDraw.Draw(im)
NOIR, BLANC, OR = (16, 12, 24), (255, 252, 244), (255, 200, 60)


def piece(pts, fond, trait=26, ombre=None):
    if ombre:
        d.polygon([(x + 22, y + 26) for x, y in pts], fill=ombre)
    d.polygon(pts, fill=fond)
    d.line(pts + pts[:2], fill=BLANC if trait > 20 else NOIR, width=trait, joint="curve")


random.seed(8)
eclat = []
for i in range(26):
    a = i * math.pi / 13 - 0.1
    r = 488 - random.random() * 50 if i % 2 == 0 else 372
    eclat.append((512 + math.cos(a) * r, 512 + math.sin(a) * r))
d.polygon(eclat, fill=NOIR)
d.line(eclat + eclat[:2], fill=OR, width=30, joint="curve")
# le chapeau : cône qui plie, ruban, bord
piece([(330, 640), (420, 380), (470, 250), (620, 168), (706, 262), (600, 300), (640, 420), (706, 640)], (124, 72, 214), 28)
d.polygon([(560, 250), (620, 185), (690, 258), (596, 292), (632, 420), (692, 626), (560, 626)], fill=(92, 48, 170))
piece([(318, 628), (352, 540), (676, 540), (714, 628)], OR, 16)
piece([(170, 668), (330, 606), (706, 606), (862, 668), (706, 764), (330, 764)], (150, 96, 240), 28)
d.polygon([(330, 764), (706, 764), (862, 668), (600, 716), (420, 716), (170, 668)], fill=(104, 58, 190))
# l'étoile du ruban
e = [(516 + math.sin(i * math.pi / 5) * (62 if i % 2 == 0 else 26), 584 - math.cos(i * math.pi / 5) * (62 if i % 2 == 0 else 26)) for i in range(10)]
d.polygon(e, fill=BLANC)
ici = Path(__file__).resolve().parent
im.resize((256, 256), Image.LANCZOS).save(ici / "icone.png")
im.save(ici / "onirique.ico", sizes=[(s, s) for s in (16, 24, 32, 48, 64, 128, 256)])
