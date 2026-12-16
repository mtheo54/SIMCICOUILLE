/* people.js — personnages « mini-perso » : grosse tête expressive, corps arrondi, un seul maillage
   articulé par personnage (un appel de dessin), visage animé (clignement, bouche, sourcils),
   tenues et accessoires, personnalités (démarche, humeur, phrases, gestes). */
import * as THREE from '../vendor/three.module.min.js';
import {mergeGeometries} from '../vendor/addons/utils/BufferGeometryUtils.js';
import {rng,pick,hash,clamp,TAU,canvas,lerp} from './util.js';

/* ===== Garde-robe ===== */
export const LOOK={
 sil:[['f','Féminine'],['m','Masculine'],['n','Neutre']],
 skin:[0xffe0cc,0xf6d0b4,0xeec1a2,0xe0ac8a,0xd09a74,0xb97f5a,0xa06a46,0x8a5637,0x6e432a,0x4a2c1a],
 hairC:[0x1b1512,0x3a2418,0x6a4426,0x8a3a1e,0xc8783a,0xd9b46a,0xf0e2b0,0xeeeeee,0x8a8a8a,0xff6fb5,0x4a7dff,0x8b5cf6,0x34c38f,0xd63031,0x38d6f2],
 eyeC:[0x2a1a10,0x5a3a1a,0x3a6a3a,0x2a5a9a,0x6a7a8a,0x7a4a9a],
 cloth:[0xf6f6f2,0x1d1d22,0x3a3f4a,0x7a8494,0x2f4a7a,0x3a6fb0,0x7fb6e0,0x2f7d32,0x8ab04a,0xd8c49a,0x8a5a3b,0xc0502e,0xe8742a,0xf2c14e,0xe0218a,0x8b5cf6,0xff9ad9,0x9f1d2c,0x2ab0a0],
 hair:[['rase','Rasé'],['court','Court'],['frange','Frange'],['boucles','Bouclé'],['bob','Carré'],['milong','Mi-long'],['long','Long'],['queue','Queue-de-cheval'],['couettes','Couettes'],['chignon','Chignon'],['afro','Afro'],['crete','Crête'],['meches','Mèches']],
 eyes:[['rond','Ronds'],['grands','Grands'],['amande','Amande'],['fins','Rieurs'],['endormis','Endormis']],
 brows:[['fins','Fins'],['normaux','Normaux'],['epais','Épais'],['arques','Arqués']],
 mouth:[['sourire','Sourire'],['grand','Grand sourire'],['neutre','Neutre'],['timide','Petit']],
 nose:[['petit','Petit'],['rond','Rond'],['long','Long']],
 beard:[['non','Aucune'],['moustache','Moustache'],['courte','Courte'],['fournie','Fournie']],
 top:[['tshirt','T-shirt'],['debardeur','Débardeur'],['sweat','Sweat à capuche'],['pull','Pull'],['chemise','Chemise'],['veste','Veste'],['robe','Robe'],['salopette','Salopette'],['holo','Veste holo',true]],
 bottom:[['jean','Jean'],['jogging','Jogging'],['short','Short'],['jupe','Jupe']],
 shoes:[['baskets','Baskets'],['bottes','Bottes'],['ville','De ville']],
 acc:[['lunettes','Lunettes'],['soleil','Lunettes de soleil'],['casque','Casque audio'],['bonnet','Bonnet'],['casquette','Casquette'],['chaine','Chaîne'],['echarpe','Écharpe'],['sac','Sac à dos'],['couronne','Couronne',true],['aureole','Auréole',true],['ailes','Ailes néon',true]]
};
export const PREM_ITEMS=new Set(['holo','couronne','aureole','ailes']);
const HEAD_ACC=new Set(['bonnet','casquette','couronne']);

/* ===== Personnalités ===== */
export const TRAITS={
 joyeux:{n:'Joyeux·se',d:'Démarche sautillante, salue tout le monde.',speed:1,bounce:1.6,mood:'joie',emotes:['salut','danse','rire'],say:['Belle journée !','Coucou !','J’adore cette ville.','On va au café ?']},
 timide:{n:'Timide',d:'Petits pas, rougit facilement.',speed:.8,bounce:.5,mood:'timide',emotes:['gene','salut'],say:['Euh… salut.','Oh, pardon !','…','C’est joli ici.']},
 energique:{n:'Énergique',d:'Court partout, saute de joie.',speed:1.35,bounce:1.3,mood:'joie',emotes:['saut','victoire','danse'],say:['Allez on bouge !','Trop bien !!','Course jusqu’au pont ?','Wouhou !']},
 calme:{n:'Calme',d:'Prend son temps, aime s’asseoir.',speed:.85,bounce:.6,mood:'neutre',emotes:['reflechit','etire'],say:['Tranquille.','On respire.','Quel calme.','Le soleil est bon.']},
 artiste:{n:'Artiste',d:'Danse en marchant, a toujours un son en tête.',speed:.95,bounce:1.2,mood:'joie',emotes:['danse','reflechit','danse'],say:['J’ai une prod en tête.','Ce bâtiment, quelle ligne !','Écoute ce son.','Inspiration !']},
 grincheux:{n:'Grincheux·se',d:'Bras croisés, mais au fond adorable.',speed:.9,bounce:.4,mood:'boude',emotes:['bras','soupir'],say:['Hmpf.','Encore des travaux…','Qui a mis cette route là ?','Bon, d’accord.']},
 reveur:{n:'Rêveur·se',d:'Regarde le ciel, se perd en chemin.',speed:.8,bounce:.8,mood:'reve',emotes:['ciel','reflechit'],say:['Tu as vu ce nuage ?','Je rêvais d’une ville comme ça.','Hmm…','Les étoiles ce soir…']},
 bavard:{n:'Bavard·e',d:'Parle à tout le monde.',speed:1,bounce:1,mood:'joie',emotes:['parle','rire','salut'],say:['Tu sais quoi ?','Alors, quoi de neuf ?','J’ai vu un truc fou !','Attends, je te raconte…']},
 sportif:{n:'Sportif·ve',d:'Fait son jogging, s’étire souvent.',speed:1.25,bounce:1,mood:'neutre',emotes:['etire','saut'],say:['Encore un tour !','Bien échauffé·e.','10 000 pas !','On fait un match ?']}
};
export const TRAIT_IDS=Object.keys(TRAITS);

/* ===== Apparence par défaut et validation ===== */
const ids=a=>a.map(x=>x[0]);
export function defaultLook(seedStr,themeLook,prem){
 const r=rng(hash(seedStr)),sil=pick(r,['f','m','f','m','n']);
 const hs=sil==='f'?pick(r,['long','bob','queue','chignon','boucles','couettes','milong','afro','frange']):sil==='m'?pick(r,['court','rase','boucles','crete','afro','meches','court','frange']):pick(r,['milong','bob','boucles','meches','queue','court']);
 const tl=themeLook||{};
 const top=pick(r,(tl.tops||['tshirt','sweat','chemise','veste','pull']).filter(t=>t!=='holo'||prem));
 return{sil,height:.95+r()*.12,build:r()*.6,head:.95+r()*.1,skin:pick(r,LOOK.skin),eyes:pick(r,['rond','rond','grands','amande','fins']),eyeC:pick(r,LOOK.eyeC),brows:pick(r,['fins','normaux','epais','arques']),
  mouth:pick(r,['sourire','sourire','grand','neutre','timide']),nose:pick(r,['petit','petit','rond','long']),blush:r()<.4,freckles:r()<.15,beard:sil==='m'&&r()<.35?pick(r,['moustache','courte','fournie']):'non',
  hairStyle:hs,hairC:r()<.65?pick(r,tl.hairC||LOOK.hairC.slice(0,8)):pick(r,LOOK.hairC),top,topC:pick(r,tl.cols||LOOK.cloth),top2C:pick(r,LOOK.cloth),
  bottom:sil==='f'&&top!=='robe'&&r()<.3?pick(r,['jupe','short']):pick(r,['jean','jean','jogging','short']),botC:pick(r,[0x2f4a7a,0x1d1d22,0x3a3f4a,0x7a8494,0xd8c49a,0x2f5a4a]),
  shoes:pick(r,['baskets','baskets','bottes','ville']),shoeC:pick(r,[0xf6f6f2,0x1d1d22,0x8a5a3b,0xe0218a,0x3a6fb0,0xf2c14e]),
  acc:(tl.acc||[]).filter(a=>!PREM_ITEMS.has(a)||prem).filter(()=>r()<.6),trait:pick(r,TRAIT_IDS),phrase:''}}
export function sanitizeLook(l,base){
 const o={...base};if(!l||typeof l!=='object')return o;
 const num=(k,a,b)=>{if(Number.isFinite(+l[k]))o[k]=clamp(+l[k],a,b)};
 const col=k=>{if(Number.isFinite(+l[k])&&+l[k]>=0&&+l[k]<=0xffffff)o[k]=+l[k]};
 const one=(k,list)=>{if(list.includes(l[k]))o[k]=l[k]};
 num('height',.85,1.18);num('build',0,1);num('head',.88,1.18);['skin','eyeC','hairC','topC','top2C','botC','shoeC'].forEach(col);
 one('sil',ids(LOOK.sil));one('eyes',ids(LOOK.eyes));one('brows',ids(LOOK.brows));one('mouth',ids(LOOK.mouth));one('nose',ids(LOOK.nose));one('beard',ids(LOOK.beard));
 one('hairStyle',ids(LOOK.hair));one('top',ids(LOOK.top));one('bottom',ids(LOOK.bottom));one('shoes',ids(LOOK.shoes));one('trait',TRAIT_IDS);
 if(typeof l.blush==='boolean')o.blush=l.blush;if(typeof l.freckles==='boolean')o.freckles=l.freckles;if(typeof l.phrase==='string')o.phrase=l.phrase.slice(0,60);
 if(Array.isArray(l.acc)){const a=l.acc.filter(x=>ids(LOOK.acc).includes(x));let head=false;o.acc=a.filter(x=>{if(HEAD_ACC.has(x)){if(head)return false;head=true}return true}).slice(0,6)}
 return o}
export function stripPremium(L){if(L.top==='holo')L.top='veste';L.acc=L.acc.filter(a=>!PREM_ITEMS.has(a));return L}

/* ===== Construction du maillage articulé ===== */
const B={root:0,hips:1,spine:2,head:3,armL:4,armR:5,legL:6,legR:7,eyeL:8,eyeR:9,mSmile:10,mOpen:11,mFlat:12,mSad:13,browL:14,browR:15,foreL:16,foreR:17};
const NB=18;
const _c=new THREE.Color(),_m=new THREE.Matrix4(),_q=new THREE.Quaternion(),_e=new THREE.Euler();
export const personMat=new THREE.MeshStandardMaterial({vertexColors:true,roughness:.62,metalness:0});
export const glowPMat=new THREE.MeshBasicMaterial({vertexColors:true,toneMapped:false});

function part(list,geo,bone,col,pos=[0,0,0],rot=[0,0,0],scl=[1,1,1]){
 let g=geo.index?geo.toNonIndexed():geo.clone();
 _m.compose(new THREE.Vector3(...pos),_q.setFromEuler(_e.set(...rot)),new THREE.Vector3(...scl));g.applyMatrix4(_m);
 if(RM)remapPart(g,bone);
 const n=g.attributes.position.count,c=new Float32Array(n*3),si=new Uint16Array(n*4),sw=new Float32Array(n*4);_c.set(col);
 for(let i=0;i<n;i++){c[i*3]=_c.r;c[i*3+1]=_c.g;c[i*3+2]=_c.b;si[i*4]=bone;sw[i*4]=1}
 g.setAttribute('color',new THREE.BufferAttribute(c,3));g.setAttribute('skinIndex',new THREE.BufferAttribute(si,4));g.setAttribute('skinWeight',new THREE.BufferAttribute(sw,4));
 for(const k of Object.keys(g.attributes))if(!['position','normal','color','skinIndex','skinWeight'].includes(k))g.deleteAttribute(k);
 list.push(g)}
const SPH=(q)=>new THREE.SphereGeometry(1,Math.round(16*q),Math.round(12*q));
const CAP=(r,l,q)=>new THREE.CapsuleGeometry(r,l,Math.max(2,Math.round(4*q)),Math.round(12*q));
const CYL=(rt,rb,h,q,open=false,ts=0,tl=TAU)=>new THREE.CylinderGeometry(rt,rb,h,Math.round(14*q),1,open,ts,tl);
const SHELL=(q,ts,tl,ps=0,pl=TAU)=>new THREE.SphereGeometry(1,Math.round(18*q),Math.round(12*q),ps,pl,ts,tl);
const BOX=(w,h,d)=>new THREE.BoxGeometry(w,h,d);
const TOR=(r,t,q,arc=TAU)=>new THREE.TorusGeometry(r,t,Math.max(3,Math.round(6*q)),Math.round(18*q),arc);

/* Positions de repos (avant mise à l'échelle) */
export const PS=.98;/* échelle des personnages dans le monde (≈ 1,72 m pour une taille moyenne) */
export const sitY=p=>R.hipSit*p.group.scale.y;
const J={hip:.46,shoulder:.8,neck:.86,head:1.1,HR:.25};
/* Proportions réelles : le personnage est d'abord modelé dans le gabarit d'origine (grosse tête), puis chaque partie
   est replacée sur un squelette d'adulte (≈ 7,5 têtes de haut) : jambes et bras allongés, tête réduite, torse élargi.
   Les petites pièces (mains, chaussures, poignets) gardent leur forme : seul leur point d'ancrage est déplacé. */
const R={hip:.93,spine:.99,neckB:1.476,headP:1.51,head:.46,shoulder:1.4,arm:1.9,leg:2.02,hipSit:.5};
let RM=null;
function makeRemap(bw,sx,hipW){const ax0=bw*sx+.055,ax1=bw*sx*1.1+.035,lx0=.085*hipW,lx1=.1*hipW;
 const head=v=>[v[0]*R.head,R.headP+(v[1]-J.neck)*R.head,v[2]*R.head];
 const arm=sd=>v=>[sd*ax1+(v[0]-sd*ax0)*.9,R.shoulder+(v[1]-J.shoulder)*R.arm,v[2]*.9];
 const leg=sd=>v=>[sd*lx1+(v[0]-sd*lx0)*1.1,R.hip+(v[1]-J.hip)*R.leg,v[2]*1.1];
 const M={};M[B.root]=v=>v;M[B.hips]=v=>[v[0]*1.1,R.hip+(v[1]-J.hip)*1.2,v[2]*1.1];M[B.spine]=v=>[v[0]*1.1,R.spine+(v[1]-(J.hip+.06))*1.25,v[2]*1.05];
 for(const k of ['head','eyeL','eyeR','mSmile','mOpen','mFlat','mSad','browL','browR'])M[B[k]]=head;
 M[B.armL]=M[B.foreL]=arm(1);M[B.armR]=M[B.foreR]=arm(-1);M[B.legL]=leg(1);M[B.legR]=leg(-1);return M}
const _bb=new THREE.Box3();
function remapPart(g,bone){const f=RM[bone],P=g.attributes.position,a=P.array;
 const limb=bone===B.armL||bone===B.armR||bone===B.foreL||bone===B.foreR||bone===B.legL||bone===B.legR;
 if(limb){_bb.setFromBufferAttribute(P);const h=_bb.max.y-_bb.min.y;if(h<.15){const isLeg=bone===B.legL||bone===B.legR,sc=isLeg?1.2:1.05;
  const an=[(_bb.min.x+_bb.max.x)/2,isLeg?_bb.min.y:(_bb.min.y+_bb.max.y)/2,(_bb.min.z+_bb.max.z)/2],to=f(an);
  for(let i=0;i<a.length;i+=3){a[i]=to[0]+(a[i]-an[0])*sc;a[i+1]=to[1]+(a[i+1]-an[1])*sc;a[i+2]=to[2]+(a[i+2]-an[2])*sc}return}}
 const o0=f([0,0,0]),S=[f([1,0,0])[0]-o0[0],f([0,1,0])[1]-o0[1],f([0,0,1])[2]-o0[2]],N=g.attributes.normal?.array;
 for(let i=0;i<a.length;i+=3){const o=f([a[i],a[i+1],a[i+2]]);a[i]=o[0];a[i+1]=o[1];a[i+2]=o[2];
  if(N){const x=N[i]/S[0],y=N[i+1]/S[1],z=N[i+2]/S[2],l=Math.hypot(x,y,z)||1;N[i]=x/l;N[i+1]=y/l;N[i+2]=z/l}}}
function buildGeometry(L,q=1){
 const P=[],HR=J.HR*L.head,hy=J.head+(L.head-1)*.12,bw=lerp(.15,.2,L.build),sx=L.sil==='m'?1.08:L.sil==='f'?.94:1,hipW=L.sil==='f'?1.08:1;RM=makeRemap(bw,sx,hipW);
 const skin=L.skin,top=L.topC,top2=L.top2C,bot=L.botC,hair=L.hairC;
 const darker=h=>_c.set(h).multiplyScalar(.75).getHex(),lighter=h=>_c.set(h).lerp(new THREE.Color(0xffffff),.3).getHex();
 // --- tête ---
 part(P,SPH(q),B.head,skin,[0,hy,0],[0,0,0],[HR*1.02,HR*.98,HR]);
 for(const s of [-1,1])part(P,SPH(q*.6),B.head,skin,[s*HR*.98,hy-.01,0],[0,0,0],[.045,.07,.05]); // oreilles
 // nez
 const nz=HR*.98;if(L.nose==='petit')part(P,SPH(q*.5),B.head,darker(skin),[0,hy-.04,nz],[0,0,0],[.022,.018,.018]);
 else if(L.nose==='rond')part(P,SPH(q*.5),B.head,darker(skin),[0,hy-.04,nz],[0,0,0],[.035,.03,.03]);
 else part(P,SPH(q*.5),B.head,darker(skin),[0,hy-.035,nz+.005],[-.3,0,0],[.022,.04,.035]);
 // yeux : blanc + iris + pupille + reflet, sur un os chacun (clignement)
 const ew={rond:[.042,.05],grands:[.052,.064],amande:[.05,.036],fins:[.048,.018],endormis:[.046,.026]}[L.eyes]||[.042,.05];
 for(const [s,bone] of [[1,B.eyeL],[-1,B.eyeR]]){const ex=s*HR*.36,ey=hy+.02,ez=Math.sqrt(Math.max(0,HR*HR-ex*ex-(.02)**2))-.012;
  part(P,SPH(q*.7),bone,0xffffff,[ex,ey,ez],[0,s*.35,0],[ew[0],ew[1],.02]);
  part(P,SPH(q*.6),bone,L.eyeC,[ex,ey-.004,ez+.012],[0,s*.35,0],[ew[0]*.72,ew[1]*.78,.016]);
  part(P,SPH(q*.5),bone,0x0a0a0a,[ex,ey-.004,ez+.02],[0,s*.35,0],[ew[0]*.42,ew[1]*.46,.012]);
  part(P,SPH(q*.4),bone,0xffffff,[ex+s*.01-.006,ey+ew[1]*.35,ez+.028],[0,0,0],[.009,.009,.006])}
 // sourcils
 const bt={fins:.006,normaux:.01,epais:.016,arques:.01}[L.brows]||.01;
 for(const [s,bone] of [[1,B.browL],[-1,B.browR]])part(P,CAP(bt,.05,q*.6),bone,darker(hair),[s*HR*.36,hy+.085,HR*.9],[0,s*.3,Math.PI/2+(L.brows==='arques'?s*.25:0)],[1,1,1]);
 // bouches (une seule visible à la fois)
 const my=hy-.1,mz=Math.sqrt(HR*HR-(my-hy)**2)*(L.beard==='courte'||L.beard==='fournie'?1.07:1)-.004;
 part(P,TOR(.04,.009,q*.7,Math.PI),B.mSmile,0x5a1e1e,[0,my+.03,mz],[0,0,Math.PI],[L.mouth==='grand'?1.3:L.mouth==='timide'?.7:1,.85,1]);
 part(P,SPH(q*.6),B.mOpen,0x5a1e1e,[0,my,mz],[0,0,0],[.035,.03,.02]);part(P,SPH(q*.4),B.mOpen,0xff8a8a,[0,my-.012,mz+.008],[0,0,0],[.022,.01,.012]);
 part(P,CAP(.008,.04,q*.5),B.mFlat,0x5a1e1e,[0,my+.01,mz],[0,0,Math.PI/2],[1,1,1]);
 part(P,TOR(.032,.008,q*.7,Math.PI),B.mSad,0x5a1e1e,[0,my-.005,mz],[0,0,0],[1,.8,1]);
 if(L.blush)for(const s of [-1,1])part(P,SPH(q*.5),B.head,0xff9a9a,[s*HR*.55,hy-.06,HR*.8],[0,s*.6,0],[.04,.022,.01]);
 if(L.freckles)for(const s of [-1,1])for(let i=0;i<3;i++)part(P,SPH(.3),B.head,0xa0603a,[s*(HR*.45+i*.018),hy-.04+(i%2)*.012,HR*.89],[0,0,0],[.005,.005,.004]);
 // barbe
 if(L.beard==='moustache')part(P,CAP(.012,.06,q*.6),B.head,hair,[0,my+.04,mz+.01],[0,0,Math.PI/2],[1,1,1]);
 else if(L.beard!=='non'){const f=L.beard==='fournie';part(P,SHELL(q,Math.PI*(f?.64:.7),Math.PI*(f?.26:.2),Math.PI*.18,Math.PI*.64),B.head,_c.set(hair).lerp(new THREE.Color(L.skin),f?0:.35).getHex(),[0,hy,0],[0,0,0],[HR*1.04,HR*1.02,HR*1.05])}
 // --- cheveux ---
 hairParts(P,L,hy,HR,q);
 // --- corps ---
 const ty=J.hip+.05,th=J.neck-ty;
 const sleeves={tshirt:'court',debardeur:'non',sweat:'long',pull:'long',chemise:'long',veste:'long',robe:'court',salopette:'court',holo:'long'}[L.top]||'court';
 const torsoC=L.top==='salopette'?top2:top;
 part(P,CAP(bw,th-bw*1.2,q),B.spine,torsoC,[0,ty+th/2,0],[0,0,0],[sx,1,.78]);
 part(P,CYL(.05,.06,.2,q),B.spine,skin,[0,J.neck+.06,0]); // cou
 if(L.top==='sweat'){part(P,TOR(.12,.045,q),B.spine,top,[0,J.neck-.02,-.05],[Math.PI/2-.4,0,0],[1.1,1,1]);part(P,BOX(.18,.08,.02),B.spine,darker(top),[0,ty+th*.3,bw*.78+.005])}
 if(L.top==='chemise'){for(const s of [-1,1])part(P,BOX(.07,.04,.02),B.spine,lighter(top),[s*.045,J.neck-.03,bw*.72],[0,0,s*.5]);for(let i=0;i<4;i++)part(P,SPH(.35),B.spine,0xf0f0f0,[0,ty+th*.2+i*.065,bw*.78+.004],[0,0,0],[.008,.008,.005])}
 if(L.top==='veste'||L.top==='holo'){part(P,BOX(.08,th*.8,.02),B.spine,L.top==='holo'?0xc8f6ff:top2,[0,ty+th*.48,bw*.78]);for(const s of [-1,1])part(P,BOX(.03,th*.75,.025),B.spine,darker(top),[s*.05,ty+th*.48,bw*.78+.004])}
 if(L.top==='pull')part(P,TOR(.065,.025,q),B.spine,darker(top),[0,J.neck-.005,0],[Math.PI/2,0,0]);
 if(L.top==='salopette'){part(P,BOX(.2,th*.5,.03),B.spine,top,[0,ty+th*.3,bw*.76]);for(const s of [-1,1])part(P,BOX(.03,th*.5,.03),B.spine,top,[s*.08,ty+th*.72,bw*.74])}
 // bassin / bas
 part(P,CAP(bw*.82*hipW,.04,q),B.hips,L.bottom==='jupe'||L.top==='robe'?(L.top==='robe'?top:bot):bot,[0,J.hip+.02,0],[0,0,Math.PI/2],[1,.8*sx,.82]);
 if(L.top==='robe')part(P,CYL(.14,.26,.28,q),B.hips,top,[0,J.hip-.08,0]);
 else if(L.bottom==='jupe')part(P,CYL(.15,.24,.2,q),B.hips,bot,[0,J.hip-.05,0]);
 // jambes
 const legLen=J.hip-.06,showSkinLeg=L.top==='robe'||L.bottom==='jupe'||L.bottom==='short';
 for(const [s,bone] of [[1,B.legL],[-1,B.legR]]){const lx=s*.085*hipW;
  if(showSkinLeg){part(P,CAP(.06,legLen*.55,q),bone,skin,[lx,J.hip-legLen*.55,0]);if(L.bottom==='short'&&L.top!=='robe')part(P,CAP(.072,legLen*.25,q),bone,bot,[lx,J.hip-legLen*.2,0])}
  else part(P,CAP(.074,legLen-.1,q),bone,L.bottom==='jogging'?bot:bot,[lx,J.hip-legLen/2,0]);
  if(L.bottom==='jogging'&&!showSkinLeg)part(P,CYL(.065,.065,.03,q),bone,0xffffff,[lx,.12,0]);
  const shoeC=L.shoeC;
  if(L.shoes==='bottes'){part(P,CAP(.072,.1,q),bone,shoeC,[lx,.12,0]);part(P,CAP(.07,.08,q),bone,shoeC,[lx,.045,.04],[Math.PI/2,0,0],[1,1,.8])}
  else{part(P,CAP(.068,.1,q),bone,shoeC,[lx,.045,.035],[Math.PI/2,0,0],[1,1,.75]);if(L.shoes==='baskets')part(P,BOX(.13,.025,.2),bone,0xf6f6f6,[lx,.012,.035])}}
 // bras
 const armLen=.34;
 for(const [s,bone,fb] of [[1,B.armL,B.foreL],[-1,B.armR,B.foreR]]){const ax=s*(bw*sx+.055);
  const up=sleeves==='non'?skin:top,low=sleeves==='long'?top:skin;
  part(P,CAP(.052,armLen*.4,q),bone,up,[ax,J.shoulder-armLen*.25,0]);
  part(P,CAP(.047,armLen*.38,q),fb,low,[ax,J.shoulder-armLen*.68,0]);
  if(sleeves==='long')part(P,CYL(.052,.052,.03,q),fb,darker(top),[ax,J.shoulder-armLen*.86,0]);
  part(P,SPH(q*.7),fb,skin,[ax,J.shoulder-armLen-.02,0],[0,0,0],[.058,.062,.055])}
 // accessoires
 accParts(P,L,hy,HR,q,bw,sx,ty,th);
 RM=null;const g=mergeGeometries(P,false);g.computeBoundingSphere();g.boundingSphere.radius+=.6;return g}

function hairParts(P,L,hy,HR,q){const h=L.hairC,s=L.hairStyle,R=HR*1.07;
 const cap=(tl=.5,pl=TAU,ps=0)=>part(P,SHELL(q,0,Math.PI*tl,ps,pl),B.head,h,[0,hy+.005,-.005],[0,0,0],[R,R*1.02,R*1.04]);
 if(s==='rase'){part(P,SHELL(q,0,Math.PI*.42),B.head,_c.set(h).lerp(new THREE.Color(L.skin),.45).getHex(),[0,hy,0],[0,0,0],[HR*1.012,HR*1.0,HR*1.012]);return}
 if(s==='afro'){part(P,SPH(q),B.head,h,[0,hy+.06,-.04],[0,0,0],[HR*1.45,HR*1.3,HR*1.35]);return}
 cap(s==='crete'?.18:.48);
 // arrière du crâne
 part(P,SHELL(q,Math.PI*.3,Math.PI*.42,Math.PI*1.05,Math.PI*.9),B.head,h,[0,hy,0],[0,0,0],[R,R,R]);
 if(s==='frange'||s==='bob'||s==='milong'||s==='long')part(P,SHELL(q,Math.PI*.16,Math.PI*.2,Math.PI*.2,Math.PI*.6),B.head,h,[0,hy+.01,0],[0,0,0],[R*1.01,R,R*1.04]);
 if(s==='court'||s==='meches'){for(let i=0;i<(s==='meches'?6:3);i++){const a=-.5+i*(1/(s==='meches'?5:2));part(P,new THREE.ConeGeometry(.05,.14,Math.round(8*q)),B.head,h,[a*.18,hy+HR*.95,HR*.55-Math.abs(a)*.05],[1.1,0,a*.8])}}
 if(s==='crete')for(let i=0;i<5;i++)part(P,new THREE.ConeGeometry(.045,.16,Math.round(8*q)),B.head,h,[0,hy+HR*1.0-Math.abs(i-2)*.03,HR*.5-i*.12],[(i-2)*-.3,0,0]);
 if(s==='boucles')for(let i=0;i<14;i++){const a=i/14*TAU;part(P,SPH(q*.6),B.head,h,[Math.cos(a)*HR*.82,hy+HR*.55+Math.sin(a*3)*.02,Math.sin(a)*HR*.82-.03],[0,0,0],[.08,.08,.08])}
 if(s==='bob')part(P,CYL(R*1.02,R*1.12,HR*.75,q,true,Math.PI*.3,Math.PI*1.4),B.head,h,[0,hy-.06,-.02],[0,0,0],[1,1,1]);
 if(s==='milong')part(P,CYL(R*1.0,R*1.1,HR*1.0,q,true,Math.PI*.32,Math.PI*1.36),B.head,h,[0,hy-.12,-.04],[0,0,0],[1,1,.95]);
 if(s==='long'){part(P,CYL(R*1.0,R*1.08,HR*1.5,q,true,Math.PI*.32,Math.PI*1.36),B.head,h,[0,hy-.2,-.04],[0,0,0],[1,1,.92]);part(P,BOX(HR*1.7,HR*1.6,.06),B.head,h,[0,hy-.28,-HR*.85])}
 if(s==='queue'){part(P,SPH(q*.6),B.head,h,[0,hy+.05,-HR*1.0],[0,0,0],[.06,.06,.06]);part(P,CAP(.06,.22,q),B.head,h,[0,hy-.12,-HR*1.12],[.25,0,0])}
 if(s==='couettes')for(const sd of [-1,1]){part(P,SPH(q*.6),B.head,h,[sd*HR*.95,hy+.02,-.04],[0,0,0],[.05,.05,.05]);part(P,CAP(.055,.16,q),B.head,h,[sd*HR*1.08,hy-.12,-.03],[0,0,sd*.25])}
 if(s==='chignon')part(P,SPH(q),B.head,h,[0,hy+HR*.95,-HR*.35],[0,0,0],[.11,.1,.1]);
}
function accParts(P,L,hy,HR,q,bw,sx,ty,th){const A=new Set(L.acc);
 if(A.has('lunettes')||A.has('soleil')){const dark=A.has('soleil');for(const s of [-1,1]){part(P,TOR(.048,.008,q*.6),B.head,0x1d1d22,[s*HR*.36,hy+.02,HR*1.0],[0,s*.3,0]);if(dark)part(P,SPH(q*.5),B.head,0x111118,[s*HR*.36,hy+.02,HR*.99],[0,s*.3,0],[.045,.045,.01])}
  part(P,BOX(.06,.01,.01),B.head,0x1d1d22,[0,hy+.03,HR*1.02])}
 if(A.has('casque')){part(P,TOR(HR*1.08,.02,q,Math.PI),B.head,0x1d1d22,[0,hy+.02,0],[0,0,0]);for(const s of [-1,1])part(P,CYL(.07,.07,.05,q),B.head,L.top2C,[s*HR*1.05,hy,0],[0,0,Math.PI/2])}
 if(A.has('bonnet')){part(P,SHELL(q,0,Math.PI*.5),B.head,L.top2C,[0,hy+.02,0],[0,0,0],[HR*1.14,HR*1.2,HR*1.14]);part(P,CYL(HR*1.15,HR*1.15,.06,q),B.head,_c.set(L.top2C).multiplyScalar(.8).getHex(),[0,hy+.03,0]);part(P,SPH(q*.6),B.head,0xffffff,[0,hy+HR*1.22,0],[0,0,0],[.06,.06,.06])}
 if(A.has('casquette')){part(P,SHELL(q,0,Math.PI*.5),B.head,L.top2C,[0,hy+.02,0],[0,0,0],[HR*1.12,HR*1.1,HR*1.12]);part(P,CYL(.16,.16,.015,q),B.head,L.top2C,[0,hy+.06,HR*.95],[0,0,0],[1,1,.8])}
 if(A.has('couronne')){part(P,CYL(HR*.7,HR*.62,.1,q,true),B.head,0xf5c842,[0,hy+HR*.98,0]);for(let i=0;i<6;i++){const a=i/6*TAU;part(P,new THREE.ConeGeometry(.03,.08,6),B.head,0xf5c842,[Math.cos(a)*HR*.68,hy+HR*1.1,Math.sin(a)*HR*.68]);part(P,SPH(.3),B.head,[0xff3060,0x30a0ff,0x40ff90][i%3],[Math.cos(a)*HR*.69,hy+HR*1.0,Math.sin(a)*HR*.69],[0,0,0],[.02,.02,.02])}}
 if(A.has('chaine'))part(P,TOR(.09,.01,q*.7),B.spine,0xf5c842,[0,J.neck-.06,.06],[Math.PI/2-.5,0,0]);
 if(A.has('echarpe')){part(P,TOR(.085,.035,q),B.spine,L.top2C,[0,J.neck-.01,0],[Math.PI/2,0,0]);part(P,BOX(.07,.16,.03),B.spine,L.top2C,[.05,J.neck-.12,bw*.8],[0,0,.1])}
 if(A.has('sac'))part(P,CAP(.1,.12,q),B.spine,L.top2C,[0,ty+th*.5,-bw*.8-.06],[0,0,0],[1.1,1,.6]);
}

/* ===== Personnage ===== */
export class Person{
 constructor(look,opts={}){
  this.look=look;this.q=opts.q??1;this.group=new THREE.Group();this.trait=TRAITS[look.trait]||TRAITS.joyeux;
  this.t=Math.random()*10;this.blinkT=2+Math.random()*3;this.speed=0;this.emote=null;this.emoteT=0;this.mood=this.trait.mood;this.sit=0;this.talk=0;
  this.build();
 }
 build(){
  if(this.mesh){this.group.remove(this.mesh);this.mesh.geometry.dispose()}
  const geo=buildGeometry(this.look,this.q);
  const bones=[];for(let i=0;i<NB;i++)bones.push(new THREE.Bone());
  const par={hips:'root',spine:'hips',head:'spine',armL:'spine',armR:'spine',legL:'hips',legR:'hips',eyeL:'head',eyeR:'head',mSmile:'head',mOpen:'head',mFlat:'head',mSad:'head',browL:'head',browR:'head',foreL:'armL',foreR:'armR'};
  const L=this.look,HR=J.HR*L.head,hy=J.head+(L.head-1)*.12,bw=lerp(.15,.2,L.build),sx=L.sil==='m'?1.08:L.sil==='f'?.94:1;
  const pos={root:[0,0,0],hips:[0,J.hip,0],spine:[0,J.hip+.06,0],head:[0,J.neck,0],armL:[bw*sx+.055,J.shoulder,0],armR:[-(bw*sx+.055),J.shoulder,0],foreL:[bw*sx+.055,J.shoulder-.17,0],foreR:[-(bw*sx+.055),J.shoulder-.17,0],
   legL:[.085,J.hip,0],legR:[-.085,J.hip,0],eyeL:[HR*.36,hy+.02,HR*.9],eyeR:[-HR*.36,hy+.02,HR*.9],mSmile:[0,hy-.08,HR*.9],mOpen:[0,hy-.1,HR*.9],mFlat:[0,hy-.09,HR*.9],mSad:[0,hy-.1,HR*.9],browL:[HR*.36,hy+.085,HR*.9],browR:[-HR*.36,hy+.085,HR*.9]};
  const M=makeRemap(bw,sx,L.sil==='f'?1.08:1);for(const k of Object.keys(pos))pos[k]=M[B[k]](pos[k]);this.eye=pos.eyeL[1];
  for(const [k,i] of Object.entries(B)){const p=pos[k],pp=par[k]?pos[par[k]]:[0,0,0];bones[i].position.set(p[0]-pp[0],p[1]-pp[1],p[2]-pp[2]);if(par[k])bones[B[par[k]]].add(bones[i])}
  const sk=new THREE.Skeleton(bones);const m=new THREE.SkinnedMesh(geo,personMat);m.add(bones[0]);m.updateMatrixWorld(true);m.bind(sk);m.castShadow=true;m.frustumCulled=true;
  this.mesh=m;this.bones=bones;this.group.add(m);this.group.scale.setScalar(this.look.height*PS);
  this.extras();
 }
 extras(){/* auréole et ailes lumineuses */
  if(this.fx){this.fx.forEach(o=>o.parent.remove(o))}this.fx=[];const A=new Set(this.look.acc);
  if(A.has('aureole')){const o=new THREE.Mesh(new THREE.TorusGeometry(.16,.018,6,24),new THREE.MeshBasicMaterial({color:0xfff2a8,toneMapped:false}));o.rotation.x=Math.PI/2;o.scale.setScalar(.6);o.position.set(0,(J.head+.36-J.neck)*R.head,0);this.bones[B.head].add(o);this.fx.push(o)}
  if(A.has('ailes')){for(const s of [-1,1]){const g=new THREE.SphereGeometry(1,12,8);const o=new THREE.Mesh(g,new THREE.MeshBasicMaterial({color:0xc4a2ff,transparent:true,opacity:.75,toneMapped:false}));o.scale.set(.3,.48,.03);o.position.set(s*.22,.35,-.2);o.rotation.set(0,s*.5,s*.4);this.bones[B.spine].add(o);this.fx.push(o)}}
 }
 setLook(l){this.look=l;this.trait=TRAITS[l.trait]||TRAITS.joyeux;this.mood=this.trait.mood;this.build()}
 /* humeur -> bouche, sourcils, yeux */
 face(dt){const b=this.bones,mood=this.emote==='rire'||this.emote==='victoire'?'rire':this.mood,talk=this.talk>0;
  const vis=k=>{for(const i of [B.mSmile,B.mOpen,B.mFlat,B.mSad])b[i].scale.setScalar(i===k?1:.0001)};
  let mo={joie:B.mSmile,timide:B.mSmile,neutre:this.look.mouth==='neutre'?B.mFlat:B.mSmile,boude:B.mSad,reve:B.mSmile,rire:B.mOpen}[mood]||B.mSmile;
  if(talk&&Math.sin(this.t*18)>0)mo=B.mOpen;if(this.look.mouth==='neutre'&&mood!=='rire'&&!talk&&mood!=='joie')mo=B.mFlat;vis(mo);
  const bAng={boude:.35,timide:-.25,reve:-.15,rire:-.1}[mood]||0;b[B.browL].rotation.z=bAng;b[B.browR].rotation.z=-bAng;
  this.blinkT-=dt;let ey=1;if(this.blinkT<0){ey=.1;if(this.blinkT<-.12)this.blinkT=2+Math.random()*4}
  if(this.look.eyes==='endormis')ey*=.75;if(mood==='rire')ey*=.35;b[B.eyeL].scale.y=b[B.eyeR].scale.y=ey}
 /* état : speed (m/s), sit (0/1), emote */
 update(dt,o={}){this.t+=dt;const b=this.bones,tr=this.trait,sp=this.speed,run=sp>4,ph=this.t*(run?11:7.5)*Math.max(.6,Math.min(sp,6)/3.2);
  for(const x of b)if(x!==b[B.root]){x.rotation.set(0,0,0)}
  const k=Math.min(1,sp/1.2);let bob=0;
  if(this.sit>.5){b[B.legL].rotation.x=b[B.legR].rotation.x=-1.45;b[B.hips].position.y=R.hipSit;b[B.armL].rotation.x=b[B.armR].rotation.x=-.5;b[B.foreL].rotation.x=b[B.foreR].rotation.x=-.4}
  else{b[B.hips].position.y=R.hip;
   const sw=Math.sin(ph)*(run?.95:.6)*k;b[B.legL].rotation.x=sw;b[B.legR].rotation.x=-sw;b[B.armL].rotation.x=-sw*.8;b[B.armR].rotation.x=sw*.8;
   b[B.foreL].rotation.x=b[B.foreR].rotation.x=-(run?.9:.25)*k;b[B.armL].rotation.z=.08;b[B.armR].rotation.z=-.08;
   bob=Math.abs(Math.cos(ph))*.045*k*tr.bounce;b[B.spine].rotation.x=(run?.18:.04)*k;
   b[B.head].rotation.x=this.mood==='timide'?.18:this.mood==='reve'?-.2:0;
   if(sp<.1){const br=Math.sin(this.t*2)*.015;b[B.spine].rotation.x=br;b[B.head].rotation.y=Math.sin(this.t*.6)*.3;
    if(this.mood==='boude'){b[B.armL].rotation.set(-1.2,0,-.9);b[B.armR].rotation.set(-1.2,0,.9);b[B.foreL].rotation.x=b[B.foreR].rotation.x=-.6}}}
  b[B.hips].position.y+=bob;
  // gestes
  if(this.emote){this.emoteT-=dt;const e=this.emote,t=this.t;
   if(e==='salut'){b[B.armR].rotation.set(0,0,-2.6);b[B.foreR].rotation.z=Math.sin(t*12)*.5}
   else if(e==='danse'){b[B.hips].position.y+=Math.abs(Math.sin(t*6))*.05;b[B.spine].rotation.z=Math.sin(t*6)*.2;b[B.armL].rotation.set(0,0,1.8+Math.sin(t*6)*.5);b[B.armR].rotation.set(0,0,-1.8+Math.sin(t*6)*.5);b[B.head].rotation.z=Math.sin(t*6)*.2}
   else if(e==='saut'||e==='victoire'){const j=Math.abs(Math.sin(t*7));b[B.hips].position.y+=j*.25;b[B.armL].rotation.z=2.6;b[B.armR].rotation.z=-2.6}
   else if(e==='rire'){b[B.spine].rotation.x=-.15+Math.sin(t*20)*.04;b[B.head].rotation.x=-.2}
   else if(e==='reflechit'){b[B.armR].rotation.set(-1.6,0,.2);b[B.foreR].rotation.x=-1.6;b[B.head].rotation.z=.15}
   else if(e==='etire'){b[B.armL].rotation.z=2.9;b[B.armR].rotation.z=-2.9;b[B.spine].rotation.x=-.1}
   else if(e==='ciel'){b[B.head].rotation.x=-.6;b[B.spine].rotation.x=-.1}
   else if(e==='gene'){b[B.head].rotation.x=.3;b[B.armL].rotation.set(-.4,0,-.4);b[B.armR].rotation.set(-.4,0,.4)}
   else if(e==='bras'){b[B.armL].rotation.set(-1.2,0,-.9);b[B.armR].rotation.set(-1.2,0,.9);b[B.foreL].rotation.x=b[B.foreR].rotation.x=-.6}
   else if(e==='soupir'){b[B.spine].rotation.x=.2;b[B.head].rotation.x=.25}
   else if(e==='parle'){b[B.armR].rotation.set(-.8,0,-.3+Math.sin(t*5)*.3);b[B.foreR].rotation.x=-.8}
   if(this.emoteT<=0)this.emote=null}
  if(this.talk>0)this.talk-=dt;
  this.face(dt);
 }
 eyeY(){return (this.eye||1.63)*this.group.scale.y}
 play(e,d=2.5){this.emote=e;this.emoteT=d;if(e==='parle'||e==='rire')this.talk=d}
}

/* ===== Étiquette (photo de profil + nom) et bulle ===== */
export function labelSprite(name,color,img,prem){
 const c=canvas(512,128),x=c.getContext('2d');const tex=new THREE.CanvasTexture(c);tex.colorSpace=THREE.SRGBColorSpace;
 const draw=(im)=>{x.clearRect(0,0,512,128);x.font='700 44px system-ui,sans-serif';const w=Math.min(380,x.measureText(name).width)+120;const x0=256-w/2;
  x.fillStyle='rgba(16,12,24,.72)';x.beginPath();x.roundRect(x0,14,w,100,50);x.fill();if(prem){x.strokeStyle='#e8b931';x.lineWidth=4;x.stroke()}
  x.save();x.beginPath();x.arc(x0+50,64,40,0,TAU);x.clip();if(im){x.drawImage(im,x0+10,24,80,80)}else{x.fillStyle=color;x.fillRect(x0+10,24,80,80);x.fillStyle='#fff';x.font='700 38px system-ui';x.textAlign='center';x.textBaseline='middle';x.fillText(String(name).slice(0,1).toUpperCase(),x0+50,66)}x.restore();
  x.fillStyle='#fff';x.textAlign='left';x.textBaseline='middle';x.font='700 44px system-ui,sans-serif';x.fillText(name,x0+102,66,w-118);tex.needsUpdate=true};
 draw(null);if(img){const im=new Image();im.crossOrigin='anonymous';im.onload=()=>draw(im);im.src=img}
 const s=new THREE.Sprite(new THREE.SpriteMaterial({map:tex,depthWrite:false,transparent:true,sizeAttenuation:true}));s.scale.set(2.2,.55,1);s.renderOrder=5;return s}
export function bubbleSprite(){const c=canvas(512,160),tex=new THREE.CanvasTexture(c);tex.colorSpace=THREE.SRGBColorSpace;const s=new THREE.Sprite(new THREE.SpriteMaterial({map:tex,depthWrite:false,transparent:true}));s.scale.set(2.4,.75,1);s.visible=false;s.renderOrder=6;
 s.userData.say=(txt)=>{const x=c.getContext('2d');x.clearRect(0,0,512,160);x.font='600 36px system-ui,sans-serif';const w=Math.min(480,x.measureText(txt).width+60);
  x.fillStyle='#fff';x.beginPath();x.roundRect(256-w/2,10,w,100,30);x.fill();x.beginPath();x.moveTo(236,108);x.lineTo(256,140);x.lineTo(276,108);x.fill();x.fillStyle='#1a1424';x.textAlign='center';x.textBaseline='middle';x.fillText(txt,256,62,w-30);tex.needsUpdate=true;s.visible=true};return s}
