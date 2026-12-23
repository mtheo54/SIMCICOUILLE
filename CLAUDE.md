# ONIRIQUE (FC Onirique) : notice de reprise pour Claude

Jeu Godot 4.8 dans `godot/`, documents dans `docs/`. L'ancienne maquette web (`index.html`, `js/`) ne sert plus que de référence.
Ce fichier permet à une nouvelle session (sur l'ordinateur du créateur ou ailleurs) de reprendre sans rien redemander.

## Façon de travailler (demandes du créateur, toujours valables)
- Répondre en français, simplement. Avancer étape par étape, montrer le résultat (images, vidéos) et faire valider avant de passer à la suite. En cas de doute, demander.
- Donner un avis honnête, dire ce qui n'a pas été vérifié.
- Travailler sur la branche `claude/bold-cori-v1a1lp` (branche par défaut), commit et push après chaque morceau. **Faire `git pull` avant de commencer** : deux sessions ne doivent pas modifier les mêmes fichiers en même temps.
- **Dépôt public** : aucun secret, aucune clé, aucune donnée personnelle ; seulement des ressources redistribuables (CC0, MIT, Apache, OFL). Les sons Cymatics ne se versent pas : `godot/tools/import_cymatics.py` les copie depuis le pack du créateur, le jeu marche sans.
- S'inspirer d'un genre, jamais recopier un jeu, un personnage ou un style d'artiste précis.

## Le jeu en bref
- Troisième personne, sorts lancés à la main, double classe. Rangs 1 à 8 à la Forge, 9 et 10 par parchemins. Pas de course « ninja ».
- Monde du dessus : médiéval, généré, dessin animé low poly. Monde du dessous : ville futuriste réaliste, sombre, en pente, en bleu et violet, atteinte par un ascenseur d'immeuble ordinaire. Pas de petites planètes.
- Boss massifs. Le feu de couleur n'existe que pour l'élément feu ; la boule de feu grossit et change de couleur en chargeant.
- Un boss est secret (voir `docs/HISTOIRE.md`) : ne jamais le montrer dans l'intro, les menus ou le pourcentage de complétion.
- Mini-jeux à étoiles dans la ville du dessous : chaque défi réussi donne une étoile. Le premier est la route de skate « La Vrille » ; skatepark et courses entre amis sont demandés, à faire.
- Le jeu démarre en plein écran 1920 × 1080.
- La musique est faite par le créateur (`godot/assets/musique/`).
- On reste sur Godot ; Unreal seulement si le jeu devient limité.

## Où tout se trouve
- `docs/PORTAGE_GODOT.md` : fonctionnement de chaque système, fichier par fichier. À lire avant de modifier.
- `docs/HISTOIRE.md`, `BOSS.md`, `MAGIE.md`, `EQUILIBRAGE.md` : contenu du jeu. `docs/PROMPTS_INTRO.md` : prompts vidéo (version réaliste, dépassée par le style encre).
- `godot/tools/essais/lance.py` : tous les contrôles automatiques et les bancs de capture (mode d'emploi en tête du fichier).
- `godot/tools/intro/encre/` : fabrication de l'intro en style encre (`LISEZMOI.md`).
- `godot/tools/blender/`, `tools/cite/`, `tools/mouvements/` : scripts qui fabriquent modèles, ville et mouvements capturés.

Première ouverture : `godot --headless --path godot --import`, puis `godot --path godot`. Scène de départ : l'accueil.

## Étape en cours : l'introduction en encre sur parchemin
Le film 3D actuel (`godot/assets/intro/film.ogv`) a été jugé mauvais. Style choisi par le créateur : **encre peinte sur vieux parchemin, sombre** (modèle : `clips/ryu_gemini_encre.mp4`).
Voix anglaise grave et sous-titres français restent tels quels ; minutage dans `godot/assets/intro/plans.json`.

| Plan | Dessin (`img/`) | Animation |
|---|---|---|
| ryu | clip du créateur | montée : `clips/plan_ryu.mp4` |
| hydre | fait | faite : `clips/plan_hydre.mp4`, sert de modèle |
| monstres (yeti) | fait | à faire |
| grosh | fait | essai fait sur la carte graphique (`prompts/grosh.txt`, graine 2), à faire valider |
| ville, reveil, insomnie, chute, monde, royaume | faits, à faire valider | à faire après validation |
| faim, veille, marais, endormi, ames, appel, nuit | pas dessinés (descriptions prêtes dans `plans.py`) | à faire |

**Tout continue sur l'ordinateur du créateur, intro comprise : la session en ligne est à l'arrêt et ne modifie plus rien.** Les dessins sont en pause : lui demander avant de les reprendre.

`reveil` est à refaire : immeubles trop anciens et trop clairs autour de l'horloge, il faut des tours futuristes sombres. `insomnie` aussi : tous les yeux doivent être blancs. Descriptions corrigées : `reveil2` et `insomnie2`.
Modèles : ne rien télécharger sur le disque système. La variable `ONIRIQUE_MODELES` donne leur dossier (voir `LISEZMOI.md`).
Ensuite : assembler les plans sur la voix, encoder en `film.ogv` (Theora, sans son), le jeu ajoute lui-même noms, titre et sous-titres (`godot/scripts/intro.gd`), puis relancer les contrôles `it`.

## Ensuite, dans cet ordre (proposé, à confirmer)
1. Animations de combat avec les mouvements capturés déjà importés (coups d'épée, poings, coups reçus, roulade), puis villageois.
2. Modèles plus détaillés, glace, foudre et vent au niveau du feu.
3. Sur un ordinateur avec carte graphique : jouer vraiment, filmer la ville et sa circulation (jamais filmée jusqu'ici, seulement mesurée), relever les bugs visibles.
