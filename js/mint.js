/* mint.js — bâtiments 3D détaillés (modèles CC0 de mint.gg, allégés : ~4 à 8 k triangles, texture 384 px).
   L'index (noms, tailles, vignettes) est chargé au démarrage ; chaque modèle n'est téléchargé
   que lorsqu'un bâtiment de ce type apparaît (quartier, fantôme de placement). */
import * as THREE from '../vendor/three.module.min.js';
import {TYPES,STATS} from './buildings.js';

export const MINT=new Map();
export async function loadMintIndex(){
 try{const j=await (await fetch('assets/mint/index.json')).json();
  for(const m of j.models){if(TYPES.some(t=>t.id===m.id))continue;MINT.set(m.slug,m);
   TYPES.push({id:m.id,name:m.n,cat:m.cat,w:m.w,d:m.d,desc:'Modèle 3D détaillé · environ '+Math.round(m.h)+' m de haut',prem:false,mint:m.slug,h:m.h,th:m.th});
   STATS[m.id]=m.cat==='res'?(m.h>19?[44,0]:[5,0]):m.cat==='com'?[0,m.w*m.d>6?60:8]:m.cat==='off'?[0,m.h>60?500:150]:[0,30]}
 }catch(e){console.warn('Bâtiments 3D indisponibles',e)}}

const b64=(s,C)=>{const b=atob(s),u=new Uint8Array(b.length);for(let i=0;i<b.length;i++)u[i]=b.charCodeAt(i);return new C(u.buffer)};
const done=new Map(),pending=new Map();
export const mintNow=slug=>done.get(slug)||null;
export function mintModel(slug){if(done.has(slug))return Promise.resolve(done.get(slug));if(pending.has(slug))return pending.get(slug);
 const p=fetch('assets/mint/'+slug+'.json').then(r=>r.json()).then(async j=>{
  const Q=b64(j.pos,Uint16Array),n=Q.length/3,pos=new Float32Array(Q.length),s=j.scale,cx=(j.min[0]+j.max[0])/2,cz=(j.min[2]+j.max[2])/2;
  for(let i=0;i<n;i++){const x=j.min[0]+Q[i*3]/65535*(j.max[0]-j.min[0]),y=j.min[1]+Q[i*3+1]/65535*(j.max[1]-j.min[1]),z=j.min[2]+Q[i*3+2]/65535*(j.max[2]-j.min[2]);
   pos[i*3]=(x-cx)*s;pos[i*3+1]=(y-j.min[1])*s;pos[i*3+2]=(z-cz)*s}
  const geo=new THREE.BufferGeometry();geo.setAttribute('position',new THREE.BufferAttribute(pos,3));geo.setAttribute('normal',new THREE.BufferAttribute(b64(j.nrm,Int8Array),3,true));
  geo.setAttribute('uv',new THREE.BufferAttribute(b64(j.uv,Uint16Array),2,true));geo.setIndex(new THREE.BufferAttribute(b64(j.idx,Uint16Array),1));geo.computeBoundingSphere();
  const img=new Image();img.src='data:image/jpeg;base64,'+j.tex;await img.decode();
  const tex=new THREE.Texture(img);tex.flipY=false;tex.colorSpace=THREE.SRGBColorSpace;tex.anisotropy=4;tex.needsUpdate=true;
  const mat=new THREE.MeshStandardMaterial({map:tex,roughness:.85,metalness:0});
  const ghost=new THREE.MeshStandardMaterial({map:tex,transparent:true,opacity:.72,roughness:.6,emissive:0x2a6a3a,emissiveIntensity:.35});
  const o={geo,mat,ghost,h:j.h};done.set(slug,o);pending.delete(slug);return o})
  .catch(e=>{console.warn('Modèle 3D',slug,e);pending.delete(slug);return null});
 pending.set(slug,p);return p}
