# Porter l'Arène dans Godot (Jolt)

L'Arène (`index.html`, `js/`) sert de maquette jouable. Ce document dit comment reprendre chaque système dans le jeu Godot (`godot/`, Godot 4.8, moteur physique **Jolt**), pour un rendu et une physique bien plus réalistes.

## Réglages Jolt à activer
- Projet → Physique → 3D → **Moteur physique : Jolt Physics** (déjà le cas dans `godot/project.godot`).
- Pas de simulation : **120 Hz** pour les objets rapides (projectiles, débris), `physics/common/max_physics_steps_per_frame = 8`.
- **CCD** (détection continue) sur les projectiles et les débris légers.
- Couches de collision, comme dans `js/physique.js` : 1 décor, 2 joueur, 3 ennemis, 4 ragdolls, 5 objets, 6 projectiles.

## Correspondance des systèmes

| Arène (web) | Godot + Jolt |
|---|---|
| `physique.js` : corps Rapier, matériaux | `RigidBody3D` + `PhysicsMaterial` (friction, rebond) ; une ressource `Materiau` (densité, inflammable, conducteur, points de vie, fragile) |
| Souffle des explosions | `ShapeCast3D` ou `PhysicsDirectSpaceState3D.intersect_shape`, puis `apply_central_impulse` **après** la requête |
| Objets qui se brisent | Maillages pré-découpés (Voronoï, fait dans Blender) remplacés au moment du choc ; les morceaux sont des `RigidBody3D` |
| `perso.js` : ragdoll à 11 corps | `PhysicalBoneSimulator3D` + `PhysicalBone3D` avec **limites d'articulation** (coudes et genoux en charnière) : bien plus crédible que les rotules de la maquette |
| `joueur.js` : contrôleur | `CharacterBody3D` (glissade, dash, course murale, écrasement) ; mêmes valeurs de vitesse et de gravité |
| `sorts.js` : projectiles | `Area3D` rapides ou `RigidBody3D` avec CCD ; impact par signal `body_entered` |
| Zones (nuage, verglas, lave) | `Area3D` avec forme ; effets appliqués aux corps présents à chaque tic |
| Trou noir, tornade, apesanteur | `Area3D` avec **gravité ponctuelle** (`gravity_point = true`) et `gravity_space_override` : Jolt le gère nativement |
| Gel, glace glissante | `PhysicsMaterial` remplacé à chaud (friction ≈ 0,02) |
| Feu qui se propage | Même grille de cellules que la maquette pour l'herbe ; nœud `Combustible` sur les objets |
| Nukes, Big Bang | Mêmes phases (flash, boule de feu, onde, champignon, radiations) avec `GPUParticles3D` et volumes de brouillard (`FogVolume`) pour le champignon |
| `vfx.js` | `GPUParticles3D` (des milliers de particules sans coût CPU), `OmniLight3D` limitées, décalcomanies `Decal` pour les traces au sol |
| Impact frames | `CompositorEffect` ou un `ColorRect` plein écran avec un shader (même code que `IMPACT` dans `js/scene.js`) + `Engine.time_scale` à 0,05 pendant 0,1 s |
| `magie.js`, `magie10.js` | Ressources `.tres` (`Element`, `Sort`) générées une fois à partir des tables JS |
| `interface.js` | Scènes `Control` : barre de sorts, roue (Tab), grimoire, premiers pas |

## Règles de jeu à garder
- **Puissance selon le niveau** : ×(1 + 0,3 × (niveau − 1)).
- **Contreparties** : incantation 0,25 s × (niveau − 2) dès le niveau 3, interrompue par un coup ; surcharge (niveau − 3) × 9 ; prix du sang (niveau − 5) × 4 % de la vie dès le niveau 6 ; épuisement dès le niveau 8.
- **Lisibilité** : aperçu au sol de la zone touchée, roue des sorts qui ralentit le temps, fiche du sort au changement, premiers pas qui se cochent tout seuls.

## Ordre conseillé
1. Contrôleur du joueur et caméra (sensations d'abord).
2. Objets physiques + souffle + casse.
3. Ragdoll avec `PhysicalBone3D`.
4. Trois sorts de référence : boule de feu, éclair, trou noir.
5. Grimoire et roue des sorts.
6. Le reste des sorts, par familles (projectiles, zones, invocations, nukes…).
