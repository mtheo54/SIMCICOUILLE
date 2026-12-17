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

## 5. Limites par zone

La puissance autorisée dépend de l'endroit (détails des zones dans `MONDE.md`).

| Zone | Niveau max des pouvoirs | Combat entre joueurs | Destruction |
|---|---|---|---|
| Ta parcelle (surface) | 3 | Non, sauf invités qui acceptent | Toi seul touches à tes constructions |
| Ville commune (surface) | 3, sans dégâts aux constructions | Désactivé par défaut ; activé si tu lèves ton drapeau JcJ, pendant un braquage ou une arrestation | Aucune sur les biens des joueurs |
| Cité d'Envers (souterrain) | 4 | Seulement dans les arènes | Aucune |
| Les Fosses (arènes) | Selon la division, de 2 à 6 | Oui | L'arène se répare après chaque combat |
| La Ceinture | 6 | Oui | Décor destructible, régénéré |
| Terres profondes | 8 | Oui | Terrain modifiable, régénéré |
| Le Noyau | 10, lors d'événements de serveur | Oui | Tout |

Conséquence : **les nukes et les pouvoirs de niveau 7 à 10 n'existent que dans les profondeurs de l'Envers**. La surface reste un endroit calme où chacun construit tranquille.

---

## 6. Combats équitables

- **Indice de puissance** : un chiffre calculé à partir des niveaux et de l'équipement. Il sert à classer les joueurs en **divisions** dans les arènes.
- **Mode équitable** : une option d'arène qui ramène tout le monde aux mêmes statistiques. Seul le talent compte.
- **Protection des nouveaux** : pendant les 10 premières heures, on ne peut pas être attaqué en dehors des arènes.
- **Mort** :
  - En surface : on réapparaît à l'hôpital.
  - Dans l'Envers : on perd une partie de l'argent qu'on a sur soi, jamais son équipement.
  - En arène : on ne perd que ses paris.
