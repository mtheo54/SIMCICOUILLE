# ÉTAPE 4 : calcule la lumière et les reflets d'avance. Brouillon d'abord ; passe QUALITE à 'finale' quand l'image te plaît.
import os, sys
import unreal
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sakasa import *

QUALITE = 'brouillon'      # 'brouillon' ou 'finale'
q = unreal.LightingBuildQuality
if sous(unreal.LevelEditorSubsystem).build_light_maps(q.QUALITY_PRODUCTION if QUALITE == 'finale' else q.QUALITY_PREVIEW, True):
    sous(unreal.LevelEditorSubsystem).save_current_level()
    dit('lumière calculée (%s)' % QUALITE)
else:
    alerte('le calcul de la lumière a échoué : regarde Window > Message Log > Lighting Results')
