/* human.js — personnages réalistes : « Universal Base Characters » de Quaternius (CC0, squelette type Unreal à 65 os),
   animés avec l'« Universal Animation Library » (CC0) retargetée sur ce squelette (52 os, doigts compris).
   Un seul maillage skinné par personnage ; les vêtements sont générés dans le shader à partir de coordonnées du corps
   calculées une fois par sommet (hauteur, position le long du bras / de la jambe, pied) : longueur des manches, du bas,
   chaussures, épaisseur du tissu (le sommet est poussé le long de la normale), tissu mat sans relief musculaire.
   Peau teintée (dix carnations), cheveux / barbe / sourcils du kit attachés à l'os de la tête, accessoires simples. */
import * as THREE from '../vendor/three.module.min.js';
import {GLTFLoader} from '../vendor/addons/loaders/GLTFLoader.js';
import {clone as skClone} from '../vendor/addons/utils/SkeletonUtils.js';

export const HUM={ready:false,T:{},hair:{},A:null};
const TL=new THREE.TextureLoader();
function tex(u,srgb=true){const t=TL.load(u);if(srgb)t.colorSpace=THREE.SRGBColorSpace;t.flipY=false;t.anisotropy=4;return t}
const BASE='assets/chars/';
const HAIRS=['hair_buzzed','hair_buzzedfemale','hair_simpleparted','hair_long','hair_buns','hair_beard','eyebrows_regular','eyebrows_female'];

/* Les modèles sont des glTF dont les données binaires sont écrites en base64 dans le JSON (« data: »).
   Certaines pages interdisent de charger une adresse « data: » : on décode nous-mêmes et on reconstruit
   un glTF binaire (GLB) en mémoire, que le chargeur lit sans rien télécharger. */
async function chargerGltf(L,url){
 const j=await fetch(url).then(r=>{if(!r.ok)throw new Error(url+' : '+r.status);return r.json()});
 const b=j.buffers[0],uri=b.uri||'';let bin;
 if(uri.startsWith('data:')){const s=atob(uri.slice(uri.indexOf(',')+1));bin=new Uint8Array(s.length);for(let i=0;i<s.length;i++)bin[i]=s.charCodeAt(i)}
 else bin=new Uint8Array(await fetch(new URL(uri,new URL(url,location.href))).then(r=>r.arrayBuffer()));
 delete b.uri;b.byteLength=bin.length;
 let js=new TextEncoder().encode(JSON.stringify(j));const pj=(4-js.length%4)%4,pb=(4-bin.length%4)%4;
 if(pj){const x=new Uint8Array(js.length+pj);x.set(js);x.fill(32,js.length);js=x}
 const tot=12+8+js.length+8+bin.length+pb,out=new ArrayBuffer(tot),dv=new DataView(out),u8=new Uint8Array(out);
 dv.setUint32(0,0x46546C67,true);dv.setUint32(4,2,true);dv.setUint32(8,tot,true);
 dv.setUint32(12,js.length,true);dv.setUint32(16,0x4E4F534A,true);u8.set(js,20);
 const o=20+js.length;dv.setUint32(o,bin.length+pb,true);dv.setUint32(o+4,0x004E4942,true);u8.set(bin,o+8);
 return new Promise((res,rej)=>L.parse(out,'',res,rej))}
export async function loadHumans(){if(HUM.ready)return true;try{
 const L=new GLTFLoader();
 const [m,f,anim,...hg]=await Promise.all([chargerGltf(L,BASE+'male.json'),chargerGltf(L,BASE+'female.json'),fetch('assets/anim/ubc.json').then(r=>r.json()),...HAIRS.map(h=>chargerGltf(L,BASE+h+'.json'))]);
 HUM.tex={skin:{m:tex(BASE+'skin_m.webp'),f:tex(BASE+'skin_f.webp')},nrm:{m:tex(BASE+'nrm_m.webp',false),f:tex(BASE+'nrm_f.webp',false)},eye:tex(BASE+'eye.webp'),
  hair:[tex(BASE+'hair1.webp'),tex(BASE+'hair2.webp')],hairN:[tex(BASE+'hairn1.webp',false),tex(BASE+'hairn2.webp',false)]};
 prep(m,'m');prep(f,'f');
 HAIRS.forEach((h,i)=>{const g=hg[i];let sm;g.scene.traverse(o=>{if(o.isSkinnedMesh&&!sm)sm=o});if(!sm)return;sm.skeleton.pose();g.scene.updateMatrixWorld(true);
  const geo=sm.geometry.clone();for(const k of Object.keys(geo.attributes))if(!['position','normal','uv'].includes(k))geo.deleteAttribute(k);geo.applyMatrix4(sm.matrixWorld);
  HUM.hair[h]={geo,tx:/buns|long|female/.test(h)?1:0}});
 parseAnim(anim);HUM.ready=true;return true}catch(e){console.warn('Personnages réalistes indisponibles',e);return false}}

/* ---------- gabarit : maillages, coordonnées « vêtement » par sommet, matrices de l'os au repos ---------- */
function prep(g,sex){const sc=g.scene;let body,eyes,brows;sc.traverse(o=>{if(o.isSkinnedMesh){if(/Eyes/i.test(o.name))eyes=o;else if(/brow/i.test(o.name))brows=o;else body=o}});
 for(const o of [body,eyes,brows])if(o)for(const k of Object.keys(o.geometry.attributes))if(!['position','normal','uv','skinIndex','skinWeight'].includes(k))o.geometry.deleteAttribute(k);
 body.skeleton.pose();sc.updateMatrixWorld(true);const bones=body.skeleton.bones,bi=n=>bones.findIndex(b=>b.name===n),bw={};
 for(const b of bones)bw[b.name]=b.matrixWorld.clone();const pos=n=>new THREE.Vector3().setFromMatrixPosition(bw[n]);
 // groupes d'os
 const grp=new Int8Array(bones.length).fill(0);/* 0 tronc, 1 bras g, 2 bras d, 3 jambe g, 4 jambe d, 5 pied, 6 tête */
 bones.forEach((b,i)=>{const n=b.name;if(/^Head|neck/.test(n))grp[i]=n==='Head'?6:0;else if(/_l$/.test(n)&&/arm|hand|index|middle|ring|pinky|thumb/.test(n))grp[i]=1;else if(/_r$/.test(n)&&/arm|hand|index|middle|ring|pinky|thumb/.test(n))grp[i]=2;
  else if(/foot|ball/.test(n))grp[i]=5;else if(/thigh_l|calf_l/.test(n))grp[i]=3;else if(/thigh_r|calf_r/.test(n))grp[i]=4});
 const G=body.geometry,P=G.attributes.position,SI=G.attributes.skinIndex,SW=G.attributes.skinWeight,n=P.count,bc=new Float32Array(n*4),v=new THREE.Vector3();
 const sh={l:pos('upperarm_l'),r:pos('upperarm_r')},wr={l:pos('hand_l'),r:pos('hand_r')},hip={l:pos('thigh_l'),r:pos('thigh_r')},ank={l:pos('foot_l'),r:pos('foot_r')};
 const acc=new Float32Array(7);
 for(let i=0;i<n;i++){v.fromBufferAttribute(P,i).applyMatrix4(body.matrixWorld);acc.fill(0);for(let k=0;k<4;k++)acc[grp[SI.getComponent(i,k)]]+=SW.getComponent(i,k);
  let gi=0;for(let k=1;k<7;k++)if(acc[k]>acc[gi])gi=k;let at=-1,lt=-1;
  if(gi===1||gi===2){const s=gi===1?'l':'r',a=sh[s],d=wr[s].clone().sub(a);at=v.clone().sub(a).dot(d)/d.lengthSq()}
  if(gi===3||gi===4||gi===5){const s=v.x>0?'l':'r';lt=(hip[s].y-v.y)/(hip[s].y-ank[s].y)}
  bc[i*4]=v.y;bc[i*4+1]=at;bc[i*4+2]=lt;bc[i*4+3]=acc[5]}
 G.setAttribute('bc',new THREE.BufferAttribute(bc,4));
 const head=pos('Head');HUM.T[sex]={scene:sc,bw,headY:head.y,neckY:pos('neck_01').y,waistY:pos('spine_02').y-.02,hipY:pos('pelvis').y,
  shoulderY:sh.l.y,top:head.y+.2}}

/* ---------- animations (même format que l'ancienne bibliothèque, 52 os) ---------- */
function parseAnim(j){const dec=s=>{const b=atob(s),u=new Uint8Array(b.length);for(let i=0;i<b.length;i++)u[i]=b.charCodeAt(i);return u.buffer};
 const A={fps:j.fps,bones:j.bones,C:{}};for(const [k,c] of Object.entries(j.clips)){const qi=new Int16Array(dec(c.q)),q=new Float32Array(qi.length);for(let i=0;i<qi.length;i++)q[i]=qi[i]/32767;A.C[k]={...c,q,p:new Float32Array(dec(c.p)),fps:j.fps}}
 const idx=(re)=>j.bones.map((b,i)=>re.test(b)?i:-1).filter(i=>i>=0);
 A.ALL=[...j.bones.keys()];A.CORE=idx(/^(pelvis|spine|neck|Head|clavicle|upperarm|lowerarm|hand|thigh|calf|foot|ball)/);
 A.UPPER=idx(/^(spine|neck|Head|clavicle|upperarm|lowerarm|hand|index|middle|ring|pinky|thumb)/);A.ARMS=idx(/^(clavicle|upperarm|lowerarm|hand|index|middle|ring|pinky|thumb)/);A.ARMR=idx(/_r$/).filter(i=>!/thigh|calf|foot|ball/.test(j.bones[i]));
 A.FING=idx(/^(index|middle|ring|pinky|thumb)/);A.NA=j.bones.length;A.PL=A.NA*4+3;
 const s=A.C.Sitting_Idle_Loop;HUM.sitH=s?s.p[2]-.1:.5;HUM.A=A}

/* ---------- matériaux ---------- */
const lin=c=>new THREE.Color(c);/* Color() convertit déjà l'hexadécimal sRGB en linéaire */
const SKIN_REF=new THREE.Color().setRGB(.62,.36,.22);/* teinte moyenne (linéaire) de la texture de peau */
const VS_HEAD=`attribute vec4 bc;varying vec4 vBc;uniform vec4 uG;uniform vec4 uG2;
float hCover(vec4 b){float arm=step(-.5,b.y),leg=step(-.5,b.z);
 float top=arm>.5?step(b.y,uG.x):(leg>.5?0.:step(b.x,uG.w)*step(uG.z,b.x));
 float bot=leg>.5?step(b.z,uG.y):(arm>.5?0.:step(b.x,uG.z+.035));
 float sh=max(step(.5,b.w),leg*step(.955,b.z))*uG2.z;
 return max(max(top*uG2.x,bot*uG2.y),sh*.012);}
`;
const FS_HEAD=`varying vec4 vBc;uniform vec3 uTop;uniform vec3 uBot;uniform vec3 uShoe;uniform vec3 uSkin;uniform vec4 uG;uniform vec4 uG2;uniform vec4 uG3;
`;
function humanMat(sex){const m=new THREE.MeshStandardMaterial({map:HUM.tex.skin[sex],normalMap:HUM.tex.nrm[sex],roughness:.58,metalness:0});
 const u={uTop:{value:new THREE.Color()},uBot:{value:new THREE.Color()},uShoe:{value:new THREE.Color()},uSkin:{value:new THREE.Color(1,1,1)},
  uG:{value:new THREE.Vector4(.4,.95,1,1.5)},uG2:{value:new THREE.Vector4(.006,.007,1,0)},uG3:{value:new THREE.Vector4(0,0,0,0)}};m.userData.u=u;
 m.onBeforeCompile=s=>{Object.assign(s.uniforms,u);
  s.vertexShader=VS_HEAD+s.vertexShader.replace('#include <begin_vertex>','#include <begin_vertex>\nvBc=bc;transformed+=normal*hCover(bc);');
  s.fragmentShader=FS_HEAD+s.fragmentShader
   .replace('#include <map_fragment>',`#include <map_fragment>
 float aw=fwidth(vBc.y)+1e-4,lw=fwidth(vBc.z)+1e-4,yw=fwidth(vBc.x)+1e-4;
 float isA=step(-.5,vBc.y),isL=step(-.5,vBc.z);
 float cTop=isA>.5?smoothstep(uG.x+aw,uG.x-aw,vBc.y):(isL>.5?0.:smoothstep(uG.w+yw,uG.w-yw,vBc.x)*smoothstep(uG.z-yw,uG.z+yw,vBc.x));
 float cBot=isL>.5?smoothstep(uG.y+lw,uG.y-lw,vBc.z):(isA>.5?0.:smoothstep(uG.z+.035+yw,uG.z+.035-yw,vBc.x));
 float cSh=max(smoothstep(.4,.6,vBc.w),isL*smoothstep(.95,.96,vBc.z))*uG2.z;
 cTop*=step(.0001,uG2.x);cBot*=step(.0001,uG2.y);
 vec3 skinC=diffuseColor.rgb*uSkin;
 float sole=cSh*smoothstep(.035,.025,vBc.x);
 float denim=uG2.w*(.93+.07*sin((vMapUv.x+vMapUv.y)*1400.));
 vec3 botC=uBot*(uG2.w>.5?denim:1.);
 vec3 cl=cSh>.5?mix(uShoe,vec3(.9),sole*uG3.x):(cTop>.5?uTop*(1.-.18*uG3.y*smoothstep(.15,0.,abs(vBc.x-uG.z-.06))):botC);
 float clothK=max(max(cTop,cBot),cSh);
 diffuseColor.rgb=mix(skinC,cl,clothK);`)
   .replace('#include <normal_fragment_maps>','#include <normal_fragment_maps>\n normal=normalize(mix(normal,nonPerturbedNormal,clothK*.85));')
   .replace('#include <roughnessmap_fragment>','#include <roughnessmap_fragment>\n roughnessFactor=mix(roughnessFactor,cSh>.5?.45:.9,clothK);')};
 m.customProgramCacheKey=()=>'human1';return m}
let eyeM=null;const hairMats=new Map();
function hairMat(col,k){const key=col+'_'+k;if(hairMats.has(key))return hairMats.get(key);const c=lin(col).multiplyScalar(3.2);
 const m=new THREE.MeshStandardMaterial({map:HUM.tex.hair[k],normalMap:HUM.tex.hairN[k],color:c,roughness:.55,metalness:0,side:THREE.DoubleSide});hairMats.set(key,m);return m}

/* ---------- tenue : paramètres du shader selon le « look » ---------- */
const TOPS={tshirt:{sl:.42,th:.006},debardeur:{sl:-.05,th:.005},sweat:{sl:1.02,th:.013,ny:-.02},pull:{sl:1.02,th:.011},chemise:{sl:1.0,th:.007},veste:{sl:1.02,th:.016},robe:{sl:.3,th:.006,dress:1},salopette:{sl:.42,th:.007,overall:1},holo:{sl:1.02,th:.016}};
const BOTS={jean:{len:.94,th:.008,denim:1},jogging:{len:.95,th:.011},short:{len:.42,th:.008},jupe:{len:.36,th:.01}};
export function dressHuman(h,L){const u=h.mat.userData.u,T=HUM.T[h.sex],tp=TOPS[L.top]||TOPS.tshirt,bt=BOTS[L.bottom]||BOTS.jean,C=v=>new THREE.Color(v??0x333333);
 const sc=new THREE.Color(L.skin??0xe0ac8a),near=c=>{const k=new THREE.Color(c??0);return Math.abs(k.r-sc.r)+Math.abs(k.g-sc.g)+Math.abs(k.b-sc.b)<.32};
 // un haut couleur peau donnerait l'impression d'un torse nu : on prend la 2e couleur ou un gris anthracite
 const topCol=near(L.topC)?(near(L.top2C)?0x2a2d33:L.top2C):L.topC;u.uTop.value.copy(C(topCol));u.uBot.value.copy(tp.dress?C(topCol):C(L.botC));u.uShoe.value.copy(C(L.shoeC));
 const sk=lin(L.skin??0xe0ac8a);u.uSkin.value.setRGB(sk.r/SKIN_REF.r,sk.g/SKIN_REF.g,sk.b/SKIN_REF.b);
 const len=tp.dress?Math.max(bt.len,.5):bt.len;u.uG.value.set(tp.sl,L.bottom==='jupe'||tp.dress?Math.min(len,.45):len,T.waistY-(L.top==='robe'?.0:.0),T.neckY+(tp.ny||0)-.015);
 u.uG2.value.set(tp.th,L.bottom==='jupe'||tp.dress?.016:bt.th,1,bt.denim&&!tp.dress?1:0);u.uG3.value.set(L.shoes==='baskets'?1:0,L.top==='veste'||L.top==='holo'?1:0,0,0)}

/* ---------- personnage ---------- */
const HAIR_OF={rase:'hair_buzzed',court:'hair_simpleparted',frange:'hair_simpleparted',boucles:'hair_buns',bob:'hair_long',milong:'hair_long',long:'hair_long',queue:'hair_buns',couettes:'hair_buns',chignon:'hair_buns',afro:'hair_buns',crete:'hair_buzzed',meches:'hair_simpleparted'};
export function sexOf(L){return L.sil==='f'?'f':L.sil==='m'?'m':(((L.skin|0)^(L.hairC|0)^(L.topC|0))%2?'f':'m')}
export function buildHuman(L){const sex=sexOf(L),T=HUM.T[sex],root=skClone(T.scene);const meshes=[];let body=null;
 root.traverse(o=>{if(o.isSkinnedMesh){meshes.push(o);o.frustumCulled=true;if(/Eyes/i.test(o.name)){o.material=eyeM||(eyeM=new THREE.MeshStandardMaterial({map:HUM.tex.eye,roughness:.12}));o.userData.detail=1}
  else if(/brow/i.test(o.name)){o.material=hairMat(L.hairC??0x2a1a10,sex==='f'?1:0);o.userData.detail=1}else{body=o;o.castShadow=true}}});
 const mat=humanMat(sex);body.material=mat;
 const bones={};body.skeleton.bones.forEach(b=>bones[b.name]=b);
 const h={root,sex,T,mat,body,meshes,bones,att:[]};dressHuman(h,L);
 // cheveux, barbe : géométrie en repère modèle -> repère de l'os de la tête
 const inv=T.bw.Head.clone().invert();
 const addHead=(key,col)=>{const H=HUM.hair[key];if(!H)return;if(!H.loc){H.loc={};}const g=H.loc[sex]||(H.loc[sex]=H.geo.clone().applyMatrix4(inv));const m=new THREE.Mesh(g,hairMat(col,H.tx));m.castShadow=true;bones.Head.add(m);h.att.push(m);return m};
 const hs=L.hairStyle||L.hair;let hk=HAIR_OF[hs]||'hair_simpleparted';if(hk==='hair_buzzed'&&sex==='f')hk='hair_buzzedfemale';if(hk==='hair_simpleparted'&&sex==='f'&&hs!=='court')hk='hair_long';
 if(hs!=='chauve')addHead(hk,L.hairC??0x2a1a10);
 if(sex==='m'&&L.beard&&L.beard!=='non')addHead('hair_beard',L.hairC??0x2a1a10);
 accessories(h,L);
 h.scale=1.75/T.top*(sex==='f'?.96:1);h.eyeY=T.headY+.09;return h}
/* objet attaché à un os, défini en repère modèle (au repos) */
function attachModel(h,bone,obj,x,y,z,rx=0,ry=0,rz=0){const M=new THREE.Matrix4().compose(new THREE.Vector3(x,y,z),new THREE.Quaternion().setFromEuler(new THREE.Euler(rx,ry,rz)),new THREE.Vector3(1,1,1));
 M.premultiply(h.T.bw[bone].clone().invert());M.decompose(obj.position,obj.quaternion,obj.scale);h.bones[bone].add(obj);h.att.push(obj);return obj}
const AM={};const am=(k,o)=>AM[k]||(AM[k]=new THREE.MeshStandardMaterial(o));
function accessories(h,L){const A=new Set(L.acc||[]),T=h.T,hy=T.headY,M=(g,m)=>{const o=new THREE.Mesh(g,m);o.castShadow=true;return o};
 if(A.has('lunettes')||A.has('soleil')){const g=new THREE.Group(),fr=am('fr',{color:0x15151a,roughness:.3,metalness:.4}),gl=A.has('soleil')?am('sg',{color:0x080808,roughness:.05,metalness:.6}):am('cg',{color:0xd8e8ff,roughness:.05,transparent:true,opacity:.25});
  for(const s of [1,-1]){const r=M(new THREE.TorusGeometry(.024,.003,6,20),fr);r.position.set(s*.033,0,0);g.add(r);const l=M(new THREE.CircleGeometry(.023,16),gl);l.position.set(s*.033,0,.001);g.add(l);
   const t=M(new THREE.BoxGeometry(.003,.003,.1),fr);t.position.set(s*.058,0,-.05);g.add(t)}const b=M(new THREE.BoxGeometry(.016,.003,.003),fr);g.add(b);attachModel(h,'Head',g,0,hy+.075,.105)}
 if(A.has('casquette')){const c=am('cap'+(L.topC||0),{color:L.topC??0x22252b,roughness:.85});const s=M(new THREE.SphereGeometry(.112,20,12,0,Math.PI*2,0,Math.PI/2),c);s.scale.set(1,.75,1.08);const v=M(new THREE.CylinderGeometry(.09,.09,.008,20,1,false,-Math.PI/2,Math.PI),c);v.position.set(0,0,.09);v.scale.set(1,1,.9);
  const g=new THREE.Group();g.add(s,v);attachModel(h,'Head',g,0,hy+.13,.005,-.12)}
 if(A.has('bonnet')){const c=am('bon'+(L.botC||0),{color:L.botC??0x8a2030,roughness:.95});const s=M(new THREE.SphereGeometry(.114,20,12,0,Math.PI*2,0,Math.PI*.55),c);s.scale.set(1,.95,1.05);attachModel(h,'Head',s,0,hy+.1,-.005,-.15)}
 if(A.has('casque')){const c=am('hp',{color:0x18181c,roughness:.4,metalness:.3});const g=new THREE.Group();const arc=M(new THREE.TorusGeometry(.115,.009,6,24,Math.PI),c);g.add(arc);for(const s of [1,-1]){const e=M(new THREE.CylinderGeometry(.04,.04,.03,16),c);e.rotation.z=Math.PI/2;e.position.set(s*.105,-.005,0);g.add(e)}attachModel(h,'Head',g,0,hy+.07,0)}
 if(A.has('couronne')){const c=am('gold',{color:0xffcc44,roughness:.25,metalness:1});const g=M(new THREE.CylinderGeometry(.085,.08,.06,10,1,true),c);attachModel(h,'Head',g,0,hy+.2,-.01)}
 if(A.has('chaine')){const c=am('gold',{color:0xffcc44,roughness:.25,metalness:1});const g=M(new THREE.TorusGeometry(.085,.006,6,28),c);g.scale.set(1,1,.8);attachModel(h,'spine_03',g,0,T.neckY-.06,.03,Math.PI/2.4)}
 if(A.has('echarpe')){const c=am('sc'+(L.botC||0),{color:L.botC??0xc0502e,roughness:.95});const g=M(new THREE.TorusGeometry(.075,.028,8,20),c);g.scale.set(1.1,1,.9);attachModel(h,'neck_01',g,0,T.neckY-.01,.0,Math.PI/2)}
 if(A.has('sac')){const c=am('bag',{color:0x2a3340,roughness:.8});const g=new THREE.Group();const b=M(new THREE.BoxGeometry(.3,.4,.15),c);g.add(b);const p=M(new THREE.BoxGeometry(.24,.16,.05),c);p.position.set(0,-.08,-.09);g.add(p);attachModel(h,'spine_03',g,0,T.shoulderY-.22,-.2)}
 if(A.has('aureole')){const o=new THREE.Mesh(new THREE.TorusGeometry(.13,.012,6,28),new THREE.MeshBasicMaterial({color:0xfff2a8,toneMapped:false}));attachModel(h,'Head',o,0,hy+.33,0,Math.PI/2)}
 if(A.has('ailes')){const m=new THREE.MeshBasicMaterial({color:0xc4a2ff,transparent:true,opacity:.7,toneMapped:false});for(const s of [-1,1]){const o=new THREE.Mesh(new THREE.SphereGeometry(1,12,8),m);o.scale.set(.32,.5,.03);attachModel(h,'spine_03',o,s*.25,T.shoulderY-.05,-.2,0,s*.5,s*.4)}}}

/* arme / objet dans la main droite : repère de l'objet (+z vers l'avant, +y vers le haut) aligné sur la main au repos
   (doigts vers −x, pouce vers +z) ; prise au creux de la paume */
const GRIP={gun:new THREE.Matrix4().makeBasis(new THREE.Vector3(0,-1,0),new THREE.Vector3(0,0,1),new THREE.Vector3(-1,0,0)),
 melee:new THREE.Matrix4().makeBasis(new THREE.Vector3(1,0,0),new THREE.Vector3(0,1,0),new THREE.Vector3(0,0,1))};
export function holdHuman(h,kind,mesh){const T=h.T,hp=new THREE.Vector3().setFromMatrixPosition(T.bw.hand_r);
 const M=(kind==='pistol'||kind==='smg'||kind==='shotgun'?GRIP.gun:GRIP.melee).clone();M.setPosition(hp.x-.085,hp.y-.025,hp.z+.01);
 M.premultiply(T.bw.hand_r.clone().invert());M.decompose(mesh.position,mesh.quaternion,mesh.scale);h.bones.hand_r.add(mesh)}
export function disposeHuman(h){h.mat.dispose();h.root.parent?.remove(h.root)}
