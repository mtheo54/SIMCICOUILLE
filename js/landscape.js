/* landscape.js — la prison des expulsés, au sud, reliée à l'autoroute par une route de campagne. */
import * as THREE from '../vendor/three.module.min.js';
import {scene} from './render.js';
import {glowMat,colliders,PRISON_P,SITES,groundAt,gap,HW} from './world.js';
import {buildingMaterial} from './textures.js';
import {Mesher} from './mesher.js';
import {buildRoadMeshes} from './roads.js';

export const PRISON={x:PRISON_P.x,z:PRISON_P.z,w:70,d:56};
export const PRISON_ROAD=[];
export function buildPrison(){const {x,z,w,d}=PRISON,y=SITES.prison.y??groundAt(x,z),M=new Mesher(),N=new Mesher();PRISON.y=y;
 M.box(x,y-1,z,w+10,1.1,d+10,{col:0x9a958c,top:0xa8a298});
 const wall=(x0,z0,x1,z1)=>{M.box((x0+x1)/2,y,(z0+z1)/2,Math.abs(x1-x0)||1,6,Math.abs(z1-z0)||1,{c:14,col:0xc8c2b6,top:0xb0aaa0});colliders.push({x0:Math.min(x0,x1)-.5,x1:Math.max(x0,x1)+.5,z0:Math.min(z0,z1)-.5,z1:Math.max(z0,z1)+.5})};
 wall(x-w/2,z+d/2,x+w/2,z+d/2);wall(x-w/2,z-d/2,x-4,z-d/2);wall(x+4,z-d/2,x+w/2,z-d/2);wall(x-w/2,z-d/2,x-w/2,z+d/2);wall(x+w/2,z-d/2,x+w/2,z+d/2);
 M.box(x,y,z-d/2,8,5,.3,{c:12,col:0x6a7078});colliders.push({x0:x-4,x1:x+4,z0:z-d/2-.5,z1:z-d/2+.5,gate:true});
 for(const [a,b] of [[-1,-1],[1,-1],[-1,1],[1,1]]){const tx=x+a*w/2,tz=z+b*d/2;M.box(tx,y,tz,3,11,3,{c:14,col:0xb8b2a6});M.box(tx,y+11,tz,4.4,.4,4.4,{col:0x6a6a6a});M.box(tx,y+11.4,tz,4,2.2,4,{c:5,col:0x9ab0c0,top:0x555555});N.box(tx,y+13.7,tz,.5,.5,.5,{col:0xff4030})}
 M.box(x,y,z+d/2-10,w-14,8,12,{c:6,col:0xd8d2c8,t:11,top:0xaaaaaa});colliders.push({x0:x-(w-14)/2,x1:x+(w-14)/2,z0:z+d/2-16,z1:z+d/2-4});
 M.box(x+12,y,z+8,14,.06,10,{col:0xc0583a,top:0xc8603e});M.box(x+5,y,z+8,.15,3,.15,{col:0x666666});
 for(let i=0;i<3;i++)M.box(x-18+i*4,y,z+12,2,.5,.5,{col:0x8a6a48});
 const m=new THREE.Mesh(M.geometry(),buildingMaterial());m.castShadow=m.receiveShadow=true;scene.add(m);scene.add(new THREE.Mesh(N.geometry(),glowMat));
 // route : de l'autoroute, par le couloir entre les terrains, jusqu'au portail
 const gx=gap(5);let hz=HW.P[0];for(const p of HW.P)if(Math.abs(p.x-gx)<Math.abs(hz.x-gx))hz=p;
 PRISON_ROAD.push({t:'rue',a:[gx,hz.z+HW.w/2-1],b:[gx,3100],c:null},{t:'rue',a:[gx,3100],b:[x,z-d/2-6],c:[gx,z-d/2-60]});
 for(const r of buildRoadMeshes(PRISON_ROAD,(px,pz)=>groundAt(px,pz)+.05,{caps:true}))scene.add(r)}
export const inPrison=(px,pz)=>Math.abs(px-PRISON.x)<PRISON.w/2&&Math.abs(pz-PRISON.z)<PRISON.d/2;
