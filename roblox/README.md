# ONIRIQUE sur Roblox : le guide de départ

Écrit le 01/01/2027 pour le Claude qui commencera ce projet. **Rien n'est encore fabriqué : ce dossier ne contient que ce guide.**
Il dit quoi refaire, dans quel ordre, avec les chiffres du jeu Godot, et comment savoir si les joueurs restent.

Dans ce guide : **[DÉCIDÉ]** vient du créateur, **[PROPOSÉ]** est une idée de Claude à lui faire valider, **[VÉRIFIÉ]** a été lu dans la documentation officielle le 01/01/2027.

**À lire aussi, et seulement si besoin :** `CLAUDE.md` (façon de travailler), `docs/BOSS.md`, `docs/SPECIALITES.md`, et dans `docs/PORTAGE_GODOT.md` les parties « Coups annoncés et parade », « Arènes de rêve », « Galerie des boss » et « Coups de maître ». Ne pas tout lire : environ 290 Ko.

---

## 1. Ce que veut le créateur

- **[DÉCIDÉ]** Passer ONIRIQUE sur Roblox, en repartant d'une base propre. Ses amis ont trouvé le jeu Godot très amusant, mais un peu court.
- **[DÉCIDÉ]** Des boss, de la rapidité, des achats dans le jeu, et de quoi faire revenir les joueurs (la « rétention »).
- **[DÉCIDÉ]** Utiliser des funnels (partie 6).
- **[DÉCIDÉ]** Le jeu ne doit pas « faire Roblox » : ni cubes lisses, ni couleurs plates, ni animations par défaut. C'est son pire reproche.
- **[DÉCIDÉ]** S'inspirer d'un genre, jamais recopier un jeu, un personnage, un nom, un logo.
- Le jeu Godot continue d'exister. Ne rien y casser, ne rien y supprimer.

### Encore à lui demander, au démarrage
1. Ses amis préfèrent quoi : les boss, les classes, ou se balader ensemble ?
2. Le code Roblox va-t-il dans ce dépôt, **qui est public**, ou dans un nouveau dépôt privé ? Conseil : privé, sinon n'importe qui peut copier le jeu et chercher comment tricher.
3. Le public visé : 16 ans et plus seulement, ou tous les âges ? Cela change les règles de publication (partie 8).
4. Un nom et une image d'accueil uniques.
5. L'accord de son ami, auteur de la classe FURRY, avant de la mettre dans un jeu qui gagne de l'argent. Même question pour tout habitant qui porterait le nom d'une vraie personne.

---

## 2. Ce n'est pas une conversion

Godot et Roblox n'ont ni le même langage (GDScript, Luau), ni le même moteur. Aucun outil ne convertit le jeu.

| Élément | Sort |
|---|---|
| Idées, règles, chiffres, textes, boss, classes | **À reprendre**, ils sont dans ce dépôt |
| Modèles 3D | **Souvent réutilisables**, voir les mesures plus bas |
| Textures ambientCG et Poly Haven (CC0) | Réutilisables |
| Bruitages `godot/assets/audio/bruits` | Réutilisables : calculés par code, libres |
| Sons Cymatics | **Interdits d'envoi** sans relire leur licence |
| Musique | Celle du créateur, seulement les morceaux qu'il donne |
| Code, shaders, effets, interface, réseau, sauvegarde | **À refaire** |
| Animations | À refaire sur le squelette choisi ; les poses de `Heros.POSES_ART` et `maitres.gd` servent de modèle |

**Modèles mesurés le 01/01/2027.** La limite de Roblox est de 20 000 triangles par maillage **[VÉRIFIÉ]**.

| Dossier (`godot/assets/…`) | Fichiers | Plus gros maillage | Passe la limite ? |
|---|---|---|---|
| `heros` | 25 | 2 472 | oui |
| `monde` (monstres, décor) | 138 | 3 040 | oui |
| `habitants` | 18 | 268 | oui |
| `arsenal` (armes) | 60 | 8 292 | oui |
| `faune` | 8 | 180 | oui |
| `cite` (ville du dessous) | 163 | 69 280 | **7 fichiers à alléger ou découper** |

Aucun import dans Studio n'a été essayé. À contrôler pour chaque modèle : échelle, orientation, quatre os au plus par point du maillage **[VÉRIFIÉ]**, maillage fermé, matières à refaire. L'échelle couramment donnée est 1 stud ≈ 0,28 m : la confirmer, puis tout convertir avec un seul nombre.

---

## 3. Le jeu en une phrase

> **Entre amis, choisis ta classe, pare au bon moment et fais tomber des boss gigantesques en moins de dix minutes.**

### La boucle [PROPOSÉ]
1. Arriver dans le hall, au milieu des autres joueurs.
2. Choisir un boss et une difficulté. Jouer seul, avec des amis, ou se faire placer avec des inconnus.
3. Se battre 5 à 10 minutes.
4. Recevoir une note de D à S, de l'expérience et des matériaux.
5. Améliorer une arme ou un talent, essayer une tenue.
6. Voir ce qui vient après, et relancer **en un seul bouton**.

Le premier combat commence **moins de 60 secondes** après l'arrivée. Pas de longue introduction, pas de texte à lire, pas d'écran de quinze classes.

---

## 4. Première version : volontairement petite [PROPOSÉ]

| Dedans | Dehors pour l'instant |
|---|---|
| Un hall | Monde ouvert, ville du dessous |
| 3 classes | Les douze autres |
| 3 boss, 3 difficultés | Dragons géants, chapitre 2 |
| 1 à 4 joueurs | Combats entre joueurs, clans, villages |
| Parade, dash, technique, coup de maître | Forge de sorts et fusions |
| Niveaux, 1 arme par classe en 5 formes | Atelier complet, mines |
| Note, classement, défi du jour | Skate, courses |
| Quelques tenues et emotes | Coffres au hasard : **jamais** |

Ordre conseillé pour la suite, si les chiffres sont bons : nouveau boss, nouvelle classe, skate dans le hall, dragon, monde ouvert.

### Les trois classes
| Classe | Sensation | À reprendre |
|---|---|---|
| **Samouraï** | précis, récompensé par la parade | +7 PV et +3 mana par niveau ; coups tranchants qui partent devant la lame |
| **Magicien** | à distance, explosif, fragile | +3 PV et +12 mana par niveau, +50 % de mana, sorts 30 % plus forts ; la boule de feu grossit et change de couleur en chargeant |
| **Athlète** | très mobile, poings | +8 PV et +2 mana par niveau, +25 % de vitesse ; poings dès le départ |

Vie = 100 + PV par niveau. Dans Godot on porte deux classes ; ici **une seule** au début, plus simple à comprendre. Règle à garder : **seul le magicien lance des sorts**.

### Les trois boss
Chiffres de `godot/scripts/arene/boss.gd`. Hauteur = taille × agrandissement. Les points de vie sont ceux du monde Godot : **à refaire**, ils donnent un ordre entre les boss, pas une valeur finale.

| Boss | Rôle | PV | Dégâts | Hauteur | Faible à | Attaques (durée en s) |
|---|---|---|---|---|---|---|
| **Grosh**, roi des gobelins | apprend le jeu | 950 | 17 | 21,6 m | feu, lumière | massue 2,0 ; saut 2,1 ; horde 1,8 ; toupie 3,4 |
| **Yéti**, le blizzard qui marche | demande de bouger | 1 650 | 23 | 21,1 m | feu, lumière | poings 1,9 ; saut 2,1 ; rocher 2,0 ; souffle 3,4 ; pics 2,2 |
| **Kitsune**, les neuf feux | rapide, pour les bons | 1 500 | 22 | 13,3 m | glace, vide | ruée 2,6 ; feux 3,6 ; mirage 2,2 ; pluie 3,2 |

- Faiblesse : dégâts × 1,45. Résistance : × 0,6.
- À plusieurs : vie du boss **+60 % par joueur en plus**, comme dans la galerie actuelle.
- Grosh existe déjà en cinq formes de plus en plus grosses (`scripts/monde/formes.gd`) : des défis tout prêts pour la suite.
- Arènes : le tas de butin, la boule à neige, le bal des neuf feux. À deux tiers puis un tiers de la vie, le décor change **petit à petit**, sans jamais tordre l'écran, et le milieu de l'arène ne bouge pas.

---

## 5. Les règles de combat à ne pas perdre

C'est ce qui rend le jeu amusant. À refaire avant le décor.

1. **Tout coup ennemi est annoncé.** Zone au sol, bordure rouge qui grandit du centre vers la limite, **dorée au moment de parer**. Au moins 0,7 s d'annonce.
2. **Tout coup se pare.** Garde tenue : 30 % des dégâts. Parade nette : zéro dégât, l'ennemi chancelle, +12 % de mana. 0,8 s entre deux parades.
3. **Fenêtre de parade nette :** 0,62 s en facile, 0,50 en normal, 0,42 en difficile, 0,34 en cauchemar, plus 0,11 s de rattrapage. Marteler la touche la réduit.
4. Trois parades nettes épuisent le boss pendant 2,4 s : le moment de tout donner. Il entre ensuite en rage 2,8 s, dégâts × 1,5.
5. On peut parer en chargeant. Réussie, on garde la charge ; ratée, on la perd.
6. Tout a un temps de recharge.
7. Coup de maître : une jauge monte en touchant et surtout en parant net (+13 %). Pleine, elle donne un grand enchaînement.
8. **Un boss ne commence jamais par surprise** : on le défie d'un bouton. La difficulté se choisit, aucun niveau n'est exigé, un niveau est conseillé.
9. Tomber de l'arène coûte la moitié de la vie, sans jamais tuer.
10. Le butin est personnel.

**Note :** points = 40 + 5 par parade nette (35 au plus) + 8 par geste différent (40 au plus) − 3 par coup reçu (45 au plus) − 10 par nouvel essai (30 au plus). S dès 95, A dès 75, B dès 55, C dès 35, sinon D.

### Parer malgré le retard d'internet [PROPOSÉ]
C'est le point technique le plus risqué : l'essayer **en premier**.
- Le serveur annonce l'attaque avec son **heure d'impact** (`Workspace:GetServerTimeNow()`) ; chaque écran dessine l'annonce sur cette heure.
- Le joueur pare : son et effet partent tout de suite chez lui ; il envoie l'heure de son appui.
- Le serveur vérifie que l'heure est plausible (ni future, ni trop ancienne) et que le délai entre deux parades est respecté, puis décide. Un peu de tolérance est acceptable, car on se bat contre un boss.
- Essayer avec 100 et 200 ms de retard, pas seulement dans Studio.

### Téléphone
Gros boutons : frapper, parer, dash, technique, coup de maître. Visée aidée. Lisible sur petit écran, sans texte fin. Manette complète, comme dans le jeu Godot.

---

## 6. Les funnels

### Ce que c'est
Un **funnel** (« entonnoir ») suit les joueurs étape par étape et montre **où ils s'arrêtent**. Beaucoup entrent en haut, peu sortent en bas.

Exemple inventé : 100 arrivent, 90 lancent le combat, 40 finissent, 15 rejouent. Le plus gros trou est entre « lancer » et « finir » : le premier boss est trop dur ou mal expliqué. On corrige **cette étape**, pas le reste.

Un funnel sert à rendre le jeu plus clair et plus agréable, pas à piéger les joueurs.

### Ce que permet Roblox [VÉRIFIÉ]
- `AnalyticsService:LogOnboardingFunnelStepEvent(joueur, numéro, nom)` : la découverte du jeu, une seule fois par joueur.
- `AnalyticsService:LogFunnelStepEvent(joueur, nomDuFunnel, idSession, numéro, nom)` : ce qui recommence, comme un combat ou la boutique. Un identifiant neuf à chaque fois.
- **Seulement depuis le serveur, et pas depuis Studio** : on ne voit rien avant d'avoir publié.
- 10 funnels et 100 étapes par funnel au plus.
- Une étape sautée compte comme faite ; une étape répétée ne compte qu'une fois.
- Les filtres ne lisent que la **première étape** : y mettre le boss, la classe et l'appareil.
- Ne jamais croire le numéro d'étape envoyé par le joueur : le serveur le déduit.

### Les quatre funnels à poser [PROPOSÉ]

**A. Découverte** (une fois)

| N° | Étape | Si ça chute ici |
|---|---|---|
| 1 | Entré dans le jeu | |
| 2 | Chargement fini, peut bouger | trop long à charger |
| 3 | A donné un premier coup | commandes pas claires |
| 4 | A réussi une parade | parade mal expliquée |
| 5 | A commencé le premier boss | hall confus |
| 6 | A vaincu le premier boss | trop dur |
| 7 | A vu sa note et sa récompense | |
| 8 | A dépensé sa récompense | amélioration cachée |
| 9 | A commencé un deuxième combat | rien ne donne envie de continuer |

**B. Combat** (à chaque fois) : défi ouvert, équipe prête, combat commencé, deux tiers de vie, un tiers de vie, victoire, rejouer. Un funnel par boss dépasserait vite la limite : un seul, filtré par boss.

**C. Jouer ensemble** : invitation ouverte, envoyée, ami arrivé, combat fini ensemble, deuxième combat ensemble.

**D. Boutique** : ouverte, article regardé, essayé, achat demandé, achat reçu. La dernière étape part du serveur, après la remise de l'objet.

### Exemple
```lua
--!strict
-- ServerScriptService/Mesures : le seul module qui parle à AnalyticsService
local AnalyticsService = game:GetService("AnalyticsService")
local HttpService = game:GetService("HttpService")

local DECOUVERTE = {
	"Entre", "PeutBouger", "PremierCoup", "PremiereParade", "PremierBoss",
	"PremiereVictoire", "RecompenseVue", "RecompenseDepensee", "DeuxiemeCombat",
}

local Mesures = {}

-- Appelé par les systèmes du serveur, jamais avec un numéro venu du joueur
function Mesures.decouverte(joueur: Player, etape: number)
	local nom = DECOUVERTE[etape]
	if not nom then return end
	local ok, erreur = pcall(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(joueur, etape, nom)
	end)
	if not ok then warn("Mesure perdue :", erreur) end
end

-- Un identifiant par combat, gardé jusqu'à sa fin
function Mesures.nouvelleSession(): string
	return HttpService:GenerateGUID(false)
end

function Mesures.combat(joueur: Player, session: string, etape: number, nom: string)
	local ok, erreur = pcall(function()
		AnalyticsService:LogFunnelStepEvent(joueur, "Combat", session, etape, nom)
	end)
	if not ok then warn("Mesure perdue :", erreur) end
end

return Mesures
```
Ce code n'a pas été exécuté. Une mesure ratée ne doit jamais arrêter le jeu. Ne poser l'étape suivante qu'une fois la précédente atteinte : en sauter une la compterait comme réussie.

### S'en servir
1. Attendre assez de joueurs : dix personnes ne prouvent rien.
2. Trouver la plus grosse chute.
3. Changer **une seule chose**.
4. Comparer les nouveaux arrivés d'avant et d'après.
5. Noter le résultat dans le journal, même s'il est mauvais.

---

## 7. Faire revenir, et être montré

Roblox recommande un jeu surtout selon ces signaux, du plus important au moins important **[VÉRIFIÉ]** :
1. la part des gens qui jouent après avoir vu le jeu : **image et titre** ;
2. peu de départs immédiats, en moins de 60 s et entre 61 et 180 s : **les trois premières minutes** ;
3. jours de jeu par personne, sur 1, 7 et 28 jours ;
4. temps de jeu par personne, compté jusqu'à 60 minutes par jour ;
5. ensuite : jouer avec des amis, nombre de parties, dépenses.

Seuls comptent les joueurs venus par la page de recommandation. Il faut une image personnalisée. Un titre qui promet des cadeaux réduit la visibilité.

**Raisons de revenir [PROPOSÉ] :** boss et règle du jour (voir `scripts/monde/serie.gd`), armes en cinq formes, meilleures notes, classement entre amis, titres à afficher, un boss ou une forme ajoutés régulièrement. Ne pas punir l'absence : pas de série perdue pour un jour manqué.

**Contre « c'est un peu court » :** refaire le même boss doit changer quelque chose (difficulté, forme, règle du jour, classe, équipe) avant d'ajouter des heures de contenu.

---

## 8. Achats, argent et publication

### Ce qu'on vend [PROPOSÉ]
| Oui | Non |
|---|---|
| Tenues, effets d'arme, emotes, skates, familiers décoratifs, entrées en scène | Armes ou dégâts plus forts |
| Emplacements de tenues, musique du hall | Passer un boss |
| Un pack de soutien, clair et unique | Coffres, roues et tirages au hasard |

Le principe écrit dans `docs/EQUILIBRAGE.md` reste vrai : **aucun pouvoir ne s'achète avec de l'argent réel**. Le prix est affiché avant, l'aperçu est honnête, aucune fenêtre d'achat pendant un combat ni juste après une défaite, pas de faux compte à rebours. Une partie du public est jeune.

### Technique [VÉRIFIÉ]
- **Passe** : acheté une fois, gardé. Vérifier sur le serveur, dans un `pcall`. Des essais gratuits existent depuis décembre 2026 : pour un don définitif, utiliser `GetPassOwnershipAsync` et exiger `Owned == true`.
- **Produit** : achetable plusieurs fois. Un seul `ProcessReceipt`, sur le serveur : remettre l'objet, sauvegarder, et répondre `PurchaseGranted` seulement si tout a réussi, sinon `NotProcessedYet`. Retenir les achats déjà traités pour ne pas donner deux fois.
- Ne jamais livrer sur le simple signal « fenêtre d'achat fermée ».
- Le hasard payant impose d'afficher toutes les chances et de le bloquer pour certains joueurs : une raison de plus de s'en passer.

### Combien ça rapporte [VÉRIFIÉ]
Le créateur garde en général 70 % des ventes faites dans son jeu. Pour retirer de l'argent : 13 ans ou plus, et au moins 30 000 Robux gagnés. L'exemple officiel est 10 000 Robux = 38 $. À ce taux, un article à 100 Robux rapporterait environ 0,27 $. **Ne jamais lui promettre un revenu.**

### Publier [VÉRIFIÉ]
- **16 ans et plus, et amis de confiance :** compte en règle d'au moins 2 jours, âge vérifié, une question sur le contenu. Gratuit.
- **Tous les âges :** en plus, double authentification, questionnaire complet, et une évaluation : 100 joueurs différents, vérifiés et « très engagés », en 60 jours. Pour les plus jeunes, s'ajoute un abonnement de deux mois ou des frais remboursables. Ces règles ont changé en novembre 2026 : **les relire avant de publier**.
- Jusqu'à 10 amis peuvent essayer avant la sortie.
- Garder un contenu léger : pas de sang, pas de corps abîmés. Renommer l'élément « sang ».

Le créateur se connecte, vérifie son âge, accepte les conditions, fixe les prix et publie **lui-même**. Claude prépare tout le reste. Aucun mot de passe, cookie ou clé dans le chat ni dans le dépôt.

---

## 9. Comment le construire

### Organisation [PROPOSÉ]
```
src/
  serveur/     Combat, Boss/, Progression, Sauvegarde, Achats, Mesures, Equipes
  client/      Entrees, Camera, Annonces, Effets, Interface/
  partage/     Reglages/ (Classes, Boss, Difficulte, Armes), Types, Reseau
```
- **Rojo** relie ces fichiers à Roblox Studio : Claude peut les écrire, et Git les suit. Demander avant d'installer.
- `--!strict` partout. Aucun chiffre réglable dans le code : tout dans `Reglages/`.
- Un seul endroit pour toutes les demandes venant des joueurs.

### Sécurité
Le joueur **demande**, le serveur **décide**. Dégâts, butin, argent, niveaux et notes sont calculés sur le serveur. Vérifier type, distance, recharge et fréquence de chaque demande. Lire tout modèle gratuit avant usage : il peut cacher un script.

### Sauvegarde
`DataStoreService` sur le serveur, avec `pcall` et `UpdateAsync` **[VÉRIFIÉ]**. Un numéro de version dans chaque sauvegarde. Enregistrer au départ du joueur, à la fermeture du serveur et de temps en temps. Si la lecture échoue, **ne pas écrire par-dessus** : prévenir le joueur. Ne jamais essayer sur les vraies sauvegardes.

### Image
Les modèles actuels sont en style dessin animé low poly. Pour que ça ne « fasse pas Roblox » : une palette par arène, silhouettes fortes, matières travaillées (`SurfaceAppearance`), lumière et brume réglées, animations propres à chaque classe, interface dessinée. Juger sur captures, en refaisant ce qui est raté.

### Vitesse
Viser 60 images par seconde sur un téléphone moyen. Peu de lumières avec ombres, effets réutilisés, décor immobile ancré, collisions simples. Un boss de 21 m avec des effets pour quatre joueurs est le cas à mesurer, sur un vrai téléphone.

---

## 10. Les étapes, avec un arrêt à chacune

| Étape | Contenu | On continue si… |
|---|---|---|
| **0. Décisions** | Les cinq questions de la partie 1, compte et outils prêts | il a répondu |
| **1. Un coup, une parade** | Sol gris, un samouraï, un mannequin qui attaque, à deux, avec du retard | parer est agréable à 200 ms |
| **2. Un vrai combat** | Grosh dans son arène, annonces, note, à quatre | il veut rejouer tout de suite |
| **3. La boucle** | Hall, progression, sauvegarde, funnels A et B, téléphone | un inconnu joue sans aide |
| **4. Essai privé** | Ses amis, puis quelques inconnus | le premier boss est battu par la plupart |
| **5. Première version** | 3 classes, 3 boss, tenues, funnels C et D | l'image et le titre sont prêts |
| **6. Sortie et suite** | Lire les chiffres, corriger la plus grosse chute, puis ajouter du contenu | des inconnus reviennent |

À l'étape 6, si des inconnus ne reviennent pas après plusieurs corrections, le lui dire franchement et décider avec lui. **Ne pas construire le monde ouvert pour sauver un combat qui n'amuse pas.**

---

## 11. Travailler avec lui

- Français simple. Il dicte souvent à la voix : chercher le sens d'un mot bizarre.
- Montrer des images et des vidéos tôt. Dire ce qui n'a pas été essayé.
- Avancer seul pendant une étape ; s'arrêter à la fin pour son avis.
- Demander avant : payer, publier, supprimer, télécharger, installer.
- Tout sur le disque D:, rien sur C:. Fenêtres d'essai sur son deuxième écran.
- Économiser les tokens : Fable pour le très compliqué, Opus pour l'intermédiaire, Sonnet pour le tout simple. Peu d'agents.
- Les secrets du jeu Godot (`docs/HISTOIRE.md`) ne vont ni dans la boutique, ni dans les images, ni dans la description sans son accord.
- Il a une compétence à installer, `createur-de-jeux`, avec ses goûts et la méthode. Corriger sa branche Roblox au fil du projet.

## 12. Pas vérifié
- Aucun fichier importé dans Studio, aucun code exécuté.
- Limites de taille des textures et de quantité des sauvegardes : à lire avant l'étape 3.
- Délai d'affichage des funnels, nombre de joueurs nécessaire : non trouvés.
- L'intérêt d'inconnus pour le jeu : seuls des amis l'ont essayé.
- Les règles de Roblox changent souvent : relire les pages ci-dessous.

## Sources officielles, lues le 01/01/2027
- [Funnels](https://create.roblox.com/docs/production/analytics/funnel-events) et [types de mesures](https://create.roblox.com/docs/production/analytics/event-types)
- [Recommandation des jeux](https://create.roblox.com/docs/discovery)
- [Publication pour tous les âges](https://create.roblox.com/docs/production/publishing/kids-and-select) et [annonce sur la publication simplifiée](https://devforum.roblox.com/t/a-simpler-path-to-publish-plus-invite-early-testers/4930524)
- [Passes](https://create.roblox.com/docs/production/monetization/passes), [produits](https://create.roblox.com/docs/production/monetization/developer-products), [hasard payant](https://create.roblox.com/docs/production/monetization/paid-random-items), [revenus](https://create.roblox.com/docs/production/monetization/economics)
- [Règles des modèles 3D](https://create.roblox.com/docs/art/modeling/specifications)
- [Sauvegardes](https://create.roblox.com/docs/cloud-services/data-stores)
