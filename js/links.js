/* links.js — liaisons entre les quartiers : routes et chemins tracés librement par les membres
   HORS des carrés (seuls routes et chemins y sont permis). Rendu, hauteur au sol, ponts au-dessus de l'eau. */
import * as THREE from '../vendor/three.module.min.js';
import {scene} from './render.js';
import {buildRoadMeshes,samplePts,ROAD_TYPES} from './roads.js';
import {roadH,setNatureFilter,groundAt} from './world.js';
import {S} from './data.js';

const group=new THREE.Group();scene.add(group);
const cells=new Map();const CS=4,key=(x,z)=>Math.floor(x/CS)*65536+Math.floor(z/CS);
export const linkList=()=>S.links||(S.links=[]);
export function buildLinks(){
 while(group.children.length){const m=group.children.pop();m.geometry.dispose()}
 cells.clear();const L=linkList();
 if(L.length){for(const m of buildRoadMeshes(L,roadH,{caps:true})){m.castShadow=false;group.add(m)}
  // piles sous les ponts
  const M=[];for(const r of L){const w=r.w||(ROAD_TYPES[r.t]||ROAD_TYPES.rue).w,hw=w/2;let last=-99;
   for(const p of samplePts(r,1.5)){const y=roadH(p.x,p.z);for(let o=-hw;o<=hw;o+=1.5){const x=p.x-p.tz*o,z=p.z+p.tx*o,k=key(x,z),v=cells.get(k);if(v==null||y>v)cells.set(k,y)}
    if(p.s-last>18&&y-.08>roadGround(p.x,p.z)+2.4){last=p.s;M.push([p.x,p.z,y,roadGround(p.x,p.z)])}}}
  if(M.length){const geo=new THREE.CylinderGeometry(.7,.9,1,8).translate(0,.5,0),mat=new THREE.MeshStandardMaterial({color:0xb8b2a6,roughness:.85}),im=new THREE.InstancedMesh(geo,mat,M.length),m4=new THREE.Matrix4();
   M.forEach(([x,z,y,g],i)=>{m4.makeScale(1,y-g+2,1).setPosition(x,g-2,z);im.setMatrixAt(i,m4)});im.castShadow=true;group.add(im)}}
 setNatureFilter(L.length?(x,z)=>cells.has(key(x,z))||cells.has(key(x+3,z))||cells.has(key(x-3,z))||cells.has(key(x,z+3))||cells.has(key(x,z-3)):null)}
const roadGround=groundAt;
/* hauteur du tablier si (x,z) est sur une liaison, sinon null */
export function onLink(x,z){const v=cells.get(key(x,z));return v==null?null:v}
/* index de la liaison la plus proche sous le point (ou -1) */
export function linkAt(x,z){let best=-1,bd=1e9;linkList().forEach((r,i)=>{const hw=(r.w||ROAD_TYPES[r.t].w)/2;for(const p of samplePts(r,2)){const d=Math.hypot(p.x-x,p.z-z);if(d<hw+.8&&d<bd){bd=d;best=i}}});return best}
