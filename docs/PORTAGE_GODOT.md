# Porter l'Arène dans Godot (Jolt)

L'Arène (`index.html`, `js/`) sert de maquette jouable. Ce document dit comment reprendre chaque système dans le jeu Godot (`godot/`, Godot 4.8, moteur physique **Jolt**), pour un rendu et une physique bien plus réalistes.

## Choix du moteur

On reste sur Godot. Si le jeu devient limité (qualité d'image, gameplay ou physique), il passera sur Unreal en reprenant ses principes :
garder donc les règles et les nombres (sorts, boss, quêtes, espèces, réglages) dans des tableaux lisibles, séparés de l'affichage.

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

### Accueil, menu, qualité (`scripts/qualite.gd`, `scripts/ui/`)
- **Écran d'accueil** (`scenes/accueil.tscn`, scène de lancement) : les quatre héros sur une île flottante, mer de
  nuages au couchant. Jouer mène au **choix du héros** (la caméra va vers lui, il montre son double saut) et à la
  graine du monde, transmises par `Partie`. Options, arène, ancienne ville, quitter.
- **Pause** (Échap ou Start, `menu_jeu.gd`, `tuile.gd`) : jeu figé et flouté, mosaïque de dix grandes tuiles penchées ;
  la plus grande montre le héros dans la pose où la pause l'a surpris. Pictogrammes : `tools/icones/make_menus.js`.
- **Paramètres** (`ecran_reglages.gd`, `ligne_reglage.gd`), les mêmes à l'accueil et en pause : graphismes, écran, son,
  commandes, jeu, confort. Chaque ligne a son explication ; la carte « Ta machine » dit ce que l'ordinateur accepte.
- **Commandes** (`scripts/touches.gd`) : toutes les touches se redéfinissent (deux actions en conflit échangent) ; manette
  prise en charge. Le reste du code demande `Touches.appui(evenement, "saut")` ou `Touches.tenu("saut")`, jamais une touche.
- **Manette** (`scripts/manette.gd`, chargé au démarrage) : détecte ce que le joueur tient, cache la souris, ajoute A et B à la validation
  et au retour des menus. Tout écran se parcourt au stick ou à la croix ; la Forge et la fiche ont un curseur (`_viser`, `_survoler`).
  `Touches.nom()` affiche le bouton de la manette branchée (Xbox, PlayStation, Nintendo) dès qu'on la prend en main. Chaque action a sa touche et son
  bouton, modifiables séparément. Contrôle : `lance.py pad` (manette simulée).
- **Mise à l'échelle** (`scripts/materiel.gd`) : FSR 1.0, FSR 2.2 et MetalFX sont ceux de Godot 4.8. **FSR 4.1 n'est pas
  actif** : la détection de carte est faite (Radeon RX 6000 à 9000, Ryzen AI, Windows, pilote 26.10.1), mais il manque un module natif
  (GDExtension C++ chargeant les bibliothèques signées d'AMD) qui se déclarerait par le singleton `ModuleFSR4`. Tant
  qu'il manque, l'option est sautée. Il doit être compilé et essayé sur un PC Windows avec une carte compatible.
- **Images générées** (`Materiel.generation`, `Qualite.affichage`, Paramètres, Écran) : un script Godot ne peut pas les faire. Il faudrait glisser l'image inventée pile entre deux vraies, dans une file d'affichage à part ; le premier essai (retiré en v0.1.202) doublait le compteur sans rendre le jeu plus fluide. Le pilote le fait pour tout jeu Vulkan : AFMF 2 (Radeon RX 6000 et plus, puces 700M et plus), Smooth Motion (GeForce RTX 40 et 50). Le réglage prépare le jeu : plein écran, synchro coupée, moitié de la fréquence de l'écran. Le joueur l'allume aussi dans le logiciel de sa carte. **Jamais essayé avec le pilote allumé.** FSR 1.0 et 2.2 vérifiés en photo : `lance.py --image fsr REEL=1 OU=haut`.
- **Son** : quatre volumes (bus Musique, Effets, Interface). **Musiques** : déposer les fichiers dans `assets/musique/`
  (noms dans `LISEZMOI.md`), `scripts/audio/musique.gd` les joue avec un fondu.
- **Style papier découpé** (`decoupe.gd`, `logos.gd`, `hud_monde.gd`) : interface en jeu, pause et paramètres. Les 124 logos
  de sorts viennent de `tools/icones/make_icones.js`. Captures : `docs/captures/godot/interface/`.
- **Quatre qualités** (bas, moyen, haut, ultra, enregistrées dans `user://reglages.cfg`) : rayon et densité de
  l'herbe, portée des arbres et du sous-bois, distance du contour noir, distance du relief du sol, paliers du
  terrain, ombres (portée et taille), anticrénelage, échelle de rendu, simplification automatique des maillages,
  distance de vue, nombre d'animaux et d'oiseaux, et un **léger brouillard** (plus présent en qualité basse pour
  cacher une portée plus courte). Onze groupes de détails se règlent aussi à part (« Personnalisé »).
- **Moins de triangles au loin** : le terrain a trois paliers par tronçon (facettes de 4 m, 8 m, 16 m, avec une
  jupe qui cache les fentes entre paliers) ; chaque arbre, rocher, buisson… a une version simplifiée (~35 % des
  faces, `*_lod.glb`, faite dans Blender) affichée sans contour au-delà de 60 à 260 m selon la qualité.
- **Banc d'essai** (menu) : la caméra suit un parcours fixe de 30 s (ville, rue, forêt, cascade, vue d'ensemble)
  et donne la moyenne, le 1 % le plus lent et le minimum d'images par seconde (aussi dans `user://banc_essai.txt`).

### Progression (`scripts/progres.gd`, `scripts/ui/ecran_progres.gd`)
- Un pourcentage calculé sur la partie enregistrée : quêtes 20, boss du dessus 22, boss du dessous 8, parchemins 10, sorts 14, maîtrise 6, héros 8, ville d'en bas 12. Tuile **Progression** dans le menu pause, ligne **Progression** à l'accueil, et « Niveau · % » à côté de Continuer.
- Les boss pas encore battus s'affichent « ? ? ? ». Le secret n'est **ni compté, ni annoncé** : on atteint 100 % sans lui. Quand on l'a commencé, une ligne SECRET apparaît et ajoute jusqu'à 10 points (110 %).

### Nuages en volume (`scripts/monde/nuages.gd`, `addons/SunshineClouds2`)
- Extension Sunshine Clouds 2 (Bonkahe, licence MIT), fichiers utiles en jeu seulement. Le nœud `Nuages` la règle, la branche sur le soleil et le vent, et la coupe dans le monde d'en bas.
- Réglage à part dans les graphismes (« Nuages en volume ») : bas = ciel dégagé, puis de plus en plus fin.
- `use_environment_fog` doit rester à 1 : le calcul d'atmosphère de l'extension noircit l'image sous Godot 4.8.

### Feu (`scripts/arene/flammes.gd`, `shaders/flamme.gdshader`)
- `Flammes.brasier(parent, taille, couleur)` : langues rongées par un bruit qui monte, cœur presque blanc, fumée, braises, lueur qui tremble. Une seule couleur suffit, le reste s'en déduit : on peut donc avoir un feu vert, bleu, rouge ou violet.
- Tout le feu passe par là : boules de feu et leur traînée, explosions, tapis, mur, tornade, soleil, braseros (`Vfx.feu_continu`, `Vfx.gerbe`, `Magie._flammes`). Les barils de la ville ont leur version légère, `shaders/cite/feu.gdshader`.
- Dessin et code originaux. Les packs d'effets dont la licence interdit la redistribution ne vont pas dans ce dépôt, qui est public.

### Introduction (`scripts/intro.gd`, `scripts/envers/reveil.gd`, `tools/intro/`)
- Presque deux minutes, quinze phrases, une voix anglaise très grave, sous-titres français. Elle passe **avant la première partie** (option `intro_vue`), se revoit depuis l'accueil, et se passe en tenant une touche.
- **Film** : `film.tscn` tourne chaque prise **dans le jeu** (vrai monde, vraie ville du dessous, vrais boss, vrais sorts) avec un éclairage de cinéma sombre, sans contours. Une fonction `plan_…` par prise ; `decoupage.json` donne les prises de chaque phrase et leur part du temps. Il faut un écran, même virtuel :
  `SURECH=1.5 godot --path . --resolution 1920x864 --fixed-fps 24 tools/intro/film.tscn -- --dos=IMAGES --plans=ville_a,ville_b --pas=1`
  (`SURECH` : image calculée plus grande puis réduite. Trois lancements en parallèle, chacun avec ses prises, vont plus vite. Sans carte graphique : `AC=7 QUALITE=2`.)
  (`--pas=24` : une image par seconde, pour un essai rapide).
- **Montage** : `monter.py IMAGES assets/intro/film.ogv` (`DEBUT=22 FIN=60` pour un essai) coupe selon `decoupage.json` et `plans.json`, ajoute fondus, bords sombres et grain. Theora, le seul format que Godot lit.
- **Ambiances** : `rouge` (boss), `bleue` (la chute), `crepuscule` (le monde), `nuees` (couleur des nuages en volume), `rais` (rais de lumière). `_bon_cote` cherche le côté d'où filmer un boss sans colline devant.
  Pendant le tournage, `monde.gd` ne tourne pas : `_decor` amène herbe et arbres détaillés autour de la caméra.
- **Le Réveil** (`Reveil`) : la machine qui a tué le sommeil, cent mètres d'engrenages, construite par le code : œil fendu, chiffres romains, projecteurs qui balaient la ville, vapeur. Elle n'existe que dans le film pour l'instant.
- **Voix** : `voix.py`, modèle libre Qwen3-TTS (Apache 2.0). Le timbre est inventé à partir d'une description écrite, il n'imite personne. Texte dans `narration.json`. Volume à part dans les paramètres.
- **Son** : `mixer.py` choisit les prises, descend et traite la voix, et fabrique toute l'ambiance (aucun échantillon). Il écrit aussi `plans.json`, qui cale le film sur la voix : changer la voix oblige à remonter le film. Une musique posée sous `assets/musique/intro.ogg` se joue par-dessus.
- Polices Cinzel et Cormorant Garamond (licence OFL, dans `assets/fonts/`).
- L'introduction ne révèle ni le boss secret, ni qui s'est endormi.

### Héros en troisième personne (`scripts/monde/heros.gd`, `tools/blender/make_heros.py`)
- **Héros low poly avec squelette** (16 os : hanches, torse, tête, écharpe, bras / avant-bras / mains, cuisses /
  jambes / pieds). Chaque classe a sa tenue. FURRY utilise les 16 os communs et ajoute trois os pondérés
  pour la queue. Les griffes sont créées et attachées en jeu par `ModeleArme`.
- **FURRY** se régénère avec `tools/blender/make_heros.py` en définissant la variable d’environnement
  `SEUL=furry`. Pour exporter aussi les pièces modifiables en FBX et Blender, définir `FURRY_SOURCES`
  avec le chemin absolu d’un dossier en dehors du projet. Après retouche du modèle, exporter le maillage
  et son armature en GLB vers `assets/heros/heros_furry.glb` en conservant les noms des os et leur pose de repos.
  Relancer le générateur écrasera les retouches du GLB.
- **Animation par les os, en code** : poses de repos, course, glissade, saut, chute, dash, écrasement, impact,
  atterrissage, saut mural, salto, frappe magique, réacteur ; chaque os suit sa pose par un ressort (fluide, léger
  dépassement ; l'écharpe et la tête traînent) ; bassin qui monte et descend, écrasement-étirement de tout le corps,
  inclinaison dans les virages.
- **Déplacements de Twisted** (sans glisser le long des murs) : course rapide permanente (11 m/s), Maj : dash
  (3 charges, 7 m en 0,18 s, une fois en l'air), Espace : saut avec tampon et marge au bord du vide, dash-saut,
  glissade-saut, jusqu'à 3 sauts muraux ; C / Ctrl : glissade au sol (17 m/s, on peut tourner) ou écrasement en l'air
  (55 m/s, onde de choc) ; sauter dans le quart de seconde après un écrasement fait rebondir d'autant plus haut que
  la chute était haute.
- **Double saut selon la classe** : athlète, salto arrière groupé ; magicien, un sort part du bâton et frappe le sol
  là où l'on vise (onde de choc, dégâts aux cibles proches) ; scientifique, réacteur dorsal tant qu'on tient Espace
  (1,3 s de carburant, rechargé au sol) avec les mini-mitrailleuses qui arrosent le sol). FURRY effectue un bond orientable. Les autres classes font une vrille.
- Caméra orbitale à la souris (bras à ressort qui évite les murs, champ de vision qui s'élargit avec la vitesse,
  secousses aux impacts). Troncs et rochers solides. K : changer de classe (essai), F1 : caméra libre.
- Captures : `-- --graine=1234 --captures=<dossier> --heros`.

### Monde du dessus (médiéval, généré) — `scenes/monde.tscn`, `scripts/monde/`
- **Généré par une graine** (`GenMonde`) : la même graine redonne le même monde ; R en crée un nouveau.
  1,6 km de côté, facettes de 4 m (rendu low poly dessin animé, une couleur par triangle). Génération en ~2 s.
- **Relief toujours en mouvement** : grandes collines, ondulations, petites bosses partout ; chaque biome
  ajoute le sien (dunes du désert, falaises en paliers des montagnes, bosses de la forêt enchantée, marais au
  ras de l'eau) ; couronne de grandes montagnes au bord du monde ; lacs dans les creux.
- **7 biomes** tirés de cartes de température, d'humidité, de montagne et de magie : prairie, forêt, marais,
  désert, toundra, montagnes, forêt enchantée ; roche sur les pentes, neige en altitude, sable au bord de l'eau.
- **Ville médiévale fortifiée** au centre, sur un plateau : 16 tours, remparts à créneaux, 4 portes en
  diagonale, château sur une butte au nord, église, place du marché (puits, échoppes, lanternes), rues pavées
  bordées de maisons à colombages, puis le reste de la ville un peu de travers. Routes de campagne qui
  partent des portes en évitant l'eau et les pentes, hameaux le long des routes, champs en bandes de labour,
  moulins qui tournent, îles flottantes qui dérivent au-dessus de la forêt enchantée.
- **Kit Blender** (`tools/blender/make_monde.py`, 51 objets originaux, dont chêne géant, bouleau, saule, cerisier, arbre magique, fougère, souche, tronc couché, nénuphar…) : maisons à colombages (3), maison en
  pierre, tour, rempart, porte de ville, donjon, église, puits, moulin (pales à part), échoppes, tonneau,
  caisse, charrette, lanterne ; arbres (rond, haut, automne, sombre, mort), sapins (et enneigés), cactus,
  palmier, buisson, rochers (4), roseaux, fleurs, herbe, champignons géants, cristaux, île flottante.
  Primitives communes avec le bestiaire dans `lowpoly_base.py`.
- **Sol en vrai relief** (`shaders/sol.gdshaderinc`) : autour du joueur, un maillage fin (`sol_proche.gdshader`, un
  point tous les 20 à 50 cm sur 16 à 32 m selon la qualité, sans en Bas) est soulevé par la carte graphique : mottes,
  routes creusées avec ornières et talus, sillons. Les voies sont tracées à 1 m près (`GenMonde.voies`, distance
  signée au bord). Pavés, dalles et cailloux sont de vrais objets (`Herbe._pierres`). Occlusion des creux, éclairage
  en quatre paliers, occlusion à l'écran et léger flou des lointains en Haut et Ultra.
- **Densité** : végétation en deux étages par case de 4 m (arbres et gros rochers, puis sous-bois : fougères,
  souches, troncs couchés, champignons, cailloux, herbes hautes, fleurs), forêts serrées (~50 % des cases),
  roseaux et nénuphars au bord de l'eau ; chaque plante a sa teinte (instances colorées) ; ~48 000 objets en
  MultiMesh par région de 320 m, avec une distance d'affichage par type. Bâtiments avec collision.
- **Herbe en brins** (`herbe.gd`, `shaders/herbe_brins.gdshader`) : touffes de 5 brins de hauteurs et de
  couleurs différentes selon le biome (verts, jaunes, olive, lavande et turquoise dans la forêt enchantée),
  blé doré dans les champs ; tuiles de 24 m chargées autour de la caméra (6 touffes/m² tout près), vent en vagues.
- **Plateaux à falaises** (9 mesas au bord découpé) avec **lac perché**, canal et **chute d'eau** qui tombe dans
  un bassin ; **sources** qui jaillissent des falaises de montagne ; ruban d'eau animé (`shaders/cascade.gdshader`),
  embruns au pied.
- **Faune** (`tools/blender/make_faune.py`, `animal.gd`) : cerf, lapin, renard, sanglier, ours, mouton, oiseaux
  (bleus, rouges). Une cinquantaine d'animaux vivent autour de la caméra selon le biome (moutons en troupeaux près
  des champs, cerfs en harde…) : ils broutent, se promènent, lèvent la tête vers toi, s'enfuient au galop
  (le lapin par bonds) ; 7 nuées d'oiseaux tournent au-dessus, battements et vols planés.
- Pour l'instant on le survole en caméra libre (ZQSD, Espace/Ctrl, Maj, M : carte) ; le personnage en
  troisième personne arrive à l'étape suivante. Captures : `-- --graine=1234 --captures=<dossier>`.

### Combat dans le monde (étape 4) — `scripts/monde/combat.gd`

- **Tout est manuel** : clic gauche = sort choisi (1 à 6 ou molette), maintenu = surcharge (dès la maîtrise 3), clic droit = arme de la classe. Une zone au sol montre où le sort va tomber. Plus le rang est haut, plus l'incantation est longue et spectaculaire (cercle de runes, lévitation).
- **Deux classes** (`specialites.gd`) : chacune garde son niveau, la première donne l'arme, la paire donne un avantage (`SYNERGIES`). `K` les échange, `I` ouvre la fiche.
- **Rangs** : 1 à 8 à la Forge (`Tab`) selon le niveau du héros ; 9 et 10 seulement avec le parchemin d'un **sanctuaire** (« ? » de la carte, `M`) : trois vagues puis un gardien (`sanctuaire.gd`).
- **Monstres par biome** (`menaces.gd`, table `TABLE`), texture sale et pixelisée calculée par `shaders/toon.gdshader` (`pixels`, `crasse`). Modèles : `tools/blender/make_lowpoly.py`.
- **Sauvegarde** : `user://partie.json` (`partie.gd`), à la pause, en quittant et aux moments importants.
- **Sons** (`bruits.gd`) : synthétisés au lancement, aucun fichier. Volume dans les options.
- **Contour** : `Toon.lisser` range la normale moyenne dans la tangente et l'épaisseur dans l'alpha des sommets ; après modification d'un maillage importé, il faut aussi retirer son `shadow_mesh`, sinon il disparaît.
- **Collisions** des bâtiments : le maillage exact (`Monde.poser`). Les boîtes englobantes bouchaient les portes de la ville.
- **Essais** : les lancer comme des scènes, pas avec `--script` (les autoloads manqueraient).

Captures : [`docs/captures/godot/combat/`](captures/godot/combat/).

### Jeu d'acteur des monstres (`scripts/arene/poses_monstres.gd`, `monstre.gd`)
Chaque espèce a une démarche, un comportement au repos, une réaction quand elle voit le héros (« ! ») et une attaque
signature (`NUMEROS` : durée, repos, distances). Captures : `docs/captures/godot/monstres/`.

| Monstre | On le reconnaît à… | Attaque signature |
|---|---|---|
| Gobelin | sautille, se gratte, ricane ; ameute les siens | toupie au gourdin, puis il a le tournis |
| Champignon | danse, pirouette à chaque bond | gonfle son chapeau et crache un nuage de spores |
| Œil volant | cligne, fait des loopings | recule, fixe, fonce en vrille |
| Golem de cristal | dort en tas de rochers, se déplie | se roule en boule ; sonné s'il heurte un obstacle |
| Gelée | rampe en accordéon | flaque qui glisse, salto, s'écrase |
| Loup | s'assoit, hurle pour appeler la meute, tourne autour | se tapit puis bondit |
| Scorpion | pianote, court en crabe par à-coups | s'enterre (seul le dard dépasse), jaillit |
| Squelette | saccadé comme une marionnette, perd sa tête | lance son bras, qui revient ; se relève une fois de son tas d'os |
| Épouvantail | se fige quand on le regarde (1,6 s au plus) | tournoie sur son piquet, faux tendue |
| Gardien | se relève et se martèle la poitrine | onde de choc |

Un monstre sonné rate son attaque ; golem en boule et scorpion enterré encaissent 60 % de dégâts en moins.

### Quêtes et sanctuaires (`scripts/monde/quetes.gd`, `scripts/ui/journal.gd`)
- **Tableau** sur la place du marché (E pour lire) : cinq quêtes de trois ou quatre étapes, à partir des niveaux 1, 3, 5, 7
  et 10. Étapes : vaincre, lancer un élément, ramasser des éclats, atteindre un lieu, battre un gardien.
- **Journal** (J, ou la pause) ; quête suivie en haut à gauche, direction et distance sur la boussole.
- Un sanctuaire reste **scellé et absent de la carte** jusqu'à la fin de sa quête ; ensuite colonne de lumière, boussole, carte.
- Tout est dans `Quetes.LISTE` (données) ; progression enregistrée dans `user://partie.json`.

### Nouveaux monstres et gros boss (`scripts/arene/`, `scripts/monde/repaires.gd`)

Huit monstres de biome (`poses_biomes.gd`), chacun avec sa démarche et une attaque annoncée au sol : sanglier (charge),
souche (racines), crapaud (langue), cactus (rafale d'épines), bonhomme de neige (boules), tortue (toupie), feu follet
(flammes guidées), corbeau (piqué). `danger.gd` fournit les zones annoncées, projectiles et piques communs.

Sept boss, un par biome, dorment dans un repaire fixe pour un monde donné (tête de mort sur la carte et la boussole) :

| Boss | Biome | Niveau | Attaques |
|---|---|---|---|
| Grosh, roi des gobelins | plaine | 4 | massue, saut, toupie, appel de la horde |
| Vieux Chêne | forêt | 6 | racines, glands, ronces, poing |
| Hydre | marais | 8 | chaque tête mord, crache ou souffle ; une tête de plus à 2/3 puis à 1/3 de vie |
| Gueule-des-Sables | désert | 10 | jaillit du sable, crache, aspire ; invulnérable sous terre |
| Yéti | toundra | 12 | poings, saut, rocher, blizzard, pics de glace |
| Kitsune | forêt enchantée | 14 | ruée, neuf feux, mirage, pluie de feu |
| Kokuryū, le dragon noir | montagnes | 18 | charge en piqué, souffle, foudre, étau de ses anneaux |

- `boss.gd` : états dort / combat / agonie, rage à mi-vie, abandon et récupération si le héros s'éloigne de plus de 150 m.
- Taille : `geant` (échelle du corps, 3 à 4,4) et `lourd` (lenteur des gestes) dans `Boss.FICHES`. Tout en découle : allonge
  `_g`, zones au sol `_z` (elles grandissent moins que le corps, pour rester esquivables), temps `_l`. Debout, ils font
  de 22 à 34 m ; le Ryū mesure environ 125 m. Les clairières (52 m, 68 m pour le Ryū) et la caméra suivent.
- La caméra bute contre les géants (`COUCHE_CAMERA`) et les anneaux qui la masquent s'effacent.
- `boss_chaine.gd` : la tête trace un chemin, les anneaux le suivent ; chaque anneau peut être touché. Après trois
  attaques il se pose, épuisé : dégâts × 1,6.
- `boss_hydre.gd` : cous en courbe de Bézier tirés par des ressorts.
- Un boss vaincu est compté dans la sauvegarde (`combat.boss_vaincus`) et revient, plus fort, après dix minutes.
- Modèles : `tools/blender/make_boss.py`.

### Skate et grappin (`scripts/monde/skate.gd`, `grappin.gd`)

- Le skate remplace la physique du héros (`Skate.physique`) tant qu'il est dessus : la pente accélère, on pousse jusqu'à
  15 m/s, 44 m/s au plus en descente. États : sol, air, barre, chute. Les sorts restent utilisables.
- Figures : kickflip, heelflip, 360 shove-it, 360 flip (deux pressions), frontflip, backflip, cinq grabs, 180 à 1080,
  wallie, 50-50, 5-0, nosegrind, boardslide, manual. Score = points × nombre de figures, encaissé 0,9 s après une
  réception propre (mana et un peu d'expérience) ; figure inachevée ou planche de travers : chute, combo perdu.
- `monde.rails` : segments à glisser. Skatepark près de la porte sud-est, barres en ville, tremplins le long des routes.
- Grappin : débloqué par `combat.boss_vaincus` non vide, portée 48 m, utilisable en skate (le combo continue).
- Modèles : `tools/blender/make_skate.py` ; modules du skatepark dans `make_monde.py`.

### Le monde à l'envers (`scripts/envers/`, `scripts/robots/`)

Une vraie ville réaliste, de nuit, bâtie sur une pente : on y circule librement. Tout y est dessiné autrement qu'en haut
(matériaux photo, reliefs, reflets mouillés, brume volumétrique) ; seul le héros garde son dessin.

- **Ascenseur** (`ascenseur.gd`) au bord de la place du marché : un ascenseur d'immeuble banal, exprès. `Envers.descendre()`
  joue le trajet : la pesanteur se retourne dans la cabine, la vue bascule, puis « en bas » est redevenu le bas.
- **La pesanteur** : le héros porte son repère, `Heros.grav` (colonne y = son « haut »). Elle ne tourne que pendant le trajet.
  Quand on ajoute du code au héros ou au skate : `grav * v` pour passer au monde, `grav.transposed() * v` pour en revenir.
- **La ville du dessous est un monde ouvert** : 2 km sur 1,9 km, 234 m de dénivelé, 1500 m sous le monde du dessus, dans la même scène.
  Sept quartiers posés de travers sur la pente et six biomes entre eux, reliés par quinze routes. Construite à la première descente puis
  gardée : `Envers.avancer(ms)` la bâtit par morceaux derrière l'écran noir (environ 9 s).
  - `plan.gd` (classe `Plan`, tout en statique) : le dessin. Relief (`alt`, un point tous les 5 m), biomes (`LIEUX` : niveau des robots, nom, couleurs,
    brume, météo ; 0 à 6 quartiers, 7 à 12 nature), quartiers (`VILLES` : place, angle, avenues, marches), `ROUTES`. Déplacer un quartier, une route ou
    un circuit se fait ici ou dans `RouteSkate.CIRCUITS`, tout le reste suit. `Plan.en(quartier, x, z, h)` passe du repère d'un quartier à celui de la ville.
    `tools/essais/plan.tscn` dessine la carte sans rien bâtir.
  - `secteur.gd` (`Secteur`) : un quartier dans son propre repère : avenues, rues, îlots, crasse. `nature.gd` (`Nature`) : terrain par plaques de 100 m,
    semis par biome (`SEMIS`), routes de campagne, clairières, monuments. `cite.gd` (`Cite`) : assemble tout, plus l'observatoire et l'horizon.
  - `Cite.sol(x, z)` donne le sol partout (chaussée, route ou terrain), `Cite.sol_net` le trottoir ou la terrasse, `Cite.zone(x, z)` le lieu.
  - Biomes : bois luisant (champignons géants), collines aux cerisiers, cimetière des machines, canyon de rouille, toundra bleue, champ de cristal.
    Modèles faits par `tools/cite/nature.py` (Blender), matières `terrain`, `roche`, `cristal`, `champi`, `brin` dans `shaders/cite/`.
  - **Carte** : la touche « carte » ouvre celle du dessous quand on y est ; une petite carte reste à l'écran (`HudMonde._radar`, `_carte_dessous`).
    Un lieu pas encore visité s'y appelle « ??? ».
- **La crasse** : la chaussée s'use toute seule (`rue.gdshader` : tronçons d'âges différents, rustines, tranchées, faïençage,
  nids-de-poule, taches). `Secteur._salir_avenue`, `_salir_traverse`, `_ruelle` et `_murs` posent bouches d'égout, vapeur, tags,
  affiches, déchets ; `_devanture` et `_gargote` les chevalets, bannières et terrasses des restaurants. `misere(p)` (shader)
  dit où la ville est pauvre (image tirée du plan). Tirages à part (`sale`) : on peut salir sans déplacer la ville.
- **Matières** (`matieres.gd`) : les modèles nomment leurs matières, `Matieres.habiller` les remplace (photo, vitre avec pièce
  derrière, façade de nuit, néon, écran). `cite_pluie` (paramètre global de shader) mouille le sol : 1 en bas, 0 en haut.
- **Circuits de skate** (`route_skate.gd`, géométrie dans `piste.gd`) : routes suspendues, chacune décrite dans `RouteSkate.CIRCUITS` (tracé, sauts,
  élans, barres, jetons, défis, adversaires). **La Vrille** : 2,2 km, de l'esplanade de l'ascenseur au Belvédère, entre les tours du Centre, dans le canyon,
  la tête en bas au-dessus des Ateliers, puis une boucle dans la toundra. **Le Tour des Toits** : circuit fermé de 921 m en trois tours, Centre et cerisiers.
  Le tracé est une suite de points (`points`, dans le repère d'un quartier ou de la ville) ; `Piste` arrondit, suit le relief et tranche les collines.
  Tomber de la route en pleine course ramène dessus. Tant que `en_route` est vrai, la route impose `heros.haut_vise` (on roule tête en
  bas), rattrape les chutes et tient le chrono. La planche suit la surface calculée de la piste, pas les triangles : c'est ce qui l'empêche de décoller.
- **Courses** : passer le portique lance le chrono, seul ; « agir » au départ lance une course contre trois adversaires (`rival.gd`), qui avancent le
  long de la piste au temps donné par `rivaux`. Un défi réussi donne une étoile, gardée dans la sauvegarde ; elles ne comptent pas encore dans la complétion.
  Contrôles : `lance.py rt` (un pilote automatique fait les deux circuits), `PART=geo` pour ce qui gêne le passage, et `sk1`. `profil.tscn` écrit pente et courbe, pour placer sauts et jetons.
- **Circulation** (`circulation.gd`) : bus, taxis, voitures, camions et motos volants. On peut se poser sur le toit des bus lents.
- **Descente** : franchir le départ lance un chrono jusqu'au belvédère (`descente_11`), 254 éclats cachés dans toute la carte (`eclats_cite_3`).
- **Robots** (`robots/robot.gd`, corps dans `automate.gd` : pattes à deux os, pieds plantés au sol, éclatement en débris) :
  guetteur (drone à visée laser), limier (chien qui bondit), milicien (bouclier de face, canon chargé), tisseuse (araignée
  électrique). Ajouter une espèce : `Robot.MODELES`, un comportement `_nom`, un groupe dans `Rondes.GROUPES`.
- **Patrouilles** (`robots/rondes.gd`) : des groupes en ville et dans chaque clairière de la nature, autour du héros, retour après 4 min, plafond lié au réglage « monstres ».
- **Boss** (`Boss.FICHES_BAS`) : KAITAÏ-09, démolisseur de 17 m, dans le chantier des ateliers (`boss_colosse.gd`) : après
  quelques attaques il surchauffe et encaisse 1,7 fois plus. TETSURYŪ, dragon d'acier, sur le belvédère (`boss_chaine.gd`,
  forme `dragon`) : rayon continu, missiles, charge. Marqués d'un crâne sur la carte ; retour après 10 min.
- **Monsieur Lune, le boss secret** (rien ne le signale : pas de crâne sur la carte, pas de quête) :
  - *Au ciel* (`envers/lune.gd`) : un croissant pâle, minuscule (3,5°), au bout de l'avenue. `Envers.progres()` suit la tournée
    (deux crans par service, le neuvième avec la lanterne) ; il s'éveille un peu, grossit un peu, un disque du cadran de l'observatoire s'allume.
  - *La lunette* (`Envers.regarder()`, `envers/lunette.gd`) : « agir » derrière la lunette de l'observatoire (`Cite.LUNE`, au bout d'une
    route, à l'ouest du Belvédère). On le voit de près, avec une phrase différente à chaque étape (`Lunette.TEXTES`). À neuf sur neuf, il nous emporte. Sans la lanterne, il ne se passe rien.
  - *La face cachée* (`envers/face_cachee.gd`) : son arène, à 6 km de la ville (`FaceCachee.CENTRE`). Cratère bordé de dents, pesanteur
    0,55 (`Heros.pesanteur`), sept dents de pierre pour se cacher, yeux enterrés, statues qui se tournent et avancent quand elles sont
    hors champ. `Danger.face` : le sol est celui du cratère. `noir` éteint tout, `rage` rougit tout.
  - *Le combat* (`robots/boss_lune.gd`, niveau 25) : rai brûlant, regard entier (se mettre à l'ombre d'une dent), larmes noires et flaques,
    mains qui sortent de terre (`robots/main_lune.gd`), morsure (coincé, il encaisse plus), marée et vagues, croissants ; enragé :
    yeux du sol qui crachent. Combat de patience (24/12/2026) : après deux ou trois gestes vient une `pose`, le menton au bord du
    cratère ; elle lui enlève au plus `PART_POSE` de sa vie. Le frapper entre deux ne fait que retarder la suivante.
  - *La lanterne* : éveillé, il a la peau dure (0,12). Après ses poses tombent des lumières (`_semer`) ; trois remplissent la lanterne ;
    levée (`bercer`), il s'assoupit 7,5 s (1,7 ; 2,6 s'il est coincé) et demande des nouvelles de ceux qu'il aidait. Il ne meurt pas : à 1 PV,
    il faut la lever une dernière fois. Puis l'adieu (`_adieu`).
  - Mort : on se réveille à l'observatoire. Victoire : le « pas de lune » (saut tenu, on flotte) et le parchemin « Clair de lune ». Il dort
    pour de bon au ciel (`Lune.apaise`) ; après 10 min, la lunette permet de le refaire (« il fait un cauchemar »).
- **La tournée de Monsieur Lune** (`monde/tournee.gd`, histoire dans [`HISTOIRE.md`](HISTOIRE.md)) : le moyen d'arriver jusqu'à lui. Une loge à la
  porte bleue près de la place, un carnet (`ui/carnet.gd`, aussi dans le journal), cinq services de nuit (`Tournee.SERVICES`). Il fait nuit
  pendant un service (`_faire_nuit`). Accompli, un service montre un souvenir (`souvenir.gd`, `veilleur.gd` : même modèle, visage par stades).
  - Niveau 1, raccompagner Tom : **rune Lune** (endort ; le coup qui réveille fait double ; `Cible.endormir`). Sorts : Croissant de lune, Berceuse, Marée haute.
  - Niveau 3, rallumer cinq réverbères (sort de feu, foudre, lumière ou lune) : **Nuit blanche** (`Combat._nuit_blanche` : esquive au dernier moment).
  - Niveau 6, porter une lettre avant la fin de la bougie : **Courrier de nuit** (`en_courrier` : sorts plus rapides et moins chers en vitesse).
  - Niveau 10, veiller Baptiste 45 s dans un rond : **Je reste là** (un coup mortel laisse debout, toutes les 2 min).
  - Niveau 14, reprendre la lanterne au chantier de KAITAÏ-09 : **la Veilleuse** (V : endort autour, rend 20 % de vie, 25 s).
  - Modèles : `veilleur`, `veilleuse`, `porte_bleue`, `reverbere` (`make_monde.py`). Captures : `captures/godot/tournee/`.
- `Danger.ville` : vrai en bas ; zones et projectiles se posent alors sur le sol de la ville.
- Musique : `assets/musique/envers.ogg` (ou mp3, wav).
- **Sources** : `tools/cite/*.py` (Blender : immeubles, bas_fonds, rue, mobilier, vehicules, robots, lune, face_cachee, observatoire ; planches :
  enseignes, panneaux, marquages),
  `tools/prep_cite.py` (matériaux ambientCG, CC0), `tools/blender/make_envers.py` (cabine et station).
  Lettrages : Zen Kaku Gothic New et Yuji Syuku (Google Fonts, licence OFL).

### Rangs, maîtrise et déblocage des sorts (`scripts/arene/maitrise.gd`)
- **Rang (1 à 10)** = complexité du sort (nombre de runes dans la Forge) : 1 Débutant, 2 Apprenti, 3 Initié, 4 Adepte,
  5 Expert, 6 Maître, 7 Grand maître, 8 Archimage, 9 Légende, 10 Dieu. Il fixe la puissance de départ et la répartie.
  Ce qu'on appelait « niveau » d'un sort est devenu son rang.
- **Maîtrise (niveau 1 à 10)** : chaque sort progresse **en s'en servant** (chaque lancer, chaque dégât infligé dans les
  4 s qui suivent, la durée de charge) ; lancer une fusion fait aussi progresser un peu les sorts de base de ses éléments.
  Chaque niveau renforce le sort en crescendo (puissance ×1 au niveau 1, ×1,5 au 4, ×2,2 au 7, ×2,9 au 10 ; zone, vitesse,
  durée en hausse ; incantation, surcharge et coût en mana en baisse). Paliers :
  - **maîtrise 3 : charge infinie** : maintenir le clic. Le sort grossit, accélère et gagne en puissance sans limite
    (chaque seconde rapporte un peu moins que la précédente, la mana s'écoule pendant la charge), il **change de couleur**
    (rouge, orange, jaune, blanc, bleu, violet, comme une étoile qui chauffe) et **prend de la masse** : il courbe l'espace
    autour de lui, et assez chargé il aspire ce qu'il frôle en vol ;
  - **maîtrise 5** : un projectile, rayon, frappe ou orbe de plus ;
  - **maîtrise 7** : éclats à l'impact ;
  - **maîtrise 10** : l'impact ouvre une petite singularité (deux secondes) qui aspire tout puis souffle.
- **Déblocage** : on commence avec les sorts de base (un élément seul, rang 1 : Boule de feu, Éclat de givre, Étincelle,
  Rafale, Caillou, Trait de lumière, Pulsion du vide, Missile arcanique, Saignée). Un sort de rang R demande, pour chacun de
  ses éléments, le sort de base de cet élément à la **maîtrise R − 1**. Exemple : Tornade de feu (rang 5) demande Boule de
  feu niv 4 et Rafale niv 4 ; Fusion nucléaire (rang 10, Dieu) demande Boule de feu et Trait de lumière niv 9.
- Interface : barre de sorts avec rang (R1…R10), maîtrise (m1…m10), barre d'expérience et cadenas ; fiche du sort et
  Forge avec les paliers, ce qu'il manque pour débloquer, rang de chaque recette ; anneaux de charge autour du viseur.
  La progression est sauvegardée (`user://maitrise.json`). **N** : tout débloquer pour essayer.

### Rendu dessin animé et animations
Captures : `docs/captures/godot/maitrise/` (rendu toon, planche d'animations, charge, déblocage, Forge).
- **Shader toon** (`shaders/toon.gdshader`) sur les personnages et monstres low poly et sur les bras en première
  personne : deux aplats de lumière bien tranchés, ombres colorées (teinte complémentaire), reflet de bord côté
  éclairé, petit reflet brillant net, et texture peinte simulée (coups de pinceau, taches, dessus plus clair,
  dessous plus chaud). **Contour noir** (`shaders/contour.gdshader`, coque inversée regonflée depuis le centre de la
  pièce pour ne pas se fendre aux arêtes, plus épais de loin). Conversion automatique : `Toon.appliquer(noeud)`.
- **Animations fluides façon dessin animé** (`pantin.gd`) : plus d'image par image ; chaque pièce suit sa pose par un
  ressort un peu mou qui dépasse et revient ; têtes, ailes, queues et écharpes plus molles (elles traînent derrière le
  mouvement) ; **écrasement-étirement** de tout le corps à volume constant (atterrissage, coup reçu, frappe) ;
  inclinaison selon la vitesse.
- **Monstres** : **anticipation** avant chaque coup (le gobelin lève son gourdin très haut derrière la tête en se
  tassant, le golem lève les deux poings, l'œil recule ailes repliées), puis frappe étirée avec dépassement ; démarche
  sautillante écrasée à chaque pas ; le champignon s'écrase avant le bond, s'étire en montant, son chapeau traîne ;
  touchés, ils s'écrasent, partent en arrière et la tête suit avec retard ; respiration au repos.

### Première personne, déplacements rapides, bestiaire low poly
- **Le jeu se joue en première personne uniquement** (la vue 2.5D et la vue épaule ont été retirées). On voit les deux bras
  du mage low poly : le bâton dans la main droite, la main gauche qui lance les sorts. Le corps n'est visible que par son ombre.
- **Animations de la vue** (`scripts/arene/vue_fps.gd`, tout par code) : balancement selon la vitesse, retard des bras sur la
  souris, bras qui remontent au saut et se tassent à l'atterrissage, vue qui descend et se couche dans la glissade ;
  incantation : la main gauche monte, paume en avant, un petit astre de gravité y grossit et l'espace se courbe autour,
  elle tremble selon le niveau ; au lâcher la main part en avant et le bâton recule ; coup de bâton en balayage.
  Champ de vision qui s'élargit avec la vitesse, lignes de vitesse au bord de l'écran au-delà de 9 m/s.
- **Déplacements plus rapides** : course de base 4,2 m/s, sprint 7,2, gravité 19 (sauts nerveux) ; **Espace maintenu**
  enchaîne les sauts et chaque saut pris à l'atterrissage donne de l'**élan** (jusqu'à +7 m/s) ; **double saut** ;
  **Ctrl : glissade** (coup d'accélération, garde l'élan, on peut sauter en sortie de glissade) ; l'élan se perd si on
  reste au sol. Mesuré : 6,8 m/s après 2 s de sauts enchaînés, 9 m/s en glissade.
- **Sorts plus rapides** : incantations 2,5 fois plus courtes, on incante en courant, projectiles 1,5 fois plus rapides.
  Les sorts restent lancés à la main, avec leur répartie.
- **Bestiaire low poly** (`tools/blender/make_lowpoly.py`, designs originaux, 140 à 510 faces) : héros mage, gobelin,
  champignon bondissant, œil volant, petit golem de cristal, gemme. Exportés en pièces détachées (corps, tête, bras,
  pieds, ailes, queue, bâton) avec leur pivot sur l'articulation ; `pantin.gd` les anime par code, **image par image
  (12 par seconde)** pour un rendu saccadé façon stop-motion, lisible quand il y a du monde.
- **Monstres** (`monstre.gd`) : gobelin qui se dandine et abat son gourdin, champignon qui avance par bonds (se tasse,
  s'étire en l'air), œil qui plane en battant des ailes, golem lourd qui frappe des deux poings ; ils clignotent quand
  ils sont touchés, reculent, et éclatent en morceaux qui rebondissent. Ils subissent tous les sorts (gravité comprise).
- **H : vagues de monstres** (facultatif, `horde.gd`) : ils arrivent par paquets, de plus en plus nombreux ; gemmes
  d'expérience aimantées vers le joueur.

### Forge de sorts (et ancienne vue 2.5D)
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
- **Dosage** : l'intensité suit la puissance du sort (rien sous un certain seuil, d'abord le sol, puis la vision, puis dôme et couleurs pour les plus forts), la déformation de l'image s'arrête au bout de 0,12 s (`DUREE_MAX`, demande du créateur ; la brume de chaleur au-dessus des flammes reste), 6 ondes au plus à la fois. Pendant le hitstop, les ondes se figent avec l'image.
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
| `scripts/arene/specialites.gd`, `fiche.gd` | 15 spécialités : vie et mana par niveau, coût des sorts, affinités ; fiche personnage (touche C) |
| `scripts/arene/vue_fps.gd`, `pantin.gd`, `monstre.gd`, `horde.gd` | Vue première personne animée ; pantins low poly ; monstres ; vagues |
| `scripts/arene/hud.gd` | Barre des 6 sorts (runes de chaque sort), fiche du sort avec sa répartie, vie, surcharge, viseur |
| `shaders/` | `distorsion_ecran`, `refraction`, `faille`, `runes_cercle`, `couronne`, `tornade`, `bouclier`, `rayon`, `lame`, `etoile`, `impact`, `trou_noir`, `disque`, `champignon` |

Commandes : souris pour regarder, ZQSD/WASD, Maj sprint, Espace (maintenu : sauts enchaînés, en l'air : double saut), Ctrl glissade, A (Q en AZERTY) esquive, **clic gauche sort**, clic droit coup de bâton, 1 à 6 choisir, Tab Forge, F distorsion, C fiche personnage, M mana illimitée, N tout débloquer (essai), B objet en main, H vagues de monstres. **Clic gauche maintenu** : charger le sort (maîtrise 3+).

Captures automatiques : `godot --path godot --fixed-fps 30 res://scenes/arene.tscn -- --captures=/dossier [--distorsion=0|1|1.6] [--scenario=maitrise,cartoon,fps,chocs,vue,forge,boule,tornade,faille,tempete,lames,orbes,singularite,eclipse,soleil,jugement,pics,bouclier,trou_noir]`.

Captures (rendu logiciel, sans carte graphique) : [`docs/captures/godot/2d5/`](captures/godot/2d5/) pour la vue 2.5D et la Forge, [`docs/captures/godot/distorsion/`](captures/godot/distorsion/) pour les distorsions (à gauche sans, à droite avec), [`docs/captures/godot/`](captures/godot/) pour la première version.

À faire ensuite : enchantement des armes avec une rune, sons d'impact, ennemis qui lancent eux aussi des sorts.

## Arbres feuillus

Générés avec Cosmo Tree Gen (CosmonautFrog, licence MIT, `addons/cosmo_tree_gen`), à partir de nos propres espèces :
`tools/arbres/especes.gd` (quatorze espèces : formes, couleurs), `tools/arbres/cuire.gd` (fabrique les maillages, moins de deux
secondes), `aiguilles.py` et `bouquets.py` (images dessinées pour le sapin et pour les arbres simplifiés).

- Trois maillages par espèce dans `assets/monde/arbres` : complet (3 600 triangles au plus, 7 300 pour le chêne géant), `_moyen` (~420),
  `_loin` (~60, sans ombre). Les cartes agrandies des versions simplifiées restent dans la silhouette de l'arbre complet.
- `scripts/monde/arbres.gd` : le modèle complet n'est posé qu'autour du héros (réglage `arbres_complets`, 0 à 70 m) ; les lots
  simplifiés de `monde.gd` s'effacent dans ce cercle (`shaders/arbres.gdshaderinc`, paramètres globaux `arbres_centre` et `arbres_rayon`).
- `shaders/feuillage.gdshader` et `shaders/ecorce.gdshader` : deux aplats de lumière, teinte par arbre, vent.

Après une modification des espèces : `godot --headless --path . -s tools/arbres/cuire.gd`.

## Herbe et fleurs

`scripts/monde/herbe.gd` pose par tuiles des touffes de trois cartes croisées (`shaders/herbe_touffes.gdshader`). D'après
SimpleGrassTextured (IcterusGames, licence MIT) : l'outil d'origine sert à peindre l'herbe à la main dans l'éditeur ; ici le monde
est généré, on garde donc sa texture de touffe (CC0, FabinhoSC), son image de vent et l'idée de l'herbe interactive.

- `assets/monde/herbe/touffes.png` : quatre cases (touffe, touffe basse, fleurs, épis), fabriquée par `tools/arbres/touffes.py`.
  L'herbe est grise et teintée selon le biome, les fleurs gardent leurs couleurs et poussent par parterres (`FLEURS`, `_bouquet`).
- Rafales lues dans l'image de vent, qui glisse sur le monde.
- `presser()` couche l'herbe sous le héros, derrière lui (elle se relève en deux secondes) et sous les monstres et animaux proches.

## Mouvements capturés

Les héros se déplacent avec de vrais mouvements d'acteurs (Universal Animation Library, Quaternius, CC0, déjà présents dans
`assets/chars/male.gltf`). `tools/mouvements/cuire.gd` les transpose sur le squelette à quinze os des héros et écrit
`assets/heros/mouvements.res` (43 mouvements, 0,4 Mo) : `godot --headless --path . -s tools/mouvements/cuire.gd`.

- `scripts/monde/mouvements.gd` (`Mouvements`) : pose à un instant donné, mélange de deux poses.
- `heros.gd`, `_pose_capturee` : repos, marche → trot → course selon la vitesse (même foulée), saut, chute, atterrissage, nage.
- **Combat** : les coups d'arme sont capturés aussi. `COUPS_ARME` et `COUPS_POINGS` donnent, pour chaque coup de l'enchaînement, le mouvement et les
  instants à suivre (le coup porte à 40 % de sa durée, comme les dégâts de `combat.gd`) ; le troisième se donne en tournant sur soi-même.
  `_couche` pose le buste et les bras par-dessus la course : les jambes ne s'arrêtent pas. `touche()` fait encaisser le corps, `GARDES` le tient en garde
  quatre secondes après un coup, l'élan au sol est une roulade, `tomber()` couche le héros vaincu avant le retour au refuge.
  Contrôles et film : `lance.py coups` ; `mouv.tscn` avec `SEQ=Sword_Attack,Roll` montre dix instants d'un mouvement.
- Les gestes de sorts, le skate, le grappin et les figures restent posés à la main par `_p` et prennent le dessus **os par os** : on peut
  lancer un sort sans casser la foulée. Un nouvel état s'ajoute dans `_pose_capturee`.

## Circulation de la ville du dessous
- Après la construction, `Circulation` balaie chaque voie au gabarit d'un autobus et calcule un détour en hauteur au-dessus
  de ce qui la coupe (passerelles, collines, circuits). Aucun véhicule ne traverse un bâtiment. 162 voies, 92 km : avenues et rues de chaque quartier,
  routes de campagne, trois grandes boucles rapides ; 869 véhicules et 13 autobus où l'on peut se poser. Loin du joueur, un véhicule ne bouge qu'une image sur huit.
- Une seule allure par voie, voies croisées étagées. Contrôles : `lance.py voies`. Photos de tous les lieux : `lance.py --image vues VUES=tout` (`PERF=1` : images par seconde).
- Le balancement suit le temps du jeu, pas l'horloge de la machine : c'était la cause du tremblement dans le film.

## Coups annoncés et parade (`scripts/arene/alerte.gd`, `scripts/monde/combat.gd`)
- Toute attaque de monstre ou de robot est annoncée (`Alerte.prevenir`, ou une zone de `danger.gd`). `alerte_sol.gdshader` peint la zone sur le terrain :
  trait fin = limite du coup, **bordure rouge épaisse qui grandit du centre vers cette limite** ; quand elles se rejoignent, le coup part. Juste
  avant (`Alerte.SIGNAL`, réglé sur la fenêtre de parade par `Difficulte.regler_alertes`), tout devient doré : c'est le moment de parer. `alerte_ecran.gdshader` borde l'écran de rouge du côté d'où vient le coup.
- Une nouvelle attaque : la prévenir au début de l'élan (0,7 s au moins, `Monstre.ELAN_MIN`), et l'objet doit être dans le groupe « menace » avec `presse(h)` et `origine()`.
- **Parer : R, ou LB à la manette.** Tenu : garde (30 % des dégâts, on marche lentement). Appuyé juste avant le coup : parade nette, aucun dégât,
  l'attaquant chancelle (`etre_pare`), +12 % de mana, un projectile repart chez celui qui l'a tiré, un nuage de spores est dispersé. 0,8 s entre deux parades.
- **Fenêtre de parade** (`Combat.fenetre_parade`, élargie le 25/12/2026 à sa demande) : 0,62 s en Paisible, 0,5 en Normale, 0,42 en Corsée, 0,34 en Cauchemar, 0,36 entre joueurs, plus 0,11 s de rattrapage après le coup. Marteler la touche la réduit beaucoup.
- On peut parer **en chargeant ou en frappant** : réussie, on garde sa charge ; ratée, ou un coup reçu, on la perd.
- À la manette, « sort précédent » est passé sur la croix droite ; la fiche s'ouvre par le menu pause.
- En ligne, la pose de garde n'est pas encore envoyée aux amis.

## Sorts qui suivent leur cible (`sorts.gd`, `magie.gd`)
- `magie.viser()` choisit la cible au lancer ; les projectiles s'infléchissent vers elle, et un sort de zone s'accroche à elle par `Ancre` et avance avec elle.
- **Sur le dos d'un dragon**, tout bouge : `Magie.emporter(mouvement)` déplace les sorts en cours avec l'anneau du dragon le plus proche. Un sort qui retient un point plus tard doit garder `var x := marque(point)` puis lire `depuis(x, point)`, jamais le point lui-même. Contrôle : `lance.py verrous` (chaque recette doit toucher les deux verrous).

## Objets devant le héros (`shaders/devant.gdshaderinc`, `Heros._degager`)
- Ce qui se trouve entre la caméra et le héros devient une trame de points. Tout nouveau shader de décor doit inclure le fichier et appeler `DEVANT` dans `fragment()`.
  Ni les ombres, ni les portraits, ni les créatures ne sont concernés, et le sol devant les pieds reste plein.
- La caméra ne reste derrière un objet que s'il fait moins de 2,2 m d'épaisseur, à ciel ouvert, et n'est pas un relief (méta `relief`). Sinon elle se rapproche.
- Le décalage à l'épaule est raccourci près d'un mur (`_ecart_libre`) : avant, la caméra entrait dans les maisons.

## Obstacles de la ville du dessous (`matieres.gd`, `secteur.gd`, `nature.gd`)
- Pour les modèles de `Matieres.EXACTS`, l'obstacle est la forme visible elle-même (sans les matières molles, `MOUS`). Petits objets : `TOUJOURS_DURS` et `PETITS_DURS`.
- Restent volontairement traversables : banderoles, plantes, vapeur, autocollants, petits cônes.
- La ville se construit à la première descente, derrière un écran avec barre d'avancement (`Envers.batir`).

## Talents, difficulté et élites (`scripts/monde/talents.gd`, `difficulte.gd`, `elite.gd`)
- Chaque classe a **un talent à elle**, et le héros a ceux de ses deux classes : T et G, ou LB maintenu + RB / Y. Recharge de 14 à 24 s. Paliers de niveau dans la classe : 5 (recharge plus courte), 10 (moitié plus fort), 15 (deux charges). Les listes (nom, phrase, recharge) sont dans `Talents.LISTE`, les passifs dans `Specialites.LISTE`.
- Quatre difficultés : Paisible, Normale, Corsée, Cauchemar, à changer quand on veut (pause, réglages), même devant ou pendant un boss (`Difficulte.changer`). L'expérience suit : × 0,7, 1,4, 1,9, 2,6. Un ennemi déjà blessé ne rapporte jamais plus si l'on monte la difficulté en cours de route. Elles changent la vie, les dégâts, le rythme des attaques, la taille des groupes et la chance de croiser une élite.
- Sept sortes d'élites, à partir du niveau 3. La blindée ne craint presque rien tant qu'on n'a pas paré deux de ses coups.
- **Lassitude** : répéter le même grand sort le rend jusqu'à 45 % moins puissant ; il se repose tout seul.
- Après une parade nette, la fenêtre de parade reste ouverte une demi-seconde (`PARADE_SUITE`) : une rafale se pare en entier.
- Mesurer l'équilibre : le banc `duel` fait jouer chaque classe par le même pilote automatique (`CLASSES`, `AVEC`, `NIV`, `GRANDS=1` pour de vrais sorts, `TIR=1` pour ne jouer qu'à distance). Ses chiffres varient beaucoup d'un essai à l'autre : ne corriger qu'un écart net, vu plusieurs fois.

## Habitants, conversations et missions (`habitant.gd`, `habitants.gd`, `paroles.gd`, `missions.gd`, `ui/dialogue.gd`)
- **Tout le texte est dans `paroles.gd`** : `GENS` (qui, voix, couleur, bavardages), `MISSIONS`, `REVES`, `CONTRATS`, `PASSANTS`. Ajouter une mission = ajouter une ligne ; `genre` choisit la règle : tuer, parer, talent, ramasser, aller, livrer, tournee, betes, chasse, vagues, escorte.
- En haut, neuf habitants (modèles de `tools/blender/make_habitants.py`, sur le squelette des héros) et huit passants. Leur poste est cherché six images après la construction, là où rien ne gêne. En bas, douze passants éveillés, reconnaissables à leur lanterne. Aucune patrouille de robots à moins de 32 m d'eux.
- Un losange au-dessus de la tête : une mission à prendre, un travail à rendre, ou un rêve à rendre. Une seule mission à la fois. Berthe propose des contrats sans fin quand elle n'a plus de mission.
- **Renommée** (`Missions.RANGS`) : elle monte avec les missions et donne des bonus permanents. **Rêves** : chaque grand boss vaincu a volé le rêve de quelqu'un en bas ; le lui rendre donne 3 % de vie. Les habitants ne parlent jamais du boss secret.
- Journal : TAB (ou LB / RB) passe des quêtes aux missions et à la renommée.
- La partie est en pause pendant qu'on parle (sauf en ligne). Un invité en ligne ne se voit pas proposer de mission.
- Contrôles : `gens_haut`, `gens_chaque` (chaque genre de mission jusqu'au bout), `gens_bas`. Captures : `--image gens PARTIE=images QUI=maud,pip` ou `PARTIE=scenes`.

## Obstacles du monde du dessus (`monde.gd`)
- Rochers, souches, troncs couchés et cristaux ont l'enveloppe exacte de leur modèle (`EXACTS`) ; les arbres, une capsule de la taille du tronc (`SOLIDES`).
- Bancs : `murs` (ce qu'on voit contre ce qui bloque, par rayons), `bute` (le héros marche contre chaque genre d'objet), `balade` (vues à hauteur d'homme, au hasard ou aux points donnés par `LIEUX`).

**Réglages de fin de nuit (24/12/2026)** : le magicien est la classe des sorts à distance. Ses petits sorts sont doublés au rang 1 et l'avantage redescend à ×1,3 au rang 5 (`combat.gd`) ; sa Concentration repousse aussi les ennemis proches. Le dôme du médecin soigne davantage et revient plus vite. `tools/essais/duel.gd` compare les classes : à relancer en mêlée, avec `TIR=1`, puis avec `GRANDS=1 TIR=1`, car le classement change du tout au tout selon les sorts. Une gelée de mission qui se divise ajoute ses moitiés à la troupe (`missions.gd`, `renfort`).

## Armes et atelier (`scripts/arene/armes.gd`, `atelier.gd`, `scripts/monde/modele_arme.gd`, `maniement.gd`)
- `Armes.FAMILLES` (une par classe, cinq formes), `COEURS`, `ARTS` (techniques), `PIECES` ; `Armes.compiler(famille, grille, maîtrise, savant)` rend la fiche. Un cœur marqué `secret` n'apparaît à l'atelier que chez celui qui l'a gagné (`Atelier._connu`).
- `Combat.avec_magie()` : vrai si le magicien est dans le duo. Sinon les emplacements 1 à 6 sont des armes. Recharges : `Combat.attente(nom)`.

## Histoire principale (`scripts/monde/trame.gd`, `fil_or.gd`, `scripts/ui/ecran_fin.gd`)
- `Trame.CHAPITRES` : une ligne par chapitre ; `genre` décide de la règle (parler, boss, descendre, lit, reveil, fin). Tout le texte est là. L'état tient en `{n, fin, cadran}` dans la sauvegarde du héros.
- Tant qu'on n'est pas de taille contre le boss du chapitre (`Trame.manque`), la consigne dit ce qu'il faut et le fil mène à quelqu'un qui a du travail (`_chercher_aide`) ; il se tait pendant une mission.
- `Trame.scene(titre, base, plans, phrases)` : une petite scène à la caméra, qu'on peut passer.
- `FilOr` : le ruban d'or. Il suit les chemins, passe par les portes, contourne murs et troncs, et ne se montre que près du héros. Réglage pour l'éteindre dans les options.
- `Cadran` : la deuxième quête secrète. Il choisit ses quatre lieux dans chaque monde, toujours là où l'on va à pied (`_a_pied`). **Rien ne doit en parler** : ni carte, ni journal, ni menu, ni mode développeur, ni habitant.

## Boss de duel (`scripts/arene/boss_duel.gd`, `coups.gd`, `acteur.gd`, `scripts/monde/arene_privee.gd`)
- `Arene.entrer(monde, id)` emmène dans une arène à part, avec son ciel, et ramène au même endroit. On perd : on recommence tout de suite. `ArenaReveil`, `ArenaSoleil`, `ArenaCiel` (Kokuryū), `ArenaTour` (Tetsuryū), `ArenaTheme` (tous les autres).
- `BossDuel` : un corps de héros (`Acteur`) qui joue des actions `_a_<nom>`. `_choix(distance)` rend un enchaînement, `lancer(nom)` en joue une. `garde_max` parades nettes appellent `briser()`.
- `Coups` : les zones annoncées et parables. `Couloir`, `Cercle` (avec trou), `Onde` (se saute), `Balai` (bras qui tournent), `Roule`, `Fournaise` (tout brûle sauf l'ombre des abris).
- **Boss finaux** (`BossDuel`) : `debit()` borne ce qu'on peut leur enlever par seconde (`_part_qui_passe`), `_frapper_fort` mesure leurs coups à la vie du héros, `retour()` dit ce que leur coûte un coup esquivé de justesse (`esquivee`, `se_blesser`), `_appui` les fait marcher au-dessus du vide.
- `BossSoleil` : cinq parties (`PHASES`), soins à chaque coup porté (`SOIN`), parades, esquives, renvois plus forts que l'aller, doubles, contre-jour, soleils noirs. On reprend au début de la partie atteinte, sauf en Cauchemar. `ArenaSoleil` a quinze tableaux ; l'Avenue et la Tour défilent (`_defiler`, `derive()` : boss, alertes et tirs suivent le sol) ; un mur de lumière rattrape les retardataires.
- `BossReveil` : phase 1, le balancier ; phase 2, la Nuit blanche en deux parties (`nuit` de 1 à `NUITS`, `SUITES`, `TEMPOS`). `ArenaReveil.tableau(n)` dit quel cadran il reste (`_forme`), `fendre` fait tomber ce qu'une attaque a touché, `abri` choisit le rond sûr de minuit, `paupieres` ferme l'écran un quart de seconde.
- `BossNuit` (hérite de `BossReveil`) : la vraie Nuit blanche, six parties (`MONDES`, `COUPS`, `ALLURES`). `_le_monde_aussi` fait attaquer le décor dès la troisième. `degager(n, pres)` cache ce qui passe entre la caméra et le héros.
- `ArenaNuit` : `_montrer(n)` construit un monde, `aller(n)` y passe par une déchirure (`Dechirure` : l'écran photographié puis déchiré). `MondeNuit` fabrique les six mondes ; `monde_style.gdshader` leur donne leur dessin en gardant le rouge et l'or des alertes lisibles.
- Passage : `ArenaSoleil._finir` → `Illusion.jouer` (la fausse victoire) → `ArenaNuit` → `Matin.lever`, qui pose `Trame.jour` et sauvegarde.
- Pour l'essayer sans battre Monsieur Soleil : lancer avec `-- --dev --essai=fete` (ou `--essai=jour` pour la ville au matin). Rien n'est sauvegardé, et rien ne le signale dans le jeu.
- **Le jour en bas** : `Envers.jour` et `eclairer_jour(k)` changent ciel, brume, lampes et pluie. `chez_soi()` dit si l'on vit en bas (jamais en ligne : les ascenseurs y restent normaux). `Trame._batir_maison`, `_dormir`, `au_lit`, `commencer_en_bas`. Mots du premier matin : `Paroles.MATIN`.
- Un morceau de sol absent n'arrête plus rien (`Morceaux._placer`), et on ne repêche jamais le héros sur un morceau qui remonte encore.
- Contrôles : `reveil nuit_a nuit_b soleil soleil_b avenue grimpe cadran trame_haut trame_bas ult_a ult_b ult_c ult_d ult_e jour`. Images par seconde dans chaque monde : `PART=ult_ips` avec `--image`, à lancer seul. Images : scène `arenes` (`PART=soleil_vues`, `soleil_vues2`, `reveil_vues`, `nuit_vues`, `cadran_vues`). Film : scène `filmduel` (`PART=fil|armes|reveil|soleil`). Mesurer la difficulté : scène `arenes`, `PART=mesure BOSS=soleil CLASSE=samourai AVEC=combattant NIV=26 PARE=50 HEURE=0 SECS=50` (un pilote qui frappe et pare une fois sur deux, sans jamais esquiver).

**Skate (24/12/2026)** : `Piste.proche` affine la position sur l'axe lissé. Avant, à moins de 10 m/s à l'extérieur d'un virage serré, la planche restait collée sur place.

## Arènes de rêve et dragons géants (`arena_reve.gd`, `arena_theme.gd`, `arena_dragon.gd`, `boss_geant.gd`)
- **Du monde à l'arène** : `Repaires.appeler` et `Rondes.appeler` donnent au boss un `porte` (`Arene.seuil`) quand on joue seul. Il prévient de loin ; tout près, l'écran propose de l'affronter (`invite_seuil`, `agir_seuil`, bouton d'action). **Rien ne commence sans cet accord**, même en le frappant. `Arene.manque` dit ce qui manque encore (niveau de sa fiche, missions rendues dans `Arene.MISSIONS`) : tant qu'il manque quelque chose, c'est non. Un boss déjà battu et le mode développeur ne demandent rien. À plusieurs, il se réveille au premier coup reçu, sans condition. À plusieurs, ou si `Arene.actives` est faux (les anciens bancs d'essai), le boss se bat sur place, à son ancienne taille.
- **Un terrain qui change ne tord jamais l'écran** (demande du créateur). Chez les boss ordinaires, le nouveau décor sort de la brume un élément après l'autre (`ArenaTheme._groupes`), le sol change morceau par morceau (`Morceaux.changer(…, un_par_un)`), le ciel fond en 7 s (`ArenaReve._fondu`). `EffetReve.bascule`, une simple ondulation, est réservée à Monsieur Soleil, Monsieur Lune et la Nuit blanche : ni bandes, ni négatif, ni miroir.
- `Relief` (`scripts/arene/relief.gd`) : la carte des toits autour de l'arène, sondée à l'entrée. Les dragons volent au-dessus et contournent la Tour Zéro ; leur corps n'est solide que lorsqu'on peut y monter (`BossGeant._offert`), sinon il ne pousse plus le héros. Contrôles : `ryu_murs`, `tetsu_murs`, `ryu_plonge`, `tetsu_plonge`.
- `ArenaReve` : base commune. `tableaux` décrit le ciel, la lumière, l'agitation et la pesanteur à chaque tiers de vie ; `_forme` dit où va chaque morceau de sol ; `effondrer_sous` le fait tomber. Tomber coûte la moitié de la vie (`Arene.CHUTE`, sans jamais tuer) et ramène au bord.
- `ArenaTheme.THEMES` : une fiche par boss (sol, décor, ciels, phrases, ce que fait le bord). **Le milieu ne bouge jamais**, car lui seul porte le boss.
- `BossGeant` : 30 anneaux de 42 m, 34 m de rayon, qui suivent un chemin. Ses collisions sont des corps fixes déplacés à chaque pas ; le héros posé dessus est transporté par le même déplacement (`_transporter`), zones et projectiles du dos compris. `_sentir` draine la vie, `EcailleGeant` sont les points à casser. Actions du quai `_a_*`, attaques sur le dos `_attaquer_le_dos`.
- Quand il passe dans une faille, son corps est coupé en deux lignes (`_c` et `_q`, `_coupe`) : toujours passer par `_ligne(u)`. Tetsuryū attend que tout son corps soit loin (`_degage`) avant de venir se poser, et tant qu'on est sur son dos (`porte_h`) le héros ne heurte plus la ville. On n'embarque que debout sur lui (`_pieds_dessus`) et hors de ses attaques : sinon sa tête emportait le héros en passant. `Tir._au_sol` ignore le corps du dragon.
- **Le duel pour les armes de mêlée** (demande du créateur) : `_a_plonge` jette le dragon sur le héros, zone annoncée et parable ; son museau reste planté devant lui 4,6 s (6,6 s s'il a été paré). `MuseauGeant` est la cible à frapper, `_ancre` et `_tenue` tiennent la tête exactement là. Ses écailles plantées se renvoient d'un coup de lame, de masse ou de poing (groupe `ecailles_plantees`, `renvoyer_ecaille`). Face à un géant hors d'atteinte, les lames d'air s'infléchissent vers lui (`Croissant.proie`), les techniques de mêlée partent aussi en l'air (`Maniement.AU_LOIN`), et la tourelle comme les Mille entailles l'atteignent.
- Comparer les classes contre un dragon : `ARENES=1 PART=classes BOSS=ryu|dragon QUI=samourai,ingenieur NIV=10 SECS=24`.
- `EcranClair.poser(objet, rayon, héros)` rend presque transparent un objet d'attaque (écaille plantée, faille) tant qu'il cache le héros.
- `Entree.jouer(...)` : la petite scène puis le nom en grand. Vue une fois en entier, ensuite seulement le dernier plan (`trame.vus`).
- `Eveil` : le premier matin, au tout début d'une nouvelle partie (`Partie.nouvelle`). Jamais à plusieurs ni en mode développeur.
- Contrôles : `soleil_b ryu_ile ryu_dos tetsu_toit tetsu_dos theme_a … theme_g seuil_haut seuil_bas eveil`. Images : `PART=theme_vues BOSS=…`, `geant_vues`, `tableaux`, `entree`, `eveil_vues`.

## Galerie des boss (`scripts/monde/galerie.gd`, `scripts/ui/ecran_galerie.gd`, `scripts/reseau/salle.gd`)
Accueil > GALERIE DES BOSS, ou F2 et la pause une fois dedans. On choisit le boss, son niveau, la partie où il commence et la difficulté. Toutes les classes, tous les sorts et toutes les armes sont ouverts ; page « Mon niveau » : le niveau de chaque classe, la maîtrise de chaque sort et de chaque arme (au plus haut au départ, `Maitrise.defaut`, `Maitrise.fixe`).
- `Partie.galerie` est vrai ; `Partie.libre()` = galerie ou mode développeur (rien n'est verrouillé). La sauvegarde n'est jamais écrite : seuls l'équipement et ces niveaux sont retenus, dans `user://galerie.json`.
- `Arene._phase()` dit à quelle partie en est le combat, `_reprendre(n)` l'y remet : à redéfinir pour un nouveau boss à parties. `Galerie.LISTE` et `PARTIES` : la liste et ses parties. Portraits : `assets/galerie/<id>.jpg`, refaits par `lance.py --image galerie PART=portraits QUI=…`.
- **Tous les boss y sont dès le début, secrets compris** (demande du créateur, 26/12/2026). C'est la seule exception : ailleurs, les secrets restent secrets.
- **À plusieurs** : l'hôte lance, chacun bâtit la même arène ; zone `Reseau.SALLE`, toujours dirigée par l'hôte. Le combat part quand tout le monde est là (40 s au plus) et que quelqu'un sort du cercle. Tombé, on se relève à l'entrée après 9 s ; tous à terre, on reprend au début de la partie atteinte. Vie du boss : + 60 % par joueur en plus.
- Un boss de duel tire son hasard de `_sort`, semé par le directeur dans `lancer` : dans une action `_a_*`, **toujours `_sort.randf()`, jamais `randf()`**, sinon les deux écrans ne montrent plus la même attaque. Ce que fait un joueur à un boss qu'il ne dirige pas passe par `Reseau.demander` (`DEMANDES`).
- À plusieurs, les deux dragons se battent comme dans le monde, sans qu'on monte dessus. Monsieur Lune reste un combat seul.
- Contrôles : `gal` (seul), `salle` (deux jeux sur 127.0.0.1). Images : `PART=vues`.

## Bruitages, premières minutes, gestes, série, surprises (26/12/2026)
- **Bruitages** : `python godot/tools/bruits/fabrique.py` calcule tous les sons (aucun enregistrement, libres de droits) dans `assets/audio/bruits/`, calés sur la force des anciens. `Bruits.jouer` tire une variante au hasard. Nouveau son : une ligne dans `sons()`, une dans `Bruits.VOLUME`.
- **Premières minutes** (`scripts/monde/premiers_pas.gd`) : lancées par `Eveil` dans une nouvelle partie, seul. Marcher, frapper, parer deux fois (le temps ralentit la première fois), talent, Bram le Racketteur. On ne peut pas y mourir ; s'éloigner de 70 m la passe.
- **Gestes** (`scripts/monde/gestes.gd`) : une condition par classe qui multiplie les dégâts, dans `Talents.amplifie`. Texte dans `Gestes.LISTE`, montré sur la fiche et à l'accueil.
- **Série et défi du jour** (`scripts/monde/serie.gd`, galerie, seul) : bonus dans `Serie.BONUS`, règles du jour dans `Serie.REGLES`. Les combats secrets et le Réveil n'y sont pas. Records dans `Partie.reglages`.
- **Surprises** (`scripts/monde/surprises.gd`, monde du dessus, seul) : 16 coffres (+1 % de vie maximum chacun, sauvegardés dans `coffres`) et deux arches placés par la graine ; colporteur, bête immense, étoile toutes les 3 à 5 minutes hors de la ville.
- **Boss faits par code** : `boss_titan.gd` (Basalte) et `boss_meduse.gd` (la Dérivante) redéfinissent `_modeler()` et `animer()`. Le premier enfant du pantin porte tout le corps (`Pantin.racine`). Pas essayés à plusieurs : cachés de la galerie en ligne (`Galerie.SEUL`).
- Contrôles : `fun_pas`, `fun_gestes`, `fun_serie`, `fun_monde`, `fun_boss`, `gal_f`.

## Défi, formes, reliques, niveaux secrets (26/12/2026)
- **Aucun niveau n'est exigé** pour un boss. `Arene.agir_seuil`, les arches et le Réveil ouvrent `monde.defi` (`scripts/ui/ecran_defi.gd`) : forme, difficulté, relique, niveau conseillé (`Arene.conseil`). La difficulté choisie ne vaut que pour ce combat ; `Arene` rend celle du joueur en sortant.
- **Formes** (`scripts/monde/formes.gd`) : un boss battu revient plus gros, avec une attaque de plus. Cinq pour Basalte ; la dernière, Orogène, est un nouveau boss. Cinq pour Grosh (`scripts/arene/boss_gobelin.gd`) : cuirassé (`pillage`, une spirale), avec sa bande (`cavalcade`, des couloirs), doré (`croix`), puis Le Tas (`partage`, un damier), conduit par un petit gobelin à la couronne de carton. Ses pièces ajoutées sont soudées par matière (`_mettre`, `_objet`, `_souder`). Un boss de l'histoire battu laisse une arche chez lui (`Surprises._arches_des_vaincus`) ; sa première forme ne donne pas de relique. Contrôles : `grosh_a`, `grosh_b`, `grosh_monde`, `grosh_coups`. `Boss.forme` est posé avant `preparer`, et `BossTitan._parer` ajoute les pièces. Pour un autre boss : ses lignes dans `Formes.LISTE`, ses pièces, ses portraits `assets/galerie/<id>_<n>.jpg`.
- **Reliques** (`scripts/monde/reliques.gd`) : une par forme et par niveau secret, une seule portée, plus forte si elle est gagnée dans une difficulté plus haute (`RANGS`). Inactives à plusieurs. Sauvegardées avec le héros.
- **Niveaux secrets** (`scripts/monde/secret.gd` et `secret_*.gd`) : labyrinthe, chute, « un, deux, trois ». Leurs entrées sont posées par `Surprises.preparer` selon la graine, sans repère sur la carte. Un mur mince doit porter la marque « relief », sinon la caméra passe au travers (`_bloc` le fait).
- Mode développeur, onglet des lieux : les trois entrées et les deux arches. Contrôles : `formes_a`, `formes_b`, `reliques`, `secrets`, `fun_monde`, `seuil_haut`, `seuil_bas`.

## Chapitre 2 : l'Olympia (26/12/2026)
- `scripts/monde/olympia.gd` (`Olympia`, une arène) : parvis, dix statues, puis `monter(rang)` bâtit un escalier de sauts et l'arène du combattant en haut. `phase` : parvis, montee, haut, combat. Marches : fixe, fond (tombe), glisse, clignote, barre, halte (drapeau de reprise). Le combat commence d'un bouton.
- `scripts/arene/olympiens.gd` : les fiches des neuf combattants. `boss_olympien.gd` : leurs corps (un `Acteur` teint et habillé par `vetir`) et leurs coups, sur la base de `BossDuel`. Leurs dégâts sont une part de la vie du héros ; `debit()` fixe la durée minimale du combat.
- `combat.olympia` : le rang du héros (10 au départ, 1 à la fin). On y monte par `Trame._poser_marche`, une fois le jour levé en bas. Seul seulement. Contrôle : `olympia` (un robot y grimpe vraiment).
- Le sol doit rester sombre : les annonces rouges et dorées se perdent sur du marbre clair.

## Guildes et villages (26/12/2026)
- Dans le code on dit toujours « clan » et « camp » (`scripts/clans/`) ; à l'écran, « guilde » et « village ». `Clans.BATIS` porte tout : prix, habitants (`hab`), travailleurs (`bras`), revenu (`rend`), bonne humeur (`joie`), `trait` (se peint sur une grille), `sol` (fabriqué par `Camp.fabrique`, sans modèle).
- `Clans.bilan` : ce que rapporte le village. L'hôte encaisse chaque minute (`_encaisser`), seulement pour les guildes dont un membre est là. Enlever un bâtiment rend son prix.
- `PoseCamp.du_ciel` : la vue de dessus (par défaut) ; F ou L3 pour revenir à pied.
- `Herbe.tondre` : rien ne pousse sous les bâtiments. `shaders/nappe.gdshader` dessine les chemins un peu plus près de l'œil, sinon le relief fin du sol les recouvre.
- `Reseau.VERSION` passe à 8 : les messages des camps ont changé.

## Police des robots et ville neuve (26/12/2026)
- `scripts/robots/police.gd` : plus de 25 m/s en skate pendant 4,5 s dans un quartier (pas sur les circuits, ni en course, ni dans la nature), et une escouade naît. En poursuite, `Police` mène les robots le long de la trace du héros et coupe leur propre pensée ; à l'arrêt, elle la leur rend. Trois escouades de plus en plus fortes. Chez l'hôte seulement.
- `scripts/envers/ville_neuve.gd` : une fois le jour levé et le dragon d'acier battu, trois terrasses au-delà du belvédère, trois tours de plus par combattant de l'Olympia battu (`Envers.agrandir`). `VilleNeuve.sol` donne sa hauteur à `Cite.sol`. Contrôles : `police`, `neuve`.

## Donner le jeu à des amis (`godot/tools/publier/`)
- `publier.py <travail>` fabrique le jeu Windows : `<travail>/Onirique/` (prêt à lancer) et, dans `<travail>/envoi/`, le launcher, `Onirique-windows.zip`, `Onirique-contenu.bin`, `contenu.json` et `version.json`. Il travaille sur une copie du dernier enregistrement Git : rien de non versé ne part, donc pas les sons Cymatics : cette version n'a pas ces bruitages. Il y ajoute le module GodotSteam (libre), mais pas `steam_api64.dll`, qui est à Valve : **le téléchargeur prend ce fichier dans l'archive officielle du module, chez chaque joueur** (adresse et empreintes dans `version.json`), et réessaie au lancement suivant si le site ne répond pas. Il faut dans `<travail>/modeles/` : `windows_release_x86_64.exe` (modèles d'export officiels de Godot 4.8) et `godotsteam.zip` (l'archive de `tools/import_steam.py`).
- `telechargeur.py <travail>/envoi version=0.1.N` compile `Onirique-Telechargeur.exe` (`Telechargeur.cs`, avec le compilateur fourni avec Windows). C'est le seul fichier à envoyer aux gens. **C'est le launcher** (demandé le 25/12/2026) : le raccourci l'ouvre, il demande à GitHub s'il y a du nouveau à chaque ouverture puis toutes les cinq minutes, met à jour sans rien demander, affiche les nouveautés (les tirets du début de `NOTES.md`) et lance le jeu. Sans connexion, ou si la mise à jour échoue, on peut jouer quand même.
- **Mises à jour par morceaux** (`morceaux.py`) : chaque fichier est coupé en morceaux de 16 Ko, en suivant les fichiers rangés dans le `.pck`. Le launcher compare `contenu.json` à celui du jeu installé et ne prend dans `Onirique-contenu.bin` que ce qui manque (mesuré entre 0.1.149 et 0.1.159 : 12,5 Mo au lieu de 905). Chaque fichier refait est vérifié ; au moindre écart, il reprend le zip entier.
- **Où est le jeu** (`Moteur.Trouver`) : à côté du launcher, sinon dans `<disque>:\Onirique\jeu-installe` ou `<disque>:\Onirique` de n'importe quel disque fixe, sinon à sa place habituelle (`%LOCALAPPDATA%\Onirique`), où il s'installe. Chez le créateur il est sur D: ; le launcher affiche alors l'endroit.
- **Il se remplace lui-même** : le jeu contient `lanceur.exe`, le launcher de sa version. Les tout premiers téléchargeurs ne savaient pas le faire : le jeu s'en charge à son démarrage (`scripts/lanceur.gd`).
- `essai.py` l'essaie contre un faux serveur (34 contrôles avec le vrai jeu).
- **Mettre en ligne** : pousser une étiquette, `git tag v0.1.N && git push origin v0.1.N` (N : `git rev-list --count HEAD`). GitHub Actions (`.github/workflows/publier.yml`) fabrique tout sur ses machines, essaie le téléchargeur, puis publie la « Release » ; le texte affiché est `NOTES.md`. Le téléchargeur lit toujours la dernière. Le créateur veut que la dernière version soit publiée à chaque fois (24/12/2026) : quand un travail est fini et que les contrôles sont bons, pousser l'étiquette sans redemander.
- Les programmes ne sont pas signés : Windows affiche « Windows a protégé votre ordinateur » au premier lancement (« Informations complémentaires », puis « Exécuter quand même »).
- La partie s'écrit à côté puis se met en place, avec une copie d'avant (`partie.json.avant`) : une coupure ne l'abîme plus.
- La sauvegarde de cette version est à part (`app_userdata/Onirique`), celle du projet reste dans `app_userdata/Simcicouille`.

## Mode développeur
Accueil, « MODE DÉVELOPPEUR » : le monde de la partie en cours (ou un nouveau), avec accès à tout. `Partie.dev` est vrai ; `Partie.ecrire` ne fait alors rien,
la sauvegarde ne change pas d'un octet. Le jeu en ligne n'y est pas proposé. Démarrage direct : `godot --path godot -- --dev`.
- **F2** : panneau (`ui/ecran_dev.gd`), **F3** : voler, **F1** : caméra libre. À la manette : pause, tuile DÉVELOPPEUR.
- `monde/dev.gd` (`ModeDev`) fait tout : `aller_haut`, `aller_bas` (construit la ville s'il le faut), `apparaitre`, `vider`, `relever_boss`, étiquettes à l'écran.
- Interrupteurs ailleurs dans le jeu : `Heros.vol` et `_voler` (traverse les murs, jamais le sol), `Combat.invincible`, `Combat.mana_illimitee`,
  `Maitrise.tout_debloque` (sorts et grappin), `Cible.force`, `Monstre.aveugle` (personne ne remarque le héros), `EffetsEcran.rythme`, `Tournee.nuit_forcee`.
- Le boss secret n'est pas dans le panneau (vérifié par l'essai). Un nouvel endroit ou pouvoir s'ajoute dans `EcranDev._remplir`.
- Contrôles : `lance.py devacc dev_haut dev_bas` ; images avec `--image dev PART=haut IMAGES=1` ; film : scène `devfilm`.

## Souffle de feu
- `Flammes.Souffle` : jet continu en trois couches (cœur blanc, flammes, fumée), braises et lumières ; `viser()` à chaque
  image, `couper()` pour l'éteindre. `Flammes.trainee()` laisse le sol brûler un moment.
- Les matières de feu ignorent le brouillard : avec l'alpha prémultiplié, il dessinait tout le carré de chaque flamme.

## Introduction
- Film tourné dans le jeu, voir plus haut. Les clips générés (`PROMPTS_INTRO.md`, `tools/intro/encre/`) sont abandonnés.

## Jeu en ligne

`scripts/reseau/` : huit joueurs au plus (`Reseau.PLACES`) dans le monde de celui qui héberge. Accueil > JOUER EN LIGNE, ou pause > EN LIGNE.

- **Transport.** `salon.gd` : Steam (salon réservé aux amis, invitations, relais de Valve). Sinon adresse IP, port 24555. Le reste du jeu ne connaît que `Reseau`.
- **Module Steam.** GodotSteam 4.24, hors du dépôt (il contient un fichier de Valve non libre) : `tools/import_steam.py` l'installe depuis l'archive officielle. Chaque joueur doit l'avoir. `Salon.APPLI` vaut 480, le jeu d'essai public de Valve (Steam affiche « Spacewar ») : à remplacer par le numéro d'Onirique. Steam n'est réveillé qu'en ouvrant l'écran « En ligne ».
- **Même monde.** L'hôte envoie sa graine, chacun construit le même monde. `Reseau.VERSION` est à augmenter dès que la génération ou les messages changent : deux versions différentes refusent de se connecter.
- **Directeur.** Une zone (0 en haut, 1 ville du dessous) a un directeur : le premier arrivé, puis un autre s'il part. Lui seul fait naître les monstres et choisit leurs attaques. `Reseau.dirige(monstre)`, `dirige_zone(z)`. Les autres rejouent ses ordres : `if Reseau.retenir(self, "méthode", [args]): return` en tête de la méthode, dont le nom doit être dans `ORDRES`.
- **Coups portés.** `Reseau.coup(...)` en tête de `subir` : l'effet se voit tout de suite, le directeur compte. **Coups reçus** : chacun les juge pour son propre héros (`Cible.victime()`), pour que l'esquive reste juste malgré le délai.
- **Skates par classe** (27/12/2026) : table `Skate.VEHICULES` (modèle, taille, position, hauteur des pieds), modèles fabriqués par `tools/blender/make_skates.py` ; les pièces nommées `roue_N` tournent toutes seules. `VOLANTS` : ceux qui flottent, avec leur passager. Photos : `lance.py --image skates` (`QUI=`, `VUE=pres|dos|cote`).
- **Ce qui se voit chez un ami doit être branché à la main** : `Compagnon` ne passe pas par `Skate.monter` ni par les touches. Il équipe donc le skate, le familier (`Familier.suivre`) et la bête (bit 7) en recevant les messages. Tout nouvel effet lié au héros est à y ajouter ; contrôle sans réseau : `compagnon`.
- **Amis.** `compagnon.gd` : un `Heros` mené par vingt messages par seconde. Ses sorts sont rejoués sans dégâts (`Sorts.fantome`) ; un nouveau sort doit blesser par `sorts.toucher(...)`, jamais par `subir` directement.
- **Quêtes** : celles de l'hôte, partagées. Chacun gagne son expérience, ses gemmes et ses parchemins. **Sauvegarde** : l'invité garde son monde, seul son héros progresse (`Partie.HEROS`).
- **Courses de skate** (`course_amis.gd`) : « agir » au départ d'un circuit lance un appel de vingt secondes ; les amis présents dans la ville du dessous le rejoignent d'une touche, d'où qu'ils soient. Le décompte part quand tous sont sur la grille, ou quand l'organisateur appuie. Personne ne vient : course contre les trois adversaires. Entre amis il n'y a pas d'adversaires, et l'étoile « Gagner la course » ne se gagne que contre eux. Chacun mesure son temps, c'est lui qui classe à l'arrivée ; en route, dix messages par seconde disent où en est chacun. Après le premier arrivé, les autres ont une minute.
- **Pause** : en ligne rien ne se fige. Utiliser `Reseau.pause(oui)`, jamais `get_tree().paused`. Les ralentis et arrêts sur image sont coupés.
- **Pas partagé** : la tournée et la porte bleue (hôte seulement), la face cachée (chacun seul), les passants et la circulation, « Nouveau monde » (il faut d'abord fermer la partie).

Essais : `lance.py ligne` ouvre deux jeux en même temps sur 127.0.0.1. `ligne_film.tscn` puis `ligne_film.py` filment les deux joueurs côte à côte. `PART=course` avec `ligne_film.tscn` filme une course. `steam.tscn` vérifie que le module contient tout ce que `salon.gd` appelle.

## Clans et combats entre joueurs (`scripts/clans/`, `scripts/reseau/duel.gd`, `lice.gd`, `adversaire.gd`)
- **Clan** (touche O, ou pause > CLAN) : nom, blason, couleur. On plante sa bannière où l'on veut, puis on bâtit autour (`Clans.BATIS`, `Camp`, `PoseCamp`). Les camps se voient sur la carte et chez les amis ; notre clan suit notre héros (`Partie.HEROS`).
- **Combats** : `Duel.proposer({mode, egal, manches, contre})`, modes `duel`, `equipes`, `clans`, `assaut` (attaquer le camp d'un clan : ses tours tirent, sa bannière est à abattre). `egal` met tout le monde au même niveau ; sinon chacun garde le sien. Toutes les classes y vont.
- L'arène est `Lice`. Les adversaires y sont des `Adversaire` (une `Cible`) posés sur les compagnons : un sort les touche comme un monstre, et chacun juge les coups reçus par son propre héros. La vie y est multipliée (`Duel.VIE`) pour qu'une manche dure.
- Essais : `lance.py lice_duel lice_equipes lice_assaut` ouvrent de deux à huit jeux ensemble.

## Mort du héros (`scripts/monde/mort.gd`, `shaders/mort.gdshader`)
- 3,7 s : il s'écroule, la caméra tourne, les couleurs s'en vont, on lit ce qui l'a eu, l'image se referme. « Sauter » ou « Agir » passe tout dès le premier quart de seconde. En ligne le temps ne ralentit pas. Entre joueurs, on tombe sans cette mise en scène.
- Un essai qui fait mourir le héros doit attendre 4,4 s, ou appeler `combat.mort.passer()`.

## Fluidité
- **Tout se charge à l'ouverture d'une partie** (`scripts/monde/prechauffe.gd`) : derrière une barre, la ville du dessous se construit, puis chaque matière, créature, robot, grand boss et sort passe une fois devant une caméra. La carte graphique fabrique alors ses shaders, au lieu de figer l'image en plein jeu. Environ 21 s sur l'ordinateur du créateur, 26 s la toute première fois. Pas en ligne, ni dans les essais (sauf `PRECHAUFFE=1`). **Un nouvel effet, une nouvelle créature, un nouveau sort ou un nouveau bâtiment de clan doit y passer.**
- **Alléger le jeu** (25/12/2026, pour une Radeon 860M). Ce qui coûtait : toutes les voitures de la ville en détail, l'interface redessinée en entier à chaque image, 1300 morceaux de bâtiments et d'animaux, 2063 lampes passées en revue, des matières pleines de bruit.
  - `scripts/leger.gd` : `Leger.maille` tire une version simple d'un modèle importé ; `Leger.Fonte` réunit les bâtiments fixes de la Surface par carrés de 40 m (l'original reste caché, pour les collisions). Un nouveau bâtiment posé par `poser()` peut y entrer ; ce qui bouge, jamais.
  - Interface : `hud_monde.gd` a cinq morceaux (`MORCEAUX` : boussole, titres, état, sorts, radar), des copies qui ne se redessinent que si `_signature` change, au plus 20 à 60 fois par seconde, et de toute façon toutes les `SECOURS` secondes. **Ce qu'on ajoute à un morceau doit entrer dans sa signature**, sinon il s'affichera avec jusqu'à une demi-seconde de retard. Le reste (ce qui suit la caméra) est redessiné à chaque image.
  - Objets dispersés (`Monde.SOUDES`, animaux) : `Leger.souder` réunit leurs couleurs en une pièce et met le contour à part, sans ombre et coupé au loin (groupe `contours`). Seulement sur ce dont personne ne change les matières ensuite. `Leger.rassembler` réunit les pièces posées à la main (entrées des mines). Comparaison point par point : `lance.py --image pareil`. Contrôle : `leger`.
  - Ville : voitures simplifiées au loin (`circulation.gd`, `PRES`, `PORTEE`), lampes éteintes loin du joueur (`Envers._trier_lampes`), rues et immeubles coupés dans la brume en Bas (`PORTEES`, groupes `cite_rues` et `cite_murs`), `cite_leger` qui fait prendre aux matières leur chemin court. **Toute nouvelle matière de la ville doit avoir ce chemin court.**
  - Animaux : cachés ou ralentis au loin (`animal.gd`, `VUE`). Physique : quatre pas de rattrapage au plus par image, sinon un ordinateur lent s'enfonce.
  - En Bas et en « Automatique », `Qualite.adapter` baisse la finesse du rendu si la carte met plus de 8 ms, et la remonte sous 5 ms.
  - Mesurer : `python tools/essais/lance.py --image perf REEL=1 NIV=0 OU=haut` (ou `bas`), `TAILLE=1366x768` ; `RETRAIT=1` cache les choses une par une, `CHRONO=1` donne le temps de chaque script, `RETRAIT=ab PISTES=…` compare des pistes en alternance dans la même partie (le plus fiable), `RETRAIT=hud` chronomètre l'interface ; `perfacc` pour l'accueil. Une seule mesure à la fois.
  - Sur la RX 9060 XT en Bas, 1366 × 768, avant puis après : village 104 → 186 images par seconde, forêt 122 → 266, centre-ville 84 → 141, bois luisant 98 → 241, canyon 114 → 248. Jamais mesuré sur une vraie 860M ; les 4 images par seconde vues chez l'ami du créateur n'ont pas été reproduites.
- **Qualité de départ selon la carte** (`Qualite.selon_carte`, `Materiel.puissance`) : une petite carte (GTX 860M, 1050…) ou une puce intégrée au processeur (Radeon 860M, Intel Iris…) commence en Bas, une moyenne en Moyen, au lieu de Haut pour tout le monde. Une seule fois par carte, jamais contre un choix du joueur (exception, une fois : le nouveau « Bas » très léger a été remis d'office aux petites cartes, `allege`). Sur une petite carte, l'anticrénelage « Selon le niveau » est toujours FXAA : en passant d'ultra performance à natif sur une GTX 1050, l'image se cassait (cause supposée : mémoire vidéo pleine). Mémoire vidéo mesurée après le chargement : 1,0 Go en Bas, 1,3 Go en Haut.
- **Portrait du héros** (`hud_monde.gd`) : la photo est reprise toutes les deux secondes ; prise une seule fois, elle pouvait rester vide sur une carte lente. Contrôle : `lance.py --image portrait`, avec `PERDU=1` pour l'effacer exprès.
- `tools/essais/gels.gd` mesure les images figées et les shaders fabriqués pendant ce temps (`PART=haut|bas|sorts|arenes|rien`). Avec un cache vide, l'entrée dans la ville figeait 13,8 s ; après le préchargement, plus aucun gel dû aux shaders ne dépasse 0,4 s, et seulement derrière un rideau.
- Sur l'ordinateur du créateur, l'image se fige aussi 0,15 à 0,4 s toutes les dix secondes **même avec un projet Godot vide** : cela vient d'un autre programme, pas du jeu. En tenir compte en lisant les mesures.
- L'herbe (`herbe.gd`) est calculée sur un autre cœur puis plantée par paquets ; `attendre()` pour l'avoir tout de suite (film, essais).
- Les monstres apparaissent un par un (`menaces.gd`, `_file`). Un pantin ou un animal caché s'endort ; de loin, il ne bouge qu'un pas sur trois.
- Mesurer en 1080p, « Haut », synchro coupée. Ne jamais juger la fluidité sur une fenêtre lancée avec `--write-movie` : elle tourne au ralenti.

## Mode rapide
`scripts/monde/rapide.gd` (`Rapide`), choisi à la création d'un monde (`Partie.rapide`), sauvegarde à part (`user://rapide.json`, l'aventure n'est jamais touchée) et reprise depuis l'accueil. Quinze minutes (`TEMPS`), douze boss : Lune, Soleil et la Nuit blanche n'y sont pas et ne sont pas cités. La touche du journal ouvre la liste, qui mène droit à l'écran du défi. L'horloge s'arrête dans les menus et les fondus. Ensuite `Rapide.k` monte de 0,5 % toutes les dix secondes : vie du boss debout (`grandir`), des suivants (`Boss.preparer`) et dégâts reçus (`Rapide.recu`). Pas d'histoire (`Trame.chapitre` vide), grappin ouvert, expérience doublée et cristaux triplés. Essai : `rapide`.

## Lire les coups d'un duel
Règle : un coup se voit venir au moins une demi-seconde (`BossDuel.LISIBLE`, `LISIBLE_LAME`), même quand `tempo` monte ; `LENTS` plafonne les coups dont la mise en scène doit suivre. Les croissants dessinent leur chemin avant de partir. À l'écran (option « Repères de parade ») : l'anneau de `HudMonde._rythme`, et le nom du coup avec un conseil (`scripts/arene/conseils.gd`, à compléter pour tout nouveau coup).
Mesure : `arenes`, `PART=audit`, `BOSS=soleil|nuit`, `ACTES=0-1-2` : combien de temps on est prévenu avant chaque coup reçu. Avant, environ un coup sur quatre à moins de 0,4 s (43 sur 176, premier et dernier tableaux de Soleil seulement) ; après, environ un sur vingt (13 sur 219, tous les tableaux), surtout quand on entre soi-même dans une zone déjà dessinée.

## Coups de maître et classes principales
`scripts/monde/maitres.gd` (`Maitres`). Cinq classes principales (`PRINCIPALES` : magicien, combattant, samouraï, athlète, scientifique), marquées d'une étoile à la création ; FURRY a aussi le sien ; les autres restent jouables et empruntent celui de la plus proche (`COMME`). La fougue monte en touchant (`Talents.amplifie`, 0,045 par seconde au plus) et surtout en parant net (+0,13). Pleine : touche « Coup de maître » (W sur un clavier français, LB + B). Pendant l'enchaînement, intouchable. Chaque classe a un plan `_<classe>()` : une liste [instant, action], et une pose `m_<classe>` dans `POSES` : comme `Heros.POSES_ART`, plus les jambes et les saltos. Interdit dans la lice. En ligne : acte « maitre » (les autres voient la pose et une lumière, `Reseau.VERSION` 9).
Mort du héros : pose « mort » (`Heros.mourir`, `_agonie_t`), puis il s'étend. En l'air, à la nage ou en skate, il s'écroule tout de suite, comme avant.
Essais : `maitre`, `mort` ; film : `filmduel`, `PART=maitre CLASSE=…`.

## La nuit des cauchemars
`scripts/clans/cauchemars.gd` (`Cauchemars`), lancée depuis l'écran de guilde, au village. Vagues sans fin : elles visent la bannière (`Mat`), et le héros s'il est à moins de dix mètres ; une bête à son pied la ronge. Un gardien toutes les cinq vagues, un meneur les vagues paires, plus de bêtes par joueur présent. Remparts et portes : +4 de solidité chacun ; tours : un tir toutes les 2,2 s. Fin : bannière à zéro, village déserté 25 s, ou « Sonner le jour ». `Clans.finir_nuit` verse le butin (6 × v × (v + 1) pièces, un point de gloire toutes les trois vagues) et garde le record (`camp.nuit`). Rien n'est détruit.
En ligne : l'hôte dirige et doit être en haut ; les bêtes passent par le chemin habituel (marque « mat » : `Reseau` ne change pas leur proie), l'état par `Clans._nuit_etat`. `Reseau.VERSION` 10. Pas essayé avec de vrais joueurs. Lumière : `EffetsEcran.nuit`. Essai : `cauchemars`.

## Tenues, parures, ruines et équilibre (27/12/2026)
- **Tenues** (`Partie.skin`) : `heros_skin_<nom>.glb`, fabriquées par `tools/blender/make_heros.py` (`SEUL=skin_banane`), sur le squelette commun. `Heros.modele_de(classe, tenue)` choisit le modèle ; `_skin_nom` vaut « * » pour la tenue du joueur, sinon celle reçue d'un ami.
- **Parure des formes II à V** : `arene/parure.gd`. Une palette par forme, des cristaux plantés sur la surface de chaque pièce du corps (jamais sur le visage), des éclats en IV, une couronne de lames en V. Grosh et Basalte ont leurs propres formes. Kaitaï-09 garde ses couleurs, il ne reçoit que les cristaux.
- **Ruines** : `monde/ruines.gd` (`dalle`, `mur`, `colonne`, `eboulis`). La collision reste un pavé aux dimensions demandées.
- **`Danger.suspendu`** : hauteur du sol des attaques quand on se bat sur une arène dans le ciel ; `NAN` ailleurs. À remettre à `NAN` en sortant.
- **Puissance** : coups de maître et fusions sont multipliés par `Maitres.puissance()`. Mesures par classe : banc `neuf`, `PART=chiffres NIV=5 CL=magicien`. Gains : `EvenementsMonde.part(k)`, une part du prochain niveau.
- Contrôle : `neuf` (`PART=regles`). Photos : `lance.py --image neuf PART=formes QUI=yeti`, `tenues`, `lieux`, `parcours`, `ecrans`.

## Arrivées, bête, manies (27/12/2026)
- `scripts/monde/arrivee.gd` : l'entrée du héros dans une arène, une fonction par classe (`_floriste`, `_conducteur`…), jouée à la fin de `Arene._ouvrir`. Repère : origine au point de départ, +Z vers le boss. `_a(temps)` est vrai une seule fois ; `pose` est lue par `Heros._animer` (`Heros.arrivee`). On la passe avec « agir » ou « saut ». Pas chez les dragons, ni à l'Olympia, ni au palais, ni dans les mines, ni en ligne (jamais essayé à plusieurs), ni quand on se relève.
- Attention : `Trame.scene` rend la main au héros en finissant (`occupe`, `fige`) ; `Arrivee` la reprend aussitôt.
- `Arene._au_calme` : boss endormi à 14 m au moins, 3 s sans dégâts ; `Morceaux.garde` : le morceau de sol sous le départ ne tombe pas tant que le combat n'a pas commencé.
- `scripts/monde/bete.gd` et `shaders/criniere.gdshader` : la forme de bête de FURRY. Les mèches sont fabriquées une fois (`_meches`), « pousse » les fait grandir. Tant qu'elle dure, l'état du corps est « bete » : ni pose ordinaire, ni mouvement capturé.
  Couleurs voulues par le créateur (27/12/2026) : corps et visage tout noirs, yeux rouges et méchants, crinière aux couleurs du perso (blanc et rose), retour caché dans une fumée de ninja (`Vfx.gerbe` « ninja »). `_prendre_peau` copie les matières du corps, `_rendre_peau` remet celles d'origine.
- `scripts/monde/manies.gd` : les gestes de chaque habitant (`DE` : ses gestes, son salut). `Habitant._choisir_manie` les lance quand il ne fait rien ; les gens de la ville du dessous s'en servent aussi. Gérard et l'employé du FKC sont des `Habitant` menés par `fkc.gd` (`animer_seul`).
- Contrôles : `entrees` (toutes les classes ; avec `QUI=` et `--image`, des photos), `arrivee` (`QUI=` boss), `petite`. Images : `bete`, `manies`, `hud_lanterne`.
- `Qualite.noter` : une ligne « suivi » toutes les 15 s dans le journal. `Qualite.part_1080` : sur une petite carte, en Bas automatique, jamais plus de points qu'en 1080p.
