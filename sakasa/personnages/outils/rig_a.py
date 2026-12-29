# etape 1 : mailles allegees, toujours dans la pose, plus poids calcules
import bpy,sys,re,math,json,time,numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.interpolate import poly_3d_calc
P='./';K=sys.argv[-1];T0=time.time()
SRC=dict(sam='sam_equipe',slp='slp_equipe',gry='gry_rue',mag='mag_rue',noir='noir_rue',con='con_rue',blu='blu_rue')
bpy.ops.wm.open_mainfile(filepath=P+'blend/'+SRC[K]+'.blend')
SKIP=dict(sam='$^',slp='Eclats|Franges$',gry='$^',mag='Eclat|TrouNoir|Accretion|Anneau',noir='Eclat|Eclipse|Failles',con='Rail|Trav|Etin',blu='Fibres|TigeS')[K]
TETE=dict(sam='Kasa|BordKasa|Cousu|Coiffe|Brins|LienCheveux|Jugulaire',slp='Bombe|Masque|Nuque|Lune|RivetsB|RivetsM|RivL|Tete',gry='Casq|Visiere|Bouton$|Ecu|GRY|Oeillet|Grain',mag='$^',noir='$^',con='Casq|Visiere|Cocarde|Galon|Tresse|Jugulaire|Clou',blu='FenteBord')[K]+'|Yeux|Cils|Sourcils|Cheveux|Barbe|Boucles$|Folles'
MD=dict(sam='Gourde|Bouchon|Suspente|Taille',slp='Lame$|Fil$|Fusee|Garde|Pommeau|Virole',gry='$^',mag='$^',noir='$^',con='Manche$|Grip|Pommeau|Bague|TeteCorps|Cerclage|Tampon|Ressort|Tige-?\\d_|Rivet|Feu',blu='Frigo|Int[FGD]|Etagere|Joint|Pied|Porte|Balcon|Poignee|Charniere|Liane|Fleurs')[K]
MG=dict(sam='$^',slp='$^',gry='$^',mag='$^',noir='$^',con='Phare|Ailette|Anse|Cheminee|Grille',blu='$^')[K]
AVB=dict(noir='Bouclier$|SangleBl').get(K,'$^')
BAS=dict(sam='Sageo|Fourreau|Koiguchi|Bouterolle|Tsuba|Ito|Kashira|Fuchi|Habaki|Poignee|Gland',slp='Faulde|CeintNoeud',gry='$^',mag='Boucle$',noir='Boucle$|BoucleC',con='Sacoche|Rabat|Boucle-?\\d|Patte-?\\d',blu='$^')[K]
DOS=dict(mag='Lune').get(K,'$^')
ILE='Coutures|Broderie|Riv|Pointes|Griffes'
PROP='|'.join((MD,MG,DOS,'Bouclier$')) if K!='sam' else MD+'|'+BAS
DUR='Acier|Laiton|Rivet|Metal|Plaque|Argent|Obsidienne|Fer$|Laque|Zip|Eclats|Gomme|Semelle'
arm=next(o for o in bpy.data.objects if o.type=='ARMATURE');bpy.context.view_layer.update()
BN=[b.name for b in arm.data.bones];BI={n:i for i,n in enumerate(BN)}
body=bpy.data.objects['CorpsPose' if K=='slp' else 'Corps']
# corps pose complet (sans masque) comme reference de poids
body.hide_viewport=False
for m in body.modifiers:
    if m.type!='ARMATURE':m.show_viewport=False
for o in bpy.data.objects:
    for m in o.modifiers:
        if m.type=='SUBSURF':m.levels=min(m.levels,1)
        if K=='slp' and re.match('Cuirasse|Masque',o.name) and m.type in('SOLIDIFY','BEVEL'):m.show_viewport=False
bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get();e=body.evaluated_get(dg);bm_=bpy.data.meshes.new_from_object(e)
bV=[body.matrix_world@v.co for v in bm_.vertices];bF=[tuple(p.vertices) for p in bm_.polygons]
gn={g.index:BI.get(g.name,-1) for g in body.vertex_groups};bW=np.zeros((len(bV),len(BN)))
for i,v in enumerate(body.data.vertices):
    for g in v.groups:
        if gn[g.group]>=0:bW[i,gn[g.group]]+=g.weight
s=bW.sum(1);print('SANS POIDS',int((s<1e-6).sum()),len(bV),len(body.data.vertices));ok=s>1e-6
bF=[f for f in bF if all(ok[i] for i in f)];bW[ok]/=s[ok][:,None];BT=None
dom=[BN[i] for i in bW.argmax(1)];MA=('hand','index','middle','ring','pinky','thumb')
def sous(ex):
    F=[f for f in bF if not any(dom[i].startswith(ex) for i in f)];return BVHTree.FromPolygons(bV,F),F
def cote(c):
    F=[f for f in bF if any(dom[i].endswith('_'+c) and dom[i].startswith(MA+('lowerarm','upperarm')) for i in f)];return BVHTree.FromPolygons(bV,F),F
ZC={c:cote(c) for c in 'lr'}
ZT=(BVHTree.FromPolygons(bV,bF),bF);ZS=sous(MA);ZB=sous(MA+('lowerarm','upperarm'))
MAINS='Corps|Visage|Gant|Mitaine|Poign|Manchl|Manchr|Dos|Ph_|index|middle|ring|pinky|thumb|Bague|Griffes|Sangl|Canon|BandeB|Brassard'
TRONC=dict(sam='Obi|CordeObi|Noeud|Bout\\d|Bout-|Doublure|Hakama',slp='Cuirasse|Jupon|Tass|CeintBout|Lac|Cein|Cuisse|Rivets',noir='Plastron|Pans|Ceinture|Taille',mag='Pans|Ceinture|Taille',con='Gilet|Refl|Sangle|Cravate',blu='BasJ').get(K,'$^')
if K=='sam':
    for m in body.modifiers:
        if m.type=='MASK':m.show_viewport=True
elif K!='slp':body.hide_render=True
bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get()
col=bpy.data.collections.new('JEU');bpy.context.scene.collection.children.link(col);L=[];CH={}
for o in list(bpy.data.objects):
    if o.type not in('MESH','CURVE','CURVES') or o.hide_render or re.match(SKIP,o.name):continue
    if o.type=='CURVES':CH[o.name]=o;continue
    me=bpy.data.meshes.new_from_object(o.evaluated_get(dg),preserve_all_data_layers=True,depsgraph=dg)
    if not me or not len(me.polygons):continue
    if K=='blu' and o.name=='Fleurs':   # garder seulement les fleurs du frigo
        import bmesh;b=bmesh.new();b.from_mesh(me);bmesh.ops.delete(b,geom=[v for v in b.verts if not(v.co.x<-.12 and v.co.z>1.35 and v.co.y>-.62)],context='VERTS');b.to_mesh(me);b.free()
    if K=='sam' and o.name=='Corps':
        import bmesh;b=bmesh.new();b.from_mesh(me);bmesh.ops.delete(b,geom=[v for v in b.verts if v.co.z<1.0 and not(abs(v.co.x-.0)>.22 and v.co.z>.6)],context='VERTS');b.to_mesh(me);b.free()
    if K=='sam' and o.name=='Yeux':   # cornee transparente : inutile en jeu
        import bmesh;im=next(q.image for m in me.materials for q in m.node_tree.nodes if q.type=='TEX_IMAGE' and q.image and 'eye' in q.image.name);w_,h_=im.size;px=np.array(im.pixels[:]).reshape(h_,w_,-1);b=bmesh.new();b.from_mesh(me);uv=b.loops.layers.uv.active;D=[]
        for f in b.faces:
            c=sum((l[uv].uv for l in f.loops),Vector((0,0)))/len(f.loops)
            if px[int(c.y%1*h_)%h_,int(c.x%1*w_)%w_,3]<.5:D.append(f)
        print('A CORNEE',len(D),len(b.faces));bmesh.ops.delete(b,geom=D,context='FACES');b.to_mesh(me);b.free()
    if o.name.startswith('Broderie'):   # petales brodes : une forme pleine et bombee par petale
        c_=[v.co.copy() for v in me.vertices];V=[];F=[];ap=lambda k,j:c_[k+j*5+2]
        if o.name=='BroderieCoeur':G_=[[ap(k+20*i,0) for i in range(4)]+[ap(k+20*i,3) for i in range(4)] for k in range(0,len(c_)-79,80)];hb=.0012
        else:G_=[[ap(k+20*i,3) for i in(0,1,3,5,6)]+[ap(k+120,0),ap(k,0)] for k in range(0,len(c_)-139,140)];hb=.0010
        T_=Vector((.02,-.17,1.78))
        for g_ in G_:
            c0=sum(g_,Vector())/len(g_);nr=Vector()
            for i in range(len(g_)):nr+=(g_[i]-c0).cross(g_[(i+1)%len(g_)]-c0)
            nr.normalize();nr=nr if nr.dot(c0-Vector((T_.x,T_.y,min(c0.z,T_.z))))>0 else -nr;k=len(V);V+=[p+nr*.0002 for p in g_]+[c0+nr*hb];F+=[(k+i,k+(i+1)%len(g_),k+len(g_)) for i in range(len(g_))]
        mt=me.materials[0];me=bpy.data.meshes.new(o.name);me.from_pydata(V,[],F);me.materials.append(mt);me.polygons.foreach_set('use_smooth',[True]*len(F))
    n=bpy.data.objects.new('J_'+o.name,me);n.matrix_world=o.matrix_world.copy();col.objects.link(n);n.vertex_groups.clear()
    A=np.zeros(len(me.polygons));me.polygons.foreach_get('area',A);sc=n.matrix_world.median_scale
    L.append([o.name,n,len(me.loops)-2*len(me.polygons),A.sum()*sc*sc])
# budget
Bt=dict(blu=78000,slp=108000,con=82000).get(K,68000);isT=lambda n:bool(re.match('Visage|Yeux',n))
def s_(x):
    k=1.0
    if K=='slp' and re.match('Cuirasse|Masque|Bombe|Lune',x[0]):k=3.2
    if K=='con' and re.match('Gilet|Blouson|Tee|ColBl|Revers|Patte$|Biais',x[0]):k=1.7
    if isT(x[0]):k=2.2
    if re.match('Lacet|Oeillet|Dents|Bande\\d|Lac\\d|Tresse|Rivet|BoutonOr',x[0]):k=.35
    if re.match('Broderie',x[0]):k=2.2
    return k*(x[2]**.35)*(max(x[3],1e-5)**.42)
def ratio(lam):return [min(x[2],max(12,lam*s_(x))) for x in L]
a,b=0,1e7
for _ in range(60):
    c=(a+b)/2
    if sum(ratio(c))>Bt:b=c
    else:a=c
for x,t in zip(L,ratio(a)):
    if t<x[2]*.96 and not x[0].startswith('Broderie'):
        m=x[1].modifiers.new('d','DECIMATE');m.ratio=t/x[2];m.use_collapse_triangulate=True
bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get()
for x in L:
    if len(x[1].modifiers):
        me=bpy.data.meshes.new_from_object(x[1].evaluated_get(dg),preserve_all_data_layers=True,depsgraph=dg);x[1].modifiers.clear();x[1].data=me
    x[2]=len(x[1].data.loops)-2*len(x[1].data.polygons)
# cheveux : meches en rubans
CS=[]
for n,o in CH.items():
    d=o.data;pts=np.zeros(len(d.points)*3);d.points.foreach_get('position',pts);pts=pts.reshape(-1,3);nc=len(d.curves);st=[c.first_point_index for c in d.curves];ln=[c.points_length for c in d.curves]
    voulu={'Cheveux':1500,'Boucles':1500,'Barbe':1300 if K!='con' else 4200,'BarbeGrise':350,'CheveuxGris':450,'Brins':500}.get(n,1300);pas=max(1,nc//voulu);I=range(0,nc,pas);fin_=K=='con' and n in('Barbe','Cheveux');V=[];F=[]
    w=(.00045 if pas<3 else .00085 if pas<10 else .0012)*(.55 if fin_ and n=='Barbe' else 1.0 if 'Sourc' not in n and 'Barb' not in n else .45 if 'Sourc' in n else .7)
    for i in I:
        Q=[Vector(pts[st[i]+int(round(u*(ln[i]-1)))]) for u in((0,.25,.5,.75,1) if ln[i]>4 and not(fin_ and n=='Barbe') else (0,.5,1))];k=len(V);tg=(Q[-1]-Q[0])
        c=Vector((0,-.1,Q[0].z));out=(Q[0]-c);sd=tg.cross(out)
        if sd.length<1e-6:continue
        sd.normalize()
        for j,q in enumerate(Q):ww=w*(1-.75*j/(len(Q)-1));V+=[o.matrix_world@(q-sd*ww),o.matrix_world@(q+sd*ww)]
        F+=[(k+2*j,k+2*j+1,k+2*j+3,k+2*j+2) for j in range(len(Q)-1)]
    me=bpy.data.meshes.new(n);me.from_pydata(V,[],F);me.validate();h=bpy.data.objects.new('J_'+n,me);col.objects.link(h);me.materials.append(d.materials[0]);L.append([n,h,2*len(F),0]);CS.append(h.name)
# poids
def lisser(W,E,it,nv):
    dgr=np.bincount(E.ravel(),minlength=nv).astype(float);dgr[dgr==0]=1
    for _ in range(it):
        S=np.zeros_like(W);np.add.at(S,E[:,0],W[E[:,1]]);np.add.at(S,E[:,1],W[E[:,0]]);W=.5*W+.5*S/dgr[:,None]
    return W/np.maximum(W.sum(1),1e-9)[:,None]
def iles(E,nv):
    p=np.arange(nv)
    while True:
        m=np.minimum(p[E[:,0]],p[E[:,1]]);q=p.copy();np.minimum.at(q,E[:,0],m);np.minimum.at(q,E[:,1],m);q=q[q]
        if (q==p).all():return p
        p=q
def fixe(o,n):
    W=np.zeros((len(o.data.vertices),len(BN)));W[:,BI[n]]=1;return W
st_={}
for x in L:
    n,o=x[0],x[1];me=o.data;nv=len(me.vertices);X=[o.matrix_world@v.co for v in me.vertices];mat=me.materials[0].name if len(me.materials) and me.materials[0] else '';o['prop']=int(bool(re.match(PROP,n)))
    f=next((b for r,b in((TETE,'head'),(MD,'hand_r'),(MG,'hand_l'),(AVB,'lowerarm_l'),(DOS,'spine_03'),(BAS,'pelvis')) if re.match(r,n)),None)
    if f:W=fixe(o,f);mode=f
    elif n=='Cape' or n=='ColCape':
        W=np.zeros((nv,len(BN)));z=np.array([p.z for p in X]);t=np.clip((z-1.0)/.55,0,1);W[:,BI['spine_03']]=t;g_=np.clip((.95-z)/.55,0,1);W[:,BI['pelvis']]=(1-t)*(1-g_);W[:,BI['Root']]=(1-t)*g_;mode='cape'
    else:
        W=np.zeros((nv,len(BN)));BT,bf=ZC[n.replace('_pl','')[-1]] if K=='slp' and re.match('Canon_|Coude_|BrasH_|Dos_|index|middle|ring|pinky|thumb',n) and not n[-1].isdigit() else ZC[n[4]] if K=='slp' and n.startswith('Dos_') else ZB if re.match(TRONC,n) else ZT if re.match(MAINS,n) and n!='Sangle' else ZS
        for i,p in enumerate(X):
            if n=='Kimono_pose' and p.z<1.09 and abs(p.x)<.24:BT,bf=ZB
            elif n=='Kimono_pose':BT,bf=ZS
            h=BT.find_nearest(p)
            if h[0] is None:continue
            fc=bf[h[2]]
            for a_,w_ in zip(fc,poly_3d_calc([bV[k] for k in fc],h[0])):W[i]+=w_*bW[a_]
        if K=='slp' and n=='Gants':   # deux mains serrees : chaque ilot appartient a une seule main
            E=np.zeros(len(me.edges)*2,int);me.edges.foreach_get('vertices',E);q=iles(E.reshape(-1,2),nv);print('ILOTS GANTS',len(set(q)))
            L_=[i for i,b in enumerate(BN) if b.endswith('_l')];R_=[i for i,b in enumerate(BN) if b.endswith('_r')]
            for u in set(q):
                I=np.nonzero(q==u)[0];c='l' if W[I][:,L_].sum()>W[I][:,R_].sum() else 'r';T_,f_=ZC[c];W[I]=0
                for i in I:
                    h=T_.find_nearest(X[i]);fc=f_[h[2]]
                    for a_,w_ in zip(fc,poly_3d_calc([bV[k] for k in fc],h[0])):W[i]+=w_*bW[a_]
        W=np.maximum(W,0);W/=np.maximum(W.sum(1),1e-9)[:,None]
        E=np.zeros(len(me.edges)*2,int);me.edges.foreach_get('vertices',E);E=E.reshape(-1,2);dm=max(o.dimensions)
        if re.match(ILE,n):
            q=iles(E,nv);u,inv=np.unique(q,return_inverse=True);S=np.zeros((len(u),len(BN)));np.add.at(S,inv,W);S/=S.sum(1)[:,None];W=S[inv];mode='iles'
        elif re.search(DUR,mat) and not re.match('Semelle|Milieu',n) or dm<.07:
            m=W.mean(0)**2;W=np.tile(m/m.sum(),(nv,1));mode='rigide'
        else:
            it={'Pans':90,'Jupon':90,'Hakama_pose':40,'Cotte':20,'Capuche':14,'Echarpe':25,'Cuirasse':30}.get(n,0 if n in('Corps','Visage') else 6);W=lisser(W,E,it,nv);mode='souple'
    st_[mode]=st_.get(mode,0)+1
    # 4 os au plus
    ix=np.argsort(-W,1)[:,:4];M=np.zeros_like(W);np.put_along_axis(M,ix,np.take_along_axis(W,ix,1),1);M[M<.01]=0;M/=M.sum(1)[:,None]
    for j in range(len(BN)):
        nz=np.nonzero(M[:,j])[0]
        if len(nz):
            g=o.vertex_groups.new(name=BN[j])
            for i in nz:g.add([int(i)],float(M[i,j]),'REPLACE')
noms={o.name for o in col.objects}
for o in list(bpy.data.objects):
    if o.name not in noms and o is not arm:bpy.data.objects.remove(o)
bpy.context.view_layer.update()
from mathutils import Matrix
bpy.context.view_layer.update();GR={'J_Corps':[],'J_Props':[]}
for x in L:
    o=x[1]
    if o.name in CS or re.match('J_(Visage|Yeux|Tete$|Cils|Sourcils$)',o.name):continue
    GR['J_Props' if o['prop'] else 'J_Corps'].append(o)
for n,l in GR.items():
    if not l:continue
    for o in l:
        if o.data.users>1:o.data=o.data.copy()
        neg=o.matrix_world.determinant()<0;o.data.transform(o.matrix_world);o.matrix_world=Matrix.Identity(4)
        if neg:o.data.flip_normals()
        for u in list(o.data.uv_layers):o.data.uv_layers.remove(u) if K!='sam' or o.name!='J_Corps' else 0
    bpy.ops.object.select_all(action='DESELECT')
    for o in l:o.hide_viewport=False;o.select_set(True)
    bpy.context.view_layer.objects.active=l[0];bpy.ops.object.join();l[0].name=n;l[0].data.name=n
arm['cheveux']=json.dumps(CS);bpy.data.orphans_purge(do_recursive=True)
bpy.ops.wm.save_as_mainfile(filepath=P+f'rig/{K}_a.blend',compress=True);print('A',K,'TRIS',sum(x[2] for x in L),len(L),st_,'%.0fs'%(time.time()-T0))
