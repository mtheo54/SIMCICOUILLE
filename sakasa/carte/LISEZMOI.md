# Kit SAKASA pour Unreal Engine 5.8

Ce kit importe le quartier, puis règle la nuit, le brouillard, le sol mouillé et l'image finale.

**À savoir avant de commencer :** il n'a jamais tourné dans un vrai Unreal. Les scripts ont été essayés sur une imitation d'Unreal bâtie sur la liste des commandes de la version 5.6. Essaie-le dans un projet neuf ou sur une copie du tien.

## Préparer
1. Décompresse ce dossier sur `D:`, par exemple `D:\SAKASA\kit`. Garde les quatre dossiers ensemble.
2. Crée un projet Unreal 5.8 vide sur `D:`.
3. Dans Edit > Plugins, active **Python Editor Script Plugin** et **Interchange** (import glTF), puis redémarre.

## Lancer
Dans Tools > Execute Python Script, lance les fichiers du dossier `Python` dans cet ordre :

| Ordre | Fichier | Ce qu'il fait |
|---|---|---|
| 1 | `3_profil_performance.py` | Profil Performance. **Redémarre Unreal ensuite.** |
| 2 | `1_importer_la_ville.py` | Importe la ville. Le premier import est long. |
| 3 | `2_ambiance.py` | Ciel, lampes, brouillard, reflets, image finale. |
| 4 | `4_calculer_la_lumiere.py` | Calcule la lumière. Sans cette étape, l'image n'est pas la bonne. |
| 5 | `5_mesurer_les_fps.py` | Mesure les images par seconde sur 8 vues. |

La ville est déjà dans ton projet ? Ouvre ta carte et lance seulement 3, 2, 4 et 5. Dans `2_ambiance.py`, mets `LAMPES_DU_PLAN = False` pour garder tes propres lampes. Le sol mouillé ne s'applique qu'aux matières importées par ce kit.

## Régler
Tout est dans `Python/reglages.py`. Change une valeur, puis relance `2_ambiance.py`.
- Trop sombre : `exposition` à 0.0. Trop clair : -1.0.
- Sol trop mouillé : `quantite_eau` à -0.1.
- Brouillard trop épais : `densite` à 0.25.
- Si tu changes le ciel ou les lampes, relance aussi l'étape 4.

## Mesurer sur la Radeon 860M
Lance l'étape 5 une fois avec `AMBIANCE = True`, puis une fois avec `False`. L'écart est le coût des reflets, de l'ombre de contact, du bloom et du brouillard. Le résultat est dans `Saved/SAKASA_fps.csv`. L'éditeur ralentit le jeu : pour le chiffre définitif, lance en Standalone Game et tape `stat unit`. L'objectif est de 60 images par seconde, soit 16,6 ms.

## Revenir en arrière
L'étape 3 garde une copie de `Config/DefaultEngine.ini`, nommée `DefaultEngine.ini.avant_sakasa_` suivi de la date. Ferme Unreal, supprime le nouveau fichier et rends son nom à la copie.

## En cas de message rouge
Copie les lignes qui commencent par `SAKASA` ou `Error` dans la fenêtre Output Log et envoie-les-moi.
