# Clips de l'intro, style encre sur parchemin

Tout tourne sur le processeur (16 Go de mémoire, environ 40 Go de disque pour les modèles, jamais versés dans le dépôt).

1. `dessin.py yeti,grosh 1 1024 576` : dessine l'image de départ à partir d'une planche du jeu et d'une image de style (`src/`).
2. `film.py nom img/x.png 832 480 49 1 prompt.txt` : l'anime (49 images, environ 11 minutes).
3. `couleur.py clip.mp4 img/x.png sortie.mp4 12` : ramène le clip aux couleurs du dessin, une seule correction pour tout le plan.
4. `titre.js` puis `monte.sh` : nom du boss, sous-titre, voix et ambiance.

Modèles, tous sous licence Apache 2.0 : FLUX.2-klein-4B (`klein/`), FastWan2.2-TI2V-5B-FullAttn (`wan/`),
umt5-xxl-encoder-gguf Q8 (`wan/umt5-Q8.gguf`). `texte.py` lit l'encodeur couche par couche, sinon la mémoire déborde.
