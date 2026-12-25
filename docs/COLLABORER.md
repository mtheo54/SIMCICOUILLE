# Travailler à plusieurs sur Onirique

Chacun travaille sur **sa propre branche**. Rien n'arrive dans le jeu des joueurs tant que le créateur ne l'a pas accepté.
Le plus simple est [GitHub Desktop](https://desktop.github.com) : tout se fait avec des boutons.

## La première fois
1. Accepter l'invitation reçue par mail ou sur GitHub (elle expire au bout de quelques jours).
2. Dans GitHub Desktop : *File > Clone repository*, choisir `mtheo54/SIMCICOUILLE`.
3. Installer **Godot 4.8 stable**, version standard (pas .NET), puis ouvrir `godot/project.godot`. Le premier import est long.

## À chaque nouveauté
1. *Fetch origin*, puis *Pull* : on part toujours de la dernière version.
2. *Branch > New branch*, depuis `claude/bold-cori-v1a1lp`, avec un nom clair, par exemple `classe-fury`.
3. Modifier, essayer dans Godot, écrire une phrase qui dit ce qui change, *Commit*, puis *Publish branch* (ou *Push*).
4. Cliquer sur *Create Pull Request* et prévenir le créateur. Il relit, on corrige au besoin, puis c'est ajouté au jeu.

## Si tu as déjà modifié une copie du jeu
Ne la recopie pas par-dessus le projet : tu effacerais ce qui a changé depuis. Crée une branche, refais-y seulement tes ajouts,
et dis de quelle version tu étais parti. En cas de doute, envoie ton dossier au créateur.

## À ne jamais faire
- **Pousser une étiquette `v…`** : elle publie aussitôt une version chez tous les joueurs. Seul le créateur publie.
- Pousser directement sur `claude/bold-cori-v1a1lp`.
- Mettre un mot de passe, une clé, ou une image, un son ou un modèle dont la licence ne permet pas de le redistribuer : **le dépôt est public**.

## Pour ajouter une classe
Lire `docs/SPECIALITES.md`, puis « Combat dans le monde », « Armes et atelier », « Talents » et « Jeu en ligne » dans `docs/PORTAGE_GODOT.md`.
Elle doit marcher au clavier, à la manette et en ligne. Contrôle rapide : `python godot/tools/essais/lance.py comp`.

Si tu utilises Claude Code, ouvre-le dans le dossier du projet : il lit `CLAUDE.md` tout seul. Dis-lui de lire aussi ce fichier et de rester sur ta branche :
les consignes de `CLAUDE.md` sur l'envoi direct et la publication ne valent que pour le créateur.
