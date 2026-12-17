/* map.js — cartographie :
   - grande carte plein écran (touche M) : relief simplifié, eau, quartiers, rues, bâtiments par usage,
     icônes des lieux (banques, commissariats, hôpitaux, magasins…), police, voiture, repère cliquable ;
   - mini-carte ronde façon GPS qui tourne avec la caméra (en bas à gauche) ;
   - GPS : graphe routier (rues des quartiers, routes de liaison, autoroute) et plus court chemin (A*),
     itinéraire violet, consignes « tourne à gauche dans 120 m », recalcul quand on s'écarte,
     écran GPS vivant dans l'habitacle des voitures, colonne lumineuse sur la destination. */
import * as THREE from '../vendor/three.module.min.js';
import {camera,scene} from './render.js';
import {G,teleport,groundY} from './game.js';
import {zones} from './city.js';
import {TILE} from './buildings.js';
import {HW,RIVERS,LAKE,RAIL,SITES,PRISON_P,SPUR,HALF,NS,SLOT,slotOrigin,CAP} from './world.js';
import {ASM} from './assembly.js';
import {ROAD_TYPES,bez,samplePts} from './roads.js';
import {drive,train,trainOn} from './traffic.js';
import {S,memberById,projectOn} from './data.js';
import {gtaState} from './gta.js';
import {KINDS,CATCOL,kindOf,catOf,rectOf,placeName,allPlaces} from './places.js';
import {ding,pickup} from './sfx.js';
import {inside,drawInteriorMini} from './interiors.js';
import {clamp,MOBILE,esc} from './util.js';

/* ======================= Graphe routier + A* ======================= */
let GR=null,grSig='';
function sig(){let s=(S.links||[]).length+'|'+trainOn();for(const z of zones.values())s+=z.id+z.roads.length+',';return s}
function buildGraph(){const X=[],Z=[],L=[],adj=[];const lines=[];
 const add=(pts,ped)=>{if(pts.length<2)return;const id0=X.length;for(const [x,z] of pts){X.push(x);Z.push(z);L.push(lines.length);adj.push([])}for(let i=id0+1;i<X.length;i++){adj[i].push(i-1);adj[i-1].push(i)}lines.push({a:id0,b:X.length-1,ped})};
 for(const z of zones.values())for(const r of z.roads){const T=ROAD_TYPES[r.t]||{};add(samplePts(r,6).map(p=>[z.ox+p.x,z.oz+p.z]),!!T.ped)}
 for(const r of S.links||[]){const len=Math.hypot(r.b[0]-r.a[0],r.b[1]-r.a[1]),n=Math.max(2,Math.ceil(len/6)),pts=[];for(let k=0;k<=n;k++)pts.push(bez(r,k/n));add(pts,!!ROAD_TYPES[r.t]?.ped)}
 {const pts=[];let last=null;for(const p of HW.P){if(!last||Math.hypot(p.x-last[0],p.z-last[1])>=7){last=[p.x,p.z];pts.push(last)}}add(pts,false)}
 {const n=Math.ceil(Math.abs(SPUR.b[1]-SPUR.a[1])/6),pts=[];for(let k=0;k<=n;k++)pts.push([SPUR.a[0]+(SPUR.b[0]-SPUR.a[0])*k/n,SPUR.a[1]+(SPUR.b[1]-SPUR.a[1])*k/n]);add(pts,false)}
 // jonctions : points proches de deux routes différentes (croisements, routes en T, raccords)
 const H=new Map(),C=8,key=(x,z)=>Math.floor(x/C)*100003+Math.floor(z/C);for(let i=0;i<X.length;i++){const k=key(X[i],Z[i]);let a=H.get(k);if(!a)H.set(k,a=[]);a.push(i)}
 const ends=new Set();for(const l of lines){ends.add(l.a);ends.add(l.b)}
 for(let i=0;i<X.length;i++){const R=ends.has(i)?13:4.6,cx=Math.floor(X[i]/C),cz=Math.floor(Z[i]/C),rr=Math.ceil(R/C);let best=-1,bd=R;
  for(let a=-rr;a<=rr;a++)for(let b=-rr;b<=rr;b++){const arr=H.get((cx+a)*100003+cz+b);if(!arr)continue;for(const j of arr){if(L[j]===L[i])continue;const d=Math.hypot(X[j]-X[i],Z[j]-Z[i]);if(d<R){if(ends.has(i)){if(d<bd){bd=d;best=j}}else if(!adj[i].includes(j)){adj[i].push(j);adj[j].push(i)}}}}
  if(best>=0&&!adj[i].includes(best)){adj[i].push(best);adj[best].push(i)}}
 const ped=new Uint8Array(X.length);lines.forEach(l=>{if(l.ped)for(let i=l.a;i<=l.b;i++)ped[i]=1});
 // réseaux séparés (quartiers non reliés) : on les raccorde par le plus court tronçon hors route (à travers champs)
 const comp=new Int32Array(X.length).fill(-1);let nc=0;for(let i=0;i<X.length;i++){if(comp[i]>=0)continue;const st=[i];comp[i]=nc;while(st.length){const k=st.pop();for(const j of adj[k])if(comp[j]<0){comp[j]=nc;st.push(j)}}nc++}
 const off=new Set(),par=[...Array(nc).keys()],fd=a=>par[a]===a?a:(par[a]=fd(par[a]));
 for(let pass=0;pass<nc;pass++){let merged=false;const best=new Map();
  for(const i of ends){const ci=fd(comp[i]);const cx=Math.floor(X[i]/C),cz=Math.floor(Z[i]/C);let bj=-1,bd=1e9;
   for(let R=2;R<=80&&bj<0;R*=2)for(let a=-R;a<=R;a++)for(let b=-R;b<=R;b++){if(Math.abs(a)<R/2&&Math.abs(b)<R/2&&R>2)continue;const arr=H.get((cx+a)*100003+cz+b);if(!arr)continue;for(const j of arr){if(fd(comp[j])===ci)continue;const d=Math.hypot(X[j]-X[i],Z[j]-Z[i]);if(d<bd){bd=d;bj=j}}}
   if(bj>=0){const cur=best.get(ci);if(!cur||bd<cur[2])best.set(ci,[i,bj,bd])}}
  for(const [ci,[i,j]] of best){if(fd(comp[i])===fd(comp[j]))continue;adj[i].push(j);adj[j].push(i);off.add(i+'_'+j);off.add(j+'_'+i);par[fd(comp[i])]=fd(comp[j]);merged=true}
  if(!merged)break}
 GR={X,Z,adj,H,C,key,ped,off,n:X.length}}
function graph(){const s=sig();if(!GR||s!==grSig){grSig=s;buildGraph()}return GR}
function nearestNode(x,z,car){const g=graph();for(let R=1;R<=160;R*=2){let best=-1,bd=1e9;const cx=Math.floor(x/g.C),cz=Math.floor(z/g.C);
  for(let a=-R;a<=R;a++)for(let b=-R;b<=R;b++){const arr=g.H.get((cx+a)*100003+cz+b);if(!arr)continue;for(const j of arr){if(car&&g.ped[j])continue;const d=Math.hypot(g.X[j]-x,g.Z[j]-z);if(d<bd){bd=d;best=j}}}
  if(best>=0)return{i:best,d:bd}}return null}
function astar(s,t,car){const g=graph(),n=g.n,gs=new Float64Array(n).fill(Infinity),from=new Int32Array(n).fill(-1),closed=new Uint8Array(n);const heap=[];
 const push=(i,f)=>{heap.push([f,i]);let k=heap.length-1;while(k>0){const p=(k-1)>>1;if(heap[p][0]<=heap[k][0])break;[heap[p],heap[k]]=[heap[k],heap[p]];k=p}};
 const pop=()=>{const top=heap[0],last=heap.pop();if(heap.length){heap[0]=last;let k=0;for(;;){const l=2*k+1,r=l+1;let m=k;if(l<heap.length&&heap[l][0]<heap[m][0])m=l;if(r<heap.length&&heap[r][0]<heap[m][0])m=r;if(m===k)break;[heap[m],heap[k]]=[heap[k],heap[m]];k=m}}return top};
 const tx=g.X[t],tz=g.Z[t];gs[s]=0;push(s,0);let it=0;
 while(heap.length&&it++<400000){const [,i]=pop();if(closed[i])continue;closed[i]=1;if(i===t)break;
  for(const j of g.adj[i]){if(closed[j])continue;const w=Math.hypot(g.X[j]-g.X[i],g.Z[j]-g.Z[i])*(car&&g.ped[j]?8:1)*(g.off.has(i+'_'+j)?1.7:1),ng=gs[i]+w;if(ng<gs[j]){gs[j]=ng;from[j]=i;push(j,ng+Math.hypot(tx-g.X[j],tz-g.Z[j]))}}}
 if(from[t]<0&&s!==t)return null;const out=[];for(let i=t;i>=0;i=from[i]){out.push([g.X[i],g.Z[i]]);if(i===s)break}return out.reverse()}

/* ======================= Repère + itinéraire ======================= */
const R={wp:null,route:null,t:0,len:0,beacon:null,instr:null};
export const gps=R;
function here(){const I=inside();if(I){const o=I.out||I.parentI?.out;if(o)return{x:o.x,z:o.z}}const p=drive.on?drive.st:G.player?.group.position;return p?{x:p.x,z:p.z}:null}
export function setWaypoint(x,z,label,o={}){R.wp={x,z,label:label||'Repère',job:o.job||0};R.route=null;R.t=99;beacon(true);updRoute(true);if(o.quiet)return;pickup();if(!R.route)G.ui.toast?.('📍 '+R.wp.label+' · aucun chemin routier, ligne directe');else G.ui.toast?.('📍 Itinéraire vers '+R.wp.label+' · '+fmtD(R.len))}
export function clearWaypoint(){R.wp=null;R.route=null;R.instr=null;beacon(false)}
function fmtD(m){return m>=1000?(m/1000).toFixed(1).replace('.',',')+' km':Math.round(m/10)*10+' m'}
function updRoute(force){const h=here();if(!R.wp||!h)return;const car=drive.on;
 const a=nearestNode(h.x,h.z,car),b=nearestNode(R.wp.x,R.wp.z,car);let pts=null;
 const direct=Math.hypot(R.wp.x-h.x,R.wp.z-h.z);if(a&&b&&a.d+b.d<direct*.8){pts=astar(a.i,b.i,car);if(pts){pts.unshift([h.x,h.z]);pts.push([R.wp.x,R.wp.z])}}
 R.route=pts;R.len=0;if(pts)for(let i=1;i<pts.length;i++)R.len+=Math.hypot(pts[i][0]-pts[i-1][0],pts[i][1]-pts[i-1][1]);else R.len=Math.hypot(R.wp.x-h.x,R.wp.z-h.z);R.car=car}
/* distance au tracé et consigne suivante */
function follow(){const h=here();if(!R.wp||!h)return;const P=R.route;const dw=Math.hypot(R.wp.x-h.x,R.wp.z-h.z);
 if(dw<(drive.on?14:7)&&!R.wp.job){G.ui.banner?.('Arrivée',R.wp.label);ding();clearWaypoint();return}
 if(!P){R.instr={dir:0,d:dw,tot:dw};return}
 let bi=0,bd=1e9;for(let i=0;i<P.length-1;i++){const [ax,az]=P[i],[bx,bz]=P[i+1],vx=bx-ax,vz=bz-az,L2=vx*vx+vz*vz||1,t=clamp(((h.x-ax)*vx+(h.z-az)*vz)/L2,0,1),d=Math.hypot(ax+vx*t-h.x,az+vz*t-h.z);if(d<bd){bd=d;bi=i}}
 if(bd>(drive.on?28:20)||R.car!==drive.on){if(R.t>1.2){R.t=0;updRoute()}return}
 // élaguer le début, calculer distance restante et prochain virage
 if(bi>0)P.splice(0,bi);P[0]=[h.x,h.z];let tot=0;for(let i=1;i<P.length;i++)tot+=Math.hypot(P[i][0]-P[i-1][0],P[i][1]-P[i-1][1]);R.len=tot;
 let acc=0,dir=0,dd=tot;for(let i=1;i<P.length-1;i++){acc+=Math.hypot(P[i][0]-P[i-1][0],P[i][1]-P[i-1][1]);if(acc<4)continue;
  // cap avant / après sur une fenêtre de ~12 m
  const back=pt(P,i,-12),fwd=pt(P,i,12);const h1x=P[i][0]-back[0],h1z=P[i][1]-back[1],h2x=fwd[0]-P[i][0],h2z=fwd[1]-P[i][1];const n1=Math.hypot(h1x,h1z),n2=Math.hypot(h2x,h2z);if(n1<3||n2<3)continue;
  const cr=(h1x*h2z-h1z*h2x)/(n1*n2),dt=(h1x*h2x+h1z*h2z)/(n1*n2);if(dt<.72){dir=cr<0?-1:1;if(dt<-.5)dir*=2;dd=acc;break}if(acc>900)break}
 R.instr={dir,d:dir?dd:tot,tot}}
function pt(P,i,dist){let k=i,acc=0;const s=Math.sign(dist);dist=Math.abs(dist);while(k+s>=0&&k+s<P.length){const d=Math.hypot(P[k+s][0]-P[k][0],P[k+s][1]-P[k][1]);if(acc+d>=dist){const t=(dist-acc)/d;return[P[k][0]+(P[k+s][0]-P[k][0])*t,P[k][1]+(P[k+s][1]-P[k][1])*t]}acc+=d;k+=s}return P[k]}
/* colonne lumineuse sur la destination */
function beacon(on){if(!R.beacon){const g=new THREE.Group();const m=new THREE.MeshBasicMaterial({color:0xc76bff,transparent:true,opacity:.35,depthWrite:false,blending:THREE.AdditiveBlending,side:THREE.DoubleSide});
  const c=new THREE.Mesh(new THREE.CylinderGeometry(1.4,1.4,160,20,1,true),m);c.position.y=80;g.add(c);const r=new THREE.Mesh(new THREE.RingGeometry(2,3.2,32).rotateX(-Math.PI/2),new THREE.MeshBasicMaterial({color:0xd18bff,transparent:true,opacity:.8,depthWrite:false}));r.position.y=.25;g.add(r);g.visible=false;scene.add(g);R.beacon=g}
 R.beacon.visible=on&&!!R.wp;if(on&&R.wp){const y=groundY(R.wp.x,R.wp.z);R.beacon.position.set(R.wp.x,y,R.wp.z)}}

/* ======================= Dessin (commun carte / mini-carte / écran voiture) ======================= */
const zc=new Map();// image des sols de chaque quartier (tuiles), mise en cache
function zoneImg(z){let c=zc.get(z.id);let h=0;const t=z.tiles;for(let i=0;i<t.length;i+=7)h=(h*31+t[i])|0;h=h+'|'+z.n+'|'+z.b.length;if(c&&c.h===h)return c.cv;
 const cv=c?.cv||document.createElement('canvas');cv.width=cv.height=z.n;const x=cv.getContext('2d'),im=x.createImageData(z.n,z.n),COL=[[70,96,60],[90,90,90],[176,160,120],[64,128,184],[150,146,136]];
 for(let i=0;i<z.n*z.n;i++){const v=COL[t[i]]||COL[0];im.data.set([v[0],v[1],v[2],255],i*4)}x.putImageData(im,0,0);zc.set(z.id,{cv,h});return cv}
function bldCol(b){const k=kindOf(b.t);return k&&KINDS[k].imp>0?KINDS[k].col:CATCOL[catOf(b.t)]||'#999'}
/* V = vue : {cx,cz,s (px/m), rot, w,h} ; ctx déjà centré si rot */
let UK=1;
function drawWorld(x,V,o={}){UK=V.k||1;const s=V.s,W=V.w,Hh=V.h,rad=Math.hypot(W,Hh)/2/s,cx=V.cx,cz=V.cz;
 const vis=(x0,z0,x1,z1)=>x1>cx-rad&&x0<cx+rad&&z1>cz-rad&&z0<cz+rad;const P=(a,b)=>[(a-cx)*s,(b-cz)*s];
 x.fillStyle='#2e3d2a';x.fillRect(-W*1.5,-Hh*1.5,W*3,Hh*3);
 // eau
 x.fillStyle='#3f7fae';{const [a,b]=P(LAKE.x,LAKE.z);x.beginPath();x.ellipse(a,b,LAKE.rx*s,LAKE.rz*s,0,0,7);x.fill()}
 x.strokeStyle='#3f7fae';x.lineCap='round';x.lineJoin='round';for(const Rv of RIVERS){x.lineWidth=Math.max(2,(Rv.w1||20)*s);line(x,Rv.P,P)}
 // quartiers : sol
 const ZS=[];for(const z of zones.values()){const L=z.n*TILE;if(!vis(z.ox,z.oz,z.ox+L,z.oz+L))continue;ZS.push(z);const [a,b]=P(z.ox,z.oz);x.imageSmoothingEnabled=false;x.drawImage(zoneImg(z),a,b,L*s,L*s)}
 // autoroute, liaisons, voie ferrée
 x.strokeStyle='#5c4a22';x.lineWidth=Math.max(5,HW.w*s+3);line(x,HW.P,P);x.strokeStyle='#f0b84a';x.lineWidth=Math.max(3,HW.w*s);line(x,HW.P,P);
 if(trainOn()){x.strokeStyle='#d8d2c6';x.lineWidth=Math.max(1.5,3*s);x.setLineDash([6,4]);line(x,RAIL.P,P);x.setLineDash([])}
 const road=(pts,w,ped)=>{x.lineWidth=Math.max(ped?1:2,w*s);line2(x,pts,P)};
 for(const pass of [0,1]){x.strokeStyle=pass?'#d9d6cf':'#55524c';
  for(const r of S.links||[]){const T=ROAD_TYPES[r.t]||{},w=(r.w||T.w||10)+(pass?0:2/s);const pts=[];for(let k=0;k<=16;k++)pts.push(bez(r,k/16));if(T.ped)x.strokeStyle=pass?'#c9b48a':'#55524c';road(pts,w,T.ped);x.strokeStyle=pass?'#d9d6cf':'#55524c'}
  {const w=SPUR.w+(pass?0:2/s);road([SPUR.a,SPUR.b],w)}
  for(const z of ZS)for(const r of z.roads){const T=ROAD_TYPES[r.t]||{},w=(r.w||T.w||10)+(pass?0:2/s),pts=[];const n=r.c?10:1;for(let k=0;k<=n;k++){const [a,b]=bez(r,k/n);pts.push([z.ox+a,z.oz+b])}
   if(T.ped){if(!pass)continue;x.strokeStyle='#cbb48a'}road(pts,w,T.ped);if(T.ped)x.strokeStyle='#d9d6cf'}}
 // bâtiments
 if(s>.09){for(const z of ZS)for(const b of z.b){const r=rectOf(z,b);if(!vis(r.x0,r.z0,r.x1,r.z1))continue;const [a,c]=P(r.x0,r.z0),w=r.w*s,h=r.d*s,cat=catOf(b.t);
   if(cat==='lei'){x.fillStyle='#4f8a45';x.fillRect(a,c,w,h);continue}x.fillStyle=bldCol(b);x.fillRect(a+.5,c+.5,w-1,h-1);if(s>.3){x.strokeStyle='#0005';x.lineWidth=1;x.strokeRect(a+.5,c+.5,w-1,h-1)}}}
 // lieux spéciaux
 const ic=(wx,wz,e,col,sz=1)=>{const [a,b]=P(wx,wz);icon(x,a,b,e,col,sz,V.rot)};
 if(!o.noIcons){const IS=s>.5?1.1:s>.15?.95:.8;
  for(const z of ZS)for(const b of z.b){const k=kindOf(b.t);if(!k)continue;const K=KINDS[k];if(K.imp<1)continue;const im=(k==='shop'||k==='food')?1.5:K.imp;if(im<3&&s<.22*UK)continue;if(im<2&&s<(o.mini?1.6:.5)*UK)continue;if(o.mini&&im<3&&k!=='shop'&&k!=='food'&&s<1.1*UK)continue;const r=rectOf(z,b);ic((r.x0+r.x1)/2,(r.z0+r.z1)/2,K.ic,K.col,K.imp>=3?IS*1.1:IS)}
  if(o.far)for(const z of zones.values()){if(ZS.includes(z))continue;for(const b of z.b){if(kindOf(b.t)!=='bank')continue;const r=rectOf(z,b);ic((r.x0+r.x1)/2,(r.z0+r.z1)/2,'🏦',KINDS.bank.col,IS)}}
  ic(ASM.x,ASM.z,'🏛️','#e0b030',IS*1.15);ic(PRISON_P.x,PRISON_P.z,'⛓️','#777',IS);if(trainOn())for(const st of RAIL.stations)ic(st.x,st.z,'🚉','#8a8f99',IS);
  if(SITES.aeroport&&projectOn('aeroport'))ic(SITES.aeroport.x,SITES.aeroport.z,'✈️','#5aa0d6',IS)}
 // noms des quartiers (vue large)
 if(o.labels&&s<.6*UK&&s>.07*UK){x.font='700 '+(s<.15?11:13)+'px system-ui';x.textAlign='center';x.textBaseline='middle';for(const z of zones.values()){const L=z.n*TILE,[a,b]=P(z.ox+L/2,z.oz+L/2);const nm=z.id==='__capital'?'Capitale':memberById(z.id)?.name;if(!nm)continue;
   x.lineWidth=3;x.strokeStyle='#000a';x.strokeText(nm,a,b+(s<.15?0:-L*s*.42));x.fillStyle='#fff';x.fillText(nm,a,b+(s<.15?0:-L*s*.42))}}
 // itinéraire
 if(R.wp&&!R.route){const me=here();if(me){x.strokeStyle='#c76bff';x.lineWidth=3*UK;x.setLineDash([8*UK,6*UK]);line2(x,[[me.x,me.z],[R.wp.x,R.wp.z]],P);x.setLineDash([])}}
 if(R.wp){if(R.route){x.strokeStyle='#4a1a7a';x.lineWidth=Math.max(6,8*s+3);line2(x,R.route,P);x.strokeStyle='#c76bff';x.lineWidth=Math.max(4,8*s);line2(x,R.route,P)}
  const [a,b]=P(R.wp.x,R.wp.z);pin(x,a,b,V.rot)}
 // police, voiture garée, train
 const blink=(performance.now()/250|0)%2;for(const c of gtaState.pcars){const [a,b]=P(c.x,c.z);x.fillStyle=blink?'#ff3b3b':'#3b7bff';x.beginPath();x.arc(a,b,5*UK,0,7);x.fill();x.strokeStyle='#fff';x.lineWidth=1.5;x.stroke()}
 for(const c of gtaState.police){const [a,b]=P(c.p.pos.x,c.p.pos.z);x.fillStyle=blink?'#3b7bff':'#ff3b3b';x.beginPath();x.arc(a,b,3.2*UK,0,7);x.fill()}
 if(G.parked&&!(drive.on&&drive.st===G.parked)){const [a,b]=P(G.parked.x,G.parked.z);icon(x,a,b,'🚗','#2a3550',.85,V.rot)}
 if(trainOn()){const [a,b]=P(train.pos.x,train.pos.z);x.fillStyle='#ff5470';x.beginPath();x.arc(a,b,4,0,7);x.fill()}
 // joueur
 const me=here();if(me){const [a,b]=P(me.x,me.z),yaw=drive.on?drive.st.yaw:G.player.group.rotation.y;arrow(x,a,b,Math.atan2(Math.cos(yaw),Math.sin(yaw)))}}
function line(x,pts,P){x.beginPath();let first=true;for(const p of pts){const [a,b]=P(p.x,p.z);first?x.moveTo(a,b):x.lineTo(a,b);first=false}x.stroke()}
function line2(x,pts,P){x.beginPath();pts.forEach((p,i)=>{const [a,b]=P(p[0],p[1]);i?x.lineTo(a,b):x.moveTo(a,b)});x.stroke()}
function icon(x,a,b,e,col,sz=1,rot=0){x.save();x.translate(a,b);if(rot)x.rotate(-rot);const r=9*sz*UK;x.fillStyle=col;x.beginPath();x.arc(0,0,r,0,7);x.fill();x.strokeStyle='#fff';x.lineWidth=1.6;x.stroke();
 x.font=(r*1.15|0)+'px "Apple Color Emoji","Segoe UI Emoji","Noto Color Emoji",sans-serif';x.textAlign='center';x.textBaseline='middle';x.fillText(e,0,r*.08);x.restore()}
function pin(x,a,b,rot=0){x.save();x.translate(a,b);if(rot)x.rotate(-rot);x.scale(UK,UK);x.fillStyle='#c76bff';x.strokeStyle='#fff';x.lineWidth=2;x.beginPath();x.moveTo(0,0);x.bezierCurveTo(-9,-11,-9,-22,0,-22);x.bezierCurveTo(9,-22,9,-11,0,0);x.fill();x.stroke();
 x.fillStyle='#fff';x.beginPath();x.arc(0,-15,3.5,0,7);x.fill();x.restore()}
function arrow(x,a,b,ang){x.save();x.translate(a,b);x.rotate(ang+Math.PI/2);x.scale(UK*1.2,UK*1.2);x.fillStyle='#fff';x.strokeStyle='#111';x.lineWidth=2;x.beginPath();x.moveTo(0,-10);x.lineTo(7,8);x.lineTo(0,4);x.lineTo(-7,8);x.closePath();x.fill();x.stroke();x.restore()}

/* ======================= Mini-carte (HUD) ======================= */
let mm=null,mmT=0;
function miniEl(){if(mm)return mm;const d=document.createElement('div');d.id='minimap';d.innerHTML='<canvas width="500" height="320"></canvas><b class="n">N</b><div class="gi"></div>';document.body.append(d);
 d.onclick=()=>openMap();mm={d,cv:d.querySelector('canvas'),n:d.querySelector('.n'),gi:d.querySelector('.gi')};return mm}
function camYaw(){const v=new THREE.Vector3();camera.getWorldDirection(v);return Math.atan2(v.z,v.x)}
function rrect(x,W,H,r){x.beginPath();x.roundRect?x.roundRect(0,0,W,H,r):x.rect(0,0,W,H)}
function drawMini(){const m=miniEl(),cv=m.cv,x=cv.getContext('2d'),W=cv.width,H=cv.height,CY=H*.56,K=W/250;
 if(inside()){const P0=G.player.pos,s=K*9,rot=-Math.PI/2-camYaw();x.save();x.clearRect(0,0,W,H);rrect(x,W,H,10);x.clip();x.fillStyle='#1b2028';x.fillRect(0,0,W,H);x.translate(W/2,CY);x.rotate(rot);const P=(a,b)=>[(a-P0.x)*s,(b-P0.z)*s];
  drawInteriorMini(x,{s,w:W,h:H,k:K},P);UK=K;arrow(x,0,0,Math.atan2(Math.cos(G.player.group.rotation.y),Math.sin(G.player.group.rotation.y)));x.restore();m.gi.style.display='none';m.n.style.display='none';return}
 m.n.style.display='';
 const me=here();if(!me)return;const spd=drive.on?Math.hypot(drive.st.vx,drive.st.vz):0;
 const s=(drive.on?clamp(1.1-spd*.018,.55,1.1):1.6)*(W/400);const rot=-Math.PI/2-camYaw();
 x.save();x.clearRect(0,0,W,H);rrect(x,W,H,10);x.clip();x.translate(W/2,CY);x.rotate(rot);
 drawWorld(x,{cx:me.x,cz:me.z,s,w:W*1.3,h:W*1.3,rot,k:K},{mini:true});x.restore();
 // assombrit légèrement les bords (lisibilité)
 const g=x.createRadialGradient(W/2,CY,H*.35,W/2,CY,W*.62);g.addColorStop(0,'rgba(0,0,0,0)');g.addColorStop(1,'rgba(0,0,0,.35)');x.fillStyle=g;x.fillRect(0,0,W,H);
 // repère hors champ : pastille au bord du rectangle
 const edge=(px,pz,ins)=>{const hx=W/2-ins,hy1=CY-ins,hy2=H-CY-ins;const k=Math.min(Math.abs(px)>0?hx/Math.abs(px):1e9,pz<0?hy1/-pz:pz>0?hy2/pz:1e9);return k<1?[W/2+px*k,CY+pz*k]:null};
 if(R.wp){const dx=R.wp.x-me.x,dz=R.wp.z-me.z,c=Math.cos(rot),sn=Math.sin(rot),px=(dx*c-dz*sn)*s,pz=(dx*sn+dz*c)*s,e=edge(px,pz,14);if(e){x.fillStyle='#c76bff';x.strokeStyle='#fff';x.lineWidth=2;x.beginPath();x.arc(e[0],e[1],9,0,7);x.fill();x.stroke()}}
 // N tourne avec la carte, posé sur le bord
 const na=rot-Math.PI/2,e=edge(Math.cos(na)*1e4,Math.sin(na)*1e4,13),sc=m.d.clientWidth/W;if(e)m.n.style.transform=`translate(${((e[0]-W/2)*sc).toFixed(1)}px,${((e[1]-H/2)*sc).toFixed(1)}px)`;
 // consigne GPS au-dessus de la mini-carte
 const I=R.instr;m.gi.style.display=R.wp?'':'none';if(R.wp&&I)m.gi.innerHTML=`<i>${['↶','↰','↑','↱','↷'][I.dir+2]}</i><span>${I.dir?fmtD(I.d):esc(R.wp.label)}</span><small>${fmtD(I.tot)}</small>`}

/* ======================= Écran GPS dans la voiture ======================= */
function drawCarScreen(){const st=drive.st,g=st?.gps;if(!g||!st.dash?.visible)return;const x=g.cv.getContext('2d'),W=g.cv.width,H=g.cv.height,me=here();
 x.save();x.fillStyle='#0b1220';x.fillRect(0,0,W,H);x.beginPath();x.rect(0,0,W,H);x.clip();x.translate(W/2,H*.68);const rot=-Math.PI/2-Math.atan2(Math.cos(st.yaw),Math.sin(st.yaw));x.rotate(rot);
 drawWorld(x,{cx:me.x,cz:me.z,s:1.25,w:W,h:H,rot,k:1.5},{});x.restore();
 // bandeau consigne
 const I=R.instr;x.fillStyle='#0b1220e0';x.fillRect(0,0,W,48);x.fillStyle='#fff';x.font='700 30px system-ui';x.textBaseline='middle';
 if(R.wp&&I){x.fillText(['↶','↰','↑','↱','↷'][I.dir+2],12,25);x.font='700 22px system-ui';x.fillText(I.dir?fmtD(I.d):'Tout droit',52,18);x.font='500 15px system-ui';x.fillStyle='#b9c6e0';x.fillText((R.wp.label||'').slice(0,26)+' · '+fmtD(I.tot),52,38)}
 else{x.font='600 18px system-ui';x.fillText('GPS · touche M pour choisir une destination',12,25)}
 x.fillStyle='#0b1220c0';x.fillRect(0,H-28,W,28);x.fillStyle='#cfe8ff';x.font='600 15px system-ui';x.fillText(Math.round(Math.hypot(st.vx,st.vz)*3.6)+' km/h',10,H-14);
 const hh=Math.floor(S.opt?.hour||12),mn=Math.floor(((S.opt?.hour||12)%1)*60);x.textAlign='right';x.fillText(String(hh).padStart(2,'0')+':'+String(mn).padStart(2,'0'),W-10,H-14);x.textAlign='left';g.ct.needsUpdate=true}

/* ======================= Grande carte ======================= */
let BM=null;const V={cx:0,cz:0,s:.5,w:0,h:0,rot:0};const filt={bank:1,police:1,hospital:1,shop:1,food:1,gas:1};
export function openMap(){if(BM){closeMap();return}const me=here();if(me){V.cx=me.x;V.cz=me.z}V.s=.45;
 BM=document.createElement('div');BM.id='bigmap';BM.innerHTML=`<canvas></canvas><div class="bm-top"><b>Carte</b><span class="bm-sub">Clic : placer un repère GPS · clic droit : l’effacer · molette : zoom · glisser : déplacer</span><span style="flex:1"></span><button data-c>⌖ Ma position</button><button data-x>✕</button></div>
  <div class="bm-side"><h4>Lieux</h4><div class="bm-list"></div><div class="bm-wp"></div></div>`;document.body.append(BM);const cv=BM.querySelector('canvas');
 const rs=()=>{V.w=cv.width=BM.clientWidth*Math.min(2,devicePixelRatio);V.h=cv.height=BM.clientHeight*Math.min(2,devicePixelRatio);draw()};
 const draw=()=>{if(!BM)return;const x=cv.getContext('2d'),k=Math.min(2,devicePixelRatio);x.setTransform(1,0,0,1,0,0);x.translate(V.w/2,V.h/2);const s0=V.s;V.s=s0*k;V.k=k;drawWorld(x,V,{labels:true,far:true});V.s=s0;x.setTransform(1,0,0,1,0,0);
  // échelle
  const m=V.s<.05?2000:V.s<.2?500:V.s<.8?100:25,px=m*V.s*k;x.fillStyle='#000a';x.fillRect(16*k,V.h-34*k,px+16*k,22*k);x.fillStyle='#fff';x.fillRect(24*k,V.h-20*k,px,3*k);x.font=(11*k)+'px system-ui';x.fillText(m>=1000?m/1000+' km':m+' m',24*k,V.h-24*k)};
 BM.draw=draw;addEventListener('resize',rs);BM.rs=rs;rs();list();
 let drag=null,moved=0;
 cv.addEventListener('pointerdown',e=>{drag={x:e.clientX,y:e.clientY,b:e.button};moved=0;cv.setPointerCapture(e.pointerId)});
 cv.addEventListener('pointermove',e=>{if(!drag)return;const dx=e.clientX-drag.x,dy=e.clientY-drag.y;moved+=Math.abs(dx)+Math.abs(dy);V.cx-=dx/V.s;V.cz-=dy/V.s;drag.x=e.clientX;drag.y=e.clientY;draw()});
 cv.addEventListener('pointerup',e=>{const d=drag;drag=null;if(!d||moved>6)return;const r=cv.getBoundingClientRect(),wx=V.cx+(e.clientX-r.left-r.width/2)/V.s,wz=V.cz+(e.clientY-r.top-r.height/2)/V.s;
  if(d.b===2){clearWaypoint();list();draw();return}const hit=pickPlace(wx,wz,14/V.s);setWaypoint(hit?hit.x:wx,hit?hit.z:wz,hit?hit.n:'Repère');list();draw()});
 cv.addEventListener('contextmenu',e=>e.preventDefault());
 cv.addEventListener('wheel',e=>{e.preventDefault();const r=cv.getBoundingClientRect(),mx=e.clientX-r.left-r.width/2,my=e.clientY-r.top-r.height/2,wx=V.cx+mx/V.s,wz=V.cz+my/V.s;V.s=clamp(V.s*Math.pow(1.0015,-e.deltaY),.025,4);V.cx=wx-mx/V.s;V.cz=wz-my/V.s;draw()},{passive:false});
 // pincer pour zoomer (mobile)
 const pts=new Map();let pd=0;cv.addEventListener('pointerdown',e=>{pts.set(e.pointerId,[e.clientX,e.clientY])});cv.addEventListener('pointerup',e=>{pts.delete(e.pointerId);pd=0});
 cv.addEventListener('pointermove',e=>{if(!pts.has(e.pointerId))return;pts.set(e.pointerId,[e.clientX,e.clientY]);if(pts.size===2){const [a,b]=[...pts.values()],d=Math.hypot(a[0]-b[0],a[1]-b[1]);if(pd)V.s=clamp(V.s*d/pd,.025,4);pd=d;moved=99;draw()}});
 BM.querySelector('[data-x]').onclick=closeMap;BM.querySelector('[data-c]').onclick=()=>{const me=here();if(me){V.cx=me.x;V.cz=me.z;draw()}};
 BM.addEventListener('click',e=>{const b=e.target.closest('[data-go]');if(b){const [x,z]=b.dataset.go.split(',').map(Number);setWaypoint(x,z,b.dataset.n);V.cx=x;V.cz=z;V.s=Math.max(V.s,.6);list();draw()}
  const f=e.target.closest('[data-f]');if(f){filt[f.dataset.f]=!filt[f.dataset.f];list()}
  if(e.target.closest('[data-clear]')){clearWaypoint();list();draw()}if(e.target.closest('[data-tp]')&&R.wp){const w=R.wp;closeMap();teleport(w.x,w.z+3)}})}
export function closeMap(){if(!BM)return;removeEventListener('resize',BM.rs);BM.remove();BM=null}
function pickPlace(x,z,r){let best=null,bd=r;for(const {z:zn,b,k} of allPlaces((k)=>KINDS[k].imp>0)){const R_=rectOf(zn,b),cx=(R_.x0+R_.x1)/2,cz=(R_.z0+R_.z1)/2,d=Math.hypot(cx-x,cz-z);if(d<bd){bd=d;best={x:cx,z:cz,n:placeName(zn,b,k)}}}
 if(Math.hypot(ASM.x-x,ASM.z-z)<bd)best={x:ASM.x,z:ASM.z+ASM.R+4,n:'Assemblée'};return best}
function list(){if(!BM)return;const me=here()||{x:0,z:0},groups={};for(const {z,b,k} of allPlaces(k=>KINDS[k].imp>=2)){const r=rectOf(z,b),x=(r.x0+r.x1)/2,zz=(r.z0+r.z1)/2;(groups[k]||(groups[k]=[])).push({x,z:zz,d:Math.hypot(x-me.x,zz-me.z),n:placeName(z,b,k),zn:z.id==='__capital'?'Capitale':memberById(z.id)?.name||''})}
 const order=['bank','police','hospital','gas','shop','food','pharma','hotel','cinema','arcade','museum','fire','townhall','station'];
 BM.querySelector('.bm-list').innerHTML=order.filter(k=>groups[k]).map(k=>{const K=KINDS[k],a=groups[k].sort((p,q)=>p.d-q.d);return`<div class="bm-g"><button class="bm-h" data-f="${k}"><span style="background:${K.col}">${K.ic}</span>${K.n}s <small>${a.length}</small><em>${filt[k]?'▾':'▸'}</em></button>
  ${filt[k]?a.slice(0,8).map(p=>`<button class="bm-i" data-go="${p.x.toFixed(1)},${p.z.toFixed(1)}" data-n="${esc(p.n)}">${esc(p.n.replace(K.n+' · ',''))}<small>${esc(p.zn)} · ${fmtD(p.d)}</small></button>`).join(''):''}</div>`}).join('')||'<p class="bm-e">Aucun lieu notable pour l’instant.</p>';
 BM.querySelector('.bm-wp').innerHTML=R.wp?`<div class="bm-cur">📍 <b>${esc(R.wp.label)}</b><small>${R.route?'Itinéraire GPS · '+fmtD(R.len):'Pas de route : ligne directe · '+fmtD(R.len)}</small><div><button data-clear>Effacer</button><button data-tp>Y aller (téléportation)</button></div></div>`:''}

/* ======================= Boucle ======================= */
const CSS=`#minimap{position:fixed;left:16px;bottom:26px;width:250px;height:160px;z-index:30;border-radius:5px;box-shadow:0 0 0 1.5px rgba(0,0,0,.55),0 8px 24px #0007;cursor:pointer;background:#1b2028}#minimap canvas{width:100%;height:100%;border-radius:5px;display:block}
#minimap .n{position:absolute;left:50%;top:50%;margin:-9px 0 0 -9px;width:18px;height:18px;border-radius:50%;background:#0d0f14e6;color:#fff;font:700 12px/18px var(--f2,system-ui);text-align:center;pointer-events:none}
#minimap .gi{position:absolute;left:0;bottom:calc(100% + 6px);display:flex;align-items:center;gap:8px;background:rgba(8,10,14,.78);color:#fff;border-left:3px solid #c76bff;border-radius:2px;padding:4px 10px 4px 8px;font:700 16px var(--f2,system-ui);letter-spacing:.03em;white-space:nowrap}
#minimap .gi i{font-style:normal;font-size:20px;color:#d9a6ff}#minimap .gi small{opacity:.6;font-weight:600}
#vbtn{bottom:196px!important}
#bigmap{position:fixed;inset:0;z-index:70;background:#141a12}#bigmap canvas{position:absolute;inset:0;width:100%;height:100%;cursor:crosshair;touch-action:none}
#bigmap .bm-top{position:absolute;left:12px;right:12px;top:12px;display:flex;align-items:center;gap:10px;background:#0d1117d9;color:#fff;border-radius:14px;padding:8px 12px;font:14px system-ui;backdrop-filter:blur(6px)}
#bigmap .bm-top b{font-size:18px}#bigmap .bm-sub{opacity:.6;font-size:12px}#bigmap button{background:#ffffff14;color:#fff;border:1px solid #ffffff22;border-radius:9px;padding:7px 11px;cursor:pointer;font:600 13px system-ui}
#bigmap .bm-side{position:absolute;right:12px;top:72px;bottom:12px;width:280px;overflow:auto;background:#0d1117d9;color:#eef;border-radius:14px;padding:10px;font:13px system-ui;backdrop-filter:blur(6px)}#bigmap h4{margin:4px 4px 8px;font-size:12px;opacity:.6;text-transform:uppercase}
#bigmap .bm-h{display:flex;width:100%;align-items:center;gap:8px;margin-top:4px;background:none;border:0;padding:6px 4px}#bigmap .bm-h span{width:24px;height:24px;border-radius:50%;display:grid;place-items:center;font-size:14px}#bigmap .bm-h small{opacity:.55}#bigmap .bm-h em{margin-left:auto;opacity:.5;font-style:normal}
#bigmap .bm-i{display:flex;flex-direction:column;align-items:flex-start;width:100%;text-align:left;margin:2px 0 2px 0;padding:6px 10px 6px 36px;background:#ffffff08;border:0;font-weight:600}#bigmap .bm-i small{opacity:.55;font-weight:500}#bigmap .bm-i:hover{background:#ffffff18}
#bigmap .bm-cur{margin-top:10px;padding:10px;border-radius:10px;background:#2a1640;border:1px solid #c76bff66}#bigmap .bm-cur small{display:block;opacity:.7;margin:3px 0 8px}#bigmap .bm-cur div{display:flex;gap:6px}#bigmap .bm-e{opacity:.6}
@media (max-width:760px){#minimap{left:12px;bottom:auto;top:196px;width:150px;height:96px}#minimap .gi{font-size:12px;bottom:auto;top:calc(100% + 4px)}#bigmap .bm-side{top:auto;left:12px;right:12px;width:auto;height:34%}#bigmap .bm-sub{display:none}#vbtn{bottom:214px!important}}`;
let css=false;
export function updMap(dt){if(!css){css=true;const s=document.createElement('style');s.textContent=CSS;document.head.append(s)}
 const show=G.started&&G.mode==='explore';const m=miniEl();m.d.style.display=show&&!BM?'':'none';if(!show)return;
 R.t+=dt;if(R.wp)follow();if(R.beacon?.visible){R.beacon.rotation.y+=dt;R.beacon.children[0].material.opacity=.25+Math.sin(G.time*3)*.08}
 if((mmT+=dt)>(MOBILE?.12:.07)){mmT=0;drawMini();if(drive.on)drawCarScreen()}
 if(BM&&(R.wp||gtaState.pcars.length)&&((BM.t=(BM.t||0)+dt)>.5)){BM.t=0;BM.draw()}}
addEventListener('keydown',e=>{if(e.target.closest?.('input,textarea,select')||!G.started)return;if(e.code==='KeyM'&&G.mode==='explore'){e.stopImmediatePropagation();openMap()}else if(e.code==='Escape'&&BM)closeMap()},true);
export const _dbg={graph,nearestNode,astar};
