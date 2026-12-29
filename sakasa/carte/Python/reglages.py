# Tous les réglages de l'ambiance SAKASA, au même endroit. Modifie ici, puis relance 2_ambiance.py.
CIEL = dict(couleur=(10, 20, 36), intensite=24.0)            # Sky Light : bleu nuit #0A1424, statique
LAMPES = dict(
    force=1.0,                                               # multiplie toutes les lampes
    force_pieces=1.0,                                        # multiplie les lampes à l'intérieur des immeubles
    ombres_dynamiques=2)                                     # jamais plus de 2 (les lampadaires les plus proches du centre)
BROUILLARD = dict(densite=0.375, decroissance=1.0, depart_m=10.0, opacite_max=0.90,
                  couleur=(0.046, 0.070, 0.118))             # Exponential Height Fog, bleu-gris sombre
SOL = dict(rugosite_humide=0.15, rugosite_seche=0.75, quantite_eau=0.0)  # quantite_eau : -0.1 = sec, +0.1 = trempé
NEONS = 2.85                                                 # force des surfaces lumineuses (enseignes, lanternes)
IMAGE = dict(
    exposition=-0.6,                                         # manuelle, ne varie jamais pendant le combat. Trop sombre : 0.0
    contraste=1.10, saturation=1.06,
    ombres=(0.90, 0.99, 1.16), clairs=(1.06, 1.00, 0.93),    # ombres froides, hautes lumières chaudes
    bloom=0.35, bloom_seuil=1.0, vignette=0.34,
    ao_intensite=0.5, ao_rayon_cm=70.0,
    reflets_intensite=100.0, reflets_qualite=35.0, reflets_rugosite_max=0.45)
