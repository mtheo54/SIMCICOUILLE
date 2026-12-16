'use strict';
/* =====================================================================
   people.js — personnages : morphologie, visage, coiffures, tenues,
   accessoires, squelette animé (marche, assis, applaudir, allongé),
   apparence par défaut et validation d'une apparence (look).
   ===================================================================== */

const LOOK_KEYS=['sil','height','build','shoulders','hips','skin','face','nose','eyes','brows','beard','hairStyle','hairC','top','topC','top2C','bottom','botC','shoes','shoeC','acc'];
const ids=a=>a.map(x=>x[0]);
function defaultLook(m,seed){
 const r=rng(hash((m.id||'x')+(seed||'look'))),th=THEME_LOOK[TH[m.theme]?m.theme:'metropole']||THEME_LOOK.metropole,sil=pick(r,['f','m','f','m','n']);
 const hairStyle=sil==='f'?pick(r,['long','bob','queue','chignon','boucles','afro','court']):sil==='m'?pick(r,['court','rase','boucles','crete','afro','court']):pick(r,['court','bob','boucles','queue','crete']);
 const top=pick(r,th.tops.filter(t=>t!=='holo'||m.onirique));
 return{sil,height:.95+r()*.09,build:r()*.55,shoulders:sil==='m'?.55+r()*.4:sil==='f'?r()*.4:.3+r()*.4,hips:sil==='f'?.55+r()*.4:sil==='m'?r()*.35:.3+r()*.4,
  skin:pick(r,LOOK.skin),face:r(),nose:r(),eyes:pick(r,LOOK.eyes),brows:pick(r,['fins','normaux','epais']),beard:sil==='m'&&r()<.45?pick(r,['moustache','courte','fournie']):'non',
  hairStyle,hairC:r()<.6?pick(r,th.hairC):pick(r,LOOK.hairC.slice(0,7)),
  top,topC:pick(r,th.cols),top2C:pick(r,LOOK.cloth),bottom:sil==='f'&&top!=='robe'&&r()<.3?pick(r,['jupe','short']):pick(r,['jean','jean','jogging','short']),botC:pick(r,[0x2f4a7a,0x1d1d22,0x3a3f4a,0x6b7a8c,0xc9b48a]),
  shoes:pick(r,['baskets','baskets','bottes','ville']),shoeC:pick(r,[0xf4f4f2,0x1d1d22,0x8a5a3b,0xe0218a,0x3a6fb0]),acc:th.acc.filter(a=>!PREM_ITEMS.has(a)||m.onirique).filter(()=>r()<.7)}}
function sanitizeLook(l,base){
 const o={...base};if(!l||typeof l!=='object')return o;
 const num=(k,a,b)=>{if(Number.isFinite(+l[k]))o[k]=clamp(+l[k],a,b)};
 const col=k=>{if(Number.isFinite(+l[k])&&+l[k]>=0&&+l[k]<=0xffffff)o[k]=+l[k]};
 const one=(k,list)=>{if(list.includes(l[k]))o[k]=l[k]};
 num('height',.85,1.12);num('build',0,1);num('shoulders',0,1);num('hips',0,1);num('face',0,1);num('nose',0,1);
 ['skin','eyes','hairC','topC','top2C','botC','shoeC'].forEach(col);
 one('sil',ids(LOOK.sil));one('brows',ids(LOOK.brows));one('beard',ids(LOOK.beard));one('hairStyle',ids(LOOK.hair));one('top',ids(LOOK.top));one('bottom',ids(LOOK.bottom));one('shoes',ids(LOOK.shoes));
 if(Array.isArray(l.acc))o.acc=l.acc.filter(a=>ids(LOOK.acc).includes(a)).slice(0,6);
 return o}
function lookOf(m){const base=defaultLook(m);let L=sanitizeLook(m.look,base);if(state.looks[m.id])L=sanitizeLook(state.looks[m.id],L);
 if(!isPrem(m)){if(L.top==='holo')L.top='veste';L.acc=L.acc.filter(a=>!PREM_ITEMS.has(a));if(LOOK.eyesPrem.includes(L.eyes))L.eyes=LOOK.eyes[0]}
 return L}

/* ----- Géométries du visage et des cheveux ----- */
function headDeform(g,f,r){const p=g.attributes.position;
 for(let i=0;i<p.count;i++){let x=p.getX(i),y=p.getY(i),z=p.getZ(i);if(y<0){const t=-y/r;x*=1-t*t*(.18+f*.2);z*=1+(z>0?t*.06:0);y*=1+f*.08*t}p.setXYZ(i,x*.92,y*1.1,z*.98)}g.computeVertexNormals();return g}
/* Niveau de détail des persos : 1 = complet (joueur, créateur), plus bas pour la foule et sur mobile */
let HQ=1;
function headGeo(face){const f=Math.round(face*10)/10,ws=Math.round(32*HQ),hs=Math.round(24*HQ);return G('head'+f+':'+ws,()=>headDeform(new THREE.SphereGeometry(.115,ws,hs),f,.115))}
/* Barbe : coque qui épouse la mâchoire (même déformation que la tête) */
function beardGeo(face,full){const f=Math.round(face*10)/10,r=full?.1225:.119;return G('beard'+f+full,()=>headDeform(new THREE.SphereGeometry(r,28,10,FRONT-1.5,3,Math.PI*(full?.6:.63),Math.PI*(full?.36:.3)),f,r))}
const shell=(r,phS,phL,thS,thL,ws=24,hs=12)=>G(`sh${r},${phS.toFixed(2)},${phL.toFixed(2)},${thS.toFixed(2)},${thL.toFixed(2)}`,()=>new THREE.SphereGeometry(r,ws,hs,phS,phL,thS,thL));
const FRONT=Math.PI/2;
const backShell=(r,thS,thL)=>shell(r,FRONT+1.05,TAU-2.1,thS,thL);
function bumpy(r,seed){return G('bump'+r+seed,()=>{const g=new THREE.SphereGeometry(r,20,14,0,TAU,0,Math.PI*.62),p=g.attributes.position;for(let i=0;i<p.count;i++){const f=1+(vn(p.getX(i)*40+seed,p.getY(i)*40+p.getZ(i)*30)-.5)*.22;p.setXYZ(i,p.getX(i)*f,p.getY(i)*f,p.getZ(i)*f)}g.computeVertexNormals();return g})}
function wingGeo(){return G('wing',()=>{const s=new THREE.Shape();s.moveTo(0,0);s.bezierCurveTo(.15,.25,.45,.45,.62,.42);s.bezierCurveTo(.55,.25,.5,.1,.42,.02);s.bezierCurveTo(.35,-.1,.2,-.25,.05,-.2);s.lineTo(0,0);
 const g=new THREE.ExtrudeGeometry(s,{depth:.01,bevelEnabled:false});g.computeVertexNormals();return g})}

/* Profil lissé (Catmull-Rom) : silhouettes arrondies au lieu de facettes */
function smoothProf(pts,k=3){if(pts.length<3)return pts;const v=pts.map(p=>new THREE.Vector2(p[0],p[1])),c=new THREE.SplineCurve(v);return c.getPoints((pts.length-1)*k).map(q=>[Math.max(q.x,0),q.y])}
const lsm=(pts,seg=24)=>lathe(smoothProf(pts,HQ<.8?2:3),Math.max(8,Math.round(seg*HQ)));
/* ----- Un personnage complet ----- */
function human(L,o={}){
 const g=new THREE.Group(),fem=L.sil==='f',c=L.build,limb=1+c*.28;
 const sw=lerp(.165,.215,L.shoulders)*(1+c*.12),hw=lerp(.14,.19,L.hips)*(1+c*.16),ww=(fem?.118:.135)*(1+c*.5)+(L.hips-.5)*.01,cw=(fem?.152:.162)*(1+c*.22);
 const skinC=o.grey?0xa9a9ad:L.skin,skin=M(skinC,{roughness:.55});
 const cloth=(cc,extra)=>o.grey?M(0x7a7a80):M(cc,Object.assign({roughness:.85},extra));
 const topM=L.top==='holo'&&!o.grey?M(0xd9d2ff,{metalness:.85,roughness:.15,emissive:0x8b5cf6,emissiveIntensity:.25}):cloth(L.topC);
 const botM=cloth(L.botC,L.bottom==='jean'?{roughness:.95}:{}),shoeM=cloth(L.shoeC,L.shoes==='ville'?{roughness:.3,metalness:.2}:{roughness:.6});
 const hairM=o.grey?M(0x6a6a70):M(L.hairC,{roughness:.6}),dress=L.top==='robe',skirt=L.bottom==='jupe'&&!dress;
 const legUpM=dress||skirt?skin:botM,legLoM=dress||skirt||L.bottom==='short'?skin:botM;
 const hips=new THREE.Group();hips.position.y=.95;g.add(hips);
 mk(lsm([[.0,-.11],[hw*.72,-.09],[hw,-.025],[hw*.98,.05],[ww*1.03,.13]],18),dress?topM:botM,hips).scale.z=.7;
 if(dress)mk(lsm([[.3,-.46],[.27,-.32],[.21,-.12],[hw*1.04,.04]],22),topM,hips).scale.z=.85;
 if(skirt)mk(lsm([[.25,-.33],[.21,-.18],[hw*1.04,.03]],22),botM,hips).scale.z=.85;
 const torso=new THREE.Group();torso.position.y=.04;hips.add(torso);
 const tp=[[ww,.04],[ww,.16],[cw*.96,.3],[cw,.38],[sw*.97,.47],[sw*.88,.535],[sw*.55,.59],[.06,.625],[.02,.63]];
 mk(lsm(tp,28),topM,torso).scale.z=.68;
 if(fem)for(const s of[-1,1])mk(sp(.062,12,10),topM,torso,s*.058,.37,cw*.42).scale.set(1,.9,.85);
 const front=y=>(y<.3?lerp(ww,cw*.96,(y-.16)/.14):cw)*.68;
 if(L.top==='sweat'){const hood=mk(G('hood',()=>new THREE.TorusGeometry(.085,.038,8,18)),topM,torso,0,.6,-.075);hood.rotation.x=1.25;mk(bx(.17,.085,.014),topM,torso,0,.2,front(.2)+.004)}
 if(L.top==='chemise'){for(const s of[-1,1])mk(bx(.06,.028,.05),topM,torso,s*.038,.612,.05).rotation.z=s*.5;for(let i=0;i<4;i++)mk(sp(.007,6,4),M(0xf2f2f2),torso,0,.22+i*.09,front(.22+i*.09)+.002,false)}
 if(L.top==='veste'||L.top==='holo'){mk(bx(.075,.4,.012),cloth(L.top2C),torso,0,.33,front(.33)+.002);for(const s of[-1,1])mk(bx(.035,.22,.012),topM,torso,s*.045,.46,front(.46)+.006).rotation.z=-s*.3}
 if(L.top==='debardeur')for(const s of[-1,1])mk(bx(.04,.1,.06),topM,torso,s*sw*.55,.55,0,false);
 mk(cy(.047,.054,.13,12),skin,torso,0,.66,0);
 // tête
 const head=new THREE.Group();head.position.y=.79;torso.add(head);
 mk(headGeo(L.face),skin,head);
 const eyes=[];
 for(const s of[-1,1]){const e=new THREE.Group();e.position.set(s*.038,.012,.0985);head.add(e);eyes.push(e);
  if(o.dead){for(const a of[-1,1])mk(bx(.032,.006,.006),M(0x111111),e,0,0,.012,false).rotation.z=a*.8;continue}
  mk(sp(.019,12,10),M(0xf8f6f2,{roughness:.3}),e,0,0,0,false).scale.z=.55;
  mk(G('iris',()=>new THREE.CircleGeometry(.0105,18)),M(o.grey?0x555555:L.eyes,{roughness:.3,emissive:LOOK.eyesPrem.includes(L.eyes)?L.eyes:0,emissiveIntensity:LOOK.eyesPrem.includes(L.eyes)?.8:0}),e,0,0,.0112,false);
  mk(G('pupil',()=>new THREE.CircleGeometry(.005,12)),M(0x0a0a0a,{roughness:.2}),e,0,0,.0116,false);
  mk(G('glint',()=>new THREE.CircleGeometry(.0024,8)),M(0xffffff,{emissive:0xffffff,emissiveIntensity:.6}),e,.004,.004,.0119,false);
  const bt={fins:.005,normaux:.0075,epais:.011}[L.brows];const br=mk(bx(.036,bt,.01),M(o.grey?0x555555:new THREE.Color(L.hairC).multiplyScalar(.75).getHex()),head,s*.04,.046,.0985,false);br.rotation.set(-.25,s*.22,-s*.12);
  mk(sp(.024,10,8),skin,head,s*.105,.0,-.005).scale.set(.38,1,.72)}
 const ns=.85+L.nose*.45;mk(sp(.016,10,8),skin,head,0,-.014,.11,false).scale.set(.8*ns,1.1*ns,1.15*ns);
 const lip=M(new THREE.Color(skinC).lerp(new THREE.Color(0xa8444a),.4).getHex(),{roughness:.45});
 const mouth=mk(G('mouth',()=>new THREE.TorusGeometry(.021,.0042,6,14,Math.PI*.62)),lip,head,0,-.04,.1065,false);mouth.rotation.z=-Math.PI/2-Math.PI*.31;
 if(L.beard==='courte'||L.beard==='fournie')mk(beardGeo(L.face,L.beard==='fournie'),hairM,head,0,0,0,false);
 if(L.beard!=='non'){const mu=mk(G('mous',()=>new THREE.TorusGeometry(.024,.0065,6,14,Math.PI*.7)),hairM,head,0,-.031,.104,false);mu.rotation.z=Math.PI*.15;mu.scale.set(1,.8,1)}
 // cheveux
 const H=L.hairStyle,cap=(r=.125,col=hairM)=>{const m=mk(shell(r,0,TAU,0,Math.PI*.5),col,head,0,.012,-.006,false);m.scale.set(.93,1.08,1);m.rotation.x=-.28;return m};
 if(H==='rase')cap(.119,M(new THREE.Color(L.hairC).lerp(new THREE.Color(skinC),.5).getHex(),{roughness:.8}));
 else if(H==='crete'){cap(.119,M(new THREE.Color(L.hairC).lerp(new THREE.Color(skinC),.55).getHex()));mk(sp(.11,18,14),hairM,head,0,.09,-.012).scale.set(.17,.62,1.04)}
 else{cap();if(H!=='afro')mk(backShell(.127,Math.PI*.38,Math.PI*.2),hairM,head,0,.012,-.006,false).scale.set(.93,1.08,1)}
 if(H==='boucles'){const r=rng(hash(L.hairC+'b'));for(let i=0;i<24;i++){const a=r()*TAU,t=r()*1.2;if(Math.sin(a)>.55&&t>.6)continue;mk(sp(.032,8,6),hairM,head,Math.cos(a)*Math.sin(t)*.12,.02+Math.cos(t)*.12,Math.sin(a)*Math.sin(t)*.12-.01,false)}}
 if(H==='bob'){const b=mk(backShell(.138,Math.PI*.36,Math.PI*.36),hairM,head,0,.01,-.004,false);b.scale.set(.95,1.1,1);b.material.side=THREE.DoubleSide}
 if(H==='long'){const b=mk(backShell(.136,Math.PI*.36,Math.PI*.38),hairM,head,0,.01,-.004,false);b.scale.set(.95,1.12,1);mk(sp(.12,14,12),hairM,head,0,-.17,-.07).scale.set(1.15,1.9,.42)}
 if(H==='queue'){mk(sp(.038,10,8),hairM,head,0,.02,-.122);const t=mk(cy(.036,.012,.24,10),hairM,head,0,-.1,-.14);t.rotation.x=.25}
 if(H==='chignon')mk(sp(.055,12,10),hairM,head,0,.1,-.09);
 if(H==='afro'){const a=mk(bumpy(.17,7),hairM,head,0,.03,-.03);a.rotation.x=-.42}
 // bras
 const arms=[],legs=[];
 const armUp=L.top==='debardeur'?skin:topM,armLo=L.top==='tshirt'||L.top==='debardeur'||dress&&false?skin:topM;
 for(const s of[-1,1]){
  const sh=new THREE.Group();sh.position.set(s*sw*.92,.49,0);torso.add(sh);
  mk(lsm([[.041*limb,-.28],[.045*limb,-.24],[.051*limb,-.12],[.055*limb,-.03],[.044,0],[.01,.025]],12),armUp,sh);
  const el=new THREE.Group();el.position.y=-.28;sh.add(el);
  mk(lsm([[.031*limb,-.25],[.035*limb,-.22],[.044*limb,-.08],[.043*limb,0]],12),armLo,el);
  mk(sp(.042,10,8),skin,el,0,-.29,0).scale.set(.85,1.22,.58);mk(sp(.016,6,4),skin,el,s*-.03,-.27,.018,false).scale.set(1,1.6,1);
  sh.rotation.z=s*.07;arms.push({sh,el});
  // jambes
  const hip=new THREE.Group();hip.position.set(s*hw*.55,-.03,0);hips.add(hip);
  mk(lsm([[.06*limb,-.44],[.068*limb,-.38],[.087*limb,-.2],[.094*limb,-.06],[.075*limb,-.005],[.02,0]],14),legUpM,hip);
  const knee=new THREE.Group();knee.position.y=-.44;hip.add(knee);
  mk(lsm([[.044*limb,-.42],[.049*limb,-.36],[.06*limb,-.2],[.063*limb,-.08],[.058*limb,0]],14),legLoM,knee);
  if(L.bottom==='jogging'&&!dress){mk(bx(.012,.42,.02),M(0xf4f4f2),hip,s*.088*limb,-.22,0,false);mk(bx(.012,.4,.02),M(0xf4f4f2),knee,s*.058*limb,-.2,0,false)}
  if(L.shoes==='bottes')mk(cy(.064*limb,.056,.24,12),shoeM,knee,0,-.3,0);
  mk(sp(.058,12,8),shoeM,knee,0,-.43,.045).scale.set(1.05,.72,2.05);
  if(L.shoes==='baskets')mk(bx(.105,.026,.25),M(0xf4f4f2,{roughness:.6}),knee,0,-.468,.045);else mk(bx(.1,.022,.24),M(0x1a1a1a),knee,0,-.468,.045);
  legs.push({hip,knee})}
 // accessoires
 const acc=new Set(L.acc||[]),gold=M(0xf5c542,{metalness:.9,roughness:.2,emissive:0x5a3a00,emissiveIntensity:.3});
 if(acc.has('lunettes')||acc.has('soleil')){const fr=M(acc.has('soleil')?0x111111:0x2a2a30,{metalness:.5,roughness:.3});
  for(const s of[-1,1]){mk(G('glr',()=>new THREE.TorusGeometry(.021,.003,6,18)),fr,head,s*.039,.012,.117,false);if(acc.has('soleil'))mk(G('gll',()=>new THREE.CircleGeometry(.02,16)),M(0x101418,{metalness:.8,roughness:.1}),head,s*.039,.012,.1175,false);mk(bx(.004,.004,.1),fr,head,s*.06,.014,.07,false)}
  mk(bx(.02,.003,.003),fr,head,0,.016,.117,false)}
 if(acc.has('casque')){const hb=mk(G('hband',()=>new THREE.TorusGeometry(.13,.012,6,20,Math.PI)),M(0x1a1a1a),head,0,.03,0,false);hb.rotation.z=0;for(const s of[-1,1])mk(cy(.045,.045,.04,14),M(0x1a1a1a),head,s*.12,.0,0,false).rotation.z=Math.PI/2;
  for(const s of[-1,1])mk(cy(.03,.03,.042,14),E(L.topC===0x1d1d22?0xff3fa4:L.topC,1.4),head,s*.123,0,0,false).rotation.z=Math.PI/2}
 const hat=['couronne','bonnet','casquette'].find(a=>acc.has(a));
 if(hat==='bonnet'){mk(shell(.134,0,TAU,0,Math.PI*.5),cloth(L.top2C),head,0,.03,-.004).rotation.x=-.18;mk(cy(.136,.136,.03,20),cloth(L.top2C),head,0,.02,0).rotation.x=-.18;mk(sp(.035,8,6),M(0xf4f4f2),head,0,.17,-.03)}
 if(hat==='casquette'){mk(shell(.13,0,TAU,0,Math.PI*.5),cloth(L.top2C),head,0,.025,-.004).scale.set(.95,1,1);const b=mk(bx(.17,.012,.12),cloth(L.top2C),head,0,.035,.12);b.rotation.x=.12}
 if(hat==='couronne'){mk(cy(.1,.095,.05,16,1,true),gold,head,0,.15,0,false);for(let i=0;i<6;i++){const a=i/6*TAU;mk(co(.018,.06,6),gold,head,Math.cos(a)*.095,.2,Math.sin(a)*.095,false);mk(sp(.011,6,4),E(pick(rng(i),[0xff3fa4,0x38f2ff,0x8b5cf6]),1.5),head,Math.cos(a)*.1,.155,Math.sin(a)*.1,false)}}
 if(acc.has('aureole')){const h=mk(G('halo',()=>new THREE.TorusGeometry(.11,.012,8,32)),E(0xfff2b0,3),head,0,.24,-.01,false);h.rotation.x=Math.PI/2}
 if(acc.has('chaine')){const ch=mk(G('chain',()=>new THREE.TorusGeometry(.062,.006,6,24)),gold,torso,0,.6,.022,false);ch.rotation.x=1.2;ch.scale.set(1,1.2,1)}
 let wings=null;
 if(acc.has('ailes')){wings=[];const wm=new THREE.MeshStandardMaterial({color:lin(0xc4b5fd),emissive:lin(0x8b5cf6),emissiveIntensity:1.3,transparent:true,opacity:.7,side:THREE.DoubleSide,depthWrite:false});
  for(const s of[-1,1]){const w=new THREE.Group();w.position.set(s*.05,.45,-.12);torso.add(w);const m=mk(wingGeo(),wm,w,0,0,0,false);m.scale.set(s*.9,.9,.9);m.rotation.y=s*-.5;wings.push(w)}}
 for(const s of[hips,torso,head,...arms.flatMap(a=>[a.sh,a.el]),...legs.flatMap(l=>[l.hip,l.knee])])bakeShallow(s);
 g.scale.setScalar(L.height*.94);
 g.userData={hips,torso,head,legs,arms,eyes,wings,phase:Math.random()*6,amp:0,blink:2+Math.random()*3,look:L};
 return g}

/* ----- Animation du squelette ----- */
function pose(a,dt,speed,mode,t=0){
 const u=a.userData,L=u.legs,R=u.arms;
 u.blink-=dt;const bl=u.blink<0?(u.blink<-.12?(u.blink=2+Math.random()*4,1):.1):1;for(const e of u.eyes)e.scale.y=bl;
 if(u.wings){const f=Math.sin(t*2.4+u.phase)*.25;u.wings[0].rotation.y=-.2-f;u.wings[1].rotation.y=.2+f}
 if(mode==='sit'){u.hips.position.y=.5;for(const l of L){l.hip.rotation.x=-1.5;l.knee.rotation.x=1.5}for(const q of R){q.sh.rotation.x=-.45;q.el.rotation.x=-.9}u.torso.rotation.set(0,0,0);u.head.rotation.y=Math.sin(t*.4+u.phase)*.3;return}
 if(mode==='cheer'){u.hips.position.y=.95+Math.abs(Math.sin(t*6))*.03;for(const l of L){l.hip.rotation.x=0;l.knee.rotation.x=.04}
  const c=Math.sin(t*12+u.phase);R[0].sh.rotation.set(-1.2,0,-.35+c*.08);R[1].sh.rotation.set(-1.2,0,.35-c*.08);R[0].el.rotation.x=R[1].el.rotation.x=-1.1;u.torso.rotation.set(0,0,0);return}
 const target=mode==='walk'?clamp(speed/4,0,1.5):0;u.amp+=(target-u.amp)*Math.min(1,dt*8);
 u.phase+=dt*(1.6+speed*2.1);const s=Math.sin(u.phase),c=Math.cos(u.phase),m=u.amp;
 L[0].hip.rotation.x=s*.55*m;L[1].hip.rotation.x=-s*.55*m;
 L[0].knee.rotation.x=Math.max(0,c)*1.05*m+.03;L[1].knee.rotation.x=Math.max(0,-c)*1.05*m+.03;
 R[0].sh.rotation.set(-s*.5*m,0,-.07);R[1].sh.rotation.set(s*.5*m,0,.07);R[0].el.rotation.x=R[1].el.rotation.x=-(.12+.35*m);
 const br=Math.sin(t*1.7+u.phase)*.012*(1-m);
 u.hips.position.y=.95+Math.abs(c)*.045*m;u.torso.rotation.set(.05*m+br,s*.08*m,0);
 u.head.rotation.y=m>.2?0:Math.sin(t*.35+u.phase)*.35;
}

/* ----- Membres et habitants ----- */
function makeAvatar(m){
 HQ=m.id===state.me?1:MOBILE?.5:.7;const a=human(lookOf(m));HQ=1;
 const ring=mk(G('rg',()=>new THREE.RingGeometry(.42,.52,32)),new THREE.MeshBasicMaterial({color:lin(parseInt((isPrem(m)?'#f5d36b':roleOf(m).color).slice(1),16)),transparent:true,opacity:.9,depthWrite:false}),a,0,.04,0,false);ring.rotation.x=-Math.PI/2;
 if(roleOf(m).rank===0&&!lookOf(m).acc.includes('couronne')){const cr=mk(cy(.09,.11,.08,6),M(0xf5b82e,{metalness:.8,roughness:.25,emissive:0x5a3a00,emissiveIntensity:.4}),a.userData.head,0,.2,0,false);cr.userData.crown=true}
 const tag=makeTag(m);tag.position.y=2.25;a.add(tag);
 a.userData.member=m;return a}
function makeCitizen(ch,i){
 const r=rng(hash(ch.name+i)),hue=(hash(ch.name)%360)/360,base=defaultLook({id:ch.name+i,theme:pick(r,Object.keys(THEME_LOOK).filter(k=>k!=='onirique'))});
 base.topC=new THREE.Color().setHSL(hue,.55,.5).getHex();base.acc=base.acc.filter(a=>!PREM_ITEMS.has(a));
 HQ=MOBILE?.4:.5;const a=human(base);HQ=1;a.userData.channel=ch;return a}
