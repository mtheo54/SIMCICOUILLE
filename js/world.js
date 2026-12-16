/* world.js — la carte : grille de terrains (7 x 7 emplacements), capitale au centre,
   avenues entre les terrains, rivière urbaine avec quais et ponts, rivière naturelle,
   lac, montagnes, collines, forêts, voie ferrée, aéroport. */
import * as THREE from 'three';
import {scene} from './render.js';
import {grassTex,paveTex,rockTex} from './textures.js';
import {setProps} from './assets.js';
import {Mesher,V} from './mesher.js';
import {TILE} from './buildings.js';
import {fbm,ridged,vn,rng,clamp,smooth,lerp,segDist,MOBILE,canvas,TAU,pick} from './util.js';

/* ----- Grille ----- */
export const NS=7,SLOT=32,COR=6,RCOR=18,BAND=48;           // en tuiles
export const RIVER_ROW=4;                                  // la rivière passe entre les rangées 3 et 4
export const CAP=[3,3];                                     // emplacement de la capitale
export const TX=2*BAND+NS*SLOT+(NS+1)*COR,TZ=TX+(RCOR-COR);
const HX=TX*TILE/2,HZ=TZ*TILE/2;
const tz0=j=>BAND+COR+j*(SLOT+COR)+(j>=RIVER_ROW?RCOR-COR:0);
const tx0=i=>BAND+COR+i*(SLOT+COR);
/* coin nord-ouest (monde) d'un emplacement */
export const slotOrigin=(i,j)=>({x:tx0(i)*TILE-HX,z:tz0(j)*TILE-HZ});
export const slotCenter=(i,j)=>{const o=slotOrigin(i,j);return{x:o.x+SLOT*TILE/2,z:o.z+SLOT*TILE/2}};
/* axes des avenues */
export const XL=[...Array(NS+1)].map((_,k)=>(k===0?BAND+COR/2:tx0(k-1)+SLOT+COR/2)*TILE-HX);
const zc=k=>{if(k===0)return(BAND+COR/2)*TILE-HZ;const e=tz0(k-1)+SLOT;return(k===RIVER_ROW?e+RCOR-2.5:e+COR/2)*TILE-HZ};
export const ZL=[...Array(NS+1)].map((_,k)=>zc(k));
const rz0=(tz0(RIVER_ROW-1)+SLOT)*TILE-HZ;                // bord nord du couloir de la rivière
export const RIVER={z0:rz0+3*TILE,z1:rz0+12*TILE,rail:rz0+1.5*TILE};
export const URB={x0:BAND*TILE-HX,x1:HX-BAND*TILE,z0:BAND*TILE-HZ,z1:HZ-BAND*TILE};
export const WATER_Y=-1.4;
export const AIRPORT={x:URB.x1+330,z:-120};
export const LAKE={x:URB.x0-330,z:240};
export const PRISON_P={x:0,z:URB.z1+150};

/* ----- Relief ----- */
const NR=[[-260,-2600],[-420,-2000],[-600,-1640],[-900,-1420],[-1220,-1270],[-1420,-900],[-1480,-500],[-1520,-100],[LAKE.x-40,LAKE.z-120]]; // rivière naturelle
function urbanMask(x,z){const dx=Math.max(URB.x0-x,0,x-URB.x1),dz=Math.max(URB.z0-z,0,z-URB.z1);return 1-smooth(0,260,Math.hypot(dx,dz))}
export function natH(x,z){
 if(z>RIVER.z0-1&&z<RIVER.z1+1&&x>LAKE.x)return-5;
 const u=urbanMask(x,z);if(u>=1)return-.15;
 let h=fbm(x*.0016+3,z*.0016+7,4)*40-12;                                 // collines
 const north=smooth(URB.z0+60,URB.z0-700,z);h+=north*(ridged(x*.0011,z*.0011,5)*320+60);  // montagnes au nord
 const ld=Math.hypot((x-LAKE.x)/1.25,z-LAKE.z);h=lerp(h,-16,1-smooth(260,520,ld));     // lac à l'ouest
 const ad=Math.max(Math.abs(x-AIRPORT.x)-260,Math.abs(z-AIRPORT.z)-110,0);h=lerp(0.2,h,smooth(0,140,ad)); // aéroport à plat
 const pd=Math.max(Math.abs(x-PRISON_P.x)-60,Math.abs(z-PRISON_P.z)-50,0);h=lerp(.1,h,smooth(0,110,pd));
 // rivière naturelle
 let rd=1e9,ri=0;for(let i=0;i<NR.length-1;i++){const d=segDist(x,z,NR[i][0],NR[i][1],NR[i+1][0],NR[i+1][1]);if(d<rd){rd=d;ri=i}}
 const bed=riverBed(x,z);if(rd<80)h=lerp(Math.min(h,bed-2.2),h,smooth(14,80,rd));
 h=Math.max(h,-18);
 return lerp(h,-.15,u)}
function riverBed(x,z){/* altitude du lit : descend de la montagne vers le lac */let best=1e9,t=0,acc=0,tot=0;const L=[];for(let i=0;i<NR.length-1;i++){const l=Math.hypot(NR[i+1][0]-NR[i][0],NR[i+1][1]-NR[i][1]);L.push(l);tot+=l}
 for(let i=0;i<NR.length-1;i++){const [ax,az]=NR[i],[bx,bz]=NR[i+1],dx=bx-ax,dz=bz-az,l2=dx*dx+dz*dz;const k=clamp(((x-ax)*dx+(z-az)*dz)/l2,0,1);const d=Math.hypot(x-ax-dx*k,z-az-dz*k);if(d<best){best=d;t=(acc+k*L[i])/tot}acc+=L[i]}
 return lerp(150,WATER_Y-.6,Math.pow(t,.7))}
/* hauteur du sol praticable */
export function groundAt(x,z){if(x>URB.x0&&x<URB.x1&&z>URB.z0&&z<URB.z1){if(z>RIVER.z0&&z<RIVER.z1&&!onBridge(x))return-4;return 0}return natH(x,z)}
export function onBridge(x){return XL.some(a=>Math.abs(x-a)<10)}

/* ----- Matériaux ----- */
export const groundMat=new THREE.MeshStandardMaterial({map:grassTex,vertexColors:true,roughness:.95});
const wn=new THREE.Texture();fetch('vendor/waternormals.jpg').then(r=>r.blob()).then(b=>createImageBitmap(b)).then(im=>{wn.image=im;wn.needsUpdate=true}).catch(()=>{});wn.wrapS=wn.wrapT=THREE.RepeatWrapping;wn.repeat.set(1,1);
export const waterMat=new THREE.MeshStandardMaterial({color:0x2b5f72,roughness:.06,metalness:.15,normalMap:wn,normalScale:new THREE.Vector2(.45,.45),transparent:true,opacity:.9});
waterMat.onBeforeCompile=sh=>{sh.uniforms.wt=waterT;sh.vertexShader=sh.vertexShader.replace('#include <common>','#include <common>\nvarying vec3 vW;').replace('#include <worldpos_vertex>','#include <worldpos_vertex>\nvW=(modelMatrix*vec4(transformed,1.)).xyz;');
 sh.fragmentShader=sh.fragmentShader.replace('#include <common>','#include <common>\nuniform float wt;varying vec3 vW;')
 .replace('#include <normal_fragment_maps>',`vec3 n1=texture2D(normalMap,vW.xz*.012+vec2(wt*.012,wt*.008)).xyz*2.-1.;vec3 n2=texture2D(normalMap,vW.xz*.031-vec2(wt*.017,-wt*.011)).xyz*2.-1.;
  vec3 mapN=normalize(vec3((n1.xy+n2.xy)*.5*normalScale,1.));normal=normalize(tbn*mapN);`)};
waterMat.customProgramCacheKey=()=>'water1';
export const waterT={value:0};
const quayMat=new THREE.MeshStandardMaterial({map:paveTex,color:0xd8d0c2,roughness:.9});
const avenueMat=new THREE.MeshStandardMaterial({map:avenueTex(),roughness:.85});
const crossMat=new THREE.MeshStandardMaterial({map:crossTex(),roughness:.85});
const railMat=new THREE.MeshStandardMaterial({map:railTex(),roughness:.8});
export const solidMat=new THREE.MeshStandardMaterial({vertexColors:true,roughness:.8});
export const glowMat=new THREE.MeshBasicMaterial({vertexColors:true,toneMapped:false});

function avenueTex(){const W=512,c=canvas(W,W),x=c.getContext('2d'),r=rng(4);x.fillStyle='#4a4d52';x.fillRect(0,0,W,W);
 for(let i=0;i<5000;i++){x.fillStyle=`rgba(${r()<.5?'255,255,255':'0,0,0'},${r()*.07})`;x.fillRect(r()*W,r()*W,2,2)}
 const m=v=>v/20*W; // 20 m de large : trottoir 3 + 14 chaussée + 3
 x.fillStyle='#bdb8b0';x.fillRect(0,0,m(3),W);x.fillRect(m(17),0,m(3),W);for(let k=0;k<8;k++){x.fillStyle='rgba(0,0,0,.12)';x.fillRect(0,k*W/8,m(3),1);x.fillRect(m(17),k*W/8,m(3),1)}
 x.fillStyle='#dcd8d0';x.fillRect(m(3)-3,0,4,W);x.fillRect(m(17)-1,0,4,W);
 x.fillStyle='#e8c040';x.fillRect(m(10)-5,0,3,W);x.fillRect(m(10)+2,0,3,W);
 x.fillStyle='rgba(255,255,255,.85)';for(let k=0;k<4;k++){x.fillRect(m(6.5)-2,k*W/4,4,W/8);x.fillRect(m(13.5)-2,k*W/4,4,W/8)}
 const t=new THREE.CanvasTexture(c);t.wrapS=t.wrapT=THREE.RepeatWrapping;t.colorSpace=THREE.SRGBColorSpace;t.anisotropy=8;return t}
function crossTex(){const W=512,c=canvas(W,W),x=c.getContext('2d'),r=rng(9);x.fillStyle='#4a4d52';x.fillRect(0,0,W,W);for(let i=0;i<5000;i++){x.fillStyle=`rgba(${r()<.5?'255,255,255':'0,0,0'},${r()*.07})`;x.fillRect(r()*W,r()*W,2,2)}
 const m=v=>v/20*W;x.fillStyle='#bdb8b0';for(const [a,b] of [[0,0],[17,0],[0,17],[17,17]])x.fillRect(m(a),m(b),m(3),m(3));
 x.fillStyle='rgba(255,255,255,.88)';for(let k=0;k<7;k++){const p=m(3.5+k*1.95);x.fillRect(p,m(.4),m(1),m(2.2));x.fillRect(p,m(17.4),m(1),m(2.2));x.fillRect(m(.4),p,m(2.2),m(1));x.fillRect(m(17.4),p,m(2.2),m(1))}
 const t=new THREE.CanvasTexture(c);t.colorSpace=THREE.SRGBColorSpace;t.anisotropy=8;return t}
function railTex(){const W=256,c=canvas(W,W),x=c.getContext('2d'),r=rng(2);x.fillStyle='#8a8278';x.fillRect(0,0,W,W);for(let i=0;i<3000;i++){const v=r();x.fillStyle=`rgba(${v<.5?'60,55,50':'190,185,175'},.5)`;x.fillRect(r()*W,r()*W,3,3)}
 for(let k=0;k<8;k++){x.fillStyle='#5a4636';x.fillRect(W*.12,k*W/8+4,W*.76,W/16)}x.fillStyle='#9aa0a6';x.fillRect(W*.27,0,8,W);x.fillRect(W*.73-8,0,8,W);x.fillStyle='#d8dde2';x.fillRect(W*.27,0,3,W);x.fillRect(W*.73-8,0,3,W);
 const t=new THREE.CanvasTexture(c);t.wrapS=t.wrapT=THREE.RepeatWrapping;t.colorSpace=THREE.SRGBColorSpace;t.anisotropy=8;return t}

/* ----- Construction ----- */
export const world=new THREE.Group();scene.add(world);
export const colliders=[];   // boîtes {x0,z0,x1,z1} infranchissables (hors quartiers)
export function buildWorld(){
 buildTerrain();buildWater();buildAvenues();buildRiverCity();buildRail();buildAirport();scatterNature();
}
function buildTerrain(){
 const S=4800,res=MOBILE?24:14,n=Math.round(S/res),g=new THREE.PlaneGeometry(S,S,n,n);g.rotateX(-Math.PI/2);
 const p=g.attributes.position,col=new Float32Array(p.count*3),uv=g.attributes.uv,c=new THREE.Color(),grass=new THREE.Color(0x6a8a46),dry=new THREE.Color(0x9a9a5c),rock=new THREE.Color(0x8a8580),snow=new THREE.Color(0xf4f6fa),sand=new THREE.Color(0xd8c89a),forest=new THREE.Color(0x4a7a3a);
 for(let i=0;i<p.count;i++){const x=p.getX(i),z=p.getZ(i);const h=natH(x,z);p.setY(i,h);uv.setXY(i,x/9,z/9);
  const e=.5;const hx=natH(x+e*8,z)-natH(x-e*8,z),hz=natH(x,z+e*8)-natH(x,z-e*8),slope=Math.hypot(hx,hz)/8;
  c.copy(grass).lerp(dry,fbm(x*.004,z*.004,3)*.8).lerp(forest,smooth(.55,.75,fbm(x*.003+9,z*.003,3))*.5);
  if(h<WATER_Y+1.2)c.lerp(sand,smooth(WATER_Y+1.2,WATER_Y,h));
  c.lerp(rock,smooth(.45,.9,slope));if(h>130)c.lerp(snow,smooth(130,190,h+fbm(x*.01,z*.01)*30)*(1-smooth(.9,1.4,slope)*.6));
  col[i*3]=c.r;col[i*3+1]=c.g;col[i*3+2]=c.b}
 g.setAttribute('color',new THREE.BufferAttribute(col,3));g.computeVertexNormals();
 const m=new THREE.Mesh(g,groundMat);m.receiveShadow=true;world.add(m);
}
function buildWater(){
 const w=new THREE.Mesh(new THREE.PlaneGeometry(6000,6000),waterMat);w.rotation.x=-Math.PI/2;w.position.y=WATER_Y;w.renderOrder=1;world.add(w);
 // rivière naturelle : ruban qui suit le lit
 const pts=NR.map(([x,z])=>new THREE.Vector3(x,0,z)),cur=new THREE.CatmullRomCurve3(pts),N=220,pos=[],idx=[];
 for(let i=0;i<=N;i++){const t=i/N,P=cur.getPointAt(t),T=cur.getTangentAt(t),nx=-T.z,nz=T.x,L=Math.hypot(nx,nz)||1,wd=9+t*10,y=riverBed(P.x,P.z)+1.7;
  pos.push(P.x+nx/L*wd,y,P.z+nz/L*wd,P.x-nx/L*wd,y,P.z-nz/L*wd);if(i<N){const a=i*2;idx.push(a,a+2,a+1,a+1,a+2,a+3)}}
 const g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.Float32BufferAttribute(pos,3));g.setIndex(idx);g.computeVertexNormals();
 const rv=new THREE.Mesh(g,waterMat);rv.renderOrder=1;world.add(rv);
}
/* Avenues : chaussée 14 m + trottoirs, carrefours, arbres d'alignement, lampadaires, ponts */
export const lampPts=[];
function buildAvenues(){
 const ax=XL,az=ZL,W=20,segs=[],trees=[];
 const quad=(x0,z0,x1,z1,mat,alongX,y=.03)=>{const g=new THREE.PlaneGeometry(1,1);g.rotateX(-Math.PI/2);const m=new THREE.Mesh(g,mat);m.position.set((x0+x1)/2,y,(z0+z1)/2);m.scale.set(x1-x0,1,z1-z0);
  const L=alongX?x1-x0:z1-z0;const uv=g.attributes.uv;for(let i=0;i<uv.count;i++){const u=uv.getX(i),v=uv.getY(i);if(alongX)uv.setXY(i,v,u*L/20);else uv.setXY(i,u,v*L/20)}m.receiveShadow=true;world.add(m);return m};
 const z0=az[0],z1=az[az.length-1],x0=ax[0],x1=ax[ax.length-1];
 for(const x of ax)for(let k=0;k<az.length-1;k++){const a=az[k]+W/2,b=az[k+1]-W/2;quad(x-W/2,a,x+W/2,b,avenueMat,false,(az[k]<RIVER.z0&&az[k+1]>RIVER.z1)?.03:.03);segs.push([x,a,x,b])}
 for(const z of az)for(let k=0;k<ax.length-1;k++){const a=ax[k]+W/2,b=ax[k+1]-W/2;quad(a,z-W/2,b,z+W/2,avenueMat,true);segs.push([a,z,b,z])}
 for(const x of ax)for(const z of az)quad(x-W/2,z-W/2,x+W/2,z+W/2,crossMat,false,.035);
 // arbres et lampadaires le long des avenues
 const M=new Mesher(),N=new Mesher(),r=rng(77);
 for(const [a,b,c,d] of segs){const L=Math.hypot(c-a,d-b),n=Math.floor(L/16),hx=(c-a)/L,hz=(d-b)/L,px=-hz,pz=hx;
  for(let i=1;i<n;i++){const x=a+hx*i*16,z=b+hz*i*16;if(z>RIVER.z0-4&&z<RIVER.z1+4&&Math.abs(px)<.5)continue;
   for(const s of [-1,1]){const tx=x+px*s*12.5,tz=z+pz*s*12.5;if(i%2===0)trees.push({m:pick(r,['CommonTree_1','CommonTree_2','CommonTree_4','BirchTree_1','BirchTree_3']),x:tx,z:tz,s:.8+r()*.2,r:r()*TAU});
    else{const lx=x+px*s*8.6,lz=z+pz*s*8.6;M.cyl(lx,0,lz,.12,7,{seg:6,col:0x2e3238});M.beam(lx,7,lz,lx-px*s*1.6,7.4,lz-pz*s*1.6,.12,0x2e3238);N.box(lx-px*s*1.8,7.2,lz-pz*s*1.8,.9,.15,.5,{col:0xfff0c8});lampPts.push([lx,lz])}}}}
 const lm=new THREE.Mesh(M.geometry(),solidMat);lm.castShadow=true;world.add(lm);world.add(new THREE.Mesh(N.geometry(),glowMat));
 setProps('avenues',trees);
}
/* Rivière urbaine : quais en pierre, promenade, ponts des avenues */
function buildRiverCity(){
 const M=new Mesher(),x0=URB.x0-40,x1=URB.x1+40,{z0,z1}=RIVER;
 M.box((x0+x1)/2,-5,z0-.6,x1-x0,5.0,1.2,{c:14,col:0xd8d0c2,top:0xe4ddd0});M.box((x0+x1)/2,-5,z1+.6,x1-x0,5.0,1.2,{c:14,col:0xd8d0c2,top:0xe4ddd0});
 for(let x=x0;x<x1;x+=6){M.box(x,0,z0-.6,.18,1,.18,{col:0x2e3238});M.box(x,0,z1+.6,.18,1,.18,{col:0x2e3238})}
 M.box((x0+x1)/2,.9,z0-.6,x1-x0,.08,.12,{col:0x2e3238});M.box((x0+x1)/2,.9,z1+.6,x1-x0,.08,.12,{col:0x2e3238});
 for(const x of XL){ // ponts en arc
  const L=z1-z0+4,zc=(z0+z1)/2;M.box(x,-.6,zc,22,.6,L,{c:14,col:0xe0d8c8,top:0x4a4d52});M.box(x-10.6,0,zc,.8,1.1,L,{c:14,col:0xe8e0d0});M.box(x+10.6,0,zc,.8,1.1,L,{c:14,col:0xe8e0d0});
  for(let k=0;k<3;k++){const zz=z0+(k+.5)*(z1-z0)/3;M.box(x,-5,zz,20,4.6,3,{c:14,col:0xd8d0c2})}
  for(let k=0;k<6;k++){const zz=z0+k*(z1-z0)/5;M.cyl(x-10.6,1.1,zz,.12,3.6,{seg:6,col:0x2e3238});M.cyl(x+10.6,1.1,zz,.12,3.6,{seg:6,col:0x2e3238});lampPts.push([x-10.6,zz],[x+10.6,zz])}
  colliders.push({x0:x-11.2,x1:x-10.2,z0:z0-2,z1:z1+2},{x0:x+10.2,x1:x+11.2,z0:z0-2,z1:z1+2})}
 // promenade sud et lit de la rivière
 const bed=new THREE.Mesh(new THREE.PlaneGeometry(x1-x0,z1-z0),new THREE.MeshStandardMaterial({color:0x3a4a42,roughness:1}));bed.rotation.x=-Math.PI/2;bed.position.set((x0+x1)/2,-4.6,(z0+z1)/2);world.add(bed);
 const m=new THREE.Mesh(M.geometry(),solidMat);m.castShadow=m.receiveShadow=true;world.add(m);
 colliders.push({x0:x0,x1:x1,z0:z0-1.2,z1:z0,river:true},{x0:x0,x1:x1,z0:z1,z1:z1+1.2,river:true});
}
/* Voie ferrée : du lac (ouest) à l'aéroport (est), le long du quai nord */
export const RAIL={z:RIVER.rail,x0:URB.x0-260,x1:AIRPORT.x-40,stations:[]};
function buildRail(){
 const L=RAIL.x1-RAIL.x0,g=new THREE.PlaneGeometry(L,6);g.rotateX(-Math.PI/2);const uv=g.attributes.uv;for(let i=0;i<uv.count;i++)uv.setXY(i,uv.getY(i),uv.getX(i)*L/6);
 const m=new THREE.Mesh(g,railMat);m.position.set((RAIL.x0+RAIL.x1)/2,.06,RAIL.z);m.receiveShadow=true;world.add(m);
 const M=new Mesher(),N=new Mesher();
 // remblai hors ville
 M.box((RAIL.x0+URB.x0)/2,-6,RAIL.z,URB.x0-RAIL.x0,6.04,8,{c:14,col:0x9a948a,top:0x8a8278});M.box((URB.x1+RAIL.x1)/2,-6,RAIL.z,RAIL.x1-URB.x1,6.04,8,{c:14,col:0x9a948a,top:0x8a8278});
 // caténaires
 for(let x=RAIL.x0+10;x<RAIL.x1;x+=40){M.box(x,0,RAIL.z-3.6,.25,7,.25,{col:0x6a6e72});M.box(x,6.8,RAIL.z,.2,.2,7.4,{col:0x6a6e72})}
 const st=[{n:'Gare Ouest',x:URB.x0+60},{n:'Gare centrale',x:slotCenter(3,3).x},{n:'Gare de l’Aéroport',x:AIRPORT.x-120}];
 for(const s of st){RAIL.stations.push(s);const x=s.x,z=RAIL.z;
  M.box(x,0,z-5.2,70,1,4.4,{c:14,col:0xd8d2c8,top:0xcfc8bc});M.box(x,0,z+5.2,70,1,4.4,{c:14,col:0xd8d2c8,top:0xcfc8bc});
  for(let k=-3;k<=3;k++){M.cyl(x+k*10,1,z-5.6,.15,4,{seg:6,col:0x40464c});M.cyl(x+k*10,1,z+5.6,.15,4,{seg:6,col:0x40464c})}
  M.box(x,5,z-5.2,72,.25,5.6,{col:0xe8e8e8});M.box(x,5,z+5.2,72,.25,5.6,{col:0xe8e8e8});N.box(x,4.3,z-3.05,8,.9,.1,{col:0x2050a0});
  if(s.n==='Gare centrale'){M.box(x,0,z-13,40,11,10,{c:3,col:0xefe6d6,t:11,top:0xbcbcbc});M.dome(x,11,z-13,9,6,{col:0x8aa0a8});M.box(x,0,z-18.2,8,7,.5,{c:5,col:0xbcd0dc});N.box(x,9,z-7.95,12,1.2,.1,{col:0xfff0c0})}
  colliders.push({x0:x-35,x1:x+35,z0:z-7.4,z1:z-3},{x0:x-35,x1:x+35,z0:z+3,z1:z+7.4})}
 const mm=new THREE.Mesh(M.geometry(),solidMat);mm.castShadow=mm.receiveShadow=true;world.add(mm);world.add(new THREE.Mesh(N.geometry(),glowMat));
}
/* Aéroport : piste, taxiway, terminal, tour de contrôle */
function buildAirport(){
 const {x,z}=AIRPORT,M=new Mesher(),N=new Mesher();
 M.box(x,0,z,460,.12,46,{col:0x3a3d42,top:0x3c3f44});for(let k=-10;k<=10;k++)M.box(x+k*20,.13,z,9,.01,.8,{col:0xffffff,top:0xffffff});
 for(const s of [-1,1])M.box(x+s*215,.13,z,3,.01,30,{col:0xffffff,top:0xffffff});
 M.box(x,0,z+60,300,.1,16,{col:0x45484d,top:0x45484d});M.box(x-20,.11,z+60,300,.01,.4,{col:0xe8c040,top:0xe8c040});
 M.box(x-40,0,z+110,160,12,34,{c:5,col:0xbcd4e4,t:11,top:0xd0d0d0});M.box(x-40,12,z+110,166,.6,40,{col:0xf0f0f0});
 M.box(x+90,0,z+110,60,.12,70,{col:0x55585c,top:0x55585c});
 M.cyl(x+70,0,z+150,3,34,{seg:12,col:0xe8e8e8});M.cyl(x+70,34,z+150,6,5,{seg:12,c:5,col:0x9ac0d8});M.cyl(x+70,39,z+150,6.4,.6,{seg:12,col:0xf0f0f0});
 N.box(x-40,9,z+92.9,40,2,.1,{col:0xfff0c8});for(let k=-11;k<=11;k++){N.box(x+k*20,.2,z-24,.4,.2,.4,{col:0x80ff90});N.box(x+k*20,.2,z+24,.4,.2,.4,{col:0x80ff90})}
 const m=new THREE.Mesh(M.geometry(),solidMat);m.castShadow=m.receiveShadow=true;world.add(m);world.add(new THREE.Mesh(N.geometry(),glowMat));
 colliders.push({x0:x-120,x1:x+40,z0:z+93,z1:z+127});
}
/* Nature : forêts, rochers, herbes hautes hors de la ville */
function scatterNature(){
 const r=rng(1234),list=[],dens=MOBILE?.5:1;
 const inUrb=(x,z)=>x>URB.x0-20&&x<URB.x1+20&&z>URB.z0-20&&z<URB.z1+20;
 for(let i=0;i<26000*dens;i++){const x=(r()-.5)*4400,z=(r()-.5)*4400;if(inUrb(x,z))continue;const h=natH(x,z);if(h<WATER_Y+.6)continue;
  if(Math.abs(x-AIRPORT.x)<300&&Math.abs(z-AIRPORT.z)<190)continue;if(Math.abs(z-RAIL.z)<14&&x<URB.x0)continue;
  const f=fbm(x*.004+20,z*.004,3),dist=Math.max(URB.x0-x,x-URB.x1,URB.z0-z,z-URB.z1);
  if(h>165)continue;
  let m=null,s=1;
  if(f>.5||(h>40&&f>.38)){m=h>60?(h>110?pick(r,['PineTree_Snow_1','PineTree_Snow_2','PineTree_Snow_3']):pick(r,['PineTree_1','PineTree_2','PineTree_3','PineTree_4','PineTree_5'])):pick(r,['CommonTree_1','CommonTree_2','CommonTree_3','CommonTree_4','CommonTree_5','BirchTree_1','BirchTree_2','PineTree_2','PineTree_4','Willow_2']);s=.75+r()*.55}
  else if(r()<.06)m=pick(r,['Rock_1','Rock_2','Rock_3','Rock_4','Rock_5','Rock_Moss_1','Rock_Moss_2']),s=1+r()*3;
  else if(r()<.25&&dist<500)m=pick(r,['Bush_1','Bush_2','Grass','Grass_2','Flowers']),s=.8+r()*.6;
  if(!m)continue;list.push({m,x,y:h-.1,z,s,r:r()*TAU})}
 // berges du lac : saules et roseaux
 for(let i=0;i<500*dens;i++){const a=r()*TAU,d=340+r()*160,x=LAKE.x+Math.cos(a)*d*1.25,z=LAKE.z+Math.sin(a)*d,h=natH(x,z);if(h<WATER_Y+.3||h>6||inUrb(x,z))continue;list.push({m:pick(r,['Willow_1','Willow_3','Grass_2','Grass','Bush_1']),x,y:h,z,s:.8+r()*.4,r:r()*TAU})}
 setProps('nature',list);
}
