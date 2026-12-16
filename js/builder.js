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
import {ROAD_TYPES,buildRoadMeshes,roadTex,samplePts,bez} from './roads.js';
import {refreshZoneCars} from './traffic.js';
import {getAux,studio} from './aux.js';
import {G,controls,saveZone,exitCar} from './game.js';
import {S,isPrem,meM,TH} from './data.js';
import {groundAt,WATER_Y} from './world.js';
import {clamp,TAU,smooth} from './util.js';

export const B={tool:'select',type:null,rot:0,variant:1,pal:-1,deco:'CommonTree',sel:-1,selRoad:-1,moving:null,undo:[],redo:[],on:false,listeners:new Set(),
 road:{t:'rue',w:10,curve:false},terr:{mode:'raise',size:14,str:1}};
export const TOOLS=[
 {id:'select',n:'Sélection',k:'1',d:'Clique un bâtiment ou une route pour la modifier, la déplacer ou la supprimer.'},
 {id:'road',n:'Route',k:'2',d:'Clique le départ puis l’arrivée. En mode courbe : départ, point de courbure, arrivée. Les routes se raccordent toutes seules.'},
 {id:'path',n:'Allée',k:'3',d:'Allées piétonnes en pavés clairs, tuile par tuile.'},
 {id:'pave',n:'Place',k:'4',d:'Dalles de pierre sur une zone rectangulaire.'},
 {id:'water',n:'Eau',k:'5',d:'Creuse un bassin, un canal ou un étang.'},
 {id:'grass',n:'Herbe',k:'6',d:'Remet de la pelouse (efface allées, places et eau).'},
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
const C_OK=new THREE.Color(0x4ade80),C_BAD=new THREE.Color(0xf05252),C_DEL=new THREE.Color(0xff9a3c),C_SEL=new THREE.Color(0x60a5fa);
const prev=new THREE.Group();vis.add(prev);
const dotGeo=new THREE.SphereGeometry(1,12,8),dotMat=new THREE.MeshBasicMaterial({color:0xffffff,depthTest:false,toneMapped:false});
const brush=new THREE.Mesh(new THREE.RingGeometry(.94,1,48).rotateX(-Math.PI/2),new THREE.MeshBasicMaterial({color:0xffffff,transparent:true,opacity:.8,depthTest:false,toneMapped:false}));brush.renderOrder=6;brush.visible=false;vis.add(brush);
function makeGrid(z){if(grid){vis.remove(grid);grid.geometry.dispose()}const p=[],n=z.n,N=n+1,H=(i,j)=>z.h[j*N+i]+.08;
 for(let i=0;i<=n;i++)for(let j=0;j<n;j++){p.push(i*TILE,H(i,j),j*TILE,i*TILE,H(i,j+1),(j+1)*TILE);p.push(j*TILE,H(j,i),i*TILE,(j+1)*TILE,H(j+1,i),i*TILE)}
 const g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.Float32BufferAttribute(p,3));grid=new THREE.LineSegments(g,new THREE.LineBasicMaterial({color:0xffffff,transparent:true,opacity:.16,depthWrite:false}));grid.position.set(z.ox,0,z.oz);grid.renderOrder=4;vis.add(grid)}
const tm=new THREE.Matrix4();
function highlight(z,cells,col){hl.count=Math.min(cells.length,1024);cells.slice(0,1024).forEach(([x,y],i)=>{tm.makeTranslation(z.ox+(x+.5)*TILE,z.hl((x+.5)*TILE,(y+.5)*TILE)+.15,z.oz+(y+.5)*TILE);hl.setMatrixAt(i,tm);hl.setColorAt(i,col)});hl.instanceMatrix.needsUpdate=true;if(hl.instanceColor)hl.instanceColor.needsUpdate=true}
function footY(z,x,y,w,d){const N=z.n+1;let mx=-1e9,s=0,c=0;for(let j=y;j<=y+d;j++)for(let i=x;i<=x+w;i++){const h=z.h[clamp(j,0,z.n)*N+clamp(i,0,z.n)];mx=Math.max(mx,h);s+=h;c++}return Math.max(s/c,mx-1.2)}
function setGhost(z,t,x,y,r,v,p,ok){const key=t+v+p+r;if(key!==ghostKey){ghostKey=key;while(ghost.children.length){const c=ghost.children.pop();if(c.geometry!==MODELS[c.userData.m])c.geometry.dispose()}
  const th=z.T,pal=p>=0?PALETTES[p]:autoPalette(th,v),gen=generate(t,v,{w:pal.w,r:pal.r,a:pal.a},th);ghost.add(new THREE.Mesh(gen.m.geometry(),ghostMat));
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
export function exitBuild(){B.on=false;G.mode='explore';vis.visible=false;cancelMove();cancelRoad();hl.count=0;ghost.visible=false;brush.visible=false;B.sel=-1;B.selRoad=-1;
 controls.minDistance=2.5;controls.maxDistance=70;controls.maxPolarAngle=1.48;controls.enablePan=false;controls.mouseButtons=saved.mb||controls.mouseButtons;controls.touches=saved.tc||controls.touches;
 const p=G.player.group.position;const d=new THREE.Vector3(-8,6,12);tween(new THREE.Vector3(p.x,p.y+1.15,p.z),new THREE.Vector3(p.x,p.y+1.15,p.z).add(d));emit()}
let tw=null;function tween(tgt,pos){tw={t:0,a:controls.target.clone(),b:tgt,pa:camera.position.clone(),pb:pos};if(G.shotFrames!=null){controls.target.copy(tgt);camera.position.copy(pos);tw=null}}

/* ----- Outils ----- */
export function setTool(t){cancelMove();cancelRoad();B.tool=t;if(t!=='place')B.type=null;B.sel=-1;B.selRoad=-1;hl.count=0;ghost.visible=false;brush.visible=false;emit()}
export function pickType(id){cancelMove();cancelRoad();B.tool='place';B.type=id;B.variant=Math.floor(Math.random()*1e6);B.pal=-1;ghostKey='';B.sel=-1;emit()}
export function setRoadType(t){const T_=ROAD_TYPES[t];if(!T_)return;B.road.t=t;B.road.w=T_.w;if(B.selRoad>=0){const z=myZone();commit(z,()=>{const r=z.roads[B.selRoad];r.t=t;r.w=T_.w})}emit()}
export function setRoadWidth(w){const T_=ROAD_TYPES[B.road.t];B.road.w=clamp(w,T_.min,T_.max);if(B.selRoad>=0){const z=myZone(),r=z.roads[B.selRoad];if(r){if(!B._wSnap){B._wSnap=snap(z)}r.w=B.road.w;clearTimeout(B._wT);B._wT=setTimeout(()=>{pushUndo(B._wSnap);B._wSnap=null;rebuild(z)},250)}}redrawRoad()}
export function rotate(){if(B.tool==='place')B.rot=(B.rot+1)%4;else if(B.sel>=0){const z=myZone(),b=z.b[B.sel];const r=(b.r+1)%4;if(z.canPlace(b.t,b.x,b.z,r,B.sel)){commit(z,()=>{b.r=r})}else G.ui.toast?.('Pas la place pour pivoter ici.')}emit()}
export function reroll(){if(B.tool==='place'){B.variant=Math.floor(Math.random()*1e6);emit();return}const z=myZone();if(B.sel>=0)commit(z,()=>{z.b[B.sel].v=Math.floor(Math.random()*1e6)});emit()}
export function setPal(p){if(B.tool==='place'){B.pal=p;emit();return}const z=myZone();if(B.sel>=0)commit(z,()=>{z.b[B.sel].p=p});emit()}
export function delSel(){const z=myZone();if(B.sel>=0){commit(z,()=>{z.b.splice(B.sel,1)});B.sel=-1}else if(B.selRoad>=0){commit(z,()=>{z.roads.splice(B.selRoad,1)});B.selRoad=-1}emit()}
export function moveSel(){const z=myZone();if(B.sel<0)return;const b=z.b[B.sel];B.moving={b:{...b},snap:snap(z)};z.b.splice(B.sel,1);z.build();flushProps();B.tool='place';B.type=b.t;B.rot=b.r;B.variant=b.v;B.pal=b.p;B.sel=-1;ghostKey='';emit()}
function cancelMove(){if(!B.moving)return;const z=myZone();restore(z,B.moving.snap);B.moving=null;B.tool='select';B.type=null}
const snap=z=>({tiles:z.tiles.slice(),h:z.h.slice(),wl:z.wl.slice(),roads:JSON.parse(JSON.stringify(z.roads)),b:JSON.parse(JSON.stringify(z.b.map(({t,x,z,r,v,p})=>({t,x,z,r,v,p})))),d:z.d.slice()});
function restore(z,s){z.tiles=s.tiles.slice();z.h=s.h.slice();z.wl=s.wl.slice();z.roads=JSON.parse(JSON.stringify(s.roads));z.b=JSON.parse(JSON.stringify(s.b));z.d=s.d.slice();rebuild(z)}
function rebuild(z){z.build();refreshZoneCars(z);flushProps();saveZone(z);if(B.on)makeGrid(z);G.ui.onZoneChange?.(z)}
function pushUndo(s){B.undo.push(s);if(B.undo.length>60)B.undo.shift();B.redo.length=0}
function commit(z,fn){pushUndo(snap(z));fn();rebuild(z)}
export function undo(){const z=myZone();if(!B.undo.length)return;B.redo.push(snap(z));restore(z,B.undo.pop());B.sel=-1;B.selRoad=-1;emit()}
export function redo(){const z=myZone();if(!B.redo.length)return;B.undo.push(snap(z));restore(z,B.redo.pop());B.sel=-1;B.selRoad=-1;emit()}
export function resetZone(kind){const z=myZone();commit(z,()=>{if(kind==='town')generateTown(z,meM().level,Math.floor(Math.random()*1e5));else{z.tiles.fill(0);z.b=[];z.d=[];z.roads=[];z.wl.fill(NaN);z.resetHeights()}})}

/* ----- Pointeur : rayon contre le sol du quartier ----- */
const ray=new THREE.Raycaster(),ndc=new THREE.Vector2(),plane=new THREE.Plane(new THREE.Vector3(0,1,0),0),hit=new THREE.Vector3();
function tileAt(e){const r=renderer.domElement.getBoundingClientRect();ndc.set((e.clientX-r.left)/r.width*2-1,-(e.clientY-r.top)/r.height*2+1);ray.setFromCamera(ndc,camera);const z=myZone();
 const hs=z.groundMesh?ray.intersectObject(z.groundMesh,false):[];if(hs.length)hit.copy(hs[0].point);else{plane.constant=-z.hAt(controls.target.x,controls.target.z);if(!ray.ray.intersectPlane(plane,hit))return null}
 const t=z.toTile(hit.x,hit.z);return{x:t.x,y:t.z,wx:hit.x,wz:hit.z,lx:hit.x-z.ox,lz:hit.z-z.oz,in:z.inside(t.x,t.z)}}
let drag=null,hover=null;
function cellsOf(a,b,line){const out=[];if(line){if(Math.abs(b.x-a.x)>=Math.abs(b.y-a.y)){const s=Math.sign(b.x-a.x)||1;for(let x=a.x;x!==b.x+s;x+=s)out.push([x,a.y])}else{const s=Math.sign(b.y-a.y)||1;for(let y=a.y;y!==b.y+s;y+=s)out.push([a.x,y])}}
 else for(let y=Math.min(a.y,b.y);y<=Math.max(a.y,b.y);y++)for(let x=Math.min(a.x,b.x);x<=Math.max(a.x,b.x);x++)out.push([x,y]);return out.filter(([x,y])=>myZone().inside(x,y))}
const TILE_OF={path:T.PATH,pave:T.PAVE,water:T.WATER,grass:T.GRASS};
function paintable(z,x,y,t){const i=z.idx(x,y);if(t===T.GRASS)return true;return z.occ[i]<0&&!z.rocc[i]}

/* ----- Routes libres ----- */
const RD={pts:[],snapA:null};
function cancelRoad(){RD.pts=[];RD.snapA=null;clearPrev()}
/* aimantation : extrémités, puis corps des routes (la route sera coupée pour faire un carrefour) */
function snapPt(z,lx,lz){const L=z.n*TILE;let best=null,bd=1e9;
 z.roads.forEach((r,ri)=>{for(const [k,p] of [['a',r.a],['b',r.b]]){const d=Math.hypot(p[0]-lx,p[1]-lz);if(d<Math.max(7,(r.w||ROAD_TYPES[r.t].w)*.6)&&d<bd){bd=d;best={p:[p[0],p[1]],end:true}}}});
 if(best)return best;
 z.roads.forEach((r,ri)=>{const hw=(r.w||ROAD_TYPES[r.t].w)/2,P=samplePts(r,1);P.forEach((q,i)=>{const d=Math.hypot(q.x-lx,q.z-lz);if(d<hw+2&&d<bd&&i>1&&i<P.length-2){bd=d;best={p:[q.x,q.z],split:{ri,t:i/(P.length-1)}}}})});
 if(best)return best;
 const e=Math.min(lx,lz,L-lx,L-lz);if(e<6){if(e===lx)lx=0;else if(e===lz)lz=0;else if(e===L-lx)lx=L;else lz=L}
 return{p:[clamp(lx,0,L),clamp(lz,0,L)]}}
function splitRoad(z,ri,t){const r=z.roads[ri],m=bez(r,t);let a,b;
 if(!r.c){a={...r,a:r.a,b:m,c:null};b={...r,a:m,b:r.b,c:null}}
 else{const c1=[r.a[0]+(r.c[0]-r.a[0])*t,r.a[1]+(r.c[1]-r.a[1])*t],c2=[r.c[0]+(r.b[0]-r.c[0])*t,r.c[1]+(r.b[1]-r.c[1])*t];a={...r,a:r.a,c:c1,b:m};b={...r,a:m,c:c2,b:r.b}}
 z.roads.splice(ri,1,a,b);return m}
function candidate(z,endP){const P=RD.pts;if(!P.length)return null;const w=B.road.w,t=B.road.t;let r;
 if(!B.road.curve||P.length===1&&!B.road.curve)r={t,w,a:P[0],b:endP,c:null};
 else if(P.length===1)r={t,w,a:P[0],b:endP,c:null};else r={t,w,a:P[0],b:endP,c:P[1]};return r}
function roadOk(z,r){const hw=r.w/2,L=z.n*TILE;if(Math.hypot(r.b[0]-r.a[0],r.b[1]-r.a[1])<4)return false;
 for(const p of samplePts(r,1.5))for(let o=-hw+.5;o<=hw-.5;o+=1.5){const x=p.x-p.tz*o,zz=p.z+p.tx*o;if(x<-.5||zz<-.5||x>L+.5||zz>L+.5)return false;const tx=Math.floor(x/TILE),tz=Math.floor(zz/TILE);if(!z.inside(tx,tz))continue;const i=z.idx(tx,tz);if(z.occ[i]>=0||z.tiles[i]===T.WATER)return false}
 return true}
function redrawRoad(){const z=myZone();clearPrev();if(!z)return;
 if(B.selRoad>=0&&z.roads[B.selRoad]){const r={...z.roads[B.selRoad],w:B.road.w};for(const m of buildRoadMeshes([r],(x,y)=>z.hl(x,y)+.08)){m.material=prevMat(r.t,true);m.position.set(z.ox,0,z.oz);m.renderOrder=6;prev.add(m)}return}
 if(B.tool!=='road'||!hover)return;const s=snapPt(z,hover.lx,hover.lz);dot(z,s.p,s.end||s.split?1.6:1,s.end||s.split?0x60a5fa:0xffffff);
 RD.pts.forEach((p,i)=>dot(z,p,1.2,i===1?0xf5b82e:0x60a5fa));
 const r=candidate(z,s.p);if(!r)return;const ok=roadOk(z,r);RD.ok=ok;
 for(const m of buildRoadMeshes([r],(x,y)=>z.hl(x,y)+.08,{caps:true})){m.material=prevMat(r.t,ok);m.position.set(z.ox,0,z.oz);m.renderOrder=6;prev.add(m)}}
function roadClick(t){const z=myZone(),s=snapPt(z,t.lx,t.lz);
 if(!RD.pts.length){RD.pts=[s.p];RD.snapA=s;redrawRoad();return}
 if(B.road.curve&&RD.pts.length===1){RD.pts.push(s.p);redrawRoad();return}
 const r=candidate(z,s.p);if(!roadOk(z,r)){G.ui.toast?.('La route traverse un bâtiment, de l’eau ou sort de ton terrain.');return}
 commit(z,()=>{const sa=RD.snapA;let a=r.a,b=r.b;
  // coupe les routes traversées aux extrémités (l'ordre compte : on coupe la plus haute d'abord)
  const splits=[];if(sa?.split)splits.push([sa.split,'a']);if(s.split)splits.push([s.split,'b']);splits.sort((p,q)=>q[0].ri-p[0].ri);
  for(const [sp,k] of splits){const m=splitRoad(z,sp.ri,sp.t);if(k==='a')a=m;else b=m}
  const nr={t:r.t,w:r.w,a,b,c:r.c};z.roads.push(nr);
  const P=samplePts(nr,2),hw=r.w/2+1;z.d=z.d.filter(o=>!P.some(p=>Math.abs(p.x-o.x)<hw&&Math.abs(p.z-o.z)<hw&&Math.hypot(p.x-o.x,p.z-o.z)<hw))});
 // on continue depuis l'arrivée (comme dans les city-builders)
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

/* ----- Souris ----- */
export function pointerDown(e){if(!B.on)return;const z=myZone();
 if(e.button===2){if(RD.pts.length){cancelRoad();redrawRoad()}return}if(e.button!==0)return;const t=tileAt(e);if(!t)return;hover=t;
 if(B.tool==='select'){const o=t.in?z.occ[z.idx(t.x,t.y)]:-1;B.sel=o;B.selRoad=-1;if(o<0){let bd=1e9;z.roads.forEach((r,i)=>{const hw=(r.w||ROAD_TYPES[r.t].w)/2;for(const p of samplePts(r,2)){const d=Math.hypot(p.x-t.lx,p.z-t.lz);if(d<hw+.5&&d<bd){bd=d;B.selRoad=i}}});if(B.selRoad>=0){const r=z.roads[B.selRoad];B.road.t=r.t;B.road.w=r.w||ROAD_TYPES[r.t].w}}
  redrawRoad();emit();return}
 if(B.tool==='place'){placeAt(t);return}
 if(B.tool==='road'){roadClick(t);return}
 if(B.tool==='terrain'){terr={snap:snap(z),target:z.hl(t.lx,t.lz),changed:false};return}
 if(B.tool==='deco'){drag={a:t,last:null};decoAt(t);return}
 if(!t.in)return;drag={a:t,b:t}}
export function pointerMove(e){if(!B.on)return;const t=tileAt(e);hover=t;if(!t)return;const z=myZone();
 if(B.tool==='terrain'){brush.visible=true;brush.scale.setScalar(B.terr.size);brush.position.set(t.wx,z.hl(clamp(t.lx,0,z.n*TILE),clamp(t.lz,0,z.n*TILE))+.3,t.wz);hl.count=0;return}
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
 if(!drag)return;const d=drag;drag=null;if(B.tool==='deco'){rebuild(z);return}
 const cells=cellsOf(d.a,d.b,B.tool==='path');hl.count=0;
 if(B.tool==='bull'){const set=new Set(cells.map(c=>c+'')),x0=Math.min(d.a.x,d.b.x)*TILE,x1=(Math.max(d.a.x,d.b.x)+1)*TILE,z0=Math.min(d.a.y,d.b.y)*TILE,z1=(Math.max(d.a.y,d.b.y)+1)*TILE;
  commit(z,()=>{z.b=z.b.filter(b=>{const [w,dd]=z.dims(b);for(let k=0;k<dd;k++)for(let j=0;j<w;j++)if(set.has([b.x+j,b.z+k]+''))return false;return true});
   z.d=z.d.filter(o=>!set.has([Math.floor(o.x/TILE),Math.floor(o.z/TILE)]+''));
   z.roads=z.roads.filter(r=>!samplePts(r,2).some(p=>p.x>x0&&p.x<x1&&p.z>z0&&p.z<z1))});return}
 const tt=TILE_OF[B.tool];const ok=cells.filter(([x,y])=>paintable(z,x,y,tt));if(!ok.length){G.ui.toast?.('Il y a un bâtiment ou une route ici.');return}
 commit(z,()=>{const set=new Set(ok.map(c=>c+'')),N=z.n+1;
  if(tt===T.WATER){let lv=1e9;for(const [x,y] of ok)for(const [i,j] of [[x,y],[x+1,y],[x,y+1],[x+1,y+1]])lv=Math.min(lv,z.h[j*N+i]);lv-=.35;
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
 else if(e.code==='KeyC'&&B.tool==='road'){B.road.curve=!B.road.curve;cancelRoad();emit()}
 else{const t=TOOLS.find(t=>'Digit'+t.k===e.code);if(t)setTool(t.id)}});
const fw=new THREE.Vector3(),rt=new THREE.Vector3();
export function update(dt){if(tw){tw.t=Math.min(1,tw.t+dt*1.6);const k=tw.t*tw.t*(3-2*tw.t);controls.target.lerpVectors(tw.a,tw.b,k);camera.position.lerpVectors(tw.pa,tw.pb,k);if(tw.t>=1)tw=null;return}
 if(!B.on)return;if(terr)terrainStep(dt);const k=G.keys;const mx=(k.d||k.right?1:0)-(k.a||k.q||k.left?1:0),mz=(k.w||k.z||k.up?1:0)-(k.s||k.down?1:0);
 if(mx||mz){camera.getWorldDirection(fw);fw.y=0;fw.normalize();rt.crossVectors(fw,new THREE.Vector3(0,1,0));const sp=camera.position.distanceTo(controls.target)*(k.shift?1.6:.8)*dt;
  const d=fw.multiplyScalar(mz*sp).add(rt.multiplyScalar(mx*sp));controls.target.add(d);camera.position.add(d)}
 const z=myZone();if(z){const m=60,cx=clamp(controls.target.x,z.ox-m,z.ox+z.n*TILE+m),cz=clamp(controls.target.z,z.oz-m,z.oz+z.n*TILE+m);const dx=cx-controls.target.x,dz=cz-controls.target.z;
  const ty=z.hAt(clamp(cx,z.ox,z.ox+z.n*TILE),clamp(cz,z.oz,z.oz+z.n*TILE)),dy=(ty-controls.target.y)*Math.min(1,dt*4);controls.target.x+=dx;controls.target.z+=dz;controls.target.y+=dy;camera.position.x+=dx;camera.position.z+=dz;camera.position.y+=dy}}
G.builder={update};

/* ----- Vignettes ----- */
const thumbs=new Map();let thumbScene=null;const queue=[];let busy=false;
export function thumb(id,theme){const key=id+theme;if(thumbs.has(key))return Promise.resolve(thumbs.get(key));return new Promise(res=>{queue.push({id,theme,key,res});pump()})}
function pump(){if(busy||!queue.length)return;busy=true;requestAnimationFrame(()=>{const {id,theme,key,res}=queue.shift();
 if(!thumbScene)thumbScene=studio();const th=TH[theme]||TH.metropole,v=7,pal=autoPalette(th,v),gen=generate(id,v,{w:pal.w,r:pal.r,a:pal.a},th);
 const g=new THREE.Group();g.add(new THREE.Mesh(gen.m.geometry(),buildingMaterial()));for(const p of gen.props){const geo=MODELS[p.m];if(!geo)continue;const m=new THREE.Mesh(geo,modelMat);m.position.set(p.x,p.y||0,p.z);m.rotation.y=p.r||0;m.scale.setScalar(p.s||1);g.add(m)}
 thumbScene.add(g);thumbScene.environment=scene.environment;const ty=typeOf(id),W=ty.w*TILE,D=ty.d*TILE,R=Math.max(W,D,gen.h*.9);
 const cam=new THREE.PerspectiveCamera(30,4/3,.5,2000);cam.position.set(R*1.25,R*.95+gen.h*.25,R*1.55);cam.lookAt(0,gen.h*.32,0);
 const aux=getAux();aux.setSize(200,150,false);aux.setClearColor(0x000000,0);aux.render(thumbScene,cam);const url=aux.domElement.toDataURL('image/png');
 thumbScene.remove(g);g.traverse(o=>{if(o.geometry&&!Object.values(MODELS).includes(o.geometry))o.geometry.dispose()});thumbs.set(key,url);res(url);busy=false;pump()})}
