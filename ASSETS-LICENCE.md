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
réelle (par exemple Tour Eiffel 330 m, Big Ben 96 m, Flatiron Building 87 m). Chaque modèle est stocké en deux fichiers :
`<nom>.json` (géométrie quantifiée et compressée avec meshoptimizer, puis gzip et base64, avec la carte de relief 1024 px
et la carte rugosité / métal 256 px intégrées) et `<nom>.col.webp` (couleur, 1024 px).
La liste complète figure dans `assets/mint/index.json`.

## Véhicules réalistes (`assets/veh/`)
33 véhicules issus de la même bibliothèque Mint (https://mint.gg/free-3d-models), licence **CC0 1.0** : limousine,
supercar, hypercar électrique, berlines, coupés, SUV, voitures de police, citadines, kei car, Mini, taxi, bus, fourgon,
camion, ambulance, camion de pompiers… Même traitement que les bâtiments (environ 11 k triangles, échelle réelle
d'après la longueur du véhicule), même format : `<nom>.json` (géométrie + relief 512 px + rugosité / métal 256 px)
et `<nom>.col.webp`. `assets/veh/index.json` indique pour chacun le nom, le rôle du serveur qui y a accès, les dimensions
et une vignette.

## Bibliothèque de décompression (`vendor/meshopt_decoder.mjs`)
Décodeur de meshoptimizer 1.3 par Arseny Kapoulkine (https://github.com/zeux/meshoptimizer), licence **MIT**
(Copyright (c) 2016-2025 Arseny Kapoulkine). Il sert à décompresser la géométrie des bâtiments et véhicules Mint.

## Animations des personnages (`assets/anim/ual.json`)
Mouvements capturés de la « Universal Animation Library » de **Quaternius** (https://quaternius.com/packs/universalanimationlibrary.html,
aussi sur https://opengameart.org), licence **CC0 1.0** (domaine public). 39 clips (marche, course, sprint, saut, coups de poing,
épée, pistolet, conduite, assis, danse, nage, chute…) ont été transférés sur le squelette des personnages du jeu puis
compressés (quaternions 16 bits). Aucun fichier d'origine n'est redistribué tel quel.

## Sons
Tous les sons (moteurs, armes, portes, alarme, interface…) sont synthétisés en direct par `js/sfx.js` : aucun fichier audio tiers.
