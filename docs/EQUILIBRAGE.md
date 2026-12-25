# Équilibrage : que personne ne soit cheaté

Objectif : **tout le monde est à égalité**. La magie et la science ne sont pas plus fortes que les autres spécialités : elles sont plus **polyvalentes**, mais plus **longues à maîtriser** et plus **lentes à mettre en place**. La puissance se gagne en jouant et en s'entraînant, jamais en choisissant la bonne case au départ.

---

## 1. Le grimoire du Magicien

Une fusion magique, ce n'est pas un bouton : c'est une **recette écrite à la main** dans un grimoire.

### Maîtrise des éléments
- Chaque élément a une **maîtrise de 0 à 100**, propre à chaque joueur.
- Elle monte en **utilisant** l'élément et en s'**entraînant** à l'Académie (cibles, parcours, duels d'entraînement, méditation).
- Pour écrire une fusion de niveau *n*, il faut une maîtrise d'au moins **10 × *n*** dans **chacun des deux ingrédients**. Exemple : une fusion de niveau 5 demande 50 dans les deux.
- Un élément fusionné a sa propre maîtrise, qui part de zéro. Pour atteindre le niveau 10, il faut donc avoir **pratiqué chaque étape de la chaîne** : impossible de sauter des marches.
- La maîtrise ne baisse jamais, pour ne pas pénaliser ceux qui jouent peu.

### Écrire une page
1. **Encre** : chaque page demande une encre élémentaire, fabriquée avec des ressources (les plus rares viennent des profondeurs de l'Envers, voir `MONDE.md`).
2. **Tracé des runes** : un mini-jeu où l'on trace à la souris les glyphes de chaque ingrédient, dans l'ordre. Plus le niveau est haut, plus il y a de glyphes et moins il y a de temps.
3. **Qualité** : la précision du tracé donne la puissance du sort, entre 60 % et 110 %.
4. **Échec** : la page brûle et l'encre est perdue. La page redevient utilisable après 24 h.

### Pages limitées
- **6 pages au départ**, puis une de plus tous les 2 niveaux de Magicien, soit **16 au niveau 20**.
- Une page = un sort prêt à lancer. Il faut **choisir son jeu de sorts** : personne ne peut tout avoir.
- Effacer une page prend 10 minutes.

### Du brouillon à la maîtrise
- Un sort qui vient d'être écrit est un **brouillon** : incantation deux fois plus longue et 20 % de chances de rater.
- Après **50 lancers réussis**, il est **maîtrisé** et perd ces malus.

### Recettes
- Acheter ou apprendre une recette d'un autre joueur fait gagner du temps de recherche.
- Mais la maîtrise reste obligatoire pour l'écrire.

---

## 2. Le carnet de labo du Scientifique

Même logique, version science :
- **Maîtrise** de 0 à 100 par élément scientifique, avec les mêmes seuils (10 × niveau).
- **Plans** : 6 au départ, 16 au niveau 20. Un plan = un gadget ou un pouvoir prêt.
- **Fabrication** : un mini-jeu selon le domaine (relier un circuit, doser des produits, assembler des pièces) qui donne la qualité, entre 60 % et 110 %. Les matériaux sont consommés.
- **Prototypes** : les 10 premières utilisations peuvent tomber en panne (15 % de chances). Ensuite l'objet est **fiabilisé**.
- **Charges** : les gadgets ont un nombre d'utilisations et se rechargent au labo ou avec des batteries.

Le **Technomancien** (Magicien + Scientifique) a un **seul livre partagé** pour la magie et la science : il ne cumule pas les pages des deux.

---

## 3. Limites pour tout le monde

### Coût et rythme
- **Mana / énergie** : le coût double à chaque niveau, et la jauge se recharge lentement.
- **Temps de recharge** : plus le pouvoir est haut, plus il est long à revenir.
- **Fatigue** : relancer le même pouvoir en boucle le rend moins efficace (−15 % par lancer rapproché, effacé après 30 s de pause). Il faut varier.

### Les autres voient venir
- **Incantation visible** : les gros pouvoirs ont une préparation visible par tous (cercle au sol, lumière, bruit) et durent plus longtemps à lancer.
- **Interruption** : être touché pendant l'incantation l'annule.

### Tout a un contre
| Pouvoir | Contre |
|---|---|
| Feu, Lave, Napalm | Eau, Glace, vêtement Ignifugé |
| Eau, Marée | Terre, Glace (gèle la vague), Bâtisseur (murs) |
| Foudre, Électronique | Terre, attribut Isolant, IEM |
| Illusions, invisibilité | Lumière (Révélation), Scanner, Police scientifique |
| Ombre, Néant | Lumière, Sacré |
| Drones, robots, véhicules high-tech | IEM, Piratage, Choc IEM |
| Poison, virus, radiations | Médecin (vaccins), combinaison NBC |
| Contrôle de l'esprit | Sacré, attribut Ancrage, Inquisiteur |
| Toute la magie | Néant (Silence, Contresort), menottes anti-magie de l'Inquisiteur |
| Toute la science | IEM, Inquisiteur, Démineur pour les bombes |

### Équipement plafonné
- Chaque personnage a une **capacité d'enchantement de 10 points**.
- Un attribut de niveau *n* coûte *n* points. On ne peut pas empiler 3 attributs de niveau 8.

### Parchemins et gadgets pour les autres spécialités
- Ils peuvent être utilisés **jusqu'au niveau 4**, à **70 % de puissance** (avec l'affinité de la spécialité : 90 %).
- Ils sont à **usage unique**.

---

## 4. Égalité entre les spécialités

- **Même budget de puissance** : à niveau égal, l'impact d'une spécialité dans son domaine est comparable. Par exemple, une boule de feu de Magicien niveau 10 fait à peu près autant de dégâts qu'une rafale de Combattant niveau 10. Le Magicien est plus polyvalent, le Combattant plus rapide et plus régulier.
- **Ultimes équivalents** : chaque spécialité a une compétence de niveau 20 au même poids (Archimage, Génie, Commando, Parrain, Commissaire, Magnat…).
- **Bonus de duo** : aucun ne donne de puissance brute en plus. Ils ouvrent un **style de jeu** (voir `SPECIALITES.md`).
- **Ajustement continu** : le serveur note les taux de victoire en arène par spécialité. Tous les chiffres (dégâts, coûts, recharges) sont dans un seul fichier de réglages que les admins ajustent.
- **Aucun pouvoir à acheter avec de l'argent réel.**

---

## 5. Tout est permis partout, mais avec des conséquences

**Tous les pouvoirs, de tous les niveaux, sont utilisables partout**, Surface comprise. Leurs effets suivent une **physique réaliste** (voir `MAGIE.md`) : un incendie se propage, une explosion souffle les vitres, une nuke rase réellement un quartier.

L'équilibre ne vient pas d'interdictions, mais de quatre choses :

1. **Le coût** : il faut des semaines de maîtrise, de l'encre rare, du mana stocké et de la préparation pour les gros niveaux (voir sections 1 à 3). Une nuke ne se lance pas sur un coup de tête.
2. **La préparation visible** : à partir du niveau 7, le serveur entier voit le rituel ou l'assemblage sur la carte, avec un compte à rebours. On peut venir l'interrompre ou le désamorcer.
3. **Les conséquences** (voir `REPUTATION.md`) :

| Lieu | Qui réagit | Ce que ça coûte |
|---|---|---|
| Ta parcelle | Personne | Rien, c'est chez toi. |
| Ville commune | Police, puis armée pour les grosses destructions | Grosse prime, honneur en chute, factions Habitants et Commerçants hostiles. |
| Cité d'Envers | Milice de la Cité | Bannissement temporaire de la Cité, prime locale. |
| Ceinture, Terres profondes, Noyau | Personne (les Gardes forestiers seulement pour la faune) | Rien, sauf si on vise d'autres joueurs ou leurs avant-postes. |

4. **La protection des constructions** :
   - Les **parcelles** des joueurs ont une sauvegarde automatique. Après une catastrophe, elles reviennent à leur dernier état en quelques minutes : on voit les dégâts, mais personne ne perd son travail.
   - La **ville commune** est reconstruite par des chantiers PNJ. Les ruines restent visibles un moment, comme dans la réalité.
   - Les **avant-postes** de l'Envers ne sont pas protégés : c'est le risque de vivre en bas.

### Joueurs pris dans une explosion
- Les dégâts de zone touchent **tout le monde**, c'est la physique.
- Tuer ainsi un joueur qui n'a pas levé son drapeau JcJ coûte **très cher** en honneur et en prime.
- La victime ne perd rien : ni argent, ni objet.
- Les nouveaux joueurs (10 premières heures) réapparaissent instantanément, avec leur parcelle restaurée.

### Arènes
Les Fosses ont **leurs propres règles** : chaque division fixe un niveau maximum de pouvoirs (de 2 à 6) et l'arène se répare après chaque combat.

## Rythme de la progression (24/12/2026 au soir)
Le créateur a atteint le premier dragon en 15 à 20 minutes : beaucoup trop vite. Il veut qu'on soit obligé de prendre des niveaux et de faire des missions.

- Passer du niveau n au suivant demande `140 × n^1,65` points par classe (avant : `60 × n^1,4`), et les gemmes des monstres rapportent trois fois moins (`Specialites.xp_requise`, `Menaces.gemme`).
- Une mission rapporte environ un quart de niveau dans chaque classe (`Missions._xp`) : c'est le chemin le plus rapide.
- Chaque grand boss demande son niveau et des missions rendues (`Arene.MISSIONS`) :

| Boss | Niveau | Missions |
|---|---|---|
| Grosh | 4 | 2 |
| Le Vieux Chêne | 6 | 4 |
| L'Hydre | 8 | 6 |
| Le Ver | 10 | 7 |
| Le Yéti | 12 | 8 |
| Kaitaï-09 | 13 | 9 |
| Kitsune | 14 | 10 |
| Kokuryū | 18 | 12 |
| Tetsuryū | 20 | 14 |
| Le Réveil | 22 | 16 |

Temps estimé par calcul (2 à 5 monstres par minute, 4 à 6 minutes par mission, en suivant l'histoire), **pas encore vérifié par un vrai joueur** : Grosh vers 17 à 33 min, l'Hydre vers 50 à 65 min, Kokuryū vers 1 h 45 à 2 h 30, le Réveil vers 2 h 10 à 3 h 10.

**Niveau maximal** (20 dans les deux classes, par le même calcul, le 25/12/2026) : il reste environ neuf niveaux par classe après l'histoire, à trois dixièmes de niveau par contrat de cinq minutes, soit 2 h 30 à 3 h de plus. Donc **5 à 6 h pour un duo au maximum**, en Normale. Les quatorze classes au maximum : plutôt 30 à 40 h (environ 5 h par duo). Avec les étoiles, les mines, les armes et les formules en plus, personne n'a mesuré.

## Les classes face aux dragons (24/12/2026 au soir)
Part de la vie du dragon enlevée en un duel de 24 s, par un pilote automatique qui vise parfaitement (héros 10 + 10, maîtrise 5). Un vrai joueur fera moins. Un duel ne peut pas dépasser 24 % (`PART_DUEL`).

| Classe | Kokuryū avant | Kokuryū après | Tetsuryū avant | Tetsuryū après |
|---|---|---|---|---|
| Samouraï | 5,8 % | 15,7 % | 5,3 % | 11,0 % |
| Ingénieur | 1,1 % | 12,8 % | 2,6 % | 9,6 % |
| Bâtisseur | 5,4 % | 14,8 % | 4,8 % | 10,7 % |
| Combattant | 3,1 % | 13,7 % | 3,2 % | 14,2 % |
| Médecin | 3,1 % | 14,4 % | 3,5 % | 10,7 % |
| Athlète | 2,8 % | 13,6 % | 3,0 % | 11,7 % |
| Artiste | 2,2 % | 11,8 % | 2,2 % | 8,5 % |
| Policier | 0,4 % | 12,2 % | 2,4 % | 7,8 % |
| Scientifique | 7,9 % | 9,7 % | 7,5 % | 10,5 % |
| Pilote | 4,5 % | 5,5 % | 7,5 % | 6,1 % |
| Hors-la-loi | 12,5 % | 15,6 % | 12,4 % | 17,0 % |
| Survivaliste | 7,8 % | 7,2 % | 5,3 % | 7,4 % |

Les mesures varient d'un essai à l'autre. Entre « avant » et « après », le pilote a aussi appris à bouger. Pour régler : `MuseauGeant.MELEE`, `COINCE`, la part de `renvoyer_ecaille`.

## Mesures du 24/12/2026 (boss de duel, héros 26 + 26, 526 PV)
Un pilote automatique frappe sans arrêt, pare une attaque sur deux et n'esquive jamais. Un vrai joueur frappe moins et esquive plus.

| Combat | Classe | Temps pour le battre | Vies perdues par minute |
|---|---|---|---|
| Le Réveil | Samouraï (20 + 20) | 2,9 min | 2,4 |

**Boss finaux** : combat entier, estimé à partir de leur perte de vie pendant 45 secondes de jeu automatique (héros au niveau maximum, 92 % des attaques parées, aucune esquive, aucun saut). Aucun humain ne les a encore joués jusqu'au bout.

| Combat | Durée estimée du combat entier | Durée au plus vite |
|---|---|---|
| Monsieur Soleil (samouraï) | 30 à 55 min selon la partie | 30 min |
| Le Réveil et la Nuit blanche (samouraï) | 10 à 25 min selon la partie | 13 min 30 |
| Le Réveil et la Nuit blanche (magicien) | environ 10 min | 13 min 30 |
| La vraie Nuit blanche (samouraï, 90 % de parades) | 13 à 40 min selon la partie, parfois bien plus | 15 min |

Les lignes « Le Réveil et la Nuit blanche » datent d'avant le 25/12/2026. Depuis, elle n'a plus que deux parties et se bat en 200 secondes au plus vite (`BossReveil.DUREE`), plus le balancier. À remesurer.

Certaines estimations passent sous le minimum : la mesure est courte, et une garde brisée laisse passer 1,7 fois plus. Leur vie ne peut pas descendre plus vite que `DUREE`, quoi qu'on leur inflige (`BossDuel.debit`).
Un grand coup enlève 55, 88, 97 ou 108 % de la vie selon la difficulté ; un petit, 18, 30, 40 ou 50 % (`BossDuel.GRAND`, `PETIT`). Le pilote perd environ 3 à 5 vies par minute contre la Nuit blanche. On reprend au début de la partie atteinte, sauf en Cauchemar.

**La vraie Nuit blanche** a été mesurée une minute par partie : 4 à 9 vies perdues par minute, contre 5 à 12 pour la première Nuit blanche dans les mêmes conditions. Les dégâts du pilote vont de 0 à 550 par seconde d'un essai à l'autre : la mesure est trop bruitée pour dire laquelle des deux est la plus dure. Elle est plus rapide et le décor attaque aussi, mais seul un vrai joueur tranchera. Pour régler : `BossNuit.ALLURES` (vitesse), `_renfort` (coups du décor), et sa fiche dans `boss.gd` (vie, dégâts).

## 6. Combats équitables

- **Indice de puissance** : un chiffre calculé à partir des niveaux et de l'équipement. Il sert à classer les joueurs en **divisions** dans les arènes.
- **Mode équitable** : une option d'arène qui ramène tout le monde aux mêmes statistiques. Seul le talent compte.
- **Protection des nouveaux** : pendant les 10 premières heures, on ne peut pas être attaqué en dehors des arènes.
- **Mort** :
  - En surface : on réapparaît à l'hôpital.
  - Dans l'Envers : on perd une partie de l'argent qu'on a sur soi, jamais son équipement.
  - En arène : on ne perd que ses paris.
