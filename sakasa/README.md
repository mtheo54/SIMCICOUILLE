# SAKASA Arena : ce qui est prêt pour Unreal Engine 5.8

Rien ici ne sert au jeu Godot (ONIRIQUE).

| Dossier | Contenu | Par où commencer |
|---|---|---|
| `carte/` | Le quartier complet : morceaux de sol, immeubles, intérieurs, mobilier, textures, et les scripts qui remontent tout dans Unreal | `carte/LISEZMOI.md` |
| `carte/regles_destruction/` | Solidité de chaque objet et ordre de chute du terrain | `LISEZMOI.md` du dossier |
| `modeles/` | 15 objets détaillés : la locomotive du Conducteur (`decor_locomotive.glb`), armes, fourgonnette, cabine, distributeur, enseigne… | `modeles/LISEZMOI.txt` |
| `personnages/` | Les sept personnages avec leur squelette | `personnages/README.md` |

**Rien n'a encore été essayé dans un vrai Unreal.** Commencer dans un projet neuf, sur `D:`.

Les fichiers de `carte/` doivent rester ensemble : les scripts retrouvent les pièces par leur nom.

## Provenance
- Matières et mobilier de la carte : Poly Haven (CC0), allégés et retouchés. Immeubles, rues et enseignes : fabriqués pour le projet.
- `modeles/` : fabriqués avec Sculta pour le projet. Polices des étiquettes : voir les licences dans `modeles/textes/`.
- Dépôt public : ne jamais y mettre de ressources de Fab ou du Marketplace d'Unreal, même gratuites.
