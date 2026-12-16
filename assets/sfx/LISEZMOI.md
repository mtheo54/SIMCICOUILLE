# Pack de sons réels (optionnel)

Le jeu synthétise tous ses sons. Pour les remplacer par de vrais enregistrements, dépose les fichiers
(.mp3, .ogg ou .wav) dans ce dossier et crée `index.json` qui associe chaque nom de son à un fichier
ou à une liste de variantes (une est tirée au hasard à chaque lecture) :

```json
{
  "gunshot_pistol": ["pistol_1.wav", "pistol_2.wav"],
  "gunshot_smg": "smg.wav",
  "gunshot_shotgun": "shotgun.wav",
  "crash": ["crash_1.ogg", "crash_2.ogg"],
  "crash_big": "crash_big.ogg"
}
```

Noms reconnus : `gunshot_pistol`, `gunshot_smg`, `gunshot_shotgun`, `gun_empty`, `reload`, `ricochet`,
`hitmarker`, `punch`, `swing`, `bodyfall`, `thud`, `crash`, `crash_big`, `door`, `footstep`, `cash`,
`pickup`, `ding`, `beep`.
Un nom absent garde son son synthétisé. Sans `index.json`, rien ne change.
