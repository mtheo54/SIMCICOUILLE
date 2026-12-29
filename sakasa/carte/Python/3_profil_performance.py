# ÉTAPE 3 : profil Performance (Radeon 860M). Écrit dans Config/DefaultEngine.ini, après en avoir gardé une copie. Redémarre Unreal ensuite.
import os, sys, shutil, time
import unreal
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sakasa import *

SECTION = '[/Script/Engine.RendererSettings]'
V = {
    'r.AllowStaticLighting': 1,              # lumière calculée d'avance
    'r.DynamicGlobalIlluminationMethod': 0,  # pas de Lumen
    'r.ReflectionMethod': 2,                 # reflets d'écran (SSR)
    'r.MegaLights.EnableForProject': 0,      # pas de MegaLights
    'r.RayTracing': 0,
    'r.Shadow.Virtual.Enable': 0,            # ombres classiques, moins chères ici
    'r.GenerateMeshDistanceFields': 0,
    'r.VolumetricFog': 0,
    'r.AntiAliasingMethod': 4,               # TSR
    'r.ScreenPercentage': 66.67,             # 1280 x 720 agrandi en 1920 x 1080
    'r.TSR.History.ScreenPercentage': 100,
    'r.DefaultFeature.MotionBlur': 0,
    'r.DefaultFeature.AutoExposure': 0,
    'r.MotionBlurQuality': 0,
    'r.SSR.Quality': 2,
    'r.SSR.HalfResSceneColor': 1,
    'r.AmbientOcclusionLevels': 1,
    'r.BloomQuality': 4,
    'r.LightShaftQuality': 0,
    'r.CapsuleShadows': 1,                   # ombre douce sous les personnages, sans lampe
    'r.Shadow.MaxResolution': 1024,
    'r.Shadow.CSM.MaxCascades': 1,
    'r.MaxAnisotropy': 4,
    'r.Streaming.PoolSize': 1500,
}


def main():
    f = os.path.join(unreal.SystemLibrary.get_project_directory(), 'Config', 'DefaultEngine.ini')
    if not os.path.exists(f):
        raise RuntimeError('introuvable : ' + f)
    with open(f, 'rb') as h:
        brut = h.read()
    enc = 'utf-16' if brut[:2] in (b'\xff\xfe', b'\xfe\xff') else 'utf-8-sig' if brut[:3] == b'\xef\xbb\xbf' else 'utf-8'
    copie = f + time.strftime('.avant_sakasa_%Y%m%d_%H%M%S')
    shutil.copy2(f, copie)
    L = brut.decode(enc).splitlines()
    # retire seulement les lignes de cette section que l'on remplace
    out, dans = [], False
    for l in L:
        if l.strip().startswith('['):
            dans = l.strip() == SECTION
        if dans and l.split('=')[0].strip() in V:
            continue
        out.append(l)
    if SECTION not in [l.strip() for l in out]:
        out += ['', SECTION]
    i = [l.strip() for l in out].index(SECTION) + 1
    out[i:i] = ['%s=%s' % (k, v) for k, v in V.items()]
    with open(f, 'wb') as h:
        h.write(('\r\n'.join(out) + '\r\n').encode(enc))
    for k, v in V.items():
        if k not in ('r.AllowStaticLighting', 'r.RayTracing', 'r.MegaLights.EnableForProject', 'r.GenerateMeshDistanceFields'):
            commande('%s %s' % (k, v))
    dit('DefaultEngine.ini mis à jour. Copie gardée : ' + copie)
    dit("REDÉMARRE Unreal, puis lance 4_calculer_la_lumiere.py")


main()
