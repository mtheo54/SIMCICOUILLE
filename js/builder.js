/* builder.js — mode construction façon Cities: Skylines, uniquement sur son propre quartier, sans argent.
   Outils : sélection, routes libres (droites ou courbes, type et largeur au choix, raccords automatiques),
   chemins, places, eau, herbe, relief (monter, creuser, aplanir, adoucir, naturel), nature, démolition ;
   placement de bâtiments avec fantôme ; annuler / rétablir ; vignettes des bâtiments. */
import * as THREE from '../vendor/three.module.min.js';
import {camera,scene,renderer} from './render.js';
import {zones,T,generateTown} from './city.js';
import {generate,typeOf,TILE,PALETTES,autoPalette} from './buildings.js';
import {buildingMaterial} from './textures.js';
import {MODELS,modelMat,setProps,flushProps} from './assets.js';
import {mintNow,mintModel} from './mint.js';
import {ROAD_TYPES,buildRoadMeshes,roadTex,samplePts,bez} from './roads.js';
import {refreshZoneCars} from './traffic.js';
import {getAux,studio} from './aux.js';
import {G,controls,saveZone,exitCar} from './game.js';
import {S,isPrem,meM,TH,save} from './data.js';
import {groundAt,WATER_Y,HALF,roadH,terrainMesh} from './world.js';
import {buildLinks,linkList,linkAt} from './links.js';
import {clamp,TAU,smooth} from './util.js';

export const B={tool:'select',type:null,rot:0,variant:1,pal:-1,deco:'CommonTree',sel:-1,selRoad:-1,selLink:-1,moving:null,undo:[],redo:[],on:false,listeners:new Set(),
 road:{t:'rue',w:10,curve:false},terr:{mode:'raise',size:14,str:1},wsize:12};
/* pinceau rond façon Paint : eau et herbe se peignent au cercle, taille réglable (Maj + molette, ou [ et ]) */
export const ROUND=new Set(['water','grass','terrain']);
export function brushSize(){return B.tool==='terrain'?B.terr.size:B.wsize}
export function setBrushSize(v){v=clamp(Math.round(v),4,80);if(B.tool==='terrain')B.terr.size=v;else B.wsize=v;if(hover)showBrush(hover);emit()}
export const TOOLS=[
 {id:'select',n:'Sélection',k:'1',d:'Clique un bâtiment ou une route pour la modifier, la déplacer ou la supprimer.'},
 {id:'road',n:'Route',k:'2',d:'Clique le départ puis l’arrivée. En mode courbe : départ, point de courbure, arrivée. Les routes se raccordent toutes seules. Hors de ton carré, tu peux tracer routes et chemins pour relier les quartiers des autres.'},
 {id:'path',n:'Allée',k:'3',d:'Allées piétonnes en pavés clairs, tuile par tuile.'},
 {id:'pave',n:'Place',k:'4',d:'Dalles de pierre sur une zone rectangulaire.'},
 {id:'water',n:'Eau',k:'5',d:'Pinceau rond : peins un étang, un lac ou un canal. Maj + molette ou [ ] pour changer la taille.'},
 {id:'grass',n:'Herbe',k:'6',d:'Pinceau rond : remet de la pelouse (efface allées, places et eau).'},
 {id:'terrain',n:'Relief',k:'7',d:'Monte, creuse, aplanis ou adoucis le terrain au pinceau.'},
 {id:'deco',n:'Nature',k:'8',d:'Plante des arbres, buissons, fleurs ou rochers au pinceau.'},
 {id:'bull',n:'Démolir',k:'9',d:'Supprime bâtiments, routes et décor dans la zone glissée.'}];
export const TERRAIN_MODES=[['raise','Monter'],['lower','Creuser'],['flatten','Aplanir'],['smooth','Adoucir'],['reset','Naturel']];
export const DECOS=[
 {id:'CommonTree',n:'Feuillu',v:5},{id:'CommonTree_Autumn',n:'Automne',v:5},{id:'BirchTree',n:'Bouleau',v:5},{id:'PineTree',n:'Sapin',v:5},{id:'Willow',n:'Saule',v:5},{id:'PalmTree',n:'Palmier',v:2},
 {id:'PineTree_Snow',n:'Sapin enneigé',v:3},{id:'Bush',n:'Buisson',v:2},{id:'BushBerries',n:'Baies',v:2},{id:'Flowers',n:'Fleurs',v:0},{id:'Plant',n:'Plantes',v:5},{id:'Rock',n:'Rocher',v:5},{id:'Rock_Moss',n:'Rocher moussu',v:3},{id:'Grass',n:'Herbes hautes',v:0}];
const emit=()=>B.listeners.forEach(f=>f());
export const myZone=()=>zones.get(S.me);

/* ----- Visuels : grille drapée, surbrillance, fantôme, aperçu de route, pinceau ----- */
const vis=new THREE.Group();scene.add(vis);vis.visible=false;
let grid=null;const hlGeo=new THREE.PlaneGeometry(TILE*.96,TILE*.96).rotateX(-Math.PI/2);
const hl=new THREE.InstancedMesh(hlGeo,new THREE.MeshBasicMaterial({transparent:true,opacity:.42,depthWrite:false,depthTest:false,toneMapped:false}),1024);hl.count=0;hl.renderOrder=5;hl.frustumCulled=false;vis.add(hl);
const ghostMat=new THREE.MeshStandardMaterial({vertexColors:true,transparent:true,opacity:.72,roughness:.6,emissive:0x2a6a3a,emissiveIntensity:.35,depthWrite:true});
const ghost=new THREE.Group();vis.add(ghost);let ghostKey='';
const C_WAT=new THREE.Color(0x38bdf8),C_OK=new THREE.Color(0x4ade80),C_BAD=new THREE.Color(0xf05252),C_DEL=new THREE.Color(0xff9a3c),C_SEL=new THREE.Color(0x60a5fa);
const prev=new THREE.Group();vis.add(prev);
const dotGeo=new THREE.SphereGeometry(1,12,8),dotMat=new THREE.MeshBasicMaterial({color:0xffffff,depthTest:false,toneMapped:false});
const brush=new THREE.Mesh(new THREE.RingGeometry(.94,1,48).rotateX(-Math.PI/2),new THREE.MeshBasicMaterial({color:0xffffff,transparent:true,opacity:.8,depthTest:false,toneMapped:false}));brush.renderOrder=6;brush.visible=false;vis.add(brush);
function makeGrid(z){if(grid){vis.remove(grid);grid.geometry.dispose()}const p=[],n=z.n,N=n+1,H=(i,j)=>z.h[j*N+i]+.08;
 for(let i=0;i<=n;i++)for(let j=0;j<n;j++){p.push(i*TILE,H(i,j),j*TILE,i*TILE,H(i,j+1),(j+1)*TILE);p.push(j*TILE,H(j,i),i*TILE,(j+1)*TILE,H(j+1,i),i*TILE)}
 const g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.Float32BufferAttribute(p,3));grid=new THREE.LineSegments(g,new THREE.LineBasicMaterial({color:0xffffff,transparent:true,opacity:.16,depthWrite:false}));grid.position.set(z.ox,0,z.oz);grid.renderOrder=4;vis.add(grid)}
const tm=new THREE.Matrix4();
function highlight(z,cells,col){hl.count=Math.min(cells.length,1024);cells.slice(0,1024).forEach(([x,y],i)=>{tm.makeTranslation(z.ox+(x+.5)*TILE,z.hl((x+.5)*TILE,(y+.5)*TILE)+.15,z.oz+(y+.5)*TILE);hl.setMatrixAt(i,tm);hl.setColorAt(i,col)});hl.instanceMatrix.needsUpdate=true;if(hl.instanceColor)hl.instanceColor.needsUpdate=true}
function footY(z,x,y,w,d){const N=z.n+1;let mx=-1e9,s=0,c=0;for(let j=y;j<=y+d;j++)for(let i=x;i<=x+w;i++){const h=z.h[clamp(j,0,z.n)*N+clamp(i,0,z.n)];mx=Math.max(mx,h);s+=h;c++}return Math.max(s/c,mx-1.2)}
function setGhost(z,t,x,y,r,v,p,ok){const key=t+v+p+r;if(key!==ghostKey){ghostKey=key;while(ghost.children.length){const c=ghost.children.pop();if(c.geometry!==MODELS[c.userData.m]&&!c.material?.map)c.geometry.dispose()}
  const th=z.T,pal=p>=0?PALETTES[p]:autoPalette(th,v),gen=generate(t,v,{w:pal.w,r:pal.r,a:pal.a},th);ghost.add(new THREE.Mesh(gen.m.geometry(),ghostMat));
  if(gen.mint){const mm=mintNow(gen.mint);if(mm)ghost.add(new THREE.Mesh(mm.geo,mm.ghost));else mintModel(gen.mint).then(()=>{ghostKey=''})}
  for(const pr of gen.props.slice(0,40)){const g=MODELS[pr.m];if(!g)continue;const m=new THREE.Mesh(g,ghostMat);m.userData.m=pr.m;m.position.set(pr.x,pr.y||0,pr.z);m.rotation.y=pr.r||0;m.scale.setScalar(pr.s||1);ghost.add(m)}}
 const ty=typeOf(t),[w,d]=r%2?[ty.d,ty.w]:[ty.w,ty.d];ghost.position.set(z.ox+(x+w/2)*TILE,footY(z,x,y,w,d)+.02,z.oz+(y+d/2)*TILE);ghost.rotation.y=r*Math.PI/2;
 ghostMat.emissive.set(ok?0x2a7a3a:0xa02020);ghost.visible=true;const cells=[];for(let k=0;k<d;k++)for(let j=0;j<w;j++)cells.push([x+j,y+k]);highlight(z,cells,ok?C_OK:C_BAD)}
function clearPrev(){while(prev.children.length){const c=prev.children.pop();if(c.geometry!==dotGeo)c.geometry.dispose()}}
const prevMats={};function prevMat(t,ok){const k=t+ok;return prevMats[k]||(prevMats[k]=new THREE.MeshBasicMaterial({map:roadTex(t),color:ok?0xffffff:0xff5050,transparent:true,opacity:.85,depthWrite:false,polygonOffset:true,polygonOffsetFactor:-4,polygonOffsetUnits:-8,toneMapped:false}))}
function dot(z,p,r=1,col=0xffffff){const m=new THREE.Mesh(dotGeo,dotMat.clone());m.material.color.set(col);m.scale.setScalar(r);m.position.set(z.ox+p[0],z.hl(p[0],p[1])+.6,z.oz+p[1]);m.renderOrder=7;prev.add(m)}

/* ----- Entrée / sortie du mode ----- */
const saved={};
export function enterBuild(){const z=myZone();if(!z)return false;if(G.seat)G.ui.standUp?.();exitCar();B.on=true;G.mode='build';vis.visible=true;makeGrid(z);
 Object.assign(saved,{mb:{...controls.mouseButtons},tc:{...controls.touches}});
 controls.minDistance=12;controls.maxDistance=600;controls.maxPolarAngle=1.3;controls.enablePan=true;controls.screenSpacePanning=false;
 controls.mouseButtons={LEFT:-1,MIDDLE:THREE.MOUSE.PAN,RIGHT:THREE.MOUSE.ROTATE};controls.touches={ONE:-1,TWO:THREE.TOUCH.DOLLY_ROTATE};
 const c=new THREE.Vector3(z.ox+z.n*TILE/2,z.hAt(z.ox+z.n*TILE/2,z.oz+z.n*TILE/2),z.oz+z.n*TILE/2);const off=new THREE.Vector3(-.55,1.05,.8).normalize().multiplyScalar(z.n*TILE*1.15);
 tween(c,c.clone().add(off));G.player&&(G.player.group.visible=true);emit();return true}
export function exitBuild(){B.on=false;G.mode='explore';vis.visible=false;cancelMove();cancelRoad();hl.count=0;ghost.visible=false;brush.visible=false;brushFill.visible=false;B.sel=-1;B.selRoad=-1;
 controls.minDistance=2.5;controls.maxDistance=70;controls.maxPolarAngle=1.48;controls.enablePan=false;controls.mouseButtons=saved.mb||controls.mouseButtons;controls.touches=saved.tc||controls.touches;
 const p=G.player.group.position;const d=new THREE.Vector3(-8,6,12);tween(new THREE.Vector3(p.x,p.y+1.15,p.z),new THREE.Vector3(p.x,p.y+1.15,p.z).add(d));emit()}
let tw=null;function tween(tgt,pos){G.zoomT=null;tw={t:0,a:controls.target.clone(),b:tgt,pa:camera.position.clone(),pb:pos};if(G.shotFrames!=null){controls.target.copy(tgt);camera.position.copy(pos);tw=null}}

/* ----- Outils ----- */
export function setTool(t){cancelMove();cancelRoad();B.tool=t;if(t!=='place')B.type=null;B.sel=-1;B.selRoad=-1;B.selLink=-1;hl.count=0;ghost.visible=false;brush.visible=false;brushFill.visible=false;stroke=null;emit()}
export function pickType(id){cancelMove();cancelRoad();B.tool='place';B.type=id;B.variant=Math.floor(Math.random()*1e6);B.pal=-1;ghostKey='';B.sel=-1;emit()}
export function setRoadType(t){const T_=ROAD_TYPES[t];if(!T_)return;B.road.t=t;B.road.w=T_.w;const z=myZone();if(B.selRoad>=0){commit(z,()=>{const r=z.roads[B.selRoad];r.t=t;r.w=T_.w})}else if(B.selLink>=0&&linkMine(B.selLink)){commit(z,()=>{const r=linkList()[B.selLink];r.t=t;r.w=T_.w},true)}emit()}
export function setRoadWidth(w){const T_=ROAD_TYPES[B.road.t];B.road.w=clamp(w,T_.min,T_.max);if(B.selLink>=0&&linkMine(B.selLink)){const z=myZone(),r=linkList()[B.selLink];if(!B._wSnap)B._wSnap=snap(z);r.w=B.road.w;clearTimeout(B._wT);B._wT=setTimeout(()=>{pushUndo(B._wSnap);B._wSnap=null;buildLinks();save()},250)}else if(B.selRoad>=0){const z=myZone(),r=z.roads[B.selRoad];if(r){if(!B._wSnap){B._wSnap=snap(z)}r.w=B.road.w;clearTimeout(B._wT);B._wT=setTimeout(()=>{pushUndo(B._wSnap);B._wSnap=null;rebuild(z)},250)}}redrawRoad()}
export function rotate(){if(B.tool==='place')B.rot=(B.rot+1)%4;else if(B.sel>=0){const z=myZone(),b=z.b[B.sel];const r=(b.r+1)%4;if(z.canPlace(b.t,b.x,b.z,r,B.sel)){commit(z,()=>{b.r=r})}else G.ui.toast?.('Pas la place pour pivoter ici.')}emit()}
export function reroll(){if(B.tool==='place'){B.variant=Math.floor(Math.random()*1e6);emit();return}const z=myZone();if(B.sel>=0)commit(z,()=>{z.b[B.sel].v=Math.floor(Math.random()*1e6)});emit()}
export function setPal(p){if(B.tool==='place'){B.pal=p;emit();return}const z=myZone();if(B.sel>=0)commit(z,()=>{z.b[B.sel].p=p});emit()}
export function delSel(){const z=myZone();if(B.sel>=0){commit(z,()=>{z.b.splice(B.sel,1)});B.sel=-1}else if(B.selRoad>=0){commit(z,()=>{z.roads.splice(B.selRoad,1)});B.selRoad=-1}else if(B.selLink>=0){if(!linkMine(B.selLink)){G.ui.toast?.('Cette liaison a été tracée par un autre membre : seul·e son auteur·rice peut la retirer.');return}commit(z,()=>{linkList().splice(B.selLink,1)},true);B.selLink=-1}emit()}
const linkMine=i=>{const r=linkList()[i];return r&&(!r.by||r.by===S.me)};
export function moveSel(){const z=myZone();if(B.sel<0)return;const b=z.b[B.sel];B.moving={b:{...b},snap:snap(z)};z.b.splice(B.sel,1);z.build();flushProps();B.tool='place';B.type=b.t;B.rot=b.r;B.variant=b.v;B.pal=b.p;B.sel=-1;ghostKey='';emit()}
function cancelMove(){if(!B.moving)return;const z=myZone();restore(z,B.moving.snap);B.moving=null;B.tool='select';B.type=null}
const snap=z=>({lk:JSON.stringify(linkList()),tiles:z.tiles.slice(),h:z.h.slice(),wl:z.wl.slice(),roads:JSON.parse(JSON.stringify(z.roads)),b:JSON.parse(JSON.stringify(z.b.map(({t,x,z,r,v,p})=>({t,x,z,r,v,p})))),d:z.d.slice()});
function restore(z,s){z.tiles=s.tiles.slice();z.h=s.h.slice();z.wl=s.wl.slice();z.roads=JSON.parse(JSON.stringify(s.roads));z.b=JSON.parse(JSON.stringify(s.b));z.d=s.d.slice();rebuild(z);if(s.lk!=null&&s.lk!==JSON.stringify(linkList())){S.links=JSON.parse(s.lk);buildLinks();save()}}
function rebuild(z){z.build();refreshZoneCars(z);flushProps();saveZone(z);if(B.on)makeGrid(z);G.ui.onZoneChange?.(z)}
function pushUndo(s){B.undo.push(s);if(B.undo.length>60)B.undo.shift();B.redo.length=0}
function commit(z,fn,linksOnly){const s=snap(z);pushUndo(s);fn();if(!linksOnly)rebuild(z);if(s.lk!==JSON.stringify(linkList())){buildLinks();save()}}
export function undo(){const z=myZone();if(!B.undo.length)return;B.redo.push(snap(z));restore(z,B.undo.pop());B.sel=-1;B.selRoad=-1;B.selLink=-1;emit()}
export function redo(){const z=myZone();if(!B.redo.length)return;B.undo.push(snap(z));restore(z,B.redo.pop());B.sel=-1;B.selRoad=-1;B.selLink=-1;emit()}
export function resetZone(kind){const z=myZone();commit(z,()=>{if(kind==='town')generateTown(z,meM().level,Math.floor(Math.random()*1e5));else{z.tiles.fill(0);z.b=[];z.d=[];z.roads=[];z.wl.fill(NaN);z.resetHeights()}})}

/* ----- Pointeur : rayon contre le sol du quartier ----- */
const ray=new THREE.Raycaster(),ndc=new THREE.Vector2(),plane=new THREE.Plane(new THREE.Vector3(0,1,0),0),hit=new THREE.Vector3();
function tileAt(e){const r=renderer.domElement.getBoundingClientRect();ndc.set((e.clientX-r.left)/r.width*2-1,-(e.clientY-r.top)/r.height*2+1);ray.setFromCamera(ndc,camera);const z=myZone();
 const tg=[];for(const q of zones.values())if(q.groundMesh&&q.group.visible)tg.push(q.groundMesh);const tm=terrainMesh();if(tm)tg.push(tm);const hs=ray.intersectObjects(tg,false);if(hs.length)hit.copy(hs[0].point);else{plane.constant=-z.hAt(controls.target.x,controls.target.z);if(!ray.ray.intersectPlane(plane,hit))return null}
 const t=z.toTile(hit.x,hit.z);return{x:t.x,y:t.z,wx:hit.x,wz:hit.z,lx:hit.x-z.ox,lz:hit.z-z.oz,in:z.inside(t.x,t.z)}}
let drag=null,hover=null;
function cellsOf(a,b,line){const out=[];if(line){if(Math.abs(b.x-a.x)>=Math.abs(b.y-a.y)){const s=Math.sign(b.x-a.x)||1;for(let x=a.x;x!==b.x+s;x+=s)out.push([x,a.y])}else{const s=Math.sign(b.y-a.y)||1;for(let y=a.y;y!==b.y+s;y+=s)out.push([a.x,y])}}
 else for(let y=Math.min(a.y,b.y);y<=Math.max(a.y,b.y);y++)for(let x=Math.min(a.x,b.x);x<=Math.max(a.x,b.x);x++)out.push([x,y]);return out.filter(([x,y])=>myZone().inside(x,y))}
const TILE_OF={path:T.PATH,pave:T.PAVE,water:T.WATER,grass:T.GRASS};
function paintable(z,x,y,t){const i=z.idx(x,y);if(t===T.GRASS)return true;return z.occ[i]<0&&!z.rocc[i]}

/* ----- Routes libres (coordonnées monde) ----- */
/* Dans son carré : toutes les routes. Dehors : routes et chemins qui relient les quartiers (liaisons). */
const RD={pts:[],snapA:null};const LIM=HALF-90;
function cancelRoad(){RD.pts=[];RD.snapA=null;clearPrev()}
const wHW=r=>(r.w||ROAD_TYPES[r.t].w)/2,toW=(z,p)=>[p[0]+z.ox,p[1]+z.oz],toL=(z,p)=>p&&[p[0]-z.ox,p[1]-z.oz];
const inRect=(R,x,z,m=0)=>x>R.x0+m&&x<R.x1-m&&z>R.z0+m&&z<R.z1-m;
function rh(x,z){for(const q of zones.values())if(q.contains(x,z))return q.hAt(x,z)+.08;return roadH(x,z)}
/* aimantation : extrémités (mon quartier, liaisons, routes des autres au bord de leur carré), corps des routes, bords des carrés */
function snapPt(z,wx,wz){let best=null,bd=1e9;
 const tryEnd=(p,w)=>{const d=Math.hypot(p[0]-wx,p[1]-wz);if(d<Math.max(7,w*.6)&&d<bd){bd=d;best={p:[p[0],p[1]],end:true}}};
 for(const r of z.roads)for(const p of [r.a,r.b])tryEnd(toW(z,p),wHW(r)*2);
 for(const r of linkList())for(const p of [r.a,r.b])tryEnd(p,wHW(r)*2);
 for(const q of zones.values()){if(q===z)continue;const R=q.rect();if(!inRect(R,wx,wz,-20))continue;for(const r of q.roads)for(const p0 of [r.a,r.b]){const p=toW(q,p0);if(Math.min(p[0]-R.x0,R.x1-p[0],p[1]-R.z0,R.z1-p[1])<3)tryEnd(p,wHW(r)*2)}}
 if(best)return best;
 const body=(list,k,ox,oz)=>list.forEach((r,ri)=>{const hw=wHW(r),P=samplePts(r,1);P.forEach((q,i)=>{const d=Math.hypot(q.x+ox-wx,q.z+oz-wz);if(d<hw+2&&d<bd&&i>1&&i<P.length-2){bd=d;best={p:[q.x+ox,q.z+oz],split:{k,ri,t:i/(P.length-1)}}}})});
 body(z.roads,'zone',z.ox,z.oz);body(linkList(),'link',0,0);if(best)return best;
 for(const q of zones.values()){const R=q.rect();if(!inRect(R,wx,wz,-6))continue;
  const e=[[Math.abs(wx-R.x0),0,R.x0],[Math.abs(R.x1-wx),0,R.x1],[Math.abs(wz-R.z0),1,R.z0],[Math.abs(R.z1-wz),1,R.z1]].sort((p,q)=>p[0]-q[0])[0];
  if(e[0]<6){let x=wx,y=wz;if(e[1]===0)x=e[2];else y=e[2];return{p:[clamp(x,R.x0,R.x1),clamp(y,R.z0,R.z1)],edge:true}}}
 return{p:[clamp(wx,-LIM,LIM),clamp(wz,-LIM,LIM)]}}
function splitBez(r,t){const m=bez(r,t);if(!r.c)return[{...r,a:r.a,b:m,c:null},{...r,a:m,b:r.b,c:null}];
 const c1=[r.a[0]+(r.c[0]-r.a[0])*t,r.a[1]+(r.c[1]-r.a[1])*t],c2=[r.c[0]+(r.b[0]-r.c[0])*t,r.c[1]+(r.b[1]-r.c[1])*t];return[{...r,a:r.a,c:c1,b:m},{...r,a:m,c:c2,b:r.b}]}
function splitIn(list,ri,t){const [a,b]=splitBez(list[ri],t);list.splice(ri,1,a,b);return a.b}
function candidate(endP){const P=RD.pts;if(!P.length)return null;const w=B.road.w,t=B.road.t;
 if(B.road.curve&&P.length>1)return{t,w,a:P[0],b:endP,c:P[1]};return{t,w,a:P[0],b:endP,c:null}}
function roadOk(z,r){const hw=r.w/2,L=z.n*TILE;if(Math.hypot(r.b[0]-r.a[0],r.b[1]-r.a[1])<2)return false;
 for(const p of samplePts(r,1.5))for(let o=-hw+.5;o<=hw-.5;o+=1.5){const x=p.x-p.tz*o,zz=p.z+p.tx*o;if(x<-.5||zz<-.5||x>L+.5||zz>L+.5)continue;const tx=Math.floor(x/TILE),tz=Math.floor(zz/TILE);if(!z.inside(tx,tz))continue;const i=z.idx(tx,tz);if(z.occ[i]>=0||z.tiles[i]===T.WATER)return false}
 for(const p of samplePts(r,3))if(p.x<-.5||p.z<-.5||p.x>L+.5||p.z>L+.5)return false;
 return true}
/* une liaison reste hors de tous les carrés (elle peut s'arrêter sur leur bord) et dans la carte */
function linkOk(r){const hw=r.w/2,P=samplePts(r,1.5),L=P[P.length-1].s,Z=[...zones.values()].map(q=>q.rect());
 for(const p of P){if(Math.abs(p.x)>LIM||Math.abs(p.z)>LIM)return false;const offs=p.s>hw+1.5&&p.s<L-hw-1.5?[-hw+.3,0,hw-.3]:[0];
  for(const o of offs){const x=p.x-p.tz*o,zz=p.z+p.tx*o;if(Z.some(R=>inRect(R,x,zz,1)))return false}}return true}
/* découpe la route au bord de mon carré : partie dedans (route du quartier), partie dehors (liaison) */
function plan(z,r){if(Math.hypot(r.b[0]-r.a[0],r.b[1]-r.a[1])<4)return{ok:false,parts:[],why:'Trop court.'};
 const Rr=z.rect(),ins=t=>{const p=bez(r,t);return inRect(Rr,p[0],p[1],-.02)},N=160,st=[];for(let i=0;i<=N;i++)st.push(ins(i/N));
 const ch=[];for(let i=1;i<=N;i++)if(st[i]!==st[i-1])ch.push(i);
 let parts;if(!ch.length)parts=[{k:st[0]?'zone':'link',r}];
 else if(ch.length>1)return{ok:false,parts:[{k:'link',r}],why:'Une route ne peut franchir le bord de ton carré qu’une seule fois.'};
 else{let lo=(ch[0]-1)/N,hi=ch[0]/N;const s0=st[ch[0]-1];for(let k=0;k<24;k++){const m=(lo+hi)/2;if(ins(m)===s0)lo=m;else hi=m}
  const [a,b]=splitBez(r,(lo+hi)/2);let [x,y]=a.b;const e=[[Math.abs(x-Rr.x0),0,Rr.x0],[Math.abs(Rr.x1-x),0,Rr.x1],[Math.abs(y-Rr.z0),1,Rr.z0],[Math.abs(Rr.z1-y),1,Rr.z1]].sort((p,q)=>p[0]-q[0])[0];
  if(e[1]===0)x=e[2];else y=e[2];a.b=b.a=[x,y];parts=[{k:s0?'zone':'link',r:a},{k:s0?'link':'zone',r:b}].filter(p=>Math.hypot(p.r.b[0]-p.r.a[0],p.r.b[1]-p.r.a[1])>1.5)}
 for(const p of parts){if(p.k==='zone'){p.l={...p.r,a:toL(z,p.r.a),b:toL(z,p.r.b),c:toL(z,p.r.c)};if(!roadOk(z,p.l))return{ok:false,parts,why:'La route traverse un bâtiment ou de l’eau.'}}
  else if(!linkOk(p.r))return{ok:false,parts,why:'Hors de ton carré, une route ne peut pas entrer dans le carré d’un autre : arrête-la sur son bord.'}}
 return{ok:true,parts}}
function wdot(p,r=1,col=0xffffff){const m=new THREE.Mesh(dotGeo,dotMat.clone());m.material.color.set(col);m.scale.setScalar(r);m.position.set(p[0],rh(p[0],p[1])+.6,p[1]);m.renderOrder=7;prev.add(m)}
function prevRoad(r,ok){for(const m of buildRoadMeshes([r],rh,{caps:true})){m.material=prevMat(r.t,ok);m.renderOrder=6;prev.add(m)}}
function redrawRoad(){const z=myZone();clearPrev();if(!z)return;
 if(B.selRoad>=0&&z.roads[B.selRoad]){const r=z.roads[B.selRoad];prevRoad({...r,w:B.road.w,a:toW(z,r.a),b:toW(z,r.b),c:r.c&&toW(z,r.c)},true);return}
 if(B.selLink>=0&&linkList()[B.selLink]){prevRoad({...linkList()[B.selLink],w:B.road.w},true);return}
 if(B.tool!=='road'||!hover)return;const s=snapPt(z,hover.wx,hover.wz);wdot(s.p,s.end||s.split||s.edge?1.6:1,s.end||s.split?0x60a5fa:s.edge?0xf5b82e:0xffffff);
 RD.pts.forEach((p,i)=>wdot(p,1.2,i===1?0xf5b82e:0x60a5fa));
 const r=candidate(s.p);if(!r)return;const pl=plan(z,r);RD.ok=pl.ok;for(const p of pl.parts)prevRoad(p.r,pl.ok);if(!pl.parts.length)prevRoad(r,false)}
function roadClick(t){const z=myZone(),s=snapPt(z,t.wx,t.wz);
 if(!RD.pts.length){if(!z.contains(s.p[0],s.p[1])&&[...zones.values()].some(q=>inRect(q.rect(),s.p[0],s.p[1],.5))){G.ui.toast?.('C’est le carré d’un autre membre : hors du tien, tu peux seulement tracer des routes et chemins entre les quartiers.');return}
  RD.pts=[s.p];RD.snapA=s;redrawRoad();return}
 if(B.road.curve&&RD.pts.length===1){RD.pts.push(s.p);redrawRoad();return}
 const r=candidate(s.p),pl=plan(z,r);if(!pl.ok){G.ui.toast?.(pl.why||'Tracé impossible ici.');return}
 const sa=RD.snapA,splits=[];if(sa?.split)splits.push([sa.split,'a']);if(s.split)splits.push([s.split,'b']);
 const zoneTouched=pl.parts.some(p=>p.k==='zone')||splits.some(([sp])=>sp.k==='zone');
 commit(z,()=>{let a=r.a,b=r.b;
  // coupe les routes traversées aux extrémités (la plus haute d'abord)
  splits.sort((p,q)=>p[0].k===q[0].k?q[0].ri-p[0].ri:0);
  for(const [sp,k] of splits){const m=sp.k==='zone'?toW(z,splitIn(z.roads,sp.ri,sp.t)):splitIn(linkList(),sp.ri,sp.t);if(k==='a')a=m;else b=m}
  const p2=plan(z,{...r,a,b});
  for(const p of (p2.ok?p2:pl).parts){if(p.k==='zone'){z.roads.push({t:p.l.t,w:p.l.w,a:p.l.a,b:p.l.b,c:p.l.c||null});
    const P=samplePts(p.l,2),hw=p.l.w/2+1;z.d=z.d.filter(o=>!P.some(q=>Math.abs(q.x-o.x)<hw&&Math.abs(q.z-o.z)<hw&&Math.hypot(q.x-o.x,q.z-o.z)<hw))}
   else{const f=v=>+v.toFixed(2);linkList().push({t:p.r.t,w:p.r.w,a:p.r.a.map(f),b:p.r.b.map(f),c:p.r.c?p.r.c.map(f):null,by:S.me})}}},!zoneTouched);
 if(pl.parts.some(p=>p.k==='link'))G.ui.toast?.('Liaison tracée : elle relie les quartiers pour tout le monde.');
 RD.pts=[s.p];RD.snapA={p:s.p,end:true};redrawRoad()}

/* ----- Relief au pinceau ----- */
let terr=null;
function terrainStep(dt){const z=myZone();if(!terr||!hover||!z)return;const n=z.n,N=n+1,R=B.terr.size,st=B.terr.str,cx=hover.lx,cz=hover.lz,mode=B.terr.mode,h=z.h;
 const i0=Math.max(1,Math.floor((cx-R)/TILE)),i1=Math.min(n-1,Math.ceil((cx+R)/TILE)),j0=Math.max(1,Math.floor((cz-R)/TILE)),j1=Math.min(n-1,Math.ceil((cz+R)/TILE));let ch=false;
 const old=mode==='smooth'?h.slice():null;
 for(let j=j0;j<=j1;j++)for(let i=i0;i<=i1;i++){const d=Math.hypot(i*TILE-cx,j*TILE-cz);if(d>R)continue;const w=smooth(R,R*.35,d),k=j*N+i;let v=h[k];
  if(mode==='raise')v+=st*7*dt*w;else if(mode==='lower')v-=st*7*dt*w;
  else if(mode==='flatten')v+=(terr.target-v)*Math.min(1,dt*4*st)*w;
  else if(mode==='smooth')v+=((old[k-1]+old[k+1]+old[k-N]+old[k+N])/4-v)*Math.min(1,dt*6*st)*w;
  else v+=(groundAt(z.ox+i*TILE,z.oz+j*TILE)-v)*Math.min(1,dt*3*st)*w;
  v=clamp(v,WATER_Y-12,260);if(v!==h[k]){h[k]=v;ch=true}}
 if(ch){z.updateGround();terr.changed=true}}

let stroke=null;
const brushFill=new THREE.Mesh(new THREE.CircleGeometry(1,48).rotateX(-Math.PI/2),new THREE.MeshBasicMaterial({color:0x3fa9f5,transparent:true,opacity:.22,depthTest:false,depthWrite:false,toneMapped:false}));brushFill.renderOrder=5;brushFill.visible=false;vis.add(brushFill);
function circleCells(z,t){const R=B.wsize,out=[];const x0=Math.floor((t.lx-R)/TILE),x1=Math.floor((t.lx+R)/TILE),y0=Math.floor((t.lz-R)/TILE),y1=Math.floor((t.lz+R)/TILE);
 for(let y=y0;y<=y1;y++)for(let x=x0;x<=x1;x++){if(!z.inside(x,y))continue;const cx=Math.max(x*TILE,Math.min(t.lx,(x+1)*TILE)),cy=Math.max(y*TILE,Math.min(t.lz,(y+1)*TILE));
  // une tuile est prise si son centre est dans le cercle (ou si le cercle est plus petit qu'une tuile et la touche)
  if(Math.hypot((x+.5)*TILE-t.lx,(y+.5)*TILE-t.lz)<=R||(R<TILE*.75&&Math.hypot(cx-t.lx,cy-t.lz)<R*.6))out.push([x,y])}
 if(!out.length&&t.in)out.push([t.x,t.y]);return out}
function strokeAdd(z,t){for(const c of circleCells(z,t))stroke.set(c+'',c)}
function showBrush(t){const z=myZone();if(!z||!t)return;const R=brushSize(),y=z.hl(clamp(t.lx,0,z.n*TILE),clamp(t.lz,0,z.n*TILE))+.3;
 brush.visible=true;brush.scale.setScalar(R);brush.position.set(t.wx,y,t.wz);brush.material.color.set(B.tool==='water'?0x9fdcff:B.tool==='grass'?0xc6f7a0:0xffffff);
 brushFill.visible=B.tool!=='terrain';if(brushFill.visible){brushFill.scale.setScalar(R);brushFill.position.set(t.wx,y-.02,t.wz);brushFill.material.color.set(B.tool==='water'?0x3fa9f5:0x7ccf55)}
 if(B.tool==='terrain')return;const tt=TILE_OF[B.tool],cells=stroke?[...stroke.values()]:circleCells(z,t);
 highlight(z,cells,cells.every(([x,y])=>paintable(z,x,y,tt))?(B.tool==='water'?C_WAT:C_OK):C_BAD)}

/* ----- Souris ----- */
export function pointerDown(e){if(!B.on)return;const z=myZone();
 if(e.button===2){if(RD.pts.length){cancelRoad();redrawRoad()}return}if(e.button!==0)return;const t=tileAt(e);if(!t)return;hover=t;
 if(B.tool==='select'){const o=t.in?z.occ[z.idx(t.x,t.y)]:-1;B.sel=o;B.selRoad=-1;if(o<0){let bd=1e9;z.roads.forEach((r,i)=>{const hw=(r.w||ROAD_TYPES[r.t].w)/2;for(const p of samplePts(r,2)){const d=Math.hypot(p.x-t.lx,p.z-t.lz);if(d<hw+.5&&d<bd){bd=d;B.selRoad=i}}});if(B.selRoad>=0){const r=z.roads[B.selRoad];B.road.t=r.t;B.road.w=r.w||ROAD_TYPES[r.t].w}}
  B.selLink=-1;if(o<0&&B.selRoad<0&&!t.in){B.selLink=linkAt(t.wx,t.wz);if(B.selLink>=0){const r=linkList()[B.selLink];B.road.t=r.t;B.road.w=r.w||ROAD_TYPES[r.t].w}}
  redrawRoad();emit();return}
 if(B.tool==='place'){placeAt(t);return}
 if(B.tool==='road'){roadClick(t);return}
 if(B.tool==='terrain'){terr={snap:snap(z),target:z.hl(t.lx,t.lz),changed:false};return}
 if(B.tool==='water'||B.tool==='grass'){stroke=new Map();strokeAdd(z,t);showBrush(t);return}
 if(B.tool==='deco'){drag={a:t,last:null};decoAt(t);return}
 if(!t.in)return;drag={a:t,b:t}}
export function pointerMove(e){if(!B.on)return;const t=tileAt(e);hover=t;if(!t)return;const z=myZone();
 if(B.tool==='terrain'){showBrush(t);hl.count=0;return}
 if(B.tool==='water'||B.tool==='grass'){if(stroke)strokeAdd(z,t);showBrush(t);return}
 if(B.tool==='road'){redrawRoad();hl.count=0;return}
 if(drag&&B.tool==='deco'){decoAt(t);return}
 if(drag){drag.b={x:clamp(t.x,0,z.n-1),y:clamp(t.y,0,z.n-1)};const line=B.tool==='path';const cells=cellsOf(drag.a,drag.b,line);
  const tt=TILE_OF[B.tool];highlight(z,cells,B.tool==='bull'?C_DEL:cells.every(([x,y])=>paintable(z,x,y,tt))?C_OK:C_BAD);return}
 if(B.tool==='place'&&B.type){const ty=typeOf(B.type),[w,d]=B.rot%2?[ty.d,ty.w]:[ty.w,ty.d];const x=t.x-Math.floor((w-1)/2),y=t.y-Math.floor((d-1)/2);hover.px=x;hover.py=y;
  const ok=z.canPlace(B.type,x,y,B.rot)&&(!ty.prem||isPrem(meM()));setGhost(z,B.type,x,y,B.rot,B.variant,B.pal,ok);return}
 ghost.visible=false;
 if(B.tool==='select'){const o=t.in?z.occ[z.idx(t.x,t.y)]:-1;const s=B.sel>=0?B.sel:o;if(s>=0){const b=z.b[s],[w,d]=z.dims(b);const c=[];for(let k=0;k<d;k++)for(let j=0;j<w;j++)c.push([b.x+j,b.z+k]);highlight(z,c,C_SEL)}else hl.count=0;return}
 if(t.in)highlight(z,[[t.x,t.y]],B.tool==='bull'?C_DEL:C_OK);else hl.count=0}
export function pointerUp(e){if(!B.on)return;const z=myZone();
 if(terr){const tr=terr;terr=null;if(tr.changed){pushUndo(tr.snap);
  // l'eau suit le relief creusé
  rebuild(z);emit()}return}
 if(stroke){const cells=[...stroke.values()];stroke=null;hl.count=0;paintCells(z,TILE_OF[B.tool],cells);if(hover)showBrush(hover);return}
 if(!drag)return;const d=drag;drag=null;if(B.tool==='deco'){rebuild(z);return}
 const cells=cellsOf(d.a,d.b,B.tool==='path');hl.count=0;
 if(B.tool==='bull'){const set=new Set(cells.map(c=>c+'')),x0=Math.min(d.a.x,d.b.x)*TILE,x1=(Math.max(d.a.x,d.b.x)+1)*TILE,z0=Math.min(d.a.y,d.b.y)*TILE,z1=(Math.max(d.a.y,d.b.y)+1)*TILE;
  commit(z,()=>{z.b=z.b.filter(b=>{const [w,dd]=z.dims(b);for(let k=0;k<dd;k++)for(let j=0;j<w;j++)if(set.has([b.x+j,b.z+k]+''))return false;return true});
   z.d=z.d.filter(o=>!set.has([Math.floor(o.x/TILE),Math.floor(o.z/TILE)]+''));
   z.roads=z.roads.filter(r=>!samplePts(r,2).some(p=>p.x>x0&&p.x<x1&&p.z>z0&&p.z<z1))});return}
 paintCells(z,TILE_OF[B.tool],cells)}
function paintCells(z,tt,cells){const ok=cells.filter(([x,y])=>paintable(z,x,y,tt));if(!ok.length){G.ui.toast?.('Il y a un bâtiment ou une route ici.');return}
 commit(z,()=>{const set=new Set(ok.map(c=>c+'')),N=z.n+1;
  if(tt===T.WATER){let lv=1e9;for(const [x,y] of ok)for(const [i,j] of [[x,y],[x+1,y],[x,y+1],[x+1,y+1]])lv=Math.min(lv,z.h[j*N+i]);lv-=.35;
   // le coup de pinceau rejoint les plans d'eau qu'il touche : un seul niveau pour tout l'étang
   const seen=new Set(ok.map(([x,y])=>z.idx(x,y))),q=[];for(const [x,y] of ok)for(const [dx,dy] of [[1,0],[-1,0],[0,1],[0,-1]]){const X=x+dx,Y=y+dy;if(z.inside(X,Y)&&!seen.has(z.idx(X,Y))&&z.tiles[z.idx(X,Y)]===T.WATER){seen.add(z.idx(X,Y));q.push([X,Y])}}
   for(let k=0;k<q.length&&k<6000;k++){const [x,y]=q[k];const w=z.wl[z.idx(x,y)];if(w===w)lv=Math.min(lv,w);for(const [dx,dy] of [[1,0],[-1,0],[0,1],[0,-1]]){const X=x+dx,Y=y+dy;if(z.inside(X,Y)&&!seen.has(z.idx(X,Y))&&z.tiles[z.idx(X,Y)]===T.WATER){seen.add(z.idx(X,Y));q.push([X,Y])}}}
   ok.push(...q);
   for(const [x,y] of ok){z.wl[z.idx(x,y)]=lv;for(const [i,j] of [[x,y],[x+1,y],[x,y+1],[x+1,y+1]])if(!z.locked(i,j))z.h[j*N+i]=Math.min(z.h[j*N+i],lv-1.6)}}
  else for(const [x,y] of ok)z.wl[z.idx(x,y)]=NaN;
  for(const [x,y] of ok)z.tiles[z.idx(x,y)]=tt;if(tt!==T.GRASS)z.d=z.d.filter(o=>!set.has([Math.floor(o.x/TILE),Math.floor(o.z/TILE)]+''))})}
function placeAt(t){const z=myZone(),ty=typeOf(B.type);{const [w,d]=B.rot%2?[ty.d,ty.w]:[ty.w,ty.d];hover.px=t.x-Math.floor((w-1)/2);hover.py=t.y-Math.floor((d-1)/2)}
 if(ty.prem&&!isPrem(meM())){G.ui.toast?.('Ce bâtiment est réservé aux membres Onirique.');return}
 const x=hover.px,y=hover.py;if(!z.canPlace(B.type,x,y,B.rot)){G.ui.toast?.('Emplacement occupé (bâtiment, route, eau) ou hors de ton terrain.');return}
 commit(z,()=>{z.b.push({t:B.type,x,z:y,r:B.rot,v:B.variant,p:B.pal});const set=new Set();const [w,d]=B.rot%2?[ty.d,ty.w]:[ty.w,ty.d];for(let k=0;k<d;k++)for(let j=0;j<w;j++)set.add([x+j,y+k]+'');z.d=z.d.filter(o=>!set.has([Math.floor(o.x/TILE),Math.floor(o.z/TILE)]+''))});
 if(B.moving){B.moving=null;B.tool='select';B.type=null;ghost.visible=false}else B.variant=Math.floor(Math.random()*1e6);ghostKey='';emit()}
function decoAt(t){const z=myZone();if(!t.in)return;const lx=t.lx,lz=t.lz;if(drag.last&&Math.hypot(lx-drag.last[0],lz-drag.last[1])<(/Tree|Willow/.test(B.deco)?3.2:1.4))return;
 const i=z.idx(t.x,t.y);if(z.tiles[i]===T.WATER||z.occ[i]>=0||z.nearRoad(lx,lz,.3))return;
 if(!drag.last)pushUndo(snap(z));drag.last=[lx,lz];const D=DECOS.find(d=>d.id===B.deco);const m=D.v?B.deco+'_'+(1+Math.floor(Math.random()*D.v)):B.deco;
 const o={m,x:lx,z:lz,r:Math.random()*TAU,s:/Tree|Willow/.test(m)?.65+Math.random()*.35:.8+Math.random()*.5};z.d.push(o);
 z.props=z.props.concat([{m:o.m,x:z.ox+o.x,z:z.oz+o.z,y:z.hl(o.x,o.z)-.05,r:o.r,s:o.s}]);setProps('zone:'+z.id,z.props);flushProps()}

/* ----- Clavier et caméra ----- */
addEventListener('keydown',e=>{if(!B.on||e.target.closest('input,textarea,select'))return;
 if((e.ctrlKey||e.metaKey)&&e.code==='KeyZ'){e.preventDefault();e.shiftKey?redo():undo();return}if((e.ctrlKey||e.metaKey)&&e.code==='KeyY'){e.preventDefault();redo();return}
 if(e.code==='KeyR')rotate();else if(e.code==='Escape'){if(RD.pts.length){cancelRoad();redrawRoad();return}if(B.moving)cancelMove();setTool('select')}else if(e.code==='Delete'||e.code==='Backspace')delSel();else if(e.code==='KeyV')reroll();
 else if((e.code==='BracketLeft'||e.code==='BracketRight'||e.key==='['||e.key===']')&&ROUND.has(B.tool)){const up=e.code==='BracketRight'||e.key===']';setBrushSize(brushSize()*(up?1.2:1/1.2)+(up?1:-1))}
 else if(e.code==='KeyC'&&B.tool==='road'){B.road.curve=!B.road.curve;cancelRoad();emit()}
 else{const t=TOOLS.find(t=>'Digit'+t.k===e.code);if(t)setTool(t.id)}});
const fw=new THREE.Vector3(),rt=new THREE.Vector3();
export function update(dt){if(tw){tw.t=Math.min(1,tw.t+dt*1.6);const k=tw.t*tw.t*(3-2*tw.t);controls.target.lerpVectors(tw.a,tw.b,k);camera.position.lerpVectors(tw.pa,tw.pb,k);if(tw.t>=1)tw=null;return}
 if(!B.on)return;if(terr)terrainStep(dt);const k=G.keys;const mx=(k.d||k.right?1:0)-(k.a||k.q||k.left?1:0),mz=(k.w||k.z||k.up?1:0)-(k.s||k.down?1:0);
 if(mx||mz){camera.getWorldDirection(fw);fw.y=0;fw.normalize();rt.crossVectors(fw,new THREE.Vector3(0,1,0));const sp=camera.position.distanceTo(controls.target)*(k.shift?1.6:.8)*dt;
  const d=fw.multiplyScalar(mz*sp).add(rt.multiplyScalar(mx*sp));controls.target.add(d);camera.position.add(d)}
 const z=myZone();if(z){const cx=clamp(controls.target.x,-LIM,LIM),cz=clamp(controls.target.z,-LIM,LIM);const dx=cx-controls.target.x,dz=cz-controls.target.z;
  const ty=rh(cx,cz),dy=(ty-controls.target.y)*Math.min(1,dt*4);controls.target.x+=dx;controls.target.z+=dz;controls.target.y+=dy;camera.position.x+=dx;camera.position.z+=dz;camera.position.y+=dy}}
G.builder={update};
G.brushWheel=dir=>{if(!B.on||!ROUND.has(B.tool))return false;const v=brushSize();setBrushSize(v*(dir>0?1.15:1/1.15)+dir);return true};

/* ----- Vignettes ----- */
const thumbs=new Map();let thumbScene=null;const queue=[];let busy=false;
export function thumb(id,theme){const tt=typeOf(id);if(tt?.th)return Promise.resolve(tt.th);const key=id+theme;if(thumbs.has(key))return Promise.resolve(thumbs.get(key));return new Promise(res=>{queue.push({id,theme,key,res});pump()})}
function pump(){if(busy||!queue.length)return;busy=true;requestAnimationFrame(()=>{const {id,theme,key,res}=queue.shift();
 if(!thumbScene)thumbScene=studio();const th=TH[theme]||TH.metropole,v=7,pal=autoPalette(th,v),gen=generate(id,v,{w:pal.w,r:pal.r,a:pal.a},th);
 const g=new THREE.Group();g.add(new THREE.Mesh(gen.m.geometry(),buildingMaterial()));for(const p of gen.props){const geo=MODELS[p.m];if(!geo)continue;const m=new THREE.Mesh(geo,modelMat);m.position.set(p.x,p.y||0,p.z);m.rotation.y=p.r||0;m.scale.setScalar(p.s||1);g.add(m)}
 thumbScene.add(g);thumbScene.environment=scene.environment;const ty=typeOf(id),W=ty.w*TILE,D=ty.d*TILE,R=Math.max(W,D,gen.h*.9);
 const cam=new THREE.PerspectiveCamera(30,4/3,.5,2000);cam.position.set(R*1.25,R*.95+gen.h*.25,R*1.55);cam.lookAt(0,gen.h*.32,0);
 const aux=getAux();aux.setSize(200,150,false);aux.setClearColor(0x000000,0);aux.render(thumbScene,cam);const url=aux.domElement.toDataURL('image/png');
 thumbScene.remove(g);g.traverse(o=>{if(o.geometry&&!Object.values(MODELS).includes(o.geometry))o.geometry.dispose()});thumbs.set(key,url);res(url);busy=false;pump()})}
