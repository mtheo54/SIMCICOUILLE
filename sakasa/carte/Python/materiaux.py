# Les matières : un master pour les murs, un pour les objets, un pour le SOL MOUILLÉ, et les vitres / enseignes / marquages.
import os
import unreal
from sakasa import *

DOS = JEU + '/Materiaux'
P = unreal.MaterialProperty
S = unreal.MaterialSamplerType


class Graphe:
    def __init__(self, nom, **props):
        ch = DOS + '/' + nom
        self.m = EAL.load_asset(ch) if EAL.does_asset_exist(ch) else None
        if self.m:
            MEL.delete_all_material_expressions(self.m)
        else:
            self.m = unreal.AssetToolsHelpers.get_asset_tools().create_asset(nom, DOS, unreal.Material, unreal.MaterialFactoryNew())
        regle(self.m, **props)
        self.n = 0

    def noeud(self, cls, **props):
        self.n += 1
        e = MEL.create_material_expression(self.m, cls, -1600 + (self.n % 6) * 260, (self.n // 6) * 260)
        regle(e, **props)
        return e

    def lie(self, a, sortie, b, entree):
        if not MEL.connect_material_expressions(a, sortie, b, entree):
            alerte('%s : lien « %s » -> « %s » refusé' % (self.m.get_name(), sortie, entree))

    def sort(self, a, sortie, prop):
        if not MEL.connect_material_property(a, sortie, prop):
            alerte('%s : sortie %s refusée' % (self.m.get_name(), prop))

    def uv(self, i):
        return self.noeud(unreal.MaterialExpressionTextureCoordinate, coordinate_index=i)

    def reel(self, nom, v, groupe='SAKASA'):
        return self.noeud(unreal.MaterialExpressionScalarParameter, parameter_name=nom, default_value=v, group=groupe)

    def image(self, nom, tex, typ, uv=None):
        e = self.noeud(unreal.MaterialExpressionTextureSampleParameter2D, parameter_name=nom)
        regle(e, texture=EAL.load_asset(tex), sampler_type=typ)
        if uv:
            self.lie(uv, '', e, 'UVs')
        return e

    def code(self, desc, texte, entrees, sortie):
        """entrees : liste de (nom, noeud, sortie du noeud)"""
        L = []
        for nom, _, _ in entrees:
            c = unreal.CustomInput()
            c.set_editor_property('input_name', nom)
            L.append(c)
        e = self.noeud(unreal.MaterialExpressionCustom, code=texte, description=desc, inputs=L, output_type=sortie)
        for nom, a, o in entrees:
            self.lie(a, o, e, nom)
        return e

    def fini(self):
        for u in (unreal.MaterialUsage.MATUSAGE_INSTANCED_STATIC_MESHES, unreal.MaterialUsage.MATUSAGE_STATIC_LIGHTING):
            MEL.set_material_usage(self.m, u)
        MEL.recompile_material(self.m)
        EAL.save_loaded_asset(self.m)
        return self.m


F1, F2, F3 = [getattr(unreal.CustomMaterialOutputType, 'CMOT_FLOAT%d' % i) for i in (1, 2, 3)]


def corps(g, tc, td, masque=False, sol=False, plat=False):
    """tc, td : textures par défaut. Teinte, rugosité, lumière propre et métal sont rangés dans les UV 1 à 4 des modèles."""
    u0, u1, u2, u3, u4 = [g.uv(i) for i in range(5)]
    c = g.image('Couleur', tc, S.SAMPLERTYPE_COLOR, u0)
    alb = g.code('teinte', 'return C * float3(A.x, A.y, B.x);', [('C', c, 'RGB'), ('A', u1, ''), ('B', u2, '')], F3)
    if plat:
        d = g.noeud(unreal.MaterialExpressionConstant3Vector, constant=unreal.LinearColor(.5, .5, .62, 1))
        ds = ''
    else:
        d = g.image('Relief_Rugosite', td, S.SAMPLERTYPE_MASKS, u0)
        ds = 'RGB'
    if sol:
        # l'eau : un bruit simple à trois tailles, plus fort dans les caniveaux (sol plus bas que le trottoir)
        pos = g.noeud(unreal.MaterialExpressionWorldPosition)
        q = [g.code('place%d' % i, 'return W.xy * %.7f;' % (f / 32 / 100), [('W', pos, '')], F2) for i, f in enumerate((.21, .83, 3.3))]
        n = [g.image('Bruit%d' % i, JEU + '/Textures/T_Bruit', S.SAMPLERTYPE_MASKS, q[i]) for i in range(3)]
        eau = g.reel('Quantite_Eau', reglages.SOL['quantite_eau'])
        m = g.code('mouille', 'float h = W.z * .01;\nfloat n = A * .55 + B * .30 + C * .15 + Q\n + smoothstep(-.075, -.135, h) * .17 - smoothstep(-.02, 0., h) * .035;\n'
                   'return float2(smoothstep(.40, .60, n), smoothstep(.60, .68, n));',
                   [('A', n[0], 'R'), ('B', n[1], 'G'), ('C', n[2], 'B'), ('W', pos, ''), ('Q', eau, '')], F2)
        rh, rs = g.reel('Rugosite_Humide', reglages.SOL['rugosite_humide']), g.reel('Rugosite_Seche', reglages.SOL['rugosite_seche'])
        alb = g.code('sol mouille plus fonce', 'return C * lerp(.92, .46, M.x) * lerp(1., .8, M.y);', [('C', alb, ''), ('M', m, '')], F3)
        ru = g.code('rugosite', 'return clamp(lerp(S, H, M.x) * lerp(.8 + .4 * D.z, 1., M.y), .12, .85);',
                    [('S', rs, ''), ('H', rh, ''), ('M', m, ''), ('D', d, ds)], F1)
        no = g.code('relief', 'float2 n = (D.xy * 2. - 1.) * float2(1., -1.) * (1. - saturate(.35 * M.x + .6 * M.y));\nreturn normalize(float3(n, sqrt(saturate(1. - dot(n, n)))));',
                    [('D', d, ds), ('M', m, '')], F3)
    else:
        ru = g.code('rugosite', 'return clamp(D.z * B.y, .06, 1.);', [('D', d, ds), ('B', u2, '')], F1)
        no = g.code('relief', 'float2 n = (D.xy * 2. - 1.) * float2(1., -1.);\nreturn normalize(float3(n, sqrt(saturate(1. - dot(n, n)))));', [('D', d, ds)], F3)
    f = g.reel('Force_Neons', reglages.NEONS)
    em = g.code('neons', 'return C * E.x * F;', [('C', alb, ''), ('E', u3, ''), ('F', f, '')], F3)
    g.sort(alb, '', P.MP_BASE_COLOR)
    g.sort(ru, '', P.MP_ROUGHNESS)
    g.sort(no, '', P.MP_NORMAL)
    g.sort(em, '', P.MP_EMISSIVE_COLOR)
    g.sort(g.code('metal', 'return E.y;', [('E', u3, '')], F1), '', P.MP_METALLIC)
    g.sort(g.code('ombre de coin', 'return lerp(.34, 1., A.x);', [('A', u4, '')], F1), '', P.MP_AMBIENT_OCCLUSION)
    if masque:
        g.sort(c, 'A', P.MP_OPACITY_MASK)
    return c, u3


def masters():
    T = JEU + '/Textures/'
    op, ma, tr = unreal.BlendMode.BLEND_OPAQUE, unreal.BlendMode.BLEND_MASKED, unreal.BlendMode.BLEND_TRANSLUCENT
    r = {}
    g = Graphe('M_Mur', blend_mode=op, two_sided=True)
    corps(g, T + 'T_uni_C', T + 'T_uni_D')
    r['Mur'] = g.fini()
    g = Graphe('M_Sol_Mouille', blend_mode=op, two_sided=False)
    corps(g, T + 'T_x_route_C', T + 'T_x_route_D', sol=True)
    r['Sol'] = g.fini()
    g = Graphe('M_Objet', blend_mode=ma, two_sided=True, opacity_mask_clip_value=.45)
    corps(g, T + 'T_Obj_A0_C', T + 'T_Obj_A0_D', masque=True)
    r['Obj'] = r['Tuile'] = g.fini()
    g = Graphe('M_Enseigne', blend_mode=op, two_sided=True)
    corps(g, T + 'T_Planche_0_C', None, plat=True)
    r['Enseigne'] = g.fini()
    g = Graphe('M_Enseigne_Decoupee', blend_mode=ma, two_sided=True, opacity_mask_clip_value=.45)
    corps(g, T + 'T_Planche_5_C', None, masque=True, plat=True)
    r['EnseigneA'] = g.fini()
    g = Graphe('M_Marquage', blend_mode=tr, two_sided=False,
               translucency_lighting_mode=unreal.TranslucencyLightingMode.TLM_VOLUMETRIC_NON_DIRECTIONAL)
    c, u3 = corps(g, T + 'T_Planche_5_C', None, plat=True)
    g.sort(g.code('opacite', 'return A * .9 * (1. - E.y);', [('A', c, 'A'), ('E', u3, '')], F1), '', P.MP_OPACITY)
    r['Decal'] = g.fini()
    g = Graphe('M_Vitre', blend_mode=tr, two_sided=True, translucency_lighting_mode=unreal.TranslucencyLightingMode.TLM_SURFACE)
    fr = g.noeud(unreal.MaterialExpressionFresnel, exponent=5.0, base_reflect_fraction=.04)
    ba, ru = g.reel('Opacite', .16), g.reel('Rugosite', .08)
    te = g.noeud(unreal.MaterialExpressionConstant3Vector, constant=unreal.LinearColor(.02, .025, .03, 1))
    g.sort(te, '', P.MP_BASE_COLOR)
    g.sort(ru, '', P.MP_ROUGHNESS)
    g.sort(g.code('bords', 'return saturate(B + F * .8);', [('B', ba, ''), ('F', fr, '')], F1), '', P.MP_OPACITY)
    r['Vitre'] = g.fini()
    return r


def instances(motifs):
    """un Material Instance par motif : MI_Mur_x_brique, MI_Sol_x_route, ..."""
    R, T = masters(), JEU + '/Textures/T_'
    out = {}
    for n in motifs:
        fam, reste = n.split('_', 1)
        tc = td = None
        if fam in ('Mur', 'Sol'):
            tc, td = T + reste + '_C', T + reste + '_D'
        elif fam in ('Obj', 'Tuile'):
            tc, td = T + n + '_C', T + n + '_D'
        elif fam in ('Decal', 'Enseigne'):
            tc = T + 'Planche_' + reste + '_C'
        parent = R['EnseigneA'] if fam == 'Enseigne' and os.path.exists(os.path.join(KIT, 'Textures', 'T_Planche_%s_C.png' % reste)) else R[fam]
        ch = DOS + '/MI_' + n
        mi = EAL.load_asset(ch) if EAL.does_asset_exist(ch) else unreal.AssetToolsHelpers.get_asset_tools().create_asset(
            'MI_' + n, DOS, unreal.MaterialInstanceConstant, unreal.MaterialInstanceConstantFactoryNew())
        MEL.set_material_instance_parent(mi, parent)
        for nom, t in (('Couleur', tc), ('Relief_Rugosite', td)):
            if not t:
                continue
            tex = EAL.load_asset(t)
            if not tex:
                alerte('texture absente : ' + t)
            else:
                MEL.set_material_instance_texture_parameter_value(mi, nom, tex)
        if n == 'Vitre_sombre':
            MEL.set_material_instance_scalar_parameter_value(mi, 'Opacite', .72)
        MEL.update_material_instance(mi)
        EAL.save_loaded_asset(mi)
        out[n] = mi
    return out
