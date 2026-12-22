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

## Où on en est
Scène `res://scenes/arene.tscn` (la ville `main.tscn` n'est pas touchée). Pour la lancer : ouvrir la scène dans l'éditeur et faire F6, ou `godot --path godot res://scenes/arene.tscn`.

### Vue 2.5D et Forge de sorts
- **Vue 2.5D par défaut** : caméra haute qui regarde un peu vers la visée, visée à la souris, cercle de runes au sol qui montre la zone du sort choisi. Les grands sorts dans le ciel (éclipse, tempête, jugement) relèvent la caméra un moment. **V** passe en vue par-dessus l'épaule.
- **Forge de sorts (Tab ou G)** : le jeu se met en pause. Sur une grille hexagonale, la case du haut reçoit le **noyau** (un élément), puis on étend un chemin de runes reliées :
  - **9 éléments** : feu, glace, foudre, vent, terre, lumière, vide, arcane, sang ;
  - **9 formes** : projectile, rayon, cercle de runes, nova, pluie, orbes chercheurs, mur, bouclier, faille ;
  - **9 modificateurs** : multiplication, ampleur, puissance, célérité, écho, chaîne, gravité, durée, éclats.
- Chaque rune posée = +1 niveau (10 au plus) : plus de puissance, et la répartie qui va avec (incantation, surcharge, prix du sang, épuisement).
- Deux éléments ensemble font une **fusion** ; certaines combinaisons donnent un **sort signature** :

| Combinaison | Sort |
|---|---|
| n'importe quel élément + faille | **Faille** : une déchirure dans l'espace ; on voit l'autre côté à travers (2e caméra, vrai portail) et on ressort à la visée en la traversant (objets et ennemis aussi) |
| vide + lumière | **Éclipse** : un astre noir à couronne de lumière assombrit le monde, attire tout, puis s'embrase et tombe |
| sang + vide | **Singularité** : l'écran vire au rouge, des rayons écarlates s'allument un par un puis tirent tous ensemble, vol de vie |
| feu + lumière | **Soleil ardent** : un soleil bouillonnant grossit au-dessus du lanceur puis s'écrase et laisse un tapis de feu |
| glace + vent / feu + vent / vent + cercle | **Tornades** (glacée avec cristaux en orbite, de feu, de poussière) : elles errent et aspirent objets et ragdolls (forces Jolt) |
| foudre + vent / foudre + cercle | **Tempête / Colère du ciel** : éclairs qui tombent du ciel sur les cibles |
| arcane + cercle | **Cercle de lames** |
| feu + cercle | **Tapis de feu** |
| lumière + cercle | **Jugement** (colonne de lumière) |
| glace + cercle | **Pics de givre** (gèle les cibles) |
| vide + cercle | **Trou noir** (des plaques du sol s'arrachent et sont aspirées) |
| glace + foudre | **Cristaux** |
| feu + terre + pluie | **Pluie de météores** |
| feu + lumière + cercle + 3 puissance | **Fusion nucléaire** |

22 recettes toutes prêtes se chargent d'un clic dans la Forge.

### Distorsions (la puissance se voit, sans en abuser)
- **Vision** (filtre plein écran sous l'interface, `distorsion_ecran.gdshader`) : ondes de choc qui tordent l'image en anneau, pincements gravitationnels qui aspirent l'image vers le trou noir, l'éclipse ou la singularité, tourbillon autour des tornades, légère séparation des couleurs sur les très gros coups seulement.
- **Gravité « planète »** (lentille gravitationnelle) : autour d'une très grosse masse, l'image se courbe vers elle comme près d'un astre. La courbure grandit de façon exponentielle en approchant du centre, avec une légère torsion en spirale, mais sans repli (grossissement final ≈ ×3, ni anneau dur ni image inversée). Sur le trou noir, l'éclipse, la singularité, la bombe atomique, et un instant à l'impact des plus grosses explosions (l'énergie s'effondre sur elle-même avant le souffle).
- **Gravité physique exponentielle** (`Sorts.Puits`) : g(d) = g_bord · exp((R − d) / λ), λ choisi pour atteindre g_max au centre ; l'attraction double environ tous les 1,5 m (mesuré dans Jolt : 2,5 m/s² au bord d'un puits de 8 m, 32 m/s² à 1,5 m, 60 au cœur). Tire les objets, les ragdolls et fait tomber les personnages quand elle dépasse 14 m/s². Utilisée par le trou noir, l'éclipse, la singularité, la rune Gravité, l'élément Vide et la main (niveau 6 et plus). Scénario de vérification : `--scenario=gravite`.
- **Puits de gravité dans la main** : pendant l'incantation, un minuscule astre noir avec son disque grossit dans la paume du joueur, des particules y sont aspirées, l'espace se courbe autour de la main (plus fort à haut niveau) et, à partir du niveau 6, les objets proches sont attirés vers elle. Au lâcher, la masse se libère en une onde.
- **Carte** (`refraction.gdshader`, dans le monde) : anneau qui fait onduler le sol, dôme de choc qui gonfle, brume de chaleur au-dessus du tapis de feu, du mur de flammes, du soleil ardent, de la tornade de feu et de la colonne du Jugement.
- **Dosage** : l'intensité suit la puissance du sort (rien sous un certain seuil, d'abord le sol, puis la vision, puis dôme et couleurs pour les plus forts), les effets durent moins d'une seconde, 6 ondes au plus à la fois. Pendant le hitstop, les ondes se figent avec l'image.
- **Réglage** : touche **F**, coupée / douce (par défaut) / forte. Pour les captures : `--distorsion=0`, `1` ou `1.6`.

### Fichiers

| Fichier | Rôle |
|---|---|
| `scripts/arene/arene.gd` | Décor au crépuscule, lumière, objets, personnages, impact frames, hitstop, secousse, assombrissement, teinte d'écran, captures automatiques |
| `scripts/arene/combattant.gd` | Joueur : vue 2.5D ou épaule, visée souris, 6 emplacements de sorts, incantation, répartie, bouclier, épée, esquive |
| `scripts/arene/runes.gd` | Runes, grille hexagonale, compilation d'une grille en sort, combinaisons, recettes, icônes |
| `scripts/arene/forge.gd` | L'écran de la Forge de sorts |
| `scripts/arene/magie.gd` | Exécute un sort fabriqué : formes, impacts par élément, modificateurs, sorts signature |
| `scripts/arene/sorts.gd` | Souffle physique commun, projectiles, trou noir (gravité ponctuelle `Area3D`), pilier, météores, bombe atomique |
| `scripts/arene/ragdoll.gd` | 11 `PhysicalBone3D` (charnières aux coudes et genoux, cônes ailleurs) |
| `scripts/arene/cible.gd` | Mannequins et ennemis : vie, chiffres de dégâts, gel, ragdoll, relevé, réapparition |
| `scripts/arene/objets.gd` | Caisses, tonneaux (dont explosifs en chaîne), tours de briques, vitres qui éclatent en morceaux |
| `scripts/arene/distorsion.gd` | Distorsions de la vision et de la carte, lentilles gravitationnelles, réglage global |
| `scripts/arene/specialites.gd`, `fiche.gd` | 13 spécialités : vie et mana par niveau, coût des sorts, affinités ; fiche personnage (touche C) |
| `scripts/arene/hud.gd` | Barre des 6 sorts (runes de chaque sort), fiche du sort avec sa répartie, vie, surcharge, viseur |
| `shaders/` | `distorsion_ecran`, `refraction`, `faille`, `runes_cercle`, `couronne`, `tornade`, `bouclier`, `rayon`, `lame`, `etoile`, `impact`, `trou_noir`, `disque`, `champignon` |

Commandes : ZQSD/WASD, Maj courir, Espace sauter, A (Q en AZERTY) esquive, **clic gauche sort**, clic droit épée, 1 à 6 choisir, Tab Forge, V vue, F distorsion, C fiche personnage, M mana illimitée, B changer d'arme, molette zoom, clic molette maintenu pour tourner la caméra.

Captures automatiques : `godot --path godot --fixed-fps 30 res://scenes/arene.tscn -- --captures=/dossier [--distorsion=0|1|1.6] [--scenario=chocs,vue,forge,boule,tornade,faille,tempete,lames,orbes,singularite,eclipse,soleil,jugement,pics,bouclier,trou_noir]`.

Captures (rendu logiciel, sans carte graphique) : [`docs/captures/godot/2d5/`](captures/godot/2d5/) pour la vue 2.5D et la Forge, [`docs/captures/godot/distorsion/`](captures/godot/distorsion/) pour les distorsions (à gauche sans, à droite avec), [`docs/captures/godot/`](captures/godot/) pour la première version.

À faire ensuite : enchantement des armes avec une rune, sons d'impact, ennemis qui lancent eux aussi des sorts.
