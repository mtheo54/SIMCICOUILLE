/* world.js — la carte : 9 x 9 terrains posés dans un grand paysage (7 km), relief varié (collines,
   montagnes au nord), lac à l'ouest, deux rivières, une seule autoroute au départ, la capitale au centre.
   Le relief est calculé une fois sur une grille ; les quartiers y découpent un trou et ont leur propre relief éditable. */
import * as THREE from '../vendor/three.module.min.js';
import {scene,Q} from './render.js';
import {grassTex} from './textures.js';
import {setProps} from './assets.js';
import {Mesher,V} from './mesher.js';
import {buildRoadMeshes} from './roads.js';
import {fbm,ridged,rng,clamp,smooth,lerp,canvas,TAU,pick} from './util.js';

/* ----- Grille des terrains ----- */
export const NS=9,SLOT=64,PITCH=608,CAP=[4,4],HALF=4608;
export const slotOrigin=(i,j)=>({x:(i-4)*PITCH-256,z:(j-4)*PITCH-256});
export const slotCenter=(i,j)=>({x:(i-4)*PITCH,z:(j-4)*PITCH});
export const gap=k=>(k-4)*PITCH-PITCH/2;              // axe du couloir avant la colonne/rangée k
export const REGION=4*PITCH+256;                   // demi-largeur de la zone des terrains
export const WATER_Y=-6;
export const LAKE={x:-3900,z:800,rx:540,rz:390};
export const AIRPORT={x:3650,z:-1300};
export const PRISON_P={x:0,z:3350};
/* emplacements réservés aux grands projets (aplanis) */
export const SITES={
 capitale:{x:0,z:0,hw:200,hd:200,blend:260,y:0},
 prison:{x:PRISON_P.x,z:PRISON_P.z,hw:55,hd:45,blend:90},
 aeroport:{x:AIRPORT.x,z:AIRPORT.z,hw:270,hd:150,blend:150},
 universite:{x:-3550,z:2100,hw:110,hd:90,blend:110},
 festival:{x:-1300,z:3450,hw:100,hd:80,blend:110},
 hopital:{x:-1500,z:-3250,hw:80,hd:60,blend:110},
 activites:{x:3500,z:1300,hw:120,hd:90,blend:110}};

/* ----- Rivières (amont -> aval), autoroute, voie ferrée ----- */
const RIV=[
 {w0:10,w1:26,pts:[[-2950,-4600],[-3100,-3800],[-3300,-3000],[-3200,-2200],[-3350,-1400],[-3250,-600],[-3550,200],[-3750,560]]},
 {w0:10,w1:30,pts:[[1100,-4600],[960,-3700],[915,-2900],[912,-2000],[910,-1200],[914,-400],[910,400],[912,1200],[908,2000],[930,2800],[1200,3600],[1550,4600]]}];
const HWPTS=[[-4650,-1000],[-4000,-520],[-3400,-160],[-2950,230],[-2500,300],[-1800,306],[-1000,302],[0,304],[1000,302],[1800,306],[2500,300],[2950,230],[3400,-60],[4000,-500],[4650,-900]];
export const RAILPTS=[[-4300,-950],[-3700,-560],[-3100,-340],[-2600,-306],[-1800,-304],[0,-304],[1800,-304],[2600,-306],[3100,-360],[3450,-700],[3600,-1000]];

/* ----- Relief de base ----- */
function raw(x,z){const r=Math.hypot(x,z),amp=lerp(12,64,smooth(200,1600,r))+smooth(2600,4300,r)*70;
 let h=(fbm(x*.0011+3.1,z*.0011+7.7,4)-.5)*2.4*amp+(fbm(x*.0042+11,z*.0042-4,3)-.5)*lerp(8,46,smooth(200,1300,r))+(fbm(x*.012,z*.012,2)-.5)*3;
 h+=smooth(700,2000,r)*Math.pow(ridged(x*.0016+2,z*.0016+9,4),2)*95;              // crêtes et plateaux
 h+=smooth(-2500,-3900,z)*(ridged(x*.0008,z*.0008,5)*520+60);                     // montagnes au nord
 h+=smooth(3200,4500,Math.max(Math.abs(x),z))*ridged(x*.0011+5,z*.0011,4)*180;     // collines au bord
 const reg=1-smooth(REGION,REGION+260,Math.max(Math.abs(x),Math.abs(z)));h=Math.max(h,lerp(-40,-2.5,reg));
 const ld=Math.hypot((x-LAKE.x)/LAKE.rx,(z-LAKE.z)/LAKE.rz);return lerp(-17,h,smooth(.75,1.25,ld))}
function base(x,z){let h=raw(x,z);
 for(const k in SITES){const s=SITES[k];if(s.y==null)s.y=Math.max(raw(s.x,s.z),WATER_Y+3);const d=Math.max(Math.abs(x-s.x)-s.hw,Math.abs(z-s.z)-s.hd,0);if(d<s.blend)h=lerp(s.y,h,smooth(0,s.blend,d))}
 return h}

/* ----- Tracés : échantillons réguliers d'une courbe ----- */
function curve(pts,step){const c=new THREE.CatmullRomCurve3(pts.map(([x,z])=>new THREE.Vector3(x,0,z)),false,'centripetal');const L=c.getLength(),n=Math.ceil(L/step),out=[];
 for(let i=0;i<=n;i++){const t=i/n,p=c.getPointAt(t),d=c.getTangentAt(t);const l=Math.hypot(d.x,d.z)||1;out.push({x:p.x,z:p.z,tx:d.x/l,tz:d.z/l,s:t*L,t})}return out}
export const RIVERS=RIV.map(r=>({...r,P:curve(r.pts,10)}));
export const HW={w:24,P:curve(HWPTS,8)};
export const RAIL={P:curve(RAILPTS,8),stations:[],on:false};
RAIL.stations=[['Gare Ouest',-2000],['Gare Centrale',0],['Gare de l’Aéroport',3420]].map(([n,x])=>{let i=0;RAIL.P.forEach((p,k)=>{if(Math.abs(p.x-x)<Math.abs(RAIL.P[i].x-x))i=k});const p=RAIL.P[i];return{n,i,x:p.x,z:p.z,s:p.s}});
function smoothProfile(y,win,pass=2){for(let p=0;p<pass;p++){const o=y.slice();for(let i=0;i<y.length;i++){let s=0,n=0;for(let k=-win;k<=win;k++){const j=i+k;if(j>=0&&j<y.length){s+=o[j];n++}}y[i]=s/n}}}
function gradeClamp(y,g){for(let i=1;i<y.length;i++)y[i]=clamp(y[i],y[i-1]-g,y[i-1]+g);for(let i=y.length-2;i>=0;i--)y[i]=clamp(y[i],y[i+1]-g,y[i+1]+g)}
function riverNear(x,z){let best={d:1e9};for(const R of RIVERS)for(const p of R.P){if(Math.abs(p.x-x)>200||Math.abs(p.z-z)>200)continue;const e=Math.hypot(p.x-x,p.z-z);if(e<best.d)best={d:e,p,R}}return best}
let profilesDone=false;
function profiles(){if(profilesDone)return;profilesDone=true;
 for(const R of RIVERS){let lv=base(R.P[0].x,R.P[0].z)-3;R.P.forEach((p,i)=>{p.w=lerp(R.w0,R.w1,i/(R.P.length-1));lv=Math.min(lv-.015,base(p.x,p.z)-2.6);p.lv=Math.max(lv,WATER_Y)})}
 for(const L of [HW,RAIL]){const y=L.P.map(p=>base(p.x,p.z));smoothProfile(y,L===HW?18:12);const br=L.P.map(p=>{const r=riverNear(p.x,p.z);return r.d<(r.p?.w||0)/2+30?r.p.lv+8:-1e9});
  y.forEach((v,i)=>{if(br[i]>v)y[i]=br[i]});gradeClamp(y,L===HW?.3:.22);L.P.forEach((p,i)=>{p.y=y[i];p.bridge=br[i]>-1e8})}}

/* ----- Grille de hauteurs ----- */
export const G={res:16,n:0,h:null};
function stamp(pts,rad,dArr,set){const r=G.res,n=G.n;for(const p of pts){const i0=Math.max(0,Math.floor((p.x-rad+HALF)/r)),i1=Math.min(n-1,Math.ceil((p.x+rad+HALF)/r)),j0=Math.max(0,Math.floor((p.z-rad+HALF)/r)),j1=Math.min(n-1,Math.ceil((p.z+rad+HALF)/r));
 for(let j=j0;j<=j1;j++)for(let i=i0;i<=i1;i++){const k=j*n+i,d=Math.hypot(i*r-HALF-p.x,j*r-HALF-p.z);if(d<rad&&d<dArr[k]){dArr[k]=d;set(k,p)}}}}
export function computeHeights(railOn){profiles();RAIL.on=railOn;G.res=Q.P.res||16;const r=G.res,n=G.n=Math.round(2*HALF/r)+1,N=n*n;
 G.h=new Float32Array(N);for(const k of ['dHw','yHw','dRv','lvRv','wRv','dRl','yRl'])G[k]=new Float32Array(N).fill(k[0]==='d'?1e9:0);
 stamp(HW.P,95,G.dHw,(k,p)=>G.yHw[k]=p.y);for(const R of RIVERS)stamp(R.P,R.w1/2+60,G.dRv,(k,p)=>{G.lvRv[k]=p.lv;G.wRv[k]=p.w});if(railOn)stamp(RAIL.P,60,G.dRl,(k,p)=>G.yRl[k]=p.y);
 for(let j=0;j<n;j++)for(let i=0;i<n;i++){const k=j*n+i,x=i*r-HALF,z=j*r-HALF;let h=base(x,z);
  const dr=G.dRv[k];if(dr<1e8){const w=G.wRv[k];h=lerp(Math.min(h,G.lvRv[k]-2.4),h,smooth(w*.45,w*.5+45,dr))}
  const nr=dr<G.wRv[k]*.5+14;
  if(G.dHw[k]<95&&!nr)h=lerp(G.yHw[k]-.05,h,smooth(HW.w/2+4,85,G.dHw[k]));
  if(G.dRl[k]<60&&!nr)h=lerp(G.yRl[k]-.05,h,smooth(6,50,G.dRl[k]));
  G.h[k]=Math.max(h,-17)}}
/* hauteur du sol (interpolée exactement comme le maillage) */
export function groundAt(x,z){const r=G.res,n=G.n,fx=clamp((x+HALF)/r,0,n-1.001),fz=clamp((z+HALF)/r,0,n-1.001),i=Math.floor(fx),j=Math.floor(fz),u=fx-i,v=fz-j,k=j*n+i,h=G.h;
 if(u+v<1)return h[k]+(h[k+1]-h[k])*u+(h[k+n]-h[k])*v;return h[k+n+1]+(h[k+n]-h[k+n+1])*(1-u)+(h[k+1]-h[k+n+1])*(1-v)}
export const gridK=(x,z)=>{const r=G.res,i=Math.round((x+HALF)/r),j=Math.round((z+HALF)/r);return(i<0||j<0||i>=G.n||j>=G.n)?-1:j*G.n+i};
/* tablier de l'autoroute / de la voie ferrée sous ce point (ponts compris) */
export function deckAt(x,z){const k=gridK(x,z);if(k<0)return null;if(G.dHw[k]<HW.w/2+1)return G.yHw[k]+.12;if(RAIL.on&&G.dRl[k]<5)return G.yRl[k]+.4;return null}
export function inRiver(x,z){const k=gridK(x,z);return k>=0&&G.dRv[k]<G.wRv[k]*.45}
/* hauteur d'une route posée hors quartier : suit le sol, passe en pont au-dessus de l'eau */
export function roadH(x,z){const k=gridK(x,z),g=groundAt(x,z);let h=Math.max(g,WATER_Y+1.2);if(k>=0&&G.dRv[k]<G.wRv[k]*.5+6)h=Math.max(h,G.lvRv[k]+2.2);return h+.08}
export const terrainMesh=()=>terrain;

/* ----- Matériaux ----- */
export const groundMat=new THREE.MeshStandardMaterial({map:grassTex,vertexColors:true,roughness:.95});
const wn=new THREE.Texture();fetch('vendor/waternormals.jpg').then(r=>r.blob()).then(b=>createImageBitmap(b)).then(im=>{wn.image=im;wn.needsUpdate=true}).catch(()=>{});wn.wrapS=wn.wrapT=THREE.RepeatWrapping;
export const waterT={value:0};
export const waterMat=new THREE.MeshStandardMaterial({color:0x2b5f72,roughness:.06,metalness:.15,normalMap:wn,normalScale:new THREE.Vector2(.45,.45),transparent:true,opacity:.9});
waterMat.onBeforeCompile=sh=>{sh.uniforms.wt=waterT;sh.vertexShader=sh.vertexShader.replace('#include <common>','#include <common>\nvarying vec3 vW;').replace('#include <worldpos_vertex>','#include <worldpos_vertex>\nvW=(modelMatrix*vec4(transformed,1.)).xyz;');
 sh.fragmentShader=sh.fragmentShader.replace('#include <common>','#include <common>\nuniform float wt;varying vec3 vW;')
 .replace('#include <normal_fragment_maps>',`vec3 n1=texture2D(normalMap,vW.xz*.012+vec2(wt*.012,wt*.008)).xyz*2.-1.;vec3 n2=texture2D(normalMap,vW.xz*.031-vec2(wt*.017,-wt*.011)).xyz*2.-1.;
  vec3 mapN=normalize(vec3((n1.xy+n2.xy)*.5*normalScale,1.));normal=normalize(tbn*mapN);`)};
waterMat.customProgramCacheKey=()=>'water1';
export const solidMat=new THREE.MeshStandardMaterial({vertexColors:true,roughness:.8});
export const glowMat=new THREE.MeshBasicMaterial({vertexColors:true,toneMapped:false});
function hwTex(){const W=512,H=256,c=canvas(W,H),x=c.getContext('2d'),r=rng(4),m=v=>v/24*W;x.fillStyle='#45484e';x.fillRect(0,0,W,H);
 for(let i=0;i<4000;i++){x.fillStyle=`rgba(${r()<.5?'255,255,255':'0,0,0'},${r()*.07})`;x.fillRect(r()*W,r()*H,2,2)}
 x.fillStyle='#8a8a84';x.fillRect(m(10.6),0,m(2.8),H);x.fillStyle='rgba(255,255,255,.9)';
 for(const u of [1.4,9.9,14.1,22.6])x.fillRect(m(u)-2,0,4,H);for(let k=0;k<4;k++){x.fillRect(m(5.65)-2,k*H/4,4,H/8);x.fillRect(m(18.35)-2,k*H/4,4,H/8)}
 const t=new THREE.CanvasTexture(c);t.wrapS=t.wrapT=THREE.RepeatWrapping;t.colorSpace=THREE.SRGBColorSpace;t.anisotropy=8;return t}
const hwMat=new THREE.MeshStandardMaterial({map:hwTex(),roughness:.85,polygonOffset:true,polygonOffsetFactor:-2,polygonOffsetUnits:-4});
function railTex(){const W=256,c=canvas(W,W),x=c.getContext('2d'),r=rng(2);x.fillStyle='#8a8278';x.fillRect(0,0,W,W);for(let i=0;i<3000;i++){const v=r();x.fillStyle=`rgba(${v<.5?'60,55,50':'190,185,175'},.5)`;x.fillRect(r()*W,r()*W,3,3)}
 for(let k=0;k<8;k++){x.fillStyle='#5a4636';x.fillRect(W*.12,k*W/8+4,W*.76,W/16)}x.fillStyle='#9aa0a6';x.fillRect(W*.27,0,8,W);x.fillRect(W*.73-8,0,8,W);x.fillStyle='#d8dde2';x.fillRect(W*.27,0,3,W);x.fillRect(W*.73-8,0,3,W);
 const t=new THREE.CanvasTexture(c);t.wrapS=t.wrapT=THREE.RepeatWrapping;t.colorSpace=THREE.SRGBColorSpace;t.anisotropy=8;return t}
export const railMat=new THREE.MeshStandardMaterial({map:railTex(),roughness:.8,polygonOffset:true,polygonOffsetFactor:-2,polygonOffsetUnits:-4});

/* ruban qui suit un tracé échantillonné */
export function ribbon(P,w,yOf,vScale,mat){const pos=[],uv=[],idx=[];P.forEach((p,i)=>{const nx=-p.tz,nz=p.tx,y=yOf(p);pos.push(p.x+nx*w/2,y,p.z+nz*w/2,p.x-nx*w/2,y,p.z-nz*w/2);uv.push(1,p.s/vScale,0,p.s/vScale);if(i<P.length-1){const a=i*2;idx.push(a,a+2,a+1,a+1,a+2,a+3)}});
 const g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.Float32BufferAttribute(pos,3));g.setAttribute('uv',new THREE.Float32BufferAttribute(uv,2));g.setIndex(idx);g.computeVertexNormals();const m=new THREE.Mesh(g,mat);m.receiveShadow=true;return m}

/* ----- Construction ----- */
export const world=new THREE.Group();scene.add(world);
export const colliders=[];
let terrain=null;
export function buildWorld(railOn){computeHeights(railOn);buildTerrain();buildWater();buildHighway();buildCapitalLink();scatterNature()}
/* reconstruit le relief (quand un projet change le paysage, comme la voie ferrée) */
export function rebuildRelief(railOn){computeHeights(railOn);world.remove(terrain);terrain.geometry.dispose();buildTerrain();refreshNature()}
function buildTerrain(){const r=G.res,n=G.n,pos=new Float32Array(n*n*3),col=new Float32Array(n*n*3),uv=new Float32Array(n*n*2),c=new THREE.Color();
 const grass=new THREE.Color(0x6e8e48),dry=new THREE.Color(0xa0a060),forest=new THREE.Color(0x4f7a3c),rock=new THREE.Color(0x8a857e),snow=new THREE.Color(0xf2f5f8),sand=new THREE.Color(0xcfc092),mud=new THREE.Color(0x6a6048);
 for(let j=0;j<n;j++)for(let i=0;i<n;i++){const k=j*n+i,x=i*r-HALF,z=j*r-HALF,h=G.h[k];pos[k*3]=x;pos[k*3+1]=h;pos[k*3+2]=z;uv[k*2]=x/9;uv[k*2+1]=z/9;
  const hx=(G.h[k+(i<n-1?1:0)]-G.h[k-(i>0?1:0)])/(2*r),hz=(G.h[k+(j<n-1?n:0)]-G.h[k-(j>0?n:0)])/(2*r),slope=Math.hypot(hx,hz);
  c.copy(grass).lerp(dry,fbm(x*.004,z*.004,3)*.7).lerp(forest,smooth(.55,.72,fbm(x*.003+9,z*.003,3))*.55);
  if(G.dRv[k]<G.wRv[k]*.5+10)c.lerp(mud,.6);if(h<WATER_Y+1.5)c.lerp(sand,smooth(WATER_Y+1.5,WATER_Y-.5,h));
  c.lerp(rock,smooth(.38,.8,slope));if(h>150)c.lerp(snow,smooth(150,220,h+fbm(x*.01,z*.01)*30)*(1-smooth(.8,1.3,slope)*.6));
  col[k*3]=c.r;col[k*3+1]=c.g;col[k*3+2]=c.b}
 const g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.BufferAttribute(pos,3));g.setAttribute('color',new THREE.BufferAttribute(col,3));g.setAttribute('uv',new THREE.BufferAttribute(uv,2));
 terrain=new THREE.Mesh(g,groundMat);terrain.receiveShadow=true;world.add(terrain);setHoles(lastHoles)}
/* trous du relief là où un quartier a son propre sol */
let lastHoles=[];
export function setHoles(rects){lastHoles=rects;if(!terrain)return;const r=G.res,n=G.n,idx=[];
 for(let j=0;j<n-1;j++)for(let i=0;i<n-1;i++){const cx=(i+.5)*r-HALF,cz=(j+.5)*r-HALF;if(rects.some(R=>cx>R.x0&&cx<R.x1&&cz>R.z0&&cz<R.z1))continue;const k=j*n+i;idx.push(k,k+n,k+1,k+1,k+n,k+n+1)}
 const g=terrain.geometry;g.setIndex(n*n>65535?new THREE.Uint32BufferAttribute(idx,1):new THREE.Uint16BufferAttribute(idx,1));g.computeVertexNormals();g.computeBoundingSphere()}
function buildWater(){const w=new THREE.Mesh(new THREE.PlaneGeometry(2*HALF,2*HALF),waterMat);w.rotation.x=-Math.PI/2;w.position.y=WATER_Y;w.renderOrder=1;world.add(w);
 for(const R of RIVERS){const m=ribbon(R.P,1,p=>p.lv,40,waterMat);const pa=m.geometry.attributes.position;R.P.forEach((p,i)=>{const nx=-p.tz,nz=p.tx,w=p.w/2+3;pa.setXYZ(i*2,p.x+nx*w,p.lv,p.z+nz*w);pa.setXYZ(i*2+1,p.x-nx*w,p.lv,p.z-nz*w)});pa.needsUpdate=true;m.geometry.computeBoundingSphere();m.renderOrder=1;m.receiveShadow=false;world.add(m)}}
/* Autoroute : 2 x 2 voies, glissières, lampadaires, ponts sur les rivières */
function buildHighway(){const P=HW.P,w=HW.w;world.add(ribbon(P,w,p=>p.y+.12,24,hwMat));
 const M=new Mesher(),N=new Mesher();
 for(let i=0;i<P.length-1;i++){const a=P[i],b=P[i+1],y0=a.y+.12,y1=b.y+.12,nx=-a.tz,nz=a.tx,mx=-b.tz,mz=b.tx;
  for(const off of [0,w/2-.3,-(w/2-.3)]){const h=off===0?.85:.7;
   M.quad(V(a.x+nx*(off+.15),y0,a.z+nz*(off+.15)),V(b.x+mx*(off+.15),y1,b.z+mz*(off+.15)),V(b.x+mx*(off+.15),y1+h,b.z+mz*(off+.15)),V(a.x+nx*(off+.15),y0+h,a.z+nz*(off+.15)),0,0xc8c6c0,[0,0],[1,0],[1,1],[0,1]);
   M.quad(V(b.x+mx*(off-.15),y1,b.z+mz*(off-.15)),V(a.x+nx*(off-.15),y0,a.z+nz*(off-.15)),V(a.x+nx*(off-.15),y0+h,a.z+nz*(off-.15)),V(b.x+mx*(off-.15),y1+h,b.z+mz*(off-.15)),0,0xc8c6c0,[0,0],[1,0],[1,1],[0,1]);
   M.quad(V(a.x+nx*(off-.15),y0+h,a.z+nz*(off-.15)),V(a.x+nx*(off+.15),y0+h,a.z+nz*(off+.15)),V(b.x+mx*(off+.15),y1+h,b.z+mz*(off+.15)),V(b.x+mx*(off-.15),y1+h,b.z+mz*(off-.15)),0,0xd8d6d0,[0,0],[1,0],[1,1],[0,1])}
  if(a.bridge||b.bridge){for(const sd of [1,-1])M.quad(V(b.x+mx*sd*w/2,y1-1.6,b.z+mz*sd*w/2),V(a.x+nx*sd*w/2,y0-1.6,a.z+nz*sd*w/2),V(a.x+nx*sd*w/2,y0,a.z+nz*sd*w/2),V(b.x+mx*sd*w/2,y1,b.z+mz*sd*w/2),14,0xd8d0c2,[0,0],[1,0],[1,.3],[0,.3]);
   M.quad(V(a.x+nx*w/2,y0-1.6,a.z+nz*w/2),V(b.x+mx*w/2,y1-1.6,b.z+mz*w/2),V(b.x-mx*w/2,y1-1.6,b.z-mz*w/2),V(a.x-nx*w/2,y0-1.6,a.z-nz*w/2),0,0x9a958c,[0,0],[1,0],[1,1],[0,1]);
   if(i%4===0){const g=Math.min(groundAt(a.x,a.z),a.y-2);for(const sd of [-.3,.3])M.box(a.x+nx*sd*w,g-2,a.z+nz*sd*w,2.2,a.y-1.6-g+2,2.2,{c:14,col:0xd0c8ba})}}
  if(i%7===0){M.cyl(a.x,y0+.8,a.z,.14,10,{seg:6,col:0x6a6e72});for(const sd of [1,-1]){M.beam(a.x,y0+10.8,a.z,a.x+nx*sd*4,y0+11.2,a.z+nz*sd*4,.12,0x6a6e72);N.box(a.x+nx*sd*4.2,y0+11,a.z+nz*sd*4.2,1,.16,.5,{col:0xfff0c8})}}}
 const m=new THREE.Mesh(M.geometry(),solidMat);m.castShadow=m.receiveShadow=true;world.add(m);world.add(new THREE.Mesh(N.geometry(),glowMat))}
/* bretelle de la capitale : de l'autoroute au bord sud de la capitale */
export const SPUR={t:'avenue',w:16,a:[0,SLOT*4],c:null,b:[0,SLOT*4+40]};
function buildCapitalLink(){let best=HW.P[0];for(const p of HW.P)if(Math.abs(p.x)<Math.abs(best.x))best=p;SPUR.b=[0,best.z-HW.w/2+1];
 for(const m of buildRoadMeshes([SPUR],(x,z)=>Math.max(groundAt(x,z),0),{}))world.add(m)}

/* ----- Nature : forêts, rochers, prairies (hors quartiers, routes, rivières) ----- */
let natureAll=[],natureRects=[];
function scatterNature(){const r=rng(1234),list=[],dens=Q.P.trees??1,N=Math.round(52000*dens);
 for(let i=0;i<N;i++){const x=(r()-.5)*2*(HALF-40),z=(r()-.5)*2*(HALF-40);const h=groundAt(x,z);if(h<WATER_Y+.8||h>230)continue;
  const k=gridK(x,z);if(G.dHw[k]<HW.w/2+10||G.dRv[k]<G.wRv[k]*.5+4)continue;
  let site=false;for(const s of Object.values(SITES))if(Math.abs(x-s.x)<s.hw+8&&Math.abs(z-s.z)<s.hd+8)site=true;if(site)continue;
  const f=fbm(x*.004+20,z*.004,3),dc=Math.max(Math.abs(x),Math.abs(z));let m=null,s=1;
  if(f>.52||(h>40&&f>.4)||(dc>REGION&&f>.47)){m=h>70?(h>140?pick(r,['PineTree_Snow_1','PineTree_Snow_2','PineTree_Snow_3']):pick(r,['PineTree_1','PineTree_2','PineTree_3','PineTree_4','PineTree_5'])):pick(r,['CommonTree_1','CommonTree_2','CommonTree_3','CommonTree_4','CommonTree_5','BirchTree_1','BirchTree_2','BirchTree_4','PineTree_2','PineTree_4','CommonTree_Autumn_2']);s=.7+r()*.55}
  else if(r()<.05)m=pick(r,['Rock_1','Rock_2','Rock_3','Rock_4','Rock_5','Rock_Moss_1','Rock_Moss_2']),s=1+r()*3;
  else if(r()<.3&&dc<REGION+400)m=pick(r,['Bush_1','Bush_2','Grass','Grass_2','Flowers','Grass_Short']),s=.8+r()*.6;
  if(!m)continue;list.push({m,x,y:h-.1,z,s,r:r()*TAU})}
 for(const R of RIVERS)for(let i=0;i<R.P.length;i+=3){const p=R.P[i];for(const sd of [-1,1])if(r()<.6){const d=p.w/2+3+r()*8,x=p.x-p.tz*sd*d,z=p.z+p.tx*sd*d,h=groundAt(x,z);if(h>WATER_Y+.3)list.push({m:pick(r,['Willow_1','Willow_3','Grass_2','Bush_1','Grass']),x,y:h,z,s:.7+r()*.4,r:r()*TAU})}}
 for(let i=0;i<500*dens;i++){const a=r()*TAU,d=1.05+r()*.3,x=LAKE.x+Math.cos(a)*LAKE.rx*d,z=LAKE.z+Math.sin(a)*LAKE.rz*d,h=groundAt(x,z);if(h<WATER_Y+.3||h>4)continue;list.push({m:pick(r,['Willow_1','Willow_3','Grass_2','Grass','Bush_1']),x,y:h,z,s:.8+r()*.4,r:r()*TAU})}
 natureAll=list;refreshNature()}
/* zones à laisser vides (quartiers, chantiers des projets) */
let natureFilter=null;export function setNatureFilter(f){natureFilter=f;refreshNature()}
export function setNatureHoles(rects){natureRects=rects;refreshNature()}
export function refreshNature(){if(!natureAll.length)return;setProps('nature',natureAll.filter(p=>!natureRects.some(R=>p.x>R.x0-4&&p.x<R.x1+4&&p.z>R.z0-4&&p.z<R.z1+4)&&!(natureFilter&&natureFilter(p.x,p.z))&&!(RAIL.on&&G.dRl[gridK(p.x,p.z)]<12)).map(p=>(p.y=groundAt(p.x,p.z)-.1,p)))}
