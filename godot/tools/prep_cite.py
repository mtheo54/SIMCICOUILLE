#!/usr/bin/env python3
"""Matériaux photo de la ville du dessous (ambientCG, licence CC0 : https://ambientcg.com).
usage : python3 tools/prep_cite.py <dossier des archives décompressées> ; écrit assets/cite/tex/<nom>_{c,n,orm,e}.jpg
_orm : rouge = occlusion, vert = rugosité, bleu = métal. Les .import sont écrits d'avance (compression vidéo, mipmaps)."""
import sys, os
from PIL import Image
SRC = sys.argv[1]
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "cite", "tex")
os.makedirs(OUT, exist_ok=True)
LISTE = {"bitume": "Asphalt025C", "trottoir": "PavingStones128", "pave": "PavingStones150", "dalle": "Tiles138", "beton": "Concrete034", "beton_use": "Concrete044D",
    "beton_banche": "Concrete042A", "brique": "Bricks097", "carrelage": "Tiles107", "enduit": "Plaster007", "tole": "CorrugatedSteel009", "plaque": "MetalPlates006",
    "peint": "PaintedMetal012", "acier": "Metal046B", "rouille": "Rust009", "grille": "DiamondPlate008C", "mousse": "Moss002", "neige": "Snow010A", "bois": "Wood094",
    "fac_a": "Facade021B", "fac_b": "Facade022C", "fac_c": "Facade023B", "fac_d": "Facade023C", "fac_e": "Facade024C", "fac_f": "Facade025B"}
IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://assets/cite/tex/%s"

[params]

compress/mode=2
compress/high_quality=false
compress/normal_map=%d
mipmaps/generate=true
roughness/mode=0
process/fix_alpha_border=false
detect_3d/compress_to=0
"""


def ecrire(im, nom, q, normale=False):
    im.save(os.path.join(OUT, nom), quality=q)
    f = os.path.join(OUT, nom + ".import")
    if not os.path.exists(f):
        open(f, "w").write(IMPORT % (nom, 1 if normale else 0))


for nom, src in LISTE.items():
    fac = nom.startswith("fac_")
    res = "2K" if fac else "1K"
    base = os.path.join(SRC, src + ("_2" if fac else ""), "%s_%s-JPG_" % (src, res))
    c = Image.open(base + "Color.jpg").convert("RGB")
    ecrire(c, nom + "_c.jpg", 88)
    n = Image.open(base + "NormalGL.jpg").convert("RGB")
    ecrire(n.resize((1024, 1024), Image.LANCZOS), nom + "_n.jpg", 90, True)
    def canal(s, defaut):
        return Image.open(base + s + ".jpg").convert("L") if os.path.exists(base + s + ".jpg") else Image.new("L", c.size, defaut)
    orm = Image.merge("RGB", (canal("AmbientOcclusion", 255), canal("Roughness", 180), canal("Metalness", 0)))
    ecrire(orm.resize((1024, 1024), Image.LANCZOS), nom + "_orm.jpg", 88)
    if fac:
        ecrire(Image.open(base + "Emission.jpg").convert("RGB"), nom + "_e.jpg", 90)
print(len(LISTE), "matériaux")
