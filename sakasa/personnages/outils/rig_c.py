# etape 3 : pose neutre, squelette commun, matieres simples, export FBX, relecture de controle
import bpy,sys,re,math,json,time,os,numpy as np
from mathutils import Matrix,Vector,Euler,Quaternion
P='./';K=sys.argv[-1];T0=time.time();NOM=dict(sam='Samourai',slp='Sleepy',gry='Gry',mag='Omyll',noir='SorcierNoir',con='Conducteur',blu='Blumenmann')[K]
bpy.ops.wm.open_mainfile(filepath=P+f'rig/{K}_a.blend');arm=next(o for o in bpy.data.objects if o.type=='ARMATURE');CH=set(json.loads(arm['cheveux']));OUT=P+f'rig/sortie/{NOM}/';os.makedirs(OUT+'textures',exist_ok=True)
BN=[b.name for b in arm.data.bones];S={b.name:(arm.pose.bones[b.name].matrix@b.matrix_local.inverted()) for b in arm.data.bones};SM=np.array([np.array(S[n]) for n in BN])
O=[o for o in bpy.data.objects if o.type=='MESH']
def image(f,data):
    i=bpy.data.images.load(f);i.colorspace_settings.name='Non-Color' if data else 'sRGB';return i
import shutil
def mat(n,a):
    m=bpy.data.materials.new('M_'+NOM+'_'+n);m.use_nodes=True;nt=m.node_tree;p=nt.nodes['Principled BSDF'];L=nt.links.new
    def t(k,d):
        f=P+f'rig/{K}_{a}_{k}.jpg'
        if not os.path.exists(f):return None
        g=OUT+f'textures/T_{NOM}_{n}_{dict(COUL="BaseColor",ORM="ORM",NRM="Normal",LUM="Emissive")[k]}.jpg';shutil.copy(f,g);(K=='sam' and a=='T' and k=='NRM') and os.system(f'convert -size 64x64 xc:"rgb(128,128,255)" {g}');x=nt.nodes.new('ShaderNodeTexImage');x.image=image(g,d);return x
    c=t('COUL',0);L(c.outputs[0],p.inputs['Base Color']);o=t('ORM',1);s=nt.nodes.new('ShaderNodeSeparateColor');L(o.outputs[0],s.inputs[0]);L(s.outputs[1],p.inputs['Roughness']);L(s.outputs[2],p.inputs['Metallic'])
    r=t('NRM',1);q=nt.nodes.new('ShaderNodeNormalMap');L(r.outputs[0],q.inputs[1]);L(q.outputs[0],p.inputs['Normal']);e=t('LUM',0)
    if e:L(e.outputs[0],p.inputs['Emission Color']);p.inputs['Emission Strength'].default_value=4
    return m
MC=mat('Corps','C');MT=mat('Tete','T') if os.path.exists(P+f'rig/{K}_T_COUL.jpg') else None
def coul(m):
    for n in m.node_tree.nodes:
        if n.type in('BSDF_PRINCIPLED','BSDF_HAIR_PRINCIPLED'):
            i=n.inputs.get('Base Color') or n.inputs.get('Color')
            if not i.links:return tuple(i.default_value)
            for q in sorted(m.node_tree.nodes,key=lambda q:q.type!='VALTORGB'):
                if q.type in('RGB',):return tuple(q.outputs[0].default_value)
                if q.type=='VALTORGB':e=q.color_ramp.elements;return tuple((a+b)/2 for a,b in zip(e[len(e)//2].color,e[-1].color))
    return (.03,.02,.015,1)
UV={}
for a in 'TC':
    if os.path.exists(P+f'rig/{K}_{a}_uv.npz'):UV.update(np.load(P+f'rig/{K}_{a}_uv.npz'))
CL={}
for o in O:
    me=o.data;nv=len(me.vertices);X=np.zeros(nv*3);me.vertices.foreach_get('co',X);X=np.c_[X.reshape(-1,3),np.ones(nv)]@np.array(o.matrix_world).T;o.matrix_world=Matrix.Identity(4)
    gi={g.index:BN.index(g.name) for g in o.vertex_groups};W=np.zeros((nv,len(BN)))
    for v in me.vertices:
        for g in v.groups:W[v.index,gi[g.group]]=g.weight
    M=np.einsum('vb,bij->vij',W,SM);d=np.linalg.det(M[:,:3,:3]);bad=d<.35;Y=np.einsum('vij,vj->vi',np.linalg.inv(np.where(bad[:,None,None],np.eye(4),M)),X)
    if bad.any():inv=np.linalg.inv(SM);Y[bad]=np.einsum('vb,bij,vj->vi',W[bad],inv,X[bad]);print('REPLIS',o.name,int(bad.sum()),nv)
    me.vertices.foreach_set('co',Y[:,:3].ravel())
    if o.name in UV:
        u=UV[o.name]
        for l in list(me.uv_layers):me.uv_layers.remove(l)
        l=me.uv_layers.new(name='UVMap');l.uv.foreach_set('vector',u);m=MT if re.match('J_(Visage|Yeux|Tete$)',o.name) else MC
    elif o.name in CH:
        for l in list(me.uv_layers):me.uv_layers.remove(l)
        me.uv_layers.new(name='UVMap');c=coul(me.materials[0]);k=me.materials[0].name
        if k not in CL:m=CL[k]=bpy.data.materials.new('M_'+NOM+'_'+k);m.use_nodes=True;p=m.node_tree.nodes['Principled BSDF'];p.inputs['Base Color'].default_value=c;p.inputs['Roughness'].default_value=.55
        m=CL[k]
    else:   # cils, sourcils : petite image libre avec transparence
        l=me.uv_layers[0];l.name='UVMap'
        for z in list(me.uv_layers)[1:]:me.uv_layers.remove(z)
        im=next((n.image for n in me.materials[0].node_tree.nodes if n.type=='TEX_IMAGE' and n.image),None);m=bpy.data.materials.new('M_'+NOM+'_'+o.name[2:]);m.use_nodes=True;p=m.node_tree.nodes['Principled BSDF'];g=OUT+f'textures/T_{NOM}_{o.name[2:]}.png';src=bpy.path.abspath(im.filepath);src=src if os.path.exists(src) else P+src[src.index('bu/'):];shutil.copy(src,g);t=m.node_tree.nodes.new('ShaderNodeTexImage');t.image=image(g,0);m.node_tree.links.new(t.outputs[0],p.inputs['Base Color']);m.node_tree.links.new(t.outputs[1],p.inputs['Alpha'])
    me.materials.clear();me.materials.append(m)
    for p in me.polygons:p.material_index=0
    for ca in list(me.color_attributes):me.color_attributes.remove(ca)
    if me.has_custom_normals:
        bpy.context.view_layer.objects.active=o;bpy.ops.mesh.customdata_custom_splitnormals_clear()
bpy.ops.object.select_all(action='DESELECT');cr=[o for o in O if o.name!='J_Props'];pr=[o for o in O if o.name=='J_Props']
for o in cr:o.select_set(True)
bpy.context.view_layer.objects.active=cr[0];bpy.ops.object.join();corps=cr[0];corps.name=corps.data.name='SK_'+NOM
if pr:pr[0].name=pr[0].data.name='SK_'+NOM+'_Equipement'
O=[corps]+pr
for o in O:
    for j in('Root',):o.vertex_groups.get(j) or o.vertex_groups.new(name=j)
    m=o.modifiers.new('Squelette','ARMATURE');m.object=arm;o.parent=arm
arm.name='Armature';arm.data.name='SKEL_SAKASA'
for k in list(arm.keys()):del arm[k]
for q in arm.pose.bones:
    q.custom_shape=None
    for c in list(q.constraints):q.constraints.remove(c)
# pose signature = image 1, pose neutre = image 0
arm.animation_data_clear();a=bpy.data.actions.new('Pose_'+NOM);arm.animation_data_create().action=a;sig={q.name:q.matrix_basis.copy() for q in arm.pose.bones}
for q in arm.pose.bones:
    q.rotation_mode='QUATERNION';q.matrix_basis=sig[q.name]
    for f in(0,1):q.keyframe_insert('rotation_quaternion',frame=f);q.keyframe_insert('location',frame=f)
sc=bpy.context.scene;sc.frame_start=0;sc.frame_end=1;sc.frame_set(1)
bpy.data.orphans_purge(do_recursive=True);bpy.ops.wm.save_as_mainfile(filepath=P+f'rig/{K}_c.blend',compress=True)
dg=bpy.context.evaluated_depsgraph_get();ref=[np.array([v.co[:] for v in o.evaluated_get(dg).data.vertices]) for o in O]
# export en centimetres, comme Unreal
sc.unit_settings.scale_length=.01;arm.data.transform(Matrix.Scale(100,4))
for o in O:o.data.transform(Matrix.Scale(100,4))
for fc in a.layers[0].strips[0].channelbags[0].fcurves:
    if fc.data_path.endswith('location'):
        for k in fc.keyframe_points:k.co.y*=100;k.handle_left.y*=100;k.handle_right.y*=100
sc.frame_set(1);bpy.ops.object.select_all(action='DESELECT');[o.select_set(True) for o in O+[arm]]
bpy.ops.export_scene.fbx(filepath=OUT+f'SK_{NOM}.fbx',use_selection=True,object_types={'ARMATURE','MESH'},add_leaf_bones=False,primary_bone_axis='Y',secondary_bone_axis='X',axis_forward='-Z',axis_up='Y',apply_unit_scale=True,use_armature_deform_only=False,mesh_smooth_type='FACE',use_tspace=False,bake_anim=True,bake_anim_use_all_actions=False,bake_anim_use_nla_strips=False,path_mode='RELATIVE',use_custom_props=False)
tr=sum(len(o.data.loops)-2*len(o.data.polygons) for o in O);H=[max(v.co.z for v in corps.data.vertices),min(v.co.z for v in corps.data.vertices)]
HI=[(b.name,b.parent.name if b.parent else '') for b in arm.data.bones]
# relecture
bpy.ops.wm.read_homefile(use_empty=True);bpy.ops.import_scene.fbx(filepath=OUT+f'SK_{NOM}.fbx');A=next(o for o in bpy.data.objects if o.type=='ARMATURE');bpy.context.scene.frame_set(int(A.animation_data.action.frame_range[1]));dg=bpy.context.evaluated_depsgraph_get();er=[]
for o in sorted((o for o in bpy.data.objects if o.type=='MESH'),key=lambda o:'Equip' in o.name):
    e=o.evaluated_get(dg);V=np.array([(e.matrix_world@v.co)[:] for v in e.data.vertices]);r=ref[len(er)];er.append(float(np.abs(V-r).max()) if V.shape==r.shape else str((V.shape,r.shape)))
ok=[(b.name,b.parent.name if b.parent else '') for b in A.data.bones]
print('C',NOM,'TRIS',tr,'HAUT',[round(h) for h in H],'OS',len(ok),sorted(ok)==sorted(HI),'ECART_M',er,'MATS',len({m.name for o in bpy.data.objects if o.type=='MESH' for m in o.data.materials}),'ECH',A.scale[:],'%.0fs'%(time.time()-T0))
json.dump(sorted(HI),open(P+f'rig/{K}_os.json','w'))
