/* roads.js — routes libres façon Cities: Skylines : segments droits ou courbes (Bézier), plusieurs types,
   largeur réglable. Toutes les routes d'un quartier sont fusionnées en quelques maillages (un par type). */
import * as THREE from '../vendor/three.module.min.js';
import {canvas,rng,clamp} from './util.js';

export const ROAD_TYPES={
 chemin:   {n:'Chemin',w:3.5,min:2,max:8,d:'Terre battue et gravier, pour les parcs et la campagne.',lamps:0,cars:false},
 pietonne: {n:'Rue piétonne',w:7,min:4,max:16,d:'Dalles claires, bancs et lampadaires, sans voitures.',lamps:16,cars:false},
 rue:      {n:'Rue',w:10,min:7,max:14,d:'Deux voies et des trottoirs.',lamps:22,cars:true},
 avenue:   {n:'Avenue',w:16,min:12,max:22,d:'Quatre voies, ligne centrale jaune.',lamps:26,cars:true},
 boulevard:{n:'Boulevard',w:24,min:18,max:34,d:'Quatre voies séparées par un terre-plein planté d’arbres.',lamps:30,cars:true}};

/* ----- Textures : motif en travers (u = 0..1), répété le long (v en mètres / L) ----- */
const texCache={};
function noise(x,W,H,r,a=.07){for(let i=0;i<W*H/60;i++){x.fillStyle=`rgba(${r()<.5?'255,255,255':'0,0,0'},${r()*a})`;x.fillRect(r()*W,r()*H,2,2)}}
export function roadTex(type){if(texCache[type])return texCache[type];const W=256,H=256,c=canvas(W,H),x=c.getContext('2d'),r=rng(type.length*7);
 const A='#4b4e54',SW='#bdb8b0',CURB='#d8d4cc';
 const band=(a,b,col)=>{x.fillStyle=col;x.fillRect(a*W,0,(b-a)*W,H)};
 const dash=(u,w,on=1)=>{x.fillStyle='rgba(255,255,255,.88)';if(on===1)x.fillRect(u*W-w/2,0,w,H);else for(let k=0;k<4;k++)x.fillRect(u*W-w/2,k*H/4,w,H/8)};
 if(type==='chemin'){band(0,1,'#a89878');noise(x,W,H,r,.18);for(let i=0;i<500;i++){x.fillStyle=r()<.5?'rgba(120,105,80,.5)':'rgba(210,200,180,.5)';x.beginPath();x.arc(r()*W,r()*H,1+r()*2,0,7);x.fill()}
  x.fillStyle='rgba(90,120,60,.6)';x.fillRect(0,0,W*.06,H);x.fillRect(W*.94,0,W*.06,H)}
 else if(type==='pietonne'){band(0,1,'#d4cdc0');noise(x,W,H,r,.08);x.strokeStyle='rgba(90,80,70,.28)';x.lineWidth=2;for(let k=0;k<=8;k++){x.beginPath();x.moveTo(0,k*H/8);x.lineTo(W,k*H/8);x.stroke();for(let j=0;j<=6;j++){const o=(k%2)*W/12;x.beginPath();x.moveTo(j*W/6+o,k*H/8);x.lineTo(j*W/6+o,(k+1)*H/8);x.stroke()}}
  x.fillStyle='#9a958c';x.fillRect(0,0,W*.04,H);x.fillRect(W*.96,0,W*.04,H)}
 else{const sw=type==='rue'?.16:type==='avenue'?.12:.09;band(0,1,A);noise(x,W,H,r);band(0,sw,SW);band(1-sw,1,SW);band(sw-.012,sw,CURB);band(1-sw,1-sw+.012,CURB);
  for(let k=0;k<8;k++){x.fillStyle='rgba(0,0,0,.12)';x.fillRect(0,k*H/8,sw*W,1);x.fillRect((1-sw)*W,k*H/8,sw*W,1)}
  if(type==='rue')dash(.5,3,2);
  else if(type==='avenue'){x.fillStyle='#e8c040';x.fillRect(W*.5-4,0,2.5,H);x.fillRect(W*.5+1.5,0,2.5,H);dash(sw+(.5-sw)/2,2.5,2);dash(.5+(.5-sw)/2,2.5,2)}
  else{band(.44,.56,'#6a8a46');band(.44,.452,CURB);band(.548,.56,CURB);dash(sw+(.44-sw)/2,2.5,2);dash(.56+(.44-sw)/2,2.5,2);x.fillStyle='rgba(255,255,255,.85)';x.fillRect(W*.44-5,0,2,H);x.fillRect(W*.56+3,0,2,H)}}
 const t=new THREE.CanvasTexture(c);t.wrapS=t.wrapT=THREE.RepeatWrapping;t.colorSpace=THREE.SRGBColorSpace;t.anisotropy=8;return texCache[type]=t}
const matCache={};
export function roadMat(type){return matCache[type]||(matCache[type]=new THREE.MeshStandardMaterial({map:roadTex(type),roughness:.88,polygonOffset:true,polygonOffsetFactor:-2,polygonOffsetUnits:-4}))}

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
export function buildRoadMeshes(list,hf,o={}){const by={},nodes=[];
 list.forEach((r,k)=>{const T=ROAD_TYPES[r.t]||ROAD_TYPES.rue,w=r.w||T.w,hw=w/2,P=samplePts(r,2),g=by[r.t]||(by[r.t]={p:[],uv:[],i:[]});const base=g.p.length/3,lift=.06+(k%12)*.004;
  for(const q of P){const nx=-q.tz,nz=q.tx;const y=Math.max(hf(q.x,q.z),hf(q.x+nx*hw,q.z+nz*hw),hf(q.x-nx*hw,q.z-nz*hw))+lift;
   g.p.push(q.x+nx*hw,y,q.z+nz*hw,q.x-nx*hw,y,q.z-nz*hw);const v=q.s/Math.max(6,w*1.2);g.uv.push(1,v,0,v)}
  for(let i=0;i<P.length-1;i++){const a=base+i*2;g.i.push(a,a+2,a+1,a+1,a+2,a+3)}
  nodes.push({x:r.a[0],z:r.a[1],w,t:r.t},{x:r.b[0],z:r.b[1],w,t:r.t})});
 // carrefours : disque aux extrémités partagées
 const used=new Set();
 for(let i=0;i<nodes.length;i++){if(used.has(i))continue;const n=nodes[i];let deg=1,w=n.w,t=n.t,same=true;for(let j=i+1;j<nodes.length;j++){const m=nodes[j];if(Math.hypot(m.x-n.x,m.z-n.z)<1.5){deg++;used.add(j);if(m.t!==n.t||Math.abs(m.w-n.w)>.5)same=false;if(m.w>w){w=m.w;t=m.t}}}
  if(deg===2&&same)continue;if(deg<2&&!o.caps)continue;const g=by[t]||(by[t]={p:[],uv:[],i:[]}),base=g.p.length/3,R=w/2,seg=20,y=hf(n.x,n.z)+.11;
  g.p.push(n.x,y,n.z);g.uv.push(.33,.02);for(let s=0;s<=seg;s++){const a=s/seg*Math.PI*2;g.p.push(n.x+Math.cos(a)*R,y,n.z+Math.sin(a)*R);g.uv.push(.33,.02)}
  for(let s=0;s<seg;s++)g.i.push(base,base+2+s,base+1+s)}
 const out=[];for(const [t,g] of Object.entries(by)){if(!g.i.length)continue;const geo=new THREE.BufferGeometry();geo.setAttribute('position',new THREE.Float32BufferAttribute(g.p,3));geo.setAttribute('uv',new THREE.Float32BufferAttribute(g.uv,2));geo.setIndex(g.i);geo.computeVertexNormals();
  const m=new THREE.Mesh(geo,roadMat(t));m.receiveShadow=true;out.push(m)}
 return out}

/* Lampadaires et arbres le long des routes (dans des Mesher fournis + liste d'accessoires) */
export function roadDressing(list,hf,M,N,props,r){for(const rd of list){const T=ROAD_TYPES[rd.t]||ROAD_TYPES.rue,w=rd.w||T.w;if(!T.lamps)continue;const P=samplePts(rd,2),L=P[P.length-1].s;
 for(let s=T.lamps/2,k=0;s<L-2;s+=T.lamps,k++){const q=P[Math.min(P.length-1,Math.round(s/2))],nx=-q.tz,nz=q.tx,side=k%2?1:-1;
  const off=rd.t==='boulevard'?0:(w/2-.6)*side;const lx=q.x+nx*off,lz=q.z+nz*off,y=hf(lx,lz);
  if(rd.t==='boulevard'){M.cyl(lx,y,lz,.12,8,{seg:6,col:0x2e3238});for(const sd of [-1,1]){M.beam(lx,y+8,lz,lx+nx*sd*2.2,y+8.3,lz+nz*sd*2.2,.1,0x2e3238);N.box(lx+nx*sd*2.4,y+8.1,lz+nz*sd*2.4,.8,.14,.45,{col:0xfff0c8})}
   props.push({m:'CommonTree_'+(1+Math.floor(r()*5)),x:q.x+q.tx*T.lamps/2,z:q.z+q.tz*T.lamps/2,y:hf(q.x,q.z),s:.55+r()*.15,r:r()*6.28})}
  else{const h=rd.t==='pietonne'?4.2:7;M.cyl(lx,y,lz,.1,h,{seg:6,col:0x2e3238});M.beam(lx,y+h,lz,lx-nx*side*1.4,y+h+.3,lz-nz*side*1.4,.09,0x2e3238);N.box(lx-nx*side*1.6,y+h+.15,lz-nz*side*1.6,.7,.12,.4,{col:0xfff0c8})}}}}
