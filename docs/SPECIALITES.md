# Spécialités

À sa **première connexion**, chaque joueur choisit **deux spécialités différentes** parmi les 15. Ce duo lui donne un **titre** (par exemple Magicien + Scientifique = Technomancien) et un **bonus de duo**.

Tout le monde peut conduire, tirer, construire un peu et utiliser des objets magiques ou scientifiques simples. Les spécialités donnent :
- des **bonus** ;
- des **compétences exclusives** ;
- l'accès au **haut de gamme** de chaque domaine.

Le serveur a donc besoin de tous les profils, et les joueurs ont intérêt à s'entraider et à commercer entre eux.

---

## 1. Règles générales

### Progression
- Chaque spécialité a son propre **niveau, de 1 à 20**. On gagne de l'expérience en faisant les actions de la spécialité : soigner pour le Médecin, construire pour le Bâtisseur, etc.
- Une nouvelle compétence se débloque aux niveaux **1, 5, 10, 15 et 20**.

### Vie et mana selon la spécialité (implanté dans l'arène Godot, `scripts/arene/specialites.gd`)
Chaque niveau de chaque spécialité ajoute de la vie (PV) et de la mana :

| Spécialité | PV par niveau | Mana par niveau | Bonus |
|---|---|---|---|
| Magicien | +3 | +12 | +50 % de mana, sorts 30 % plus puissants (×2 au rang 1, ×1,3 dès le rang 5) |
| Scientifique | +4 | +9 | |
| Ingénieur | +5 | +5 | |
| Bâtisseur | +7 | +3 | |
| Combattant | +10 | +2 | +20 % de vie |
| Pilote | +5 | +3 | |
| Médecin | +6 | +7 | |
| Hors-la-loi | +6 | +4 | |
| Policier | +8 | +3 | |
| Entrepreneur | +4 | +4 | |
| Survivaliste | +9 | +3 | |
| Artiste | +4 | +8 | |
| Athlète | +8 | +2 | +25 % de vitesse |
| Samouraï | +7 | +3 | son katana tranche l'air à chaque coup |
| FURRY | +7 | +4 | le premier coup simple dans les 2 s après un dash inflige 50 % de dégâts en plus |

- **Vie maximale** = 100 + somme des (PV par niveau × niveau) des deux spécialités, puis le bonus.
- **Mana maximale** = 40 + somme des (mana par niveau × niveau), puis le bonus ; elle remonte de 4 + 2,5 % du maximum par seconde.
- **Coût d'un sort** = 8 × niveau^1,25 (8 au niveau 1, 75 au niveau 6, 142 au niveau 10), 30 % de moins si son élément est une affinité.
- Exemples au niveau 10 + 10 : Magicien + Scientifique (Technomancien) ≈ 170 PV et 375 mana ; Combattant + Athlète (Gladiateur) ≈ 336 PV et 80 mana.
- L'expérience gagnée en battant des adversaires est partagée entre les deux spécialités ; chaque montée de niveau remplit la vie.

### Sorts et armes (dans le jeu depuis le 24/12/2026)
- **Les sorts sont réservés au magicien.** Un duo qui a le magicien (en première ou en deuxième classe) lance des sorts ; les autres se battent avec leurs armes, trois par classe, et leurs techniques.
- Chaque classe a **une famille d'armes qui évolue** en s'en servant, en cinq formes : l'athlète passe des gants de boxe aux gantelets divins, le samouraï du sabre de bois au Tranche-monde.
- **L'atelier d'armes** marche comme la Forge, avec le noyau au centre : un cœur (l'élément), une technique, puis des pièces autour. Le **scientifique** fabrique des armes légendaires sans parchemin.
- Sorts, techniques et talents ont tous un **temps de recharge**. Le mode développeur peut l'enlever.

### FURRY · n° 13

Choisis **FURRY** dans le menu des héros ou sur la fiche **I**. En première classe, le chat porte le maillot 13. Utilise une direction au double saut pour déclencher son **Bond félin**. Les deux griffes évoluent avec la maîtrise et commencent avec la technique **Percée**. À l’atelier, leur plan légendaire donne **La treizième griffe**.

**Neuf vies** touche les ennemis à 8 m et rend 3 % des PV maximum par cible, jusqu’à 9 % avant bonus de soin. Il faut une cible pour dépenser la charge. La recharge initiale dure 16 s. Utilise **T** en première classe, **G** en seconde. Le duo avec le magicien s’appelle **Chat de lune**.

### Changer de spécialité
- **Gratuit une fois** pendant la première semaine.
- Ensuite, il faut réussir une quête difficile, et la spécialité abandonnée retombe au niveau 1.

### Écran de choix
- 15 cartes dans la fiche de personnage (I).
- Dès qu'on en sélectionne deux, le titre du duo s'affiche.
- On passe ensuite au créateur de personnage.

### Accès à la magie et à la science
| Profil | Fusions magiques | Fusions scientifiques | Fusions hybrides (magie + science) |
|---|---|---|---|
| Magicien | jusqu'au niveau 10 | jusqu'au niveau 2 | jusqu'au niveau 5 |
| Scientifique | jusqu'au niveau 2 | jusqu'au niveau 10 | jusqu'au niveau 5 |
| Magicien + Scientifique (Technomancien) | jusqu'au niveau 10 | jusqu'au niveau 10 | jusqu'au niveau 10, mais un seul livre partagé |
| Autres spécialités | aucune fusion | aucune fusion | aucune fusion |

Le **niveau maximum de fusion** augmente avec le niveau de spécialité : 3 au départ, 5 au niveau 5, 7 au niveau 10, 9 au niveau 15, 10 au niveau 20. Il faut aussi la **maîtrise** des éléments, gagnée à l'entraînement, et écrire chaque fusion dans son grimoire ou son carnet de labo (voir `EQUILIBRAGE.md`).

Les autres spécialités ne fusionnent pas, mais elles utilisent les **parchemins** (magie) et les **gadgets** (science) fabriqués par les Magiciens et les Scientifiques, jusqu'au niveau 4, à usage unique et à puissance réduite. Ça crée un vrai commerce entre joueurs.

Une **fusion à deux** est possible : un Magicien et un Scientifique se retrouvent à un autel ou un laboratoire pour faire ensemble une fusion hybride au-delà du niveau 5.

### Affinités
Chaque spécialité a des **éléments d'affinité**. Les pouvoirs et attributs de ces éléments coûtent **30 % de mana en moins** et sont **20 % plus puissants** pour elle, même lancés depuis un parchemin ou un gadget.

---

## 2. Les 13 spécialités

### 1. Magicien
*Maître des éléments magiques.*
- **Passif** : +50 % de mana, sorts 30 % plus puissants ; les fusions magiques se préparent deux fois plus vite.
- **Niv. 1 · Grimoire** : carnet de recettes avec des indices sur les fusions pas encore découvertes.
- **Niv. 5 · Enchanteur** : peut incruster des éléments dans l'équipement des autres joueurs, et se faire payer pour ça.
- **Niv. 10 · Double incantation** : lance deux sorts en même temps.
- **Niv. 15 · Cercle rituel** : trace un autel où qu'il soit, ce qui sert de catalyseur pour les niveaux 4 à 6.
- **Niv. 20 · Archimage** : un sort gratuit par jour, quel que soit son niveau, dans la limite des règles du serveur.
- **Départ** : bague de mana, parchemins de Feu, d'Eau et d'Air.
- **Affinités** : Feu, Eau, Terre, Air, Lumière, Ombre.

### 2. Scientifique
*Chercheur, chimiste et physicien.*
- **Passif** : les fusions scientifiques se préparent deux fois plus vite ; voit les traits chiffrés de tous les éléments.
- **Niv. 1 · Labo portable** : petite valise-laboratoire qu'on peut poser n'importe où.
- **Niv. 5 · Gadgets** : fabrique des gadgets à usage unique et les vend aux autres joueurs.
- **Niv. 10 · Recherche** : analyse un objet ou un lieu pour découvrir une recette.
- **Niv. 15 · Centrale** : construit un laboratoire fixe ou un réacteur, qui sert de site spécial pour les niveaux 7 et 8.
- **Niv. 20 · Génie** : une fois par jour, une fusion monte d'un niveau gratuitement.
- **Départ** : blouse, scanner, valise de chimie.
- **Affinités** : Atome, Molécule, Circuit, Cellule, Engrenage.

### 3. Ingénieur
*Mécanique, véhicules et constructions en bac à sable.*
- **Passif** : répare deux fois plus vite ; peut poser deux fois plus d'objets en mode bac à sable.
- **Niv. 1 · Réparation** : répare véhicules, machines et objets cassés.
- **Niv. 5 · Préparation** : règle moteur, boîte de vitesses, suspensions, pneus et poids des véhicules.
- **Niv. 10 · Câblage** : relie capteurs, boutons, moteurs et portes pour fabriquer des machines.
- **Niv. 15 · Sur mesure** : assemble un véhicule pièce par pièce, le sauvegarde et le partage.
- **Niv. 20 · Méga-machine** : constructions animées géantes (grues, robots marcheurs, avions faits maison).
- **Départ** : clé à molette, caisse à outils, pick-up.
- **Affinités** : Engrenage, Métal, Moteur, Robot.

### 4. Bâtisseur
*Construire, aménager et faire tourner la ville.*
- **Passif** : construire coûte 25 % moins cher et va deux fois plus vite.
- **Niv. 1 · Plans** : pose des bâtiments, des routes et des réseaux.
- **Niv. 5 · Terraformage** : collines, rivières, lacs et falaises.
- **Niv. 10 · Urbaniste** : zones, services publics, transports en commun, gestion du trafic.
- **Niv. 15 · Grands travaux** : gratte-ciel, ponts suspendus, stades, aéroport, port.
- **Niv. 20 · Maire** : peut se présenter aux élections et gérer les impôts et les lois d'une ville.
- **Départ** : casque de chantier, une parcelle, camion-benne.
- **Affinités** : Terre, Béton, Nanoforge.

### 5. Combattant
*Armes, tactique et survie au combat.*
- **Passif** : +20 % de vie ; moins de recul ; recharge plus rapide.
- **Niv. 1 · Maniement** : bonus de précision avec toutes les armes.
- **Niv. 5 · Couverture** : se coller aux murs, tirer à l'aveugle, faire des roulades.
- **Niv. 10 · Sang-froid** : le temps ralentit un peu quand on vise.
- **Niv. 15 · Armurier** : modifie les armes (silencieux, lunettes, chargeurs, crosses).
- **Niv. 20 · Commando** : appelle un largage de munitions et d'armure.
- **Départ** : pistolet, gilet pare-balles léger.
- **Affinités** : Métal, Explosion, Acide.

### 6. Pilote
*Tout ce qui roule, vole ou flotte.*
- **Passif** : meilleure adhérence ; peut sauter d'un véhicule en marche sans se blesser.
- **Niv. 1 · Conduite sportive** : dérapage contrôlé, meilleur frein à main.
- **Niv. 5 · Cascadeur** : sauts, tonneaux et atterrissages qui abîment beaucoup moins le véhicule.
- **Niv. 10 · Aviation** : hélicoptères, avions et bateaux rapides.
- **Niv. 15 · Poursuite** : tirer en conduisant, manœuvre pour faire partir une voiture en tête-à-queue.
- **Niv. 20 · As** : ralenti en conduite, plus un véhicule de légende unique.
- **Départ** : voiture de sport d'occasion, lunettes de pilote.
- **Affinités** : Air, Vélocité, Carburant, Moteur.

### 7. Médecin
*Soigner, réanimer et immuniser.*
- **Passif** : soigne deux fois mieux ; voit la vie de tout le monde.
- **Niv. 1 · Premiers secours** : soigne les blessures et les brûlures.
- **Niv. 5 · Réanimation** : relève un joueur à terre (sinon il réapparaît à l'hôpital).
- **Niv. 10 · Chirurgie** : pose des implants et fait des mutations contrôlées.
- **Niv. 15 · Vaccins** : immunise contre les virus, la peste et les radiations.
- **Niv. 20 · Miracle** : relève tout le monde dans un rayon de 30 m.
- **Départ** : trousse de soins, accès aux ambulances.
- **Affinités** : Vie, Cellule, Sérum, Sacré.

### 8. Hors-la-loi
*Braquages, vols et marché noir.*
- **Passif** : le niveau de recherche baisse plus vite ; −20 % sur les prix du marché noir.
- **Niv. 1 · Crochetage** : ouvre les portes et les voitures plus vite et sans alarme.
- **Niv. 5 · Braquage** : prépare des braquages en équipe (repérage, plans, rôles).
- **Niv. 10 · Marché noir** : achète et revend des objets volés, des armes illégales et des éléments rares.
- **Niv. 15 · Planque** : repaire secret et garage pour maquiller les voitures volées.
- **Niv. 20 · Parrain** : dirige une organisation avec territoires, revenus et lieutenants.
- **Départ** : pied-de-biche, cagoule, petit pistolet.
- **Affinités** : Ombre, Brume, Piratage, Furtif.

### 9. Policier
*Faire respecter la loi sur le serveur.*
- **Passif** : accès au commissariat, à l'armurerie et aux véhicules de police ; voit les joueurs recherchés sur la carte.
- **Niv. 1 · Arrestation** : menottes et cellule. Arrêter rapporte plus que tuer.
- **Niv. 5 · Enquête** : scènes de crime, indices, traces laissées par la magie et la science.
- **Niv. 10 · Renforts** : barrages, unités de police et hélicoptère.
- **Niv. 15 · Intervention** : unité d'élite, blindé, boucliers, et déminage des bombes.
- **Niv. 20 · Commissaire** : gère la police, les primes et les mandats.
- **Règle** : un policier qui commet un crime perd son badge pendant un moment.
- **Départ** : uniforme, matraque, pistolet de service, voiture de patrouille.
- **Affinités** : Lumière, Sacré, Radio, Circuit.

### 10. Entrepreneur
*Commerce, immobilier et économie du serveur.*
- **Passif** : +20 % de revenus ; −10 % sur les achats.
- **Niv. 1 · Commerce** : ouvre une boutique, fixe ses prix et vend les créations des autres joueurs.
- **Niv. 5 · Immobilier** : achète, loue et revend des bâtiments.
- **Niv. 10 · Employés** : embauche des PNJ ou des joueurs et leur verse un salaire.
- **Niv. 15 · Bourse** : actions des entreprises du serveur, qui montent ou baissent selon l'activité réelle.
- **Niv. 20 · Magnat** : chaînes de magasins, usines et banque privée qui prête aux joueurs.
- **Départ** : costume, téléphone pro, plus d'argent au départ.
- **Affinités** : Métal, Processeur, Toucher d'or.

### 11. Survivaliste
*Nature, chasse et récolte des ressources rares.*
- **Passif** : les animaux n'attaquent pas en premier ; récolte deux fois plus de ressources.
- **Niv. 1 · Chasse et pêche** : dans les forêts, les montagnes et en mer.
- **Niv. 5 · Pistage** : suit les traces de pas, de pneus et de sang.
- **Niv. 10 · Apprivoisement** : compagnon animal (chien, cheval, aigle).
- **Niv. 15 · Camp** : base mobile hors de la ville, pour exploiter bois, minerais, uranium et cristaux de mana.
- **Niv. 20 · Roi de la nature** : apprivoise les créatures légendaires.
- **Rôle dans l'économie** : c'est le principal fournisseur des matières premières que les Magiciens et les Scientifiques achètent.
- **Départ** : couteau, fusil de chasse, quad.
- **Affinités** : Nature, Terre, Eau, Pollen.

### 12. Artiste
*Mode, peinture, musique et décoration.*
- **Passif** : ses créations se vendent ; les PNJ donnent des pourboires.
- **Niv. 1 · Mode** : crée des vêtements et des tatouages.
- **Niv. 5 · Graffiti** : tags et fresques qui restent sur les murs, peinture de voitures.
- **Niv. 10 · Musique** : instruments, concerts, radio du serveur.
- **Niv. 15 · Décorateur** : intérieurs, éclairages, néons.
- **Niv. 20 · Star** : fans PNJ, concerts géants, influence sur l'opinion des PNJ.
- **Départ** : bombe de peinture, guitare, appareil photo.
- **Affinités** : Lumière, Illusion, Son, Hologramme, Phosphore.


### 13. Athlète
*Le corps poussé au maximum : physique hors norme et mouvements de fou.*
- **Passif** : +25 % de vitesse, +30 % d'endurance, −50 % de dégâts de chute ; porte des charges plus lourdes.
- **Niv. 1 · Parkour** : course murale de 3 s, 4 sauts muraux d'affilée, escalade rapide.
- **Niv. 5 · Acrobate** : course murale tant qu'il reste de l'endurance ; saltos qui évitent les balles.
- **Niv. 10 · Force brute** : triple saut ; soulève et lance des objets lourds ; l'écrasement au sol projette les gens autour.
- **Niv. 15 · Élan** : 4 charges de dash, vitesse maximale relevée, élan jamais perdu au sol.
- **Niv. 20 · Surhumain** : ralenti en l'air quand il vise ; dash qui traverse les ennemis ; coups de poing qui fissurent le béton.
- **Départ** : tenue de sport, chaussures de course, boissons énergétiques.
- **Affinités** : Air, Vélocité, Plume, Cellule.
- Détails des mouvements dans `MOUVEMENT.md`.

---

## 3. Titres des 78 duos

| | Scientifique | Ingénieur | Bâtisseur | Combattant | Pilote | Médecin | Hors-la-loi | Policier | Entrepreneur | Survivaliste | Artiste | Athlète |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| **Magicien** | Technomancien | Forgemage | Géomancien | Mage de guerre | Coureur d'éther | Clerc | Illusionniste | Inquisiteur | Marchand d'enchantements | Druide | Barde | Moine élémentaire |
| **Scientifique** | | Inventeur | Architecte du futur | Expert en armement | Pilote d'essai | Généticien | Savant fou | Police scientifique | Industriel | Biologiste | Artiste numérique | Surhomme |
| **Ingénieur** | | | Maître d'œuvre | Sapeur | Préparateur | Bionicien | Maquilleur | Démineur | Constructeur auto | Débrouillard | Customiseur | Traceur |
| **Bâtisseur** | | | | Fortificateur | Conducteur d'engins | Sauveteur | Promoteur véreux | Préfet | Promoteur | Paysagiste | Architecte | Cordiste |
| **Combattant** | | | | | Pilote de combat | Médecin de guerre | Gangster | Agent spécial | Mercenaire | Ranger | Gladiateur | Pugiliste |
| **Pilote** | | | | | | Ambulancier | Chauffeur de braquage | Motard de police | Transporteur | Baroudeur | Cascadeur | Voltigeur |
| **Médecin** | | | | | | | Doc du milieu | Médecin légiste | Pharmacien | Herboriste | Chirurgien esthétique | Coach |
| **Hors-la-loi** | | | | | | | | Flic ripou | Blanchisseur | Braconnier | Faussaire | Monte-en-l'air |
| **Policier** | | | | | | | | | Sécurité privée | Garde forestier | Infiltré | Agent de terrain |
| **Entrepreneur** | | | | | | | | | | Exploitant | Producteur | Sportif sponsorisé |
| **Survivaliste** | | | | | | | | | | | Documentariste | Aventurier |
| **Artiste** | | | | | | | | | | | | Danseur |

### Bonus de duo
Chaque duo débloque un **bonus unique** quand les deux spécialités atteignent le niveau 10. Aucun bonus ne donne de puissance brute en plus : ils ouvrent un **style de jeu** (voir `EQUILIBRAGE.md`).

#### Avec Magicien
| Duo | Bonus |
|---|---|
| Technomancien (+ Scientifique) | Écrit seul des recettes hybrides magie + science, sans partenaire. Un seul livre partagé pour les deux domaines. |
| Forgemage (+ Ingénieur) | Enchante les machines et les constructions : une porte qui lance des éclairs, une tourelle de glace. |
| Géomancien (+ Bâtisseur) | Modèle le terrain par la magie, deux fois plus vite et sans engins. |
| Mage de guerre (+ Combattant) | Lance les sorts jusqu'au niveau 3 sans ranger son arme. |
| Coureur d'éther (+ Pilote) | Le véhicule conduit reçoit un sort d'Air ou de Vélocité (saut, accélération) sans prendre d'emplacement. |
| Clerc (+ Médecin) | Les sorts de Vie et de Sacré soignent aussi le poison, les brûlures et les radiations. |
| Illusionniste (+ Hors-la-loi) | Ses illusions trompent aussi les caméras et la police PNJ ; ses déguisements durent deux fois plus longtemps. |
| Inquisiteur (+ Policier) | Détecte les sorts actifs autour de lui et pose des menottes anti-magie. |
| Marchand d'enchantements (+ Entrepreneur) | Sa boutique vend ses parchemins même quand il n'est pas connecté. |
| Druide (+ Survivaliste) | Se transforme en animal (loup, ours, aigle) pendant 2 min. |
| Barde (+ Artiste) | Tant qu'il joue de la musique, les alliés autour gagnent en vitesse ou en défense. |

#### Avec Scientifique
| Duo | Bonus |
|---|---|
| Inventeur (+ Ingénieur) | Ses gadgets ont deux fois plus de charges. |
| Architecte du futur (+ Bâtisseur) | Construit du high-tech en Surface : portes automatiques, ascenseurs, panneaux solaires, plaques de gravité. |
| Expert en armement (+ Combattant) | Fabrique des armes expérimentales (laser, canon électrique) utilisables par les autres, avec des munitions limitées. |
| Pilote d'essai (+ Pilote) | Ses prototypes (antigravité, fusée) ne s'abîment pas quand ils ratent ; il voit les données du véhicule en direct. |
| Généticien (+ Médecin) | Crée des compagnons mutants à partir d'échantillons de créatures. |
| Savant fou (+ Hors-la-loi) | Fusions instables : une chance sur deux d'obtenir 50 % de puissance en plus… ou que ça lui explose dessus. |
| Police scientifique (+ Policier) | Analyse ADN et empreintes : retrouve l'auteur d'un crime en une minute. |
| Industriel (+ Entrepreneur) | Une usine fabrique ses gadgets en série, en qualité réduite. |
| Biologiste (+ Survivaliste) | Identifie la faune et la flore rares ; ses échantillons valent plus cher ; immunisé aux toxines naturelles. |
| Artiste numérique (+ Artiste) | Pose des hologrammes permanents : pubs, statues, décors de concert. |

#### Avec Ingénieur
| Duo | Bonus |
|---|---|
| Maître d'œuvre (+ Bâtisseur) | Ses bâtiments peuvent avoir des parties mobiles (pont-levis, porte de garage, toit ouvrant) sans câblage. |
| Sapeur (+ Combattant) | Pose barricades, mines et tourelles deux fois plus vite en combat. |
| Préparateur (+ Pilote) | Règle son véhicule en pleine course et répare instantanément au stand. |
| Bionicien (+ Médecin) | Pose des prothèses qui donnent un petit bonus (saut ou force). |
| Maquilleur (+ Hors-la-loi) | Change en 30 s la plaque et la couleur d'une voiture volée, qui n'est plus recherchée. |
| Démineur (+ Policier) | Désamorce les bombes jusqu'au niveau 8, nukes comprises, ainsi que les pièges et gadgets. |
| Constructeur auto (+ Entrepreneur) | Conçoit un modèle de voiture et le vend en série en concession. |
| Débrouillard (+ Survivaliste) | Fabrique outils et véhicules de fortune avec des déchets et des matériaux récoltés. |
| Customiseur (+ Artiste) | Kits carrosserie, néons, peintures spéciales ; ses voitures rapportent de la réputation. |

#### Avec Bâtisseur
| Duo | Bonus |
|---|---|
| Fortificateur (+ Combattant) | Murs et bunkers deux fois plus solides ; construit des forts dans l'Envers. |
| Conducteur d'engins (+ Pilote) | Conduit grues, bulldozers et tunneliers, qui avancent deux fois plus vite. |
| Sauveteur (+ Médecin) | Après une catastrophe, dégage les survivants et reconstruit trois fois plus vite. |
| Promoteur véreux (+ Hors-la-loi) | Construit des passages secrets, des pièces cachées et des tunnels. |
| Préfet (+ Policier) | Déclare des zones sûres temporaires (événements) où les pouvoirs au-dessus du niveau 2 sont coupés. |
| Promoteur (+ Entrepreneur) | Ses bâtiments se louent 30 % plus cher. |
| Paysagiste (+ Survivaliste) | Fait pousser forêts, parcs et jardins trois fois plus vite ; des animaux viennent s'y installer. |
| Architecte (+ Artiste) | Débloque des styles d'architecture uniques et des décorations de façade. |

#### Avec Combattant
| Duo | Bonus |
|---|---|
| Pilote de combat (+ Pilote) | Pilote des hélicoptères et des avions armés dans les zones autorisées, et tire depuis un véhicule sans malus. |
| Médecin de guerre (+ Médecin) | Soigne en se déplaçant et sous le feu, sans être interrompu. |
| Gangster (+ Hors-la-loi) | Recrute 2 hommes de main PNJ qui le suivent. |
| Agent spécial (+ Policier) | Marque les ennemis pour toute son équipe ; accès aux missions d'élite. |
| Mercenaire (+ Entrepreneur) | Accepte les contrats des autres joueurs (escorte, protection, combats en arène), payés automatiquement. |
| Ranger (+ Survivaliste) | +20 % de dégâts contre les monstres ; pose des pièges à monstres. |
| Gladiateur (+ Artiste) | Gagne la faveur du public dans les Fosses : le public lui lance des bonus, et ses gains de paris sont multipliés par 1,5. |

#### Avec Pilote
| Duo | Bonus |
|---|---|
| Ambulancier (+ Médecin) | Soigne depuis un véhicule en marche ; le trafic s'écarte sur son passage. |
| Chauffeur de braquage (+ Hors-la-loi) | En voiture, la police perd sa trace deux fois plus vite. |
| Motard de police (+ Policier) | Herses, manœuvres de poursuite parfaites et moto de police rapide. |
| Transporteur (+ Entrepreneur) | Livraisons et courses de taxi deux fois mieux payées ; camion à grande remorque. |
| Baroudeur (+ Survivaliste) | Garde son adhérence partout (sable, neige, boue) et passe les zones de gravité de l'Envers en véhicule normal. |
| Cascadeur (+ Artiste) | Les cascades enchaînées rapportent argent et réputation, avec un ralenti automatique. |

#### Avec Médecin
| Duo | Bonus |
|---|---|
| Doc du milieu (+ Hors-la-loi) | Clinique clandestine : soigne les recherchés sans les signaler et vend des soins au marché noir. |
| Médecin légiste (+ Policier) | Trouve la cause d'une mort et l'identité du coupable en examinant le corps. |
| Pharmacien (+ Entrepreneur) | Fabrique des médicaments et des antidotes vendus en boutique. |
| Herboriste (+ Survivaliste) | Crée des remèdes avec les plantes des Terres profondes. |
| Chirurgien esthétique (+ Artiste) | Change le visage d'un joueur, ce qui remet son niveau de recherche à zéro (une fois par jour). |

#### Avec Hors-la-loi
| Duo | Bonus |
|---|---|
| Flic ripou (+ Policier) | Efface un avis de recherche contre de l'argent, au risque d'une enquête interne. |
| Blanchisseur (+ Entrepreneur) | Transforme l'argent des braquages en argent propre grâce à ses commerces, sans perte. |
| Braconnier (+ Survivaliste) | Capture des monstres vivants pour les vendre aux Fosses. |
| Faussaire (+ Artiste) | Faux billets, faux papiers et copies d'objets rares (que la Police scientifique peut repérer). |

#### Avec Policier
| Duo | Bonus |
|---|---|
| Sécurité privée (+ Entrepreneur) | Vend des contrats de protection : les propriétés protégées ont une alarme et des gardes PNJ. |
| Garde forestier (+ Survivaliste) | Fait la police dans les Terres profondes : voit les braconniers et a accès aux postes avancés. |
| Infiltré (+ Artiste) | Se déguise en membre de gang pour entrer dans les planques sans déclencher d'alerte. |

#### Avec Entrepreneur
| Duo | Bonus |
|---|---|
| Exploitant (+ Survivaliste) | Installe des mines et des scieries automatiques dans l'Envers. |
| Producteur (+ Artiste) | Organise des événements (concerts, courses, combats) qui rapportent de l'argent. |

#### Survivaliste + Artiste
| Duo | Bonus |
|---|---|
| Documentariste | Ses photos et films de créatures rares se vendent cher ; s'il découvre une espèce, il lui donne son nom pour tout le serveur. |

#### Avec Athlète
| Duo | Bonus |
|---|---|
| Moine élémentaire (+ Magicien) | Ses coups de poing et de pied portent l'élément de sa page active (poing de feu, coup de pied de vent), sans mana en plus. |
| Surhomme (+ Scientifique) | Ses sérums et implants physiques durent deux fois plus longtemps. |
| Traceur (+ Ingénieur) | Grappin fait maison sans temps de recharge hors combat ; propulseurs de chaussures. |
| Cordiste (+ Bâtisseur) | Escalade n'importe quel bâtiment sans prise ; pose des échafaudages et des cordes instantanément. |
| Pugiliste (+ Combattant) | Fenêtre de parade deux fois plus large ; ses combos au corps à corps s'enchaînent sans fin. |
| Voltigeur (+ Pilote) | Saute d'un véhicule à un autre en pleine course et monte dans un véhicule en marche. |
| Coach (+ Médecin) | Les alliés autour récupèrent leur endurance et leurs dashs deux fois plus vite. |
| Monte-en-l'air (+ Hors-la-loi) | Entre par les toits et les fenêtres ; ses chutes et ses escalades sont silencieuses. |
| Agent de terrain (+ Policier) | Rattrape les fuyards à pied ; son plaquage immobilise 3 s. |
| Sportif sponsorisé (+ Entrepreneur) | Des sponsors le paient pour chaque course, défi de parcours ou record battu ; il peut organiser des compétitions. |
| Aventurier (+ Survivaliste) | Escalade les falaises sans équipement, nage longtemps et supporte les climats extrêmes des biomes. |
| Danseur (+ Artiste) | Ses figures et chorégraphies attirent la foule et rapportent argent et réputation ; sa jauge de style monte deux fois plus vite. |
