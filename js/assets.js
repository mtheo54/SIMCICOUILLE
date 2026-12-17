/* assets.js — chargement des modèles CC0 (Quaternius) convertis en paquets binaires,
   et calque d'instances : des milliers d'arbres, rochers, voitures garées en quelques appels de dessin. */
import * as THREE from '../vendor/three.module.min.js';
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

/* Version très simple d'un arbre (≈ 40 triangles) pour le lointain */
const LOD={};
function lodOf(name,far=0){const key=name+(far?'^':'');if(key in LOD)return LOD[key];const g=MODELS[name];if(!/Tree|Willow/.test(name)){return LOD[key]=null}
 const p=g.attributes.position,c=g.attributes.color,mn=g.userData.min,mx=g.userData.max,H=mx[1]-mn[1],W=Math.max(mx[0]-mn[0],mx[2]-mn[2]);
 const top=[0,0,0],bot=[0,0,0];let nt=0,nb=0;const ix=g.index,nT=(ix?ix.count:p.count)/3,A=new THREE.Vector3(),Bv=new THREE.Vector3(),Cv=new THREE.Vector3();
 for(let t=0;t<nT;t++){const i0=ix?ix.getX(t*3):t*3,i1=ix?ix.getX(t*3+1):t*3+1,i2=ix?ix.getX(t*3+2):t*3+2;A.fromBufferAttribute(p,i0);Bv.fromBufferAttribute(p,i1);Cv.fromBufferAttribute(p,i2);
  const y=(A.y+Bv.y+Cv.y)/3,ar=Bv.sub(A).cross(Cv.sub(A)).length()/2;const tgt=y>mn[1]+H*.45?top:bot;tgt[0]+=c.getX(i0)*ar;tgt[1]+=c.getY(i0)*ar;tgt[2]+=c.getZ(i0)*ar;if(tgt===top)nt+=ar;else nb+=ar}
 const tc=new THREE.Color(top[0]/nt||.2,top[1]/nt||.4,top[2]/nt||.15),bc=new THREE.Color(bot[0]/nb||.3,bot[1]/nb||.2,bot[2]/nb||.1);
 const parts=[];const add=(geo,col,m)=>{geo=geo.index?geo.toNonIndexed():geo;geo.applyMatrix4(m);const n=geo.attributes.position.count,cc=new Float32Array(n*3);for(let i=0;i<n;i++){cc[i*3]=col.r;cc[i*3+1]=col.g;cc[i*3+2]=col.b}geo.setAttribute('color',new THREE.BufferAttribute(cc,3));geo.deleteAttribute('uv');parts.push(geo)};
 const M=(x,y,z,sx,sy,sz)=>new THREE.Matrix4().compose(new THREE.Vector3(x,y,z),new THREE.Quaternion(),new THREE.Vector3(sx,sy,sz));
 add(new THREE.CylinderGeometry(.5,.6,1,5,1,true),bc,M(0,mn[1]+H*.2,0,W*.09,H*.4,W*.09));
 if(far){if(/Pine/.test(name))add(new THREE.ConeGeometry(.5,1,6,1,true),tc,M(0,mn[1]+H*.62,0,W*.95,H*.8,W*.95));else add(new THREE.IcosahedronGeometry(.5,0),tc,M(0,mn[1]+H*.64,0,W*.95,H*.62,W*.95))}
 else if(/Pine/.test(name)){add(new THREE.ConeGeometry(.5,.62,9),tc,M(0,mn[1]+H*.5,0,W*.95,H*.62,W*.95));add(new THREE.ConeGeometry(.5,.55,9),tc,M(0,mn[1]+H*.78,0,W*.7,H*.5,W*.7))}
 else{add(new THREE.IcosahedronGeometry(.5,1),tc,M(0,mn[1]+H*.64,0,W*.95,H*.62,W*.95));add(new THREE.IcosahedronGeometry(.5,0),tc.clone().multiplyScalar(.82),M(W*.12,mn[1]+H*.52,W*.1,W*.7,H*.42,W*.7))}
 const out=new THREE.BufferGeometry();let n=0;for(const q of parts)n+=q.attributes.position.count;const pos=new Float32Array(n*3),nrm=new Float32Array(n*3),col=new Float32Array(n*3);let o=0;
 for(const q of parts){pos.set(q.attributes.position.array,o*3);nrm.set(q.attributes.normal.array,o*3);col.set(q.attributes.color.array,o*3);o+=q.attributes.position.count}
 out.setAttribute('position',new THREE.BufferAttribute(pos,3));out.setAttribute('normal',new THREE.BufferAttribute(nrm,3));out.setAttribute('color',new THREE.BufferAttribute(col,3));return LOD[key]=out}
const SMALL=/^(Grass|Flowers|Plant|Bush|Lilypad|Wheat|Corn|TreeStump|WoodLog|TrafficCone)/;

/* Calque d'instances : sources nommées (quartiers, nature…) -> InstancedMesh par modèle.
   Près de la caméra : modèles détaillés ; plus loin : arbres simplifiés ; petits détails cachés au loin. */
const sources=new Map();let dirty=false;const meshes=new Map();const focus={x:0,z:0,fx:1e9,fz:1e9};
const tmpM=new THREE.Matrix4(),tmpQ=new THREE.Quaternion(),tmpV=new THREE.Vector3(),tmpS=new THREE.Vector3(),UP=new THREE.Vector3(0,1,0);
export const propCfg={near:400,far:4000};
/* list : [{m,x,y,z,r,s}] en coordonnées monde */
export function setProps(key,list){if(list&&list.length)sources.set(key,list);else sources.delete(key);dirty=true}
export function setFocus(x,z){focus.x=x;focus.z=z;if(Math.hypot(x-focus.fx,z-focus.fz)>propCfg.near*.2)dirty=true}
function meshFor(key,geo,n){let im=meshes.get(key);if(!im||im.instanceMatrix.count<n){if(im){scene.remove(im);im.dispose()}const cap=Math.ceil(n*1.3)+8;
  im=new THREE.InstancedMesh(geo,geo.userData.pack==='cars'?carMat:modelMat,cap);im.castShadow=!/[~^]/.test(key);im.receiveShadow=!/Grass|Flowers|Plant/.test(key);im.frustumCulled=true;meshes.set(key,im);scene.add(im)}return im}
/* Les instances sont rangées par cellules (petites cellules près de la caméra, grandes au loin) :
   chaque cellule a sa sphère englobante, donc tout ce qui est hors du champ de la caméra n'est pas dessiné. */
const CELL_N=240,CELL_F=1100;
export function flushProps(){if(!dirty)return;dirty=false;focus.fx=focus.x;focus.fz=focus.z;const N2=(propCfg.near*.5)**2,M2=(propCfg.near*1.6)**2,F2=propCfg.far**2,S2=(propCfg.near*.55)**2,B2=(propCfg.near*1.7)**2;
 const by=new Map();const push=(k,p)=>{let a=by.get(k);if(!a)by.set(k,a=[]);a.push(p)};
 for(const list of sources.values())for(const p of list){const geo=MODELS[p.m];if(!geo)continue;const d2=(p.x-focus.x)**2+(p.z-focus.z)**2;
  if(d2>F2)continue;if(SMALL.test(p.m)&&d2>S2)continue;const lod=lodOf(p.m);
  if(d2>N2&&lod){push(p.m+(d2>M2?'^':'~')+'@'+Math.floor(p.x/CELL_F)+','+Math.floor(p.z/CELL_F),p);continue}
  if(!lod&&d2>B2&&(geo.userData.max?.[1]-geo.userData.min?.[1]||0)<6)continue;// petits objets sans version simplifiée : cachés au-delà de la distance proche
  push(p.m+'@'+Math.floor(p.x/CELL_N)+','+Math.floor(p.z/CELL_N),p)}
 for(const [m,im] of meshes)if(!by.has(m)){im.count=0;im.visible=false}
 for(const [k,list] of by){const name=k.slice(0,k.indexOf('@')),lv=name.endsWith('~')?1:name.endsWith('^')?2:0,geo=lv?lodOf(name.slice(0,-1),lv===2):MODELS[name];const im=meshFor(k,geo,list.length);
  for(let i=0;i<list.length;i++){const p=list[i];tmpV.set(p.x,p.y||0,p.z);tmpQ.setFromAxisAngle(UP,p.r||0);const s=p.s||1;tmpS.set(s,s,s);tmpM.compose(tmpV,tmpQ,tmpS);im.setMatrixAt(i,tmpM)}
  im.count=list.length;im.visible=true;im.instanceMatrix.needsUpdate=true;im.boundingSphere=null;im.computeBoundingSphere()}
}
export function propMeshes(){return meshes}
