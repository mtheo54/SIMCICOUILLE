# Simcicouille

City-builder 3D pour le serveur Discord **FC Onirique** : au centre la Grande Place et l'Assemblée, autour une grille
de quartiers (un par membre), des forêts, une montagne, un lac, un quartier d'affaires. Bac à sable sans argent.

**Le jeu actuel est dans [`godot/`](godot/)** (Godot 4.8). C'est là qu'on continue. Tout le détail technique est dans
[`godot/README.md`](godot/README.md).

## Où est quoi

| Dossier / fichier | Contenu |
|---|---|
| [`godot/`](godot/) | **le jeu** (Godot 4.8, Forward+, Jolt, Terrain3D) : code, shaders, modèles, textures, outils Blender |
| [`docs/`](docs/) | documents de conception : monde, spécialités, magie, équilibrage, mouvements, boss, réputation ([sommaire](docs/LISEZMOI.md)) |
| `index.html`, `js/`, `assets/`, `vendor/` | ancienne version navigateur (Three.js). Plus jouée, mais pleine d'idées et de systèmes à reprendre (trains, emplois, intérieurs, circulation…) |
| `old/` | version navigateur encore plus ancienne |
| [`ASSETS-LICENCE.md`](ASSETS-LICENCE.md) | licences des ressources de la version navigateur (celles de Godot sont dans `godot/README.md`) |

Toutes les ressources tierces sont libres (CC0 ou MIT) : on peut les modifier et les redistribuer.

## Reprendre le projet en 5 minutes

1. Cloner le dépôt sur la branche du jeu Godot :
   ```
   git clone -b godot/ville-surface https://github.com/mtheo54/SIMCICOUILLE.git
   ```
2. Installer **Godot 4.8 stable**, version standard (pas la version .NET) : https://godotengine.org/download
3. Ouvrir `godot/project.godot` dans Godot. Le premier import prend plusieurs minutes (environ 420 Mo de modèles et
   de textures ; le cache `.godot/` n'est pas dans le dépôt, Godot le reconstruit).
4. F5. Le premier lancement calcule le relief (environ 10 s) puis le garde en cache.

Une carte graphique récente est conseillée (rendu Forward+ avec SDFGI, brouillard volumétrique, herbe 3D) :
le jeu tourne entre 55 et 85 images/s en 1600 × 900 sur la machine de développement.

Outils facultatifs, seulement pour refabriquer des ressources : Blender 5.2 (voitures, vêtements, armes, accessoires),
Python 3 avec Pillow (textures), Node.js (conversion depuis la version navigateur).

## Branches

- `godot/ville-surface` : le jeu Godot (cette version).
- `claude/bold-cori-v1a1lp` : branche par défaut, avec la version navigateur et les documents de conception.
