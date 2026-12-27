# Bilan d'optimisation (27/12/2026)

Demandé par le créateur : recherches, relecture de tout le code, mesures. Le bilan lui-même n'a rien modifié.

## Fait ensuite, sur sa demande : plus d'images, même image
Sa règle (27/12/2026) : **chaque niveau de qualité garde exactement son image** ; on ne gagne que sur du travail qui ne se voit pas. Les idées qui dégradent l'image (textures plus petites en Bas, ombres en 2 tranches) sont donc écartées.

Ancien et nouveau code mesurés en alternance, deux fois chacun, 1080p, RX 9060 XT. Images par seconde, moyenne des deux :

| Lieu | Haut avant | Haut après | Bas avant | Bas après |
|---|---|---|---|---|
| Village | 117 | 138 | 208 | 275 |
| Forêt | 137 | 160 | 326 | 376 |
| Grand large | 191 | 202 | 414 | 464 |
| Centre-ville du dessous | 100 | 115 | 153 | 185 |
| Vieux quartier | 108 | 136 | 204 | 238 |
| Bois luisant | 143 | 188 | 260 | 309 |
| Canyon | 221 | 246 | 312 | 330 |

Environ 17 % de plus en moyenne. Le gain est presque tout **côté processeur** : le temps de la carte graphique n'a guère changé. Une machine freinée par sa carte (puce intégrée) y gagnera donc moins. Pas mesuré sur une petite carte.

- **Interface** : la redessiner coûtait 1,2 ms par image en Haut ; affichée sans être redessinée, presque rien. Cinq morceaux qui ne se redessinent que s'ils changent.
- **Objets soudés** (`Leger.souder`, `Leger.rassembler`) : 2 900 → 2 500 dessins au village.
- **Oiseaux** : seuls le corps et les ailes font de l'ombre. **Habitants** dans le dos de la caméra : leur pose ne se calcule plus.
- Essayé sans gain, annulé ou laissé : la copie d'écran des effets d'impact, le lissage 2D, une lecture de texture en trop dans les nuages.

## Mesures (RX 9060 XT, Ryzen 5 7500F, synchro coupée)
| Lieu | Haut, 1080p | Bas, 1366 × 768 |
|---|---|---|
| Village | 141 | 252 |
| Forêt | 167 | 380 |
| Centre-ville du dessous | 118 | 173 |
| Vieux quartier | 117 | 248 |
| Canyon | 263 | 347 |

Images par seconde. D'un essai à l'autre, un même lieu varie d'environ 10 à 15 % (village en Bas : 252 puis 282) : un petit gain ne se verra pas dans ces chiffres. Pas mesuré sur une petite carte.

- Village en Haut : une image dure 7,1 ms, la carte travaille 4,4 ms. Centre-ville : 8,5 ms, dont 6,3 pour la carte. C'est donc en partie le processeur qui limite, en préparant 2 900 à 3 600 dessins par image.
- Tous les scripts réunis : moins de 1 ms par image au village en Bas.
- Mémoire vidéo en ville : 1,27 Go en Haut, encore 1,06 Go en Bas.
- Chargement, d'après les journaux du jeu : 21 à 24 s d'ordinaire, dont 11 à 13 s pour bâtir la ville du dessous et environ 4 s pour le monde du dessus. Un lancement a pris 56 s, dont 24 s sur les créatures (sans doute la fabrication des shaders la première fois).

## Le code
231 fichiers, 88 380 lignes. Pas de gros bloc copié (12 lignes ou plus). Presque toutes les variables sont typées.
- 115 fonctions « jamais citées » : presque toutes sont des attaques appelées par un nom fabriqué (`call("_a_" + action)`). **Ne pas les effacer.**
- Vraiment inutiles : `Cite.dans_ilot`, `Hud._couleur_niveau`, `Game.owner_of`, `Monde._ips`, `Missions.rendues`, 11 variables locales, 13 variables ou constantes, 7 petites fonctions en double. Une centaine de lignes. Aucun effet sur la fluidité.
- Code de photos d'essai resté dans le jeu : environ 1 000 lignes (`monde.gd`, `arene.gd`). À sortir dans `tools/`.
- « Ancienne ville » (bouton de l'accueil) : environ 4 500 lignes, `assets/buildings` (126 Mo), sept sols (72 Mo), l'extension Terrain3D. Le jeu actuel ne se sert pas de ces ressources-là. À vérifier fichier par fichier : `scripts/player/human.gd` et une partie de `assets/props` servent encore.
- Très longues fonctions à découper pour s'y retrouver : `heros.gd _animer` (323 lignes), `matieres.gd mat` (268), `heros.gd _vivre` (235).

## Ce qu'on peut faire, du plus rentable au moins rentable
1. **Bâtir la ville plus vite** : garder le résultat sur le disque, ou répartir le calcul sur plusieurs cœurs. Vise 11 à 13 s de chargement. Travail moyen à gros.
2. **Ombres du soleil en 2 tranches au lieu de 4** en Moyen et Haut (4 est le réglage de Godot, jamais changé ici). Couper toutes les lumières enlève 1 260 dessins au village et 1 960 au centre-ville, et fait passer le village de 135 à 169 : c'est le plafond, le vrai gain sera plus petit. Petit travail.
3. **Réunir les maillages** : sans eux, le village passe de 135 à 228 (plafond). Continuer `Leger.Fonte`, surtout en ville. Travail moyen.
4. **Couches 2D cachées** : sans tout le 2D, 135 → 171 en Haut, 282 → 393 en Bas, alors que l'interface seule compte peu. Trouver quelle couche coûte. Petit travail.
5. **Textures plus petites en Bas** : 781 Mo d'images en ville, beaucoup pour une carte de 2 Go ou une puce intégrée. Travail moyen.
6. **Shader baker** à l'export (Godot 4.5 et plus), pas activé dans `publier.py`. Vise le premier lancement. Gain annoncé surtout pour D3D12 et Mac ; à mesurer pour Vulkan. Alourdit le jeu.
7. **Rendu « Mobile » pour les puces intégrées** : la documentation le dit parfois plus rapide sur scènes simples. Perd le brouillard en volume. À essayer sur la 860M avant tout.
8. Ranger le code et retirer l'ancienne ville : environ 200 Mo de moins à télécharger, pas d'images par seconde en plus.

## Mémoire et Radeon 860M (27/12/2026)
- Chez l'ami du créateur : 4 à 15 images par seconde et des plantages, écran 2,5K, 16 Go partagés entre le jeu, Windows et la carte. Rien n'a pu être mesuré sur sa machine.
- Ici, dans la ville en « Bas » : 6,3 Go réservés, 4,8 Go en mémoire vive ; sans l'affichage, 1,5 Go. Piste la plus probable, **pas prouvée** : la mémoire partagée se remplit.
- La taille de l'image seule n'explique pas la lenteur : sur la RX 9060 XT, passer de 1280 × 800 à 2560 × 1600 en Bas ne coûte que 0,3 à 0,8 ms.
- Il faut son journal (lignes « suivi ») pour savoir si c'est la carte, le processeur ou la mémoire qui bloque.

## Sources
- https://docs.godotengine.org/en/4.8/tutorials/performance/optimizing_3d_performance.html
- https://docs.godotengine.org/en/4.8/tutorials/performance/gpu_optimization.html
- https://docs.godotengine.org/en/4.8/tutorials/3d/lights_and_shadows.html
- https://docs.godotengine.org/en/4.8/tutorials/performance/pipeline_compilations.html
- https://docs.godotengine.org/en/4.8/engine_details/architecture/internal_rendering_architecture.html
- https://godotengine.org/releases/4.5/
- https://developer.valvesoftware.com/wiki/Source_2/Docs/Level_Design/Lighting
- https://developer.valvesoftware.com/wiki/Source_2/Docs/Level_Design/Visibility
