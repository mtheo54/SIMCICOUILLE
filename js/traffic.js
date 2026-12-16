/* traffic.js — circulation : voitures sur les avenues et dans les quartiers, voiture du joueur,
   train (gares Ouest, centrale, aéroport) et avion de ligne. */
import * as THREE from 'three';
import {scene} from './render.js';
import {MODELS,carMat,modelMat} from './assets.js';
import {XL,ZL,RAIL,AIRPORT,URB,RIVER} from './world.js';
import {zones,T} from './city.js';
import {TILE} from './buildings.js';
import {Mesher} from './mesher.js';
import {rng,pick,clamp,lerp,TAU,angDiff,MOBILE} from './util.js';

const CAR_MODELS=['NormalCar1','NormalCar2','SUV','SportsCar','SportsCar2','Taxi','Cop'];
const carMeshes={};const tmpM=new THREE.Matrix4(),tmpQ=new THREE.Quaternion(),tmpV=new THREE.Vector3(),ONE=new THREE.Vector3(1,1,1),UP=new THREE.Vector3(0,1,0);
function ensureMeshes(cap){for(const m of CAR_MODELS){if(carMeshes[m])continue;const im=new THREE.InstancedMesh(MODELS[m],carMat,cap);im.castShadow=true;im.frustumCulled=false;im.count=0;scene.add(im);carMeshes[m]=im}}

/* ----- Avenues : graphe de carrefours ----- */
const cars=[];
function nodePos(i,j){return{x:XL[i],z:ZL[j]}}
function neighbors(i,j){const n=[];if(i>0)n.push([i-1,j]);if(i<XL.length-1)n.push([i+1,j]);if(j>0)n.push([i,j-1]);if(j<ZL.length-1)n.push([i,j+1]);return n}
export function initTraffic(){const N=MOBILE?60:140;ensureMeshes(N+80);const r=rng(5);
 for(let k=0;k<N;k++){const i=Math.floor(r()*XL.length),j=Math.floor(r()*ZL.length),nb=pick(r,neighbors(i,j));
  cars.push({m:pick(r,CAR_MODELS.slice(0,6)),a:[i,j],b:nb,t:r(),lane:r()<.5?1.9:5.4,v:10+r()*6,cur:0,kind:'ave'})}
}
/* ----- Voitures dans les quartiers (sur les tuiles de route) ----- */
const zoneCars=new Map();
export function refreshZoneCars(z){const list=[];const r=rng(z.n*31+z.b.length);const roads=[];for(let k=0;k<z.n*z.n;k++)if(z.tiles[k]===T.ROAD)roads.push(k);
 const n=Math.min(MOBILE?3:7,Math.floor(roads.length/10));for(let i=0;i<n;i++){const k=pick(r,roads);list.push({z,m:pick(r,CAR_MODELS.slice(0,6)),x:k%z.n,y:Math.floor(k/z.n),dir:Math.floor(r()*4),t:0,v:6+r()*3})}
 zoneCars.set(z.id,list)}
const D4=[[0,-1],[1,0],[0,1],[-1,0]];
function stepZoneCar(c){const z=c.z;const opts=[];for(let d=0;d<4;d++){if(d===(c.dir+2)%4)continue;const nx=c.x+D4[d][0],ny=c.y+D4[d][1];if(z.tile(nx,ny)===T.ROAD)opts.push(d)}
 if(!opts.length){c.dir=(c.dir+2)%4;return}c.dir=opts.includes(c.dir)&&Math.random()<.6?c.dir:opts[Math.floor(Math.random()*opts.length)];c.x+=D4[c.dir][0];c.y+=D4[c.dir][1]}

/* ----- Voiture du joueur ----- */
export const drive={on:false,obj:null,v:0,yaw:0,model:'SportsCar'};
export function makePlayerCar(model){const g=new THREE.Group();const m=new THREE.Mesh(MODELS[model],carMat);m.castShadow=true;g.add(m);scene.add(g);return g}

/* ----- Train ----- */
export const train={x:RAIL.x0+120,v:0,dir:1,stop:0,state:'run',group:null,len:0,next:1,riders:new Set()};
export function initTrain(){const g=new THREE.Group();const parts=[['HighSpeed_Front',0],['HighSpeed_Wagon',1],['HighSpeed_Wagon',2],['HighSpeed_Wagon',3],['HighSpeed_Front',4]];let x=0;
 const L=11.2;parts.forEach(([m,i])=>{const o=new THREE.Mesh(MODELS[m],modelMat);o.castShadow=true;o.position.x=-i*L-(i===4?0:0);if(i===4){o.rotation.y=Math.PI;o.position.x=-i*L-1}g.add(o)});
 train.len=4*L+6;train.group=g;g.position.set(train.x,0,RAIL.z);scene.add(g);train.x=RAIL.stations[0].x+train.len/2;train.next=1;train.dir=1}
function stationAhead(){const st=RAIL.stations;return st[train.next]}
function updTrain(dt){const s=stationAhead(),stopX=s.x+train.dir*train.len/2-train.dir*0,d=(stopX-train.x)*train.dir;
 if(train.state==='stop'){train.stop-=dt;train.v=0;if(train.stop<=0){train.state='run';const st=RAIL.stations;let n=train.next+train.dir;if(n<0||n>=st.length){train.x-=train.dir*train.len;train.dir*=-1;n=train.next+train.dir}train.next=n}}
 else{const vmax=d<120?Math.max(2,d*.35):34;train.v=Math.min(vmax,train.v+dt*3);train.x+=train.v*dt*train.dir;if(d<.5){train.state='stop';train.stop=14;train.atStation=s}}
 if(train.state==='run')train.atStation=null;
 train.group.position.set(train.x,0,RAIL.z);train.group.rotation.y=train.dir>0?0:Math.PI}

/* ----- Avion ----- */
let plane=null;const pl={t:0};
function buildPlane(){const M=new Mesher();const W=0xf4f6f8,B=0x2f6fb0;
 M.at(0,0,0,0,m=>{m.setMatrix(new THREE.Matrix4().makeRotationZ(-Math.PI/2));m.cyl(0,-16,0,2,32,{seg:14,col:W});m.cone(0,16,0,2,4,{seg:14,col:W});m.setMatrix(null)});
 M.at(0,0,0,0,m=>{m.setMatrix(new THREE.Matrix4().makeRotationZ(Math.PI/2));m.cone(0,16,0,2,3.5,{seg:14,col:W});m.setMatrix(null)});
 M.box(-1,-.6,0,6,.35,34,{col:W});M.box(-14,.4,0,3,.25,11,{col:W});M.box(-14.5,0,0,3.2,6,.3,{col:B});M.box(0,-1.6,6,4,1.6,1.6,{col:0xcccccc});M.box(0,-1.6,-6,4,1.6,1.6,{col:0xcccccc});
 for(let i=0;i<14;i++)M.box(-10+i*1.6,.5,0,.5,.4,4.02,{col:0x223344});M.box(0,-.2,0,30,.4,4.06,{col:B});
 plane=new THREE.Mesh(M.geometry(),new THREE.MeshStandardMaterial({vertexColors:true,roughness:.4,metalness:.2}));plane.castShadow=true;scene.add(plane)}
function updPlane(dt){pl.t=(pl.t+dt/150)%1;const t=pl.t,{x:ax,z:az}=AIRPORT;let x,y,z,yaw,pitch=0,roll=0;
 if(t<.12){const k=t/.12;x=ax+200-k*k*420;z=az;y=k<.6?0:(k-.6)/.4*40;yaw=Math.PI;pitch=k>.6?.15:0}
 else if(t<.88){const k=(t-.12)/.76,a=k*TAU,R=1500;const cx=ax-220,cz=az-1500;x=cx+Math.cos(a+Math.PI/2)*R*1.2;z=cz+Math.sin(a+Math.PI/2)*R;y=40+Math.sin(k*Math.PI)*320;
  const dx=-Math.sin(a+Math.PI/2)*1.2,dz=Math.cos(a+Math.PI/2);yaw=Math.atan2(dz,-dx)+Math.PI;roll=.25}
 else{const k=(t-.88)/.12;x=ax+700-k*900;z=az;y=Math.max(0,40*(1-k*1.15));yaw=Math.PI;pitch=-.05}
 plane.position.set(x,y+4,z);plane.rotation.set(0,yaw,0);plane.rotateZ(pitch);plane.rotateX(roll)}

/* ----- Mise à jour ----- */
export function updTraffic(dt,cam){
 const counts={};for(const m of CAR_MODELS)counts[m]=0;
 const put=(m,x,y,z,yaw)=>{const im=carMeshes[m];const i=counts[m]++;if(i>=im.instanceMatrix.count)return;tmpQ.setFromAxisAngle(UP,yaw);tmpV.set(x,y,z);tmpM.compose(tmpV,tmpQ,ONE);im.setMatrixAt(i,tmpM)};
 for(const c of cars){const A=nodePos(...c.a),Bp=nodePos(...c.b),L=Math.hypot(Bp.x-A.x,Bp.z-A.z);c.t+=c.v*dt/L;
  if(c.t>=1){c.t-=1;const nb=neighbors(...c.b).filter(n=>!(n[0]===c.a[0]&&n[1]===c.a[1]));c.a=c.b;c.b=nb.length?nb[Math.floor(Math.random()*nb.length)]:c.a;continue}
  const hx=(Bp.x-A.x)/L,hz=(Bp.z-A.z)/L,px=-hz,pz=hx,ease=c.t;
  const x=lerp(A.x,Bp.x,ease)+px*c.lane,z=lerp(A.z,Bp.z,ease)+pz*c.lane;if(Math.abs(x-cam.x)>900||Math.abs(z-cam.z)>900)continue;put(c.m,x,0,z,Math.atan2(hx,hz))}
 for(const [id,list] of zoneCars){const z=list[0]?.z;if(!z||Math.abs(z.ox-cam.x)>700||Math.abs(z.oz-cam.z)>700)continue;
  for(const c of list){c.t+=c.v*dt/TILE;const [dx,dy]=D4[c.dir];if(c.t>=1){c.t-=1;stepZoneCar(c)}const [ex,ey]=D4[c.dir];
   const cx=z.ox+(c.x+.5)*TILE+ex*(c.t-.5)*TILE,cz=z.oz+(c.y+.5)*TILE+ey*(c.t-.5)*TILE;put(c.m,cx-ey*1.5,0,cz+ex*1.5,Math.atan2(ex,ey))}}
 for(const m of CAR_MODELS){const im=carMeshes[m];im.count=Math.min(counts[m],im.instanceMatrix.count);im.instanceMatrix.needsUpdate=true}
 updTrain(dt);if(!plane)buildPlane();updPlane(dt);
}
