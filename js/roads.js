/* roads.js — routes libres façon Cities: Skylines : segments droits ou courbes (Bézier), plusieurs types,
   largeur réglable. Toutes les routes d'un quartier sont fusionnées en quelques maillages (un par type). */
import * as THREE from '../vendor/three.module.min.js';
import {canvas,rng,clamp} from './util.js';

/* ped : sans voitures · center : lampadaires sur le terre-plein · trees : arbres d'alignement · glow : marquage lumineux la nuit
   ico : couleur sur la mini-carte */
export const ROAD_TYPES={
 sentier:  {n:'Sentier',w:2,min:1.2,max:4,d:'Trace de terre étroite entre les herbes, pour la forêt et la montagne.',lamps:0,cars:false,ped:true,g:'Piétons'},
 chemin:   {n:'Chemin',w:3.5,min:2,max:8,d:'Terre battue et gravier, pour les parcs et la campagne.',lamps:0,cars:false,ped:true,g:'Piétons'},
 promenade:{n:'Promenade en bois',w:5,min:3,max:10,d:'Planches de bois, idéale au bord de l’eau et sur les plages.',lamps:18,cars:false,ped:true,g:'Piétons'},
 pietonne: {n:'Rue piétonne',w:7,min:4,max:16,d:'Dalles claires, bancs et lampadaires, sans voitures.',lamps:16,cars:false,ped:true,g:'Piétons'},
 piste:    {n:'Piste cyclable',w:3,min:2,max:5,d:'Asphalte rouge, deux sens, pictogrammes vélo.',lamps:24,cars:false,ped:true,g:'Piétons'},
 ruelle:   {n:'Ruelle pavée',w:5,min:3.5,max:7,d:'Passage étroit en pavés, caniveau au milieu, pour les vieux quartiers.',lamps:14,cars:false,ped:true,g:'Piétons'},
 campagne: {n:'Route de campagne',w:7,min:5,max:10,d:'Deux voies, lignes de rive blanches, bas-côtés en herbe, sans trottoirs.',lamps:0,cars:true,g:'Rues'},
 rue:      {n:'Rue',w:10,min:7,max:14,d:'Deux voies et des trottoirs.',lamps:22,cars:true,g:'Rues'},
 sensunique:{n:'Rue à sens unique',w:7,min:6,max:10,d:'Une seule voie, flèches au sol, trottoirs.',lamps:22,cars:true,g:'Rues'},
 pavee:    {n:'Rue pavée',w:9,min:7,max:13,d:'Chaussée en pavés et trottoirs en pierre, façon centre historique.',lamps:18,cars:true,g:'Rues'},
 parking:  {n:'Rue avec stationnement',w:14,min:12,max:18,d:'Deux voies et des places de parking de chaque côté.',lamps:22,cars:true,g:'Rues'},
 cyclable: {n:'Rue avec pistes cyclables',w:13,min:11,max:16,d:'Deux voies, bandes cyclables vertes et trottoirs.',lamps:22,cars:true,g:'Rues'},
 neon:     {n:'Rue néon',w:10,min:7,max:16,d:'Bitume sombre, bordures cyan et tirets magenta qui s’allument la nuit.',lamps:20,cars:true,glow:true,g:'Rues'},
 avenue:   {n:'Avenue',w:16,min:12,max:22,d:'Quatre voies, ligne centrale jaune.',lamps:26,cars:true,g:'Grands axes'},
 bus:      {n:'Avenue à voies de bus',w:20,min:16,max:24,d:'Quatre voies dont deux couloirs de bus rouges.',lamps:26,cars:true,g:'Grands axes'},
 tram:     {n:'Avenue du tramway',w:22,min:18,max:28,d:'Deux voies, et au centre les rails du tram sur un tapis de gazon.',lamps:28,cars:true,center:true,g:'Grands axes'},
 boulevard:{n:'Boulevard',w:24,min:18,max:34,d:'Quatre voies séparées par un terre-plein planté d’arbres.',lamps:30,cars:true,center:true,trees:true,g:'Grands axes'},
 grandeavenue:{n:'Grande avenue 2×3 voies',w:32,min:26,max:40,d:'Six voies, terre-plein arboré et larges trottoirs, façon Champs-Élysées.',lamps:30,cars:true,center:true,trees:true,g:'Grands axes'},
 voierapide:{n:'Voie rapide',w:22,min:18,max:30,d:'2×2 voies, bandes d’arrêt d’urgence et glissière centrale en béton, sans trottoirs.',lamps:40,cars:true,center:true,barrier:true,g:'Grands axes'}};

/* ----- Textures : motif en travers (u = 0..1), répété le long (v en mètres / L) ----- */
const texCache={};
function noise(x,W,H,r,a=.07){for(let i=0;i<W*H/60;i++){x.fillStyle=`rgba(${r()<.5?'255,255,255':'0,0,0'},${r()*a})`;x.fillRect(r()*W,r()*H,2,2)}}
function cobbles(x,r,x0,x1,H,base=[128,122,116],sz=7){for(let y=0;y<H;y+=sz){const o=(y/sz%2)*sz/2;for(let u=x0-o;u<x1;u+=sz){const k=(r()-.5)*36;x.fillStyle=`rgb(${base[0]+k},${base[1]+k},${base[2]+k*.8})`;
  x.beginPath();x.roundRect(Math.max(x0,u)+1,y+1,Math.min(sz-2,x1-Math.max(x0,u)-1),sz-2,2);x.fill()}}}
export function roadTex(type){if(texCache[type])return texCache[type];const W=256,H=256,c=canvas(W,H),x=c.getContext('2d'),r=rng(type.length*7+type.charCodeAt(0));
 const A='#4b4e54',SW='#bdb8b0',CURB='#d8d4cc';
 const band=(a,b,col)=>{x.fillStyle=col;x.fillRect(a*W,0,(b-a)*W,H)};
 const dash=(u,w,on=1,col='rgba(255,255,255,.88)')=>{x.fillStyle=col;if(on===1)x.fillRect(u*W-w/2,0,w,H);else for(let k=0;k<4;k++)x.fillRect(u*W-w/2,k*H/4,w,H/8)};
 const walks=(sw,col=SW)=>{band(0,sw,col);band(1-sw,1,col);band(sw-.012,sw,CURB);band(1-sw,1-sw+.012,CURB);for(let k=0;k<8;k++){x.fillStyle='rgba(0,0,0,.12)';x.fillRect(0,k*H/8,sw*W,1);x.fillRect((1-sw)*W,k*H/8,sw*W,1)}};
 const arrow=(u,v,dir=1,col='rgba(255,255,255,.85)')=>{x.fillStyle=col;x.beginPath();const cx=u*W,cy=v*H;x.moveTo(cx,cy-dir*22);x.lineTo(cx-10,cy-dir*6);x.lineTo(cx-4,cy-dir*6);x.lineTo(cx-4,cy+dir*20);x.lineTo(cx+4,cy+dir*20);x.lineTo(cx+4,cy-dir*6);x.lineTo(cx+10,cy-dir*6);x.closePath();x.fill()};
 const bike=(u,v,col='rgba(255,255,255,.85)')=>{x.strokeStyle=col;x.lineWidth=2.5;const cx=u*W,cy=v*H;x.beginPath();x.arc(cx,cy-12,7,0,7);x.stroke();x.beginPath();x.arc(cx,cy+12,7,0,7);x.stroke();x.beginPath();x.moveTo(cx,cy-12);x.lineTo(cx+5,cy);x.lineTo(cx,cy+12);x.stroke()};
 const word=(t,u,v,col)=>{x.save();x.translate(u*W,v*H);x.rotate(Math.PI/2);x.fillStyle=col;x.font='bold 22px sans-serif';x.textAlign='center';x.textBaseline='middle';x.fillText(t,0,0);x.restore()};
 if(type==='chemin'||type==='sentier'){band(0,1,type==='sentier'?'#8e7a5a':'#a89878');noise(x,W,H,r,.18);for(let i=0;i<500;i++){x.fillStyle=r()<.5?'rgba(120,105,80,.5)':'rgba(210,200,180,.5)';x.beginPath();x.arc(r()*W,r()*H,1+r()*2,0,7);x.fill()}
  const g=type==='sentier'?.2:.06;x.fillStyle='rgba(90,120,60,.6)';x.fillRect(0,0,W*g,H);x.fillRect(W*(1-g),0,W*g,H);
  if(type==='sentier')for(let i=0;i<260;i++){x.fillStyle=`rgba(${70+r()*40},${110+r()*40},${50+r()*20},.8)`;const u=r()<.5?r()*W*.32:W-r()*W*.32;x.fillRect(u,r()*H,2,5+r()*6)}}
 else if(type==='pietonne'){band(0,1,'#d4cdc0');noise(x,W,H,r,.08);x.strokeStyle='rgba(90,80,70,.28)';x.lineWidth=2;for(let k=0;k<=8;k++){x.beginPath();x.moveTo(0,k*H/8);x.lineTo(W,k*H/8);x.stroke();for(let j=0;j<=6;j++){const o=(k%2)*W/12;x.beginPath();x.moveTo(j*W/6+o,k*H/8);x.lineTo(j*W/6+o,(k+1)*H/8);x.stroke()}}
  x.fillStyle='#9a958c';x.fillRect(0,0,W*.04,H);x.fillRect(W*.96,0,W*.04,H)}
 else if(type==='promenade'){for(let k=0;k<32;k++){const t=(r()-.5)*30;x.fillStyle=`rgb(${150+t},${110+t*.8},${72+t*.6})`;x.fillRect(0,k*H/32,W,H/32-1.5);x.fillStyle='rgba(40,25,10,.5)';x.fillRect(0,k*H/32+H/32-1.5,W,1.5)}
  noise(x,W,H,r,.1);x.fillStyle='#5e4630';x.fillRect(0,0,W*.05,H);x.fillRect(W*.95,0,W*.05,H);x.fillStyle='rgba(30,20,10,.55)';for(let k=0;k<32;k++){x.fillRect(W*.1,k*H/32+3,2,2);x.fillRect(W*.9,k*H/32+3,2,2)}}
 else if(type==='piste'){band(0,1,'#a5503f');noise(x,W,H,r,.1);band(0,.05,'#d8d4cc');band(.95,1,'#d8d4cc');dash(.5,4,2);bike(.27,.3);bike(.73,.8)}
 else if(type==='ruelle'){band(0,1,'#77706a');cobbles(x,r,0,W,H,[120,114,108],10);band(.47,.53,'#5a5550');x.fillStyle='rgba(0,0,0,.25)';x.fillRect(W*.497,0,2,H);band(0,.03,'#9a958c');band(.97,1,'#9a958c')}
 else if(type==='pavee'){walks(.15,'#c7c0b3');cobbles(x,r,W*.15,W*.85,H,[104,98,94],8)}
 else if(type==='campagne'){band(0,1,'#525459');noise(x,W,H,r,.09);band(0,.07,'#6f8f4a');band(.93,1,'#6f8f4a');for(let i=0;i<120;i++){x.fillStyle='rgba(60,90,40,.7)';x.fillRect(r()*W*.08,r()*H,2,4);x.fillRect(W-r()*W*.08,r()*H,2,4)}
  dash(.11,3);dash(.89,3);dash(.5,3,2)}
 else if(type==='neon'){band(0,1,'#1b1c26');noise(x,W,H,r,.06);walks(.13,'#2a2b38');band(.13,.142,'#3ff2ff');band(.858,.87,'#3ff2ff');dash(.5,4,2,'#ff3fd0')}
 else if(type==='voierapide'){band(0,1,'#55575c');noise(x,W,H,r,.08);band(0,.06,'#6a6c70');band(.94,1,'#6a6c70');dash(.06,3);dash(.94,3);band(.48,.52,'#c9c6bf');band(.465,.48,'#4a4c50');band(.52,.535,'#4a4c50');
  dash(.27,2.5,2);dash(.73,2.5,2)}
 else{const sw=type==='rue'||type==='sensunique'?.16:type==='parking'||type==='cyclable'?.11:type==='grandeavenue'?.08:type==='bus'?.08:type==='tram'?.07:type==='avenue'?.12:.09;
  band(0,1,A);noise(x,W,H,r);walks(sw);
  if(type==='rue')dash(.5,3,2);
  else if(type==='sensunique'){arrow(.5,.3,1);arrow(.5,.8,1)}
  else if(type==='parking'){const p=.13;band(sw,sw+p,'#45484d');band(1-sw-p,1-sw,'#45484d');x.fillStyle='rgba(255,255,255,.8)';for(let k=0;k<4;k++){x.fillRect(sw*W,k*H/4,p*W,3);x.fillRect((1-sw-p)*W,k*H/4,p*W,3)}dash(sw+p,2.5);dash(1-sw-p,2.5);dash(.5,3,2)}
  else if(type==='cyclable'){const p=.1;band(sw,sw+p,'#3f8a55');band(1-sw-p,1-sw,'#3f8a55');dash(sw+p,3);dash(1-sw-p,3);bike(sw+p/2,.25,'rgba(255,255,255,.7)');bike(1-sw-p/2,.75,'rgba(255,255,255,.7)');dash(.5,3,2)}
  else if(type==='avenue'){x.fillStyle='#e8c040';x.fillRect(W*.5-4,0,2.5,H);x.fillRect(W*.5+1.5,0,2.5,H);dash(sw+(.5-sw)/2,2.5,2);dash(.5+(.5-sw)/2,2.5,2)}
  else if(type==='bus'){const p=.15;band(sw,sw+p,'#9a3a34');band(1-sw-p,1-sw,'#9a3a34');dash(sw+p,4);dash(1-sw-p,4);word('BUS',sw+p/2,.3,'rgba(255,255,255,.85)');word('BUS',1-sw-p/2,.8,'rgba(255,255,255,.85)');x.fillStyle='#e8c040';x.fillRect(W*.5-4,0,2.5,H);x.fillRect(W*.5+1.5,0,2.5,H)}
  else if(type==='tram'){band(.33,.67,'#5f8a44');for(let i=0;i<300;i++){x.fillStyle=`rgba(${80+r()*40},${130+r()*40},${60+r()*20},.7)`;x.fillRect(W*(.33+r()*.34),r()*H,2,3)}
   band(.33,.342,CURB);band(.658,.67,CURB);for(let k=0;k<16;k++){x.fillStyle='rgba(120,110,100,.65)';x.fillRect(W*.36,k*H/16,W*.12,4);x.fillRect(W*.52,k*H/16,W*.12,4)}
   for(const u of [.38,.46,.54,.62]){x.fillStyle='#b9bcc2';x.fillRect(W*u-1.5,0,3,H)}dash((sw+.33)/2,2.5,2);dash((.67+1-sw)/2,2.5,2)}
  else if(type==='grandeavenue'){band(.46,.54,'#6a8a46');band(.46,.47,CURB);band(.53,.54,CURB);for(const k of [1,2]){dash(sw+(.46-sw)*k/3,2.5,2);dash(.54+(.46-sw)*k/3,2.5,2)}x.fillStyle='rgba(255,255,255,.85)';x.fillRect(W*.46-5,0,2,H);x.fillRect(W*.54+3,0,2,H)}
  else{band(.44,.56,'#6a8a46');band(.44,.452,CURB);band(.548,.56,CURB);dash(sw+(.44-sw)/2,2.5,2);dash(.56+(.44-sw)/2,2.5,2);x.fillStyle='rgba(255,255,255,.85)';x.fillRect(W*.44-5,0,2,H);x.fillRect(W*.56+3,0,2,H)}}
 const t=new THREE.CanvasTexture(c);t.wrapS=t.wrapT=THREE.RepeatWrapping;t.colorSpace=THREE.SRGBColorSpace;t.anisotropy=8;t.userData={canvas:c};return texCache[type]=t}
/* lueur des rues néon : seuls les marquages brillent */
function glowTex(type){const src=roadTex(type).userData.canvas,W=src.width,H=src.height,c=canvas(W,H),x=c.getContext('2d');x.drawImage(src,0,0);const d=x.getImageData(0,0,W,H),p=d.data;
 for(let i=0;i<p.length;i+=4){const m=Math.max(p[i],p[i+1],p[i+2])-Math.min(p[i],p[i+1],p[i+2]);if(m<120){p[i]=p[i+1]=p[i+2]=0}}x.putImageData(d,0,0);const t=new THREE.CanvasTexture(c);t.wrapS=t.wrapT=THREE.RepeatWrapping;t.colorSpace=THREE.SRGBColorSpace;return t}
const matCache={};
export const glowMats=[];
export function roadMat(type){if(matCache[type])return matCache[type];const T=ROAD_TYPES[type]||{};
 const m=new THREE.MeshStandardMaterial({map:roadTex(type),bumpMap:roadTex(type),bumpScale:1.4,roughness:type==='promenade'?.8:.88,polygonOffset:true,polygonOffsetFactor:-2,polygonOffsetUnits:-4});
 if(T.glow){m.emissiveMap=glowTex(type);m.emissive=new THREE.Color(0xffffff);m.emissiveIntensity=.35;glowMats.push(m)}return matCache[type]=m}
/* aperçu dessiné (vignette du menu) : la route en courbe, vue de dessus, avec lampadaires, arbres et voitures */
const prevCache={};
export function roadPreview(type,W=150,H=92){const k=type+W+'x'+H;if(prevCache[k])return prevCache[k];const T=ROAD_TYPES[type],c=canvas(W,H),x=c.getContext('2d'),r=rng(7),src=roadTex(type).userData.canvas;
 x.fillStyle='#7da35a';x.fillRect(0,0,W,H);for(let i=0;i<W*H/40;i++){x.fillStyle=`rgba(${r()<.5?'40,70,20':'170,200,120'},${r()*.25})`;x.fillRect(r()*W,r()*H,2,2)}
 const sc=Math.min(H/38,W/60),wpx=Math.max(5,T.w*sc*(T.w>20?.85:1)),P0=[-W*.1,H*1.0],P1=[W*.45,H*.3],P2=[W*1.1,H*.85],N=Math.ceil(W*2.2),pts=[];
 for(let i=0;i<=N;i++){const t=i/N,u=1-t;pts.push([u*u*P0[0]+2*u*t*P1[0]+t*t*P2[0],u*u*P0[1]+2*u*t*P1[1]+t*t*P2[1]])}
 let s=0;const rep=Math.max(6,T.w*1.2)*sc;
 for(let i=0;i<N;i++){const [ax,ay]=pts[i],[bx,by]=pts[i+1],l=Math.hypot(bx-ax,by-ay)||1,tx=(bx-ax)/l,ty=(by-ay)/l,nx=-ty,ny=tx,row=Math.floor((s/rep)*src.height)%src.height;
  x.setTransform(nx*wpx/src.width,ny*wpx/src.width,tx,ty,ax-nx*wpx/2,ay-ny*wpx/2);x.drawImage(src,0,row,src.width,1,0,0,src.width,l+1);s+=l}
 x.setTransform(1,0,0,1,0,0);
 const at=(f,off)=>{const i=Math.min(N-1,Math.floor(f*N)),[ax,ay]=pts[i],[bx,by]=pts[i+1],l=Math.hypot(bx-ax,by-ay)||1;return[ax+(-(by-ay)/l)*off,ay+((bx-ax)/l)*off,Math.atan2(by-ay,bx-ax)]};
 if(T.trees)for(let f=.06;f<.97;f+=.09){const [px,py]=at(f,0);x.fillStyle='#3f6b2c';x.beginPath();x.arc(px,py,Math.max(2.5,wpx*.09),0,7);x.fill();x.fillStyle='rgba(255,255,255,.18)';x.beginPath();x.arc(px-1,py-1,Math.max(1,wpx*.04),0,7);x.fill()}
 if(T.barrier){x.strokeStyle='#d9d6cf';x.lineWidth=Math.max(1.5,wpx*.04);x.beginPath();pts.forEach(([px,py],i)=>i?x.lineTo(px,py):x.moveTo(px,py));x.stroke()}
 if(T.cars){const cols=['#e04a3a','#f2f2f2','#2f6fd6','#222','#f0c040','#3aa36a'];for(let f=.12,k=0;f<.95;f+=.17+r()*.1,k++){const lane=(k%2?1:-1)*wpx*(T.w>18?.3:.2)*(type==='sensunique'?0:1),[px,py,a]=at(f,lane);
   x.save();x.translate(px,py);x.rotate(a);x.fillStyle=cols[k%cols.length];const cl=Math.max(5,sc*4.4),cw=Math.max(2.6,sc*1.9);x.fillRect(-cl/2,-cw/2,cl,cw);x.fillStyle='rgba(120,180,230,.8)';x.fillRect(cl*.05,-cw/2+.6,cl*.22,cw-1.2);x.restore()}}
 if(type==='tram'){const [px,py,a]=at(.55,0);x.save();x.translate(px,py);x.rotate(a);x.fillStyle='#e9e9ee';x.fillRect(-sc*12,-sc*1.4,sc*24,sc*2.8);x.fillStyle='#d8443a';x.fillRect(-sc*12,-sc*1.4,sc*24,sc*.5);x.restore()}
 if(T.lamps){for(let f=.08,k=0;f<.97;f+=T.lamps/120,k++){const off=T.center?0:(k%2?1:-1)*(wpx/2-1.5),[px,py]=at(f,off);x.fillStyle='#fff3c4';x.beginPath();x.arc(px,py,1.8,0,7);x.fill();x.fillStyle='rgba(255,240,180,.25)';x.beginPath();x.arc(px,py,4.5,0,7);x.fill()}}
 if(T.ped&&type!=='piste'){x.fillStyle='#f4d2b0';for(let f=.2;f<.9;f+=.33){const [px,py]=at(f,wpx*.15);x.beginPath();x.arc(px,py,1.8,0,7);x.fill()}}
 if(T.glow){x.globalCompositeOperation='lighter';x.fillStyle='rgba(60,240,255,.08)';x.fillRect(0,0,W,H);x.globalCompositeOperation='source-over'}
 return prevCache[k]=c.toDataURL('image/jpeg',.85)}

/* ----- Géométrie d'un tracé ----- */
export function bez(r,t){const [ax,az]=r.a,[bx,bz]=r.b;if(!r.c)return[ax+(bx-ax)*t,az+(bz-az)*t];const [cx,cz]=r.c,u=1-t;return[u*u*ax+2*u*t*cx+t*t*bx,u*u*az+2*u*t*cz+t*t*bz]}
export function roadLen(r){let L=0,p=bez(r,0);for(let i=1;i<=16;i++){const q=bez(r,i/16);L+=Math.hypot(q[0]-p[0],q[1]-p[1]);p=q}return L}
/* points régulièrement espacés : {x,z,tx,tz,s} */
export function samplePts(r,step=2){const L=roadLen(r),n=Math.max(1,Math.ceil(L/step)),out=[];let s=0,prev=null;
 for(let i=0;i<=n;i++){const [x,z]=bez(r,i/n),[x2,z2]=bez(r,Math.min(1,i/n+.001)),[x1,z1]=bez(r,Math.max(0,i/n-.001));let tx=x2-x1,tz=z2-z1;const l=Math.hypot(tx,tz)||1;tx/=l;tz/=l;
  if(prev)s+=Math.hypot(x-prev[0],z-prev[1]);prev=[x,z];out.push({x,z,tx,tz,s})}
 return out}
/* distance d'un point à un tracé, et paramètre le plus proche */
export function roadDist(r,x,z){const P=samplePts(r,3);let best=1e9,bi=0;for(let i=0;i<P.length;i++){const d=Math.hypot(P[i].x-x,P[i].z-z);if(d<best){best=d;bi=i}}return{d:best,p:P[bi],i:bi,n:P.length}}

/* Construit les maillages d'une liste de routes. hf(x,z) = hauteur du sol ; ox,oz = décalage (coord. locales -> maillage local) */
/* Profil en travers (u = 0..1 comme la texture) : trottoirs surélevés avec bordure verticale, terre-plein central surélevé.
   Chaque palier : [u0,u1,dy] ; la chaussée est légèrement bombée (évacuation de l'eau). */
export const CURB=.15;
const SWF={pavee:.15,neon:.13,rue:.16,sensunique:.16,parking:.11,cyclable:.11,grandeavenue:.08,bus:.08,tram:.07,avenue:.12,boulevard:.09};
const MEDF={grandeavenue:[.46,.54,CURB],boulevard:[.44,.56,CURB],tram:[.33,.67,.08],voierapide:[.465,.535,.12]};
const profCache={};
export function roadProfile(t){if(profCache[t])return profCache[t];const sw=SWF[t]||0,md=MEDF[t],P=[];
 if(sw)P.push([0,sw,CURB]);const a=sw,b=1-sw;
 if(md){P.push([a,md[0],0,1]);P.push([md[0],md[1],md[2]]);P.push([md[1],b,0,1])}else P.push([a,b,0,ROAD_TYPES[t]?.cars?1:0]);
 if(sw)P.push([b,1,CURB]);return profCache[t]={sw,md,P}}
/* hauteur de surface à la fraction u (0..1) en travers ; crown : bombement de la chaussée */
export function profileY(pr,u){for(const [u0,u1,dy,cr] of pr.P)if(u>=u0-1e-4&&u<=u1+1e-4){if(!cr)return dy;const k=(u-u0)/(u1-u0||1)*2-1;return dy+.05*(1-k*k)}return 0}
export function buildRoadMeshes(list,hf,o={}){const by={},nodes=[];
 list.forEach((r,k)=>{const T=ROAD_TYPES[r.t]||ROAD_TYPES.rue,w=r.w||T.w,hw=w/2,P=samplePts(r,2),g=by[r.t]||(by[r.t]={p:[],uv:[],i:[]}),lift=.06+(k%12)*.004,pr=roadProfile(r.t);
  const Y=P.map(q=>{const nx=-q.tz,nz=q.tx;return Math.max(hf(q.x,q.z),hf(q.x+nx*hw,q.z+nz*hw),hf(q.x-nx*hw,q.z-nz*hw))+lift});
  // une bande par palier (sommets propres : arêtes nettes), avec des sous-divisions pour le bombement
  const strip=(cols)=>{const base=g.p.length/3,nc=cols.length;
   P.forEach((q,i)=>{const nx=-q.tz,nz=q.tx,v=q.s/Math.max(6,w*1.2);for(const [u,dy,uu] of cols){const off=(.5-u)*w;g.p.push(q.x+nx*off,Y[i]+dy,q.z+nz*off);g.uv.push(1-(uu??u),v)}});
   for(let i=0;i<P.length-1;i++)for(let c=0;c<nc-1;c++){const a=base+i*nc+c,b=a+nc;g.i.push(a,b,a+1,a+1,b,b+1)}};
  const caps=(u0,u1,dy)=>{for(const i of [0,P.length-1]){const q=P[i],nx=-q.tz,nz=q.tx,base=g.p.length/3,sg=i?1:-1;
    for(const [u,yy] of [[u0,0],[u1,0],[u0,dy],[u1,dy]]){const off=(.5-u)*w;g.p.push(q.x+nx*off,Y[i]+yy,q.z+nz*off);g.uv.push(1-u,.02)}
    if(sg>0)g.i.push(base,base+1,base+2,base+1,base+3,base+2);else g.i.push(base,base+2,base+1,base+1,base+2,base+3)}};
  for(const [u0,u1,dy,cr] of pr.P){const n=cr?4:1,cols=[];for(let j=0;j<=n;j++){const u=u0+(u1-u0)*j/n;cols.push([u,profileY(pr,u)])}strip(cols);
   if(dy>0){if(u0>0)strip([[u0,0,u0+.004],[u0,dy,u0+.004]]);if(u1<1)strip([[u1,dy,u1-.004],[u1,0,u1-.004]]);caps(u0,u1,dy)}}
  // jupes : descendent sous le terrain pour ne jamais laisser voir le dessous de la route en pente
  const e0=pr.P[0][2],e1=pr.P[pr.P.length-1][2];strip([[0,-.45,.002],[0,e0,.002]]);strip([[1,e1,.998],[1,-.45,.998]]);
  nodes.push({x:r.a[0],z:r.a[1],w,t:r.t},{x:r.b[0],z:r.b[1],w,t:r.t})});
 // carrefours : disque aux extrémités partagées
 const used=new Set();
 for(let i=0;i<nodes.length;i++){if(used.has(i))continue;const n=nodes[i];let deg=1,w=n.w,t=n.t,same=true;for(let j=i+1;j<nodes.length;j++){const m=nodes[j];if(Math.hypot(m.x-n.x,m.z-n.z)<1.5){deg++;used.add(j);if(m.t!==n.t||Math.abs(m.w-n.w)>.5)same=false;if(m.w>w){w=m.w;t=m.t}}}
  if(deg===2&&same)continue;if(deg<2&&!o.caps)continue;const g=by[t]||(by[t]={p:[],uv:[],i:[]}),base=g.p.length/3,R=w/2,seg=20,y=Math.max(hf(n.x,n.z),hf(n.x+R*.7,n.z),hf(n.x-R*.7,n.z),hf(n.x,n.z+R*.7),hf(n.x,n.z-R*.7))+.1;
  g.p.push(n.x,y,n.z);g.uv.push(.33,.02);for(let s=0;s<=seg;s++){const a=s/seg*Math.PI*2;g.p.push(n.x+Math.cos(a)*R,y,n.z+Math.sin(a)*R);g.uv.push(.33,.02)}
  for(let s=0;s<seg;s++)g.i.push(base,base+2+s,base+1+s)}
 const out=[];for(const [t,g] of Object.entries(by)){if(!g.i.length)continue;const geo=new THREE.BufferGeometry();geo.setAttribute('position',new THREE.Float32BufferAttribute(g.p,3));geo.setAttribute('uv',new THREE.Float32BufferAttribute(g.uv,2));geo.setIndex(g.i);geo.computeVertexNormals();
  const m=new THREE.Mesh(geo,roadMat(t));m.receiveShadow=true;out.push(m)}
 return out}

/* Lampadaires et arbres le long des routes (dans des Mesher fournis + liste d'accessoires) */
export function roadDressing(list,hf,M,N,props,r){for(const rd of list){const T=ROAD_TYPES[rd.t]||ROAD_TYPES.rue,w=rd.w||T.w;if(!T.lamps)continue;const P=samplePts(rd,2),L=P[P.length-1].s;
 if(T.barrier)for(let i=0;i<P.length-1;i++){const a=P[i],b=P[i+1];M.beam(a.x,hf(a.x,a.z)+.45,a.z,b.x,hf(b.x,b.z)+.45,b.z,.5,0xc9c6bf)}
 if(rd.t==='promenade')for(let i=0;i<P.length-1;i+=1)for(const sd of [-1,1]){const a=P[i],b=P[i+1],o=w/2-.15;M.beam(a.x-a.tz*o*sd,hf(a.x,a.z)+.9,a.z+a.tx*o*sd,b.x-b.tz*o*sd,hf(b.x,b.z)+.9,b.z+b.tx*o*sd,.12,0x6e5238)}
 for(let s=T.lamps/2,k=0;s<L-2;s+=T.lamps,k++){const q=P[Math.min(P.length-1,Math.round(s/2))],nx=-q.tz,nz=q.tx,side=k%2?1:-1;
  const off=T.center?0:(w/2-.6)*side;const lx=q.x+nx*off,lz=q.z+nz*off,y=hf(lx,lz);
  if(T.center){M.cyl(lx,y,lz,.12,8,{seg:6,col:0x2e3238});for(const sd of [-1,1]){M.beam(lx,y+8,lz,lx+nx*sd*2.2,y+8.3,lz+nz*sd*2.2,.1,0x2e3238);N.box(lx+nx*sd*2.4,y+8.1,lz+nz*sd*2.4,.8,.14,.45,{col:0xfff0c8})}
   if(T.trees)props.push({m:'CommonTree_'+(1+Math.floor(r()*5)),x:q.x+q.tx*T.lamps/2,z:q.z+q.tz*T.lamps/2,y:hf(q.x,q.z),s:.55+r()*.15,r:r()*6.28})}
  else{const h=T.ped?4.2:7;M.cyl(lx,y,lz,.1,h,{seg:6,col:0x2e3238});M.beam(lx,y+h,lz,lx-nx*side*1.4,y+h+.3,lz-nz*side*1.4,.09,0x2e3238);N.box(lx-nx*side*1.6,y+h+.15,lz-nz*side*1.6,.7,.12,.4,{col:0xfff0c8})}}}}
