'use strict';
/* =====================================================================
   buildings.js — modèles 3D des constructions (catalogue), arbres,
   Grande Place avec l'Assemblée, prison, et construction d'un quartier.
   Pour ajouter un bâtiment : une entrée dans CAT (core.js) + un cas ici.
   ===================================================================== */

let beat=0; // pulsation de la musique (0..1), mise à jour par la boucle
const folGeo=()=>G('fol',()=>{const g=new THREE.IcosahedronGeometry(1,1),p=g.attributes.position;for(let i=0;i<p.count;i++){const f=1+(vn(p.getX(i)*3+5,p.getY(i)*3+p.getZ(i)*2)-.5)*.4;p.setXYZ(i,p.getX(i)*f,p.getY(i)*f*1.1,p.getZ(i)*f)}g.computeVertexNormals();return g});
function tree(T,r,kind,p,x,z,s=1){
 const g=new THREE.Group();g.position.set(x,0,z);g.rotation.y=r()*6;g.scale.setScalar(s);p.add(g);
 const trunk=M(T.id==='digicore'||T.id==='onirique'?0x1a1424:0x5b4030);
 if(kind==='pine'){mk(cy(.16,.26,2.2,7),trunk,g,0,1.1,0);const c=T.id==='givre'?[0x2f5a46,0xeef4f8]:[0x2c5a36,0x356a3e];
  mk(co(1.7,3.2,9),M(c[0]),g,0,3.2,0);mk(co(1.3,2.6,9),M(c[1]),g,0,4.6,0);mk(co(.85,2,9),M(c[0]),g,0,5.9,0)}
 else if(T.id==='digicore'||T.id==='onirique'){mk(cy(.1,.18,2.4,6),trunk,g,0,1.2,0);const l=mk(G('ico9',()=>new THREE.IcosahedronGeometry(.9,0)),E(pick(r,T.leaf),1.2),g,0,3,0);l.scale.y=1.5}
 else{mk(cy(.14,.24,2.4,7),trunk,g,0,1.2,0);const lc=pick(r,T.leaf);
  for(const[a,b,c,d]of[[0,3.6,0,1.5],[.7,3.1,.3,1.1],[-.6,3.2,-.3,1.15],[.1,4.4,-.2,1.05]])mk(folGeo(),M(lc),g,a,b,c).scale.setScalar(d)}
 return g}

/* ----- Une construction du catalogue : t = type, k = niveau, T = thème, A = animations ----- */
function build(t,k,T,r,A){
 const g=new THREE.Group();
 const roofM=M(T.roof,{roughness:.9}),stone=M(0x8d8a84),dark=M(0x2a2a30,{roughness:.6}),metal=METAL();
 const neon=T.neon[0],mod=T.id==='metropole'||T.id==='digicore'||T.id==='onirique';
 const fk=T.id==='lofi'?'brick':T.id==='foret'?'wood':T.id==='metropole'?'concrete':'plaster';
 const accN=parseInt((T.acc||'#3a6fb0').slice(1),16);
 if(t==='maison'){
  const fl=k>=2?2:1,w=k===3?3.2:3.8,d=3.4,H=2.8*fl,ox=k===3?-.75:0,fm=facade(fk,T,2,fl);
  mk(bx(w+.2,.3,d+.2),stone,g,ox,.15,0);mk(bx(w,H,d),boxF(fm,M(T.wall)),g,ox,H/2+.3,0);
  mk(bx(.9,2.1,.1),M(0x4a3020),g,ox,1.35,d/2+.03);mk(bx(1.4,.1,.7),M(T.trim),g,ox,2.55,d/2+.33);
  if(mod){mk(bx(w+.4,.3,d+.4),roofM,g,ox,H+.45,0);if(T.id!=='metropole'){mk(bx(w+.45,.08,.08),E(neon,3),g,ox,H+.3,(d+.4)/2);mk(bx(.08,.08,d+.45),E(T.neon[1]||neon,3),g,ox+(w+.4)/2,H+.3,0)}else mk(bx(w,.9,.05),GLASS(0x9fb8c8),g,ox,H+1.05,d/2)}
  else{mk(gable(w,d,1.7,.35),roofM,g,ox,H+.3,0);mk(bx(.45,1.6,.45),M(0x7a5a4a),g,ox+w*.25,H+1.4,-d*.22)}
  if(k===3){mk(bx(1.7,2.5,3),M(T.wall),g,1.95,1.4,.1);mk(bx(1.45,2,.08),M(0xd8d4cc,{metalness:.3}),g,1.95,1.15,1.63);mk(bx(1.9,.2,3.2),roofM,g,1.95,2.75,.1)}
  if(k>=2)for(let i=0;i<3;i++)mk(sp(.35,8,6),M(0x3b6b2f),g,ox-w/2+.3+i*.6,.5,d/2+.75);
 }else if(t==='immeuble'){
  const fl=[3,5,7,9][k-1],w=4.4,d=4,H=3*fl,fm=facade(fk,T,3,fl);
  mk(bx(w,H,d),boxF(fm,M(0x6a6a70)),g,0,H/2,0);mk(bx(w+.1,.6,d+.1),M(T.trim),g,0,.3,0);
  for(const z of[d/2,-d/2])mk(bx(w,.8,.12),M(T.trim),g,0,H+.4,z);for(const s of[-1,1])mk(bx(.12,.8,d),M(T.trim),g,s*w/2,H+.4,0);
  mk(bx(1,.8,.8),metal,g,-1,H+.4,-.8);mk(bx(.8,.6,.8),metal,g,.4,H+.3,-1);
  if(T.id==='lofi'){mk(cy(.7,.7,1.4,12),M(0x6b4a3a),g,1.2,H+1.4,.8);for(let f=1;f<fl;f++)mk(bx(w*.8,.12,.7),M(0x4a3a30),g,0,f*3,d/2+.35)}
  if(T.id==='metropole')mk(cy(.05,.05,3,6),metal,g,1.4,H+1.5,1.2);
  if(T.id==='digicore'||T.id==='onirique'){mk(bx(w+.1,.1,.1),E(neon,3),g,0,H,d/2+.05);mk(bx(.1,H,.1),E(T.neon[1],3),g,w/2+.05,H/2,d/2+.05);mk(bx(2.6,.9,.08),signMat('ONIRIQUE','#14081f','#ff5fc0','#ff5fc0'),g,0,H+1.2,0)}
  if(T.id==='givre')mk(bx(w-.2,.2,d-.2),M(0xffffff),g,0,H+.1,0);
  if(T.id==='foret')for(let i=0;i<4;i++)mk(sp(.45,8,6),M(0x3f7d3a),g,-1.5+i,H+.4,1.2);
 }else if(t==='tour'){
  const fl=[10,14,19,25][k-1],H=3.2*fl,w=4.2,h1=k>=3?H*.62:H,fm=facade('glass',T,4,Math.round(h1/3.2));
  mk(bx(w+.4,1,w+.4),stone,g,0,.5,0);mk(bx(w,h1,w),boxF(fm,dark),g,0,h1/2,0);
  let top=h1;if(k>=3){const h2=H-h1,w2=w*.72,fm2=facade('glass',T,3,Math.round(h2/3.2));mk(bx(w+.2,.4,w+.2),metal,g,0,h1+.2,0);mk(bx(w2,h2,w2),boxF(fm2,dark),g,0,h1+h2/2,0);top=H}
  mk(bx(w*.6,1.4,w*.6),metal,g,0,top+.7,0);mk(cy(.07,.1,6,6),metal,g,0,top+4,0);
  const l=K(mk(sp(.18,8,6),E(0xff3030,3),g,0,top+7.1,0,false));A.push(tt=>{l.visible=Math.sin(tt*3)>0});
  if(T.id==='digicore'||T.id==='onirique')for(const[a,b]of[[1,1],[1,-1],[-1,1],[-1,-1]])mk(bx(.12,h1,.12),E(T.neon[(a+b+4)%T.neon.length],3),g,a*w/2,h1/2,b*w/2);
  if(T.id==='givre')mk(bx(w*.62,.25,w*.62),M(0xffffff),g,0,top+1.5,0);
 }else if(t==='studio'){
  const w=4.2,d=3.6,fm=facade(fk,T,3,1);
  mk(bx(w,3.2,d),boxF(fm,dark),g,0,1.6,0);mk(bx(w+.3,.3,d+.3),roofM,g,0,3.35,0);
  mk(bx(2.4,.6,.08),signMat('STUDIO','#111','#fff',T.id==='digicore'?'#ff5fc0':'#ff4a4a'),g,0,2.7,d/2+.06);
  const rec=K(mk(sp(.12,8,6),E(0xff2020,3),g,1.4,2.7,d/2+.08,false));A.push(tt=>{rec.visible=Math.sin(tt*2.5)>-.2});
  mk(cy(.6,.05,.25,14),M(0xdddddd,{metalness:.4}),g,-1.2,3.9,-.6).rotation.x=-.6;
  if(k>=2){mk(bx(2.6,2.4,2.4),boxF(facade(fk,T,2,1),dark),g,.6,4.7,-.4);mk(bx(2.8,.2,2.6),roofM,g,.6,6,-.4)}
  if(k>=3){const ring=K(mk(G('tor1',()=>new THREE.TorusGeometry(1.3,.08,8,40)),E(T.neon[Math.min(1,T.neon.length-1)],3),g,.6,7.2,-.4,false));ring.rotation.x=Math.PI/2;A.push(tt=>{ring.scale.setScalar(1+beat*.5);ring.rotation.z=tt})}
 }else if(t==='cafe'){
  const fm=facade(fk,T,2,k>=3?2:1),H=k>=3?5.6:2.9;
  mk(bx(3.6,H,3),boxF(fm,M(T.wall)),g,0,H/2,-.4);mk(bx(3.8,.25,3.2),roofM,g,0,H+.12,-.4);
  mk(bx(2.6,1.5,.06),NM(0xffc890,1.5),g,0,1.2,1.12);
  const aw=mk(bx(3.8,.08,1.3),M(accN),g,0,2.45,1.6);aw.rotation.x=.32;
  for(const s of[-1,1]){mk(cy(.35,.35,.06,12),M(0xf2f2f2),g,s*1.2,.75,2.3);mk(cy(.04,.04,.75,6),dark,g,s*1.2,.38,2.3);
   if(k>=2){mk(cy(.03,.03,2.2,6),dark,g,s*1.2,1.1,2.3);mk(co(1,.5,10),M(s<0?0xf2e6d0:accN),g,s*1.2,2.25,2.3)}}
 }else if(t==='scene'){
  g.scale.setScalar(1+.12*(k-1));
  mk(bx(4.6,.9,3.2),dark,g,0,.45,0);
  for(const x of[-2.1,2.1])mk(bx(.18,4.4,.18),metal,g,x,3.1,-1.3);mk(bx(4.5,.25,.25),metal,g,0,5.3,-1.3);mk(bx(4.5,.25,.25),metal,g,0,5.3,.8);for(const x of[-2.1,2.1])mk(bx(.18,.18,2.2),metal,g,x,5.3,-.25);
  const scr=new THREE.MeshStandardMaterial({color:0x000000,emissive:lin(T.neon[0]),emissiveIntensity:1.5});mk(bx(3.2,1.9,.1),scr,g,0,2.6,-1.4);
  for(const x of[-2.3,2.3])for(let i=0;i<k+1;i++)mk(bx(.9,.8,.8),M(0x141418),g,x,1.3+i*.85,-.6);
  const cols=(T.neon.length>1?T.neon:[0xff4a4a,0x4aa0ff,0xffd24a]).map(lin);
  const beams=[-1.2,0,1.2].map((x,i)=>{const b=K(mk(co(.9,4.8,16),new THREE.MeshBasicMaterial({color:cols[i%cols.length],transparent:true,opacity:0,depthWrite:false,blending:THREE.AdditiveBlending}),g,x,2.9,.4,false));b.receiveShadow=false;return b});
  A.push(tt=>{scr.emissive.copy(cols[Math.floor(tt*1.5)%cols.length]).multiplyScalar(.4+beat*.8);beams.forEach((b,i)=>{b.material.opacity=(.05+beat*.18)*(.3+env.night);b.rotation.z=Math.sin(tt*1.3+i*2)*.35})});
 }else if(t==='eolienne'){
  const H=[14,18,23][k-1],L=H*.42,white=M(0xf2f3f5,{roughness:.5});
  mk(cy(.22,.42,H,12),white,g,0,H/2,0);mk(bx(.9,.85,2.2),white,g,0,H+.2,-.2);
  const rot=K(new THREE.Group());rot.position.set(0,H+.2,1);g.add(rot);mk(sp(.38,12,8),white,rot,0,0,0);
  for(let i=0;i<3;i++){const b=new THREE.Group();b.rotation.z=i*TAU/3;rot.add(b);mk(bx(.42,L,.08),M(0xf6f7f8,{roughness:.45}),b,.12,L/2+.2,0)}
  const sp0=.8+r()*.6;A.push(tt=>{rot.rotation.z=-tt*sp0});
 }else if(t==='solaire'){
  const n=[3,6,9][k-1],pm=M(0x1b2a4a,{metalness:.6,roughness:.18});
  for(let i=0;i<n;i++){const x=(i%3-1)*1.6,z=(Math.floor(i/3)-1)*1.45;const p=new THREE.Group();p.position.set(x,0,z);g.add(p);
   mk(cy(.04,.04,.8,6),metal,p,0,.4,0);mk(bx(1.45,.05,1),pm,p,0,.85,0).rotation.x=-.45;mk(bx(1.5,.03,1.05),metal,p,0,.83,0).rotation.x=-.45}
 }else if(t==='arbres'){
  const n=[3,5,7][k-1];for(let i=0;i<n;i++){const a=i/n*TAU+r(),d=i?1.2+r()*1.4:0;tree(T,r,T.id==='givre'||(T.id==='foret'&&r()<.4)?'pine':'leaf',g,Math.cos(a)*d,Math.sin(a)*d,.75+r()*.35)}
 }else if(t==='arbre'){tree(T,r,T.id==='givre'?'pine':'leaf',g,0,0,.9+r()*.3)
 }else if(t==='jardin'){
  const hedge=M(0x2f5a2a);for(const[a,b,c,d]of[[0,-2.4,4.6,.6],[0,2.4,4.6,.6],[-2.3,0,.6,4.2],[2.3,0,.6,4.2]])mk(bx(c,.8,d),hedge,g,a,.4,b);
  mk(bx(.9,.06,4.2),M(0xcbbf9e),g,0,.03,0);
  const fc=[0xe84a6a,0xf2c14e,0xffffff,0x9d5cff,0xff8a3d];for(let i=0;i<26*k;i++){const x=(r()-.5)*3.6,z=(r()-.5)*3.6;if(Math.abs(x)<.6)continue;mk(sp(.13,6,4),M(pick(r,fc)),g,x,.25,z,false)}
  if(k>=2){mk(bx(1.4,.1,.45),M(0x7a4e33),g,1.3,.5,-1.6);mk(bx(.1,.5,.4),dark,g,.7,.25,-1.6);mk(bx(.1,.5,.4),dark,g,1.9,.25,-1.6)}
  if(k>=3){for(const[a,b]of[[1,1],[1,-1],[-1,1],[-1,-1]])mk(cy(.07,.07,2.2,6),M(0xffffff),g,a*.8-1.2,1.1,b*.8+.8);mk(co(1.5,.9,6),M(T.roof),g,-1.2,2.6,.8)}
 }else if(t==='bassin'){
  mk(cy(3,3.1,.6,24),stone,g,0,.3,0);const w=K(mk(cy(2.6,2.6,.05,24),waterMat,g,0,.55,0,false));w.renderOrder=2;
  for(let i=0;i<5;i++){const a=r()*TAU,d=r()*2;mk(cy(.3,.3,.03,10),M(0x3f7d3a),g,Math.cos(a)*d,.6,Math.sin(a)*d,false)}
  if(k>=2){const j=K(mk(cy(.12,.2,1.6,8),new THREE.MeshStandardMaterial({color:lin(0xcfeeff),transparent:true,opacity:.55,roughness:.1}),g,0,1.3,0,false));A.push(tt=>{j.scale.y=.85+Math.sin(tt*6)*.15})}
 }else if(t==='fontaine'){
  g.scale.setScalar(k===2?1.2:1);
  mk(cy(2.4,2.6,.7,24),stone,g,0,.35,0);const w=K(mk(cy(2.15,2.15,.05,24),waterMat,g,0,.66,0,false));w.renderOrder=2;
  mk(cy(.25,.35,2,12),stone,g,0,1.4,0);mk(cy(1,.5,.35,20),stone,g,0,2.4,0);
  const jet=K(mk(cy(.05,.35,1.2,10),new THREE.MeshStandardMaterial({color:lin(0xdff4ff),transparent:true,opacity:.5,roughness:.05}),g,0,3.1,0,false));
  A.push(tt=>{jet.scale.set(1,.9+Math.sin(tt*8)*.1,1)});
 }else if(t==='banc'){
  const wood=M(0x8a5a3b,{roughness:.7}),iron=M(0x2a2a30,{metalness:.6,roughness:.4});
  for(let i=0;i<3;i++)mk(bx(1.8,.06,.14),wood,g,0,.48,-.2+i*.17);for(let i=0;i<2;i++)mk(bx(1.8,.14,.05),wood,g,0,.72+i*.2,-.32);
  for(const s of[-1,1]){mk(bx(.06,.48,.5),iron,g,s*.8,.24,-.05);mk(bx(.06,.6,.06),iron,g,s*.8,.75,-.33)}
 }else if(t==='lampe'){
  mk(cy(.07,.11,4,8),M(0x26262c,{metalness:.6}),g,0,2,0);mk(bx(.5,.08,.08),M(0x26262c,{metalness:.6}),g,.2,3.95,0);
  mk(sp(.22,10,8),T.id==='digicore'||T.id==='onirique'?E(pick(r,T.neon),3):NM(parseInt(T.lit.slice(1),16),4),g,.42,3.85,0,false);
 }else if(t==='statue'){
  const bronze=M(0x8a6a3a,{metalness:.85,roughness:.35});mk(bx(1.4,1.3,1.4),stone,g,0,.65,0);mk(bx(1.6,.2,1.6),stone,g,0,1.35,0);
  mk(cy(.28,.36,1.6,10),bronze,g,0,2.25,0);mk(sp(.3,12,10),bronze,g,0,3.3,0);const arm=mk(cy(.09,.08,1.1,8),bronze,g,.35,3.1,0);arm.rotation.z=-.9;mk(sp(.16,8,6),bronze,g,.82,3.5,0);
 }else if(t==='monu'){
  g.scale.setScalar(1+.15*(k-1));
  if(T.id==='digicore'){
   mk(bx(3.6,6.4,2.8),M(0x120a1c,{roughness:.5}),g,0,3.2,0);
   const rings=[];for(const[y,rr]of[[1.9,1.15],[4.5,.72]]){mk(cy(rr,rr,.3,28),M(0x2b1d3d),g,0,y,1.4).rotation.x=Math.PI/2;rings.push(K(mk(G('tr'+rr,()=>new THREE.TorusGeometry(rr+.1,.08,8,36)),E(0xff3fa4,3),g,0,y,1.56,false)))}
   const halo=K(mk(G('tor2',()=>new THREE.TorusGeometry(2.4,.07,8,48)),E(0x38f2ff,3),g,0,8,0,false));halo.rotation.x=Math.PI/2;
   A.push(tt=>{const q=1+beat*.45;rings.forEach(x=>x.scale.setScalar(q));halo.rotation.z=tt*.6;halo.position.y=8+Math.sin(tt*1.4)*.4});
  }else if(T.id==='foret'){
   mk(cy(.8,1.4,7,10),M(0x5b4030),g,0,3.5,0);
   for(const[x,y,z,q]of[[0,8,0,3],[1.9,6.6,.8,2.1],[-1.8,6.8,-.6,2.2],[.3,9.6,-.4,2.1],[-.6,7.4,1.6,1.8]])mk(folGeo(),M(y>8.5?0x5a8f3c:0x3f7d3a),g,x,y,z).scale.setScalar(q);
  }else if(T.id==='metropole'){
   mk(bx(3,2,3),stone,g,0,1,0);mk(cy(.2,1,18,8),M(0x9fb0c4,{metalness:.8,roughness:.2}),g,0,11,0);
   const rs=[0,1,2].map(i=>{const q=K(mk(G('trm'+i,()=>new THREE.TorusGeometry(1.4-i*.3,.07,8,32)),E(0xffa060,2.5),g,0,6+i*4,0,false));q.rotation.x=Math.PI/2;return q});
   A.push(tt=>rs.forEach((q,i)=>{q.position.y=6+i*4+Math.sin(tt+i)*.5}));
  }else if(T.id==='lofi'){
   for(const[a,b]of[[1,1],[1,-1],[-1,1],[-1,-1]])mk(cy(.12,.16,5.5,6),M(0x4a3428),g,a*1.3,2.75,b*1.3);
   mk(cy(2,2,2.8,20),M(0xb5523b),g,0,6.9,0);mk(co(2.2,1.4,20),M(0x5a2e25),g,0,9,0);
   mk(bx(2.4,.7,.05),signMat('LO-FI','#b5523b','#f6e6cc'),g,0,6.9,2.01);
  }else if(T.id==='onirique'){
   mk(cy(2.6,3,.6,32),M(0xeae6ff,{roughness:.3}),g,0,.3,0);
   const ring=K(mk(G('tor5',()=>new THREE.TorusGeometry(2.6,.28,12,64)),E(0x8b5cf6,2.4),g,0,3.6,0,false));
   const inner=K(mk(new THREE.CircleGeometry(2.4,48),new THREE.MeshBasicMaterial({color:lin(0x3fd0c9),transparent:true,opacity:.35,side:THREE.DoubleSide,depthWrite:false,blending:THREE.AdditiveBlending}),g,0,3.6,0,false));
   A.push(tt=>{ring.rotation.y=Math.sin(tt*.3)*.4;inner.rotation.y=ring.rotation.y;inner.material.opacity=.25+beat*.3})
  }else{
   const ice=new THREE.MeshStandardMaterial({color:lin(0xd4eeff),transparent:true,opacity:.8,roughness:.05,metalness:.1,emissive:lin(0x5fa8e0),emissiveIntensity:.35});
   const c=K(mk(G('oct',()=>new THREE.OctahedronGeometry(1.6)),ice,g,0,5,0));c.scale.set(1,3,1);
   const au=K(mk(G('tor3',()=>new THREE.TorusGeometry(3,.12,8,48)),new THREE.MeshBasicMaterial({color:lin(0x7fffd4),transparent:true,opacity:.6}),g,0,6,0,false));
   A.push(tt=>{c.rotation.y=tt*.3;au.rotation.set(Math.PI/2+Math.sin(tt*.5)*.3,tt*.4,0)});
  }
 }else if(t==='holo'){
  const H=[14,20,27][k-1],fm=facade('glass',TH.onirique,3,Math.round(H/3.2));
  mk(cy(2.8,3.2,1,24),M(0x1a1630,{metalness:.5,roughness:.3}),g,0,.5,0);
  mk(cy(2.4,2.6,H,6),fm,g,0,H/2+1,0);mk(cy(2.7,2.7,.3,6),E(0x8b5cf6,2.5),g,0,H+1.15,0);
  const holo=K(new THREE.Group());holo.position.y=H+4.2;g.add(holo);
  const hm=new THREE.MeshBasicMaterial({color:lin(0x7ef2e0),transparent:true,opacity:.55,wireframe:true,depthWrite:false});
  mk(G('holoI',()=>new THREE.IcosahedronGeometry(2,1)),hm,holo,0,0,0,false);
  const rg=mk(G('tor6',()=>new THREE.TorusGeometry(3,.06,6,64)),new THREE.MeshBasicMaterial({color:lin(0xff7ad9),transparent:true,opacity:.8,depthWrite:false}),holo,0,0,0,false);rg.rotation.x=Math.PI/2;
  A.push(tt=>{holo.rotation.y=tt*.8;rg.rotation.y=Math.sin(tt)*.4;holo.position.y=H+4.2+Math.sin(tt*1.6)*.3;hm.opacity=.4+beat*.4});
 }else if(t==='dome'){
  const R=[3.6,4.2,4.8][k-1];
  mk(cy(R+.3,R+.5,.6,32),M(0x2b2455,{roughness:.4}),g,0,.3,0);
  K(mk(G('domeG'+R,()=>new THREE.SphereGeometry(R,32,16,0,TAU,0,Math.PI/2)),new THREE.MeshStandardMaterial({color:lin(0xbfe9ff),transparent:true,opacity:.28,metalness:.2,roughness:.05,side:THREE.DoubleSide,depthWrite:false}),g,0,.6,0,false));
  const core=K(mk(sp(1,24,16),E(0xff7ad9,2),g,0,R*.45,0,false));
  for(let i=0;i<4;i++){const a=i/4*TAU;mk(bx(.7,1.3,.7),M(0x141418),g,Math.cos(a)*(R-1.2),1.25,Math.sin(a)*(R-1.2))}
  A.push(tt=>{const s=.8+beat*.9+Math.sin(tt*2)*.08;core.scale.setScalar(s)});
 }else if(t==='arche'){
  const R=k===2?2.6:2.1,ar=K(mk(G('arc'+R,()=>new THREE.TorusGeometry(R,.22,12,48,Math.PI)),E(0xb15cff,2.6),g,0,.2,0,false));
  for(const s of[-1,1])mk(cy(.35,.45,.5,12),M(0xeae6ff),g,s*R,.25,0);
  const pts=[];for(let i=0;i<14;i++){const p=K(mk(sp(.07,6,4),E(pick(r,[0x7ef2e0,0xff7ad9,0xffffff]),3),g,0,0,0,false));pts.push([p,r()*TAU,.5+r()*R*.8,r()*2+.5])}
  A.push(tt=>{ar.material.emissiveIntensity=2+beat*2;for(const[p,a,d,s]of pts){const q=a+tt*s*.5;p.position.set(Math.cos(q)*d*.8,1+Math.sin(q*1.3)*d*.6+d*.4,Math.sin(q)*.4)}});
 }
 return g;
}

/* ----- Constructions d'un quartier : sauvegardées, sinon générées ----- */
function plotPref(m){const p={digicore:['studio','immeuble','tour','scene','arbres','lampe'],foret:['maison','arbres','jardin','eolienne','bassin','banc'],metropole:['immeuble','tour','cafe','solaire','arbres','lampe'],lofi:['cafe','maison','immeuble','studio','jardin','banc'],givre:['maison','arbres','eolienne','immeuble','fontaine','lampe'],onirique:['holo','dome','arche','studio','immeuble','lampe']}[themeOf(m)];return p}
function canPlace(p,builds,t,x,z,ignore=-1){
 const r=catOf(t).r;if(Math.hypot(x,z)+r>p.R-.8)return false;
 if(Math.hypot(x,z)<r+2.2)return false; // centre du quartier libre (point d'arrivée)
 const ex=p.ent.x-p.x,ez=p.ent.z-p.z,el=Math.hypot(ex,ez)||1,u=clamp((x*ex+z*ez)/(el*el),0,1);
 if(Math.hypot(x-ex*u,z-ez*u)<r+1.6)return false; // allée d'entrée libre
 return builds.every((b,i)=>i===ignore||Math.hypot(b.x-x,b.z-z)>=r+catOf(b.t).r+.5)}
function genBuilds(m,p){
 const r=rng(hash(m.id+'b3')),out=[],pref=plotPref(m).filter(t=>!catOf(t).prem||isPrem(m));
 let budget=Math.floor(totalPts(m)*.6);const cap=Math.max(1,Math.floor(capOf(m)*.6)),ml=maxLv(m);
 if(m.level>=15){for(let i=0;i<60;i++){const a=r()*TAU,d=r()*(p.R-5);const x=Math.cos(a)*d,z=Math.sin(a)*d;if(canPlace(p,out,'monu',x,z)){out.push({t:'monu',k:1,x,z,rot:Math.round(r()*8)/8*TAU});budget-=8;break}}}
 let guard=0;
 while(countB(out)<cap&&budget>0&&guard++<400){const t=pick(r,pref),cat=catOf(t);if(cat.lvl>m.level||cat.cost>budget)continue;
  for(let i=0;i<30;i++){const a=r()*TAU,d=Math.sqrt(r())*(p.R-cat.r-1),x=Math.round(Math.cos(a)*d),z=Math.round(Math.sin(a)*d);
   if(canPlace(p,out,t,x,z)){let k=1;while(k<Math.min(ml,cat.max)&&budget>=cat.cost*(k+1)&&r()<.45)k++;budget-=cat.cost*k;out.push({t,k,x,z,rot:Math.round(r()*8)/8*TAU});break}}}
 return out}
function buildsOf(m){const o=state.ov[m.id];if(o?.builds)return o.builds;const p=plotOf(m.id);if(!p.gen)p.gen=genBuilds(m,p);return p.gen}

/* ----- Un quartier complet ----- */
function plotGround(p,g){
 mk(G('disc'+p.R,()=>{const c=new THREE.CircleGeometry(p.R,72);c.rotateX(-Math.PI/2);return c}),groundMat(p.T.gtex,Math.max(2,Math.round(p.R/3.5))),g,0,.08,0,false);
 const glow=p.T.id==='digicore'||p.T.id==='onirique';
 mk(G('curb'+p.R,()=>{const t=new THREE.TorusGeometry(p.R,.22,6,96);t.rotateX(Math.PI/2);return t}),glow?E(p.T.line,2.2):M(0xb9b4aa),g,0,.14,0,false);
}
function buildPlot(p){
 if(p.g){world.remove(p.g);disposeTree(p.g)}
 const g=new THREE.Group();g.position.set(p.x,p.h,p.z);world.add(g);p.g=g;p.A=[];p.cols=[];
 plotGround(p,g);
 if(p.id==='__prison'){buildPrison(p,g);bake(g);return}
 const m=p.m,T=p.T,ex=p.ent.x-p.x,ez=p.ent.z-p.z,r=rng(hash(m.id+'r'));
 // portail d'entrée : deux piliers, enseigne avec la PP
 const gate=new THREE.Group();gate.position.set(ex,0,ez);gate.rotation.y=p.ent.a;g.add(gate);
 for(const s of[-1,1]){mk(bx(.5,2.6,.5),M(T.trim),gate,s*2.2,1.3,0);mk(sp(.24,10,8),T.id==='digicore'||T.id==='onirique'?E(T.neon[0],3):NM(parseInt(T.lit.slice(1),16),3),gate,s*2.2,2.8,0,false)}
 const tag=makeTag(m);tag.scale.multiplyScalar(1.6);tag.position.set(0,4.4,0);tag.userData.tag=false;gate.add(tag);
 const lb=label(`Quartier de ${m.name} · ${T.label}`,roleOf(m).color);lb.position.set(0,3.1,0);lb.userData.tag=false;gate.add(lb);
 for(const b of buildsOf(m)){const o=build(b.t,b.k,T,rng(hash(m.id+b.x+','+b.z+b.t+b.k)),p.A);o.position.set(b.x,0,b.z);o.rotation.y=b.rot||0;g.add(o);
  p.cols.push({x:p.x+b.x,z:p.z+b.z,r:catOf(b.t).r*.8,b})}
 bake(g);
}

/* ----- Grande Place et Assemblée (hémicycle) ----- */
let seats=[],plazaSpots=[];
function buildPlaza(){
 const g=new THREE.Group();g.position.set(0,CITY_H,0);world.add(g);
 mk(G('plazaD',()=>{const c=new THREE.CircleGeometry(PR,96);c.rotateX(-Math.PI/2);return c}),groundMat('stone',Math.round(PR/5)),g,0,.1,0,false);
 const inlay=M(0x7d7468,{roughness:.8,polygonOffset:true,polygonOffsetFactor:-6,polygonOffsetUnits:-6});
 for(const[a,b]of[[19.2,20],[PR-1.6,PR-.6]])mk(G('inl'+a,()=>{const c=new THREE.RingGeometry(a,b,96);c.rotateX(-Math.PI/2);return c}),inlay,g,0,.11,0,false);
 const stoneL=M(0xd8d2c6,{roughness:.8}),red=M(0x8f1d2c,{roughness:.9}),wood=M(0x6b4a33,{roughness:.6}),white=M(0xefeae0);
 seats=[];const a0=Math.PI*.12,a1=Math.PI*.88;
 for(let i=0;i<4;i++){
  const ri=6+i*2.2,ro=ri+2.2,h=.5*(i+1);
  const sh=new THREE.Shape();sh.absarc(0,0,ro,a0,a1,false);sh.absarc(0,0,ri,a1,a0,true);
  const geo=new THREE.ExtrudeGeometry(sh,{depth:h,bevelEnabled:false,curveSegments:40});geo.rotateX(Math.PI/2);geo.translate(0,h,0);mk(geo,stoneL,g);
  const n=10+i*4;for(let j=0;j<n;j++){const a=a0+(a1-a0)*(j+.5)/n,rr=ri+1.1,x=Math.cos(a)*rr,z=Math.sin(a)*rr;
   const s=new THREE.Group();s.position.set(x,h,z);s.rotation.y=Math.atan2(-x,-z);g.add(s);
   mk(bx(.6,.12,.55),red,s,0,.45,0);mk(bx(.6,.65,.1),red,s,0,.8,-.27);mk(bx(.66,.06,.38),wood,s,0,.8,.62);
   seats.push({x,y:CITY_H+h,z,ry:s.rotation.y,row:i,occ:null})}}
 colliders.push({arc:true,x:0,z:0,r0:5.6,r1:15.2,a0:a0-.05,a1:a1+.05});
 mk(bx(4.6,1.2,1.8),wood,g,0,.6,-2.6);mk(bx(1.5,1.4,.9),M(0x3a2a1e),g,0,1.3,-1.5);
 mk(bx(11,5.2,.45),M(0x1d3557),g,0,2.6,-4);
 const font='700 120px Unbounded, Inter, sans-serif';
 mk(bx(7.2,2.6,.05),signMat('ASSEMBLÉE','#1d3557','#f4f1ea','#9ab',1024,256,font),g,0,3,-3.76);
 for(const x of[-4,0,4])colliders.push({x,z:-3.4,r:2.1});colliders.push({x:0,z:-1.8,r:1.4});
 for(const s of[-1,1]){mk(cy(.06,.06,7.5,6),M(0xdddddd,{metalness:.7}),g,s*6.4,3.75,-4.1);mk(bx(1.5,1,.03),M(s<0?0x3a6fb0:0xe0218a),g,s*7.15,6.9,-4.1)}
 for(let j=0;j<=12;j++){const a=a0+(a1-a0)*j/12,rr=17;mk(cy(.36,.44,7,14),white,g,Math.cos(a)*rr,3.5,Math.sin(a)*rr);colliders.push({x:Math.cos(a)*rr,z:Math.sin(a)*rr,r:.6})}
 const arc=mk(new THREE.TorusGeometry(17,.4,8,72,a1-a0),white,g,0,7.1,0);arc.rotation.x=Math.PI/2;arc.rotation.z=a0;
 // fontaines, statue, bancs, arbres en bacs, lampadaires
 const A=[];
 for(const s of[-1,1]){const f=build('fontaine',2,PLAZA,rng(s+5),A);f.position.set(s*18,0,-17);g.add(f);colliders.push({x:s*18,z:-17,r:3.2})}
 const st=build('statue',1,PLAZA,rng(3),A);st.scale.setScalar(1.6);st.position.set(0,0,-24);g.add(st);colliders.push({x:0,z:-24,r:1.8});
 const r=rng(11);plazaSpots=[];
 for(let i=0;i<20;i++){const a=i/20*TAU+.08;if(Array.from({length:AVN},(_,k)=>Math.abs(angDiff(a,avA(k)))).some(v=>v<.2))continue;
  const x=Math.cos(a)*(PR-4),z=Math.sin(a)*(PR-4);
  if(i%2){mk(cy(1.3,1.1,.8,16),M(0x9a9184),g,x,.4,z);tree(PLAZA,r,'leaf',g,x,z,.95).position.y=.7;colliders.push({x,z,r:1.4})}
  else{const b=build('banc',1,PLAZA,r,A);b.position.set(x,0,z);b.rotation.y=Math.atan2(-x,-z);g.add(b);colliders.push({x,z,r:.9})}
  const lx=Math.cos(a+.16)*(PR-2),lz=Math.sin(a+.16)*(PR-2),l=build('lampe',1,PLAZA,r,A);l.position.set(lx,0,lz);g.add(l)}
 for(let i=0;i<46;i++){const a=r()*TAU,d=21+r()*12;plazaSpots.push([Math.cos(a)*d,Math.sin(a)*d])}
 for(let i=0;i<26;i++){const a=a0+(a1-a0)*r(),d=18.4+r()*2.2;plazaSpots.push([Math.cos(a)*d,Math.sin(a)*d,'spect'])}
 const lab=label(`Assemblée de ${DATA.server.name}`,null,true);lab.position.set(0,13,4);g.add(lab);
 worldAnims.push(...A);bake(g);
}

/* ----- Prison et Gris ----- */
let gris=null;
function buildPrison(p,g){
 const wallM=M(0x9a9893,{roughness:.95}),bars=M(0x3a3a3e,{metalness:.8,roughness:.4}),R=p.R-.6,n=28,ga=Math.atan2(p.ent.x-p.x,p.ent.z-p.z);
 for(let i=0;i<n;i++){const a=i/n*TAU;if(Math.abs(angDiff(a,ga))<.13)continue;const w=new THREE.Group();w.rotation.y=a;g.add(w);
  mk(bx(TAU*R/n+.25,4.6,.7),wallM,w,0,2.3,R);mk(cy(.06,.06,TAU*R/n,6),M(0x666666),w,0,4.85,R).rotation.z=Math.PI/2}
 const gate=new THREE.Group();gate.rotation.y=ga;g.add(gate);for(let i=-4;i<=4;i++)mk(cy(.05,.05,4,6),bars,gate,i*.45,2,R);mk(bx(4.4,.3,.3),bars,gate,0,4,R);
 colliders.push({ring:true,x:p.x,z:p.z,r:R});
 const back=ga+Math.PI,bxp=Math.sin(back)*(R-6),bzp=Math.cos(back)*(R-6),cell=new THREE.Group();cell.position.set(bxp,0,bzp);cell.rotation.y=back+Math.PI;g.add(cell);
 mk(bx(16,6.5,6),boxF(facade('concrete',PLAZA,6,2),wallM),cell,0,3.25,0);for(let i=-7;i<=7;i++)mk(cy(.04,.04,2.4,6),bars,cell,i*1,3.4,3.05);
 colliders.push({x:p.x+bxp,z:p.z+bzp,r:6.5});
 for(const a of[ga+1.2,ga-1.2,back]){const w=new THREE.Group();w.position.set(Math.sin(a)*R,0,Math.cos(a)*R);g.add(w);
  for(const[x,z]of[[1,1],[1,-1],[-1,1],[-1,-1]])mk(cy(.13,.13,9,6),M(0x555555),w,x*1.2,4.5,z*1.2);mk(bx(3.4,2.2,3.4),wallM,w,0,10,0);mk(co(2.8,1.6,4),M(0x333333),w,0,12,0).rotation.y=Math.PI/4;
  mk(sp(.25,8,6),NM(0xfff6d0,4),w,0,10.6,0,false)}
 const lab=label('Prison des expulsés',null,true);lab.position.set(0,14,0);g.add(lab);
 gris=human(defaultLook({id:'gris-bot',name:'Gris',theme:'metropole'}),{grey:true,dead:true});
 gris.position.set(p.x+2,p.h+.22,p.z+1);gris.rotation.set(-Math.PI/2,0,.5);
 gris.userData.arms[0].sh.rotation.z=-1.2;gris.userData.arms[1].sh.rotation.z=1.25;gris.userData.legs[0].hip.rotation.z=-.15;
 const gl=label(`${DATA.bot.name} (bot)`,'#8a8a90');gl.position.set(0,0,2.4);gris.add(gl);gris.userData.bot=true;
}
