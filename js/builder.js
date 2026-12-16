/* builder.js — mode construction (façon city-builder), uniquement sur son propre quartier, sans argent.
   Outils : sélection, routes, chemins, pavés, eau, herbe, démolition, arbres et décor, placement de bâtiments
   avec fantôme, rotation, variantes, palettes ; annuler / rétablir ; vignettes des bâtiments. */
import * as THREE from 'three';
import {camera,scene,renderer} from './render.js';
import {zones,T} from './city.js';
import {generate,typeOf,TYPES,TILE,PALETTES,autoPalette} from './buildings.js';
import {buildingMaterial} from './textures.js';
import {MODELS,modelMat} from './assets.js';
import {refreshZoneCars} from './traffic.js';
import {flushProps} from './assets.js';
import {aux,studio} from './aux.js';
import {G,controls,saveZone,exitCar} from './game.js';
import {S,isPrem,meM,TH} from './data.js';
import {clamp,TAU,rng} from './util.js';

export const B={tool:'select',type:null,rot:0,variant:1,pal:-1,deco:'CommonTree',sel:-1,moving:null,undo:[],redo:[],on:false,listeners:new Set()};
export const TOOLS=[
 {id:'select',n:'Sélection',k:'1',d:'Clique un bâtiment pour le pivoter, changer ses couleurs, le déplacer ou le supprimer.'},
 {id:'road',n:'Route',k:'2',d:'Glisse pour tracer une route. Les carrefours se raccordent tout seuls aux avenues.'},
 {id:'path',n:'Chemin',k:'3',d:'Allées piétonnes en pavés clairs.'},
 {id:'pave',n:'Place',k:'4',d:'Dalles de pierre sur une zone rectangulaire.'},
 {id:'water',n:'Eau',k:'5',d:'Creuse un bassin, un canal ou un étang.'},
 {id:'grass',n:'Herbe',k:'6',d:'Remet de la pelouse.'},
 {id:'deco',n:'Nature',k:'7',d:'Plante des arbres, buissons, fleurs ou rochers au pinceau.'},
 {id:'bull',n:'Démolir',k:'8',d:'Supprime bâtiments et décor dans la zone glissée.'}];
export const DECOS=[
 {id:'CommonTree',n:'Feuillu',v:5},{id:'CommonTree_Autumn',n:'Automne',v:5},{id:'BirchTree',n:'Bouleau',v:5},{id:'PineTree',n:'Sapin',v:5},{id:'Willow',n:'Saule',v:5},{id:'PalmTree',n:'Palmier',v:2},
 {id:'PineTree_Snow',n:'Sapin enneigé',v:3},{id:'Bush',n:'Buisson',v:2},{id:'BushBerries',n:'Baies',v:2},{id:'Flowers',n:'Fleurs',v:0},{id:'Plant',n:'Plantes',v:5},{id:'Rock',n:'Rocher',v:5},{id:'Rock_Moss',n:'Rocher moussu',v:3},{id:'Grass',n:'Herbes hautes',v:0}];
const emit=()=>B.listeners.forEach(f=>f());
export const myZone=()=>zones.get(S.me);

/* ----- Visuels : grille, surbrillance, fantôme ----- */
const vis=new THREE.Group();scene.add(vis);vis.visible=false;
let grid=null;const hlGeo=new THREE.PlaneGeometry(TILE*.96,TILE*.96).rotateX(-Math.PI/2);
const hl=new THREE.InstancedMesh(hlGeo,new THREE.MeshBasicMaterial({transparent:true,opacity:.42,depthWrite:false,toneMapped:false}),1024);hl.count=0;hl.renderOrder=5;hl.frustumCulled=false;vis.add(hl);
const ghostMat=new THREE.MeshStandardMaterial({vertexColors:true,transparent:true,opacity:.72,roughness:.6,emissive:0x2a6a3a,emissiveIntensity:.35,depthWrite:true});
const ghost=new THREE.Group();vis.add(ghost);let ghostKey='';
const C_OK=new THREE.Color(0x4ade80),C_BAD=new THREE.Color(0xf05252),C_DEL=new THREE.Color(0xff9a3c),C_SEL=new THREE.Color(0x60a5fa);
function makeGrid(z){if(grid){vis.remove(grid);grid.geometry.dispose()}const p=[],n=z.n,L=n*TILE;for(let i=0;i<=n;i++){p.push(i*TILE,.06,0,i*TILE,.06,L,0,.06,i*TILE,L,.06,i*TILE)}
 const g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.Float32BufferAttribute(p,3));grid=new THREE.LineSegments(g,new THREE.LineBasicMaterial({color:0xffffff,transparent:true,opacity:.16,depthWrite:false}));grid.position.set(z.ox,0,z.oz);grid.renderOrder=4;vis.add(grid)}
const tm=new THREE.Matrix4();
function highlight(z,cells,col){hl.count=Math.min(cells.length,1024);cells.slice(0,1024).forEach(([x,y],i)=>{tm.makeTranslation(z.ox+(x+.5)*TILE,.08,z.oz+(y+.5)*TILE);hl.setMatrixAt(i,tm);hl.setColorAt(i,col)});hl.instanceMatrix.needsUpdate=true;if(hl.instanceColor)hl.instanceColor.needsUpdate=true}
function setGhost(z,t,x,y,r,v,p,ok){const key=t+v+p+r;if(key!==ghostKey){ghostKey=key;while(ghost.children.length){const c=ghost.children.pop();c.geometry.dispose()}
  const th=z.T,pal=p>=0?PALETTES[p]:autoPalette(th,v),gen=generate(t,v,{w:pal.w,r:pal.r,a:pal.a},th);ghost.add(new THREE.Mesh(gen.m.geometry(),ghostMat));
  for(const pr of gen.props.slice(0,40)){const g=MODELS[pr.m];if(!g)continue;const m=new THREE.Mesh(g,ghostMat);m.position.set(pr.x,pr.y||0,pr.z);m.rotation.y=pr.r||0;m.scale.setScalar(pr.s||1);ghost.add(m)}}
 const ty=typeOf(t),[w,d]=r%2?[ty.d,ty.w]:[ty.w,ty.d];ghost.position.set(z.ox+(x+w/2)*TILE,.02,z.oz+(y+d/2)*TILE);ghost.rotation.y=r*Math.PI/2;
 ghostMat.emissive.set(ok?0x2a7a3a:0xa02020);ghost.visible=true;const cells=[];for(let k=0;k<d;k++)for(let j=0;j<w;j++)cells.push([x+j,y+k]);highlight(z,cells,ok?C_OK:C_BAD)}

/* ----- Entrée / sortie du mode ----- */
const saved={};
export function enterBuild(){const z=myZone();if(!z)return false;if(G.seat)G.ui.standUp?.();exitCar();B.on=true;G.mode='build';vis.visible=true;makeGrid(z);
 Object.assign(saved,{min:controls.minDistance,max:controls.maxDistance,pol:controls.maxPolarAngle,pan:controls.enablePan,mb:{...controls.mouseButtons},tc:{...controls.touches}});
 controls.minDistance=12;controls.maxDistance=520;controls.maxPolarAngle=1.25;controls.enablePan=true;controls.screenSpacePanning=false;
 controls.mouseButtons={LEFT:-1,MIDDLE:THREE.MOUSE.PAN,RIGHT:THREE.MOUSE.ROTATE};controls.touches={ONE:-1,TWO:THREE.TOUCH.DOLLY_ROTATE};
 const c=new THREE.Vector3(z.ox+z.n*TILE/2,0,z.oz+z.n*TILE/2);const off=new THREE.Vector3(-.55,1.05,.8).normalize().multiplyScalar(z.n*TILE*1.15);
 tween(c,c.clone().add(off));G.player&&(G.player.group.visible=true);emit();return true}
export function exitBuild(){B.on=false;G.mode='explore';vis.visible=false;cancelMove();hl.count=0;ghost.visible=false;B.sel=-1;
 controls.minDistance=2.5;controls.maxDistance=70;controls.maxPolarAngle=1.48;controls.enablePan=false;controls.mouseButtons=saved.mb||controls.mouseButtons;controls.touches=saved.tc||controls.touches;
 const p=G.player.group.position;const d=new THREE.Vector3(-8,6,12);tween(new THREE.Vector3(p.x,p.y+1.15,p.z),new THREE.Vector3(p.x,p.y+1.15,p.z).add(d));emit()}
let tw=null;function tween(tgt,pos){tw={t:0,a:controls.target.clone(),b:tgt,pa:camera.position.clone(),pb:pos};if(G.shotFrames!=null){controls.target.copy(tgt);camera.position.copy(pos);tw=null}}

/* ----- Outils ----- */
export function setTool(t){cancelMove();B.tool=t;if(t!=='place')B.type=null;B.sel=-1;hl.count=0;ghost.visible=false;emit()}
export function pickType(id){cancelMove();B.tool='place';B.type=id;B.variant=Math.floor(Math.random()*1e6);B.pal=-1;ghostKey='';B.sel=-1;emit()}
export function rotate(){if(B.tool==='place')B.rot=(B.rot+1)%4;else if(B.sel>=0){const z=myZone(),b=z.b[B.sel];const r=(b.r+1)%4;if(z.canPlace(b.t,b.x,b.z,r,B.sel)){commit(z,()=>{b.r=r})}else G.ui.toast?.('Pas la place pour pivoter ici.')}emit()}
export function reroll(){if(B.tool==='place'){B.variant=Math.floor(Math.random()*1e6);emit();return}const z=myZone();if(B.sel>=0)commit(z,()=>{z.b[B.sel].v=Math.floor(Math.random()*1e6)});emit()}
export function setPal(p){if(B.tool==='place'){B.pal=p;emit();return}const z=myZone();if(B.sel>=0)commit(z,()=>{z.b[B.sel].p=p});emit()}
export function delSel(){const z=myZone();if(B.sel<0)return;commit(z,()=>{z.b.splice(B.sel,1)});B.sel=-1;emit()}
export function moveSel(){const z=myZone();if(B.sel<0)return;const b=z.b[B.sel];B.moving={b:{...b},snap:snap(z)};z.b.splice(B.sel,1);z.build();flushProps();B.tool='place';B.type=b.t;B.rot=b.r;B.variant=b.v;B.pal=b.p;B.sel=-1;ghostKey='';emit()}
function cancelMove(){if(!B.moving)return;const z=myZone();restore(z,B.moving.snap);B.moving=null;B.tool='select';B.type=null}
const snap=z=>JSON.stringify(z.serialize());
function restore(z,s){const o=JSON.parse(s),src=atob(o.tiles);for(let i=0;i<src.length;i++)z.tiles[i]=src.charCodeAt(i);z.b=o.b;z.d=o.d;rebuild(z)}
function rebuild(z){z.build();refreshZoneCars(z);flushProps();saveZone(z);G.ui.onZoneChange?.(z)}
function commit(z,fn){B.undo.push(snap(z));if(B.undo.length>80)B.undo.shift();B.redo.length=0;fn();rebuild(z)}
export function undo(){const z=myZone();if(!B.undo.length)return;B.redo.push(snap(z));restore(z,B.undo.pop());B.sel=-1;emit()}
export function redo(){const z=myZone();if(!B.redo.length)return;B.undo.push(snap(z));restore(z,B.redo.pop());B.sel=-1;emit()}
export function resetZone(kind){const z=myZone();commit(z,()=>{z.tiles.fill(0);z.b=[];z.d=[];if(kind==='town'){import('./city.js').then(m=>{m.generateTown(z,meM().level,Math.floor(Math.random()*1e5));rebuild(z)})}})}

/* ----- Souris ----- */
const ray=new THREE.Raycaster(),ndc=new THREE.Vector2(),plane=new THREE.Plane(new THREE.Vector3(0,1,0),0),hit=new THREE.Vector3();
function tileAt(e){const r=renderer.domElement.getBoundingClientRect();ndc.set((e.clientX-r.left)/r.width*2-1,-(e.clientY-r.top)/r.height*2+1);ray.setFromCamera(ndc,camera);if(!ray.ray.intersectPlane(plane,hit))return null;const z=myZone();const t=z.toTile(hit.x,hit.z);return{x:t.x,y:t.z,wx:hit.x,wz:hit.z,in:z.inside(t.x,t.z)}}
let drag=null,hover=null;
function cellsOf(a,b,line){const out=[];if(line){if(Math.abs(b.x-a.x)>=Math.abs(b.y-a.y)){const s=Math.sign(b.x-a.x)||1;for(let x=a.x;x!==b.x+s;x+=s)out.push([x,a.y])}else{const s=Math.sign(b.y-a.y)||1;for(let y=a.y;y!==b.y+s;y+=s)out.push([a.x,y])}}
 else for(let y=Math.min(a.y,b.y);y<=Math.max(a.y,b.y);y++)for(let x=Math.min(a.x,b.x);x<=Math.max(a.x,b.x);x++)out.push([x,y]);return out.filter(([x,y])=>myZone().inside(x,y))}
const TILE_OF={road:T.ROAD,path:T.PATH,pave:T.PAVE,water:T.WATER,grass:T.GRASS};
function paintable(z,x,y,t){const o=z.occ[z.idx(x,y)];return o<0||t===T.GRASS}
export function pointerDown(e){if(!B.on||e.button!==0)return;const t=tileAt(e);if(!t)return;const z=myZone();
 if(B.tool==='select'){const o=t.in?z.occ[z.idx(t.x,t.y)]:-1;B.sel=o;emit();return}
 if(B.tool==='place'){placeAt(t);return}
 if(B.tool==='deco'){drag={a:t,last:null};decoAt(t);return}
 if(!t.in)return;drag={a:t,b:t}}
export function pointerMove(e){if(!B.on)return;const t=tileAt(e);hover=t;if(!t)return;const z=myZone();
 if(drag&&B.tool==='deco'){decoAt(t);return}
 if(drag){drag.b={x:clamp(t.x,0,z.n-1),y:clamp(t.y,0,z.n-1)};const line=B.tool==='road'||B.tool==='path';const cells=cellsOf(drag.a,drag.b,line);
  const tt=TILE_OF[B.tool];highlight(z,cells,B.tool==='bull'?C_DEL:cells.every(([x,y])=>paintable(z,x,y,tt))?C_OK:C_BAD);return}
 if(B.tool==='place'&&B.type){const ty=typeOf(B.type),[w,d]=B.rot%2?[ty.d,ty.w]:[ty.w,ty.d];const x=t.x-Math.floor((w-1)/2),y=t.y-Math.floor((d-1)/2);hover.px=x;hover.py=y;
  const ok=z.canPlace(B.type,x,y,B.rot)&&(!ty.prem||isPrem(meM()));setGhost(z,B.type,x,y,B.rot,B.variant,B.pal,ok);return}
 ghost.visible=false;
 if(B.tool==='select'){const o=t.in?z.occ[z.idx(t.x,t.y)]:-1;const s=B.sel>=0?B.sel:o;if(s>=0){const b=z.b[s],[w,d]=z.dims(b);const c=[];for(let k=0;k<d;k++)for(let j=0;j<w;j++)c.push([b.x+j,b.z+k]);highlight(z,c,C_SEL)}else hl.count=0;return}
 if(t.in&&B.tool!=='deco')highlight(z,[[t.x,t.y]],B.tool==='bull'?C_DEL:C_OK);else if(B.tool==='deco'&&t.in)highlight(z,[[t.x,t.y]],C_OK);else hl.count=0}
export function pointerUp(e){if(!B.on||!drag)return;const z=myZone(),d=drag;drag=null;if(B.tool==='deco'){rebuild(z);return}
 const line=B.tool==='road'||B.tool==='path',cells=cellsOf(d.a,d.b,line);hl.count=0;
 if(B.tool==='bull'){const set=new Set(cells.map(c=>c+''));commit(z,()=>{z.b=z.b.filter(b=>{const [w,dd]=z.dims(b);for(let k=0;k<dd;k++)for(let j=0;j<w;j++)if(set.has([b.x+j,b.z+k]+''))return false;return true});
  z.d=z.d.filter(o=>!set.has([Math.floor(o.x/TILE),Math.floor(o.z/TILE)]+''))});return}
 const tt=TILE_OF[B.tool];const ok=cells.filter(([x,y])=>paintable(z,x,y,tt));if(!ok.length){G.ui.toast?.('Il y a un bâtiment ici : démolis-le d’abord.');return}
 commit(z,()=>{const set=new Set(ok.map(c=>c+''));for(const [x,y] of ok)z.tiles[z.idx(x,y)]=tt;if(tt!==T.GRASS)z.d=z.d.filter(o=>!set.has([Math.floor(o.x/TILE),Math.floor(o.z/TILE)]+''))})}
function placeAt(t){const z=myZone();if(!hover||hover.px==null)return pointerMove({clientX:0,clientY:0});const ty=typeOf(B.type);
 if(ty.prem&&!isPrem(meM())){G.ui.toast?.('Ce bâtiment est réservé aux membres Onirique.');return}
 const x=hover.px,y=hover.py;if(!z.canPlace(B.type,x,y,B.rot)){G.ui.toast?.('Emplacement occupé ou hors de ton terrain.');return}
 commit(z,()=>{z.b.push({t:B.type,x,z:y,r:B.rot,v:B.variant,p:B.pal});const set=new Set();const [w,d]=B.rot%2?[ty.d,ty.w]:[ty.w,ty.d];for(let k=0;k<d;k++)for(let j=0;j<w;j++)set.add([x+j,y+k]+'');z.d=z.d.filter(o=>!set.has([Math.floor(o.x/TILE),Math.floor(o.z/TILE)]+''))});
 if(B.moving){B.moving=null;B.tool='select';B.type=null;ghost.visible=false}else B.variant=Math.floor(Math.random()*1e6);ghostKey='';emit()}
function decoAt(t){const z=myZone();if(!t.in)return;const lx=t.wx-z.ox,lz=t.wz-z.oz;if(drag.last&&Math.hypot(lx-drag.last[0],lz-drag.last[1])<(/Tree|Willow/.test(B.deco)?3.2:1.4))return;
 const tile=z.tiles[z.idx(t.x,t.y)];if(tile===T.ROAD||tile===T.WATER||z.occ[z.idx(t.x,t.y)]>=0)return;
 if(!drag.last){B.undo.push(snap(z));B.redo.length=0}drag.last=[lx,lz];const D=DECOS.find(d=>d.id===B.deco);const m=D.v?B.deco+'_'+(1+Math.floor(Math.random()*D.v)):B.deco;
 z.d.push({m,x:lx,z:lz,r:Math.random()*TAU,s:/Tree|Willow/.test(m)?.65+Math.random()*.35:.8+Math.random()*.5});
 // aperçu immédiat sans tout reconstruire
 import('./assets.js').then(a=>{a.setProps('zone:'+z.id,z.props.concat(z.d.slice(-1).map(d=>({m:d.m,x:z.ox+d.x,z:z.oz+d.z,r:d.r,s:d.s}))));z.props=z.props.concat(z.d.slice(-1).map(d=>({m:d.m,x:z.ox+d.x,z:z.oz+d.z,r:d.r,s:d.s})));flushProps()})}

/* ----- Clavier et caméra ----- */
addEventListener('keydown',e=>{if(!B.on||e.target.closest('input,textarea,select'))return;
 if((e.ctrlKey||e.metaKey)&&e.code==='KeyZ'){e.preventDefault();e.shiftKey?redo():undo();return}if((e.ctrlKey||e.metaKey)&&e.code==='KeyY'){e.preventDefault();redo();return}
 if(e.code==='KeyR')rotate();else if(e.code==='Escape'){if(B.moving)cancelMove();setTool('select')}else if(e.code==='Delete'||e.code==='Backspace')delSel();else if(e.code==='KeyV')reroll();
 else{const t=TOOLS.find(t=>'Digit'+t.k===e.code);if(t)setTool(t.id)}});
const fw=new THREE.Vector3(),rt=new THREE.Vector3();
export function update(dt){if(tw){tw.t=Math.min(1,tw.t+dt*1.6);const k=tw.t*tw.t*(3-2*tw.t);controls.target.lerpVectors(tw.a,tw.b,k);camera.position.lerpVectors(tw.pa,tw.pb,k);if(tw.t>=1)tw=null;return}
 if(!B.on)return;const k=G.keys;const mx=(k.d||k.right?1:0)-(k.a||k.q||k.left?1:0),mz=(k.w||k.z||k.up?1:0)-(k.s||k.down?1:0);
 if(mx||mz){camera.getWorldDirection(fw);fw.y=0;fw.normalize();rt.crossVectors(fw,new THREE.Vector3(0,1,0));const sp=camera.position.distanceTo(controls.target)*(k.shift?1.6:.8)*dt;
  const d=fw.multiplyScalar(mz*sp).add(rt.multiplyScalar(mx*sp));controls.target.add(d);camera.position.add(d)}
 const z=myZone();if(z){const m=60,cx=clamp(controls.target.x,z.ox-m,z.ox+z.n*TILE+m),cz=clamp(controls.target.z,z.oz-m,z.oz+z.n*TILE+m);const dx=cx-controls.target.x,dz=cz-controls.target.z;controls.target.x+=dx;controls.target.z+=dz;camera.position.x+=dx;camera.position.z+=dz;controls.target.y=0}}
G.builder={update};

/* ----- Vignettes ----- */
const thumbs=new Map();let thumbScene=null;const queue=[];let busy=false;
export function thumb(id,theme){const key=id+theme;if(thumbs.has(key))return Promise.resolve(thumbs.get(key));return new Promise(res=>{queue.push({id,theme,key,res});pump()})}
function pump(){if(busy||!queue.length)return;busy=true;requestAnimationFrame(()=>{const {id,theme,key,res}=queue.shift();
 if(!thumbScene)thumbScene=studio();const th=TH[theme]||TH.metropole,v=7,pal=autoPalette(th,v),gen=generate(id,v,{w:pal.w,r:pal.r,a:pal.a},th);
 const g=new THREE.Group();g.add(new THREE.Mesh(gen.m.geometry(),buildingMaterial()));for(const p of gen.props){const geo=MODELS[p.m];if(!geo)continue;const m=new THREE.Mesh(geo,modelMat);m.position.set(p.x,p.y||0,p.z);m.rotation.y=p.r||0;m.scale.setScalar(p.s||1);g.add(m)}
 thumbScene.add(g);thumbScene.environment=scene.environment;const ty=typeOf(id),W=ty.w*TILE,D=ty.d*TILE,R=Math.max(W,D,gen.h*.9);
 const cam=new THREE.PerspectiveCamera(30,4/3,.5,2000);cam.position.set(R*1.25,R*.95+gen.h*.25,R*1.55);cam.lookAt(0,gen.h*.32,0);
 aux.setSize(200,150,false);aux.setClearColor(0x000000,0);aux.render(thumbScene,cam);const url=aux.domElement.toDataURL('image/png');
 thumbScene.remove(g);g.traverse(o=>{if(o.geometry&&!Object.values(MODELS).includes(o.geometry))o.geometry.dispose()});thumbs.set(key,url);res(url);busy=false;pump()})}
