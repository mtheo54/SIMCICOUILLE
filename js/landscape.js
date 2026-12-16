/* landscape.js — emplacements libres (forêt, champs, prairie et étang, parc éolien) et prison des expulsés. */
import * as THREE from 'three';
import {scene} from './render.js';
import {slotOrigin,SLOT,NS,CAP,solidMat,glowMat,waterMat,colliders,URB,PRISON_P,ZL} from './world.js';
import {generate,TILE,PALETTES,autoPalette} from './buildings.js';
import {buildingMaterial} from './textures.js';
import {Mesher,V} from './mesher.js';
import {setProps} from './assets.js';
import {TH} from './data.js';
import {rng,pick,hash,TAU} from './util.js';

const groups=new Map();const spin=[];
export const PRISON={x:PRISON_P.x,z:PRISON_P.z,w:70,d:56};
export function slotKind(i,j){const r=rng(i*131+j*71+5);return pick(r,['foret','champs','prairie','champs','foret','eolien','prairie'])}
export function buildEmptySlot(i,j){clearSlot(i,j);const k=slotKind(i,j),o=slotOrigin(i,j),S=SLOT*TILE,r=rng(hash(k+i+'_'+j)),props=[],M=new Mesher(),N=new Mesher(),g=new THREE.Group();scene.add(g);groups.set(i+','+j,g);
 const put=(id,x,z,rot=0)=>{const pal=autoPalette(TH.foret,Math.floor(r()*1e5));const gen=generate(id,Math.floor(r()*1e5),pal,TH.foret);const m=new THREE.Matrix4().compose(V(x,0,z),new THREE.Quaternion().setFromAxisAngle(V(0,1,0),rot),V(1,1,1));M.append(gen.m,m);N.append(gen.n,m);
  const c=Math.cos(rot),s=Math.sin(rot);for(const p of gen.props)props.push({m:p.m,x:x+p.x*c+p.z*s,z:z-p.x*s+p.z*c,r:(p.r||0)+rot,s:p.s||1});
  for(const a of gen.anim){const piv=new THREE.Group();piv.position.set(x+a.x*c+a.z*s,a.y,z-a.x*s+a.z*c);piv.rotation.y=rot;const sp=new THREE.Group();piv.add(sp);const mm=new THREE.Mesh(a.geo.geometry(),buildingMaterial());mm.castShadow=true;sp.add(mm);g.add(piv);spin.push({o:sp,axis:a.axis,speed:a.speed})}};
 if(k==='foret'){for(let n=0;n<420;n++){const x=o.x+6+r()*(S-12),z=o.z+6+r()*(S-12);props.push({m:pick(r,['PineTree_1','PineTree_2','PineTree_3','PineTree_4','CommonTree_1','CommonTree_2','CommonTree_5','BirchTree_2','BirchTree_4']),x,z,s:.7+r()*.5,r:r()*TAU})}
  for(let n=0;n<160;n++)props.push({m:pick(r,['Bush_1','Bush_2','Rock_Moss_1','Rock_Moss_2','TreeStump_Moss','WoodLog_Moss','Plant_3','Grass_2']),x:o.x+r()*S,z:o.z+r()*S,s:.8+r()*.8,r:r()*TAU})}
 else if(k==='champs'){const cols=2,rows=2,fw=(S-30)/cols,fd=(S-30)/rows;
  for(let a=0;a<cols;a++)for(let b=0;b<rows;b++){if(a===0&&b===0){put('ferme',o.x+10+fw/2,o.z+10+fd/2,0);continue}const x0=o.x+10+a*(fw+10),z0=o.z+10+b*(fd+10),crop=pick(r,['Wheat','Corn_1','Corn_2','Wheat']);
   M.box(x0+fw/2,0,z0+fd/2,fw,.05,fd,{col:crop==='Wheat'?0xb8a05a:0x6a5a3a,top:crop==='Wheat'?0xc8b060:0x6e5a3a});
   for(let x=x0+1;x<x0+fw-1;x+=1.6)for(let z=z0+1;z<z0+fd-1;z+=1.5)if(r()<.92)props.push({m:crop,x:x+(r()-.5)*.3,z,s:.85+r()*.3,r:r()*TAU});
   for(let x=x0;x<x0+fw;x+=7)props.push({m:'Bush_1',x,z:z0-4,s:1.4,r:r()*TAU})}
  for(let n=0;n<14;n++)props.push({m:pick(r,['CommonTree_2','CommonTree_4','BirchTree_1']),x:o.x+5+r()*(S-10),z:o.z+S-4,s:.8+r()*.3,r:r()*TAU})}
 else if(k==='prairie'){const px=o.x+S*.55,pz=o.z+S*.5,pr=30+r()*16;
  M.cyl(px,-.6,pz,pr+2,.62,{seg:32,col:0x8a7a5a,top:0x7a6a4a});const w=new THREE.Mesh(new THREE.CircleGeometry(pr,40),waterMat);w.rotation.x=-Math.PI/2;w.position.set(px,.05,pz);w.renderOrder=1;g.add(w);
  for(let n=0;n<12;n++){const a=r()*TAU;props.push({m:'Lilypad',x:px+Math.cos(a)*pr*.7*r(),y:.06,z:pz+Math.sin(a)*pr*.7*r(),s:1.5+r(),r:r()*TAU})}
  for(let n=0;n<40;n++){const a=r()*TAU,d=pr+3+r()*10;props.push({m:pick(r,['Willow_1','Willow_2','Grass_2','Grass','Bush_2','Rock_Moss_1']),x:px+Math.cos(a)*d,z:pz+Math.sin(a)*d,s:.7+r()*.5,r:r()*TAU})}
  for(let n=0;n<500;n++){const x=o.x+r()*S,z=o.z+r()*S;if(Math.hypot(x-px,z-pz)<pr+3)continue;props.push({m:pick(r,['Flowers','Grass','Grass_2','Grass_Short','Flowers','Plant_2']),x,z,s:.8+r()*.8,r:r()*TAU})}
  for(let n=0;n<26;n++){const x=o.x+r()*S,z=o.z+r()*S;if(Math.hypot(x-px,z-pz)<pr+8)continue;props.push({m:pick(r,['CommonTree_1','CommonTree_3','BirchTree_3','Willow_4']),x,z,s:.7+r()*.5,r:r()*TAU})}
  colliders.push({circle:true,x:px,z:pz,r:pr})}
 else{for(let a=0;a<3;a++)for(let b=0;b<3;b++)put('eolienne',o.x+40+a*(S-80)/2,o.z+40+b*(S-80)/2,Math.PI/2);
  for(let n=0;n<300;n++)props.push({m:pick(r,['Grass','Grass_2','Flowers','Grass_Short']),x:o.x+r()*S,z:o.z+r()*S,s:.9+r()*.6,r:r()*TAU})}
 if(M.count){const m=new THREE.Mesh(M.geometry(),buildingMaterial());m.castShadow=m.receiveShadow=true;g.add(m)}if(N.count)g.add(new THREE.Mesh(N.geometry(),glowMat));
 setProps('slot:'+i+','+j,props);
}
export function clearSlot(i,j){const g=groups.get(i+','+j);if(g){scene.remove(g);g.traverse(o=>o.geometry?.dispose());groups.delete(i+','+j)}setProps('slot:'+i+','+j,null)}
export function animateLandscape(dt){for(const s of spin)s.o.rotation[s.axis]+=s.speed*dt}

/* Prison : mur d'enceinte, miradors, cour, bâtiment de cellules */
export function buildPrison(){const {x,z,w,d}=PRISON,M=new Mesher(),N=new Mesher();
 M.box(x,0,z,w+10,.1,d+10,{col:0x9a958c,top:0xa8a298});
 const wall=(x0,z0,x1,z1)=>{M.box((x0+x1)/2,0,(z0+z1)/2,Math.abs(x1-x0)||1,6,Math.abs(z1-z0)||1,{c:14,col:0xc8c2b6,top:0xb0aaa0});colliders.push({x0:Math.min(x0,x1)-.5,x1:Math.max(x0,x1)+.5,z0:Math.min(z0,z1)-.5,z1:Math.max(z0,z1)+.5})};
 wall(x-w/2,z+d/2,x+w/2,z+d/2);wall(x-w/2,z-d/2,x-4,z-d/2);wall(x+4,z-d/2,x+w/2,z-d/2);wall(x-w/2,z-d/2,x-w/2,z+d/2);wall(x+w/2,z-d/2,x+w/2,z+d/2);
 M.box(x,0,z-d/2,8,5,.3,{c:12,col:0x6a7078});colliders.push({x0:x-4,x1:x+4,z0:z-d/2-.5,z1:z-d/2+.5,gate:true});
 const rz0=ZL[ZL.length-1]+10,rz1=z-d/2;M.box(x,0,(rz0+rz1)/2,10,.08,rz1-rz0,{col:0x4a4d52,top:0x4a4d52});
 for(const [a,b] of [[-1,-1],[1,-1],[-1,1],[1,1]]){const tx=x+a*w/2,tz=z+b*d/2;M.box(tx,0,tz,3,11,3,{c:14,col:0xb8b2a6});M.box(tx,11,tz,4.4,.4,4.4,{col:0x6a6a6a});M.box(tx,11.4,tz,4,2.2,4,{c:5,col:0x9ab0c0,top:0x555555});N.box(tx,13.7,tz,.5,.5,.5,{col:0xff4030})}
 M.box(x,0,z+d/2-10,w-14,8,12,{c:6,col:0xd8d2c8,t:11,top:0xaaaaaa});colliders.push({x0:x-(w-14)/2,x1:x+(w-14)/2,z0:z+d/2-16,z1:z+d/2-4});
 M.box(x+12,0,z+8,14,.06,10,{col:0xc0583a,top:0xc8603e});M.box(x+5,0,z+8,.15,3,.15,{col:0x666666});
 for(let i=0;i<3;i++)M.box(x-18+i*4,0,z+12,2,.5,.5,{col:0x8a6a48});
 const m=new THREE.Mesh(M.geometry(),buildingMaterial());m.castShadow=m.receiveShadow=true;scene.add(m);scene.add(new THREE.Mesh(N.geometry(),glowMat));
}
export const inPrison=(px,pz)=>Math.abs(px-PRISON.x)<PRISON.w/2&&Math.abs(pz-PRISON.z)<PRISON.d/2;
