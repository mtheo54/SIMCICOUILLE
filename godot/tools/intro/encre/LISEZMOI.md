# Clips de l'intro, style encre sur parchemin

Tout se lance depuis ce dossier. Modèles libres (Apache 2.0), environ 34 Go, jamais versés dans le dépôt.

## Installer
```
python -m venv v            puis l'activer
pip install torch           (version CUDA sur pytorch.org si carte Nvidia)
pip install -r requis.txt
python installe.py
```

## Fabriquer un plan
1. `python dessin.py yeti,grosh 1 1024 576` : dessine l'image de départ à partir des planches (`src/`) et des descriptions (`plans.py`). Le chiffre 1 est la graine : en changer donne un autre dessin.
2. Écrire le mouvement en anglais dans `prompts/yeti.txt` (modèle : `prompts/hydre.txt`), un seul mouvement clair par plan.
3. `python film.py yeti img/yeti_1.png 832 480 49 1 prompts/yeti.txt` : l'anime, résultat dans `film/`.
4. `python couleur.py film/yeti.mp4 img/yeti_1.png film/yeti_c.mp4 12` : coupe les premières images, où le décor change, et ramène les couleurs du dessin avec une seule correction pour tout le plan.
5. `node titre.js` puis `bash monte.sh` : aperçu avec nom, sous-titre, voix et ambiance (il faut ffmpeg, node avec playwright, et bash).

## Temps
- Sans carte graphique (4 coeurs, 16 Go) : 2 min 30 par dessin, 11 min pour 49 images animées. Testé.
- Avec une carte Nvidia : prise en charge écrite, **pas encore testée**. Plus de 13 Go de mémoire vidéo : modèle entier sur la carte ; moins : chargé bloc par bloc. On peut alors monter à 1280x704 et 121 images.

## Dossiers
`src/` planches données au modèle, `img/` dessins, `clips/` clips finis et clips du créateur, `planches/` toutes les planches de référence.
