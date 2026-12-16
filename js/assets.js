/* assets.js — chargement des modèles CC0 (Quaternius) convertis en paquets binaires,
   et calque d'instances : des milliers d'arbres, rochers, voitures garées en quelques appels de dessin. */
import * as THREE from 'three';
import {scene} from './render.js';

export const MODELS={};      // nom -> BufferGeometry
export const windU={value:0};
const packs=['nature','cars','props','train'];
/* hauteur réaliste (m) des modèles de nature, pour une échelle 1 */
const TARGET=[[/^PalmTree/,11],[/^PineTree/,13],[/^CommonTree/,10],[/^BirchTree/,12],[/^Willow/,10],[/^Bush/,1.4],[/^Rock/,1.3],[/^Grass_Short/,.25],[/^Grass/,.7],[/^Flowers/,.5],[/^Plant/,.6],[/^Wheat/,1.1],[/^Corn/,2.1],[/^Lilypad/,.12],[/^TreeStump/,.7],[/^WoodLog/,.6]];
export async function loadAssets(onProgress){
 let done=0;
 await Promise.all(packs.map(async p=>{
  const js=await (await fetch(`assets/${p}.json`)).json();const bin=atob(js.b64),u8=new Uint8Array(bin.length);for(let i=0;i<bin.length;i++)u8[i]=bin.charCodeAt(i);const buf=u8.buffer;
  const dv=new DataView(buf),n=dv.getUint32(0,true),idx=JSON.parse(new TextDecoder().decode(new Uint8Array(buf,4,n)));
  const base=4+n;
  for(const [k,e] of Object.entries(idx)){let o=base+e.off;const al=x=>(x+3)&~3;
   const pos=new Float32Array(buf,o,e.nv*3);o+=al(e.nv*12);const nrm=new Int8Array(buf,o,e.nv*4);o+=al(e.nv*4);const col=new Uint8Array(buf,o,e.nv*4);o+=al(e.nv*4);
   const ind=e.big?new Uint32Array(buf,o,e.ni):new Uint16Array(buf,o,e.ni);
   const g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.BufferAttribute(pos,3));g.setAttribute('normal',new THREE.BufferAttribute(nrm,4,true));
   // couleurs : sRGB stockées -> linéaires
   const lc=new Float32Array(e.nv*3);for(let i=0;i<e.nv;i++)for(let j=0;j<3;j++){const v=col[i*4+j]/255;lc[i*3+j]=v<.04045?v/12.92:Math.pow((v+.055)/1.055,2.4)}
   g.setAttribute('color',new THREE.BufferAttribute(lc,3));g.setIndex(new THREE.BufferAttribute(ind,1));
   if(p==='nature'){const H=e.max[1]||1,tgt=TARGET.find(([re])=>re.test(k));if(tgt){const f=tgt[1]/H;g.scale(f,f,f);e.max=e.max.map(v=>v*f);e.min=e.min.map(v=>v*f)}}
   g.userData={min:e.min,max:e.max,pack:p};g.computeBoundingSphere();MODELS[k]=g}
  onProgress&&onProgress(++done/packs.length)}));
}

/* Matériau des modèles : couleurs par sommet, feuillage qui ondule au vent */
export const modelMat=new THREE.MeshStandardMaterial({vertexColors:true,roughness:.82,metalness:0});
modelMat.onBeforeCompile=sh=>{sh.uniforms.wind=windU;
 sh.vertexShader=sh.vertexShader.replace('#include <common>','#include <common>\nuniform float wind;')
  .replace('#include <begin_vertex>',`#include <begin_vertex>
  #ifdef USE_INSTANCING
  {vec4 wp=instanceMatrix*vec4(0.,0.,0.,1.);float k=max(position.y-.8,0.)*.045;transformed.x+=sin(wind*1.3+wp.x*.11+wp.z*.07)*k;transformed.z+=cos(wind*1.1+wp.z*.13)*k*.6;}
  #endif`)};
export const carMat=new THREE.MeshStandardMaterial({vertexColors:true,roughness:.35,metalness:.2});

/* Calque d'instances : sources nommées (quartiers, nature…) -> InstancedMesh par modèle */
const sources=new Map();let dirty=false;const meshes=new Map();
const tmpM=new THREE.Matrix4(),tmpQ=new THREE.Quaternion(),tmpV=new THREE.Vector3(),tmpS=new THREE.Vector3(),UP=new THREE.Vector3(0,1,0);
/* list : [{m,x,y,z,r,s}] en coordonnées monde */
export function setProps(key,list){if(list&&list.length)sources.set(key,list);else sources.delete(key);dirty=true}
export function flushProps(){if(!dirty)return;dirty=false;
 const by=new Map();for(const list of sources.values())for(const p of list){if(!MODELS[p.m])continue;let a=by.get(p.m);if(!a)by.set(p.m,a=[]);a.push(p)}
 for(const [m,im] of meshes)if(!by.has(m)){im.count=0}
 for(const [m,list] of by){let im=meshes.get(m);
  if(!im||im.instanceMatrix.count<list.length){if(im){scene.remove(im);im.dispose()}const cap=Math.ceil(list.length*1.3)+8;
   im=new THREE.InstancedMesh(MODELS[m],MODELS[m].userData.pack==='cars'?carMat:modelMat,cap);im.castShadow=true;im.receiveShadow=!/Grass|Flowers|Plant/.test(m);im.frustumCulled=false;meshes.set(m,im);scene.add(im)}
  for(let i=0;i<list.length;i++){const p=list[i];tmpV.set(p.x,p.y||0,p.z);tmpQ.setFromAxisAngle(UP,p.r||0);const s=p.s||1;tmpS.set(s,s,s);tmpM.compose(tmpV,tmpQ,tmpS);im.setMatrixAt(i,tmpM)}
  im.count=list.length;im.instanceMatrix.needsUpdate=true}
}
export function propMeshes(){return meshes}
