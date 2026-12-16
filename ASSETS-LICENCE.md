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
Ils ont été allégés pour le jeu (maillage simplifié à 60 % des triangles, soit environ 11 k par modèle) et mis à l'échelle
réelle (par exemple Tour Eiffel 330 m, Big Ben 96 m, Flatiron Building 87 m). Chaque modèle est stocké en quatre fichiers :
`<nom>.json` (géométrie quantifiée et compressée avec meshoptimizer, puis gzip et base64), `<nom>.col.webp` (couleur, 1024 px),
et `<nom>.nrm.webp` (relief / normal map, 1024 px) ; la carte rugosité et métal (256 px) est intégrée au `.json`.
La liste complète figure dans `assets/mint/index.json`.

## Bibliothèque de décompression (`vendor/meshopt_decoder.mjs`)
Décodeur de meshoptimizer 1.3 par Arseny Kapoulkine (https://github.com/zeux/meshoptimizer), licence **MIT**
(Copyright (c) 2016-2025 Arseny Kapoulkine). Il sert à décompresser la géométrie des bâtiments Mint.
