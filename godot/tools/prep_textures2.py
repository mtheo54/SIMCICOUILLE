"""Textures 2K du « grand lot » de variété (sol, routes, trottoirs, tissus), à partir des matériaux CC0 d'ambientCG.

Usage : python -I godot/tools/prep_textures2.py <dossier des zip ambientCG 2K-JPG décompressés>
Chaque matériau est attendu dans <dossier>/<Id>/<Id>_2K-JPG_*.jpg.

Sorties (godot/assets/textures/) :
- terrain/<nom>_alb_h.webp et _nrm_r.webp : 12 sols pour Terrain3D (couleur + hauteur, normale + rugosité)
- ground/<nom>_*.jpg : routes, trottoirs, bordures (couleur, normale, rugosité, hauteur)
- fabric/<nom>_*.jpg : tissus des vêtements (couleur ramenée au gris pour être teinte en jeu, normale, rugosité)
"""
import sys
from pathlib import Path

from PIL import Image, ImageOps

SRC = Path(sys.argv[1])
OUT = Path(__file__).resolve().parents[1] / 'assets' / 'textures'
for d in ('terrain', 'ground', 'fabric'):
    (OUT / d).mkdir(parents=True, exist_ok=True)


def mat(asset, kind):
    return Image.open(SRC / asset / f'{asset}_2K-JPG_{kind}.jpg')


# Ordre = identifiant de texture Terrain3D (ne pas changer sans changer Land.T_*)
TERRAIN = [
    ('grass', 'Grass004'), ('rock', 'Rock030'), ('forest', 'Ground037'), ('gravel', 'Gravel023'),
    ('meadow', 'Grass001'), ('darkgrass', 'Grass002'), ('drygrass', 'Grass003'), ('moss', 'Moss002'),
    ('dirt', 'Ground066'), ('earth', 'Ground054'), ('forestmoss', 'Ground068'), ('roots', 'Ground048'),
]
for name, asset in TERRAIN:
    col = mat(asset, 'Color').convert('RGB')
    disp = mat(asset, 'Displacement').convert('L').resize(col.size)
    disp = ImageOps.autocontrast(disp, cutoff=1)   # hauteurs étalées sur 0..1 : meilleur mélange et meilleur relief
    nrm = mat(asset, 'NormalGL').convert('RGB').resize(col.size)
    rough = mat(asset, 'Roughness').convert('L').resize(col.size)
    Image.merge('RGBA', (*col.split(), disp)).save(OUT / 'terrain' / f'{name}_alb_h.webp', quality=92, alpha_quality=95, method=6)
    Image.merge('RGBA', (*nrm.split(), rough)).save(OUT / 'terrain' / f'{name}_nrm_r.webp', quality=94, alpha_quality=92, method=6)
    print('terrain', name)

GROUND = {'asphalt': 'Asphalt031', 'asphalt_new': 'Asphalt015', 'asphalt_old': 'Asphalt012',
          'bricks': 'PavingStones092', 'cobble': 'PavingStones070', 'concrete': 'Concrete034'}
for name, asset in GROUND.items():
    mat(asset, 'Color').convert('RGB').save(OUT / 'ground' / f'{name}_color.jpg', quality=92)
    mat(asset, 'NormalGL').convert('RGB').save(OUT / 'ground' / f'{name}_normal.jpg', quality=94)
    mat(asset, 'Roughness').convert('L').save(OUT / 'ground' / f'{name}_rough.jpg', quality=90)
    ImageOps.autocontrast(mat(asset, 'Displacement').convert('L'), cutoff=1).save(OUT / 'ground' / f'{name}_height.jpg', quality=92)
    print('sol', name)

FABRIC = {'jersey': 'Fabric030', 'knit': 'Fabric026', 'linen': 'Fabric035', 'canvas': 'Fabric062',
          'denim': 'Fabric023', 'leather': 'Leather026'}
for name, asset in FABRIC.items():
    col = mat(asset, 'Color').convert('RGB')
    # en niveaux de gris centrés sur ~0,7 : la couleur du vêtement est appliquée en jeu (sauf le jean, gardé bleu)
    if name != 'denim':
        g = ImageOps.grayscale(col)
        g = ImageOps.autocontrast(g, cutoff=2)
        lo, hi = 150, 235
        g = g.point(lambda v: int(lo + (hi - lo) * v / 255))
        col = Image.merge('RGB', (g, g, g))
    col.resize((1024, 1024), Image.LANCZOS).save(OUT / 'fabric' / f'{name}_color.jpg', quality=92)
    mat(asset, 'NormalGL').convert('RGB').resize((1024, 1024), Image.LANCZOS).save(OUT / 'fabric' / f'{name}_normal.jpg', quality=94)
    mat(asset, 'Roughness').convert('L').resize((1024, 1024), Image.LANCZOS).save(OUT / 'fabric' / f'{name}_rough.jpg', quality=90)
    print('tissu', name)
