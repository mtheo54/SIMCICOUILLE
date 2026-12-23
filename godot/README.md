# Simcicouille, version Godot : la ville de la Surface

City-builder pour le serveur Discord **FC Onirique**. Au centre, la Grande Place et l'Assemblée générale, où l'on peut entrer à pied. Autour, une grille de 7 × 7 emplacements : un quartier de 24 × 24 tuiles (144 m de côté) par membre. Bac à sable sans argent et sans limite, seulement dans son propre quartier.

## Lancer

- Godot **4.8** (Forward+). Ouvrir `godot/project.godot` dans l'éditeur, puis F5.
- Le premier lancement calcule le relief (environ 10 s), puis le garde en cache dans `user://`.
- Extensions utilisées : Terrain3D 1.1 (`addons/terrain_3d`) et Jolt Physics (moteur physique du projet).

Les fichiers créés par le jeu (sauvegarde de la ville, cache du relief) vont dans le dossier utilisateur de Godot :
sous Windows `%APPDATA%\Godot\app_userdata\Simcicouille\`. Supprimer `terrain_*.res` force le recalcul du relief.

## Le jeu actuel : ONIRIQUE

F5 ouvre l'accueil. **Continuer / Nouvelle partie** mènent au monde du dessus ; l'arène et l'ancienne ville (décrite plus bas) restent accessibles depuis l'accueil.

| Touche | Action |
|---|---|
| ZQSD, Espace, Maj, C | courir, sauter (double saut de classe, saut mural), dash, glissade / écrasement |
| Clic gauche (tenir : charger) | sort choisi, 1 à 6 ou molette |
| Clic droit | arme |
| Tab / I / K / M | Forge / fiche / échanger les classes / carte |
| E / J | lire le tableau des quêtes / journal |
| F | skate : monter, descendre |
| en skate | Espace tenu puis relâché : ollie · en l'air Maj + direction : figure · C + direction : grab · gauche / droite : tourner · S à la réception : manual · au sol C : se baisser, Maj : grand élan |
| A (AZERTY) | grappin, après le premier gros boss |
| E dans l'ascenseur (place du marché) | descendre dans le monde à l'envers ; E pendant le trajet : passer |
| Échap / F1 | pause et paramètres / caméra libre |

**En ligne** (quatre joueurs) : JOUER EN LIGNE à l'accueil, ou EN LIGNE dans la pause. Par Steam, chaque joueur installe d'abord le module (`tools/import_steam.py`, mode d'emploi en tête du fichier) ; sans Steam, par adresse IP (port 24555). Dans la ville du dessous, « agir » au départ d'un circuit de skate invite les amis à courir.

**Manette** (Xbox, PlayStation, Nintendo ; noms de la manette Xbox) :

| Bouton | Action |
|---|---|
| Stick gauche / droit | se déplacer / caméra |
| A / X / B | sauter / dash / glissade |
| RT / LT | sort choisi / arme |
| LB, RB | changer de sort |
| Y | lire, agir, lancer une course |
| Clic stick gauche / droit | skate / grappin |
| Croix haut / droite / gauche / bas | Forge / fiche / échanger les classes / journal |
| View / Menu | carte / pause |

Toutes ces touches et tous ces boutons se changent dans Paramètres, Commandes. Musiques : voir `assets/musique/LISEZMOI.md`.

Détails : [`docs/PORTAGE_GODOT.md`](../docs/PORTAGE_GODOT.md).

## Commandes de l'ancienne ville

| Touche | Action |
|---|---|
| ZQSD / WASD / flèches | déplacer la caméra (Maj : plus vite) |
| A / E ou clic droit glissé | tourner la caméra |
| Molette | zoom |
| Clic molette glissé | faire glisser la carte |
| 1 à 8 | outils : Regarder, Bâtiments, Routes, Chemins, Arbres, Effacer, Déménager, Se promener |
| R | tourner le bâtiment à poser |
| Échap | annuler l'outil ; en promenade, revenir à la vue ville |
| En promenade | ZQSD pour marcher, Maj pour courir, Espace pour sauter, souris pour regarder, molette pour la distance |
| E (près d'une voiture) | monter au volant / descendre |
| Au volant | Z/S accélérer, freiner, reculer · Q/D tourner · Espace frein à main |

La ville est sauvegardée automatiquement dans `user://ville.json`.

## Organisation

| Fichier | Rôle |
|---|---|
| `scripts/game.gd` | autoload `Game` : membres (`data/server.json`), catalogue (`data/buildings.json`), emplacements, sauvegarde |
| `scripts/world/world.gd` | scène principale : ciel, lumière, terrain, eau, forêts, ville, joueur |
| `scripts/world/land.gd` | relief : collines, montagnes au nord, plateau de la ville, rivière, lac, ruisseau, étang |
| `scripts/world/grass.gd` | herbe en 3D autour de la caméra (particules GPU lues dans les cartes du terrain : seulement sur les sols « herbe », avec des trous) |
| `scripts/world/trees.gd` | arbres générés (5 essences : tronc courbé, charpentières étagées, rameaux, bouquets de feuilles ; trois niveaux de détail), forêts et sapins de montagne |
| `scripts/world/city.gd` | rues bombées, caniveaux, bordures biseautées, coins arrondis, lampadaires, Grande Place, fontaines |
| `scripts/world/assembly.gd` | l'Assemblée générale : portique, coupole, hémicycle avec gradins, sièges, tribune et écran |
| `scripts/world/district.gd` | quartier d'un membre : bâtiments, routes, chemins, arbres, quartier de départ |
| `scripts/world/armory.gd` | la Salle des Légendes, derrière l'Assemblée : pavillon à colonnes, sol de marbre, verrière, 12 vitrines des armes légendaires |
| `scripts/world/downtown.gd` | quartier d'affaires au sud de la ville : 10 îlots dallés, une vingtaine de tours (mur-rideau, bandeaux, pierre, tours rondes, tour vrillée de 330 m), socles vitrés, toits techniques, héliports |
| `scripts/world/mist.gd` | brume locale : nappes au ras du sol en forêt, écharpes de nuages sur la montagne, voile sur le lac et l'étang |
| `scripts/world/props.gd` | accessoires Poly Haven : bancs, poubelles, bornes incendie, lampadaires anciens ; rochers, souches, fougères, buissons semés dans la campagne |
| `scripts/audio/sfx.gd` | autoload `Sfx` : bruitages (interface, construction, pas, voitures, musicien de rue de la Grande Place) |
| `scripts/vehicles/car.gd` | voiture conduisible (VehicleBody3D) : suspension, direction, traction ou propulsion, peinture vernie, phares, feux stop |
| `scripts/world/geo.gd` | outils de géométrie et matériaux partagés |
| `scripts/player/cam_rig.gd` | caméra de city-builder |
| `scripts/player/builder.gd` | outils de construction (aperçu, glisser, effacer, déménager) |
| `scripts/player/human.gd` | personnage : modèle, vrais vêtements (maillages faits dans Blender), cheveux, animations |
| `scripts/player/walker.gd` | promenade à pied à la 3e personne (CharacterBody3D) |
| `scripts/ui/hud.gd` | interface : choix du membre, barre d'outils, catalogue, essences d'arbres |
| `shaders/` | ciel, eau, façades des tours (`tower.gdshader`), feuillage, herbe, chaussée (usure, rapiéçages, fissures, flaques, relief), pavés et dalles, peau, tissu |
| `tools/import_cymatics.py` | copie les sons utilisés depuis le pack Cymatics (voir « Sons ») |
| `tools/blender/make_clothes.py` | fabrique les vêtements dans Blender à partir du corps (voir plus bas) |
| `tools/blender/make_cars.py` | fabrique les 5 voitures et leurs roues dans Blender |
| `tools/blender/make_weapons.py` | fabrique les 12 armes légendaires (docs/BOSS.md) dans Blender |
| `tools/blender/prep_polyhaven.py` | prépare les modèles Poly Haven : choix des variantes, découpe des lots, réduction, origine au pied, export .glb |

## Comment le monde est construit

Presque tout est généré par le code au lancement : la scène `scenes/main.tscn` ne contient que le nœud racine.
`scripts/world/world.gd` (`_ready`) monte le monde dans cet ordre :

1. **Environnement** (`_build_environment`) : ciel physique, soleil, brouillards, SDFGI, post-traitements.
2. **Terrain** (`_build_terrain`) : `Land` calcule les hauteurs et les types de sol, Terrain3D les affiche ; l'herbe 3D suit la caméra.
3. **Eau** (`_build_water`) : lac, rivière, étang.
4. **Forêts** (`Trees.plant_forests`), **accessoires de la campagne** (`Props.scatter_nature`), **brume** (`Mist.build`).
5. **Ville** (`City.build`) : rues, Grande Place, Assemblée, Salle des Légendes, quartier d'affaires, puis un quartier par membre (`District`).
6. **Joueur** : caméra de city-builder, outils de construction, marcheur, interface, voitures garées.

Repères : la ville est centrée sur l'origine, sur un plateau à 20 m d'altitude ; Y monte ; la montagne est au nord (Z négatif,
au-delà de −450 m) ; le quartier d'affaires est au sud (Z de 552 à 888 m). Les constantes de la grille sont dans `scripts/game.gd`
(tuile 6 m, quartier 144 m, rue 16 m, grille de 7 × 7).

Les données : `data/server.json` (rôles et membres du serveur, pour l'instant des exemples) et `data/buildings.json`
(catalogue : identifiant, nom, catégorie, emprise en tuiles, hauteur). Le modèle d'un bâtiment est
`assets/buildings/<identifiant>.glb`, sa vignette `assets/buildings/icons/<identifiant>.jpg`.

## Recettes

| Je veux… | Où |
|---|---|
| ajouter ou renommer un membre, changer un rôle | `data/server.json` |
| ajouter un bâtiment au catalogue | déposer le `.glb` dans `assets/buildings/`, ajouter une entrée dans `data/buildings.json` (et une vignette) |
| changer le relief (collines, montagne, rivière, lac) | `scripts/world/land.gd`, puis augmenter `CACHE_VERSION` pour invalider le cache |
| régler la brume | brouillards globaux dans `world.gd` (`_build_environment`) ; nappes locales dans `scripts/world/mist.gd` |
| plus ou moins d'arbres, de sapins | `Trees.plant_forests` (densité, pas de la grille) ; distances des niveaux de détail : `NEAR_END`, `MID_END`, `FAR_END` |
| plus ou moins de tours, plus hautes | `scripts/world/downtown.gd` (`hmax`, dispositions des îlots, styles de façade dans `shaders/tower.gdshader`) |
| la lumière, le ciel, l'heure | `world.gd` (`_build_environment`, soleil) et `shaders/sky.gdshader` |
| les touches, la caméra | `scripts/player/cam_rig.gd`, `builder.gd`, `walker.gd` ; voitures : `scripts/vehicles/car.gd` |

## Règles et pièges du projet

- **Les avertissements GDScript sont des erreurs.** Typer les variables de boucle, ne pas masquer une fonction globale
  (`seed`, `round`…), écrire `floori(k / 3.0)` plutôt qu'une division entière, ne pas déduire un type depuis un `Array` non typé.
- **Une nouvelle `class_name`** n'est reconnue qu'après un import : rouvrir l'éditeur, ou lancer
  `Godot --headless --path godot --import`.
- **Tout aléatoire passe par un `RandomNumberGenerator` à graine fixe** (jamais `randf()` ni `shuffle()` globaux) :
  la ville doit être identique à chaque lancement.
- **Le feuillage reste hors de SDFGI** (`gi_mode` désactivé) : sinon les cartes ajourées deviennent des murs et le sous-bois est noir.
- **Les ombres coûtent cher** : seule la version lointaine (invisible) des arbres projette des ombres, jusqu'à 520 m.
- **L'herbe remet sa visibilité à chaque image** (`grass.gd`, `_process`) : pour la cacher, couper aussi son traitement.
- **Le brouillard d'altitude de Godot ne dépend pas de la distance** : une densité forte voile même ce qui est tout près ;
  garder une valeur faible et épaissir plutôt avec des volumes de brume.
- **Mesurer avant d'optimiser** : les options `--prof-*` (plus bas) coupent un poste à la fois. Vue de loin, la ville coûte
  moins de 0,5 ms ; l'herbe, les forêts et les ombres font l'essentiel.
- Commentaires et textes du jeu en français.

## Ressources (toutes libres)

- **Bâtiments** : 153 modèles CC0 (mint.gg), convertis depuis la version web par `tools/convert_mint.mjs`.
- **Personnages** : Quaternius (CC0), convertis avec leurs 43 animations par `tools/convert_chars.mjs`.
  Ces mouvements animent aussi les héros du monde (`tools/mouvements/cuire.gd`).
- **Arbres** : générés avec Cosmo Tree Gen de CosmonautFrog (MIT, `addons/cosmo_tree_gen/LICENSE.md`).
- **Herbe** : texture de touffe de FabinhoSC (CC0) et image de vent de SimpleGrassTextured, IcterusGames (MIT, `assets/monde/herbe/LICENCE.txt`).
- **Nuages** : Sunshine Clouds 2 de Bonkahe (MIT, `addons/SunshineClouds2/LICENCE.txt`).
- **Textures** : ambientCG (CC0), préparées par `tools/prep_textures.py` et `tools/prep_textures2.py`
  (12 sols du terrain avec hauteur pour le relief, 3 asphaltes, pavés, briques, béton, 6 tissus).
- **Ville du dessous** : modèles et robots faits maison sous Blender (`tools/cite/`), matériaux photo ambientCG (CC0) préparés par
  `tools/prep_cite.py`, enseignes en Zen Kaku Gothic New et Yuji Syuku (Google Fonts, OFL).
- **Herbe 3D** : d'après l'exemple de particules de Terrain3D (MIT).
- **Accessoires et nature** : Poly Haven (CC0, https://polyhaven.com/models), photogrammétrie en textures 1K,
  dans `assets/props/` : banc peint (painted_wooden_bench), poubelle métal et rouillée (metal_trash_can),
  borne incendie neuve et usée (fire_hydrant), lampadaire ancien (street_lamp_01), souche (tree_stump_01),
  rochers (boulder_01, namaqualand_boulder_02, rock_moss_set_01 et 02), buissons (shrub_02, shrub_04), fougères (fern_02).
  Les packs low-poly (Kenney, Quaternius, Poly Pizza) ont été écartés : leur style dessiné jurerait avec le rendu réaliste.

## Sons

Les bruitages viennent du pack **« Cymatics - Ultimate Percussion Vol 1 »**. Sa licence ne permet pas de
redistribuer les fichiers tels quels : ils **ne sont pas dans le dépôt** (`assets/audio/cymatics/` est ignoré par Git).
Pour les avoir, il faut sa propre copie du pack, puis :

```
python godot/tools/import_cymatics.py "C:/chemin/vers/Cymatics - Utimate Percussion Vol 1"
```

Le script copie les 38 sons choisis sous des noms courts (`build_1.wav`, `step_3.wav`…). Sans eux, le jeu tourne
normalement, en silence (la console affiche « pack Cymatics absent »).

| Moment | Groupe | Sons du pack |
|---|---|---|
| clic sur un bouton, changement d'outil | `ui_tap`, `ui_switch` | Pen Tap, Thick Switch |
| bâtiment posé / refusé | `build`, `deny` | Wood Tom, Wood Tonk, Wrapped Wood Strike / Empty Jug |
| route ou chemin tracé | `road` | Nylon Stick, Various Stick Hit |
| arbre planté / élément effacé | `tree`, `erase` | Bag Crunch, Gift Bag, Gum Pack / Plastic Scrape, Soda Can |
| déménager, tourner (R) | `move`, `rotate` | Toolbox, Dice Box |
| aller à son quartier | `chime` | Tingsha Bells |
| pas, réception d'un saut | `step`, `land` | Homemade Gravel et Rock Shakers, Stacked Shakers |
| monter en voiture, en descendre | `car_in`, `car_out` | Key Rattle |
| musicien de rue près de la fontaine ouest de la Grande Place (son en 3D, audible à 90 m) | `plaza` | 5 boucles de percussions entre 78 et 95 BPM |

Ajouter un son : l'ajouter à `SOUNDS` dans `tools/import_cymatics.py` (nom `groupe_numéro`), relancer le script,
régler son volume dans `VOL` de `scripts/audio/sfx.gd`, puis appeler `Sfx.play("groupe")` (son d'interface) ou
`Sfx.play_at("groupe", position)` (son placé dans le monde). Un groupe tire un son au hasard parmi ses fichiers.

## Vêtements (Blender)

```
blender -b --factory-startup --python godot/tools/blender/make_clothes.py -- godot/assets/chars
```

Pour chaque sexe et chaque vêtement (t-shirt, débardeur, sweat, chemise, veste, jean, jogging, short, jupe, chaussures),
le script reprend la zone du corps couverte, la subdivise, efface l'anatomie, l'écarte du corps (plus ample vers les ourlets),
donne une épaisseur au tissu, ajoute un col, garde les poids des os et exporte `assets/chars/clothes/<sexe>_<vêtement>.glb`.
Dans le jeu, la peau cachée par un vêtement n'est pas dessinée, elle ne traverse donc jamais le tissu.
Les coupes de `make_clothes.py` et celles de `human.gd` (TOPS, BOTS) doivent rester identiques.

## Voitures et armes (Blender)

```
blender -b --factory-startup --python godot/tools/blender/make_cars.py -- godot/assets/vehicles
blender -b --factory-startup --python godot/tools/blender/make_weapons.py -- godot/assets/weapons
```

**Voitures** (citadine, berline, SUV, sportive, utilitaire) : la carrosserie est une cage de sections
(ligne de toit, ligne de caisse, largeur, rentrée des vitres) lissée par subdivision, avec des arêtes vives sur les lignes
d'épaule et autour des vitres, découpée aux passages de roues puis élargie par des ailes. Matières posées sur la cage :
peinture, vitres, bas de caisse. S'y ajoutent phares, clignotants, feux, calandre, pare-chocs, rétroviseurs, poignées,
essuie-glaces, plaques, échappement et un habitacle (sièges, planche de bord, volant). Roue : pneu à sculptures,
jante à dix branches, disque et étrier. Dans le jeu, la peinture est métallisée et vernie (clearcoat).
Environ 170 voitures sont garées le long des trottoirs ; on peut toutes les conduire.

**Armes légendaires** : profils tournés (manches, canons), lofts de sections (lames en losange, fers de lance),
sections balayées le long de courbes (branches d'arc, griffes, dents du trident, cuir enroulé), plaques extrudées puis biseautées.
Les noms de matières (acier, or, cuir, cristal, `lueur_*`…) sont repris par `armory.gd` (lueurs en émission, cristal et glace translucides).

## Arsenal de l'arène : bâtons, armes à feu, monstres, personnages et armures (Blender)

Blender 5.2 (testé avec la 5.2.6), sans interface :

```
blender -b --factory-startup --python godot/tools/blender/make_arsenal.py -- godot/assets/arsenal [<dossier des rendus>] [batons flingues monstres]
blender -b --factory-startup --python godot/tools/blender/make_personnages.py -- godot/assets/arsenal [<dossier des rendus>] [magicien guerrier paladin scientifique athlete]
```

Avec un dossier de rendus, chaque objet est aussi photographié en studio (Cycles sur le processeur, environ 15 s par image).
Les outils communs (matières, lofts, balayages, sphères bosselées, cristaux, studio, caméra) sont dans `tools/blender/outils_geo.py`.

- **Bâtons de mage** (`assets/arsenal/batons/`) : bâton du pèlerin (bois noueux dont les branches enferment un cristal),
  bâton de lune (croissant d'argent, cristal et anneaux en orbite), bâton d'os (vertèbres, crâne cornu, orbe violet),
  bâton runique (spirale d'or, halo de runes, orbe d'énergie). Debout, pied en z = 0, environ 1,85 m.
- **Armes à feu** (`flingues/`) : revolver, fusil d'assaut à lunette, fusil à pompe, blaster arcanique. Canon vers +X.
- **Monstres** (`monstres/`) : golem de pierre à fissures de lave, araignée des ombres, slime translucide (métaboules)
  avec ce qu'il a avalé, bête cornue. Face vers −Y.
- **Personnages et armures** (`armures/`) : magicien gris (robe, chapeau, barbe), guerrier (armure de plates, cape, heaume
  à visière), paladin (armure noire runique, tabard, cape), scientifique (blouse, réservoir dorsal, fioles, lunettes),
  athlète (tenue légère, protections de cuir). Les pièces sont **ajustées sur le vrai corps** : le maillage du personnage
  est découpé en tranches le long de chaque os, le rayon du corps est mesuré dans chaque direction, puis une coque un peu plus
  large est construite. Chaque pièce est exportée sous le nom `<design>__<os>` ; dans le jeu, `Human.armure(design)` l'accroche
  à son os (BoneAttachment3D), elle suit donc les animations. Les tenues sont faites pour un sexe (scientifique et athlète :
  corps féminin ; les autres : masculin).

**Kit du monde du dessus** (bâtiments médiévaux, arbres, rochers…, pour `scenes/monde.tscn`) :

```
blender -b --factory-startup --python godot/tools/blender/make_monde.py -- godot/assets/monde [<dossier des rendus>]
```

**Faune du monde** (cerf, lapin, renard, sanglier, ours, mouton, oiseaux, en pièces animables) :

```
blender -b --factory-startup --python godot/tools/blender/make_faune.py -- godot/assets/faune [<dossier des rendus>]
```

**Héros jouable avec squelette** (4 tenues selon la classe) :

```
blender -b --factory-startup --python godot/tools/blender/make_heros.py -- godot/assets/heros [<dossier des rendus>]
```

**Bestiaire low poly** (designs originaux, en pièces détachées animées par code dans le jeu) :

```
blender -b --factory-startup --python godot/tools/blender/make_lowpoly.py -- godot/assets/arsenal/lowpoly [<dossier des rendus>]
```

Dans l'arène : **B** fait passer l'arme tenue en main (épée, 4 bâtons, 4 armes à feu), et les ennemis portent la tenue de
leur spécialité. Rendus : `docs/captures/blender/`.

## Accessoires Poly Haven

Téléchargés au format glTF 1K depuis l'API publique de Poly Haven (sans compte), puis préparés par :

```
blender -b --factory-startup --python godot/tools/blender/prep_polyhaven.py -- <dossier des glTF> godot/assets/props
```

Le script garde une variante par modèle (ou découpe les lots : 13 roches, 4 buissons, 4 fougères), réduit les maillages
de photogrammétrie (de 30 000 à 100 000 triangles vers 3 000 à 9 000, le détail restant dans les normal maps),
pose l'origine au centre de la base et exporte un .glb avec ses textures.
En jeu, `props.gd` les dessine par lots (MultiMesh) découpés en secteurs, chacun avec sa distance d'affichage.
La campagne en reçoit environ 34 000 : fougères, souches, roches et buissons en sous-bois, buissons en bouquets
et blocs erratiques dans les prés, éboulis sur les pentes raides et la montagne (posés dans le sens de la pente).

**Ombres des forêts** : les arbres détaillés ne projettent plus d'ombre eux-mêmes ; c'est leur version simplifiée,
invisible, qui le fait (même ombre tachetée, bien moins de cartes de feuillage à découper). Le feuillage est aussi
exclu de SDFGI (des cartes ajourées y devenaient des murs pleins et le sous-bois tombait dans le noir).
En forêt dense : 23 → 44 images/s.

## Brume, niveaux de détail, quartier d'affaires

**Brume.** Trois couches qui se complètent :
- brouillard de profondeur : net sur les 150 premiers mètres (la vue de city-builder reste claire), puis de plus
  en plus épais jusqu'à 2,3 km où tout se fond dans un voile bleuté ;
- brouillard d'altitude : au-dessus de 175 m, les sommets et le haut des plus grandes tours se perdent dans les nuages ;
- brouillard volumétrique (300 m autour de la caméra) avec 78 volumes de brume (`mist.gd`) : nappes au ras du sol dans
  les forêts, déchirées par un bruit 3D ; écharpes de nuages accrochées aux pentes ; voile sur le lac et l'étang.

**Niveaux de détail.** Mesuré depuis une colline face à la ville, la ville elle-même ne coûte presque rien ;
ce qui pèse, c'est l'herbe 3D, les forêts et les ombres. D'où :
- arbres en trois versions : proche (jusqu'à 260 m), moyenne (jusqu'à 760 m), lointaine (quelques grandes cartes,
  16 à 40 triangles, jusqu'à 2 km, au-delà la brume a tout avalé) ;
- ombres des arbres projetées par la version lointaine, invisible : l'ombre reste tachetée pour une fraction du coût ;
- couche lointaine de l'herbe allégée (moins de brins, moins de segments) ;
- seuil des niveaux de détail automatiques des modèles importés relevé (bâtiments, voitures, accessoires),
  lampadaires coupés au-delà de 520 m ;
- feuillage et écorce s'effacent en tramé tout près de la caméra (plus d'écran bouché quand elle traverse un arbre).

**Forêts.** 71 000 arbres (contre 33 000) : forêts plus serrées, et des taches de sapins sur les pentes praticables
de la montagne (les falaises restent nues). Sapins lointains en cônes pleins, sans pointe claire ni tronc qui dépasse.

**Quartier d'affaires.** Au sud de la ville, dans le prolongement de ses rues (le terrain y est aplani comme le plateau).
Les tours montent vers le centre du quartier pour dessiner une ligne d'horizon. Toutes les façades tiennent dans un seul
maillage ; le shader `tower.gdshader` dessine étages, montants, allèges et vitres à partir des coordonnées en mètres,
donne à chaque vitre sa propre rugosité et une infime inclinaison (les reflets du ciel se brisent comme sur un vrai
mur-rideau) et passe à une couleur moyenne au loin pour éviter le moiré.

| Vue (1600 × 900) | avant | après |
|---|---|---|
| forêt dense, à pied | 23 i/s puis 44 | 57 i/s, avec 2 fois plus d'arbres |
| colline face à la ville | 56 i/s | 67 i/s |
| montagne | 60 i/s | 69 i/s |
| Grande Place | 75 i/s | 83 i/s |
| quartier d'affaires, au pied des tours | — | 66 i/s |

## Captures automatiques (pour tester)

```
Godot_v4.8-stable_win64_console.exe --path godot --resolution 1600x900 -- --shot=C:/chemin/image.png [--cam=x,y,z,cx,cy,cz] [--ui] [--walk=x,z,angle] [--tool=build:<id>]
    [--drive=modèle,x,z,couleur,angle] [--throttle] [--car=modèle,x,z,angle,couleur] [--still]
    [--no-nature] [--no-mist] [--prof-grass] [--prof-sdfgi] [--prof-ssil] [--prof-shadow]
    [--prof-hide=Noeud,Noeud] [--prof-hide-class=Classe] [--prof-list]
```

Les options `--prof-*` coupent un poste de rendu (herbe, SDFGI, SSIL et SSAO, ombres du soleil) pour mesurer ce qu'il coûte ;
`--no-nature` ne sème pas les accessoires de la campagne, `--no-mist` ne pose pas les volumes de brume ;
`--prof-hide` cache des nœuds du monde par leur nom (`Forets`, `Ville`, `Terrain3D`…), `--prof-hide-class` par leur classe,
`--prof-list` affiche les nœuds du monde.

Le jeu attend que la scène soit prête, mesure les performances, enregistre l'image puis se ferme.

## Où en est le jeu

Fait : la ville de la Surface (grille de quartiers, rues, Grande Place, Assemblée visitable, Salle des Légendes,
quartier d'affaires), le relief avec montagne, rivière, lac et étang, 71 000 arbres, 34 000 accessoires, l'herbe 3D,
la brume, la construction dans son quartier (bâtiments, routes, chemins, arbres, effacer, déménager), la promenade
à pied, 5 voitures conduisibles, les personnages habillés, les 12 armes légendaires en vitrine.

Défauts connus :
- face au soleil, la ville vue de loin paraît très laiteuse (brouillard) ;
- les sapins à moyenne distance gardent un léger aspect en étages (des imposteurs pré-rendus régleraient ça) ;
- les manches des sweats paraissent un peu « musclées » ;
- les membres de `data/server.json` sont des exemples : pas encore de lien avec le vrai serveur Discord.

## Prochaines étapes prévues

Trains et motos (magnétiques, antigravité), circulation des PNJ et des voitures (navigation), armes en main (combat),
éditeur de personnage, effets Effekseer, données Discord via un bot, puis le monde de l'Envers (voir `docs/MONDE.md`).
