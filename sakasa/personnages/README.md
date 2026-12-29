# SAKASA Arena : les personnages avec leur squelette

Sept personnages prêts à importer dans Unreal Engine 5.8. Rien ici ne sert au jeu Godot (ONIRIQUE).

| Dossier | Personnage |
|---|---|
| `Samourai` | samouraï léger |
| `Sleepy` | samouraï lourd |
| `Gry` | athlète |
| `Omyll` | magicien léger |
| `SorcierNoir` | sorcier lourd (nom à choisir) |
| `Conducteur` | le Conducteur |
| `Blumenmann` | bagarreur lourd |

![Les sept personnages, pose neutre et essai de course](apercu.jpg)

Dans chaque dossier : `SK_<Nom>.fbx` et ses `textures/`.

## Le squelette
- **Le même pour tous** : 53 os, mêmes noms et même hiérarchie, avec les noms du mannequin d'Unreal (`pelvis`, `spine_01` à `03`, `clavicle_l`, `upperarm_l`, `hand_l`, doigts, `thigh_l`, `calf_l`, `foot_l`, `ball_l`…). Les longueurs d'os changent selon le gabarit.
- Pose de repos : bras légèrement écartés (pose en A). Échelle : centimètres.
- Quatre os au plus par point.
- Une animation d'une image, `Pose_<Nom>`, contient la pose de présentation (image 0 et 1).
- Les armes et objets tenus sont une maille à part, `SK_<Nom>_Equipement`, accrochée au même squelette (main, bassin ou dos).

**Ce n'est pas le squelette du mannequin UE5** : il n'a ni os de torsion, ni `spine_04` / `spine_05`, ni os `ik_`. Pour utiliser les animations du mannequin, il faut passer par un « IK Retargeter ».

## Importer dans Unreal
1. Glisser `SK_Samourai.fbx` dans le Content Browser, « Skeletal Mesh », sans choisir de squelette : Unreal crée `SK_Samourai_Skeleton`.
2. Pour les six autres, choisir ce même squelette à l'import, puis, dans l'arbre des os (Skeleton Tree), « Retargeting Options » : `Root` sur *Animation*, `pelvis` sur *Animation Scaled*, tous les autres os sur *Skeleton*.
3. Si les textures ne se branchent pas seules : `BaseColor` (sRGB), `Normal` (compression Normal Map, et cocher **Flip Green Channel** : elles sont au format OpenGL), `ORM` (décocher sRGB ; vert = rugosité, bleu = métal), `Emissive` quand il existe.
4. Cils et sourcils (PNG) : matière en « Masked », canal alpha dans Opacity Mask, « Two Sided ». Cheveux et barbes : « Two Sided ».

## Limites connues
- Pas encore essayé dans Unreal ; vérifié en relisant chaque FBX dans Blender.
- Aucune animation de combat ni d'arrivée, pas de niveaux de détail (LOD), pas de forme de collision (Physics Asset).
- Environ 70 000 à 120 000 triangles chacun : correct pour un personnage principal sur PC, à baisser avec les LOD.
- Dans les grands mouvements, un pantalon peut traverser un peu un pan de manteau.
- Capes, pans et jupes suivent les os : pour un vrai flottement, ajouter Chaos Cloth.
- Les effets (trou noir d'Omyll, pétales, éclipse, fissures, rails, étincelles) ne sont pas dans les modèles : à refaire en Niagara.

## Provenance
Corps, peau, yeux et cils : MPFB / MakeHuman (CC0). Trames de tissu et de métal : Poly Haven (CC0). Vêtements, armes et accessoires : fabriqués pour ce projet.
Les scripts qui accrochent les modèles au squelette sont dans `outils/`, pour mémoire (ils partent des scènes Blender de travail, qui ne sont pas dans le dépôt).
