/* lights.js — feux de circulation aux carrefours (3 branches ou plus) des routes ouvertes aux voitures.
   Deux groupes de feux par carrefour (axes perpendiculaires) qui alternent sur un cycle commun de 30 s :
   vert 12 s, orange 3 s, rouge intégral 1 s. Les voitures de la circulation s'arrêtent au rouge et à l'orange. */
import * as THREE from '../vendor/three.module.min.js';
import {mergeGeometries} from '../vendor/addons/utils/BufferGeometryUtils.js';
import {ROAD_TYPES,samplePts} from './roads.js';

const CYCLE=32,GREEN=12,AMBER=3,ALLRED=1;
let T0=0;
/* état d'un groupe (0 ou 1) à l'instant t : 'g' vert, 'y' orange, 'r' rouge */
export function phase(gr,t=T0){const h=CYCLE/2,u=((t%CYCLE)+CYCLE)%CYCLE,v=gr?(u+h)%CYCLE:u;return v<GREEN?'g':v<GREEN+AMBER?'y':'r'}

// matériaux partagés : [groupe][couleur] -> allumé / éteint selon la phase
const COL={r:0xff2a1a,y:0xffaa10,g:0x22ff66};
const lampMat=[0,1].map(()=>({r:mk(COL.r),y:mk(COL.y),g:mk(COL.g)}));
function mk(c){return new THREE.MeshStandardMaterial({color:0x111111,emissive:c,emissiveIntensity:.05,roughness:.3})}
const darkMat=new THREE.MeshStandardMaterial({color:0x23262b,roughness:.55,metalness:.6}),yellowMat=new THREE.MeshStandardMaterial({color:0xe8c21a,roughness:.6});
export function updLights(t){T0=t;for(let gr=0;gr<2;gr++){const p=phase(gr,t);for(const k of ['r','y','g'])lampMat[gr][k].emissiveIntensity=p===k?3.2:.04}}

/* construit les feux d'un quartier (coordonnées locales) ; z._lights : 'indexRoute:bout' -> {gr,x,z,R} */
export function zoneLights(zone,hf){const roads=zone.roads,ends=[];zone._lights=new Map();zone._poles=[];
 roads.forEach((r,i)=>{const T=ROAD_TYPES[r.t];if(!T?.cars)return;const P=samplePts(r,2),w=r.w||T.w;
  ends.push({i,e:0,x:r.a[0],z:r.a[1],tx:-P[0].tx,tz:-P[0].tz,w,one:r.t==='sensunique'},{i,e:1,x:r.b[0],z:r.b[1],tx:P[P.length-1].tx,tz:P[P.length-1].tz,w,one:r.t==='sensunique'})});
 const used=new Set(),dark=[],yellow=[],lamps=[[[],[],[]],[[],[],[]]];
 for(let a=0;a<ends.length;a++){if(used.has(a))continue;const grp=[ends[a]];used.add(a);
  for(let b=a+1;b<ends.length;b++)if(!used.has(b)&&Math.hypot(ends[b].x-ends[a].x,ends[b].z-ends[a].z)<1.5){grp.push(ends[b]);used.add(b)}
  if(grp.length<3)continue;const R=Math.max(...grp.map(e=>e.w))/2;
  // axe de référence : la première branche ; les branches à peu près parallèles forment le groupe 0
  const ax=grp[0];
  for(const e of grp){const gr=Math.abs(e.tx*ax.tx+e.tz*ax.tz)>.7?0:1;zone._lights.set(e.i+':'+e.e,{gr,R});
   // poteau à droite de la voie qui arrive (on roule à droite) : droite = (-tz, tx) pour une direction (tx, tz)
   const hw=e.w/2,px=e.x-e.tx*(R+1.2)-e.tz*(hw-.45),pz=e.z-e.tz*(R+1.2)+e.tx*(hw-.45),y=hf(px,pz)+.15;
   zone._poles.push([px,pz]);const yaw=Math.atan2(-e.tx,-e.tz);// la face des feux regarde les voitures qui arrivent
   const put=(geo,x,yy,z)=>{geo.rotateY(yaw);geo.translate(px+x,y+yy,pz+z);return geo};
   dark.push(put(new THREE.CylinderGeometry(.07,.09,3.6,8),0,1.8,0));
   // potence au-dessus de la chaussée pour les grandes routes
   const over=hw>5;let hx=0,hz=0;if(over){const L=Math.min(hw-1,5.5),bm=new THREE.BoxGeometry(.09,.09,L);bm.translate(0,3.5,0);bm.rotateY(Math.PI/2);bm.translate(-L/2,0,0);bm.rotateY(yaw);bm.translate(px,y,pz);dark.push(bm);
    hx=e.tz*L;hz=-e.tx*L}
   const hb=new THREE.BoxGeometry(.32,.92,.26);hb.translate(0,0,-.02);dark.push(put(hb,hx,3.05,hz));
   const back=new THREE.BoxGeometry(.46,1.06,.04);back.translate(0,0,-.16);yellow.push(put(back,hx,3.05,hz));
   ['r','y','g'].forEach((k,j)=>{const s=new THREE.SphereGeometry(.1,12,8);s.scale(1,1,.5);s.translate(0,.3-j*.3,.12);lamps[gr][j].push(put(s,hx,3.05,hz));
    const vis=new THREE.BoxGeometry(.26,.04,.16);vis.translate(0,.42-j*.3,.18);dark.push(put(vis,hx,3.05,hz))})}}
 const g=new THREE.Group();if(!dark.length)return g;
 const add=(list,mat)=>{if(!list.length)return;const m=new THREE.Mesh(mergeGeometries(list.map(q=>q.index?q.toNonIndexed():q).map(q=>{q.deleteAttribute('uv');return q})),mat);m.castShadow=mat===darkMat;g.add(m)};
 add(dark,darkMat);add(yellow,yellowMat);for(let gr=0;gr<2;gr++)['r','y','g'].forEach((k,j)=>add(lamps[gr][j],lampMat[gr][k]));return g}

/* pour une voiture de la circulation : facteur de vitesse 0..1 à l'approche d'un feu rouge / orange */
export function lightK(zone,ri,end,dist){const L=zone._lights?.get(ri+':'+end);if(!L)return 1;const p=phase(L.gr);if(p==='g')return 1;
 const stop=dist-L.R-2.5;if(p==='y'&&stop<6)return 1;// trop près pour s'arrêter à l'orange : on passe
 if(stop<-1)return 1;return Math.max(0,Math.min(1,stop/18))}
