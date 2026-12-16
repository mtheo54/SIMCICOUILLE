/* mint.js — bâtiments 3D détaillés (modèles CC0 de mint.gg, allégés : 4,5 à 11 k triangles, texture 512 à 1024 px,
   géométrie quantifiée et compressée gzip (en base64) dans <slug>.json, texture dans <slug>.jpg).
   L'index (noms, tailles, vignettes) est chargé au démarrage ; chaque modèle n'est téléchargé
   que lorsqu'un bâtiment de ce type apparaît (quartier, fantôme de placement). */
import * as THREE from '../vendor/three.module.min.js';
import {TYPES,STATS} from './buildings.js';

export const MINT=new Map();
export async function loadMintIndex(){
 try{const j=await (await fetch('assets/mint/index.json')).json();
  for(const m of j.models){if(TYPES.some(t=>t.id===m.id))continue;MINT.set(m.slug,m);
   TYPES.push({id:m.id,name:m.n,cat:m.cat,w:m.w,d:m.d,desc:'Modèle 3D détaillé · environ '+Math.round(m.h)+' m de haut',prem:false,mint:m.slug,h:m.h,th:m.th});
   const fl=Math.max(1,Math.round(m.h/3.4)),ar=m.w*m.d;
   STATS[m.id]=m.cat==='res'?(m.h>19?[Math.round(fl*ar*3),0]:[5,0]):m.cat==='com'?[0,ar>6?60:8]:m.cat==='off'?[0,Math.round(fl*ar*6)]
    :m.cat==='sky'?(/apartment|panel|hong-kong/.test(m.slug)?[Math.round(fl*ar*2.5),20]:[0,Math.round(Math.min(fl*ar*4,6000))]):m.cat==='mon'?[0,40]:m.cat==='ind'?[0,ar*8]:[0,30]}
 }catch(e){console.warn('Bâtiments 3D indisponibles',e)}}

// <slug>.json {gz: base64} : positions u16 ×3, normales i8 ×3, UV u16 ×2, indices u16 (gzip, ou brut si le serveur l'a déjà décompressé)
async function bytes(url){const j=await (await fetch(url)).json(),s=atob(j.gz),b=new Uint8Array(s.length);for(let i=0;i<s.length;i++)b[i]=s.charCodeAt(i);
 if(b[0]===0x1f&&b[1]===0x8b){if(typeof DecompressionStream==='undefined')throw new Error('gzip non pris en charge');
  return new Uint8Array(await new Response(new Blob([b]).stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer())}return b}
const done=new Map(),pending=new Map();
export const mintNow=slug=>done.get(slug)||null;
export function mintModel(slug){if(done.has(slug))return Promise.resolve(done.get(slug));if(pending.has(slug))return pending.get(slug);
 const j=MINT.get(slug);if(!j)return Promise.resolve(null);
 const p=Promise.all([bytes('assets/mint/'+slug+'.json'),new Promise((ok,ko)=>{const img=new Image();img.onload=()=>ok(img);img.onerror=ko;img.src='assets/mint/'+slug+'.jpg'})]).then(([B,img])=>{
  const nv=j.nv,sl=(a,n,C)=>new C(B.slice(a,a+n*C.BYTES_PER_ELEMENT).buffer);
  const Q=sl(0,nv*3,Uint16Array),N=sl(nv*6,nv*3,Int8Array),U=sl(nv*9,nv*2,Uint16Array),I=sl(nv*13,j.tris*3,Uint16Array);
  const pos=new Float32Array(nv*3),s=j.scale,cx=(j.min[0]+j.max[0])/2,cz=(j.min[2]+j.max[2])/2;
  for(let i=0;i<nv;i++){const x=j.min[0]+Q[i*3]/65535*(j.max[0]-j.min[0]),y=j.min[1]+Q[i*3+1]/65535*(j.max[1]-j.min[1]),z=j.min[2]+Q[i*3+2]/65535*(j.max[2]-j.min[2]);
   pos[i*3]=(x-cx)*s;pos[i*3+1]=(y-j.min[1])*s;pos[i*3+2]=(z-cz)*s}
  const geo=new THREE.BufferGeometry();geo.setAttribute('position',new THREE.BufferAttribute(pos,3));geo.setAttribute('normal',new THREE.BufferAttribute(N,3,true));
  geo.setAttribute('uv',new THREE.BufferAttribute(U,2,true));geo.setIndex(new THREE.BufferAttribute(I,1));geo.computeBoundingSphere();
  const tex=new THREE.Texture(img);tex.flipY=false;tex.colorSpace=THREE.SRGBColorSpace;tex.anisotropy=j.h>60?8:4;tex.needsUpdate=true;
  const mat=new THREE.MeshStandardMaterial({map:tex,roughness:.85,metalness:0});
  const ghost=new THREE.MeshStandardMaterial({map:tex,transparent:true,opacity:.72,roughness:.6,emissive:0x2a6a3a,emissiveIntensity:.35});
  const o={geo,mat,ghost,h:j.h};done.set(slug,o);pending.delete(slug);return o})
  .catch(e=>{console.warn('Modèle 3D',slug,e);pending.delete(slug);return null});
 pending.set(slug,p);return p}
