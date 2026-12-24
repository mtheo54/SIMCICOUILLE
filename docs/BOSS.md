# Boss et armes légendaires

> **Dans le jeu aujourd'hui** (fiches dans `godot/scripts/arene/boss.gd`) : Grosh, Vieux Chêne, Hydre, Gueule-des-sables, Yéti, Kitsune, Kokuryū en haut ; Kaitaï-09 et Tetsuryū en bas ; **le Réveil**, boss final de l'histoire ; et deux boss secrets, Monsieur Lune et Monsieur Soleil. Le reste de ce document est le projet d'origine.
>
> **Chacun a son arène de rêve et son entrée.** Dans le monde, le boss dort chez lui ; un message prévient de loin, et c'est en s'approchant (ou en le frappant) qu'on est emmené. On peut renoncer (E) tant que le combat n'a pas commencé. À deux tiers puis à un tiers de sa vie, l'arène change : le bord du sol monte, tourne, ondule ou disparaît, le ciel se transforme, le décor passe au plafond.
>
> | Boss | Arène |
> |---|---|
> | Grosh | Le tas de butin |
> | Vieux Chêne | Sous l'écorce |
> | Hydre | L'eau qui dort |
> | Gueule-des-sables | Le sablier |
> | Yéti | La boule à neige |
> | Kitsune | Le bal des neuf feux |
> | Kokuryū | Une île-sanctuaire en plein ciel, où il nous emporte ; puis l'orage sous la lune rouge ; puis son propre dos |
> | Kaitaï-09 | Un chantier, en pleine ville du dessous : la vraie, avec tout ce qui y vit autour |
> | Tetsuryū | Le toit d'une vraie tour de la ville, où il nous dépose par le col |
> | Le Réveil, Monsieur Lune, Monsieur Soleil | La leur |
>
> **Tomber de l'arène coûte la moitié de la vie** (sans jamais tuer), partout.
>
> **Les deux dragons** mesurent plus d'un kilomètre et filent. Un bouclier les protège : il faut monter sur leur dos et casser deux verrous. Le dragon nous rejette alors sur l'arène, et c'est le duel : il zigzague de haut en bas et de droite à gauche, crache, envoie des écailles à sa taille (un coup de lame sur une écaille plantée la lui renvoie), et se jette sur le héros. Son museau reste alors coincé dans le sol quelques secondes : c'est le moment des armes de mêlée. Au bout d'un moment le bouclier revient. Tetsuryū, lui, ouvre des failles et change d'endroit ; on ne peut monter dessus, au grappin, que lorsqu'il s'épuise, environ une fois par minute. Leur peau brûle et boit la vie.
>
> **Monsieur Soleil** : cinq parties et quinze tableaux. L'aube sur le cadran ; midi sur l'Avenue qui défile devant un mur de lumière, puis de toit en toit, puis dans les galeries ; le soir en îles ; la nuit dans la Tour à escalader avant la lumière qui monte ; minuit. Ses propres coups, esquivés au dernier moment, le blessent.
>
> **La vraie Nuit blanche** (secrète, derrière Monsieur Soleil) : le combat le plus dur et le plus rapide du jeu. Six parties, un monde chacune, avec son rendu et ses coups :
>
> | Monde | Rendu | Ce qui tombe dessus |
> |---|---|---|
> | La fin du monde | Papier sombre, soleil fendu | Des maisons et des débris qui tombent |
> | La ville d'après | Futuriste, néons et trafic | Des grilles de rayons, des rames lancées à pleine vitesse |
> | Le temps des dinosaures | Jungle et volcan | Un grand prédateur qui charge, des troupeaux, des météores, des planeurs |
> | Le dessin d'enfant | Feutre sur papier | La gomme qui efface le sol, des crayons géants |
> | Le vieux jeu | Gros pixels | Des blocs et des rangées entières |
> | Le blanc | Plus rien | Elle, et tout ce qui précède |
>
> Elle envoie le héros voler d'un bout à l'autre, se cache parmi ses reflets, bascule le monde. Dès la troisième partie, le monde attaque en même temps qu'elle. À la fin de la quatrième, elle fait semblant de mourir. Tout reste annoncé et se pare. On reprend à la partie atteinte, sauf en Cauchemar.
>
> **Monsieur Lune** : un combat calme. Deux ou trois gestes lents, puis il vient poser son menton au bord du cratère : c'est là qu'on le frappe. Le reste du temps il a la peau dure, et le frapper ne fait que l'énerver.
>
> **Le Réveil** : d'abord le balancier (une barre sur cinq), puis **la Nuit blanche**, aussi dure que Monsieur Soleil, en quatre parties. Le cadran s'abîme : entier, puis les heures tombent une à une, puis des îles à toutes les hauteurs, puis les heures en orbite, et à la fin un dernier carré. Elle passe par des failles, fend le sol, change de place quand tu clignes des yeux, et fait sonner minuit (tout y passe, sauf un rond de lumière). Quand elle charge, l'esquiver au tout dernier moment la fait tomber dans sa propre faille.
>
> Les boss finaux sont des **duels** : des pastilles sous leur barre de vie comptent les parades nettes (4 pour le balancier, 6 pour la Nuit blanche, 8 pour Monsieur Soleil) ; la dernière brise leur garde, et c'est le moment de tout donner. Un grand coup laisse à peine debout ; en Cauchemar, il tue.

Chaque biome des Terres profondes a son **boss** et son **arme légendaire**. S'y ajoutent les boss de la Ceinture, de la Bibliothèque infinie et du Noyau, et les armes des easter eggs.

---

## Règles

### Les boss
- Ils **réapparaissent** toutes les 6 heures.
- Leur **difficulté s'adapte** au nombre de joueurs présents.
- Le **butin est personnel** : chaque participant a le sien, pas besoin de se battre pour le loot.
- L'arme légendaire tombe **à coup sûr la première fois**, puis dans 20 % des cas.

### Les armes légendaires
- Chacune a un **attribut unique** et un **défaut**, pour rester équitable.
- Chacune occupe **4 points** de la capacité d'enchantement (10 au total, voir `EQUILIBRAGE.md`) : on ne peut pas en cumuler trois.
- On ne peut avoir qu'**un exemplaire de chaque**.
- Elles s'échangent entre joueurs, sauf celles du Noyau qui restent liées à leur propriétaire.
- **Faiblesse** : chaque boss a un élément qui lui fait plus mal. Venir avec les bons pouvoirs change tout.

---

## 1. Les biomes des Terres profondes

### Forêt fongique : la Mère-Mycélium
- **Lieu** : au cœur de la Cathédrale des Spores.
- **Le boss** : un organisme-champignon géant enraciné dans toute la cathédrale. Les murs eux-mêmes sont son corps.
- **Phases** :
  1. Des nuages de spores **inversent les commandes** de ceux qui les respirent.
  2. Elle fait éclore des rejetons qui bloquent les couloirs.
  3. Son cœur s'expose au plafond : il faut monter le chercher en course murale.
- **Faiblesse** : Feu.
- **Arme légendaire : Arc Lueur-des-Spores**
  - *Attribut* : les flèches plantent des champignons lumineux qui explosent en spores 3 s plus tard (sommeil et poison).
  - *Défaut* : lent à recharger ; les spores touchent aussi les alliés.

### Désert de verre : le Ver-Prisme
- **Lieu** : il surgit du sol de l'Arène des Anciens, puis poursuit le combat dans les dunes.
- **Le boss** : un ver de cristal colossal, long de plusieurs centaines de mètres.
- **Phases** :
  1. Sous le sable : seules les **vibrations** trahissent sa position. Il faut rester en mouvement.
  2. Il émerge et **réfracte la lumière** de la fausse lune en rayons laser.
  3. Il déclenche une tempête de sable et charge en ligne droite.
- **Faiblesse** : Son (le Cri sonique fissure son cristal).
- **Arme légendaire : Fusil Prisme**
  - *Attribut* : chaque tir se divise en 3 rayons en touchant une surface.
  - *Défaut* : inutilisable dans le noir complet (il lui faut de la lumière).

### Montagnes renversées : l'Astronome pendu
- **Lieu** : au sommet (en bas) de l'Observatoire inversé.
- **Le boss** : un esprit-machine qui contrôle la gravité de chaque étage de la tour.
- **Phases** :
  1. Il **retourne la gravité** de la salle toutes les 15 s.
  2. Il fait tomber des météores vers le haut.
  3. Il ouvre la coupole : le combat continue à l'extérieur de la tour, au-dessus du vide.
- **Faiblesse** : Néant (coupe ses machines).
- **Arme légendaire : Marteau de bascule**
  - *Attribut* : frapper le sol **inverse la gravité** dans 8 m pendant 3 s. Les ennemis tombent vers le ciel.
  - *Défaut* : très lourd, il ralentit les mouvements et empêche la course murale.

### Jungle de lianes : Sixgriffe
- **Lieu** : la canopée, à plus de 100 m du sol.
- **Le boss** : une reine panthère à six pattes, géante, invisible dans le feuillage.
- **Phases** :
  1. Elle **chasse** : invisible, elle frappe et disparaît.
  2. Elle appelle sa **meute**.
  3. Elle entre en **rage** : bonds de liane en liane, à toute vitesse.
- **Faiblesse** : Feu (brûler le feuillage la révèle).
- **Arme légendaire : Griffes de Sixgriffe** (gantelets)
  - *Attribut* : combos ultra rapides qui font saigner. +50 % de durée de course murale et escalade sans prise.
  - *Défaut* : très courte portée.

### Océan suspendu : la Gueule des profondeurs
- **Lieu** : au centre de la sphère d'eau, là où la lumière n'arrive plus.
- **Le boss** : un prédateur abyssal géant, attiré par la lumière. Ce n'est pas le gentil léviathan de l'easter egg.
- **Phases** :
  1. Il attire les joueurs avec un **leurre lumineux**.
  2. Il aspire l'eau (et les joueurs) vers sa gueule.
  3. Il faut monter **sur son dos** et frapper ses points faibles en tenant bon.
- **Faiblesse** : Foudre (l'eau la conduit, mais attention aux alliés).
- **Arme légendaire : Trident des marées**
  - *Attribut* : le coup chargé appelle une vague ; lancé, il revient comme un harpon et ramène ce qu'il touche.
  - *Défaut* : deux fois moins de dégâts hors de l'eau.

### Toundra de givre : le Colosse hiémal
- **Lieu** : un glacier immense, en plein blizzard.
- **Le boss** : un titan de glace haut comme un immeuble, qu'il faut **escalader**.
- **Phases** :
  1. Il marche : on s'accroche à ses jambes et on grimpe.
  2. Il se secoue et souffle le blizzard.
  3. Sur sa tête, on brise son cœur de glace pendant qu'il essaie de nous écraser.
- **Faiblesse** : Feu, Lave.
- **Arme légendaire : Hache Blizzard**
  - *Attribut* : chaque coup gèle ; le coup chargé déclenche une mini-tempête de neige.
  - *Défaut* : ses coups sont moins efficaces contre les ennemis de glace.

### Marais toxiques : la Mère-Crapaud
- **Lieu** : une mare géante au milieu d'arbres morts.
- **Le boss** : un crapaud énorme, couvert de poches de gaz.
- **Phases** :
  1. Elle crache des bulles de gaz qui flottent.
  2. Elle plonge et empoisonne l'eau.
  3. Elle gonfle : il faut **enflammer son gaz** (feu, étincelle) pour la faire exploser de l'intérieur.
- **Faiblesse** : Feu (c'est la physique : gaz + flamme).
- **Arme légendaire : Pistolet Miasme**
  - *Attribut* : le premier tir laisse un nuage de gaz ; le second l'enflamme en explosion.
  - *Défaut* : le gaz se moque de qui est dedans, toi compris.

### Forge volcanique : le Forgeron de basalte
- **Lieu** : au fond de la Forge engloutie.
- **Le boss** : un golem de roche géant qui forge encore, au marteau, au bord d'une coulée de lave.
- **Phases** :
  1. Il frappe l'enclume : ondes de choc et éclats de métal en fusion.
  2. Il ouvre les vannes : la lave monte dans la salle.
  3. Son armure fond : son cœur de magma est exposé.
- **Faiblesse** : Eau, Glace (la roche chaude se fend au contact du froid).
- **Arme légendaire : Épée Fournaise**
  - *Attribut* : chauffe à chaque coup jusqu'au blanc. Elle fait fondre les armures et les blindages.
  - *Défaut* : si elle surchauffe, elle brûle aussi son porteur.

### Prairies de lumière : l'Étalon d'aurore
- **Lieu** : une colline baignée de lumière, sous le cœur lumineux.
- **Le boss** : un cheval céleste géant. C'est un **combat d'honneur**, en duel.
- **Phases** :
  1. Il charge en laissant des traînées de lumière.
  2. Il s'élève dans les airs.
  3. Il ralentit le temps autour de lui.
- **Particularité** : si on le vainc **sans l'achever**, il devient une **monture** (et on gagne de l'honneur, voir `REPUTATION.md`).
- **Faiblesse** : Ombre.
- **Arme légendaire : Lance d'aurore**
  - *Attribut* : lancée, elle revient en laissant une traînée de lumière qui aveugle les ennemis.
  - *Défaut* : elle perd sa lumière la nuit et dans le noir.

### Ruines anciennes : le Gardien-Prime
- **Lieu** : au cœur de la Citadelle de l'Architecte.
- **Le boss** : le plus grand robot gardien de l'ancienne civilisation, qui **réorganise l'arène** pendant le combat.
- **Phases** :
  1. Des murs et des plateformes bougent sans cesse.
  2. Il appelle des tourelles et des drones.
  3. Il fusionne avec la salle elle-même.
- **Faiblesse** : IEM, Foudre.
- **Arme légendaire : Canon des Anciens**
  - *Attribut* : deux modes, rafale ou rayon chargé qui désintègre.
  - *Défaut* : énorme et lourd ; pas de sprint en le portant.

---

## 2. Les autres zones

### La Ceinture : l'Usine-Mère
- **Lieu** : la plus grande usine automatique de la Ceinture.
- **Le boss** : une usine vivante qui **fabrique des robots en plein combat**. Il faut la démonter morceau par morceau.
- **Faiblesse** : IEM, Rouille, Acide.
- **Arme légendaire : Gantelet d'assemblage**
  - *Attribut* : fabrique une tourelle ou un mur à la volée avec la ferraille autour.
  - *Défaut* : inutile sans ferraille à proximité.

### La Bibliothèque infinie : le Bibliothécaire
- **Lieu** : la salle centrale, sous la Cité d'Envers.
- **Le boss** : une créature faite de pages, qui **vole les sorts** écrits dans les grimoires des joueurs et les retourne contre eux.
- **Faiblesse** : Feu (mais brûler la bibliothèque détruit aussi les pages rares à récupérer).
- **Arme légendaire : Grimoire vivant**
  - *Attribut* : +2 pages de grimoire ; il peut relancer une fois le dernier sort lancé.
  - *Défaut* : il **lit à voix haute**, ce qui révèle ta position.

### Le Noyau : les trois boss mondiaux
Ils ne se battent qu'à plusieurs, pendant les événements de serveur. Leurs armes restent liées à leur propriétaire.

| Boss | Le combat | Arme légendaire | Attribut | Défaut |
|---|---|---|---|---|
| **Le Dévoreur** | Un ver colossal qui creuse à travers les îles ; on le combat en le poursuivant dans ses tunnels. | **Croc du Dévoreur** (épée) | Creuse à travers le terrain : on peut traverser une colline en la découpant. | Lente entre deux coups. |
| **L'Architecte** | L'IA de l'ancienne civilisation, qui reconstruit le champ de bataille en temps réel. | **Compas de l'Architecte** | Remodèle le terrain et les constructions instantanément, en combat comme en construction. | Long temps de recharge. |
| **La Reine-Spore** | Une forêt vivante entière, avec des racines qui traversent tout le Noyau. | **Couronne de la Reine** (accessoire) | Contrôle les plantes : lianes, murs de racines, arbres qui frappent. | Sans effet loin de la végétation. |

---

## 3. Armes légendaires des easter eggs

| Arme | Où | Attribut |
|---|---|---|
| **Katana en peau de dragon** | La tour radio, la nuit (Surface) | *Souffle du dragon* : les coups chargés envoient une vague de feu en forme de dragon. |
| **Lame de lune** | Le Palais blanc, sur le 1er Gardien (Envers) | Frappes si rapides qu'elles touchent avant qu'on ne les voie ; un dash à chaque coup réussi. |
| **Sabre du capitaine** | Le navire fantôme, pendant une tempête (Surface) | Invoque deux marins fantômes pendant 20 s. |
| **Éclat de reflet** | La Ville-Miroir, sur ton propre reflet (Envers) | Copie pour 10 s le dernier pouvoir lancé contre toi. |
