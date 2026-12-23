// Arbres en trois niveaux : le modèle complet n'est posé qu'autour du héros (scripts/monde/arbres.gd),
// et les modèles simplifiés s'effacent dans ce même cercle.
global uniform vec3 arbres_centre;
global uniform float arbres_rayon;
uniform float complet = 0.0;
bool efface(vec3 pied) { return complet < 0.5 && distance(pied.xz, arbres_centre.xz) < arbres_rayon; }
