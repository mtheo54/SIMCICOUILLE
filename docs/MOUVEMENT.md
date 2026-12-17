# Mouvements : liberté absolue

Objectif : des déplacements **rapides, fluides et techniques**, à mi-chemin entre les shooters à mobilité avancée (course sur les murs, glissades, propulsions) et les jeux de mouvement nerveux (dash, écrasement au sol, conservation de l'élan). On doit pouvoir aller **partout** : sur les toits, les murs, les falaises, les plafonds de l'Envers.

Tout le monde a la base. L'**Athlète** pousse tout plus loin, et les **pouvoirs** s'y ajoutent.

---

## 1. La base (tous les joueurs)

| Mouvement | Commande (clavier) | Effet |
|---|---|---|
| Sprint | Maj | Course rapide, consomme de l'endurance. |
| Glissade | Ctrl en courant | Glisse au sol en gardant toute sa vitesse ; accélère en descente. |
| Saut glissé | Espace pendant une glissade | Saut long qui conserve l'élan de la glissade. |
| Rétablissement | Espace face à un rebord | Agrippe et escalade automatiquement les rebords et les murets. |
| Course murale | Saut contre un mur en courant | Court sur le mur pendant 1,5 s. |
| Saut mural | Espace pendant une course murale ou contre un mur | Rebondit d'un mur à l'autre (3 fois d'affilée maximum). |
| Dash | Double appui sur une direction, ou A | Propulsion courte dans n'importe quelle direction, même en l'air. **3 charges** qui se rechargent en 1,5 s chacune. |
| Écrasement | Ctrl en l'air | Plonge droit vers le sol, avec une onde de choc à l'impact. |
| Saut rebond | Espace juste après un écrasement | Rebondit plus haut que le saut normal ; plus on tombe de haut, plus on rebondit. |
| Roulade de réception | Ctrl au moment de toucher le sol | Annule une partie des dégâts de chute. |
| Rebond sur ennemi | Saut sur la tête de quelqu'un | Rebondit et le déséquilibre. |
| Parade | Frapper au bon moment | Renvoie un projectile (balle, sort, roquette) vers son tireur. |
| Nage et plongée | – | Nage rapide, plongeon depuis les hauteurs. |

### L'élan
- **La vitesse se conserve** : un dash enchaîné avec une glissade puis un saut glissé garde toute la vitesse accumulée.
- **Contrôle en l'air** : on peut infléchir sa trajectoire en plein saut.
- **Pentes** : glisser en descente accélère, ce qui permet de traverser une ville en enchaînant toits et rampes.
- Les joueurs doués pourront enchaîner des mouvements très techniques. C'est voulu : le talent est récompensé.

### Le grappin (équipement)
Fabriqué par les Ingénieurs et les Scientifiques, mais utilisable par tous :
- s'accrocher à un point et **se balancer** ;
- se **tirer** vers un mur ou un véhicule en marche ;
- **attirer** un objet ou un ennemi léger vers soi.

---

## 2. L'Athlète (spécialité)

| Niveau | Ce qui change |
|---|---|
| 1 | Course murale de 3 s, 4 sauts muraux d'affilée. |
| 5 | Course murale tant qu'il reste de l'endurance ; saltos qui évitent les balles. |
| 10 | Triple saut ; écrasement plus puissant qui projette les gens autour. |
| 15 | 4 charges de dash ; vitesse maximale relevée ; l'élan n'est jamais perdu en touchant le sol. |
| 20 | Ralenti en l'air quand on vise ; dash qui traverse les ennemis. |

---

## 3. Mouvements et pouvoirs

Les pouvoirs s'ajoutent aux mouvements de base :

| Élément | Effet sur le mouvement |
|---|---|
| Air | Double saut supplémentaire, planer. |
| Vélocité | Dash plus long et plus rapide. |
| Glace | Crée une rampe de glace devant soi et glisse dessus. |
| Foudre | Le dash devient une téléportation courte. |
| Gravité | Change sa propre gravité : marcher sur les murs et les plafonds. |
| Télékinésie | Se propulser en poussant sur les objets autour. |
| Terre | Fait jaillir un pilier sous ses pieds pour monter. |
| Eau | Surf sur une vague, nage très rapide. |
| Vapeur | Propulsion verticale. |
| Antigravité | Planer longtemps, vol stationnaire. |

---

## 4. Dans l'Envers

- On peut faire une **course murale sur n'importe quelle surface** équipée de plaques de gravité.
- Les **lignes de bascule** changent le sens du « bas » : un saut peut finir au plafond.
- Sur les **petites planètes**, un saut assez fort met en orbite autour : on peut en faire le tour en l'air.
- Les **canons à gravité** propulsent d'une île à l'autre, et on peut enchaîner avec des dashs pour corriger sa trajectoire.

---

## 5. La jauge de style

- Varier les mouvements et les attaques (dash, course murale, parade, écrasement, sorts…) fait monter une **jauge de style**, de D à S.
- Répéter toujours la même chose la fait redescendre.
- Elle rapporte de la **popularité et des gains de paris dans les Fosses**, et sert aux **défis de parcours** en ville.

---

## 6. Équité
- En arène, le **mode équitable** donne à tous le même ensemble de mouvements et les mêmes statistiques.
- Les dégâts de l'écrasement et du rebond sur ennemi sont plafonnés.
- Le grappin a un temps de recharge en combat.

---

## 7. Notes techniques (Godot)
- **Contrôleur de personnage sur mesure** :
  - une machine à états (au sol, en glissade, sur un mur, en l'air, en écrasement, au grappin) ;
  - le « haut » du personnage suit la gravité locale, pour l'Envers.
- **Animations** : placement automatique des pieds et des mains sur les murs et les rebords, pour que les courses murales et les rétablissements aient l'air naturels.
- **En ligne** : le mouvement est calculé tout de suite chez le joueur, puis corrigé par le serveur. C'est indispensable pour des déplacements aussi rapides.
