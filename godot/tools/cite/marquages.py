# Marquages au pochoir des robots : python3 tools/cite/marquages.py <dossier des polices OFL> → assets/cite/marquages.png (4 × 4 cases)
import sys, random
from PIL import Image, ImageDraw, ImageFont, ImageFilter
F = sys.argv[1]
Z = lambda t: ImageFont.truetype(F + "/ZenKakuGothicNew-Bold.ttf", t)
T = 256
A = Image.new("L", (T * 4, T * 4), 0)


def case(k, f):
    im = Image.new("L", (T, T), 0)
    f(ImageDraw.Draw(im), im)
    A.paste(im, (k % 4 * T, k // 4 * T))


def texte(d, t, y, taille):
    f = Z(taille)
    b = d.textbbox((0, 0), t, font=f)
    while b[2] - b[0] > T - 16:
        taille -= 4
        f = Z(taille)
        b = d.textbbox((0, 0), t, font=f)
    d.text((T / 2 - (b[0] + b[2]) / 2, y - (b[1] + b[3]) / 2), t, font=f, fill=255)


case(0, lambda d, i: texte(d, "07", 128, 230))
case(1, lambda d, i: (texte(d, "警備", 100, 124), texte(d, "SÉCURITÉ", 210, 48)))


def triangle(d, i):
    d.polygon([(128, 20), (244, 226), (12, 226)], fill=255)
    d.polygon([(128, 62), (208, 206), (48, 206)], fill=0)
    d.polygon([(138, 88), (100, 156), (126, 156), (112, 198), (158, 134), (132, 134)], fill=255)


case(2, triangle)
case(3, lambda d, i: (texte(d, "B-12", 110, 120), d.rectangle((20, 180, 236, 196), fill=255)))
case(4, lambda d, i: (d.rectangle((6, 70, 250, 186), outline=255, width=6), texte(d, "HAUTE TENSION", 108, 40), texte(d, "高電圧", 154, 40)))


def barres(d, i):
    r = random.Random(4)
    x = 14
    while x < 236:
        w = r.choice((3, 5, 8))
        d.rectangle((x, 60, x + w, 176), fill=255)
        x += w + r.choice((4, 6, 9))
    texte(d, "SK 0417 2209", 204, 34)


case(5, barres)
case(6, lambda d, i: [d.polygon([(x, 96), (x + 34, 96), (x - 30, 160), (x - 64, 160)], fill=255) for x in range(0, 360, 68)])
case(7, lambda d, i: [d.polygon([(30, 40 + k * 62), (128, 90 + k * 62), (226, 40 + k * 62), (226, 70 + k * 62), (128, 120 + k * 62), (30, 70 + k * 62)], fill=255) for k in range(3)])
case(8, lambda d, i: (texte(d, "解体", 110, 124), texte(d, "DÉMOLITION", 214, 40)))
case(9, lambda d, i: (texte(d, "40 T", 100, 120), texte(d, "CHARGE MAX", 196, 40)))


def sceau(d, i):
    import math
    for r, c in ((116, 255), (98, 0), (84, 255), (40, 0)):
        d.polygon([(128 + r * math.cos(k * math.pi / 3), 128 + r * math.sin(k * math.pi / 3)) for k in range(6)], fill=c)
    d.rectangle((120, 60, 136, 196), fill=0)


case(10, sceau)
f11 = ImageFont.truetype(F + "/YujiSyuku-Regular.ttf", 236)
case(11, lambda d, i: d.text((128, 128), "龍", font=f11, fill=255, anchor="mm"))
case(12, lambda d, i: [d.polygon([(40 + k * 62, 60), (90 + k * 62, 128), (40 + k * 62, 196), (68 + k * 62, 196), (118 + k * 62, 128), (68 + k * 62, 60)], fill=255) for k in range(3)])
case(13, lambda d, i: (texte(d, "NE PAS", 90, 60), texte(d, "APPROCHER", 150, 60), texte(d, "接近禁止", 206, 36)))
case(14, lambda d, i: texte(d, "09", 128, 230))
case(15, lambda d, i: (d.ellipse((30, 30, 226, 226), outline=255, width=12), d.line((128, 8, 128, 248), fill=255, width=6), d.line((8, 128, 248, 128), fill=255, width=6)))
# usure : la peinture s'est écaillée
r = random.Random(7)
u = Image.new("L", (T * 4, T * 4), 255)
b = Image.effect_noise((T * 2, T * 2), 90).filter(ImageFilter.GaussianBlur(2.2)).resize(u.size)
u = b.point(lambda v: 255 if v > 112 else 60)
from PIL import ImageChops
A = ImageChops.multiply(A, u).filter(ImageFilter.GaussianBlur(0.6))
im = Image.new("RGBA", A.size, (255, 255, 255, 0))
im.putalpha(A)
im.save("assets/cite/marquages.png")
