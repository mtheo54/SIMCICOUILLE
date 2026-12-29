# ÉTAPE 2 : l'ambiance de nuit. Marche sur la carte ouverte, même si la ville a été importée autrement (les lampes suivent le plan du quartier).
import os, sys, math
import unreal
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import importlib, sakasa
importlib.reload(sakasa)
from sakasa import *

LAMPES_DU_PLAN = True    # False : garde tes propres lampes et ne pose que ciel, brouillard, reflets et image
STAT = unreal.ComponentMobility.STATIC


def unique(cls, nom):
    """réutilise le brouillard / ciel / volume déjà présent dans la carte plutôt que d'en empiler un second"""
    L = acteurs(cls)
    if len(L) > 1:
        alerte('%d acteurs %s dans la carte : un seul devrait rester' % (len(L), nom))
    return L[0] if L else nouvel(cls, nom, 'Ambiance')


def ciel():
    c = unique(unreal.SkyLight, 'Ciel_SkyLight').get_component_by_class(unreal.SkyLightComponent)
    c.set_mobility(STAT)
    cub = EAL.load_asset(JEU + '/Textures/T_CielUni')
    if not cub:
        f = os.path.join(KIT, 'Textures', 'T_CielUni.hdr')
        t = unreal.AssetImportTask()
        regle(t, filename=f, destination_path=JEU + '/Textures', destination_name='T_CielUni', automated=True, save=True)
        unreal.AssetToolsHelpers.get_asset_tools().import_asset_tasks([t])
        cub = EAL.load_asset(JEU + '/Textures/T_CielUni')
    r, g, b = reglages.CIEL['couleur']
    if isinstance(cub, unreal.TextureCube):
        regle(c, source_type=unreal.SkyLightSourceType.SLS_SPECIFIED_CUBEMAP, cubemap=cub)
    else:
        alerte("ciel uni non importé en cubemap : le Sky Light capturera la scène, son intensité sera à revoir à l'œil")
    regle(c, light_color=unreal.Color(r=r, g=g, b=b, a=255), intensity=reglages.CIEL['intensite'], lower_hemisphere_is_black=False, real_time_capture=False)
    # le ciel visible : un dôme peint, sans lumière ni ombre
    efface('Dome')
    from materiaux import Graphe, F3, P
    m = Graphe('M_Ciel_Nuit', shading_model=unreal.MaterialShadingModel.MSM_UNLIT, two_sided=True)
    pos = m.noeud(unreal.MaterialExpressionWorldPosition)
    e = m.code('ciel', 'float h = saturate(normalize(W).z);\nfloat3 c = lerp(float3(.049, .072, .118), float3(.023, .040, .084), smoothstep(0., .22, h));\n'
               'return lerp(c, float3(.006, .013, .034), smoothstep(.12, .7, h));', [('W', pos, '')], F3)
    m.sort(e, '', P.MP_EMISSIVE_COLOR)
    mat = m.fini()
    d = nouvel(unreal.StaticMeshActor, 'Ciel_Dome', 'Dome')
    k = d.static_mesh_component
    k.set_mobility(STAT)
    k.set_static_mesh(EAL.load_asset('/Engine/BasicShapes/Sphere'))
    k.set_material(0, mat)
    regle(k, cast_shadow=False, lightmap_type=unreal.LightmapType.FORCE_VOLUMETRIC)
    k.set_collision_enabled(unreal.CollisionEnabled.NO_COLLISION)
    d.set_actor_scale3d(unreal.Vector(1000, 1000, 1000))


def brouillard():
    b = reglages.BROUILLARD
    c = unique(unreal.ExponentialHeightFog, 'Brouillard').get_component_by_class(unreal.ExponentialHeightFogComponent)
    regle(c, fog_density=b['densite'], fog_height_falloff=b['decroissance'], start_distance=b['depart_m'] * 100, fog_max_opacity=b['opacite_max'],
          fog_inscattering_luminance=unreal.LinearColor(*b['couleur'], 1), enable_volumetric_fog=False)


def lampes(S):
    n = efface('Lampes')
    if n:
        dit('%d lampes du kit retirées avant de reposer' % n)
    sp = sorted((l for l in S['lumieres'] if l['t'] == 'spot'), key=lambda l: l['p'][0] ** 2 + l['p'][2] ** 2)
    dyn = {id(l) for l in sp[:max(0, min(2, reglages.LAMPES['ombres_dynamiques']))]}
    for i, l in enumerate(S['lumieres']):
        spot, dy = l['t'] == 'spot', id(l) in dyn
        a = nouvel(unreal.SpotLight if spot else unreal.PointLight, '%s_%04d%s' % (l['k'], i, '_OMBRE' if dy else ''),
                   'Lampes/' + ('pieces' if l['t'] == 'piece' else 'rue'), rot=unreal.Rotator(roll=0, pitch=-90, yaw=0) if spot else None)
        a.set_actor_location(point(l['p']), False, True)
        c = a.get_component_by_class(unreal.SpotLightComponent if spot else unreal.PointLightComponent)
        c.set_mobility(unreal.ComponentMobility.MOVABLE if dy else STAT)
        c.set_intensity_units(unreal.LightUnits.CANDELAS)
        f = reglages.LAMPES['force'] * (reglages.LAMPES['force_pieces'] if l['t'] == 'piece' else 1)
        c.set_intensity(l['cd'] * f)
        c.set_light_color(unreal.LinearColor(*l['c'], 1), True)
        c.set_attenuation_radius(l['r'] * 100)
        regle(c, source_radius=6.0, use_temperature=False)
        if spot:
            c.set_outer_cone_angle(l['a'])
            c.set_inner_cone_angle(l['a'] * .35)
        regle(c, cast_shadows=True, cast_static_shadows=True, cast_dynamic_shadows=dy)
    dit('%d lampes posées, dont %d avec ombre dynamique' % (len(S['lumieres']), len(dyn)))


def reflets(S):
    efface('Reflets')
    for i, (x, y, z, r) in enumerate(S['captures']):
        a = nouvel(unreal.SphereReflectionCapture, 'Reflet_%02d' % i, 'Reflets')
        a.set_actor_location(point([x, y, z]), False, True)
        regle(a.get_component_by_class(unreal.SphereReflectionCaptureComponent), influence_radius=r * 100.0)


def image():
    v = unique(unreal.PostProcessVolume, 'Image_PostProcess')
    regle(v, unbound=True, enabled=True)
    q, s = reglages.IMAGE, v.get_editor_property('settings')
    v4 = lambda a, b=None, c=None: unreal.Vector4(a, a if b is None else b, a if c is None else c, 1.0)
    P = dict(
        auto_exposure_method=unreal.AutoExposureMethod.AEM_MANUAL, auto_exposure_bias=q['exposition'], auto_exposure_apply_physical_camera_exposure=False,
        color_contrast=v4(q['contraste']), color_saturation=v4(q['saturation']), color_gain_shadows=v4(*q['ombres']), color_gain_highlights=v4(*q['clairs']),
        bloom_method=unreal.BloomMethod.BM_SOG, bloom_intensity=q['bloom'], bloom_threshold=q['bloom_seuil'], vignette_intensity=q['vignette'],
        ambient_occlusion_intensity=q['ao_intensite'], ambient_occlusion_radius=q['ao_rayon_cm'], ambient_occlusion_radius_in_ws=True,
        motion_blur_amount=0.0, film_grain_intensity=0.0,
        dynamic_global_illumination_method=unreal.DynamicGlobalIlluminationMethod.NONE, reflection_method=unreal.ReflectionMethod.SCREEN_SPACE,
        screen_space_reflection_intensity=q['reflets_intensite'], screen_space_reflection_quality=q['reflets_qualite'],
        screen_space_reflection_max_roughness=q['reflets_rugosite_max'])
    for nom, val in P.items():
        regle(s, **{'override_' + nom: True, nom: val})
    v.set_editor_property('settings', s)


def sol_et_neons():
    """remet les valeurs de reglages.py dans les matières du kit, si elles existent"""
    for n in EAL.list_assets(JEU + '/Materiaux') if EAL.does_directory_exist(JEU + '/Materiaux') else []:
        m = EAL.load_asset(str(n))
        if isinstance(m, unreal.MaterialInstanceConstant):
            V = {'Force_Neons': reglages.NEONS} if 'Vitre' not in m.get_name() else {}
            if m.get_name().startswith('MI_Sol_'):
                V.update(Rugosite_Humide=reglages.SOL['rugosite_humide'], Rugosite_Seche=reglages.SOL['rugosite_seche'], Quantite_Eau=reglages.SOL['quantite_eau'])
            for k, x in V.items():
                MEL.set_material_instance_scalar_parameter_value(m, k, x)
            MEL.update_material_instance(m)


def controle():
    """compte ce qui est interdit dans le profil Performance"""
    n = 0
    for a in acteurs(unreal.Light):
        c = a.get_component_by_class(unreal.LightComponent)
        if c.get_editor_property('mobility') != STAT and c.get_editor_property('cast_shadows') and c.get_editor_property('cast_dynamic_shadows'):
            n += 1
    (alerte if n > 2 else dit)('lumières avec ombre dynamique : %d (maximum 2)' % n)


def calcul():
    v = acteurs(unreal.LightmassImportanceVolume)
    if not v:
        a = nouvel(unreal.LightmassImportanceVolume, 'Zone_Lumiere', 'Ambiance', (0, 0, 1700))
        a.set_actor_scale3d(unreal.Vector(95, 52, 19))
        _, e = a.get_actor_bounds(False)
        if e.x < 5000:
            alerte('la zone Lightmass Importance Volume est vide : pose-la à la main autour du quartier (190 x 104 x 38 m)')
    w = sous(unreal.UnrealEditorSubsystem).get_editor_world().get_world_settings()
    regle(w, force_no_precomputed_lighting=False)
    s = w.get_editor_property('lightmass_settings')
    regle(s, num_indirect_lighting_bounces=3, volume_lighting_method=unreal.VolumeLightingMethod.VLM_VOLUMETRIC_LIGHTMAP, volumetric_lightmap_detail_cell_size=150.0)
    w.set_editor_property('lightmass_settings', s)


def main():
    S = scene()
    ciel()
    brouillard()
    if LAMPES_DU_PLAN:
        lampes(S)
    reflets(S)
    image()
    sol_et_neons()
    calcul()
    controle()
    sous(unreal.LevelEditorSubsystem).save_current_level()
    bilan('Étape 2')
    dit("Il reste à calculer la lumière : lance 4_calculer_la_lumiere.py (l'image est fausse tant que ce n'est pas fait).")


main()
