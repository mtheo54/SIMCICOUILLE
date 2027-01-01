# ONIRIQUE (FC Onirique) : notice de reprise pour Claude

Jeu Godot 4.8 dans `godot/`, documents dans `docs/`. L'ancienne maquette web (`index.html`, `js/`) ne sert plus que de référence.
Ce fichier permet à une nouvelle session (sur l'ordinateur du créateur ou ailleurs) de reprendre sans rien redemander.

## Façon de travailler (demandes du créateur, toujours valables)
- Répondre en français, simplement. Avancer étape par étape, montrer le résultat (images, vidéos) et faire valider avant de passer à la suite. En cas de doute, demander.
- Donner un avis honnête, dire ce qui n'a pas été vérifié.
- Travailler sur la branche `claude/bold-cori-v1a1lp` (branche par défaut), commit et push après chaque morceau. Quand un travail est fini et contrôlé, **publier aussi la version pour ses amis** (étiquette `v0.1.N`, demandé le 24/12/2026), sans redemander. **Faire `git pull` avant de commencer** : deux sessions ne doivent pas modifier les mêmes fichiers en même temps.
- **Dépôt public** : aucun secret, aucune clé, aucune donnée personnelle ; seulement des ressources redistribuables (CC0, MIT, Apache, OFL). Les sons Cymatics ne se versent pas : `godot/tools/import_cymatics.py` les copie depuis le pack du créateur, le jeu marche sans.
- **Les fenêtres d'essai s'ouvrent sur son deuxième écran, l'Asus** (`--position -1860,60`), jamais sur le principal.
- **Collaborateurs** (25/12/2026) : un ami du créateur ajoute des choses ; sa première est la classe FURRY (le chat n° 13), intégrée le jour même. Chacun sur sa branche, par pull request, voir `docs/COLLABORER.md`. Seul le créateur pousse sur la branche par défaut et publie.
- S'inspirer d'un genre, jamais recopier un jeu, un personnage ou un style d'artiste précis.

## Le jeu en bref
- Troisième personne, double classe parmi quinze. **Seul un duo avec le magicien lance des sorts** ; les autres ont des armes qui évoluent, à assembler à l'atelier (noyau au centre ; le scientifique fait les légendaires). Tout a un temps de recharge. Rangs 1 à 8 à la Forge, 9 et 10 par parchemins. Pas de course « ninja ».
- Monde du dessus : médiéval, généré, dessin animé low poly. Monde du dessous : **monde ouvert** futuriste réaliste, sombre, tout en pente, sept quartiers et six biomes où l'on va à gauche comme à droite (jamais une simple descente toute droite), robots dans la nature, atteint par un ascenseur d'immeuble ordinaire. Pas de petites planètes.
- Boss massifs. On les défie d'un bouton, jamais par surprise, et **sans niveau exigé** (décidé par lui le 26/12/2026) : on choisit la difficulté du combat, et l'écran conseille seulement un niveau. Plus une récompense est abusée, plus elle est dure à gagner. Progression lente voulue par le créateur. L'écran ne se tord pas quand le terrain change : le décor pousse petit à petit. Le feu de couleur n'existe que pour l'élément feu ; la boule de feu grossit et change de couleur en chargeant.
- Trois combats sont secrets (Monsieur Lune, Monsieur Soleil, et la vraie Nuit blanche derrière lui, voir `docs/HISTOIRE.md`), ainsi que le jour qui se lève en bas et tout le chapitre 2 (Olympia, ville neuve) : ne jamais les montrer dans l'intro, les menus ou le pourcentage de complétion. **Seule exception, décidée par lui le 26/12/2026 : la galerie des boss**, où tous sont ouverts dès le début.
- Mini-jeux à étoiles dans la ville du dessous : chaque défi réussi donne une étoile. Deux circuits de skate, « La Vrille » et « Le Tour des Toits », qui passent entre les immeubles, avec courses contre trois adversaires. Pas de skatepark dans la ville du dessous (abandonné par le créateur). Courses entre amis en ligne, départ commun (`reseau/course_amis.gd`).
- Jeu en ligne : on rejoint le monde de celui qui héberge, par Steam (module installé à part, numéro d'essai 480 en attendant celui d'Onirique) ou par adresse IP. Lire « Jeu en ligne » dans `docs/PORTAGE_GODOT.md` avant de toucher à un monstre, un sort ou une pause.
- Tout le jeu se joue aussi à la manette.
- Chaque attaque ennemie est annoncée (zone au sol, bordure rouge qui grandit, dorée au moment de parer) et se pare : R ou LB. À respecter pour tout nouvel ennemi.
- Le jeu démarre en plein écran 1920 × 1080.
- La musique est faite par le créateur (`godot/assets/musique/`).
- On reste sur Godot ; Unreal seulement si le jeu devient limité.

## Où tout se trouve
- `docs/PORTAGE_GODOT.md` : fonctionnement de chaque système, fichier par fichier. À lire avant de modifier.
- `roblox/README.md` : passage du jeu sur Roblox, demandé le 01/01/2027, pas commencé. À lire en premier si la session porte sur Roblox.
- `docs/HISTOIRE.md`, `BOSS.md`, `MAGIE.md`, `EQUILIBRAGE.md` : contenu du jeu. `docs/PROMPTS_INTRO.md` : prompts vidéo (abandonnés).
- `godot/tools/essais/lance.py` : tous les contrôles automatiques et les bancs de capture (mode d'emploi en tête du fichier).
- `godot/scripts/reseau/` : le jeu en ligne.
- `godot/tools/intro/film.gd` : l'intro, tournée dans le jeu. `godot/tools/intro/encre/` : ancien essai en style encre, abandonné.
- `godot/scripts/clans/` : les clans et leurs camps ; les combats entre joueurs sont dans `reseau/duel.gd` et `lice.gd`.
- `godot/tools/publier/` : fabrique le jeu Windows à distribuer et son launcher (« Donner le jeu à des amis » dans `docs/PORTAGE_GODOT.md`).
- `godot/tools/blender/`, `tools/cite/`, `tools/mouvements/` : scripts qui fabriquent modèles, ville et mouvements capturés.

Première ouverture : `godot --headless --path godot --import`, puis `godot --path godot`. Scène de départ : l'accueil.

## L'introduction
Décision du créateur (23/12/2026) : le film se fait **avec les éléments du jeu**, tourné dans Godot sur son ordinateur (l'horloge géante, les bâtiments qui tombent, la ville, les boss). Le style encre sur parchemin et les clips générés sont abandonnés ; ne pas les reprendre sans qu'il le demande.
Voix anglaise grave et sous-titres français restent tels quels ; minutage dans `godot/assets/intro/plans.json`. Mode d'emploi : `docs/PORTAGE_GODOT.md`, « Introduction ».
La version refaite sur sa carte graphique (1920 × 864) attend son avis.

**Tout se fait sur l'ordinateur du créateur : la session en ligne est à l'arrêt.** Ne rien télécharger ni écrire sur le disque système (C:), tout va sur D: (projet dans `D:\Onirique\projet` depuis le 26/12/2026).

## Mode développeur
Accueil, « MODE DÉVELOPPEUR » : F2 panneau, F3 voler, F1 caméra libre. Accès à tout, sauvegarde jamais modifiée. Ne pas y faire figurer les boss secrets.
Voir « Mode développeur » dans `docs/PORTAGE_GODOT.md`.

## Ensuite (décidé par le créateur le 23/12/2026)
1. Il teste le jeu lui-même en mode développeur : ville du dessous ouverte, combats, réactions des créatures. Corriger ce qu'il relève.
2. PNJ, missions, renommée, talents de classe, difficultés et élites : faits dans la nuit du 24/12/2026, en attente de son avis. Textes dans `godot/scripts/monde/paroles.gd`.
3. Demandé le 24/12/2026 au matin, fait dans la journée, en attente de son avis : recharges, sorts réservés au magicien, atelier d'armes, samouraï, quête principale avec fil d'or, combat final contre le Réveil, trois fins, quête secrète et Monsieur Soleil. **Il veut reparler des classes et des sorts.**
4. Demandé le 24/12/2026 dans la journée, fait, en attente de son avis : Monsieur Soleil en quatre phases d'une demi-heure, dragons dix fois plus gros à escalader, une arène de rêve et une entrée pour chaque boss, le premier réveil du héros. Personne n'a encore joué ces combats à la main.
5. Demandé le 24/12/2026 au soir, fait, en attente de son avis : dragons plus rapides avec duel de loin, failles de Tetsuryū, Kaitaï-09 et Tetsuryū dans la vraie ville, chute à la moitié de la vie, Monsieur Soleil en cinq parties, Monsieur Lune en combat calme, la Nuit blanche en boss final difficile. Personne n'a encore joué ces combats à la main.
6. Demandé le 24/12/2026 au soir, fait, en attente de son avis : Monsieur Soleil contrôlé par la Nuit blanche, fausse victoire et écran qui se déchire, combat ultime à travers six mondes au rendu différent, le jour qui se lève en bas, dormir chez soi pour rêver du monde du dessus. Personne n'a encore joué ce combat à la main ; sa difficulté est à régler avec lui.
7. Demandé le 24/12/2026 au soir après avoir joué, fait, en attente de son avis : dragons qui contournent les bâtiments, boss qu'on défie d'un bouton avec niveau et missions requis, niveaux plus longs, plus de distorsion quand le terrain change, tout se charge à l'ouverture. À suivre, évoqué par lui : de meilleurs effets sonores.
8. Demandé le 24/12/2026 au soir, fait, en attente de son avis : duel des dragons adapté aux armes de mêlée (samouraï, ingénieur…), museau planté dans le sol, écailles à renvoyer.
9. Demandé le 25/12/2026, fait, en attente de son avis : huit joueurs, clans et camps à attaquer, duels et équipes, quatre mines, armes et formules à trouver, grand livre (B), balises de lumière à la place du fil d'or, circuits de skate 200 m plus haut avec téléporteurs, nouvelles créatures, passants et pêcheurs, parade plus large et possible en chargeant, difficulté à changer n'importe quand, vraie mort qu'on peut passer, écailles lentes qui suivent, sorts accrochés au dragon, dos des dragons sans accroc, launcher qui se met à jour tout seul. Personne n'a encore joué à huit pour de vrai.
10. Classe FURRY, faite par son ami, ajoutée le 25/12/2026 : essayée par eux, pas repassée dans tous les contrôles à sa demande.
11. Demandé le 25/12/2026, fait, en attente de l'avis de son ami : jeu très allégé en « Bas », choisi tout seul sur les petites cartes (« Alléger le jeu » dans `docs/PORTAGE_GODOT.md`). À confirmer sur la Radeon 860M, où le jeu tournait à 4 images par seconde ; objectif 100 à 120.
12. Demandé le 25/12/2026 au soir, fait, en attente de son avis : première Nuit blanche en deux parties, qui ouvre la suite ; galerie des boss (tous ouverts, niveau du boss, partie, son propre niveau et celui de chaque sort), seul ou à plusieurs. Dragons sans escalade à plusieurs. Personne n'a encore joué la galerie à la main.
13. Fait dans la nuit du 26/12/2026, sur son feu vert, en attente de son avis : bruitages libres, premières minutes guidées, un geste par classe, série de cinq boss et défi du jour, surprises dans le monde, deux nouveaux boss (Basalte, la Dérivante). Personne n'y a encore joué à la main ; à écouter et à régler avec lui.
14. Demandé le 26/12/2026, fait, en attente de son avis : difficulté au choix avant chaque boss, Basalte en cinq formes de plus en plus grosses, reliques, trois niveaux secrets. Personne n'y a encore joué à la main. À lui proposer ensuite : des formes pour d'autres boss, une note après chaque combat.
15. Faits le 26/12/2026, en attente de son avis : une note de D à S après chaque boss (`scripts/monde/note.gd`) ; un boss battu ne revient plus (`Repaires.pour_de_bon`).
16. Chapitre 2 et suite (`docs/CHAPITRE_2.md`), faits le 26/12/2026, en attente de son avis : fin du chapitre 1, l'Olympia, guildes et villages, police des robots, ville neuve, mode rapide (15 minutes, choisi par lui), duels lisibles, cinq classes principales avec coup de maître (magicien, combattant, samouraï, athlète, scientifique ; choix validé par lui le 26/12/2026, les autres classes restent jouables), mort du héros, nuit des cauchemars. Personne n'y a encore joué à la main. Grosh a ses cinq formes (demandé et fait le 26/12/2026, en attente de son avis) ; les autres attendent son feu vert : elles iront à l'Olympia, avec des attaques plus rapides (« Les vrais boss sont à l'Olympia », `docs/CHAPITRE_2.md`).
17. Ajouts faits par le créateur avec Gemini (Panthéon, Paradis en ruine, conducteur, floriste, familiers, emotes, fusions, tenues, formes des boss), relus, corrigés, redessinés et équilibrés le 27/12/2026 à sa demande, en attente de son avis. Pas rejoués à la main ; le Panthéon n'a pas été essayé à plusieurs.
18. Palais du ciel (« Le palais du ciel », `docs/CHAPITRE_2.md`), fait le 27/12/2026 à la place du Panthéon, en attente de son avis : plaque et levier au milieu de la ville, montée, ruines jusqu'à la Porte. Personne n'y a encore joué à la main. **Ce qu'il y a derrière la Porte attend sa décision** (idées dans `docs/IDEES_APRES_LA_PORTE.md`).
19. Plus d'images par seconde (`docs/OPTIMISATION_BILAN.md`), fait le 27/12/2026, en attente de son avis. **Sa règle : aucun niveau de qualité ne doit perdre en image** ; seulement des astuces qui ne se voient pas. Images générées : par le pilote de la carte, à essayer par lui.
20. Demandé le 27/12/2026 après avoir joué, fait, en attente de son avis : une arrivée animée par classe dans l'arène, FURRY en vraie bête à quatre pattes, gestes propres à chaque habitant, boss jamais collé au joueur en arrivant, interface allégée. Pas joué à la main. **Pas de bouton « Tester mon PC » (refusé).** La lenteur et les plantages sur la Radeon 860M ne sont pas prouvés réglés : demander le journal de son ami (`docs/OPTIMISATION_BILAN.md`, « Mémoire et Radeon 860M »).
21. Demandé le 27/12/2026, fait, en attente de son avis : bête de FURRY toute noire aux yeux rouges, un skate par classe (`tools/blender/make_skates.py`), familiers, skates et bête visibles en ligne. Vérifié sans réseau, pas à deux pour de vrai.
22. Plus tard, à confirmer : modèles plus détaillés ; glace, foudre et vent au niveau du feu.
Pas de nouveaux essais du multijoueur sauf demande de sa part.
