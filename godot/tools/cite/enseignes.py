#!/usr/bin/env python3
"""Planche des enseignes réalistes de la ville du dessous : caissons lumineux et tubes au néon.
usage : python3 tools/cite/enseignes.py <dossier des polices>  (Zen Kaku Gothic New, Yuji Syuku : Google Fonts, licence OFL)
2048 × 2048 : deux rangées de 8 enseignes hautes (256 × 768), puis deux rangées de 4 enseignes larges (512 × 256)."""
import sys, os, random
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
P = sys.argv[1]
GRAS, MOYEN, PINCEAU = (os.path.join(P, f) for f in ("ZenKakuGothicNew-Bold.ttf", "ZenKakuGothicNew-Medium.ttf", "YujiSyuku-Regular.ttf"))
R = random.Random(4)
im = Image.new("RGB", (2048, 2048))
BLANC, NOIR = (236, 240, 235), (14, 14, 18)
ROUGE, BLEU, VERT, JAUNE, AMBRE = (206, 24, 28), (18, 60, 190), (10, 130, 74), (250, 205, 60), (255, 140, 30)
CYAN, ROSE, VIOLET = (70, 220, 255), (255, 60, 150), (165, 80, 255)


def caisson(w, h, fond, bord=None):
    """plexiglas éclairé par des tubes : plus clair au milieu, traces de pluie, poussière dans les coins"""
    c = Image.new("RGB", (w, h), fond)
    d = ImageDraw.Draw(c)
    nuit = Image.new("L", (w, h), 150)
    n = ImageDraw.Draw(nuit)
    pas = 86
    for y in range(pas // 2, h, pas):
        n.rectangle((14, y - 22, w - 14, y + 22), fill=255)
    nuit = nuit.filter(ImageFilter.GaussianBlur(22))
    if bord:
        d.rectangle((9, 9, w - 10, h - 10), outline=bord, width=6)
    return c, nuit


def finir(c, nuit, w, h):
    sale = Image.new("L", (w, h), 255)
    s = ImageDraw.Draw(sale)
    for _ in range(w // 9):
        x = R.randint(0, w)
        s.line((x, 0, x + R.randint(-3, 3), R.randint(h // 8, h)), fill=R.randint(205, 246), width=R.randint(1, 4))
    sale = sale.filter(ImageFilter.GaussianBlur(1.6))
    k = ImageChops.multiply(nuit, sale)
    c = ImageChops.multiply(c, Image.merge("RGB", (k, k, k)))
    ImageDraw.Draw(c).rectangle((0, 0, w - 1, h - 1), outline=(24, 24, 26), width=5)
    return c


def vertical(txt, sous, fond, encre, bord=None, police=GRAS):
    w, h = 256, 768
    c, nuit = caisson(w, h, fond, bord)
    d = ImageDraw.Draw(c)
    n = len(txt)
    t = min(190, int((h - 130) / n * 0.98))
    f = ImageFont.truetype(police, t)
    y = 26 + ((h - 130) - n * t * 1.02) / 2
    for k in txt:
        d.text((w / 2, y + t / 2), k, font=f, fill=encre, anchor="mm")
        y += t * 1.02
    d.rectangle((22, h - 86, w - 22, h - 28), fill=encre)
    g = ImageFont.truetype(GRAS, 34)
    while g.getlength(sous) > w - 56:
        g = ImageFont.truetype(GRAS, g.size - 1)
    d.text((w / 2, h - 57), sous, font=g, fill=fond, anchor="mm")
    return finir(c, nuit, w, h)


def neon(w, h, blocs):
    """tubes de verre : âme presque blanche, halo coloré, sur une plaque noire"""
    c = Image.new("RGB", (w, h), (9, 9, 12))
    for txt, x, y, t, coul, police in blocs:
        a = Image.new("L", (w, h))
        d = ImageDraw.Draw(a)
        if txt.startswith("#"):
            q = [float(v) for v in txt[1:].split(",")]
            d.rounded_rectangle((q[0], q[1], q[2], q[3]), 22, outline=255, width=7)
        else:
            f = ImageFont.truetype(police, t)
            d.text((x, y), txt, font=f, fill=255, anchor="mm", stroke_width=4)
            b = Image.new("L", (w, h))
            ImageDraw.Draw(b).text((x, y), txt, font=f, fill=255, anchor="mm", stroke_width=0)
            a = ImageChops.subtract(a, b.filter(ImageFilter.MinFilter(3)))
        halo = a.filter(ImageFilter.GaussianBlur(13)).point(lambda v: min(255, int(v * 1.5)))
        for m, cc in ((halo, tuple(int(v * 0.55) for v in coul)), (a.filter(ImageFilter.GaussianBlur(2)), coul), (a.filter(ImageFilter.MinFilter(3)), tuple(min(255, v + 120) for v in coul))):
            c = ImageChops.lighter(c, Image.composite(Image.new("RGB", (w, h), cc), Image.new("RGB", (w, h)), m))
    ImageDraw.Draw(c).rectangle((0, 0, w - 1, h - 1), outline=(30, 30, 32), width=4)
    return c


H = [vertical("月面拉麺", "RAMEN DE LUNE", BLANC, ROUGE, ROUGE), vertical("薬", "PHARMACIE 24H", VERT, BLANC, BLANC), vertical("夢屋旅館", "AUBERGE", (238, 214, 160), NOIR, None, PINCEAU),
    vertical("歯科医院", "DENTISTE 3E", BLANC, BLEU), vertical("深海鮨", "SUSHI ABYSSE", BLEU, BLANC, BLANC), vertical("質", "PRÊT SUR GAGE", JAUNE, ROUGE, ROUGE),
    neon(256, 768, [("夜", 128, 170, 190, ROSE, GRAS), ("市", 128, 390, 190, CYAN, GRAS), ("OPEN", 128, 640, 74, AMBRE, GRAS), ("#24,24,232,744", 0, 0, 0, VIOLET, GRAS)]),
    vertical("空車整備", "TAXI VOLANT", BLANC, NOIR, AMBRE), vertical("銀河湯", "BAINS", (40, 60, 120), BLANC, None, PINCEAU), vertical("雷水", "EAU DE FOUDRE", ROUGE, BLANC),
    neon(256, 768, [("逆", 128, 190, 200, CYAN, GRAS), ("街", 128, 430, 200, VIOLET, GRAS), ("SAKASA", 128, 650, 52, ROSE, GRAS)]), vertical("居酒屋", "BAR", ROUGE, JAUNE, JAUNE, PINCEAU),
    vertical("眼科", "OPTIQUE", BLANC, VERT), vertical("音窟", "STUDIO -3", NOIR, CYAN, CYAN), vertical("電脳部品", "COMPOSANTS", JAUNE, NOIR), vertical("板店", "SKATE", NOIR, ROSE, ROSE)]
for i, a in enumerate(H):
    im.paste(a, ((i % 8) * 256, (i // 8) * 768))


def large(txt, sous, fond, encre, police=GRAS):
    w, h = 512, 256
    c, nuit = caisson(w, h, fond)
    d = ImageDraw.Draw(c)
    f = ImageFont.truetype(police, 118)
    while f.getlength(txt) > w - 50:
        f = ImageFont.truetype(police, f.size - 2)
    d.text((w / 2, 102), txt, font=f, fill=encre, anchor="mm")
    d.text((w / 2, 208), sous, font=ImageFont.truetype(GRAS, 34), fill=encre, anchor="mm")
    return finir(c, nuit, w, h)


W = [large("逆さマート", "SAKASA MART  24H", BLANC, VERT), large("月面拉麺", "RAMEN DE LUNE", ROUGE, BLANC, PINCEAU), large("コインランドリー", "LAVERIE", (120, 200, 235), NOIR), large("ロボ修理", "RÉPARATION ROBOTS", NOIR, AMBRE),
    neon(512, 256, [("BAR", 130, 128, 96, ROSE, GRAS), ("奈落", 366, 128, 112, CYAN, GRAS)]), large("空中バス", "ARRÊT AÉRIEN", BLEU, BLANC), large("駐車場 P", "PARKING VERTICAL", JAUNE, NOIR), neon(512, 256, [("カラオケ", 256, 108, 112, VIOLET, GRAS), ("KARAOKE", 256, 206, 46, AMBRE, GRAS)])]
for i, a in enumerate(W):
    im.paste(a, ((i % 4) * 512, 1536 + (i // 4) * 256))
im.save(os.path.join(os.path.dirname(__file__), "..", "..", "assets", "cite", "enseignes.png"))
im.resize((1024, 1024)).save("/tmp/ens2.jpg") if False else None
