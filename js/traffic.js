/* traffic.js — circulation : voitures sur l'autoroute (2 x 2 voies, à droite), voitures sur les routes des quartiers,
   voiture du joueur, train (si la ligne existe) et avion de ligne (si l'aéroport existe). */
import * as THREE from '../vendor/three.module.min.js';
import {scene,Q,sky_} from './render.js';
import {carNight} from './carmodel.js';
import {MODELS,carMat,modelMat} from './assets.js';
import {HW,RAIL,SITES} from './world.js';
import {ROAD_TYPES,samplePts,roadProfile} from './roads.js';
import {VEH,VEHB,vehModel,vehNow} from './vehicles.js';
import {projectOn} from './data.js';
import {lightK,updLights} from './lights.js';
import {Mesher} from './mesher.js';
import {rng,pick,clamp,lerp,TAU,MOBILE} from './util.js';

const CAR_MODELS=['NormalCar1','NormalCar2','SUV','SportsCar','SportsCar2','Taxi','Cop'];
const carMeshes={};const tmpM=new THREE.Matrix4(),tmpQ=new THREE.Quaternion(),tmpV=new THREE.Vector3(),ONE=new THREE.Vector3(1,1,1),UP=new THREE.Vector3(0,1,0);
function ensureMeshes(cap){for(const m of CAR_MODELS){if(carMeshes[m])continue;const im=new THREE.InstancedMesh(MODELS[m],carMat,cap);im.castShadow=Q.P.shadow>1024;im.frustumCulled=false;im.count=0;scene.add(im);carMeshes[m]=im}}

/* position le long d'une polyligne régulièrement échantillonnée */
function along(P,L,s){const n=P.length-1,f=clamp(s/L*n,0,n-.0001),i=Math.floor(f),u=f-i,a=P[i],b=P[i+1];return{x:lerp(a.x,b.x,u),z:lerp(a.z,b.z,u),y:lerp(a.y??0,b.y??0,u),tx:a.tx,tz:a.tz}}

/* ----- modèles réalistes près de la caméra (au loin : modèles légers) ----- */
const realMeshes={};let realPool=null;
function realPick(r){if(!realPool||!realPool.length){realPool=[];for(const v of VEH){const w=v.role==='tr'?(/bus|truck|fire|ambulance/.test(v.slug)?1:4):v.role==='hab'?6:v.role==='new'?3:v.role==='modo'?1:.6;for(let i=0;i<w*2;i++)realPool.push(v.slug)}}return realPool.length?realPool[Math.floor(r()*realPool.length)]:null}
function realMesh(slug){if(realMeshes[slug])return realMeshes[slug];const m=vehNow(slug);if(!m){vehModel(slug);return null}
 const im=new THREE.InstancedMesh(m.geo,m.mat,48);im.castShadow=Q.P.shadow>=2048;im.frustumCulled=false;im.count=0;scene.add(im);return realMeshes[slug]=im}
const NEAR={haute:260,equilibre:190,eco:110,mini:0};
/* voitures visibles à cette image (pour les collisions avec la voiture du joueur) */
const live=[];
export const extraCars=[];/* véhicules pilotés par l'IA (police) : obstacles pour le joueur */
/* collision boîte orientée (axes de la voiture du joueur) : renvoie la direction de séparation et le point de choc */
export function hitTraffic(x,z,hw,hl,yaw,st){const s=Math.sin(yaw),c=Math.cos(yaw);for(const o of live.concat(extraCars)){const dx=o.x-x,dz=o.z-z;if(Math.abs(dx)>14||Math.abs(dz)>14)continue;
 const f=dx*s+dz*c,l=dx*c-dz*s,da=o.yaw-yaw,cs=Math.abs(Math.cos(da)),sn=Math.abs(Math.sin(da)),ef=cs*o.l*.48+sn*o.w*.48,el=sn*o.l*.48+cs*o.w*.48,pf=hl+ef-Math.abs(f),pl=hw+el-Math.abs(l);
 if(pf>0&&pl>0){if(o.c){o.c.stun=3.5}const alongF=pf<pl;const nf=alongF?Math.sign(f):0,nl=alongF?0:Math.sign(l);return{dx:s*nf+c*nl,dz:c*nf-s*nl,f:clamp(f,-hl,hl),l:clamp(l,-hw,hw),o}}}return null}

/* ----- Autoroute ----- */
const cars=[];let HWL=0;
export function initTraffic(){HWL=HW.P[HW.P.length-1].s;const N=Math.round((MOBILE?50:110)*Q.P.people);ensureMeshes(N+120);const r=rng(5);
 for(let k=0;k<N;k++){const dir=r()<.5?1:-1,fast=r()<.5;cars.push({m:pick(r,CAR_MODELS.slice(0,6)),rs:realPick(r),s:r()*HWL,dir,lane:(fast?4.9:8.6),v:fast?30+r()*6:22+r()*5,k:1})}}
/* ----- Voitures dans les quartiers, sur les routes ouvertes aux voitures ----- */
const zoneCars=new Map();
export function refreshZoneCars(z){const roads=z.roads.map((r,i)=>{const pr=roadProfile(r.t),T=ROAD_TYPES[r.t]||{},w=r.w||T.w||10,ch=w/2*(1-2*pr.sw),mh=pr.md?(pr.md[1]-pr.md[0])*w/2:0,one=r.t==='sensunique';return{r,i,P:samplePts(r,2),lane:one?0:mh+(ch-mh)*(ch-mh>5?.68:.5)}}).filter(o=>ROAD_TYPES[o.r.t]?.cars&&o.P.length>2);z._rp=roads;
 const r=rng(z.n*31+z.roads.length),n=roads.length?Math.min(Math.round((MOBILE?4:9)*Q.P.people),roads.length*2):0,list=[];
 for(let i=0;i<n;i++){const o=pick(r,roads);list.push({z,m:pick(r,CAR_MODELS.slice(0,6)),rs:realPick(r),k:1,o,s:r()*o.P[o.P.length-1].s,dir:r()<.5?1:-1,v:7+r()*4})}
 zoneCars.set(z.id,list)}
function nextRoad(c){const z=c.z,o=c.o,P=o.P,end=c.dir>0?P[P.length-1]:P[0];const opts=[];
 for(const q of z._rp){if(q===o)continue;const a=q.P[0],b=q.P[q.P.length-1];if(Math.hypot(a.x-end.x,a.z-end.z)<3)opts.push([q,1,0]);else if(Math.hypot(b.x-end.x,b.z-end.z)<3)opts.push([q,-1,b.s])}
 if(!opts.length){c.dir*=-1;return}const [q,d,s]=opts[Math.floor(Math.random()*opts.length)];c.o=q;c.dir=d;c.s=s}

/* ----- Voiture du joueur ----- */
export const drive={on:false,obj:null,v:0,yaw:0,model:'SportsCar'};

/* ----- Train ----- */
const WL=11.2;
export const train={s:0,v:0,dir:1,stop:0,state:'run',group:null,len:4*WL+6,next:1,riders:new Set(),pos:{x:0,y:0,z:0},yaw:0,atStation:null,parts:[]};
let RL=0;
export function initTrain(){RL=RAIL.P[RAIL.P.length-1].s;const g=new THREE.Group();
 [['HighSpeed_Front',0],['HighSpeed_Wagon',0],['HighSpeed_Wagon',0],['HighSpeed_Wagon',0],['HighSpeed_Front',1]].forEach(([m,back])=>{const o=new THREE.Mesh(MODELS[m],modelMat);o.castShadow=true;o.userData.back=back;g.add(o);train.parts.push(o)});
 train.group=g;scene.add(g);const st=RAIL.stations;train.s=st[0].s+train.len/2;train.next=1;train.dir=1}
export const trainOn=()=>RAIL.on&&projectOn('train');
function updTrain(dt){const on=trainOn();train.group.visible=on;if(!on){train.state='run';train.atStation=null;return}
 const st=RAIL.stations,s=st[train.next],stopS=s.s+train.dir*train.len/2,d=(stopS-train.s)*train.dir;
 if(train.state==='stop'){train.stop-=dt;train.v=0;if(train.stop<=0){train.state='run';let n=train.next+train.dir;if(n<0||n>=st.length){train.s-=train.dir*train.len;train.dir*=-1;n=train.next+train.dir}train.next=n;train.atStation=null}}
 else{const vmax=d<160?Math.max(2,d*.3):38;train.v=Math.min(vmax,train.v+dt*3);train.s+=train.v*dt*train.dir;if(d<.5){train.state='stop';train.stop=14;train.atStation=s}}
 train.parts.forEach((o,k)=>{const p=along(RAIL.P,RL,train.s-train.dir*(k*WL+2));o.position.set(p.x,p.y+.45,p.z);o.rotation.y=Math.atan2(-p.tz*train.dir,p.tx*train.dir)+(o.userData.back?Math.PI:0)});
 const c=along(RAIL.P,RL,train.s-train.dir*train.len/2);train.pos={x:c.x,y:c.y,z:c.z};train.yaw=Math.atan2(c.tx*train.dir,c.tz*train.dir)}

/* ----- Avion ----- */
let plane=null;const pl={t:0};
function buildPlane(){const M=new Mesher();const W=0xf4f6f8,B=0x2f6fb0;
 M.at(0,0,0,0,m=>{m.setMatrix(new THREE.Matrix4().makeRotationZ(-Math.PI/2));m.cyl(0,-16,0,2,32,{seg:14,col:W});m.cone(0,16,0,2,4,{seg:14,col:W});m.setMatrix(null)});
 M.at(0,0,0,0,m=>{m.setMatrix(new THREE.Matrix4().makeRotationZ(Math.PI/2));m.cone(0,16,0,2,3.5,{seg:14,col:W});m.setMatrix(null)});
 M.box(-1,-.6,0,6,.35,34,{col:W});M.box(-14,.4,0,3,.25,11,{col:W});M.box(-14.5,0,0,3.2,6,.3,{col:B});M.box(0,-1.6,6,4,1.6,1.6,{col:0xcccccc});M.box(0,-1.6,-6,4,1.6,1.6,{col:0xcccccc});
 for(let i=0;i<14;i++)M.box(-10+i*1.6,.5,0,.5,.4,4.02,{col:0x223344});M.box(0,-.2,0,30,.4,4.06,{col:B});
 plane=new THREE.Mesh(M.geometry(),new THREE.MeshStandardMaterial({vertexColors:true,roughness:.4,metalness:.2}));plane.castShadow=true;scene.add(plane)}
function updPlane(dt){const on=projectOn('aeroport');if(!on){if(plane)plane.visible=false;return}if(!plane)buildPlane();plane.visible=true;
 pl.t=(pl.t+dt/150)%1;const t=pl.t,s=SITES.aeroport,ax=s.x,az=s.z+60,gy=s.y||0;let x,y,z,yaw,pitch=0,roll=0;
 if(t<.12){const k=t/.12;x=ax+220-k*k*440;z=az;y=k<.6?0:(k-.6)/.4*40;yaw=Math.PI;pitch=k>.6?.15:0}
 else if(t<.88){const k=(t-.12)/.76,a=k*TAU,R=1500;const cx=ax-1300,cz=az-900;x=cx+Math.cos(a+Math.PI/2)*R*1.2;z=cz+Math.sin(a+Math.PI/2)*R;y=40+Math.sin(k*Math.PI)*320;
  const dx=-Math.sin(a+Math.PI/2)*1.2,dz=Math.cos(a+Math.PI/2);yaw=Math.atan2(dz,-dx)+Math.PI;roll=.25}
 else{const k=(t-.88)/.12;x=ax+700-k*900;z=az;y=Math.max(0,40*(1-k*1.15));yaw=Math.PI;pitch=-.05}
 plane.position.set(x,gy+y+3.6,z);plane.rotation.set(0,yaw,0);plane.rotateZ(pitch);plane.rotateX(roll)}

/* ----- Mise à jour ----- */
/* file d'attente : on ralentit derrière une voiture plus lente sur la même route */
function queueK(c,list,L){let k=1;for(const o of list){if(o===c||o.o!==c.o||o.dir!==c.dir)continue;const d=(o.s-c.s)*c.dir;if(d>0&&d<14)k=Math.min(k,Math.max(0,(d-6)/8))}return k}
export function updTraffic(dt,cam,player){updLights(performance.now()/1000);carNight(sky_.lamp||0);
 const counts={},rc={};for(const m of CAR_MODELS)counts[m]=0;const far=Math.min(900,Q.P.far*.4),near=NEAR[Q.tier]??150;live.length=0;
 const put=(c,x,y,z,yaw)=>{tmpQ.setFromAxisAngle(UP,yaw);tmpV.set(x,y,z);tmpM.compose(tmpV,tmpQ,ONE);const dx=x-cam.x,dz=z-cam.z;
  if(c.rs&&dx*dx+dz*dz<near*near){const im=realMesh(c.rs);if(im){const i=rc[c.rs]=(rc[c.rs]||0);if(i<im.instanceMatrix.count){im.setMatrixAt(i,tmpM);rc[c.rs]++;const v=VEHB.get(c.rs);live.push({x,z,w:v.w,l:v.l,yaw,c});return}}}
  const im=carMeshes[c.m];const i=counts[c.m]++;if(i>=im.instanceMatrix.count)return;im.setMatrixAt(i,tmpM);if(dx*dx+dz*dz<900)live.push({x,z,w:2,l:4.4,yaw,c})};
 // les voitures freinent derrière la voiture du joueur au lieu de la traverser
 const yieldK=(c,x,z,tx,tz)=>{if(!player)return 1;const dx=player.x-x,dz=player.z-z;if(Math.abs(dx)>30||Math.abs(dz)>30)return 1;const f=dx*tx+dz*tz,l=Math.abs(dx*tz-dz*tx);return f>0&&f<26&&l<2.6?clamp((f-7)/16,0,1):1};
 for(const c of cars){if(c.stun>0){c.stun-=dt;c.k=0}c.s+=c.v*c.k*dt*c.dir;if(c.s>HWL)c.s-=HWL;if(c.s<0)c.s+=HWL;const p=along(HW.P,HWL,c.s);const ox=-p.tz*c.lane*c.dir,oz=p.tx*c.lane*c.dir;const x=p.x+ox,z=p.z+oz;
  if(Math.abs(x-cam.x)>far||Math.abs(z-cam.z)>far)continue;if(c.s<20||c.s>HWL-20)continue;if(!(c.stun>0))c.k=lerp(c.k,yieldK(c,x,z,p.tx*c.dir,p.tz*c.dir),Math.min(1,dt*3));put(c,x,p.y+.12,z,Math.atan2(p.tx*c.dir,p.tz*c.dir))}
 for(const list of zoneCars.values()){const z=list[0]?.z;if(!z||Math.abs(z.ox-cam.x)>far*.8||Math.abs(z.oz-cam.z)>far*.8)continue;
  for(const c of list){if(c.stun>0){c.stun-=dt;c.k=0}const P=c.o.P,L=P[P.length-1].s;c.s+=c.v*c.k*dt*c.dir;if(c.s>L||c.s<0){c.s=clamp(c.s,0,L);nextRoad(c);continue}
   const p=along(P,L,c.s),w=c.o.lane,lx=p.x-p.tz*w*c.dir,lz=p.z+p.tx*w*c.dir,X=z.ox+lx,Z=z.oz+lz;if(!(c.stun>0))c.k=lerp(c.k,Math.min(yieldK(c,X,Z,p.tx*c.dir,p.tz*c.dir),lightK(z,c.o.i,c.dir>0?1:0,c.dir>0?L-c.s:c.s),queueK(c,list,L)),Math.min(1,dt*3));
   put(c,X,(z.roadY?.(lx,lz)??z.hl(lx,lz)+.1)+.02,Z,Math.atan2(p.tx*c.dir,p.tz*c.dir))}}
 for(const m of CAR_MODELS){const im=carMeshes[m];im.count=Math.min(counts[m],im.instanceMatrix.count);im.instanceMatrix.needsUpdate=true}
 for(const [k,im] of Object.entries(realMeshes)){im.count=Math.min(rc[k]||0,im.instanceMatrix.count);im.instanceMatrix.needsUpdate=true}
 updTrain(dt);updPlane(dt);
}
