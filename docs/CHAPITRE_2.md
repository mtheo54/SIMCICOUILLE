# Chapitre 2 et suite (demandé par le créateur le 26/12/2026)

Avancement au 26/12/2026, en attente de son avis : fin du chapitre 1, Olympia, guildes, police, ville neuve, mode rapide, lisibilité de Soleil et de la Nuit blanche (points 1 à 7), cinq classes principales avec leur coup de maître (9, aucune classe retirée), mort du héros (10), et pour rejouer seul ou à plusieurs, la nuit des cauchemars (8 ; d'autres idées restent ouvertes : boss de guilde de la semaine, poursuite de police à plusieurs, fantôme de sa meilleure course). Secrets : ne rien montrer du chapitre 2 dans l'intro, les menus ou les notes de version avant son accord.

## Ce qu'il a demandé
1. **Une vraie fin au chapitre 1**, après Monsieur Soleil puis la vraie Nuit blanche, qui mène au chapitre 2.
2. **L'Olympia**, très difficile : des êtres surpuissants, monstres ou humains, qui comptent comme des boss à abattre, et des niveaux de plateforme. Monsieur Soleil y emmène le joueur ; il en est le **dixième** combattant : fort, mais pas le plus fort.
3. **La grande ville après Monsieur Soleil** : les robots construisent de nouveaux bâtiments, la ville s'allonge et descend plus profond.
4. **Une police de robots et de monstres** qui poursuit le joueur trop rapide en skate ; il faut la vaincre pour s'en sortir.
5. **Mode rapide**, au choix à la création d'un monde (rapide ou normal), en lien avec la galerie :
   - ancienne expérience, doublée ; ni mission ni condition pour les boss ; grappin dès le départ ; vitesse du héros presque inchangée ;
   - un compte à rebours pour finir tous les boss ; une fois écoulé, chaque boss gagne 0,5 % de difficulté toutes les 10 secondes, même en plein combat ;
   - Monsieur Soleil et la Nuit blanche n'y sont pas : trop longs.
6. **Rendre Monsieur Soleil et la Nuit blanche lisibles** : il ne les battait qu'en appuyant sans arrêt sur R, sans voir ni quand ni comment il serait touché.
7. **Guildes** : créer la sienne, choisir un endroit du monde des rêves et y placer ses bâtiments, en low poly, façon jeu de ville. Pas dans la grande ville.
8. **Plus à faire à plusieurs**, et de quoi ne pas s'ennuyer seul après une ou deux parties.
9. **Cinq vraies classes** plutôt que beaucoup, avec de meilleurs coups et des animations stylées.
10. Améliorer un peu l'animation de mort du héros. (Celle des boss : laissée tomber par lui.)
11. Les boss battus ne reviennent plus : **fait** (`Repaires.pour_de_bon`). Des bugs restent à relever avec lui.

## À trancher avec lui
- Tranché le 26/12/2026 : les cinq classes principales sont magicien, combattant, samouraï, athlète, scientifique. FURRY a son propre coup de maître ; les autres restent jouables.
- Tranché : le compte à rebours du mode rapide dure **15 minutes**.

## Les vrais boss sont à l'Olympia (idée du créateur, 26/12/2026, pour plus tard, pas commencé)
- Les boss du chapitre 1 n'étaient que des doubles. Les vrais, avec leurs nouvelles formes, attendent au chapitre 2, à l'Olympia, où on les retrouve l'un après l'autre. S'inspirer de cette surprise, sans recopier un autre jeu.
- Les attaques des prochaines formes seront plus rapides que celles de Grosh : il faut être vraiment bon. Elles restent annoncées et parables.
- Dans la galerie, on choisit la forme et le niveau pour s'entraîner (déjà en place pour Grosh et Basalte).
- À reprendre alors : les formes 2 à 5 de Grosh, publiées en v0.1.192, s'ouvrent aujourd'hui par une arche chez lui dès le chapitre 1. Les déplacer à l'Olympia. Voir avec lui si leurs coups accélèrent aussi, et si Basalte suit.
- Ne pas commencer ni publier d'autres formes avant son feu vert.

## Le palais du ciel (27/12/2026)
Demandé par le créateur à la place du Panthéon fait avec Gemini : une plaque au milieu de la ville, un gros levier, une montée toute prête, et un grand palace en ruine, pixelisé, avec la Porte du ciel.
- **La plaque** (`scripts/monde/plaque.gd`) : une au milieu de la place du village, une en bas près de l'arrivée (elle remplace l'escalier de l'Olympia). Rouillée tant que le jour n'est pas levé. Montée d'environ 12 secondes, qu'on peut passer ; les nuages cachent le chargement. Seul uniquement, pas en ligne. Les trois prétendants battus, elle mène à l'Olympia.
- **Le palais** (`scripts/monde/palais.gd`) : quai, pont brisé (les dalles sombres lâchent), deux cours tenues par des archanges et des chérubins (`vigile.gd`, `cherubin.gd`), chemin qui remonte quand une cour est vidée, grand escalier où le plafond tombe (annoncé), puis la Porte. Tomber ramène au dernier drapeau, sans rien perdre.
- **Derrière la Porte : à décider avec lui.** Une première version existe (salle du trône, trois prétendants dans `boss_pretendant.gd`), faite avant qu'il demande d'attendre. Ne rien y ajouter sans lui. Idées : `docs/IDEES_APRES_LA_PORTE.md`.
- **Pixels** : `shaders/pixels_ecran.gdshader` pour l'image, l'interface reste nette. Modèles : `tools/blender/make_palais.py`.
- **Contrôles** : `lance.py neuf` (de la plaque à la Porte), `jour` (plaque du bas) ; images : `--image neuf PART=palais` ou `PART=montee`.
