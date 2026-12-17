/* interiors.js — on entre dans (presque) tous les bâtiments.
   Chaque intérieur est généré à la volée d'après l'usage du bâtiment (banque, commerce, café, immeuble,
   bureaux, commissariat, hôpital, école, musée, cinéma, arcade, église, mairie, bibliothèque, salle de
   concert, usine, hôtel, gare…), toujours le même pour un bâtiment donné (graine), avec mobilier,
   éclairage, écrans animés, personnel et clients. Les pièces sont posées loin de la ville (hors carte) ;
   le jeu bascule ses collisions, son sol et sa caméra sur la pièce tant qu'on est dedans.
   Actions (touche E) : sortir, s'asseoir, acheter, se soigner, dormir, prendre l'ascenseur,
   braquer une caisse, un guichet ou le coffre-fort, voler une œuvre, se rendre au commissariat… */
import * as THREE from '../vendor/three.module.min.js';
import {mergeGeometries} from '../vendor/addons/utils/BufferGeometryUtils.js';
import {scene,camera,renderer} from './render.js';
import {G,teleport,sitOn} from './game.js';
import {S,save} from './data.js';
import {Person,defaultLook,sitY} from './people.js';
import {typeOf,TILE} from './buildings.js';
import {zones} from './city.js';
import {KINDS,kindOf,rectOf,doorOf,allPlaces,placeName} from './places.js';
import {gtaState,crime,scare,addLoot,WEAPONS,spawnGuard,weaponMesh,gtaPerson} from './gta.js';
import {drive} from './traffic.js';
import {doorSnd,ding,cashSound,pickup,alarm,beep} from './sfx.js';
import {rng,hash,clamp,lerp,pick,TAU,MOBILE} from './util.js';

const OX=12000,OY=900,OZ=12000;// les intérieurs vivent ici, loin de la ville
const toast=t=>G.ui.toast?.(t);
const fmt=n=>Math.round(n).toLocaleString('fr-FR')+' €';

/* ======================= Matériaux et textures ======================= */
const MC=new Map();
function mat(c,r=.7,m=0,o={}){const k=c+'|'+r+'|'+m+'|'+(o.e||0)+'|'+(o.map?.uuid||'')+'|'+(o.t||0);let M=MC.get(k);if(M)return M;
 M=new THREE.MeshStandardMaterial({color:c,roughness:r,metalness:m,map:o.map||null,emissive:o.e?new THREE.Color(o.e):new THREE.Color(c).multiplyScalar(.06),emissiveIntensity:o.e?(o.ei||1):1,transparent:!!o.t,opacity:o.t||1,depthWrite:!o.t});MC.set(k,M);return M}
function ctex(w,h,draw,rep){const c=document.createElement('canvas');c.width=w;c.height=h;draw(c.getContext('2d'),w,h);const t=new THREE.CanvasTexture(c);t.colorSpace=THREE.SRGBColorSpace;t.wrapS=t.wrapT=THREE.RepeatWrapping;t.anisotropy=4;if(rep)t.repeat.set(rep[0],rep[1]);return t}
const TX={};
function tex(k){if(TX[k])return TX[k];let t;
 if(k==='tile')t=ctex(256,256,(x)=>{x.fillStyle='#e9e6df';x.fillRect(0,0,256,256);x.fillStyle='#d9d5cc';for(let i=0;i<4;i++)for(let j=0;j<4;j++)if((i+j)%2)x.fillRect(i*64,j*64,64,64);x.strokeStyle='#bdb8ad';x.lineWidth=2;for(let i=0;i<=4;i++){x.beginPath();x.moveTo(i*64,0);x.lineTo(i*64,256);x.stroke();x.beginPath();x.moveTo(0,i*64);x.lineTo(256,i*64);x.stroke()}});
 else if(k==='checker')t=ctex(256,256,(x)=>{for(let i=0;i<4;i++)for(let j=0;j<4;j++){x.fillStyle=(i+j)%2?'#222':'#eee';x.fillRect(i*64,j*64,64,64)}});
 else if(k==='wood')t=ctex(256,256,(x)=>{const r=rng(7);for(let i=0;i<8;i++){const v=150+r()*40|0;x.fillStyle=`rgb(${v},${v*.68|0},${v*.42|0})`;x.fillRect(0,i*32,256,32);x.fillStyle='#0002';x.fillRect(0,i*32,256,2);const o=r()*256;x.fillRect(o,i*32,2,32)}
  for(let k=0;k<400;k++){x.fillStyle=`rgba(60,30,10,${r()*.08})`;x.fillRect(r()*256,r()*256,30+r()*60,1)}});
 else if(k==='marble')t=ctex(512,512,(x)=>{x.fillStyle='#ece9e4';x.fillRect(0,0,512,512);const r=rng(3);for(let k=0;k<26;k++){x.strokeStyle=`rgba(120,115,110,${.08+r()*.18})`;x.lineWidth=.6+r()*2;x.beginPath();let px=r()*512,py=r()*512;x.moveTo(px,py);for(let s=0;s<14;s++){px+=(r()-.5)*90;py+=(r()-.3)*60;x.lineTo(px,py)}x.stroke()}
  x.strokeStyle='#cfcac2';x.lineWidth=2;x.strokeRect(0,0,512,512)});
 else if(k==='carpet')t=ctex(128,128,(x)=>{x.fillStyle='#7a2430';x.fillRect(0,0,128,128);const r=rng(5);for(let k=0;k<3000;k++){x.fillStyle=`rgba(${r()<.5?0:255},0,0,${r()*.08})`;x.fillRect(r()*128,r()*128,1,1)}x.strokeStyle='#c9a24a55';x.lineWidth=3;x.strokeRect(8,8,112,112)});
 else if(k==='concrete')t=ctex(256,256,(x)=>{x.fillStyle='#9a9a96';x.fillRect(0,0,256,256);const r=rng(9);for(let k=0;k<5000;k++){const v=r()*60|0;x.fillStyle=`rgba(${v},${v},${v},.08)`;x.fillRect(r()*256,r()*256,2,2)}x.fillStyle='#ffd21a';x.fillRect(0,124,256,8)});
 else if(k==='brick')t=ctex(256,256,(x)=>{x.fillStyle='#d8d1c4';x.fillRect(0,0,256,256);const r=rng(2);for(let j=0;j<16;j++)for(let i=0;i<5;i++){const v=150+r()*40|0;x.fillStyle=`rgb(${v},${v*.5|0},${v*.38|0})`;x.fillRect(i*56+(j%2)*28-28+2,j*16+2,52,12)}});
 else if(k==='wall')t=ctex(128,128,(x)=>{x.fillStyle='#fff';x.fillRect(0,0,128,128);const r=rng(4);for(let k=0;k<1500;k++){x.fillStyle=`rgba(0,0,0,${r()*.03})`;x.fillRect(r()*128,r()*128,2,2)}});
 else if(k==='panel')t=ctex(256,256,(x)=>{x.fillStyle='#f4f4f2';x.fillRect(0,0,256,256);x.strokeStyle='#d0d0cc';x.lineWidth=3;for(let i=0;i<=2;i++){x.beginPath();x.moveTo(i*128,0);x.lineTo(i*128,256);x.stroke();x.beginPath();x.moveTo(0,i*128);x.lineTo(256,i*128);x.stroke()}});
 return TX[k]=t}
function floorMat(k,rx,rz){const t=tex(k).clone();t.needsUpdate=true;t.repeat.set(rx,rz);return new THREE.MeshStandardMaterial({map:t,roughness:k==='marble'||k==='tile'?.25:k==='checker'?.3:.8,metalness:0,envMapIntensity:.6})}

/* ======================= Construction ======================= */
class Room{
 constructor(kind,seed){this.kind=kind;this.r=rng(seed);this.g=new THREE.Group();this.rooms=[];this.open=[];this.col=[];this.spots=[];this.seats=[];this.anim=[];this.geo=new Map();this.npc=[];this.marks=[];}
 // pièce rectangulaire (coordonnées locales, entrée en z=0)
 room(x0,z0,x1,z1,h,o={}){const R={x0,z0,x1,z1,h,o};this.rooms.push(R);return R}
 hole(x0,z0,x1,z1){this.open.push({x0,z0,x1,z1})}
 add(geo,m,x,y,z,ry=0,col=false){geo.rotateY(ry);geo.translate(x,y,z);let a=this.geo.get(m);if(!a)this.geo.set(m,a=[]);a.push(geo);if(col){geo.computeBoundingBox();const b=geo.boundingBox;this.col.push({x0:b.min.x,z0:b.min.z,x1:b.max.x,z1:b.max.z,y1:b.max.y})}return geo}
 box(w,h,d,x,y,z,m,col=false,ry=0){return this.add(new THREE.BoxGeometry(w,h,d),m,x,y+h/2,z,ry,col)}
 cyl(rt,rb,h,x,y,z,m,col=false,seg=16){return this.add(new THREE.CylinderGeometry(rt,rb,h,seg),m,x,y+h/2,z,0,col)}
 mesh(o){this.g.add(o);return o}
 spot(x,z,label,go,o={}){const s={x,z,r:o.r||1.6,label,go,cond:o.cond};this.spots.push(s);return s}
 seat(x,z,rot,y=.47){const s={x,z,rot,y,interior:true};this.seats.push(s);return s}
 // murs, sols, plafonds, lumières
 finish(){for(const R of this.rooms){const {x0,z0,x1,z1,h,o}=R,w=x1-x0,d=z1-z0,cx=(x0+x1)/2,cz=(z0+z1)/2;
   const fm=floorMat(o.floor||'tile',w/(o.fs||4),d/(o.fs||4));this.box(w,.1,d,cx,-.1,cz,fm);
   const wc=new THREE.Color(o.wall||0xf1ede6).multiplyScalar(.86).getHex();const wm=o.wallMat||mat(wc,.9,0,{map:tex(o.wtex||'wall')});const T=.2;
   const segs=(a0,a1,fix,alongX)=>{// soustrait les ouvertures
    let iv=[[a0,a1]];for(const O of this.open.concat(R.door?[R.door]:[])){const on=alongX?(O.z0-.3<fix&&O.z1+.3>fix):(O.x0-.3<fix&&O.x1+.3>fix);if(!on)continue;const b0=alongX?O.x0:O.z0,b1=alongX?O.x1:O.z1;const n=[];for(const [p,q] of iv){if(b1<=p||b0>=q){n.push([p,q]);continue}if(b0>p)n.push([p,b0]);if(b1<q)n.push([b1,q])}iv=n}
    for(const [p,q] of iv){if(q-p<.05)continue;const L=q-p,m=(p+q)/2;if(alongX)this.box(L,h,T,m,0,fix,wm);else this.box(T,h,L,fix,0,m,wm)}
    // linteau au-dessus des ouvertures
    for(const O of this.open.concat(R.door?[R.door]:[])){const on=alongX?(O.z0-.3<fix&&O.z1+.3>fix):(O.x0-.3<fix&&O.x1+.3>fix);if(!on)continue;const b0=Math.max(a0,alongX?O.x0:O.z0),b1=Math.min(a1,alongX?O.x1:O.z1);if(b1-b0<.05)continue;const oh=O.h||2.6;if(oh>=h)continue;
     if(alongX)this.box(b1-b0,h-oh,T,(b0+b1)/2,oh,fix,wm);else this.box(T,h-oh,b1-b0,fix,oh,(b0+b1)/2,wm)}};
   segs(x0,x1,z0+T/2,true);segs(x0,x1,z1-T/2,true);segs(z0,z1,x0+T/2,false);segs(z0,z1,x1-T/2,false);
   // plinthes
   const pm=mat(o.base||0x6b5b4a,.6);this.box(w-.4,.12,.03,cx,0,z0+T+.015,pm);this.box(w-.4,.12,.03,cx,0,z1-T-.015,pm);this.box(.03,.12,d-.4,x0+T+.015,0,cz,pm);this.box(.03,.12,d-.4,x1-T-.015,0,cz,pm);
   // plafond + dalles lumineuses
   this.box(w,.1,d,cx,h,cz,mat(o.ceil||0xf6f6f2,.95));const lm=mat(0xffffff,.5,0,{e:o.lightC||0xfff4dc,ei:1.6});const nx=Math.max(1,Math.round(w/4.5)),nz=Math.max(1,Math.round(d/4.5));
   if(!o.noLights)for(let i=0;i<nx;i++)for(let j=0;j<nz;j++)this.box(Math.min(1.2,w/nx*.5),.03,Math.min(1.2,d/nz*.5),x0+(i+.5)*w/nx,h-.03,z0+(j+.5)*d/nz,lm)}
  for(const [m,a] of this.geo){const g=mergeGeometries(a.map(x=>x.index?x.toNonIndexed():x),false);const me=new THREE.Mesh(g,m);me.receiveShadow=true;me.castShadow=!m.transparent;this.g.add(me)}this.geo.clear()}
 inside(lx,lz,r){for(const R of this.rooms)if(lx>R.x0+.22+r&&lx<R.x1-.22-r&&lz>R.z0+.22+r&&lz<R.z1-.22-r)return R;for(const O of this.open)if(lx>O.x0+r&&lx<O.x1-r&&lz>O.z0-.3&&lz<O.z1+.3)return O;return null}
 blockedL(lx,lz,r){if(!this.inside(lx,lz,r))return true;for(const c of this.col)if(lx>c.x0-r&&lx<c.x1+r&&lz>c.z0-r&&lz<c.z1+r&&c.y1>.25)return true;return false}}

/* ----- éléments de mobilier ----- */
const C={wood:()=>mat(0x8a5a34,.6),dark:()=>mat(0x2a2522,.6),metal:()=>mat(0xb8bcc2,.3,.8),black:()=>mat(0x141518,.5),white:()=>mat(0xf2f2ee,.5),glass:()=>mat(0xaad4ee,.05,.1,{t:.28}),
 red:()=>mat(0xb3262e,.6),green:()=>mat(0x2e7d4f,.6),leather:()=>mat(0x4a2c1c,.55),gold:()=>mat(0xd2a83a,.3,.9),fabric:c=>mat(c,.95)};
function screenTex(w,h,draw){const c=document.createElement('canvas');c.width=w;c.height=h;const t=new THREE.CanvasTexture(c);t.colorSpace=THREE.SRGBColorSpace;return{c,x:c.getContext('2d'),t,draw}}
function screen(I,w,h,x,y,z,ry,kind,res=[256,144]){const s=screenTex(res[0],res[1],kind);const m=new THREE.Mesh(new THREE.PlaneGeometry(w,h),new THREE.MeshBasicMaterial({map:s.t,toneMapped:false}));m.position.set(x,y,z);m.rotation.y=ry;I.mesh(m);I.anim.push(s);return m}
function sign(I,txt,x,y,z,ry,w=3,col='#1b1b1f',fg='#fff'){const t=ctex(512,128,(c)=>{c.fillStyle=col;c.fillRect(0,0,512,128);c.fillStyle=fg;c.font='700 64px system-ui,sans-serif';c.textAlign='center';c.textBaseline='middle';c.fillText(txt,256,68,480)});t.wrapS=t.wrapT=THREE.ClampToEdgeWrapping;
 const m=new THREE.Mesh(new THREE.PlaneGeometry(w,w/4),new THREE.MeshBasicMaterial({map:t,toneMapped:false}));m.position.set(x,y,z);m.rotation.y=ry;I.mesh(m);return m}
function counter(I,x,z,w,d,top,body){I.box(w,1,d,x,0,z,body||C.wood(),true);I.box(w+.06,.05,d+.08,x,1,z,top||mat(0x3a3a3e,.25,.2))}
function register(I,x,z,ry=0){I.box(.38,.14,.32,x,1.05,z,C.black(),false,ry);I.box(.3,.2,.04,x,1.19,z-.1,C.dark(),false,ry);I.box(.26,.16,.01,x,1.2,z-.12,mat(0x1d6e3a,.4,0,{e:0x2bd46a,ei:.8}),false,ry)}
function chair(I,x,z,rot,m){const s=Math.sin(rot),c=Math.cos(rot);m=m||C.dark();I.box(.44,.05,.42,x,.44,z,m);for(const [a,b] of [[-.18,-.17],[.18,-.17],[-.18,.17],[.18,.17]])I.box(.04,.44,.04,x+a,0,z+b,m);
 I.box(.44,.45,.04,x-s*.2,.46,z-c*.2,m,false,rot);I.seat(x+s*.02,z+c*.02,rot)}
function table(I,x,z,w,d,m,round){m=m||C.wood();if(round){I.cyl(w/2,w/2,.04,x,.72,z,m,true,24);I.cyl(.05,.05,.72,x,0,z,C.metal());I.cyl(.25,.28,.03,x,0,z,C.metal())}
 else{I.box(w,.05,d,x,.72,z,m,true);for(const [a,b] of [[-1,-1],[1,-1],[-1,1],[1,1]])I.box(.05,.72,.05,x+a*(w/2-.06),0,z+b*(d/2-.06),m)}}
function shelf(I,x,z,w,d,h,ry,prod=true){const s=mat(0xd9d9d4,.6,.3);const W=ry?d:w,D=ry?w:d;I.box(W,h,D,x,0,z,s,true);
 if(prod){const r=I.r;const cols=[0xd23f3f,0x3f7fd2,0xf0c419,0x2fa866,0xf08a24,0xffffff,0x8a4fd0,0xe86fa6];const n=Math.round(h/.45);
  for(let k=0;k<n;k++){const y=.12+k*.45;for(let sd of [-1,1]){let p=-W/2+.08;while(p<W/2-.1){const pw=.08+r()*.14,ph=.12+r()*.22;const m=mat(pick(r,cols),.5);if(ry)I.box(D*.18,ph,pw,x+sd*(D/2+.04),y,z+p+pw/2,m);else I.box(pw,ph,D*.18,x+p+pw/2,y,z+sd*(D/2+.04),m);p+=pw+.02}}}}}
function plant(I,x,z,s=1){I.cyl(.2*s,.16*s,.4*s,x,0,z,mat(0xb86a3c,.8),true);const g=mat(0x2f7a3a,.8);for(let k=0;k<6;k++){const a=k/6*TAU;I.add(new THREE.SphereGeometry(.22*s,8,6),g,x+Math.cos(a)*.14*s,.55*s+(k%2)*.2*s,z+Math.sin(a)*.14*s)}I.add(new THREE.SphereGeometry(.26*s,8,6),g,x,.85*s,z)}
function sofa(I,x,z,rot,w=2,col=0x5a6a8a){const m=C.fabric(col),s=Math.sin(rot),c=Math.cos(rot);const W=Math.abs(c)>.5?w:.9,D=Math.abs(c)>.5?.9:w;I.box(W,.42,D,x,0,z,m,true);I.box(Math.abs(c)>.5?w:.22,.5,Math.abs(c)>.5?.22:w,x-s*.34,.42,z-c*.34,m);
 for(let k=-1;k<=1;k+=2)I.box(Math.abs(c)>.5?.2:.9,.25,Math.abs(c)>.5?.9:.2,x+(Math.abs(c)>.5?k*(w/2-.1):0),.42,z+(Math.abs(c)>.5?0:k*(w/2-.1)),m);
 for(let k=-1;k<=1;k+=2)I.seat(x+(Math.abs(c)>.5?k*w/4:s*.05),z+(Math.abs(c)>.5?c*.05:k*w/4),rot,.45)}
function bed(I,x,z,rot,col=0x3d5a8a){const along=Math.abs(Math.sin(rot))>.5,W=along?2.1:1.6,D=along?1.6:2.1;I.box(W,.45,D,x,0,z,C.wood(),true);I.box(W-.06,.18,D-.06,x,.45,z,C.white());I.box(along?W*.62:W-.1,.08,along?D-.1:D*.62,x+(along?-Math.sin(rot)*W*.17:0),.63,z+(along?0:-Math.cos(rot)*D*.17),C.fabric(col));
 const hx=x+Math.sin(rot)*(along?W/2-.25:0),hz=z+Math.cos(rot)*(along?0:D/2-.25);I.box(along?.4:.6,.12,along?.6:.4,hx,.63,hz,C.white());I.box(along?.08:W,.9,along?D:.08,x+Math.sin(rot)*(along?W/2:0),0,z+Math.cos(rot)*(along?0:D/2),C.wood())}
function desk(I,x,z,rot,pc=true){table(I,x,z,1.4,.7,mat(0xd8d2c6,.5));if(pc){I.box(.5,.32,.03,x,.8,z+.15,C.black());I.box(.46,.27,.01,x,.83,z+.13,mat(0x1f5fa8,.4,0,{e:0x3b8cff,ei:.6}));I.box(.4,.02,.14,x,.77,z-.12,C.dark())}chair(I,x,z-.6,0,mat(0x2a2a30,.6))}
function painting(I,x,y,z,ry,w,h,seed){const r=rng(seed);const t=ctex(256,256*h/w|0,(c,W,H)=>{const hue=r()*360;c.fillStyle=`hsl(${hue},40%,${30+r()*40}%)`;c.fillRect(0,0,W,H);for(let k=0;k<14;k++){c.fillStyle=`hsla(${hue+r()*160-80},${50+r()*40}%,${30+r()*50}%,.8)`;c.beginPath();
  if(r()<.5)c.arc(r()*W,r()*H,10+r()*60,0,7);else c.rect(r()*W,r()*H,20+r()*90,20+r()*90);c.fill()}if(r()<.5){c.fillStyle='#ffffffaa';c.beginPath();c.arc(W*.7,H*.3,18,0,7);c.fill()}});t.wrapS=t.wrapT=THREE.ClampToEdgeWrapping;
 I.box(w+.12,h+.12,.05,x,y-h/2-.06,z,C.gold(),false,ry);const m=new THREE.Mesh(new THREE.PlaneGeometry(w,h),new THREE.MeshStandardMaterial({map:t,roughness:.8}));m.position.set(x+Math.sin(ry)*.03,y,z+Math.cos(ry)*.03);m.rotation.y=ry;I.mesh(m)}
function column(I,x,z,h,m){I.cyl(.32,.36,h,x,0,z,m||mat(0xe8e4dc,.4),true,20);I.box(.8,.2,.8,x,0,z,m||mat(0xe8e4dc,.4));I.box(.8,.2,.8,x,h-.2,z,m||mat(0xe8e4dc,.4))}
function door(I,x,z,ry,label='SORTIE'){// porte d'entrée vitrée, lumière du jour derrière
 const fr=mat(0x2b2b30,.4,.6);I.box(2.3,2.7,.12,x,0,z,fr,false,ry);const day=new THREE.Mesh(new THREE.PlaneGeometry(2,2.5),new THREE.MeshBasicMaterial({color:0xdff0ff,toneMapped:false}));day.position.set(x,1.27,z+Math.cos(ry)*.07);day.rotation.y=ry;I.mesh(day);if(!I.dayPlane)I.dayPlane=day;
 I.box(.04,2.5,.14,x,0,z,fr,false,ry);sign(I,label,x,2.95,z+Math.cos(ry)*.08,ry,1.2,'#127a3a')}
function rug(I,x,z,w,d,col){I.box(w,.012,d,x,0,z,C.fabric(col))}
function lamp(I,x,z){I.cyl(.18,.22,.04,x,0,z,C.black());I.cyl(.02,.02,1.5,x,0,z,C.metal());I.cyl(.18,.25,.3,x,1.45,z,mat(0xfff1d0,.8,0,{e:0xffd890,ei:1.2}))}
function tv(I,x,y,z,ry,w=1.4){I.box(w+.06,w*.58,.06,x,y-w*.29,z,C.black(),false,ry);return screen(I,w,w*.56,x+Math.sin(ry)*.035,y,z+Math.cos(ry)*.035,ry,'tv')}
function bookshelf(I,x,z,w,ry){const W=ry?.4:w,D=ry?w:.4;I.box(W,2.2,D,x,0,z,C.wood(),true);const r=I.r;for(let k=0;k<5;k++){let p=-w/2+.06;while(p<w/2-.08){const bw=.03+r()*.05,bh=.2+r()*.12,m=mat(pick(r,[0x7a2430,0x24507a,0x2e6b3a,0xc9a24a,0x5a3a7a,0x333333,0xd0c8b0]),.8);
  if(ry)I.box(.3,bh,bw,x+(ry>0?.06:-.06),.08+k*.42,z+p,m);else I.box(bw,bh,.3,x+p,.08+k*.42,z+.06,m);p+=bw+.005}}}
function crate(I,x,z,s=1){I.box(.9*s,.9*s,.9*s,x,0,z,mat(0xa27744,.85),true)}
function stage(I,x0,x1,z0,z1,h=.6){I.box(x1-x0,h,z1-z0,(x0+x1)/2,0,(z0+z1)/2,C.wood(),true);for(const sx of [x0+.5,x1-.5]){I.box(.7,1.3,.6,sx,h,z0+.4,C.black());I.cyl(.18,.18,.02,sx,h+.85,z0+.71,mat(0x333333,.4))}
 const L=[0xff3b6b,0x3bb0ff,0xffd21a,0x7cff6b];for(let k=0;k<4;k++)I.cyl(.12,.16,.25,x0+(k+.5)*(x1-x0)/4,3.6,(z0+z1)/2,mat(0x222222,.4,0,{e:L[k],ei:1.5}))}

/* ======================= Plans par type de bâtiment ======================= */
const W_=(R)=>clamp(Math.round(R.w*.8),10,28),D_=(R)=>clamp(Math.round(R.d*.8),10,26);
const LAYOUT={
 bank(I,R){const w=Math.max(18,W_(R)),d=Math.max(18,D_(R)),hw=w/2;I.room(-hw,0,hw,d*.62,6.5,{floor:'marble',fs:6,wall:0xe9e1d0,base:0x8a7a5a});I.room(-4,d*.62,4,d*.62+7,3.2,{floor:'concrete',fs:4,wall:0x9a9a96,wtex:'concrete'});I.hole(-1.1,d*.62-.3,1.1,d*.62+.3);
  for(const s of [-1,1])for(let k=0;k<3;k++)column(I,s*(hw-2.2),3+k*(d*.62-5)/2,6.5);rug(I,0,d*.25,3.2,d*.4,0x7a2430);
  // comptoir des guichets vitré
  const cz=d*.62-4;counter(I,0,cz,w-6,.8,mat(0x2e2a26,.25,.2),mat(0x5a3a22,.5));for(let k=-2;k<=2;k++){I.box(.03,1.4,.8,k*(w-6)/5,1.05,cz,C.metal());}I.box(w-6,1.3,.03,0,1.1,cz-.38,C.glass());
  for(let k=-1.5;k<=1.5;k++){register(I,k*(w-6)/5,cz+.1);I.npc.push({t:'staff',x:k*(w-6)/5,z:cz+1,ry:Math.PI,look:'banque'})}
  sign(I,'BANQUE DU SERVEUR',0,5.2,d*.62-.12,Math.PI,6,'#173b2a','#e8d9a8');plant(I,-hw+1.2,1.4);plant(I,hw-1.2,1.4);for(const s of [-1,1]){chair(I,s*4,4,s>0?-Math.PI/2:Math.PI/2);chair(I,s*4,5.2,s>0?-Math.PI/2:Math.PI/2)}
  // guichet automatique
  I.box(.8,1.7,.5,hw-1,0,d*.4,C.metal(),true);I.box(.5,.35,.02,hw-1.42,1.2,d*.4,mat(0x1a4a8a,.4,0,{e:0x3b8cff,ei:.7}),false,-Math.PI/2);I.spot(hw-1.9,d*.4,'💳 Retirer 200 € au distributeur',()=>{if(I.atmUsed){toast('Plafond de retrait atteint pour aujourd’hui');return}I.atmUsed=true;S.cash=(S.cash||0)+200;save();cashSound();toast('+200 € · le distributeur crache des billets')});
  // coffre-fort : porte ronde
  const vz=d*.62+7;const vault=new THREE.Group();const vd=new THREE.Mesh(new THREE.CylinderGeometry(1.4,1.4,.45,32),mat(0x9aa0a8,.3,.9));vd.rotation.x=Math.PI/2;vault.add(vd);for(let k=0;k<6;k++){const sp=new THREE.Mesh(new THREE.BoxGeometry(.08,1.2,.08),C.metal());sp.rotation.z=k/6*Math.PI;sp.position.z=-.27;vault.add(sp)}
  const hub=new THREE.Mesh(new THREE.CylinderGeometry(.25,.25,.2,16),C.gold());hub.rotation.x=Math.PI/2;hub.position.z=-.3;vault.add(hub);const piv=new THREE.Group();piv.position.set(OX-1.4,OY+1.5,OZ+vz-.4);vault.position.x=1.4;piv.add(vault);I.vault=piv;I.extra.push(piv);
  I.col.push({x0:-1.5,z0:vz-.7,x1:1.5,z1:vz-.1,y1:3,vault:true});
  for(let k=0;k<6;k++)I.box(.5,.32,.3,-3+k*.6+(k>2?.3:0),0,vz+1.2+(k%2)*.4,mat(0xd2a83a,.35,.9));I.box(3.4,2.2,.6,0,0,vz+2.6,mat(0x6b6f75,.4,.7),true);
  I.npc.push({t:'guard',x:-hw+2,z:d*.3,ry:Math.PI/2},{t:'guard',x:hw-3,z:cz-2,ry:-Math.PI/2});for(let k=0;k<3;k++)I.npc.push({t:'client'});
  I.heists=[{x:0,z:cz-1.2,label:'💰 Braquer les guichets',dur:9,loot:[3000,6500],stars:3,key:'guichet'},{x:0,z:vz-1.4,label:'🔓 Forcer le coffre-fort',dur:22,loot:[22000,38000],stars:4,key:'coffre',vault:true}];
  I.door(0,0)},
 shop(I,R,o={}){const w=W_(R),d=D_(R),hw=w/2;I.room(-hw,0,hw,d,3.6,{floor:'tile',fs:2.4,wall:0xf3f1ec});const cx=-hw+2.4;counter(I,cx,3,2.6,.8,null,mat(0xc0392b,.5));register(I,cx,3.1);I.npc.push({t:'staff',x:cx,z:3.9,ry:Math.PI,look:'vendeur'});
  const nr=Math.max(1,Math.floor((w-6)/2.6));for(let i=0;i<nr;i++)shelf(I,-hw+5.4+i*2.6,d*.55,.7,1,1.7,1);for(let k=0;k<Math.floor((w-1)/2.2);k++)shelf(I,-hw+1.4+k*2.2,d-.7,2,.5,2,0);
  // frigos lumineux
  for(let k=0;k<3;k++){I.box(1.2,2.1,.7,hw-.6,0,d*.3+k*1.25,mat(0xdfe6ea,.3,.4),true);I.box(.02,1.8,1.1,hw-.96,.2,d*.3+k*1.25,mat(0xcfeaff,.1,0,{e:0xa8d8ff,ei:.5,t:.55}))}
  sign(I,o.title||KINDS.shop.n.toUpperCase(),cx,2.7,4.75,Math.PI,2.4,o.col||'#5a2a8a');for(let k=0;k<2;k++)I.npc.push({t:'client'});
  I.spot(cx+.2,1.9,'🛒 Acheter un en-cas (5 €, +santé)',()=>buy(5,'En-cas avalé · +25 santé',25));I.heists=[{x:cx,z:1.9,label:'💵 Braquer la caisse',dur:7,loot:[500,1800],stars:2,key:'caisse'}];plant(I,hw-1,1);I.door(0,0)},
 food(I,R){const w=W_(R),d=D_(R),hw=w/2;I.room(-hw,0,hw,d,3.4,{floor:'wood',fs:3,wall:0xe9dcc6,base:0x5a3a22});counter(I,hw-2,d-2.4,3.4,.8,mat(0x2a2a2a,.25),C.wood());register(I,hw-2.6,d-2.3);
  I.box(.4,.6,.4,hw-1.2,1.05,d-2.4,C.metal());I.box(4,.03,.6,hw-2,1.9,d-.4,C.wood());for(let k=0;k<5;k++)I.cyl(.06,.05,.16,hw-3.6+k*.4,1.93,d-.4,mat(pick(I.r,[0xffffff,0xd23f3f,0x3f7fd2]),.4));
  I.npc.push({t:'staff',x:hw-2,z:d-1.6,ry:Math.PI,look:'serveur'});sign(I,'CAFÉ · RESTO',hw-2,2.6,d-.12,Math.PI,2.4,'#5a3a22','#ffe0b0');
  const nt=Math.max(2,Math.floor((w-5)/2.8)),nz=Math.max(1,Math.floor((d-5)/3));for(let i=0;i<nt;i++)for(let j=0;j<nz;j++){const x=-hw+2+i*2.8,z=2.4+j*3;table(I,x,z,.8,.8,C.wood(),true);chair(I,x,z-.8,0);chair(I,x,z+.8,Math.PI)}
  for(let k=0;k<3;k++)I.npc.push({t:'sit'});lamp(I,-hw+.7,d-.7);I.spot(hw-2.6,d-3.4,'☕ Commander un café (3 €)',()=>buy(3,'Café bu · +10 santé · pause bien méritée',10));I.heists=[{x:hw-2.6,z:d-3.4,label:'💵 Braquer la caisse',dur:6,loot:[300,1100],stars:2,key:'caisse'}];I.door(0,0)},
 apart(I,R,o={}){// hall d'immeuble : boîtes aux lettres, ascenseur, escalier
  const w=Math.max(10,Math.min(16,W_(R))),d=Math.max(10,Math.min(14,D_(R))),hw=w/2;I.room(-hw,0,hw,d,3.4,{floor:o.hotel?'marble':'checker',fs:o.hotel?5:1.6,wall:o.hotel?0xe8dcc0:0xd9d4ca});
  for(let k=0;k<12;k++)I.box(.36,.3,.06,-hw+.6+(k%6)*.4,1+Math.floor(k/6)*.34,.25,mat(0xa8adb3,.4,.7));
  // ascenseur
  I.box(2.2,2.6,.15,0,0,d-.1,mat(0x8a8f96,.3,.8));I.box(.03,2.3,.17,0,0,d-.1,C.black());sign(I,'▲ ▼',1.4,1.5,d-.2,Math.PI,.5,'#111','#ffb020');
  I.spot(0,d-1.2,o.hotel?'🛎️ Monter à ta chambre (ascenseur)':'🛗 Prendre l’ascenseur (appartement)',()=>goFlat(o.hotel));
  // escalier décoratif
  for(let k=0;k<8;k++)I.box(1.4,.18*(k+1),.3,hw-1,0,2+k*.3,mat(0xb8b0a0,.7),true);plant(I,-hw+.8,d-.8);if(o.hotel){counter(I,-hw+2.5,d*.5,.8,3,mat(0x2a2a2a,.25),C.wood());I.npc.push({t:'staff',x:-hw+1.6,z:d*.5,ry:Math.PI/2,look:'hotel'});sign(I,'RÉCEPTION',-hw+.25,2.6,d*.5,Math.PI/2,2,'#6a4a1a')}
  for(let k=0;k<(o.hotel?2:1);k++)I.npc.push({t:'client'});I.door(0,0)},
 flat(I,R,o={}){const w=12,d=10,hw=6;I.room(-hw,0,hw,d,2.9,{floor:'wood',fs:2.5,wall:o.hotel?0xe8dcc0:0xe6ebe8,ceil:0xffffff});
  sofa(I,-2,4,Math.PI/2,2.2,o.hotel?0x7a5a3a:0x3f5f8a);tv(I,-hw+.3,1.5,4,Math.PI/2,1.6);I.box(.5,.5,1.8,-hw+.35,0,4,C.dark(),true);rug(I,-3.2,4,2.6,3,0xc9b48a);table(I,-3.4,4,.6,1.2,C.wood());
  bed(I,hw-1.6,d-1.4,Math.PI/2,o.hotel?0xf2f2f2:0x3d5a8a);lamp(I,hw-.5,d-3);
  // cuisine
  if(!o.hotel){I.box(3,.9,.6,-hw+2,0,d-.35,C.white(),true);I.box(3,.04,.62,-hw+2,.9,d-.35,mat(0x333333,.3));I.box(.8,1.9,.7,-hw+4,0,d-.4,mat(0xdcdcdc,.3,.5),true);I.box(.5,.02,.4,-hw+1.2,.93,d-.35,C.black())}
  for(let k=0;k<3;k++){const wx=-hw+2.5+k*3.2;const m=new THREE.Mesh(new THREE.PlaneGeometry(1.6,1.4),new THREE.MeshBasicMaterial({color:0xbfe2ff,toneMapped:false}));m.position.set(OX+wx,OY+1.6,OZ+d-.11);m.rotation.y=Math.PI;I.extraMesh(m);I.box(1.7,.08,.12,wx,.86,d-.12,C.white())}
  painting(I,0,1.7,.12,0,1.2,.8,I.seed+3);plant(I,hw-.6,.8);
  I.spot(hw-1.6,d-2.8,'😴 Dormir jusqu’au matin',()=>{S.opt.hour=8;save();gtaState.hp=100;G.ui.banner?.('Bonne nuit…','Il est 8 h · santé au maximum')});
  I.spot(0,1,'🛗 Redescendre (ascenseur)',()=>backDown(),{r:1.4});I.exitLabel=null;I.flat=true},
 house(I,R){const w=12,d=11,hw=6;I.room(-hw,0,hw,d,2.8,{floor:'wood',fs:2.5,wall:0xf0e8dc});sofa(I,-3,3,Math.PI/2,2.2,0x8a5a3a);tv(I,-hw+.3,1.4,3,Math.PI/2,1.3);rug(I,-3.6,3,2.4,2.6,0x5a7a4a);
  table(I,2,3,1.4,.9,C.wood());chair(I,2,2.3,0);chair(I,2,3.7,Math.PI);bed(I,hw-1.4,d-1.5,Math.PI/2,0x8a3d4a);I.box(3,.9,.6,-hw+2,0,d-.35,C.white(),true);I.box(.8,1.9,.7,-hw+4,0,d-.4,mat(0xdcdcdc,.3,.5),true);
  painting(I,0,1.6,.12,0,1,.7,I.seed+1);plant(I,hw-.6,.7);lamp(I,-hw+.6,.7);I.npc.push({t:'client'});I.spot(hw-1.4,d-2.8,'😴 Faire une sieste (passer la nuit)',()=>{S.opt.hour=8;save();gtaState.hp=100;G.ui.banner?.('Bonne nuit…','Il est 8 h')});I.door(0,0)},
 office(I,R){const w=W_(R),d=D_(R),hw=w/2;I.room(-hw,0,hw,d,3.4,{floor:'carpet',fs:2,wall:0xeef0f2,ceil:0xf8f8f8,wtex:'panel'});counter(I,0,3,3.4,.8,mat(0xffffff,.3),mat(0x2a3a5a,.4));I.npc.push({t:'staff',x:0,z:3.8,ry:Math.PI,look:'bureau'});
  sign(I,'ACCUEIL',0,2.6,4.6,Math.PI,2,'#1f3a6a');const nx=Math.max(1,Math.floor((w-2)/3)),nz=Math.max(1,Math.floor((d-7)/2.4));for(let i=0;i<nx;i++)for(let j=0;j<nz;j++){const x=-hw+2+i*3,z=6.5+j*2.4;desk(I,x,z,0);if(I.r()<.5)I.npc.push({t:'sitdesk',x,z:z-.6})}
  plant(I,-hw+.7,.8);plant(I,hw-.7,.8);I.npc.push({t:'client'});for(let k=0;k<3;k++)tv(I,-hw+.3,1.6,6+k*3,Math.PI/2,1);I.door(0,0)},
 police(I,R){const w=Math.max(14,W_(R)),d=Math.max(14,D_(R)),hw=w/2;I.room(-hw,0,hw,d,3.4,{floor:'tile',fs:2,wall:0xdfe6ee});counter(I,0,4,5,.8,mat(0x2a2a2e,.3),mat(0x22385a,.5));I.box(5,1.2,.03,0,1.05,3.62,C.glass());
  I.npc.push({t:'cop',x:-1,z:5,ry:Math.PI},{t:'cop',x:1.5,z:5,ry:Math.PI});sign(I,'POLICE NATIONALE',0,2.7,4.45,Math.PI,3,'#13306a');for(let k=0;k<4;k++)chair(I,-hw+1,1.5+k*.7,Math.PI/2);
  // cellules
  for(let c=0;c<3;c++){const x0=-hw+.4+c*(w-.8)/3,x1=x0+(w-.8)/3-.2;for(let b=x0+.1;b<x1;b+=.18)I.box(.04,3,.04,b,0,d-3.2,C.metal(),false);I.col.push({x0,z0:d-3.25,x1,z1:d-3.15,y1:3});I.box(1.6,.4,.7,(x0+x1)/2,0,d-.6,C.metal(),true)}
  I.spot(0,2.8,'🚔 Se rendre (payer l’amende, effacer les étoiles)',()=>surrender(),{cond:()=>gtaState.stars>0});I.door(0,0)},
 hospital(I,R){const w=Math.max(14,W_(R)),d=Math.max(14,D_(R)),hw=w/2;I.room(-hw,0,hw,d,3.4,{floor:'tile',fs:1.6,wall:0xeef6f4,lightC:0xf0ffff});counter(I,-hw+3,3,4,.8,mat(0xffffff,.3),mat(0x2a8a7a,.5));I.npc.push({t:'staff',x:-hw+3,z:3.8,ry:Math.PI,look:'medecin'});
  sign(I,'URGENCES',-hw+3,2.6,4.5,Math.PI,2.2,'#b32030');for(let k=0;k<Math.floor((w-2)/2.6);k++){const x=-hw+1.6+k*2.6;bed(I,x,d-1.4,0,0xcfe8f0);I.box(.05,2,1.6,x+1.2,0,d-1.4,mat(0x9ad0e0,.8,0,{t:.7}));if(I.r()<.5)I.npc.push({t:'lie',x,z:d-1.2})}
  for(let k=0;k<4;k++)chair(I,hw-1,1.5+k*.7,-Math.PI/2);I.spot(-hw+3,2,'🩺 Se faire soigner (50 €)',()=>{if(gtaState.hp>=100){toast('Tu es en pleine forme.');return}if(!pay(50))return;gtaState.hp=100;ding();toast('Soigné·e : santé au maximum')});I.door(0,0)},
 school(I,R){const w=Math.max(12,W_(R)),d=Math.max(12,D_(R)),hw=w/2;I.room(-hw,0,hw,d,3.4,{floor:'wood',fs:3,wall:0xf2ead8});I.box(4,1.3,.05,0,1,d-.15,mat(0x1d3a2a,.9));sign(I,'Bonjour la classe !',0,1.65,d-.18,Math.PI,3,'#1d3a2a','#f5f5e8');table(I,0,d-1.6,1.6,.7,C.wood());
  for(let i=-2;i<=2;i++)for(let j=0;j<Math.floor((d-5)/1.6);j++){table(I,i*2,2+j*1.6,1,.6,mat(0xc8a878,.6));chair(I,i*2,1.5+j*1.6,0,mat(0x3a6ab0,.6));if(I.r()<.35)I.npc.push({t:'sitat',x:i*2,z:1.5+j*1.6})}I.npc.push({t:'staff',x:0,z:d-2.4,ry:0,look:'prof'});I.door(0,0)},
 museum(I,R){const w=Math.max(16,W_(R)),d=Math.max(16,D_(R)),hw=w/2;I.room(-hw,0,hw,d,5.5,{floor:'marble',fs:5,wall:0xf4f0e8});for(let k=0;k<Math.floor(w/3.2);k++){painting(I,-hw+1.8+k*3.2,2.4,d-.12,Math.PI,1.6,1.1,I.seed+k);painting(I,-hw+1.8+k*3.2,2.4,.12,0,1.4,1,I.seed+40+k)}
  for(let k=0;k<3;k++){const x=-4+k*4;I.box(1,1.1,1,x,0,d*.5,mat(0xffffff,.4),true);if(k===1){I.add(new THREE.IcosahedronGeometry(.45,0),C.gold(),x,1.6,d*.5)}else I.add(new THREE.TorusKnotGeometry(.28,.09,64,8),mat(0x8a8f96,.3,.8),x,1.6,d*.5)}
  I.box(6,.05,.05,0,.9,d*.5-1,mat(0xb3262e,.6));I.npc.push({t:'guard',x:hw-1.5,z:2,ry:-Math.PI/2});for(let k=0;k<3;k++)I.npc.push({t:'client'});
  I.heists=[{x:0,z:d*.5-1.3,label:'🖼️ Voler l’œuvre en or',dur:10,loot:[9000,16000],stars:3,key:'oeuvre'}];I.door(0,0)},
 cinema(I,R){const w=Math.max(14,W_(R)),d=Math.max(16,D_(R)),hw=w/2;I.room(-hw,0,hw,6,3.4,{floor:'carpet',fs:2});I.room(-hw,6,hw,d+6,6,{floor:'carpet',fs:2,wall:0x2a1a22,ceil:0x1a1218,noLights:true});I.hole(-1.2,5.7,1.2,6.3);
  counter(I,-hw+2.5,3,3,.8,null,mat(0xb3262e,.5));I.npc.push({t:'staff',x:-hw+2.5,z:3.8,ry:Math.PI,look:'cine'});sign(I,'POP-CORN',-hw+2.5,2.6,4.5,Math.PI,1.8,'#b3262e','#ffe8a0');
  screen(I,w-2.5,(w-2.5)*.42,0,3.4,d+5.85,Math.PI,'movie',[384,160]);for(let j=0;j<Math.floor((d-4)/1.4);j++){const z=d+3.6-j*1.4;I.box(w-2,.2*j,1.3,0,0,z,mat(0x3a1a22,.9));for(let i=-hw+1.5;i<hw-1.2;i+=.75){chair(I,i,z,Math.PI,mat(0x8a1a2a,.8));const S_=I.seats[I.seats.length-1];S_.y=.47+.2*j}}
  for(let k=0;k<5;k++)I.npc.push({t:'sit'});I.spot(-hw+2.5,2,'🍿 Pop-corn (4 €)',()=>buy(4,'Pop-corn !',8));I.door(0,0)},
 arcade(I,R){const w=W_(R),d=D_(R),hw=w/2;I.room(-hw,0,hw,d,3.4,{floor:'carpet',fs:1.5,wall:0x1a1430,ceil:0x0e0b1c,lightC:0xff6bd8});const r=I.r;
  for(let k=0;k<Math.floor((w-2)/1.2);k++)for(const z of [d-.6,d*.45]){const x=-hw+1+k*1.2;const c=pick(r,[0xff3b6b,0x3bb0ff,0x7cff6b,0xffd21a,0xb06bff]);I.box(.9,1.9,.8,x,0,z,C.black(),true);I.box(.92,.2,.82,x,1.9,z,mat(c,.4,0,{e:c,ei:1.2}));
   screen(I,.62,.5,x,1.45,z-.41,Math.PI,'game'+(k%3),[128,104])}
  I.npc.push({t:'staff',x:-hw+1.6,z:2.6,ry:Math.PI/2,look:'arcade'});counter(I,-hw+.9,2.6,.8,2,null,mat(0x3b2a6a,.5));for(let k=0;k<4;k++)I.npc.push({t:'client'});
  I.spot(0,d*.45-1.1,'🕹️ Jouer une partie (1 €)',()=>{if(!pay(1))return;const sc=Math.floor(Math.random()*90000);ding();toast('Score : '+sc.toLocaleString('fr-FR')+(sc>70000?' · nouveau record !':''))});I.door(0,0)},
 church(I,R){const w=Math.max(12,W_(R)),d=Math.max(18,D_(R)),hw=w/2;I.room(-hw,0,hw,d,8,{floor:'marble',fs:4,wall:0xe8e0d0,noLights:true});for(let j=0;j<Math.floor((d-6)/1.4);j++)for(const s of [-1,1]){I.box(hw-2,.5,.5,s*(hw/2+.5),0,2.5+j*1.4,C.wood(),true);I.box(hw-2,.6,.08,s*(hw/2+.5),.5,2.75+j*1.4,C.wood());}
  I.box(2.4,1.1,1,0,0,d-2,mat(0xf2efe8,.4),true);I.box(.1,1.2,.1,0,1.1,d-2,C.gold());I.box(.6,.1,.1,0,1.85,d-2,C.gold());
  for(let k=0;k<4;k++)for(const s of [-1,1]){const c=pick(I.r,[0xd23f3f,0x3f7fd2,0xf0c419,0x2fa866,0x8a4fd0]);I.box(.05,3,1.2,s*(hw-.12),2.5,3+k*(d-6)/3,mat(c,.3,0,{e:c,ei:.9,t:.85}))}
  for(let k=0;k<6;k++)I.cyl(.05,.05,.3,-1+k*.4,1.1,d-1.6,mat(0xfff1d0,.5,0,{e:0xffc060,ei:1.5}));for(let k=0;k<2;k++)I.npc.push({t:'sit'});I.npc.push({t:'staff',x:0,z:d-3,ry:Math.PI,look:'pretre'});I.door(0,0)},
 townhall(I,R){const w=Math.max(16,W_(R)),d=Math.max(14,D_(R)),hw=w/2;I.room(-hw,0,hw,d,5,{floor:'marble',fs:4,wall:0xeae4d6});for(let k=0;k<4;k++)column(I,-hw+2+k*(w-4)/3,d*.5,5);counter(I,0,d-2.5,6,.8,null,mat(0x2a3a6a,.5));sign(I,'ÉTAT CIVIL',0,2.7,d-.15,Math.PI,2.6,'#2a3a6a');
  I.npc.push({t:'staff',x:-1.5,z:d-1.7,ry:Math.PI,look:'mairie'},{t:'staff',x:1.5,z:d-1.7,ry:Math.PI,look:'mairie'});for(let k=0;k<5;k++)chair(I,-hw+1,1.5+k*.7,Math.PI/2);for(let k=0;k<2;k++)I.npc.push({t:'client'});rug(I,0,d*.35,2.4,d*.5,0x2a3a6a);I.door(0,0)},
 library(I,R){const w=Math.max(12,W_(R)),d=Math.max(12,D_(R)),hw=w/2;I.room(-hw,0,hw,d,3.8,{floor:'wood',fs:3,wall:0xe6dcc8});for(let k=0;k<Math.floor((w-2)/1.8);k++)bookshelf(I,-hw+1.2+k*1.8,d-.4,1.6,0);
  for(let j=0;j<2;j++)for(let i=-1;i<=1;i++){table(I,i*3,4+j*3,2,1,C.wood());chair(I,i*3-.5,3.4+j*3,0);chair(I,i*3+.5,4.6+j*3,Math.PI);lamp(I,i*3+.8,4+j*3-.3)}for(let k=0;k<3;k++)I.npc.push({t:'sit'});counter(I,hw-2,2,2.4,.8,null,C.wood());I.npc.push({t:'staff',x:hw-2,z:2.8,ry:Math.PI,look:'biblio'});I.door(0,0)},
 culture(I,R){const w=Math.max(14,W_(R)),d=Math.max(14,D_(R)),hw=w/2;I.room(-hw,0,hw,d,6,{floor:'wood',fs:3,wall:0x1e1a24,ceil:0x15121a,lightC:0xffc0e0});stage(I,-hw+1,hw-1,d-5,d-.4);
  for(let k=0;k<3;k++)I.npc.push({t:'stage',x:-2+k*2,z:d-2.6});for(let k=0;k<6;k++)I.npc.push({t:'dance'});counter(I,-hw+2,2.5,2.8,.8,null,C.dark());I.npc.push({t:'staff',x:-hw+2,z:3.3,ry:Math.PI,look:'bar'});
  screen(I,w*.5,w*.2,0,4.6,d-.15,Math.PI,'eq',[256,96]);I.spot(-hw+2,1.6,'🥤 Boisson (4 €)',()=>buy(4,'Rafraîchi·e !',8));I.door(0,0)},
 factory(I,R){const w=Math.max(18,W_(R)),d=Math.max(16,D_(R)),hw=w/2;I.room(-hw,0,hw,d,7,{floor:'concrete',fs:6,wall:0xb8b4aa,wtex:'brick',lightC:0xfff8e0});const r=I.r;
  for(let k=0;k<3;k++){const x=-hw+4+k*(w-8)/2;I.box(3,2.2,2,x,0,d*.55,mat(pick(r,[0x3a6ab0,0xe2742d,0x2e7d4f]),.5,.4),true);I.cyl(.4,.4,1.2,x,2.2,d*.55,C.metal());I.box(3.4,.3,.6,x,.9,d*.55-1.4,C.black())}
  for(let k=0;k<10;k++)crate(I,-hw+1+r()*(w-2),d-1.2-r()*2,.8+r()*.4);I.box(1.2,1.8,2.2,hw-2,0,3,mat(0xf0c419,.5,.2),true);for(let k=0;k<2;k++)I.npc.push({t:'worker'});I.door(0,0)},
 fire(I,R){const w=Math.max(14,W_(R)),d=Math.max(14,D_(R)),hw=w/2;I.room(-hw,0,hw,d,6,{floor:'concrete',fs:5,wall:0xd8d0c4,wtex:'brick'});I.box(2.6,2.6,7,0,0,d*.5,mat(0xc0282a,.4,.3),true);I.box(2.4,.3,6.6,0,2.6,d*.5,C.metal());
  for(const s of [-1,1])for(const z of [d*.5-2.5,d*.5+2.5])I.cyl(.5,.5,.4,s*1.25,.1,z,C.black());for(let k=0;k<6;k++)I.box(.5,2,.45,-hw+.5+k*.55,0,d-.4,mat(0xb33a2a,.5),true);I.npc.push({t:'worker'},{t:'worker'});I.door(0,0)},
 station(I,R){const w=Math.max(16,W_(R)),d=Math.max(14,D_(R)),hw=w/2;I.room(-hw,0,hw,d,7,{floor:'marble',fs:4,wall:0xe8e0d0});screen(I,6,1.6,0,4.6,d-.15,Math.PI,'board',[384,104]);for(let k=0;k<3;k++){I.box(3,.45,.5,-4+k*4,0,d*.5,C.wood(),true);for(let s=0;s<4;s++)I.seat(-5.1+k*4+s*.75,d*.5-.15,Math.PI)}
  counter(I,hw-2.5,3,3,.8,null,mat(0x2a3a6a,.5));I.npc.push({t:'staff',x:hw-2.5,z:3.8,ry:Math.PI,look:'gare'});for(let k=0;k<4;k++)I.npc.push({t:'client'});I.door(0,0)}};
LAYOUT.gas=(I,R)=>LAYOUT.shop(I,R,{title:'STATION · BOUTIQUE',col:'#a8820a'});LAYOUT.pharma=(I,R)=>LAYOUT.shop(I,R,{title:'PHARMACIE',col:'#1a8a4a'});
LAYOUT.hotel=(I,R)=>LAYOUT.apart(I,R,{hotel:true});LAYOUT.gym=LAYOUT.factory;

/* ======================= Entrer / sortir ======================= */
let cur=null,stack=[],fade=null,light=null;
const rnd=(a,b)=>a+Math.random()*(b-a);
function fadeTo(f){if(!fade){fade=document.createElement('div');fade.style.cssText='position:fixed;inset:0;background:#000;opacity:0;pointer-events:none;z-index:80;transition:opacity .22s';document.body.append(fade)}fade.style.opacity='1';setTimeout(()=>{f();setTimeout(()=>fade.style.opacity='0',60)},230)}
function build(kind,z,b,opt={}){const seed=hash((z?z.id:'x')+':'+(b?b.x+','+b.z:'0')+kind);const I=new Room(kind,seed);I.seed=seed;I.extra=[];I.extraMesh=m=>I.extra.push(m);
 I.door=(x,zz)=>{I.rooms[0].door={x0:x-1.1,z0:-.3,x1:x+1.1,z1:.3,h:2.7};door(I,x,.14,0);I.spot(x,1.1,'🚪 Sortir',()=>leave(),{r:1.5})};
 const R=b?rectOf(z,b):{w:16,d:16};(LAYOUT[kind]||LAYOUT.office)(I,R,opt);I.finish();I.g.position.set(OX,OY,OZ);scene.add(I.g);for(const e of I.extra){if(e.parent!==scene&&!e.parent)scene.add(e)}
 I.blocked=(x,zz,r=.35)=>I.blockedL(x-OX,zz-OZ,r);I.entry={x:OX,z:OZ+1.8};
 I.floor=OY;I.name=b?placeName(z,b,kind):KINDS[kind]?.n||'Intérieur';return I}
function spawnNpcs(I){const L=[];let extra=0;const CAP=MOBILE?7:12;I.npc=I.npc.filter(n=>/staff|guard|cop|stage/.test(n.t)||extra++<CAP);const pt=()=>{for(let k=0;k<40;k++){const R=I.rooms[Math.floor(I.r()*I.rooms.length)],x=lerp(R.x0+1,R.x1-1,I.r()),z=lerp(R.z0+1.5,R.z1-1,I.r());if(!I.blockedL(x,z,.4))return[x,z]}return[0,2]};
 for(const n of I.npc){const look=defaultLook((n.look||n.t)+I.seed+L.length,null,false);if(n.t==='cop'||n.t==='guard')Object.assign(look,{top:'veste',topC:n.t==='cop'?0x1c2b4d:0x2a2a2a,botC:0x1a2338,acc:n.t==='cop'?['casquette']:[],trait:'sportif'});
  const p=new Person(look,{q:.75});I.g.parent.add(p.group);let x=n.x,z=n.z;if(x==null){if(n.t==='sit'||n.t==='dance'||n.t==='client'||n.t==='worker'){[x,z]=pt()}else{x=0;z=2}}
  const o={p,t:n.t,indoor:true,home:[x,z],tgt:null,tt:rnd(1,5),cop:false};p.pos={x:OX+x,z:OZ+z};p.group.position.set(OX+x,OY,OZ+z);p.group.rotation.y=n.ry??I.r()*TAU;
  if(n.t==='sit'||n.t==='sitat'||n.t==='sitdesk'){const s=I.seats.filter(s=>!s.taken).sort((a,b)=>Math.hypot(a.x-x,a.z-z)-Math.hypot(b.x-x,b.z-z))[0];if(s){s.taken=true;p.pos={x:OX+s.x,z:OZ+s.z};p.group.position.set(OX+s.x,OY+s.y-sitY(p),OZ+s.z);p.group.rotation.y=s.rot;p.sit=1;o.seat=s}}
  if(n.t==='lie'){p.knock(0,0,0);p.rag.state='down';p.rag.back=true;p.koT=1e9;p.group.position.y=OY+.62}
  if(n.t==='guard'||n.t==='cop')p.hold('pistol',weaponMesh('pistol'));
  L.push(o)}I.people=L}
/* ======================= Streaming (façon jeux en monde ouvert) =======================
   En approchant d'une porte, l'intérieur est préparé en arrière-plan (caché) ; on entre en passant la porte,
   sans écran noir : fondu enchaîné, et la porte vitrée montre la vraie rue (vue capturée depuis le seuil). */
let pre=null,cool=0,lastP=null;
const keyOf=(z,b,kind)=>z.id+':'+b.x+','+b.z+':'+kind;
function prebuild(z,b,kind){const k=keyOf(z,b,kind);if(pre?.key===k)return;if(pre){dispose(pre.I);pre=null}
 const I=build(kind,z,b,{});I.zone=z;I.b=b;I.kind=kind;spawnNpcs(I);hide(I);pre={key:k,I}}
function dropPre(){if(pre&&pre.I!==cur){dispose(pre.I)}pre=null}
let rt=null,rtCam=null;
function streetView(I,d){if(!I.dayPlane)return;try{if(!rt){rt=new THREE.WebGLRenderTarget(256,320);rtCam=new THREE.PerspectiveCamera(62,256/320,.3,1500)}
  const y=(G.groundY0?.(d.x+d.nx*.6,d.z+d.nz*.6)??G.player.group.position.y)+1.45;rtCam.position.set(d.x+d.nx*.4,y,d.z+d.nz*.4);rtCam.lookAt(d.x+d.nx*10,y-.4,d.z+d.nz*10);
  const vis=G.player.group.visible,mv=marks.map(m=>m.visible);G.player.group.visible=false;for(const m of marks)m.visible=false;renderer.setRenderTarget(rt);renderer.render(scene,rtCam);renderer.setRenderTarget(null);G.player.group.visible=vis;marks.forEach((m,i)=>m.visible=mv[i]);
  const m=I.dayPlane.material;m.map=rt.texture;m.color.setScalar(1);m.needsUpdate=true}catch(e){}}
function dissolve(f){let o=null;try{const cv=renderer.domElement;renderer.render(scene,camera);o=document.createElement('canvas');o.width=cv.width;o.height=cv.height;o.getContext('2d').drawImage(cv,0,0);
  o.style.cssText='position:fixed;inset:0;width:100%;height:100%;z-index:80;pointer-events:none;transition:opacity .5s ease';document.body.append(o)}catch(e){o?.remove();o=null}
 f();if(o)requestAnimationFrame(()=>requestAnimationFrame(()=>{o.style.opacity='0';setTimeout(()=>o.remove(),600)}))}
export function enterBuilding(z,b,kind,opt={}){if(cur&&!opt.sub)return;G.leaveInterior=leave;const P=G.player;if(!P)return;doorSnd();
 const go=()=>{let I;const k=!opt.sub&&keyOf(z,b,kind);
  if(k&&pre?.key===k){I=pre.I;pre=null;I.g.visible=true;for(const e of I.extra)e.visible=true;for(const n of I.people)n.p.group.visible=true}
  else{I=build(kind,z,b,opt);I.zone=z;I.b=b;I.kind=kind;spawnNpcs(I)}
  if(opt.sub){I.parentI=cur;stack.push(cur);hide(cur)}else{const d=doorOf(z,b);I.out={x:d.x+d.nx*2.2,z:d.z+d.nz*2.2,yaw:Math.atan2(d.nx,d.nz)};streetView(I,d)}
  cur=I;G.inside=I;G.indoor=I.people;if(!light){light=new THREE.PointLight(0xfff0d8,0,40,1.4);scene.add(light)}light.position.set(OX,OY+(I.rooms[0].h-.6),OZ+(I.rooms[0].z1)/2);light.intensity=I.rooms[0].h*5;light.distance=Math.max(30,I.rooms[0].z1*2);
  let sp=opt.sub?[0,1.8]:[0,2.1];if(I.blocked(OX+sp[0],OZ+sp[1],.4))for(const q of [[0,1.6],[1,2.7],[-1,2.7],[1.4,1.7],[-1.4,1.7],[0,3.6],[2,3.4],[-2,3.4],[0,1.2]])if(!I.blocked(OX+q[0],OZ+q[1],.4)){sp=q;break}
  place(OX+sp[0],OZ+sp[1],0);cool=.4;G.ui.banner?.(I.name,opt.sub?'':'Ressors par la porte d’entrée');if(gtaState.stars>0&&!opt.sub)setTimeout(()=>{if(cur===I)toast('La police te suit à l’intérieur !')},1500)};
 if(opt.sub)fadeTo(go);else dissolve(go)}
/* appelée à chaque image : préchargement près des portes, entrée et sortie en marchant */
function stream(dt){const P=G.player;if(!P)return;cool=Math.max(0,cool-dt);const v=lastP?[(P.pos.x-lastP[0])/Math.max(dt,1e-3),(P.pos.z-lastP[1])/Math.max(dt,1e-3)]:[0,0];lastP=[P.pos.x,P.pos.z];const spd=Math.hypot(v[0],v[1]);
 if(cur){if(cur.parentI||cur.heist)return;const lx=P.pos.x-OX,lz=P.pos.z-OZ,D=cur.rooms[0].door;if(lz>1.5)cur.away=true;
  // sortie en marchant : on repasse le seuil (après s'être éloigné de la porte)
  if(D&&cur.away&&cool<=0&&lz<.85&&lx>D.x0+.15&&lx<D.x1-.15&&v[1]<=.05)leave();return}
 if(G.mode!=='explore'||drive.on||G.seat||G.riding||G.aim)return;const n=near[0];if(!n)return;n.dd=Math.hypot(P.pos.x-n.d.x,P.pos.z-n.d.z);
 if(n.dd<16&&(!pre||pre.key!==keyOf(n.z,n.b,n.k))&&!NOENTER.has(n.k)&&(stream.t=(stream.t||0)+dt)>.35){stream.t=0;prebuild(n.z,n.b,n.k)}
 if(pre&&n.dd>40)dropPre();
 // entrée en marchant : tout près de la porte et en avançant vers elle
 if(cool<=0&&n.dd<1.25&&spd>.6&&!NOENTER.has(n.k)&&(v[0]*-n.d.nx+v[1]*-n.d.nz)/spd>.55)enterBuilding(n.z,n.b,n.k)}
function place(x,z,yaw){const P=G.player;P.pos={x,z};P.group.position.set(x,OY,z);P.group.rotation.y=yaw;P.vy=0;P.onGround=true;const c=G.controls;c.target.set(x,OY+1.5,z);camera.position.set(x-Math.sin(yaw)*2.6,OY+2.1,z-Math.cos(yaw)*2.6+.2)}
function hide(I){I.g.visible=false;for(const e of I.extra)e.visible=false;for(const n of I.people)n.p.group.visible=false}
function dispose(I){scene.remove(I.g);for(const e of I.extra)scene.remove(e);for(const n of I.people)n.p.group.parent?.remove(n.p.group);I.g.traverse(o=>{if(o.geometry)o.geometry.dispose()})}
export function leave(silent){if(!cur)return;const I=cur;const go=()=>{if(I.heist)stopHeist(false);dispose(I);
  if(I.parentI){cur=I.parentI;stack.pop();G.inside=cur;cur.g.visible=true;for(const e of cur.extra)e.visible=true;for(const n of cur.people)n.p.group.visible=true;G.indoor=cur.people;const s=cur.spots.find(s=>/ascenseur|chambre/.test(s.label));place(OX+(s?.x||0),OZ+(s?s.z-1:2),Math.PI);return}
  cur=null;G.inside=null;G.indoor=[];if(light)light.intensity=0;if(G.player)G.player.group.visible=!G.fp;
  for(const p of stack)dispose(p);stack=[];
  if(!silent){const o=I.out;let x=o.x,z=o.z;const nx=Math.sin(o.yaw),nz=Math.cos(o.yaw);for(let k=0;k<12&&G.blocked?.(x,z,.5);k++){x+=nx;z+=nz}teleport(x,z);G.player.group.rotation.y=o.yaw}};
 if(silent)go();else{doorSnd();if(I.parentI)fadeTo(go);else{cool=1.5;dissolve(go)}}}
function goFlat(hotel){if(!cur)return;const I=cur;enterBuilding(I.zone,I.b,'flat',{sub:true,hotel})}
function backDown(){leave()}

/* ======================= Achats, soins, reddition ======================= */
function pay(n){if((S.cash||0)<n){toast('Pas assez d’argent');return false}S.cash-=n;save();cashSound();return true}
function buy(n,msg,hp){if(!pay(n))return;gtaState.hp=Math.min(100,gtaState.hp+(hp||0));pickup();toast(msg);G.player?.attack('interact',1)}
function surrender(){const fine=Math.max(300,Math.round((S.cash||0)*.12)+gtaState.stars*400);S.cash=Math.max(0,(S.cash||0)-fine);save();gtaState.bag=0;gtaState.stars=0;gtaState.seenT=0;for(const o of gtaState.police)o.p.group.parent?.remove(o.p.group);gtaState.police=[];
 G.ui.banner?.('Tu t’es rendu·e','Amende '+fmt(fine)+' · casier effacé');}

/* ======================= Braquages intérieurs ======================= */
function startHeist(h){const I=cur;if(!I||I.heist)return;const cd=(G.heistCD?.[I.seed+h.key]||0)-Date.now();if(cd>0){toast('Déjà vidé · reviens dans '+Math.ceil(cd/60000)+' min');return}
 I.heist={h,t:0,max:rnd(h.loot[0],h.loot[1])};alarm(true);crime(h.stars,'braquage');G.player?.attack('interact',1);
 for(const n of I.people){if(n.t==='guard'){spawnGuard(n.p);n.gone=true}else if(!n.p.rag&&n.t!=='lie'){n.handsUp=h.dur+6;n.p.sit=0}}
 if(h.vault&&I.vault){I.vaultT=0}toast(h.label.replace(/^\S+ /,'')+' : reste près de l’objectif');}
function stopHeist(ok){const I=cur;if(!I?.heist)return;const H=I.heist;I.heist=null;G.heistUI=null;alarm(false);
 if(ok){addLoot(Math.round(H.max));G.jobs?.heistDone(I);(G.heistCD||(G.heistCD={}))[I.seed+H.h.key]=Date.now()+6*60000;crime(H.h.stars+1,'braquage réussi');pickup();G.ui.banner?.('BUTIN : '+fmt(H.max),'Sors et sème la police pour le garder')}
 else toast('Braquage interrompu')}
function updHeist(dt){const I=cur,H=I?.heist;if(!H)return;const P=G.player.pos,d=Math.hypot(P.x-(OX+H.h.x),P.z-(OZ+H.h.z));if(d>6||G.player.rag){stopHeist(false);return}
 H.t+=dt;if(Math.floor(H.t)!==Math.floor(H.t-dt))beep();if(H.t>=H.h.dur)stopHeist(true);G.heistUI={label:H.h.label,p:H.t/H.h.dur,left:Math.ceil(H.h.dur-H.t)}}

/* ======================= Action contextuelle (E) ======================= */
const NOENTER=new Set(['factory']);
export function interiorAction(){const P=G.player;if(!P)return null;
 if(cur){const lx=P.pos.x-OX,lz=P.pos.z-OZ;let best=null,bd=1e9;
  const armed=G.weapon>0;for(const h of cur.heists||[]){const d=Math.hypot(lx-h.x,lz-h.z);if(d<2.2&&d<bd&&!cur.heist&&armed){bd=d;best={label:h.label,go:()=>startHeist(h)}}}
  for(const s of cur.spots){if(s.cond&&!s.cond())continue;const d=Math.hypot(lx-s.x,lz-s.z);if(d<s.r&&d<bd){bd=d;best={label:s.label,go:s.go}}}
  const st=cur.seats.filter(s=>!s.taken).map(s=>[s,Math.hypot(lx-s.x,lz-s.z)]).sort((a,b)=>a[1]-b[1])[0];if(st&&st[1]<1.1&&st[1]<bd)best={label:'🪑 S’asseoir',go:()=>sitOn({x:OX+st[0].x,z:OZ+st[0].z,y:OY+st[0].y,rot:st[0].rot})};
  if(!best&&cur.heists?.length&&!armed&&cur.heists.some(h=>Math.hypot(lx-h.x,lz-h.z)<2.2))best={label:'Il te faut une arme (touches 1–6) pour braquer',go:null};
  return best}
 // dehors : porte la plus proche
 let best=null,bd=4.2;for(const z of zones.values()){const cx=z.ox+z.n*TILE/2,cz=z.oz+z.n*TILE/2;if(Math.abs(cx-P.pos.x)>z.n*TILE*.6+10||Math.abs(cz-P.pos.z)>z.n*TILE*.6+10)continue;
  for(const b of z.b){const k=kindOf(b.t);if(!k)continue;const r=rectOf(z,b);if(P.pos.x<r.x0-6||P.pos.x>r.x1+6||P.pos.z<r.z0-6||P.pos.z>r.z1+6)continue;const d=doorOf(z,b),dd=Math.hypot(P.pos.x-d.x,P.pos.z-d.z);if(dd<bd){bd=dd;best={z,b,k}}}}
 if(best){const K=KINDS[best.k];return{label:K.ic+' Entrer · '+placeName(best.z,best.b,best.k),go:()=>enterBuilding(best.z,best.b,best.k)}}
 return null}

/* ======================= Marqueurs de porte (dehors) ======================= */
const marks=[];let markT=0,near=[];
function markPool(){if(marks.length)return;for(let i=0;i<14;i++){const g=new THREE.Group();const ring=new THREE.Mesh(new THREE.RingGeometry(.55,.8,28).rotateX(-Math.PI/2),new THREE.MeshBasicMaterial({color:0xffd21a,transparent:true,opacity:.75,depthWrite:false,toneMapped:false}));ring.position.y=.06;g.add(ring);
 const ar=new THREE.Mesh(new THREE.ConeGeometry(.22,.4,4).rotateX(Math.PI),new THREE.MeshBasicMaterial({color:0xffd21a,transparent:true,opacity:.85,toneMapped:false}));ar.position.y=1.5;g.add(ar);g.visible=false;scene.add(g);marks.push(g)}}
function updMarks(dt){markPool();const P=G.player;const show=!cur&&P&&G.mode==='explore'&&!drive.on;if((markT-=dt)<=0){markT=.5;let list=[];
  if(show)for(const z of zones.values()){const cx=z.ox+z.n*TILE/2,cz=z.oz+z.n*TILE/2;if(Math.abs(cx-P.pos.x)>z.n*TILE*.5+40||Math.abs(cz-P.pos.z)>z.n*TILE*.5+40)continue;
   for(const b of z.b){const k=kindOf(b.t);if(!k)continue;const r=rectOf(z,b);if(P.pos.x<r.x0-40||P.pos.x>r.x1+40||P.pos.z<r.z0-40||P.pos.z>r.z1+40)continue;const d=doorOf(z,b),dd=Math.hypot(P.pos.x-d.x,P.pos.z-d.z),imp=KINDS[k].imp;if(dd>(imp>=2?45:imp>=1?28:14))continue;list.push({d,dd,k,z,b})}}
  list.sort((a,b)=>a.dd-b.dd);list=list.slice(0,marks.length);near=list;marks.forEach((m,i)=>{const L=list[i];m.visible=!!L;if(!L)return;const c=new THREE.Color(KINDS[L.k].col);m.children[0].material.color.copy(c);m.children[1].material.color.copy(c);m.position.set(L.d.x+L.d.nx*1.3,G.groundY0?.(L.d.x+L.d.nx*1.3,L.d.z+L.d.nz*1.3)??0,L.d.z+L.d.nz*1.3)})}
 const t=G.time;for(const m of marks)if(m.visible){m.children[1].position.y=1.45+Math.sin(t*3)*.12;m.children[1].rotation.y=t*1.5;m.children[0].material.opacity=.55+Math.sin(t*4)*.2}}

/* ======================= Mise à jour ======================= */
let animT=0;
export function updInterior(dt){updMarks(dt);stream(dt);if(!cur)return;const I=cur;updHeist(dt);
 // porte du coffre qui s'ouvre pendant le braquage
 if(I.vault){const open=I.heist?.h.vault;const tgt=open?-1.9:0;I.vault.rotation.y+=(tgt-I.vault.rotation.y)*Math.min(1,dt*.8);const c=I.col.find(c=>c.vault);if(c)c.y1=I.vault.rotation.y<-1.2?0:3}
 // habitants
 const P=G.player,aimAt=G.weapon>0&&(G.aim||WEAPONS[G.weapon]?.gun);
 for(const n of I.people){if(n.gone)continue;const p=n.p;if(n.seat&&!n.handsUp&&!n.flee&&!p.rag){p.update(dt);continue}if(n.seat&&(n.handsUp||n.flee)){n.seat.taken=false;n.seat=null;p.sit=0;p.group.position.y=OY}
  if(gtaPerson(n,dt))continue;
  const d=Math.hypot(P.pos.x-p.pos.x,P.pos.z-p.pos.z);if(aimAt&&d<7&&!p.rag&&n.t!=='lie'){n.handsUp=3}
  if(n.t==='dance'||n.t==='stage'){p.speed=0;if(!p.emote)p.play('danse',3);p.update(dt);continue}
  if(n.t==='client'||n.t==='worker'){n.tt-=dt;if(!n.tgt&&n.tt<=0){for(let k=0;k<10;k++){const R=I.rooms[Math.floor(Math.random()*I.rooms.length)],x=lerp(R.x0+1,R.x1-1,Math.random()),z=lerp(R.z0+1.5,R.z1-1,Math.random());if(!I.blockedL(x,z,.4)){n.tgt=[OX+x,OZ+z];break}}}
   if(n.tgt){const dx=n.tgt[0]-p.pos.x,dz=n.tgt[1]-p.pos.z,dd=Math.hypot(dx,dz);if(dd<.4){n.tgt=null;n.tt=rnd(2,7);p.speed=0}else{const sp=1.2,vx=dx/dd*sp*dt,vz=dz/dd*sp*dt;if(!I.blocked(p.pos.x+vx,p.pos.z+vz,.3)){p.pos.x+=vx;p.pos.z+=vz;p.speed=sp}else{n.tgt=null;n.tt=1;p.speed=0}
     p.group.rotation.y+=angD(Math.atan2(dx,dz),p.group.rotation.y)*Math.min(1,dt*8)}}else p.speed=0;p.group.position.set(p.pos.x,OY,p.pos.z)}
  else{p.speed=0;if(d<3&&!p.emote&&Math.random()<dt*.3)p.play('salut',1.5);if(d<5){const a=Math.atan2(P.pos.x-p.pos.x,P.pos.z-p.pos.z);p.group.rotation.y+=angD(a,p.group.rotation.y)*Math.min(1,dt*3)}}
  p.update(dt)}
 // écrans animés
 if((animT+=dt)>.08){animT=0;const t=G.time;for(const s of I.anim)drawScreen(s,t)}}
const angD=(a,b)=>{let d=(a-b)%TAU;if(d>Math.PI)d-=TAU;if(d<-Math.PI)d+=TAU;return d};
function drawScreen(s,t){const x=s.x,W=s.c.width,H=s.c.height,k=s.draw;
 if(k==='tv'||k==='movie'){const g=x.createLinearGradient(0,0,W,H);g.addColorStop(0,`hsl(${t*20%360},60%,35%)`);g.addColorStop(1,`hsl(${(t*20+120)%360},60%,20%)`);x.fillStyle=g;x.fillRect(0,0,W,H);
  for(let i=0;i<5;i++){x.fillStyle=`hsla(${(t*40+i*70)%360},80%,60%,.7)`;x.beginPath();x.arc(W/2+Math.sin(t*.8+i*1.3)*W*.35,H/2+Math.cos(t*.6+i)*H*.3,H*.12+i*3,0,7);x.fill()}
  if(k==='movie'){x.fillStyle='#000';x.fillRect(0,0,W,H*.1);x.fillRect(0,H*.9,W,H*.1);x.fillStyle='#fff';x.font='600 12px system-ui';x.textAlign='center';x.fillText(['« Ville du serveur : le film »','Je reviens…','FIN ?'][Math.floor(t/6)%3],W/2,H*.96)}}
 else if(k.startsWith('game')){x.fillStyle='#05050f';x.fillRect(0,0,W,H);const v=+k[4];x.fillStyle=['#7cff6b','#ff3b6b','#3bb0ff'][v];
  if(v===0){for(let i=0;i<8;i++)x.fillRect(((i*37+t*60)%W),20+i*10,10,6);x.fillRect(W/2+Math.sin(t*2)*30,H-16,20,6)}else if(v===1){x.beginPath();x.arc(W/2+Math.sin(t*3)*40,H/2+Math.cos(t*2.3)*30,8,0,7);x.fill();x.fillRect(6,H/2+Math.sin(t*3)*30-12,5,24);x.fillRect(W-11,H/2+Math.cos(t*2.3)*30-12,5,24)}
  else{for(let i=0;i<6;i++)for(let j=0;j<4;j++)if((i+j+Math.floor(t*2))%3)x.fillRect(10+i*18,10+j*12+Math.sin(t+i)*3,12,8)}x.fillStyle='#fff';x.font='700 10px monospace';x.fillText('SCORE '+(Math.floor(t*130)%99999),6,H-4)}
 else if(k==='eq'){x.fillStyle='#08040f';x.fillRect(0,0,W,H);for(let i=0;i<24;i++){const h=(Math.sin(t*6+i*.7)*.5+.5)*(Math.sin(t*2.3+i)*.3+.7)*H;x.fillStyle=`hsl(${280+i*4},90%,60%)`;x.fillRect(i*W/24+1,H-h,W/24-2,h)}}
 else if(k==='board'){x.fillStyle='#0a1a3a';x.fillRect(0,0,W,H);x.fillStyle='#ffd21a';x.font='700 15px monospace';x.fillText('DÉPARTS',8,18);const L=['Gare Ouest','Aéroport','Capitale','Gare Ouest'];
  for(let i=0;i<4;i++){const hh=(Math.floor(S.opt?.hour||12)+i)%24;x.fillStyle='#fff';x.fillText(String(hh).padStart(2,'0')+':'+(i*15%60).toString().padStart(2,'0')+'  '+L[i].padEnd(12)+(i===0&&Math.floor(t)%2?'À QUAI':''),8,38+i*18)}}
 s.t.needsUpdate=true}
/* caméra : reste dans la pièce où se trouve le joueur */
export function interiorCam(){if(!cur)return;const P=G.player,lx=P.pos.x-OX,lz=P.pos.z-OZ;const R=cur.rooms.find(R=>lx>R.x0&&lx<R.x1&&lz>R.z0&&lz<R.z1)||cur.rooms[0];
 const c=camera.position;
 // 3e personne : caméra à hauteur d'épaule, 2,2 à 3,4 m derrière (jamais collée au plafond en vue plongeante)
 if(!G.fp&&!G.aim&&!G.seat){const t=G.controls.target;let dx=c.x-t.x,dz=c.z-t.z,h=Math.hypot(dx,dz);if(h<.8){const y=P.group.rotation.y;dx=-Math.sin(y);dz=-Math.cos(y);h=1}
  const hd=clamp(h,2.2,3.4),dy=clamp(c.y-t.y,-.2,.85);c.set(t.x+dx/h*hd,t.y+dy,t.z+dz/h*hd)}
 c.x=clamp(c.x,OX+R.x0+.3,OX+R.x1-.3);c.z=clamp(c.z,OZ+R.z0+.3,OZ+R.z1-.3);if(!G.fp&&!G.aim&&!G.seat){const t=G.controls.target,h2=Math.hypot(c.x-t.x,c.z-t.z);c.y=Math.min(c.y,t.y+Math.max(.15,h2*.3))}c.y=clamp(c.y,OY+.4,OY+R.h-.25);if(!G.fp){const t=G.controls.target,near=Math.hypot(c.x-t.x,c.y-t.y,c.z-t.z)<.85;P.group.visible=!near}}
/* plan de la pièce pour la mini-carte */
export function drawInteriorMini(x,V,P){if(!cur)return false;const s=V.s;x.fillStyle='#14161c';x.fillRect(-V.w*1.5,-V.h*1.5,V.w*3,V.h*3);
 for(const R of cur.rooms){const [a,b]=P(OX+R.x0,OZ+R.z0);x.fillStyle='#3a3f4a';x.fillRect(a,b,(R.x1-R.x0)*s,(R.z1-R.z0)*s);x.strokeStyle='#cfd4dc';x.lineWidth=2;x.strokeRect(a,b,(R.x1-R.x0)*s,(R.z1-R.z0)*s)}
 x.fillStyle='#5b6170';for(const c of cur.col){const [a,b]=P(OX+c.x0,OZ+c.z0);x.fillRect(a,b,(c.x1-c.x0)*s,(c.z1-c.z0)*s)}
 for(const h of cur.heists||[]){const [a,b]=P(OX+h.x,OZ+h.z);x.fillStyle='#2fa866';x.beginPath();x.arc(a,b,5*(V.k||1),0,7);x.fill()}
 const [a,b]=P(OX,OZ);x.fillStyle='#4ade80';x.fillRect(a-1.1*s,b-.2*s,2.2*s,.4*s);return true}
export const inside=()=>cur;
