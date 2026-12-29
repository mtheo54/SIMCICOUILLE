# ÉTAPE 1 : importe textures, matières et modèles, puis pose le quartier dans une carte neuve. Peut être relancé sans tout refaire.
import os, sys, time
import unreal
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import importlib, sakasa
importlib.reload(sakasa)
from sakasa import *
import materiaux
importlib.reload(materiaux)

INTERIEURS = True   # False : façades fermées seulement, import bien plus rapide
SES = sous(unreal.StaticMeshEditorSubsystem)
OUT = unreal.AssetToolsHelpers.get_asset_tools()


def tache(fichier, dossier, options=None):
    t = unreal.AssetImportTask()
    regle(t, filename=fichier, destination_path=dossier, destination_name=os.path.splitext(os.path.basename(fichier))[0],
          automated=True, replace_existing=True, save=False)
    if options:
        regle(t, options=options)
    return t


def textures():
    d = os.path.join(KIT, 'Textures')
    F = sorted(f for f in os.listdir(d) if f[0] == 'T')
    neufs = [f for f in F if not EAL.does_asset_exist(JEU + '/Textures/' + os.path.splitext(f)[0])]
    dit('textures à importer : %d' % len(neufs))
    if neufs:
        OUT.import_asset_tasks([tache(os.path.join(d, f), JEU + '/Textures') for f in neufs])
    for f in F:
        n = os.path.splitext(f)[0]
        t = EAL.load_asset(JEU + '/Textures/' + n)
        if not t:
            alerte('texture non importée : ' + n)
            continue
        if n.endswith('_D') or n == 'T_Bruit':
            regle(t, srgb=False, compression_settings=unreal.TextureCompressionSettings.TC_MASKS)
        elif n.endswith('_C'):
            regle(t, srgb=True)
        if 'Planche' in n or 'T_Obj_' in n:
            regle(t, address_x=unreal.TextureAddress.TA_CLAMP, address_y=unreal.TextureAddress.TA_CLAMP)
    EAL.save_directory(JEU + '/Textures')


def options():
    """réglages d'import : garder les normales, ne rien ajouter, ne pas créer de matières"""
    try:
        p = unreal.InterchangeGenericAssetsPipeline()
        regle(p.get_editor_property('common_meshes_properties'), recompute_normals=False, recompute_tangents=True, use_full_precision_u_vs=True)
        regle(p.get_editor_property('mesh_pipeline'), generate_lightmap_u_vs=False, build_nanite=False, collision=False, import_collision=False, combine_static_meshes=True)
        regle(p.get_editor_property('material_pipeline'), import_materials=False)
        regle(p.get_editor_property('material_pipeline').get_editor_property('texture_pipeline'), import_textures=False)
        o = unreal.InterchangePipelineStackOverride()
        o.add_pipeline(p)
        return o
    except Exception as e:
        alerte("options d'import par défaut utilisées : " + str(e)[:150])
        return None


def maillages_de(t):
    r = []
    for c in t.get_editor_property('imported_object_paths'):
        a = EAL.load_asset(str(c))
        if isinstance(a, unreal.StaticMesh):
            r.append(a)
    return r


def verifie_axes(opt):
    """Importe un modèle témoin (boîte de 1 x 2 x 3 m décalée) pour savoir comment cette version tourne les axes."""
    t = tache(os.path.join(KIT, 'Meshes', 'SM_Temoin.glb'), JEU + '/Meshes', opt)
    OUT.import_asset_tasks([t])
    m = maillages_de(t)
    if not m:
        raise RuntimeError("Le modèle témoin n'a pas été importé : l'import glTF (Interchange) est-il activé ?")
    b = m[0].get_bounding_box()
    lo, hi = b.get_editor_property('min'), b.get_editor_property('max')
    G = [(0., 1.), (0., 2.), (0., 3.)]          # étendue glTF du témoin, en mètres, par axe
    axes = []
    for l, h in zip((lo.x, lo.y, lo.z), (hi.x, hi.y, hi.z)):
        for i, (a, c) in enumerate(G):
            if abs(h - l - c * 100) < 2:
                axes.append((i, 1 if h > c * 50 else -1))
    if sorted(a for a, _ in axes) != [0, 1, 2]:
        raise RuntimeError('Échelle ou axes inattendus sur le témoin : %s %s' % (lo, hi))
    if axes != AXES:
        alerte('axes différents de la valeur prévue, le kit s\'adapte : %s' % axes)
        AXES[:] = axes
    dit('axes vérifiés : %s' % AXES)


def modeles(S, mats):
    opt = options()
    verifie_axes(opt)
    res = {}
    noms = [n for n, v in S['maillages'].items() if INTERIEURS or v['sorte'] != 'interieur']
    a_faire = [n for n in noms if not EAL.does_asset_exist(JEU + '/Meshes/' + n)]
    dit('modèles à importer : %d sur %d' % (len(a_faire), len(noms)))
    with unreal.ScopedSlowTask(len(noms), 'SAKASA : import des modèles') as barre:
        barre.make_dialog(True)
        for i in range(0, len(a_faire), 20):
            if barre.should_cancel():
                raise RuntimeError("Arrêté. Relance le script : il reprendra où il en était.")
            L = [tache(os.path.join(KIT, 'Meshes', n + '.glb'), JEU + '/Meshes', opt) for n in a_faire[i:i + 20]]
            OUT.import_asset_tasks(L)
            for n, t in zip(a_faire[i:i + 20], L):
                m = maillages_de(t)
                if not m:
                    alerte('modèle non importé : ' + n)
                    continue
                res[n] = m[0]
                prepare(m[0], n, S['maillages'][n], mats)
            barre.enter_progress_frame(20, 'modèles %d / %d' % (min(i + 20, len(a_faire)), len(a_faire)))
    for n in noms:
        if n not in res and EAL.does_asset_exist(JEU + '/Meshes/' + n):
            res[n] = EAL.load_asset(JEU + '/Meshes/' + n)
    return res


def prepare(m, n, v, mats):
    slots = m.get_editor_property('static_materials')
    noms = [str(s.get_editor_property('material_slot_name')) for s in slots]
    if len(slots) != len(v['mat']):
        alerte('%s : %d matières au lieu de %d' % (n, len(slots), len(v['mat'])))
    for i, s in enumerate(noms):
        k = s if s in mats else (v['mat'][i] if i < len(v['mat']) else None)
        if k:
            m.set_material(i, mats[k])
    if n.startswith('SM_sol_'):                       # le sol garde une vraie carte de lumière (5e jeu d'UV)
        regle(m, light_map_coordinate_index=5, light_map_resolution=512)
    b = m.get_editor_property('body_setup')
    if v['sorte'] in ('sol', 'facade', 'interieur') and not n.endswith('_v') and b:
        regle(b, collision_trace_flag=unreal.CollisionTraceFlag.CTF_USE_COMPLEX_AS_SIMPLE)
    elif v['sorte'] == 'objet' and v['pose'] == 'inst':
        z = m.get_bounding_box()
        if z.get_editor_property('max').z - z.get_editor_property('min').z > 50:
            SES.add_simple_collisions(m, unreal.ScriptCollisionShapeType.BOX)
    if v['sorte'] in ('objet', 'interieur') and v['tri'] > 600:   # versions simplifiées pour le lointain
        o = unreal.StaticMeshReductionOptions()
        o.set_editor_property('auto_compute_lod_screen_size', False)
        L = []
        for p, e in ((1., 1.), (.35, .22), (.12, .07)):
            r = unreal.StaticMeshReductionSettings()
            regle(r, percent_triangles=p, screen_size=e)
            L.append(r)
        o.set_editor_property('reduction_settings', L)
        SES.set_lods(m, o)
    EAL.save_loaded_asset(m)


def carte():
    L = sous(unreal.LevelEditorSubsystem)
    if EAL.does_asset_exist(CARTE):
        L.load_level(CARTE)
        dit('carte existante : %d éléments du kit retirés avant de reposer' % efface('Ville'))
    elif not L.new_level(CARTE):
        raise RuntimeError('Impossible de créer la carte ' + CARTE)


def pose_fusion(n, m, v):
    a = nouvel(unreal.StaticMeshActor, n, 'Ville/' + v['sorte'])
    c = a.static_mesh_component
    c.set_mobility(unreal.ComponentMobility.STATIC)
    c.set_static_mesh(m)
    if v['pose'] != 'monde':
        M = v['pose']                                  # 16 nombres par colonnes
        a.set_actor_transform(pose([M[c_ * 4 + l] for l in range(3) for c_ in range(4)]), False, True)
    if not n.startswith('SM_sol_'):
        regle(c, lightmap_type=unreal.LightmapType.FORCE_VOLUMETRIC)
    if v['sorte'] == 'marques':
        regle(c, cast_shadow=False)
    if v['sorte'] == 'interieur':
        regle(c, ld_max_draw_distance=6000.0)


def pose_instances(n, m, L):
    """un seul acteur par modèle, toutes les copies dedans : très peu d'appels de dessin"""
    sds = unreal.get_engine_subsystem(unreal.SubobjectDataSubsystem)
    for sorte, nom, loin in ((0, 'rue', 14000), (1, 'pieces', 3500), (2, 'fond', 0)):
        T = [pose(q[1:]) for q in L if q[0] == sorte]
        if not T or (sorte == 1 and not INTERIEURS):
            continue
        a = nouvel(unreal.Actor, '%s_%s' % (n, nom), 'Ville/' + nom)
        cls = unreal.HierarchicalInstancedStaticMeshComponent
        p = unreal.AddNewSubobjectParams(parent_handle=sds.k2_gather_subobject_data_for_instance(a)[0], new_class=cls)
        sds.add_new_subobject(p)
        C = a.get_components_by_class(cls)
        if not C:
            raise RuntimeError('Unreal refuse le composant à copies multiples pour ' + n)
        c = C[0]
        c.set_mobility(unreal.ComponentMobility.STATIC)
        c.set_static_mesh(m)
        c.add_instances(T, False, True)
        if loin:
            c.set_cull_distances(int(loin * .8), loin)
        regle(c, lightmap_type=unreal.LightmapType.FORCE_VOLUMETRIC)
        if c.get_instance_count() != len(T):
            alerte('%s : %d copies posées sur %d' % (n, c.get_instance_count(), len(T)))


def main():
    t0 = time.time()
    S = scene()
    textures()
    mats = materiaux.instances(S['motifs'])
    R = modeles(S, mats)
    carte()
    for n, m in R.items():
        v = S['maillages'][n]
        if v['pose'] == 'inst':
            pose_instances(n, m, S['instances'].get(n, []))
        else:
            pose_fusion(n, m, v)
    sous(unreal.LevelEditorSubsystem).save_current_level()
    EAL.save_directory(JEU)
    dit('ville posée en %d s' % (time.time() - t0))
    bilan('Étape 1')


main()
