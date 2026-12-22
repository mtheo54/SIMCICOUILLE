#!/usr/bin/env python3
"""Deux planches de la ville du dessous, dessinées ici.
panneaux.png (2048 × 1664) : deux rangées de 8 chevalets de restaurant (256 × 416), une rangée de 8 bannières (256 × 832).
crasse.png (2048 × 2048, transparente) : 4 × 4 motifs : graffitis, affiches arrachées, coulures, taches, papiers.
usage : python3 tools/cite/panneaux.py <dossier des polices>  (Zen Kaku Gothic New, Yuji Syuku, Potta One : Google Fonts, licence OFL)"""
import sys, os, random, math
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
P = sys.argv[1]
GRAS, MOYEN, PINCEAU, BULLE = (os.path.join(P, f) for f in ("ZenKakuGothicNew-Bold.ttf", "ZenKakuGothicNew-Medium.ttf", "YujiSyuku-Regular.ttf", "PottaOne-Regular.ttf"))
SORTIE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "cite")
R = random.Random(9)
F = lambda p, t: ImageFont.truetype(p, int(t))
BLANC, NOIR, CREME = (238, 236, 226), (18, 18, 20), (232, 214, 172)
ROUGE, BLEU, VERT, JAUNE, ROSE, ARDOISE = (190, 26, 24), (24, 62, 150), (20, 104, 66), (240, 190, 46), (226, 70, 130), (26, 34, 32)
K = 2                                    # suréchantillonnage


def tient(d, txt, p, t, w):
    f = F(p, t)
    while f.getlength(txt) > w:
        f = F(p, f.size - 2)
    return f


def bol(d, x, y, r, soupe, extra=True):
    """bol de nouilles vu de trois quarts"""
    d.ellipse((x - r, y - r * 0.42, x + r, y + r * 0.42), fill=(200, 40, 34), outline=(90, 12, 12), width=5)
    d.pieslice((x - r, y - r * 0.95, x + r, y + r * 0.95), 0, 180, fill=(186, 30, 26))
    d.rectangle((x - r * 0.42, y + r * 0.86, x + r * 0.42, y + r * 1.02), fill=(130, 18, 16))
    for k in range(9):
        a = math.pi * (k + 0.5) / 9
        q = (x + math.cos(a) * r * 0.78, y + math.sin(a) * r * 0.62)
        d.rectangle((q[0] - 7, q[1] - 7, q[0] + 7, q[1] + 7), outline=(250, 210, 120), width=4)
    d.ellipse((x - r * 0.88, y - r * 0.34, x + r * 0.88, y + r * 0.34), fill=soupe)
    for k in range(26):
        a = R.uniform(0, math.tau)
        u, v = x + math.cos(a) * r * 0.45 * R.random(), y + math.sin(a) * r * 0.2
        d.arc((u - r * 0.35, v - r * 0.1, u + r * 0.35, v + r * 0.12), R.randint(150, 220), R.randint(320, 400), fill=(246, 214, 120), width=5)
    if extra:
        d.ellipse((x - r * 0.62, y - r * 0.24, x - r * 0.12, y + r * 0.08), fill=(250, 246, 236))
        d.ellipse((x - r * 0.47, y - r * 0.16, x - r * 0.26, y + r * 0.0), fill=(250, 160, 30))
        d.ellipse((x + r * 0.05, y - r * 0.22, x + r * 0.6, y + r * 0.12), fill=(176, 104, 74))
        d.ellipse((x + r * 0.15, y - r * 0.15, x + r * 0.48, y + r * 0.05), fill=(222, 160, 130))
        d.polygon([(x - r * 0.05, y - r * 0.1), (x + r * 0.12, y - r * 0.75), (x + r * 0.36, y - r * 0.7), (x + r * 0.22, y - r * 0.05)], fill=(20, 40, 28))
        for k in range(14):
            u, v = x + R.uniform(-0.4, 0.4) * r, y + R.uniform(0.02, 0.24) * r
            d.ellipse((u - 7, v - 5, u + 7, v + 5), outline=(120, 200, 80), width=4)
    for k in (-0.35, 0.0, 0.35):
        pts = [(x + k * r + math.sin(t * 0.9) * r * 0.07, y - r * 0.5 - t * r * 0.09) for t in range(9)]
        d.line(pts, fill=(255, 255, 255), width=5, joint="curve")


def sushi(d, x, y, r):
    for k, c in enumerate(((232, 96, 70), (214, 60, 60), (246, 190, 90))):
        u = x + (k - 1) * r * 0.72
        d.rounded_rectangle((u - r * 0.3, y, u + r * 0.3, y + r * 0.42), 20, fill=(248, 246, 238))
        d.rounded_rectangle((u - r * 0.34, y - r * 0.2, u + r * 0.34, y + r * 0.14), 22, fill=c)
        for q in (-0.15, 0.05, 0.22):
            d.line((u + q * r - 8, y - r * 0.18, u + q * r + 12, y + r * 0.1), fill=(255, 214, 190), width=4)
    d.rectangle((x - r * 1.15, y + r * 0.44, x + r * 1.15, y + r * 0.54), fill=(120, 78, 44))


def brochette(d, x, y, r):
    for k in range(3):
        u = x + (k - 1) * r * 0.6
        d.line((u, y - r * 0.8, u, y + r * 0.9), fill=(214, 180, 120), width=7)
        for q in range(4):
            v = y - r * 0.6 + q * r * 0.33
            d.rounded_rectangle((u - r * 0.2, v, u + r * 0.2, v + r * 0.27), 12, fill=(128, 62, 26) if q % 2 == 0 else (90, 150, 60), outline=(60, 26, 10), width=4)


def tasse(d, x, y, r, c=(64, 38, 26)):
    d.arc((x + r * 0.35, y - r * 0.25, x + r * 0.95, y + r * 0.4), 0, 360, fill=BLANC, width=14)
    d.rounded_rectangle((x - r * 0.62, y - r * 0.4, x + r * 0.62, y + r * 0.62), 34, fill=BLANC)
    d.ellipse((x - r * 0.62, y - r * 0.55, x + r * 0.62, y - r * 0.22), fill=(226, 224, 214))
    d.ellipse((x - r * 0.52, y - r * 0.5, x + r * 0.52, y - r * 0.27), fill=c)


def chope(d, x, y, r):
    d.arc((x + r * 0.3, y - r * 0.2, x + r * 0.95, y + r * 0.45), 0, 360, fill=(240, 236, 220), width=16)
    d.rounded_rectangle((x - r * 0.52, y - r * 0.5, x + r * 0.52, y + r * 0.75), 16, fill=(236, 164, 36))
    for k in (-0.3, 0.0, 0.3):
        d.line((x + k * r, y - r * 0.3, x + k * r, y + r * 0.65), fill=(252, 206, 96), width=14)
    for k in range(9):
        u = x - r * 0.52 + k * r * 0.13
        d.ellipse((u - r * 0.16, y - r * 0.78 + R.uniform(-8, 8), u + r * 0.16, y - r * 0.42), fill=(252, 250, 240))


def boules(d, x, y, r, c=(170, 96, 40)):
    d.polygon([(x - r, y + r * 0.2), (x + r, y + r * 0.2), (x + r * 0.8, y + r * 0.62), (x - r * 0.8, y + r * 0.62)], fill=(214, 186, 134))
    for k in range(7):
        u, v = x + (k % 4 - 1.5) * r * 0.46 + (r * 0.2 if k > 3 else 0), y - (k // 4) * r * 0.36
        d.ellipse((u - r * 0.27, v - r * 0.24, u + r * 0.27, v + r * 0.3), fill=c, outline=(90, 44, 14), width=5)
        d.arc((u - r * 0.2, v - r * 0.18, u + r * 0.2, v + r * 0.2), 190, 330, fill=(60, 24, 10), width=9)
        d.line((u - r * 0.14, v - r * 0.02, u + r * 0.14, v - r * 0.1), fill=(250, 246, 220), width=6)


def cle(d, x, y, r):
    d.line((x - r * 0.6, y + r * 0.6, x + r * 0.45, y - r * 0.45), fill=(210, 216, 222), width=int(r * 0.26))
    d.ellipse((x + r * 0.12, y - r * 0.85, x + r * 0.85, y - r * 0.12), fill=(210, 216, 222))
    d.polygon([(x + r * 0.48, y - r * 0.5), (x + r * 0.95, y - r * 0.98), (x + r * 1.05, y - r * 0.6)], fill=(40, 40, 44))
    d.ellipse((x - r * 0.8, y + r * 0.4, x - r * 0.4, y + r * 0.8), fill=(210, 216, 222))


def poing(d, x, y, r):
    d.regular_polygon((x, y, r * 0.85), 8, fill=(230, 60, 110), rotation=12)
    d.regular_polygon((x, y, r * 0.6), 8, fill=(30, 12, 40), rotation=30)
    d.regular_polygon((x, y, r * 0.35), 8, fill=(70, 230, 255), rotation=8)


def chevalet(titre, sous, lignes, fond, encre, dessin, prix=None, police=PINCEAU, craie=False):
    w, h = 256 * K, 416 * K
    c = Image.new("RGB", (w, h), fond)
    d = ImageDraw.Draw(c)
    if craie:
        g = Image.effect_noise((w, h), 26).filter(ImageFilter.GaussianBlur(5))
        c = ImageChops.add(c, Image.merge("RGB", (g, g, g)).point(lambda v: max(0, v - 112)))
        d = ImageDraw.Draw(c)
    d.rectangle((14, 14, w - 15, h - 15), outline=encre, width=5)
    d.text((w / 2, 98), titre, font=tient(d, titre, police, 150, w - 60), fill=encre, anchor="mm")
    d.text((w / 2, 196), sous, font=tient(d, sous, GRAS, 44, w - 70), fill=encre, anchor="mm")
    dessin(d, w / 2, 372, 150)
    y = 578
    for l in lignes:
        a, b = l if isinstance(l, tuple) else (l, "")
        d.text((40, y), a, font=tient(d, a, GRAS, 48, w - 200 if b else w - 80), fill=encre, anchor="lm")
        d.text((w - 40, y), b, font=F(GRAS, 46), fill=JAUNE if sum(fond) < 330 else ROUGE, anchor="rm")
        y += 62
    if prix:
        d.regular_polygon((w - 78, 268, 62), 14, fill=JAUNE, outline=ROUGE)
        d.text((w - 78, 268), prix, font=F(GRAS, 46), fill=ROUGE, anchor="mm")
    return use(c.resize((256, 416), Image.LANCZOS))


def use(c, force=1.0):
    """bords sales, coulures, éraflures"""
    w, h = c.size
    s = Image.new("L", (w, h), 255)
    d = ImageDraw.Draw(s)
    for _ in range(w // 8):
        x = R.randint(0, w)
        d.line((x, R.randint(0, h // 3), x + R.randint(-2, 2), R.randint(h // 3, h)), fill=R.randint(180, 240), width=R.randint(1, 5))
    d.rectangle((0, h - 22, w, h), fill=130)
    s = s.filter(ImageFilter.GaussianBlur(3))
    b = Image.effect_noise((w // 6, h // 6), 60).resize((w, h), Image.BICUBIC).point(lambda v: min(255, 176 + int(v * 0.55)))
    s = ImageChops.multiply(s, b)
    c = ImageChops.multiply(c, Image.merge("RGB", (s, s, s)))
    d = ImageDraw.Draw(c)
    for _ in range(9):
        x, y = R.randint(0, w), R.randint(0, h)
        d.line((x, y, x + R.randint(-30, 30), y + R.randint(-14, 14)), fill=(70, 66, 62), width=1)
    return c


def banniere(txt, fond, encre, bas):
    w, h = 256 * K, 832 * K
    c = Image.new("RGB", (w, h), fond)
    d = ImageDraw.Draw(c)
    d.rectangle((0, 0, w, 90), fill=encre)
    d.rectangle((0, h - 200, w, h), fill=bas)
    n = len(txt)
    t = min(420, (h - 330) / n)
    y = 110 + (h - 330 - n * t) / 2
    for k in txt:
        d.text((w / 2, y + t / 2), k, font=F(PINCEAU, t * 0.98), fill=encre, anchor="mm", stroke_width=5, stroke_fill=encre)
        y += t
    for k in range(4):
        d.arc((k * 130 - 40, h - 160, k * 130 + 120, h), 180, 360, fill=encre, width=12)
        d.arc((k * 130 - 5, h - 125, k * 130 + 85, h), 180, 360, fill=encre, width=10)
    return use(c.resize((256, 832), Image.LANCZOS))


L = [
    chevalet("月面拉麺", "RAMEN DE LUNE", [("醤油 SOJA", "780"), ("味噌 MISO", "850"), ("地獄 ENFER", "990")], (150, 22, 20), CREME, lambda d, x, y, r: bol(d, x, y, r, (176, 92, 34))),
    chevalet("深海鮨", "SUSHI ABYSSE", [("三貫 TRIO", "600"), ("特上 ROYAL", "1900")], (18, 40, 92), BLANC, sushi, "½"),
    chevalet("焼き鳥", "BROCHETTES", [("もも CUISSE", "150"), ("皮 PEAU", "120"), ("塩 SEL", "+10")], ARDOISE, BLANC, brochette, craie=True),
    chevalet("喫茶 影", "CAFÉ DE L'OMBRE", [("珈琲 NOIR", "300"), ("ケーキ GÂTEAU", "420")], (62, 40, 28), CREME, tasse),
    chevalet("生ビール", "BIÈRE PRESSION", ["18H — 6H", ("一杯 CHOPE", "390")], JAUNE, (120, 20, 14), chope),
    chevalet("たこ焼き", "BOULES DE POULPE", [("八個 × 8", "500"), ("十二個 × 12", "700")], (214, 70, 26), BLANC, boules, "熱"),
    chevalet("ロボ修理", "RÉPARATION", ["バッテリー", "BRAS  JAMBES  YEUX", "即日 LE JOUR MÊME"], (20, 24, 30), (255, 160, 50), cle, police=GRAS),
    chevalet("電脳遊戯", "SALLE DE JEUX", ["B2F  AU SOUS-SOL", ("一回 PARTIE", "100")], (34, 14, 60), (120, 230, 255), poing, police=GRAS),
    chevalet("冷やし麺", "NOUILLES GLACÉES", [("胡麻 SÉSAME", "820"), ("梅 PRUNE", "820")], (222, 230, 226), (16, 60, 120), lambda d, x, y, r: bol(d, x, y, r, (206, 214, 200)), "涼"),
    chevalet("本日の定食", "MENU DU JOUR", [("鯖 MAQUEREAU", "880"), ("唐揚 POULET", "850"), ("カレー CURRY", "700")], ARDOISE, (232, 236, 220), lambda d, x, y, r: bol(d, x, y, r * 0.92, (134, 74, 24)), craie=True),
    chevalet("餃子", "RAVIOLIS GRILLÉS", [("六個 × 6", "320"), ("にんにく AIL", "+50")], CREME, (150, 22, 20), lambda d, x, y, r: boules(d, x, y, r, (226, 186, 112)), "旨"),
    chevalet("居酒屋 奈落", "BAR DU GOUFFRE", ["飲み放題 À VOLONTÉ", ("90分", "1500")], (24, 18, 18), (240, 90, 50), chope),
    chevalet("おでん", "POT-AU-FEU", [("大根 RADIS", "120"), ("卵 ŒUF", "120")], (70, 26, 34), CREME, lambda d, x, y, r: bol(d, x, y, r, (196, 140, 66), True)),
    chevalet("占い", "VOYANCE", ["月が見ている", "LA LUNE VOUS REGARDE"], (44, 20, 70), (250, 214, 120), lambda d, x, y, r: (d.ellipse((x - r * 0.8, y - r * 0.8, x + r * 0.8, y + r * 0.8), fill=(250, 214, 120)), d.ellipse((x - r * 0.35, y - r * 0.95, x + r * 1.05, y + r * 0.55), fill=(44, 20, 70)))),
    chevalet("空き部屋", "CHAMBRES À LOUER", [("一畳 1,6 M²", "9000"), "窓なし SANS FENÊTRE"], (206, 206, 196), NOIR, lambda d, x, y, r: (d.rectangle((x - r * 0.5, y - r * 0.8, x + r * 0.5, y + r * 0.8), fill=(90, 80, 70)), d.ellipse((x + r * 0.25, y, x + r * 0.38, y + r * 0.13), fill=JAUNE)), police=GRAS),
    chevalet("中古部品", "PIÈCES D'OCCASION", ["買います ON ACHÈTE", "盗品可 SANS QUESTION"], (56, 60, 44), (240, 220, 90), cle, police=GRAS),
]
B = [banniere("らーめん", (176, 24, 22), BLANC, (120, 14, 14)), banniere("営業中", (22, 60, 140), BLANC, (12, 34, 90)), banniere("たこ焼", (236, 180, 40), (150, 20, 16), (200, 60, 24)), banniere("大安売り", (240, 236, 224), (190, 24, 22), (240, 200, 60)),
    banniere("冷麺", (200, 226, 232), (20, 60, 130), (60, 130, 190)), banniere("月見酒", (40, 22, 74), (250, 220, 130), (24, 12, 50)), banniere("修理", (28, 30, 34), (255, 150, 40), (60, 40, 16)), banniere("質屋", (20, 96, 60), BLANC, (12, 60, 38))]
im = Image.new("RGB", (2048, 1664))
for i, c in enumerate(L):
    im.paste(c, ((i % 8) * 256, (i // 8) * 416))
for i, c in enumerate(B):
    im.paste(c, (i * 256, 832))
im.save(os.path.join(SORTIE, "panneaux.png"))


# ------------------------------------------------------------------ crasse
C = 512
def graffiti(txt, c1, c2, contour, t=250, bulle=True, incl=8):
    """lettrage à la bombe : remplissage dégradé, contour, reflet, coulures"""
    n = 2 * C
    m = Image.new("L", (n, n))
    f = F(BULLE if bulle else PINCEAU, t * 2)
    while f.getlength(txt) > n - 150:
        f = F(BULLE if bulle else PINCEAU, f.size - 4)
    x = n / 2 - f.getlength(txt) / 2
    for k, q in enumerate(txt):
        e = Image.new("L", (n, n))
        ImageDraw.Draw(e).text((x + f.getlength(q) / 2, n / 2 + (24 if k % 2 else -24)), q, font=f, fill=255, anchor="mm", stroke_width=14)
        e = e.rotate(R.uniform(-incl, incl), center=(x + f.getlength(q) / 2, n / 2), resample=Image.BICUBIC)
        m = ImageChops.lighter(m, e)
        x += f.getlength(q) * 0.96
    gros = m.filter(ImageFilter.MaxFilter(23)).filter(ImageFilter.GaussianBlur(3)).point(lambda v: 255 if v > 90 else v * 2)
    d = ImageDraw.Draw(gros)
    b = m.getbbox()
    for _ in range(9):                    # coulures
        u = R.randint(b[0], b[2])
        for v in range(b[3], b[1], -6):
            if gros.getpixel((u, min(v, n - 1))) > 200:
                d.line((u, v, u, v + R.randint(40, 190)), fill=255, width=R.randint(5, 10))
                break
    g = Image.linear_gradient("L").resize((n, n))
    rgb = Image.composite(Image.new("RGB", (n, n), c2), Image.new("RGB", (n, n), c1), g.point(lambda v: max(0, min(255, (v - 80) * 3))))
    rgb = Image.composite(rgb, Image.new("RGB", (n, n), contour), m)
    refl = ImageChops.subtract(m, ImageChops.offset(m, 10, 14)).filter(ImageFilter.GaussianBlur(2)).point(lambda v: int(v * 0.7))
    rgb = Image.composite(Image.new("RGB", (n, n), (250, 250, 245)), rgb, refl)
    a = ImageChops.multiply(gros, Image.effect_noise((n // 4, n // 4), 50).resize((n, n), Image.BICUBIC).point(lambda v: min(255, int(150 + v * 0.95))))
    o = rgb.convert("RGBA")
    o.putalpha(a)
    return o.resize((C, C), Image.LANCZOS)


def nuee(n, s, seuil, k):
    return Image.effect_noise((n // s, n // s), 90).resize((n, n), Image.BICUBIC).filter(ImageFilter.GaussianBlur(s / 6)).point(lambda v: max(0, min(255, int((v - seuil) * k))))


def affiches():
    """couches d'affiches collées puis arrachées"""
    o = Image.new("RGBA", (C, C))
    for k in range(11):
        w, h = R.randint(110, 190), R.randint(150, 250)
        c = R.choice(L[:16] + [None] * 5)
        if c is None:
            c = Image.new("RGB", (w, h), R.choice(((210, 204, 188), (196, 40, 36), (230, 190, 60), (40, 50, 90))))
            d = ImageDraw.Draw(c)
            d.text((w / 2, h * 0.4), R.choice(("求人", "迷子", "月祭", "危険", "無料")), font=F(PINCEAU, w * 0.42), fill=(24, 22, 22) if sum(c.getpixel((2, 2))) > 380 else BLANC, anchor="mm")
            for q in range(5):
                d.line((16, h * 0.66 + q * 12, w - R.randint(16, 60), h * 0.66 + q * 12), fill=(60, 56, 54), width=4)
        c = c.resize((w, h)).convert("RGBA")
        a = Image.new("L", (w, h), 255)
        d = ImageDraw.Draw(a)
        for _ in range(R.randint(1, 4)):  # déchirures
            x, y = R.choice(((0, R.randint(0, h)), (w, R.randint(0, h)), (R.randint(0, w), 0), (R.randint(0, w), h)))
            pts = [(x + math.cos(t * math.tau / 9) * R.uniform(20, 75), y + math.sin(t * math.tau / 9) * R.uniform(20, 75)) for t in range(9)]
            d.polygon(pts, fill=0)
        c.putalpha(a)
        blanc = Image.new("RGBA", (w, h), (206, 200, 188, 255))
        blanc.putalpha(a.filter(ImageFilter.MaxFilter(7)))
        blanc.alpha_composite(c)
        blanc = blanc.rotate(R.uniform(-5, 5), expand=True, resample=Image.BICUBIC)
        o.alpha_composite(blanc, (R.randint(0, C - blanc.width) if blanc.width < C else 0, R.randint(0, max(1, C - blanc.height))))
    g = Image.effect_noise((C, C), 50).filter(ImageFilter.GaussianBlur(2)).point(lambda v: min(255, 90 + v))
    a = o.getchannel("A")
    rgb = ImageChops.multiply(o.convert("RGB"), Image.merge("RGB", (g, g, g)))
    rgb.putalpha(a)
    return rgb


def coulure(coul):
    a = Image.new("L", (C, C))
    d = ImageDraw.Draw(a)
    for _ in range(46):
        x = int(R.gauss(C / 2, C / 6.5))
        l = R.randint(90, C - 40)
        for q in range(l):
            d.line((x, q, x + R.randint(1, 7), q), fill=int(230 * (1 - q / l) ** 0.7))
    a = ImageChops.multiply(a.filter(ImageFilter.GaussianBlur(4)), nuee(C, 16, 40, 2.4))
    o = Image.new("RGBA", (C, C), coul + (0,))
    o.putalpha(a.point(lambda v: int(v * 0.85)))
    return o


def tache(coul, n=5, eclab=60, force=0.9):
    a = Image.new("L", (C, C))
    d = ImageDraw.Draw(a)
    for _ in range(n):
        x, y, r = R.gauss(C / 2, 50), R.gauss(C / 2, 50), R.uniform(45, 120)
        d.polygon([(x + math.cos(t * math.tau / 24) * r * R.uniform(0.75, 1.2), y + math.sin(t * math.tau / 24) * r * R.uniform(0.75, 1.2)) for t in range(24)], fill=255)
    for _ in range(eclab):
        an, q, r = R.uniform(0, math.tau), R.uniform(90, 230), R.uniform(2, 11)
        x, y = C / 2 + math.cos(an) * q, C / 2 + math.sin(an) * q
        d.ellipse((x - r, y - r, x + r, y + r), fill=R.randint(120, 255))
    a = ImageChops.multiply(a.filter(ImageFilter.GaussianBlur(5)), nuee(C, 20, 30, 2.6))
    o = Image.new("RGBA", (C, C), coul + (0,))
    o.putalpha(a.point(lambda v: int(v * force)))
    return o


def papiers():
    o = Image.new("RGBA", (C, C))
    for _ in range(26):
        w, h = R.randint(24, 60), R.randint(30, 80)
        c = Image.new("RGBA", (w, h), R.choice(((206, 200, 184), (180, 174, 160), (226, 222, 210), (190, 60, 50), (60, 90, 150), (214, 180, 70))) + (255,))
        d = ImageDraw.Draw(c)
        for q in range(5, h - 5, 7):
            d.line((5, q, w - R.randint(5, 20), q), fill=(90, 86, 80, 255), width=2)
        d.polygon([(0, 0), (w * 0.4, 0), (0, h * 0.3)], fill=(150, 146, 134, 255))
        c = c.rotate(R.uniform(0, 360), expand=True, resample=Image.BICUBIC)
        o.alpha_composite(c, (R.randint(0, C - c.width), R.randint(0, C - c.height)))
    for _ in range(120):
        x, y, r = R.randint(0, C), R.randint(0, C), R.uniform(1, 4)
        ImageDraw.Draw(o).ellipse((x - r, y - r, x + r * 2, y + r), fill=R.choice(((200, 190, 170, 255), (60, 50, 40, 255), (150, 140, 60, 255))))
    return o


X = [graffiti("逆街", (70, 220, 255), (90, 60, 255), (12, 12, 20)), graffiti("NUIT", (255, 90, 170), (120, 40, 220), (240, 240, 235)), graffiti("KAGE", (250, 210, 70), (240, 90, 30), (16, 12, 12)), graffiti("奈落", (190, 40, 36), (120, 16, 20), (20, 8, 8), 260, False),
    graffiti("R13", (90, 240, 150), (20, 120, 160), (10, 16, 16)), graffiti("月", (250, 236, 180), (240, 180, 70), (40, 20, 70), 360, False, 3), graffiti("0 YEN", (230, 230, 225), (150, 150, 160), (18, 18, 22)), graffiti("ZOK", (180, 90, 255), (60, 190, 255), (10, 8, 24)),
    affiches(), affiches(), coulure((38, 26, 18)), coulure((16, 16, 16)), tache((10, 9, 9)), tache((52, 34, 16), 4, 90), papiers(), papiers()]
im = Image.new("RGBA", (2048, 2048))
for i, c in enumerate(X):
    im.paste(c, ((i % 4) * C, (i // 4) * C))
im.save(os.path.join(SORTIE, "crasse.png"))
