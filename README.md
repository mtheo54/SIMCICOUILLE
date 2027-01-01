# Simcicouille

City-builder 3D pour le serveur Discord **FC Onirique** : au centre la Grande Place et l'Assemblée, autour une grille
de quartiers (un par membre), des forêts, une montagne, un lac, un quartier d'affaires. Bac à sable sans argent.

**Le jeu actuel est dans [`godot/`](godot/)** (Godot 4.8). C'est là qu'on continue. Tout le détail technique est dans
[`godot/README.md`](godot/README.md).

> **À lire en premier : [`docs/LISEZMOI.md`](docs/LISEZMOI.md).** C'est le sommaire de la conception du jeu
> (le monde Surface / Envers, les spécialités, la magie, l'équilibrage, les mouvements, les boss, la réputation).
> Il faut le lire avant de coder quoi que ce soit : il dit ce que le jeu doit devenir.

## Où est quoi

| Dossier / fichier | Contenu |
|---|---|
| [`godot/`](godot/) | **le jeu** (Godot 4.8, Forward+, Jolt, Terrain3D) : code, shaders, modèles, textures, outils Blender |
| [`roblox/`](roblox/README.md) | **guide du passage sur Roblox** (projet à venir, rien de fabriqué) : quoi refaire, dans quel ordre, funnels, achats |
| [`docs/`](docs/) | documents de conception : monde, spécialités, magie, équilibrage, mouvements, boss, réputation ([sommaire](docs/LISEZMOI.md)) |
| `index.html`, `js/`, `assets/`, `vendor/` | **l'Arène** (navigateur, Three.js + Rapier) : bac à sable de combat pour tester les sorts, les fusions du grimoire, les armes enchantées et la physique. Voir plus bas. |
| [`ASSETS-LICENCE.md`](ASSETS-LICENCE.md) | licences des ressources de l'Arène (celles de Godot sont dans `godot/README.md`) |

Toutes les ressources tierces sont libres (CC0 ou MIT) : on peut les modifier et les redistribuer.

## Reprendre le projet en 5 minutes

0. Lire [`docs/LISEZMOI.md`](docs/LISEZMOI.md) et les documents qu'il liste.
1. Cloner le dépôt :
   ```
   git clone https://github.com/mtheo54/SIMCICOUILLE.git
   ```
2. Installer **Godot 4.8 stable**, version standard (pas la version .NET) : https://godotengine.org/download
3. Ouvrir `godot/project.godot` dans Godot. Le premier import prend plusieurs minutes (environ 420 Mo de modèles et
   de textures ; le cache `.godot/` n'est pas dans le dépôt, Godot le reconstruit).
4. F5. Le premier lancement calcule le relief (environ 10 s) puis le garde en cache.
   Pour l’**arène de combat** en première personne (Forge de sorts, déplacements rapides, monstres low poly, ragdolls) : ouvrir `scenes/arene.tscn` et faire F6.
   Captures : [`docs/captures/godot/`](docs/captures/godot/), détails dans [`docs/PORTAGE_GODOT.md`](docs/PORTAGE_GODOT.md).
5. Facultatif, pour les bruitages : ils viennent d'un pack payant (Cymatics) qui n'est pas dans le dépôt.
   Avec sa propre copie du pack, lancer `python godot/tools/import_cymatics.py "<dossier du pack>"`
   (voir la partie « Sons » de `godot/README.md`). Sans le pack, le jeu tourne en silence.

Une carte graphique récente est conseillée (rendu Forward+ avec SDFGI, brouillard volumétrique, herbe 3D) :
le jeu tourne entre 55 et 85 images/s en 1600 × 900 sur la machine de développement.

Outils facultatifs, seulement pour refabriquer des ressources : Blender 5.2 (voitures, vêtements, armes, accessoires),
Python 3 avec Pillow (textures), Node.js (conversion depuis la version navigateur).

## L'Arène (prototype de combat, navigateur)

Prototype rapide des systèmes de combat décrits dans `docs/` avant de les porter dans Godot :
- **sorts** : 169 éléments du niveau 1 au niveau 10 (magie et science, recettes de `docs/MAGIE.md`) et environ 190 sorts :
  projectiles, rayons, cônes, zones, murs et dômes, piliers, chaînes d'éclairs, trou noir, tornade, vague, télékinésie,
  tourelles, drones et robots alliés, invocations, nukes avec champignon, pluies de météores, laser orbital, portails,
  retour dans le temps, arrêt du temps, et les ultimes (Big Bang, Genèse, Ascension, Apocalypse, Fin des temps) ;
- **grimoire** (touche Tab) : fusion de deux éléments dans l'alambic (recettes de `docs/MAGIE.md`, et éléments **générés**
  à partir des traits pour les fusions inconnues), écriture des pages au **tracé de runes**, enchantement des armes,
  maîtrise ; un **mode test** permet tout sans s'entraîner ;
- **armes** : poings, épée, pistolet, fusil, avec éléments incrustés (feu, gel, foudre…) ;
- **physique réaliste** (Rapier) : le feu se propage (caisses, arbres, prairie), l'eau l'éteint et conduit la foudre,
  la glace fige, les explosions soufflent les objets et projettent les corps en **ragdoll** ;
- **mouvements** de `docs/MOUVEMENT.md` : sprint, glissade, saut glissé, 3 dashs, écrasement au sol et rebond,
  course murale, saut mural ;
- mannequins d'entraînement et vagues d'ennemis (touche V) ;
- **prise en main** : roue des sorts (Tab maintenu), aperçu au sol de la zone touchée, fiche du sort choisi, premiers pas,
  onglet « Sorts » du grimoire (touche G) pour équiper n'importe quel sort en un clic ;
- **impact frames** façon anime sur les gros coups, et **contreparties** des sorts de haut niveau (incantation, surcharge,
  prix du sang, épuisement). Le portage vers Godot et Jolt est décrit dans `docs/PORTAGE_GODOT.md`.

Lancer : servir le dossier avec un petit serveur (`python3 -m http.server`) puis ouvrir `index.html`.
Le code est en modules : `js/magie.js` (éléments, recettes, sorts, grimoire), `js/magie10.js` (science et niveaux 5 à 10), `js/sorts.js` (effets et réactions),
`js/physique.js`, `js/perso.js` (personnages et ragdoll), `js/joueur.js`, `js/armes.js`, `js/ennemis.js`,
`js/interface.js` (HUD et grimoire), `js/vfx.js`, `js/son.js` (bruitages synthétisés), `js/scene.js`.

L'ancienne version navigateur (city-builder) a été retirée ; elle reste dans l'historique Git.

## Branches

- `claude/bold-cori-v1a1lp` : branche par défaut, avec tout (jeu Godot, documents de conception, version navigateur).
- `godot/ville-surface` : branche de travail du jeu Godot, fusionnée dans la branche par défaut.
