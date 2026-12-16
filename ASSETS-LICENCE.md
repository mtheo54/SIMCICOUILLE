# Modèles 3D tiers

Tous les modèles de `assets/` sont dans le domaine public (licence CC0 1.0) :

- `nature.bin` : « Ultimate Nature Pack » de Quaternius (quaternius.com)
- `cars.bin` : « Cars Pack » de Quaternius
- `props.bin` : feux, cônes, panneaux du pack « Public Transport » de Quaternius
- `train.bin` : « Modular Train Pack » de Quaternius

Ils ont été convertis depuis l'OBJ d'origine vers un format binaire compact
(positions, normales, couleurs par sommet). `vendor/` contient three.js r160 (licence MIT).

## Bâtiments 3D détaillés (`assets/mint/`)
153 bâtiments, gratte-ciel et monuments issus de la bibliothèque gratuite de Mint (https://mint.gg/free-3d-models), sous licence
**CC0 1.0** (domaine public : usage libre, modification et redistribution autorisées, sans attribution obligatoire).
Ils ont été allégés pour le jeu (maillage simplifié à 4,5–11 k triangles, texture de 512 à 1024 px) et mis à l'échelle
réelle (par exemple Tour Eiffel 330 m, Big Ben 96 m, Flatiron Building 87 m). Chaque modèle est stocké en deux fichiers :
`<nom>.json` (géométrie quantifiée, compressée gzip puis encodée en base64) et `<nom>.jpg` (texture).
La liste complète figure dans `assets/mint/index.json`.
