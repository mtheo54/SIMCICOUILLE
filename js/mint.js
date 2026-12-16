/* mint.js — bâtiments 3D détaillés (modèles CC0 de mint.gg : ~12 k triangles, matériau PBR complet
   avec textures de couleur, de relief et de métal/rugosité).
   L'index (noms, tailles, vignettes) est chargé au démarrage ; chaque modèle n'est téléchargé
   que lorsqu'un bâtiment de ce type apparaît (quartier, fantôme de placement). */
import * as THREE from '../vendor/three.module.min.js';
import {TYPES,STATS} from './buildings.js';
import {Q} from './render.js';
import {MeshoptDecoder} from '../vendor/meshopt_decoder.mjs';

export const MINT=new Map();
export async function loadMintIndex(){
 try{const j=await (await fetch('assets/mint/index.json')).json();
  for(const m of j.models){if(TYPES.some(t=>t.id===m.id))continue;MINT.set(m.slug,m);
   TYPES.push({id:m.id,name:m.n,cat:m.cat,w:m.w,d:m.d,desc:'Modèle 3D détaillé · environ '+Math.round(m.h)+' m de haut',prem:false,mint:m.slug,h:m.h,th:m.th});
   const fl=Math.max(1,Math.round(m.h/3.4)),ar=m.w*m.d;
   STATS[m.id]=m.cat==='res'?(m.h>19?[Math.round(fl*ar*3),0]:[5,0]):m.cat==='com'?[0,ar>6?60:8]:m.cat==='off'?[0,Math.round(fl*ar*6)]
    :m.cat==='sky'?(/apartment|panel|hong-kong/.test(m.slug)?[Math.round(fl*ar*2.5),20]:[0,Math.round(Math.min(fl*ar*4,6000))]):m.cat==='mon'?[0,40]:m.cat==='ind'?[0,ar*8]:[0,30]}
 }catch(e){console.warn('Bâtiments 3D indisponibles',e)}}

// <slug>.json : géométrie compressée meshoptimizer (positions 14 bits, UV 12 bits, indices) puis gzip, en base64.
// Textures : <slug>.col.webp (couleur, 1024 px) ; relief (1024 px) et métal / rugosité (256 px) intégrés au .json
async function unz(b64){const st=atob(b64),b=new Uint8Array(st.length);for(let i=0;i<st.length;i++)b[i]=st.charCodeAt(i);
 if(b[0]===0x1f&&b[1]===0x8b){if(typeof DecompressionStream==='undefined')throw new Error('gzip non pris en charge');
  return new Uint8Array(await new Response(new Blob([b]).stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer())}return b}
export function texture(url,srgb){return new Promise(ok=>{const img=new Image();img.decoding='async';img.onload=()=>{const t=new THREE.Texture(img);t.flipY=false;if(srgb)t.colorSpace=THREE.SRGBColorSpace;
 t.anisotropy=Q.tier==='haute'?8:4;t.needsUpdate=true;ok(t)};img.onerror=()=>ok(null);img.src=url})}
/* géométrie décodée : centrée en x / z, posée sur y = 0, à l'échelle j.scale */
export async function geoFrom(j){await MeshoptDecoder.ready;
  const B=await unz(j.gz),nv=j.nv;let o=0;const seg=k=>{const s=B.subarray(o,o+j.len[k]);o+=j.len[k];return s};
  const P=new Uint16Array(nv*4);MeshoptDecoder.decodeVertexBuffer(new Uint8Array(P.buffer),nv,8,seg(0));seg(1);
  const U=new Uint16Array(nv*2);MeshoptDecoder.decodeVertexBuffer(new Uint8Array(U.buffer),nv,4,seg(2));
  const I=j.iw===2?new Uint16Array(j.ni):new Uint32Array(j.ni);MeshoptDecoder.decodeIndexBuffer(new Uint8Array(I.buffer),j.ni,j.iw,seg(3));
  const pos=new Float32Array(nv*3),uv=new Float32Array(nv*2),s=j.scale,cx=(j.min[0]+j.max[0])/2,cz=(j.min[2]+j.max[2])/2,ex=[0,1,2].map(c=>(j.max[c]-j.min[c])/j.qp);
  for(let i=0;i<nv;i++){pos[i*3]=(j.min[0]+P[i*4]*ex[0]-cx)*s;pos[i*3+1]=P[i*4+1]*ex[1]*s;pos[i*3+2]=(j.min[2]+P[i*4+2]*ex[2]-cz)*s}
  for(let i=0;i<nv*2;i++)uv[i]=U[i]/j.qu;
  const geo=new THREE.BufferGeometry();geo.setAttribute('position',new THREE.BufferAttribute(pos,3));geo.setAttribute('uv',new THREE.BufferAttribute(uv,2));geo.setIndex(new THREE.BufferAttribute(I,1));
  geo.computeVertexNormals();geo.computeBoundingSphere();return geo}
/* empreinte au sol réelle du modèle (murs entre 0,3 et 2,6 m de haut + intérieur fermé), grille de 0,5 m :
   les collisions suivent la vraie forme du bâtiment (arcades, piliers, cours) au lieu d'une boîte */
export function footprint(geo,res=.5,y0=.3,y1=2.6){const p=geo.attributes.position.array,ix=geo.index?geo.index.array:null,n=ix?ix.length:p.length/3;
 let mnx=1e9,mnz=1e9,mxx=-1e9,mxz=-1e9;for(let i=0;i<p.length;i+=3){if(p[i+1]>y1)continue;mnx=Math.min(mnx,p[i]);mxx=Math.max(mxx,p[i]);mnz=Math.min(mnz,p[i+2]);mxz=Math.max(mxz,p[i+2])}
 if(mnx>mxx)return null;mnx-=res*2;mnz-=res*2;const nx=Math.ceil((mxx-mnx)/res)+3,nz=Math.ceil((mxz-mnz)/res)+3,c=new Uint8Array(nx*nz);
 const mark=(x,y,z)=>{if(y<y0||y>y1)return;const i=Math.floor((x-mnx)/res),k=Math.floor((z-mnz)/res);if(i>=0&&k>=0&&i<nx&&k<nz)c[k*nx+i]=1};
 for(let t=0;t<n;t+=3){const a=(ix?ix[t]:t)*3,b=(ix?ix[t+1]:t+1)*3,d=(ix?ix[t+2]:t+2)*3;
  const ya=p[a+1],yb=p[b+1],yd=p[d+1];if(Math.max(ya,yb,yd)<y0||Math.min(ya,yb,yd)>y1)continue;
  const L=Math.max(Math.hypot(p[a]-p[b],ya-yb,p[a+2]-p[b+2]),Math.hypot(p[a]-p[d],ya-yd,p[a+2]-p[d+2]),Math.hypot(p[b]-p[d],yb-yd,p[b+2]-p[d+2])),m=Math.min(60,Math.ceil(L/(res*.7)));
  for(let u=0;u<=m;u++)for(let v=0;v<=m-u;v++){const w=m-u-v;mark((p[a]*u+p[b]*v+p[d]*w)/m,(ya*u+yb*v+yd*w)/m,(p[a+2]*u+p[b+2]*v+p[d+2]*w)/m)}}
 // tout ce qui n'est pas atteignable depuis l'extérieur est l'intérieur du bâtiment : plein
 const out=new Uint8Array(nx*nz),st=[0];out[0]=1;while(st.length){const q=st.pop(),i=q%nx,k=(q-i)/nx;for(const [di,dk] of [[1,0],[-1,0],[0,1],[0,-1]]){const a=i+di,b=k+dk;if(a<0||b<0||a>=nx||b>=nz)continue;const r=b*nx+a;if(!out[r]&&!c[r]){out[r]=1;st.push(r)}}}
 for(let i=0;i<c.length;i++)c[i]=out[i]?0:1;return{x0:mnx,z0:mnz,res,nx,nz,c,r:Math.max(-mnx,mxx,-mnz,mxz)}}
const done=new Map(),pending=new Map();
export const mintNow=slug=>done.get(slug)||null;
export function mintModel(slug){if(done.has(slug))return Promise.resolve(done.get(slug));if(pending.has(slug))return pending.get(slug);
 const m=MINT.get(slug);if(!m)return Promise.resolve(null);
 // sur les petites configurations, seule la texture de couleur est chargée
 const rich=Q.tier==='haute'||Q.tier==='equilibre',base='assets/mint/'+slug;
 const p=Promise.all([fetch(base+'.json').then(r=>r.json()),MeshoptDecoder.ready,texture(base+'.col.webp',true)])
 .then(async([j,_,map])=>{const [mr,nrm]=await Promise.all([rich&&j.mr?texture(j.mr):null,rich&&j.nrm?texture(j.nrm):null]);
  const geo=await geoFrom(j);const fp=footprint(geo);
  // matériau PBR complet (comme le modèle d'origine) : les vitres métalliques reflètent le ciel, la normal map donne le relief des pierres et des briques.
  // glTF : l'axe vert de la normal map est inversé par rapport à three.js quand il n'y a pas de tangentes
  const mat=new THREE.MeshStandardMaterial({map,normalMap:nrm,normalScale:new THREE.Vector2(1,-1),roughnessMap:mr,metalnessMap:mr,roughness:mr?1:.85,metalness:mr?1:0,envMapIntensity:1});
  const ghost=new THREE.MeshStandardMaterial({map,transparent:true,opacity:.72,roughness:.6,emissive:0x2a6a3a,emissiveIntensity:.35});
  const o2={geo,mat,ghost,h:m.h,fp};done.set(slug,o2);pending.delete(slug);return o2})
  .catch(e=>{console.warn('Modèle 3D',slug,e);pending.delete(slug);return null});
 pending.set(slug,p);return p}
