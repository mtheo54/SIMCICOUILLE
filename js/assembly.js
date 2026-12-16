/* assembly.js — l'Assemblée générale, au centre de la Grande Place.
   Bâtiment en hémicycle avec portique à colonnes et coupole de verre. On peut y entrer :
   gradins, sièges, perchoir du président, tribune des orateurs, grand écran.
   Quand on est dedans, le toit et le haut des murs disparaissent (vue en coupe). */
import * as THREE from '../vendor/three.module.min.js';
import {scene} from './render.js';
import {Mesher,V} from './mesher.js';
import {buildingMaterial,CELL as C} from './textures.js';
import {glowMat,solidMat} from './world.js';
import {canvas,TAU,clamp} from './util.js';

export const ASM={x:0,z:-4,R:26,inner:23.5,door:3.2,floor:.45};
const g=new THREE.Group();scene.add(g);
const shell=new THREE.Group(),cut=new THREE.Group();g.add(shell,cut);
export const seats=[];       // places assises {x,z,y,rot}
export const asmColliders=[]; // segments de mur {ax,az,bx,bz}
let screenTex=null;

/* le côté plat (perchoir) est au nord, l'entrée au sud */
export function buildAssembly(serverName){
 const {x,z,R,inner}=ASM,M=new Mesher(),L=new Mesher(),N=new Mesher(),stone=0xefe6d6,wood=0xa8744a,red=0xa3242c;
 // socle et marches
 M.cyl(x,0,z,R+3,.45,{seg:48,c:C.STONE,col:0xd9d0c0,top:0xe2dccf});
 for(let i=0;i<4;i++)M.box(x,i*.11,z+R+3.5-i*.5,16,.11,1.2,{c:C.STONE,col:0xe2dccf});
 // mur courbe (demi-cercle sud) + mur plat nord, percés d'une porte au sud
 const segN=40,H=13;
 for(let i=0;i<segN;i++){const a0=i/segN*Math.PI,a1=(i+1)/segN*Math.PI,am=(a0+a1)/2;if(Math.abs(am-Math.PI/2)<.075)continue;
  const P=(a,r)=>V(x+Math.cos(a)*r,.45,z+Math.sin(a)*r);
  // extérieur (pierre) et intérieur (lambris) ; le mur est séparé en bas (toujours visible) et haut (caché en coupe)
  M.wall(P(a1,R),P(a0,R),H-.45,C.HAUSS,stone);
  const lowH=2.6;L.wall(P(a0,R-.6),P(a1,R-.6),lowH,C.PLAIN,wood);M.at(0,lowH,0,0,m=>m.wall(P(a0,R-.6),P(a1,R-.6),H-.45-lowH,C.PLASTER,0xf2ece0));
  L.quad(P(a0,R-.6).setY(lowH+.45),P(a1,R-.6).setY(lowH+.45),P(a1,R).setY(lowH+.45),P(a0,R).setY(lowH+.45),0,0xd8d0c0,[0,0],[1,0],[1,1],[0,1]);
  asmColliders.push({ax:x+Math.cos(a0)*(R-.3),az:z+Math.sin(a0)*(R-.3),bx:x+Math.cos(a1)*(R-.3),bz:z+Math.sin(a1)*(R-.3)})}
 // portes (montants) de part et d'autre de l'entrée
 // mur nord (plat)
 M.wall(V(x-R,.45,z),V(x+R,.45,z),H-.45,C.STONE,stone);M.at(0,0,0,0,m=>m.wall(V(x+R,.45,z-.6),V(x-R,.45,z-.6),H-.45,C.HAUSS,stone));
 L.wall(V(x-R,.45,z+.01),V(x+R,.45,z+.01),2.6,C.PLAIN,wood);
 asmColliders.push({ax:x-R,az:z+.2,bx:x+R,bz:z+.2});
 // corniche et toit
 M.cyl(x,H,z,R+.6,.9,{seg:48,col:0xe6ddcc,top:0xbfb8aa});
 M.dome(x,H+.9,z,14,9,{seg:32,rings:10,c:C.OFFICE,col:0xa9c8dc});M.cyl(x,H+9.6,z,1.6,2.4,{seg:16,col:0xe8e0d0});M.cone(x,H+12,z,1.8,1.4,{seg:16,col:0x5a6470});
 // portique : 8 colonnes, fronton
 const pz=z+R+1.2;M.box(x,.45,pz,18,.4,5,{c:C.STONE,col:0xe8e0d0});
 for(let i=0;i<8;i++){const cx=x-8.4+i*2.4;M.cyl(cx,.85,pz+1.6,.42,9.4,{seg:14,col:0xf4efe6});M.box(cx,.85,pz+1.6,1.1,.4,1.1,{col:0xe8e0d0});M.box(cx,10,pz+1.6,1.1,.35,1.1,{col:0xe8e0d0})}
 M.box(x,10.25,pz,19,1.4,5.2,{c:C.STONE,col:stone});M.gable(x,11.65,pz,19,5.2,3.2,{cell:C.STONE,col:0xd8d0c0,wall:C.STONE,wcol:stone,axis:'z',ov:.2});
 // inscription au fronton
 const tc=canvas(1024,128),tx=tc.getContext('2d');tx.fillStyle='#efe6d6';tx.fillRect(0,0,1024,128);tx.fillStyle='#6a5a44';tx.font='600 64px Georgia,serif';tx.textAlign='center';tx.textBaseline='middle';tx.fillText('ASSEMBLÉE GÉNÉRALE',512,68);
 const tt=new THREE.CanvasTexture(tc);tt.colorSpace=THREE.SRGBColorSpace;const ins=new THREE.Mesh(new THREE.PlaneGeometry(14,1.2),new THREE.MeshStandardMaterial({map:tt,roughness:.9}));ins.position.set(x,10.95,pz+2.62);shell.add(ins);
 // drapeaux
 for(const s of [-1,1]){M.cyl(x+s*14,.45,pz+4,.1,14,{seg:6,col:0xdddddd});M.box(x+s*14+.05,11.6,pz+4,.04,1.6,2.6,{col:s<0?0x2f6fb0:0x8b5cf6})}
 // ---- intérieur ----
 L.cyl(x,.45,z,inner,.07,{seg:48,col:0x6a2a2a,top:0x7a2e30,t:0}); // moquette
 const rows=7;
 for(let k=0;k<rows;k++){const r0=8+k*1.9,y=.45+k*.42;
  // marche
  for(let i=0;i<36;i++){const a0=i/36*Math.PI,a1=(i+1)/36*Math.PI;const P=(a,r,h)=>V(x+Math.cos(a)*r,h,z+Math.sin(a)*r);
   L.quad(P(a0,r0,y+.42),P(a1,r0,y+.42),P(a1,r0+1.9,y+.42),P(a0,r0+1.9,y+.42),0,0x7a2e30,[0,0],[1,0],[1,1],[0,1]);
   L.quad(P(a1,r0,y),P(a0,r0,y),P(a0,r0,y+.42),P(a1,r0,y+.42),C.WOOD,wood,[0,0],[1,0],[1,.2],[0,.2])}
  // sièges : allées à 45° et 135°
  const n=Math.round(Math.PI*(r0+.9)/1.05);
  for(let i=0;i<n;i++){const a=(i+.5)/n*Math.PI;if(Math.abs(a-Math.PI/4)<.06||Math.abs(a-3*Math.PI/4)<.06||Math.abs(a-Math.PI/2)<.05)continue;
   const sx=x+Math.cos(a)*(r0+.95),sz=z+Math.sin(a)*(r0+.95),rot=-a-Math.PI/2+Math.PI;
   L.at(sx,y+.42,sz,Math.atan2(Math.cos(a),Math.sin(a)),m=>{m.box(0,0,0,.7,.45,.6,{col:0x3a2a22});m.box(0,.45,.05,.72,.12,.62,{col:red});m.box(0,.45,.33,.72,.8,.12,{col:red});m.box(0,.3,-.45,.9,.6,.12,{col:wood,top:0x5a3a24})});
   seats.push({x:sx,z:sz,y:y+.42+.55,rot:Math.atan2(-Math.cos(a),-Math.sin(a)),row:k})}}
 // perchoir et tribune (côté nord)
 L.box(x,.45,z+3,16,1.4,4,{c:C.PLAIN,col:wood,top:0x6a4630});L.box(x,1.85,z+2.2,6,1.6,2.4,{c:C.PLAIN,col:wood,top:0x6a4630});
 L.box(x,.45,z+6.2,2.2,1.25,1.2,{c:C.PLAIN,col:wood,top:0x5a3a24});N.box(x,1.6,z+6.83,1.4,.25,.02,{col:0xf5b82e});
 seats.push({x,z:z+1.4,y:3.6,rot:0,president:true});
 // grand écran
 const sc=canvas(1024,512);screenTex=new THREE.CanvasTexture(sc);screenTex.colorSpace=THREE.SRGBColorSpace;drawScreen(serverName,'Séance ouverte');
 const scr=new THREE.Mesh(new THREE.PlaneGeometry(14,7),new THREE.MeshBasicMaterial({map:screenTex,toneMapped:false}));scr.position.set(x,7.6,z+.16);cut.add(scr);
 L.box(x,4,z+.05,14.6,7.6,.1,{col:0x222222});
 // lustre central
 for(let i=0;i<12;i++){const a=i/12*TAU;N.sphere(x+Math.cos(a)*3,H-1.5,z+6+Math.sin(a)*3,.25,{col:0xfff0c8})}
 const sh=new THREE.Mesh(M.geometry(),buildingMaterial());sh.castShadow=sh.receiveShadow=true;shell.add(sh);
 const lo=new THREE.Mesh(L.geometry(),buildingMaterial());lo.castShadow=lo.receiveShadow=true;cut.add(lo);
 cut.add(new THREE.Mesh(N.geometry(),glowMat));
}
export function drawScreen(name,line){if(!screenTex)return;const c=screenTex.image,x=c.getContext('2d');
 const g=x.createLinearGradient(0,0,1024,512);g.addColorStop(0,'#1d1640');g.addColorStop(1,'#3a1f5a');x.fillStyle=g;x.fillRect(0,0,1024,512);
 x.fillStyle='#c4b5fd';x.font='600 40px system-ui,sans-serif';x.textAlign='center';x.fillText('ASSEMBLÉE GÉNÉRALE',512,120);
 x.fillStyle='#fff';x.font='800 76px system-ui,sans-serif';x.fillText(name,512,250);x.fillStyle='#f5b82e';x.font='600 44px system-ui,sans-serif';x.fillText(line,512,360);screenTex.needsUpdate=true}

/* sol praticable dans l'hémicycle (gradins) */
export function asmHeight(px,pz){const dx=px-ASM.x,dz=pz-ASM.z,r=Math.hypot(dx,dz);if(r>ASM.R+3)return null;
 if(r>ASM.R)return.45;if(dz<0)return.45;
 if(dz<5&&Math.abs(dx)<8)return 1.85; // estrade
 const k=Math.floor((r-8)/1.9);if(r<8||k<0)return .45;return .45+Math.min(k,6)*.42+.42}
export const insideAsm=(px,pz)=>{const dx=px-ASM.x,dz=pz-ASM.z;return dz>0&&Math.hypot(dx,dz)<ASM.R-.4};
/* vue en coupe quand le joueur est à l'intérieur */
export function setCutaway(on){shell.visible=!on}
