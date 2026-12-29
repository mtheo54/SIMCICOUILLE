# Données tirées du prototype web validé

- `terrain.json` : le sol découpé en 800 plaques, regroupées en 184 blocs. Pour chaque bloc : son contour, son immeuble s'il en porte un, et le moment de sa chute (`chute_pct`, en % du combat). 37 blocs ne tombent jamais : la place et les immeubles 4, 14, 19 et 29.
- `solidite.json` : les cinq niveaux de solidité, la force de chaque coup, et le niveau de chaque objet.

Les noms `SM_…` sont ceux du kit Unreal (`carte/Meshes`). Les positions sont en mètres, Y vers le haut, comme dans `carte/Donnees/scene.json`. La conversion vers Unreal est faite par `point()` et `pose()` dans `carte/Python/sakasa.py`.

Ces nombres viennent d'un essai web, avec 100 points de vie par joueur. **Pour la vie, les dégâts et les vitesses des combattants, c'est le dossier PDF qui commande.** Pour la solidité du décor et l'ordre des chutes, ce sont ces fichiers.
