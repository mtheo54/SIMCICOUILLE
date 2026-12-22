# Enseignes au néon et fresques du monde à l'envers (dessins originaux, palette bleue et violette).
#   python3 enseignes.py <dela japonais .ttf> <dela latin .ttf> <dossier de sortie>
# Produit : enseignes.png (8 x 4 enseignes verticales de 256 x 512) et fresques.png (4 x 4 peintures de 512 x 512, fond transparent).
# Police : Dela Gothic One, licence SIL OFL 1.1.
import sys, math, random
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops

JP, LAT, OUT = sys.argv[1:4]
K = 2                                   # suréchantillonnage
NUIT, ENCRE = (10, 9, 38), (6, 5, 22)
CYAN, BLEU, ROI, INDIGO = (70, 225, 255), (45, 130, 255), (30, 60, 235), (45, 30, 150)
VIOLET, LILAS, MAUVE, BLANC = (140, 50, 255), (190, 130, 255), (225, 90, 255), (238, 240, 255)
R = random.Random(12)


def police(t, taille):
    return ImageFont.truetype(JP if any(ord(c) > 0x2000 for c in t) else LAT, taille)


def tenir(t, largeur, maxi):
    """plus grande taille qui tient dans la largeur"""
    return int(min(maxi, largeur / police(t, 100).getlength(t) * 100))


def mot(d, x, y, t, taille, c, ancre="mm", contour=0, cc=None):
    d.text((x, y), t, font=police(t, taille), fill=c, anchor=ancre, stroke_width=contour, stroke_fill=cc)


# ---------------------------------------------------------------- petits dessins

def lune(d, x, y, r, c, fond):
    """croissant (tracé d'un seul contour : rien ne déborde)"""
    a = [(x + math.cos(t) * r, y + math.sin(t) * r) for t in [math.radians(v) for v in range(48, 313, 6)]]
    b = [(x + r * 0.42 + math.cos(t) * r * 0.78, y + math.sin(t) * r * 0.78) for t in [math.radians(v) for v in range(288, 71, -6)]]
    d.polygon(a + b, fill=c)


def eclair(d, x, y, r, c, fond=None):
    d.polygon([(x + a * r, y - b * r) for a, b in [(0.1, 1.1), (-0.65, -0.15), (-0.05, -0.15), (-0.3, -1.1), (0.65, 0.25), (0.05, 0.25), (0.5, 1.1)]], fill=c)


def bol(d, x, y, r, c, fond):
    d.pieslice((x - r, y - r * 0.9, x + r, y + r * 0.9), 0, 180, fill=c)
    d.rectangle((x - r * 0.45, y + r * 0.8, x + r * 0.45, y + r), fill=c)
    for k in range(3):
        d.arc((x - r * 0.7 + k * r * 0.45, y - r * 0.9, x - r * 0.3 + k * r * 0.45, y - r * 0.15), 100 if k % 2 else 280, 280 if k % 2 else 100, fill=c, width=int(r * 0.13))
    d.line((x + r * 0.2, y, x + r * 0.95, y - r * 1.0), fill=c, width=int(r * 0.12))


def poisson(d, x, y, r, c, fond):
    d.ellipse((x - r, y - r * 0.5, x + r * 0.55, y + r * 0.5), fill=c)
    d.polygon([(x + r * 0.35, y), (x + r * 1.05, y - r * 0.6), (x + r * 0.85, y), (x + r * 1.05, y + r * 0.6)], fill=c)
    d.ellipse((x - r * 0.72, y - r * 0.2, x - r * 0.48, y + r * 0.04), fill=fond)
    for k in range(3):
        d.arc((x - r * 0.45 + k * r * 0.26, y - r * 0.32, x - r * 0.1 + k * r * 0.26, y + r * 0.32), -80, 80, fill=fond, width=int(r * 0.08))


def oeil(d, x, y, r, c, fond):
    d.polygon([(x - r, y), (x - r * 0.4, y - r * 0.55), (x + r * 0.4, y - r * 0.55), (x + r, y), (x + r * 0.4, y + r * 0.55), (x - r * 0.4, y + r * 0.55)], fill=c)
    d.ellipse((x - r * 0.38, y - r * 0.42, x + r * 0.38, y + r * 0.42), fill=fond)
    d.ellipse((x - r * 0.16, y - r * 0.2, x + r * 0.16, y + r * 0.2), fill=c)


def fleche(d, x, y, r, c, fond):
    for k in range(3):
        yy = y - r * 0.9 + k * r * 0.62
        d.polygon([(x - r * 0.8, yy), (x, yy + r * 0.5), (x + r * 0.8, yy), (x + r * 0.8, yy + r * 0.36), (x, yy + r * 0.86), (x - r * 0.8, yy + r * 0.36)], fill=c)


def planche(d, x, y, r, c, fond):
    d.rounded_rectangle((x - r, y - r * 0.18, x + r, y + r * 0.12), r * 0.14, fill=c)
    for s in (-1, 1):
        d.ellipse((x + s * r * 0.55 - r * 0.22, y + r * 0.14, x + s * r * 0.55 + r * 0.22, y + r * 0.58), fill=c)
        d.polygon([(x + s * r * 0.9, y - r * 0.18), (x + s * r * 1.18, y - r * 0.46), (x + s * r * 1.18, y - r * 0.26), (x + s * r * 0.95, y + r * 0.1)], fill=c)


def canette(d, x, y, r, c, fond):
    d.rounded_rectangle((x - r * 0.5, y - r, x + r * 0.5, y + r), r * 0.15, fill=c)
    d.rectangle((x - r * 0.5, y - r * 0.45, x + r * 0.5, y + r * 0.45), fill=fond)
    eclair(d, x, y, r * 0.38, c)


def chat(d, x, y, r, c, fond):
    """tête de chat : un œil fermé, un croissant sur le front"""
    d.polygon([(x - r * 0.95, y - r * 1.0), (x - r * 0.4, y - r * 0.62), (x + r * 0.4, y - r * 0.62), (x + r * 0.95, y - r * 1.0), (x + r * 1.0, y + r * 0.2),
               (x + r * 0.6, y + r * 0.78), (x - r * 0.6, y + r * 0.78), (x - r * 1.0, y + r * 0.2)], fill=c)
    d.polygon([(x - r * 0.62, y - r * 0.12), (x - r * 0.2, y + r * 0.1), (x - r * 0.3, y + r * 0.26), (x - r * 0.62, y + r * 0.2)], fill=fond)
    d.line([(x + r * 0.2, y + r * 0.14), (x + r * 0.42, y + r * 0.02), (x + r * 0.66, y + r * 0.14)], fill=fond, width=int(r * 0.1), joint="curve")
    d.polygon([(x - r * 0.1, y + r * 0.32), (x + r * 0.1, y + r * 0.32), (x, y + r * 0.44)], fill=fond)
    lune(d, x, y - r * 0.34, r * 0.17, fond, c)
    for s in (-1, 1):
        for k in (0, 1):
            d.line((x + s * r * 0.62, y + r * (0.4 + k * 0.14), x + s * r * 1.12, y + r * (0.34 + k * 0.24)), fill=fond, width=int(r * 0.05))


def note(d, x, y, r, c, fond):
    for s in (-1, 1):
        d.ellipse((x + s * r * 0.5 - r * 0.38, y + r * 0.35, x + s * r * 0.5 + r * 0.24, y + r * 0.85), fill=c)
        d.line((x + s * r * 0.5 + r * 0.17, y + r * 0.6, x + s * r * 0.5 + r * 0.17, y - r * 0.75), fill=c, width=int(r * 0.15))
    d.polygon([(x - r * 0.4, y - r * 0.85), (x + r * 0.74, y - r * 0.95), (x + r * 0.74, y - r * 0.55), (x - r * 0.4, y - r * 0.45)], fill=c)


DESSINS = [lune, eclair, bol, poisson, oeil, fleche, planche, canette, chat, note]
VERT = [("月面拉麺", bol, "RAMEN DE LUNE"), ("降下", fleche, "DESCENTE"), ("青電波", eclair, "ONDE BLEUE"), ("夢屋", lune, "MAISON DES REVES"),
        ("逆猫", chat, "CHAT RENVERSE"), ("夜市", note, "MARCHE DE NUIT"), ("深海鮨", poisson, "SUSHI ABYSSE"), ("板店", planche, "ATELIER SKATE"),
        ("眠薬", oeil, "SOMNIFERE"), ("雷水", canette, "EAU DE FOUDRE"), ("奈落", fleche, "ABYSSE"), ("銀河湯", lune, "BAINS GALAXIE"),
        ("逆街", oeil, "SAKASA"), ("空車", eclair, "TAXI VOLANT"), ("星喰", poisson, "MANGE ETOILES"), ("音窟", note, "GROTTE SONORE")]
FONDS = [(NUIT, CYAN, VIOLET), (NUIT, LILAS, BLEU), (ROI, BLANC, CYAN), (VIOLET, BLANC, LILAS), (INDIGO, CYAN, MAUVE), (NUIT, BLANC, BLEU), (BLEU, ENCRE, BLANC), (NUIT, MAUVE, CYAN)]


def neon(im, flou=9, force=0.75):
    """halo : la couleur vive déborde un peu"""
    h = im.filter(ImageFilter.GaussianBlur(flou * K))
    return ImageChops.screen(im, h.point(lambda v: int(v * force)))


def enseigne(i):
    w, h = 256 * K, 512 * K
    t, dessin, sous = VERT[i % 16]
    fond, c1, c2 = FONDS[(i * 3 + i // 8) % 8]
    im = Image.new("RGB", (w, h), fond)
    d = ImageDraw.Draw(im)
    m = 10 * K
    if i % 3 == 0:                      # bandes de travers
        for k in range(-4, 12):
            if k % 2:
                d.polygon([(0, k * 60 * K), (w, k * 60 * K - 90 * K), (w, k * 60 * K - 60 * K), (0, k * 60 * K + 30 * K)], fill=tuple(int(a * 0.82 + b * 0.18) for a, b in zip(fond, c2)))
    elif i % 3 == 1:                    # trame de points
        for y in range(18):
            for x in range(9):
                r = K * (1 + 9 * (y / 18.0))
                cx, cy = x * 32 * K + (16 * K if y % 2 else 0), y * 30 * K
                d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=tuple(int(a * 0.72 + b * 0.28) for a, b in zip(fond, c2)))
    d.rectangle((m, m, w - m, h - m), outline=c2, width=6 * K)
    d.rectangle((m + 11 * K, m + 11 * K, w - m - 11 * K, h - m - 11 * K), outline=c1, width=2 * K)
    if i < 16:
        # grands caractères l'un sous l'autre, dessin en bas
        n = len(t)
        haut = 330 * K
        ta = int(min(haut / n * 0.98, 170 * K))
        for k, ch in enumerate(t):
            y = 34 * K + haut / n * (k + 0.5)
            mot(d, w / 2 + 6 * K, y + 6 * K, ch, ta, c2)
            mot(d, w / 2, y, ch, ta, c1)
        dessin(d, w / 2, 420 * K, 40 * K, c2, fond)
        mot(d, w / 2, 480 * K, sous, tenir(sous, 206 * K, 20 * K), c1)
    else:
        # grand dessin, petit nom
        dessin(d, w / 2 + 7 * K, 187 * K, 92 * K, c2, fond)
        dessin(d, w / 2, 180 * K, 92 * K, c1, fond)
        ta = tenir(t, 200 * K, 92 * K)
        mot(d, w / 2 + 4 * K, 364 * K, t, ta, c2)
        mot(d, w / 2, 360 * K, t, ta, c1)
        d.rectangle((26 * K, 430 * K, w - 26 * K, 474 * K), fill=c1)
        mot(d, w / 2, 452 * K, sous, tenir(sous, 192 * K, 26 * K), fond)
    return neon(im, 7, 0.55).resize((256, 512), Image.LANCZOS)


# ---------------------------------------------------------------- fresques

def eclaboussures(d, cx, cy, r, c, n, g):
    q = random.Random(g)
    pts = []
    for k in range(26):
        a = k * math.tau / 26
        rr = r * q.uniform(0.78, 1.12)
        pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
    d.polygon(pts, fill=c)
    for k in range(n):
        a = q.random() * math.tau
        rr = r * q.uniform(1.05, 1.45)
        t = r * q.uniform(0.02, 0.09)
        d.ellipse((cx + math.cos(a) * rr - t, cy + math.sin(a) * rr - t, cx + math.cos(a) * rr + t, cy + math.sin(a) * rr + t), fill=c)
    for k in range(5):                  # coulures
        x = cx + q.uniform(-0.6, 0.6) * r
        l = q.uniform(1.0, 1.5) * r
        e = r * q.uniform(0.02, 0.045)
        d.rounded_rectangle((x - e, cy, x + e, cy + l), e, fill=c)


def lettrage(t, taille, c, c2, penche):
    """mot en grosses lettres bousculées, contour épais, ombre portée pleine, dégradé"""
    im = Image.new("RGBA", (512 * K, 512 * K))
    d = ImageDraw.Draw(im)
    x = 256 * K - sum(police(ch, taille).getlength(ch) * 0.92 for ch in t) / 2
    q = random.Random(len(t) * 7)
    places = []
    for ch in t:
        l = police(ch, taille).getlength(ch) * 0.92
        places.append((x + l / 2, 256 * K + q.uniform(-14, 14) * K, ch, int(taille * q.uniform(0.94, 1.14))))
        x += l
    for px, py, ch, ta in places:
        for k in range(16, 0, -2):
            mot(d, px + k * K, py + k * K, ch, ta, ENCRE + (255,), contour=13 * K, cc=ENCRE + (255,))
    for px, py, ch, ta in places:
        mot(d, px, py, ch, ta, BLANC + (255,), contour=9 * K, cc=BLANC + (255,))
    masque = Image.new("L", im.size)
    dm = ImageDraw.Draw(masque)
    for px, py, ch, ta in places:
        mot(dm, px, py, ch, ta, 255)
    deg = Image.new("RGBA", im.size)
    dg = ImageDraw.Draw(deg)
    y0, y1 = 256 * K - taille * 0.55, 256 * K + taille * 0.55
    for y in range(int(y0), int(y1)):
        u = (y - y0) / (y1 - y0)
        u = 0.0 if u < 0.42 else (1.0 if u > 0.58 else (u - 0.42) / 0.16)
        dg.line((0, y, 512 * K, y), fill=tuple(int(a * (1 - u) + b * u) for a, b in zip(c, c2)) + (255,))
    im.paste(deg, (0, 0), masque)
    return im.rotate(penche, resample=Image.BICUBIC)


FRES = [("mot", "SAKASA", CYAN, VIOLET), ("mot", "逆夢", LILAS, ROI), ("mot", "PLUS BAS", BLANC, BLEU), ("mot", "落下", CYAN, ROI),
        ("des", chat, LILAS, INDIGO), ("des", oeil, CYAN, ROI), ("des", poisson, BLANC, VIOLET), ("des", eclair, CYAN, VIOLET),
        ("des", lune, LILAS, ROI), ("des", planche, BLANC, INDIGO), ("mot", "ONIRIQUE", LILAS, BLEU), ("mot", "CHUTE!", CYAN, MAUVE),
        ("fle", None, CYAN, VIOLET), ("fle", None, LILAS, BLEU), ("ray", None, BLANC, ROI), ("des", note, CYAN, INDIGO)]


def fresque(i):
    genre, a, c1, c2 = FRES[i]
    im = Image.new("RGBA", (512 * K, 512 * K))
    d = ImageDraw.Draw(im)
    c = 256 * K
    if genre == "mot":
        eclaboussures(d, c, c, 150 * K, c2 + (255,), 14, i)
        t = lettrage(a, tenir(a, 400 * K, 210 * K), c1, tuple(int(v * 0.6 + w * 0.4) for v, w in zip(c1, c2)), 9 if i % 2 else -7)
        im.alpha_composite(t)
    elif genre == "des":
        eclaboussures(d, c, c * 0.96, 165 * K, c2 + (255,), 18, i)
        for y in range(13):             # trame dans l'ombre
            for x in range(13):
                r = K * max(0.0, (y - 3) * 1.1)
                px, py = c - 150 * K + x * 25 * K + (12 * K if y % 2 else 0), c - 150 * K + y * 25 * K
                if math.hypot(px - c, py - c) < 140 * K:
                    d.ellipse((px - r, py - r, px + r, py + r), fill=ENCRE + (255,))
        cale = Image.new("RGBA", im.size)
        dc = ImageDraw.Draw(cale)
        a(dc, c, c * 0.97, 118 * K, c1 + (255,), ENCRE + (255,))
        al = cale.split()[3]
        gros = al.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.MaxFilter(9))
        im.paste(Image.new("RGBA", im.size, ENCRE + (255,)), (12 * K, 12 * K), gros)
        im.paste(Image.new("RGBA", im.size, ENCRE + (255,)), (0, 0), gros)
        im.alpha_composite(cale.rotate(-8, resample=Image.BICUBIC, center=(c, c)))
    elif genre == "fle":                # flèche de descente peinte au rouleau
        for k, col in enumerate([ENCRE, c2, c1]):
            m = (2 - k) * 14 * K
            for j in range(3):
                y = (70 + j * 125) * K
                p = [(70 * K - m, y - m), (c, y + 95 * K - m * 0.6), (442 * K + m, y - m), (442 * K + m, y + 62 * K + m * 0.6), (c, y + 160 * K + m), (70 * K - m, y + 62 * K + m * 0.6)]
                d.polygon(p, fill=(col if not (k == 2 and j == 1) else BLANC) + (255,))
    else:                               # rayons
        for k in range(16):
            a0 = k * math.tau / 16
            r = 235 * K * (1.0 if k % 2 else 0.7)
            d.polygon([(c, c), (c + math.cos(a0) * r, c + math.sin(a0) * r), (c + math.cos(a0 + 0.26) * r, c + math.sin(a0 + 0.26) * r)], fill=(c2 if k % 2 else CYAN) + (255,))
        d.ellipse((c - 90 * K, c - 90 * K, c + 90 * K, c + 90 * K), fill=ENCRE + (255,))
        mot(d, c, c, "逆", 130 * K, c1 + (255,))
    return im.resize((512, 512), Image.LANCZOS)


A = Image.new("RGB", (2048, 2048))
for i in range(32):
    A.paste(enseigne(i), ((i % 8) * 256, (i // 8) * 512))
A.save(OUT + "/enseignes.png", optimize=True)
F = Image.new("RGBA", (2048, 2048))
for i in range(16):
    F.paste(fresque(i), ((i % 4) * 512, (i // 4) * 512))
F.save(OUT + "/fresques.png", optimize=True)
