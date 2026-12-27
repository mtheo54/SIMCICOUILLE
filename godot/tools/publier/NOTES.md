## Nouveau dans cette version

- **Un skate pour chaque classe** : grimoire volant pour le Magicien, planche-chat pour FURRY, palette de peintre pour l'Artiste, basket géante pour l'Athlète, mini-bulldozer pour le Bâtisseur, bouclier pour le Combattant, lingot d'or pour l'Entrepreneur, radeau de rondins pour le Survivaliste. Vespa, moto, gyropode, planche à plasma, nuage, jet, brancard et frigo sont redessinés, et leurs roues tournent.
- **En ligne, on voit enfin tout de ses amis** : leur animal de compagnie, leur skate à eux et la bête de FURRY. **Mettez tous votre jeu à jour** pour jouer ensemble.
- **Chaque classe fait son entrée dans l'arène** : le Blumenmann sort de son frigo et claque la porte, le Conducteur plante son train dans le sol, l'Ingénieur arrive en vespa, le Samouraï fend l'air, FURRY déboule à quatre pattes… Trois à quatre secondes, qu'on passe avec E ou saut. En solo pour l'instant.
- **FURRY, la bête** : vraie transformation. Son corps devient tout noir, ses yeux s'allument en rouge, sa crinière blanche et rose pousse mèche après mèche, puis il court, saute et griffe à quatre pattes. À la fin, un nuage de fumée, et il est redevenu lui-même.
- **Les habitants vivent** : une trentaine de gestes. Maud pétrit, Isaure taille la pierre, Zélie cherche une étoile, l'employé du FKC fait la danse du poulet, Gérard se croit suivi. Chacun te salue à sa façon.
- **Arrivée face à un boss** : il est toujours à bonne distance, le sol tient, et rien ne te blesse avant que tu sortes du cercle.
- **Interface allégée** : plus de cadre autour de la vie, moins d'étiquettes.
- **Petites cartes et écrans 2,5K** : en qualité « Bas » automatique, le jeu ne calcule plus qu'une image de taille 1080p. Une ligne de suivi est écrite toutes les 15 secondes dans le journal, sur ton ordinateur seulement : si ça rame ou si ça plante, envoie-nous le dernier fichier de `%APPDATA%\Godot\app_userdata\Onirique\logs`.

- **Plus d'images par seconde, même image** : environ 17 % de mieux sur notre ordinateur, en Haut comme en Bas. L'interface ne se redessine plus pour rien, le décor se dessine en moins de fois.
- **Images générées**, dans PARAMÈTRES, Écran : prépare le jeu pour « AMD Fluid Motion Frames » (Radeon RX 6000 et plus) ou « Smooth Motion » (GeForce RTX 40 et 50), à allumer aussi dans le logiciel de ta carte. À essayer chez vous : dites-nous !
- **Le Panthéon a fermé ses portes.**
- **Sept tenues refaites en vrais modèles** : employé FKC et son seau de pilons, chef Burger, musclé, chat musclé, homme-banane, cône de chantier, cosmonaute. En ligne, chacun garde la sienne.
- **Formes II à V des boss redessinées** : givre, améthyste, braise, éclipse. Le corps change de couleurs, des cristaux lui poussent sur le dos, des éclats tournent autour de lui. Un boss reste difficile à petit niveau, mais plus jamais intouchable.
- **Chapelle de l'Éveil et Paradis en ruine** : dalles pavées sur leurs rochers, murs taillés, colonnes, pierres qui flottent.
- **Classes équilibrées** : tous les coups de maître et toutes les fusions grandissent avec ton niveau. Le train du Conducteur ne tue plus en un coup, Blumenmann et FURRY frappent moins fort avec leur talent. La jauge de coup de maître se gagne surtout en touchant et en parant.
- **Expérience** : événements, gardes, Gérard et Panthéon donnent une part de ton prochain niveau au lieu d'un montant fixe.
- **Panthéon** : les attaques des gardiens se voient et touchent enfin, on peut repartir quand on veut, et mourir ne coince plus. La fente des Gardes Fantômes est annoncée jusqu'au contact, et une parade nette les fait chanceler.
- **Emotes et fusion à la manette** : garde tenue + croix. Barre d'emotes plus lisible, touches 1 à 6 sur tous les claviers.
- **Corrigé** : Alt+Tab ne lance plus la fusion, les minuteries s'arrêtent en pause, Gérard ne suit plus en plein combat de boss et sa quête ne se refait plus, le restaurant FKC montre sa façade.

- **Textures pixelisées CC0 (creux, fissures, rayures) sur Basalte & le Chevalier du Panthéon** : textures issues de **Poly Haven** (`dark_rock`, `dark_rock_02`, `cast_iron_sheet`), converties en **192×192 filtrage `NEAREST`** avec fissures gravées, éclats, rayures de combat et normal maps :
  - **Basalte** : roche volcanique fissurée avec **veines électriques lumineuses qui sortent directement des vraies crevasses** (`EMISSION_OP_MULTIPLY`) et relief profond sur chaque bloc et plaque d'obsidienne.
  - **Chevalier / Garde Fantôme** : acier forgé martelé, rayé et cabossé + or antique rayé, fusionnés avec le mode `pixels` natif de `toon.gdshader` (nouveau support `triplanar_px` / `filter_nearest` optionnel dans le shader).
- **Refonte féroce de Basalte (les 5 formes)** : roche volcanique sombre et contrastée avec plaques d'obsidienne, **cage thoracique de 6 griffes** enserrant le cœur d'orage, **joints d'obsidienne et d'énergie** à toutes les articulations (cou, épaules, coudes, poignets, taille, hanches, genoux, chevilles), visage agressif (arcade sourcilière cassée, yeux en fente, cornes et crocs), **poings colossaux à 4 griffes**, **double ceinture de cailloux en orbite** (20 à 36 pierres) et **13 arcs électriques 3D vivants** (sans culling) qui crépitent en continu et s'emballent pendant les attaques et la fureur.
- **Vraies jambes articulées & animations haute vitesse (Panthéon · style *Megabonk* + *ULTRAKILL*)** :
  - Les **Gardes Fantômes** et le **Capitaine du Dernier Jour** sont désormais découpés en **5 pièces articulées sous Blender** (`garde_corps`, `garde_jambe_g`, `garde_jambe_d`, `garde_bras_g`, `garde_bras_d`, 4 954 faces au total) avec de **vraies jambes lourdes blindées** (cuissards rainurés et rivetés, genoux spectraux à éperon, grèves cannelées à ailette, sabatons à 3 lames, griffes avant et éperon au talon).
  - Cycle de sprint dynamique avec étincelles à chaque pas, **micro-anticipation** écrasée (squash) + flash doré de parade, **fente explosive** étirée (stretch) projetant la hallebarde droit devant avec **rémanences spectrales** et **croissant de vitesse doré/cyan**, rebond de récupération (fenêtre de punition claire) et **phase Enragé** (`×1,32` vitesse + aura rouge feu).
  - **Basalte** (5e boss du Panthéon) reçoit de **massives jambes de Titan articulées** (cuissards à plaques de mousse/or, genoux à noyau d'orage, genouillères à pic, grèves à 3 nervures, sabatons larges à 3 griffes) et du **squash-and-stretch** sur ses frappes ; tous les boss bipèdes/Kitsune du Panthéon (**Grosh**, **Vieux Chêne**, **Yéti**, **Kitsune**) gagnent des frappes plus vives avec compression/étirement et poussée de jambes en fureur (`poses_boss.gd`).
- **Refonte HD des Gardes Fantômes & du Bébé Dragon serpentin (Blender, DA Onirique)** : les **Gardes Fantômes** du Paradis en ruine passent de 552 à **3 522 faces** (rainures, rivets/vis, gorgerin, triples épaulettes à cornes, gantelets griffus, grand heaume à visière en croix, fissure spectrale au torse, auréole brisée radiante, double cape, hallebarde gravée + **sceau sombre, anneau runique saturé et éclats en orbite**). Le **Samouraï** reçoit un **bébé dragon serpentin articulé inspiré de Kokuryū** (13 segments en continu, écailles en tuiles, ventre doré, crête rouge, bois de cerf, moustaches dorées, crocs, pattes griffues et panache enflammé) qui s'enroule autour de lui. Arches du Paradis et familiers personnels (**Abeille fleurie**, **Chouette arcanique**, **Corbeau bandit**, **Lionceau doré**) nettement enrichis.
- **Paradis en ruine & Gardes Fantômes (approche du Panthéon du Roi Soleil)** : activer l'autel du Panthéon en ligne téléporte désormais au début d'un **parcours aérien difficile** conçu pour la vitesse à la *ULTRAKILL* (dalles brisées, couloir de **sauts muraux en chaîne**, pont éclaté avec **points de grappin** et checkpoints instantanés), défendu par des **Gardes Fantômes ultra-rapides** et le **Capitaine du Dernier Jour** (modèle 3D Blender + parade au cercle doré).
- **Familiers personnels par classe (Blender, DA Onirique)** : *Bébé Dragon* (**Samouraï**), *Abeille fleurie* (**Blumenmann**), *Chouette arcanique* (**Magicien**), *Corbeau bandit* (**Hors-la-loi**), *Lionceau doré* (**Combattant**), *Chaton ailé* (**FURRY**), *Mini BB-26000* (**Conducteur**), *Drone* (autres classes).
- **Introspection d'éveil à la *Elden Ring*** : après l'ouverture des yeux en nouvelle partie, le héros traverse la **Chapelle de l'Éveil** (saut, glissade/dash, saut mural, parade sur un Écho Spectral) avant d'atteindre la place du marché par le portail doré.
- **Panthéon du Roi Soleil (En ligne uniquement & Arène dédiée)** : nouvel autel céleste en marbre et or (Blender) sur la place du marché, téléportant vers l'**Arène Céleste du Panthéon** haut dans le ciel (mosaïque solaire à 12 rayons, colonnes brisées, grand halo doré, 1re place vide et **Trône du Roi Soleil en 2e place**). Les boss n'apparaissent plus jamais dans la ville ! Son histoire est dans le journal, onglet **ÉVÉNEMENTS**.
- **Événements mondiaux hors de la ville** : plus de spawns d'événements ou d'ennemis en plein village.
- **HUD & Menu Pause plus intuitifs (style Persona 5 / Smash Bros)** : menu Pause réorganisé en 3 zones claires avec rubans de section et **EN LIGNE** mis en avant, HUD renforcé d'une plaque diagonale derrière le portrait/PV/Mana, raccourcis **`ALT SYNERGIE`** / **`Y EMOTES`**, rail **`W / T / G`** et roue d'Emotes replacée sans chevauchement (seau FKC stylisé cel-shaded).
- **Refonte complète des modèles 3D Blender (DA Onirique)** : véhicules (Frigo-luge lourd sans roues ni guidon, Vespa, Moto chopper, Gyropode police, Hoverboard plasma, Nuage céleste, Jet-board, Brancard turbo), familiers (Chat ailé doré, Mini-Dragon, Drone), restaurant **FKC** (enseigne corrigée), Gérard et Employé FKC, et **Blumenmann** (capuche noire ajustée, cagoule noire + petites fleurs rose pastel 3D).
- **Blumenmann amélioré** : **slide** debout sur son frigo lourd en faisant jaillir des **étincelles métalliques au sol** (et un gros slam d'étincelles à l'atterrissage + *Frigo-Glissade !* au dash). Ses attaques `T` (*Blumenregen*) et `W` (*Frühlingskühlschrank*) font désormais **pleuvoir de vraies fleurs 3D dans les airs** et **pousser un champ de fleurs 3D sur le terrain** qui le **soigne** et **blesse/ralentit** les ennemis.
- **Roue d'Emotes (`Y`)** : *T-Pose*, *Danse*, *Dab*, *Klaxon Train BB-26000*, *Seau FKC* (soigne +15 % PV) et *Salut*.
- **Attaques combinées de Double Classe (`Alt` ou boutons latéraux de la souris)** : animation cinématique de préparation (double cercle de runes, ralenti) puis *Train Arcanique* (Conducteur + Magicien), *Six Griffes Temporelles* (FURRY + Samouraï), *Orage d'Argent* (Hors-la-loi + Scientifique) ou *Fusion dynamique* pour tous les autres duos.
- **Compagnon / Familier flottant** adapté à ta classe (Mini BB-26000, Chat doré, Mini-Dragon, Drone) qui collecte automatiquement les gemmes d'XP autour de toi.
- **Autel du Panthéon Boss Rush (5 boss d'affilée)** sur la place du marché, et **Événements mondiaux aléatoires** (pluie de météores dorés, train fou BB-26000 dans la plaine, escouade dorée).
- **Optimisation AMD / Vulkan, chargement plus rapide & Mode Patate (PC faible)** : baisse du coût des ombres/SSAO/brouillard, arrêt du double MSAA 4× + TAA sur AMD, chargement asynchrone de l'herbe au démarrage, et nouveau bouton **Mode Patate** dans PARAMÈTRES → Graphismes (0 herbe, 0 ombre, 0 contour, résolution 50 %).
- **5 formes (`I → V`) pour tous les boss du monde** (Grosh, Basalte, Vieux Chêne, Yéti, Kitsune, Kaitaï-09, La Dérivante, Hydre, Gueule-des-sables, Kokuryū, Tetsuryū) : vitesse et difficulté nettement accrues, résistance face aux joueurs sous-nivelés, 4 nouveaux patterns progressifs (`onde_croix`, `assaut_triple`, `pluie_etoilee`, `cataclysme`) et **skins 3D évolutifs** (épaulettes, couronnes, anneaux, orbes, ailes et halo en Forme V).
- **7 skins troll / mèmes pour tous les persos** dans le menu d'accueil : *Employé FKC*, *Chef Burger*, *Le Musclé*, *Le Chat musclé*, *Homme-Banane*, *Cône de chantier* et *Cosmonaute*.
- **Nouvelle classe jouable : le Conducteur de train** (modèle 3D Blender), avec son flash aveuglant **Phare plein feu** (`T`) et son coup de maître **BB-26000 Corail** (`W`) qui invoque une vraie locomotive BB-26000 + voitures Corail sur rails fantômes dans le ciel, infligeant des dégâts massifs selon le niveau et repoussant tous les monstres et boss selon leur taille.
- **Un véhicule unique par classe** avec postures et animations dédiées : mini BB-26000 Corail (flammes aux roues au dash), Vespa rétro (Ingénieur) et Moto chopper (Hors-la-loi) avec **wheelie** au dash, skate magique (Magicien), hover-skate néon (FURRY), gyropode (Policier), hoverboard plasma (Scientifique), aile delta (Pilote) et brancard turbo (Médecin).
- **Faiblesses et résistances élémentaires des boss** (×1,45 sur faiblesse, ×0,6 sur résistance), parade anti-spam (0,4 s) + épuisement/rage des boss au bout de 3 parades, et jauge `W` visible dès le départ avec recharge passive.
- **FURRY** : 3 lames d'air diagonales sur `T` et transformation quadrupède **Fureur sauvage** (`W`, crinière agrandie et yeux rouge feu) ; **Hors-la-loi** : coup de maître *Dernière chasse* ; niveau max porté à **100** et changement d'arme libre + grimoire de sorts.
- **Quête secondaire « FKC »** près de la place du marché, avec son employé et le mini-boss **Gérard** en skate + AK-47.
- **Corrections** : génération de terrain/routes/bâtiments, disparition des mini-lacs flottants au pied des falaises, menu de choix des personnages centré en 2 étapes sans chevauchement, et nouveaux bruitages synthé.
- Grosh a maintenant cinq formes. Une fois battu, une arche se dresse chez lui : c'est toi qui le rappelles, plus gros, avec un nouveau coup à chaque fois. Quatre reliques à gagner.
- Sur le dos d'un dragon, on n'est plus décroché sans raison quand il change d'allure.
- La nuit des cauchemars : depuis la bannière de ta guilde, des vagues sans fin marchent sur ton village. Seul ou à plusieurs, tiens le plus longtemps possible. Les tours tirent, les remparts renforcent la bannière, la caisse se remplit, et le record reste.
- Coup de maître : touche, et surtout pare, pour remplir la jauge. Pleine, elle déchaîne un grand enchaînement propre à ta première classe. Cinq classes principales, marquées d'une étoile, ont le leur, FURRY aussi. Aucune classe n'a été retirée.
- Une nouvelle mort du héros : il encaisse, tombe à genoux, puis s'effondre.
- Mode rapide, au choix en créant un monde : quinze minutes pour battre douze boss, grappin dès le départ, expérience rapide. Le temps écoulé, les boss grandissent toutes les dix secondes.
- Dans les arènes, un anneau se referme sur toi et devient doré au moment de parer, avec une flèche du côté d'où vient le coup. Les duels écrivent aussi le nom de leurs attaques.
- Une police de robots dans la ville du dessous : trop vite en skate dans les rues, et elle te prend en chasse. Il faut la battre pour repartir.
- Les clans deviennent des guildes, et leur camp un vrai village : on le bâtit vu du ciel, on trace des chemins, on loge des habitants qui travaillent et remplissent la caisse. La taverne sert un festin qui rend plus fort.
- La fin de l'histoire est une vraie fin. Et ceux qui l'ont vue ont encore quelqu'un à qui parler.
- Un boss battu ne revient plus dans ton monde. Tu peux toujours le refaire dans la galerie.
- Une note de D à S après chaque boss : pare, varie tes coups, évite d'être touché.
- Plus aucun niveau exigé pour défier un boss : tu choisis la difficulté avant chaque combat, et le jeu te conseille seulement un niveau.
- Basalte revient plus gros à chaque victoire : cinq formes, de nouvelles attaques, et un nouveau boss au bout.
- Des reliques à gagner, une seule à porter. Plus le combat est dur, plus elles sont fortes.
- Trois niveaux secrets sont cachés dans le monde. Ouvre l'œil.
- Corrigé : face à deux ennemis, une parade réussie juste après avoir pris un coup compte enfin.
- Tous les bruitages sont neufs : coups, parades, explosions, rugissements… en plusieurs variantes.
- Nouvelle partie : les premières minutes t'apprennent à te battre, jusqu'à un premier petit chef.
- Chaque classe a son geste : riposte après une parade, piqué en pleine chute, coup au sortir d'un dash… Il est décrit sur la fiche du héros.
- LA SÉRIE, dans la galerie : cinq boss à la suite avec une seule vie, et un bonus à choisir entre deux combats. LE DÉFI DU JOUR : les mêmes boss pour tout le monde.
- Deux nouveaux boss, Basalte et la Dérivante, dans la galerie et derrière deux arches du monde.
- Des surprises en chemin : seize coffres cachés qui tintent, un colporteur, une bête immense, une étoile qui tombe.
- GALERIE DES BOSS, à l'accueil : tous les boss sont ouverts, même ceux que tu n'as pas encore rencontrés. Choisis leur niveau, la partie du combat, ton propre niveau et celui de chaque sort, avec toutes les classes et toutes les armes. Seul ou avec tes amis. Ta partie n'est pas touchée.
- Le combat final contre le Réveil et la Nuit blanche est plus court et plus simple.
- Le jeu est bien plus léger, surtout en qualité « Bas » : ville du dessous, village, voitures, animaux et interface refaits pour les petites cartes graphiques (Radeon 860M, GTX 660M, RX 560…). Elles passent toutes seules en « Bas » à la première ouverture ; tu peux remonter dans PARAMÈTRES.
- Nouvelle classe : FURRY, le chat n° 13. Six griffes, un bond félin et le talent Neuf vies.
- Le launcher trouve le jeu tout seul si tu l'as déplacé sur un autre disque (par exemple dans `D:\Onirique`).
- Le launcher se met à jour tout seul, et ne télécharge plus que ce qui a changé.
- Jusqu'à huit joueurs. Clans (touche O) : fonde le tien, plante ton camp où tu veux.
- Duels, équipes contre équipes, assauts de camp : tous au même niveau, ou au vôtre.
- Quatre mines à explorer, des armes et des formules à découvrir, le grand livre (touche B).
- Parade bien plus large, possible en pleine charge. Difficulté à changer quand tu veux.
- Dragons : écailles lentes qui te suivent, sorts qui restent sur les verrous, dos sans accroc.
- Vraie animation de mort, à passer d'une touche. Le jeu ne plante plus après un boss vaincu.
- Circuits de skate bien plus haut, avec téléporteurs. Balises de lumière au lieu du fil.

**Si tu as déjà le jeu** : ouvre-le comme d'habitude et accepte la mise à jour : seuls les morceaux qui ont changé se téléchargent.

## Jouer

1. Télécharge **`Onirique-Telechargeur.exe`** ci-dessous et ouvre-le.
2. Windows affichera sans doute « Windows a protégé votre ordinateur », parce que le programme n'est pas signé : clique sur **Informations complémentaires**, puis **Exécuter quand même**.
3. Clique sur **INSTALLER** (environ 910 Mo à télécharger, 1,1 Go sur le disque), puis sur **JOUER**.

C'est le launcher : ouvre-le à chaque fois pour jouer (il pose un raccourci sur le Bureau). Il vérifie s'il y a du nouveau, met le jeu à jour et reprend un téléchargement coupé. Il ne demande pas de droits d'administrateur.
Sans téléchargeur : prends `Onirique-windows.zip`, décompresse-le, lance `onirique.exe` (sans le jeu en ligne par Steam, que seul le téléchargeur installe).

**Il faut** : Windows 10 ou 11 en 64 bits et une carte graphique avec au moins 2 Go de mémoire. Le jeu choisit sa qualité selon la carte ; s'il rame encore, baisse-la dans PARAMÈTRES.

**Le chargement est long, surtout la première fois** (plusieurs minutes sur un ordinateur ancien, et la barre peut s'arrêter un moment) : tout se prépare à ce moment-là pour éviter les gels pendant la partie.

**Commandes** : tout se joue au clavier et à la souris ou à la manette. Pour parer : **R**, ou **LB** à la manette, quand la bordure devient dorée.

**Jouer entre amis** : ouvre Steam, lance le jeu, puis JOUER EN LIGNE. Il faut être amis sur Steam et avoir la même version du jeu. Steam affichera « Spacewar » : c'est normal, c'est le nom du jeu d'essai de Valve.

C'est une version d'essai : des bruitages manquent. Dis-nous ce qui coince !

**Désinstaller** : supprime le dossier `%LOCALAPPDATA%\Onirique` et le raccourci. Les sauvegardes sont dans `%APPDATA%\Godot\app_userdata\Onirique`.
