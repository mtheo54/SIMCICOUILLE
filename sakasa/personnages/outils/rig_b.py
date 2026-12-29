# etape 2 : depliage UV et couleurs, rugosite, metal, relief, lueur fixes dans des textures
import bpy,sys,re,math,json,time,numpy as np
P='./';K,ATL=sys.argv[-2:];T0=time.time()
bpy.ops.wm.open_mainfile(filepath=P+f'rig/{K}_a.blend');sc=bpy.context.scene;arm=next(o for o in bpy.data.objects if o.type=='ARMATURE');CH=set(json.loads(arm['cheveux']))
tete=lambda n:bool(re.match('J_(Visage|Yeux|Tete$)',n));alpha=lambda n:bool(re.match('J_(Cils|Sourcils$)',n))
O=[o for o in bpy.data.objects if o.type=='MESH' and o.name not in CH and not alpha(o.name) and tete(o.name)==(ATL=='T')]
if not O:print('B',K,ATL,'VIDE');sys.exit()
for o in O:
    me=o.data
    if me.uv_layers:me.uv_layers[0].active_render=True
    me.uv_layers.new(name='Jeu') if len(me.uv_layers)<8 else 0;me.uv_layers['Jeu'].active=True
    if len(me.uv_layers)==1:me.uv_layers['Jeu'].active_render=True
bpy.ops.object.select_all(action='DESELECT')
for o in O:o.hide_viewport=False;o.hide_render=False;o.select_set(True)
bpy.context.view_layer.objects.active=O[0];bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(80),island_margin=0,area_weight=.2)
bpy.ops.uv.select_all(action='SELECT');bpy.ops.uv.average_islands_scale();bpy.ops.uv.pack_islands(rotate=True,margin=.0006 if ATL=='C' else .0016,shape_method='AABB');bpy.ops.object.mode_set(mode='OBJECT')
if ATL=='T':   # plus de place pour les yeux et le visage reste net
    pass
u=np.concatenate([(lambda a:(o.data.uv_layers['Jeu'].uv.foreach_get('vector',a),a)[1])(np.zeros(len(o.data.loops)*2)) for o in O]);print('UV',u.min(),u.max(),'%.0fs'%(time.time()-T0))
R=4096 if ATL=='C' else 2048;IM={k:bpy.data.images.new(f'{K}_{ATL}_{k}',R,R,is_data=k!='COUL') for k in('COUL','ORM','NRM','LUM')}
mats={m for o in O for m in o.data.materials if m};info={};lum=False
for m in mats:
    nt=m.node_tree;N=nt.nodes;out=next((n for n in N if n.type=='OUTPUT_MATERIAL' and n.is_active_output),None);p=next((n for n in N if n.type=='BSDF_PRINCIPLED'),None);em=next((n for n in N if n.type=='EMISSION'),None)
    t=N.new('ShaderNodeTexImage');N.active=t;t.select=True;E=N.new('ShaderNodeEmission');orig=out.inputs[0].links[0].from_socket if out.inputs[0].links else None;info[m]=(nt,out,p,em,t,E,orig)
for m in mats:
    for l in list(m.node_tree.links):
        if l.from_socket.name=='Pointiness':t_=l.to_socket;m.node_tree.links.remove(l);t_.default_value=.5
def src(nt,sock,dst):
    for l in list(dst.links):nt.links.remove(l)
    if sock is None:dst.default_value=(0,0,0,1);return
    if sock.links:nt.links.new(sock.links[0].from_socket,dst)
    else:
        v=sock.default_value;dst.default_value=tuple(v) if hasattr(v,'__len__') else (v,v,v,1)
sc.render.engine='CYCLES';sc.cycles.device='CPU';sc.cycles.samples=3;sc.cycles.use_denoising=False;sc.render.threads_mode='FIXED';sc.render.threads=4;sc.render.bake.margin=6;sc.render.bake.use_clear=False
def cuire(k,t):
    for m,(nt,*_r) in info.items():_r[3].image=IM[k]
    bpy.ops.object.bake(type=t,use_clear=False,margin=6,normal_space='TANGENT') if t=='NORMAL' else bpy.ops.object.bake(type=t,use_clear=False,margin=6);print(k,'%.0fs'%(time.time()-T0))
IM['NRM'].generated_color=(.5,.5,1,1);cuire('NRM','NORMAL')
for k in('COUL','ORM','LUM'):
    for m,(nt,out,p,em,t,E,orig) in info.items():
        E.inputs[1].default_value=1;c=E.inputs[0]
        if k=='COUL':
            src(nt,p.inputs['Base Color'] if p else None,c)
            if not p:c.default_value=(.01,.01,.012,1)
        elif k=='ORM':
            q=nt.nodes.new('ShaderNodeCombineColor');q.inputs[0].default_value=1
            for i,s in((1,'Roughness'),(2,'Metallic')):
                if p and p.inputs[s].links:nt.links.new(p.inputs[s].links[0].from_socket,q.inputs[i])
                else:q.inputs[i].default_value=p.inputs[s].default_value if p else (.6 if i==1 else 0)
            for l in list(c.links):nt.links.remove(l)
            nt.links.new(q.outputs[0],c)
        else:
            for l in list(c.links):nt.links.remove(l)
            c.default_value=(0,0,0,1)
            if em:
                src(nt,em.inputs[0],c);f=em.inputs[1];lum=True
                if f.links:
                    mx=nt.nodes.new('ShaderNodeMath');mx.operation='MINIMUM';mx.inputs[1].default_value=1;nt.links.new(f.links[0].from_socket,mx.inputs[0]);nt.links.new(mx.outputs[0],E.inputs[1])
                else:E.inputs[1].default_value=min(1,f.default_value)
                # emission melangee a une surface : garder le masque
                if p and orig and orig.node.type in('MIX_SHADER',):
                    ms=orig.node;fz=ms.inputs[0];k2=2 if ms.inputs[2].links and ms.inputs[2].links[0].from_node is em else 1
                    if fz.links:
                        ma=nt.nodes.new('ShaderNodeMath');ma.operation='MULTIPLY' ;iv=nt.nodes.new('ShaderNodeMapRange');iv.inputs[3].default_value=0 if k2==2 else 1;iv.inputs[4].default_value=1 if k2==2 else 0;nt.links.new(fz.links[0].from_socket,iv.inputs[0]);nt.links.new(iv.outputs[0],ma.inputs[0]);ma.inputs[1].default_value=E.inputs[1].default_value
                        if E.inputs[1].links:nt.links.new(E.inputs[1].links[0].from_socket,ma.inputs[1])
                        nt.links.new(ma.outputs[0],E.inputs[1])
            elif p:
                s=p.inputs['Emission Strength'];src(nt,p.inputs['Emission Color'],c)
                if s.links or s.default_value>0:lum=True
                if s.links:mx=nt.nodes.new('ShaderNodeMath');mx.operation='MINIMUM';mx.inputs[1].default_value=1;nt.links.new(s.links[0].from_socket,mx.inputs[0]);nt.links.new(mx.outputs[0],E.inputs[1])
                else:E.inputs[1].default_value=min(1,s.default_value)
        nt.links.new(E.outputs[0],out.inputs[0])
    if k=='LUM' and not lum:break
    cuire(k,'EMIT')
sc.render.image_settings.file_format='JPEG'
for k,i in IM.items():
    if k=='LUM' and not lum:continue
    i.filepath_raw=P+f'rig/{K}_{ATL}_{k}.jpg';i.file_format='JPEG';i.scale(2048,2048) if k!='COUL' and R>2048 else 0;i.save(quality=90)
np.savez_compressed(P+f'rig/{K}_{ATL}_uv.npz',**{o.name:(lambda a:(o.data.uv_layers['Jeu'].uv.foreach_get('vector',a),a)[1])(np.zeros(len(o.data.loops)*2,np.float32)) for o in O})
print('B',K,ATL,lum,'%.0fs'%(time.time()-T0))
