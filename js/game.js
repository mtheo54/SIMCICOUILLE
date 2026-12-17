/* game.js — cœur du jeu : démarrage, quartiers des membres, joueur et caméra, collisions,
   habitants et membres (balades, gestes, bulles), Assemblée, train, voiture, jour/nuit, boucle. */
import * as THREE from '../vendor/three.module.min.js';
import {OrbitControls} from '../vendor/addons/controls/OrbitControls.js';
import {glowMats} from './roads.js';
import {renderer,scene,camera,setHour,sky_,updSun,frameSky,autoQ,resize,setQuality,Q} from './render.js';
import {loadAssets,flushProps,windU,setFocus,propCfg} from './assets.js';
import {buildWorld,slotCenter,slotOrigin,waterT,glowMat,groundAt,deckAt,inRiver,colliders,WATER_Y,RAIL,CAP,NS,SLOT,HALF,setHoles,SPUR} from './world.js';
import {Zone,generateTown,wildZone,capitalZone,zones,animate,T} from './city.js';
import {applyProjects,animateProjects,projColliders} from './projects.js';
import {buildAssembly,asmHeight,insideAsm,asmColliders,seats,setCutaway,ASM,drawScreen} from './assembly.js';
import {buildPrison,PRISON,PRISON_ROAD,inPrison} from './landscape.js';
import {buildLinks,onLink} from './links.js';
import {loadMintIndex} from './mint.js';
import {updMap} from './map.js';
import {updJobs} from './jobs.js';
import {updWeather} from './weather.js';
import {interiorAction,updInterior,interiorCam} from './interiors.js';
import {initTraffic,updTraffic,refreshZoneCars,train,initTrain,drive,trainOn,hitTraffic} from './traffic.js';
import {loadVehIndex,VEH,VEHB,garageFor,defaultVeh,spawnVehicle,removeVehicle,stepVehicle,vehCamera,hudShow,openGarage,CAMS,tuneOf,repair} from './vehicles.js';
import {crash,thud,horn,siren,sirenLevel,unlockAudio,loadSoundPack,stepSnd} from './sfx.js';
import {emit,updFx,updTracers} from './fx.js';
import {updGta,carHitPeople,gtaKey,gtaPerson,gtaPlayer,gtaCarHit,heistAction} from './gta.js';
import {Person,VIEW,sitY,defaultLook,sanitizeLook,stripPremium,labelSprite,bubbleSprite,TRAITS,loadAnims} from './people.js';
import {lampU} from './textures.js';
import {TILE} from './buildings.js';
import {S,load,save,DATA as _D,memberById,meM,isPrem,themeOf,zoneSizeOf,roleOf,TH,projectOn} from './data.js';
import * as data from './data.js';
import {$,clamp,lerp,rng,pick,hash,TAU,angDiff,MOBILE,segDist} from './util.js';

export const G=window.__G={mode:'explore',player:null,me:null,npcs:[],citizens:[],zoneAt:null,keys:{},walkTo:null,seat:null,riding:false,ui:{},started:false,time:0};
export const controls=new OrbitControls(camera,renderer.domElement);
G.controls=controls;G.groundY0=(x,z)=>groundY(x,z);G.blocked=(x,z,r)=>blocked(x,z,r);controls.enableDamping=true;controls.dampingFactor=.1;controls.maxPolarAngle=1.48;controls.minDistance=2.5;controls.maxDistance=70;controls.enablePan=false;controls.rotateSpeed=.6;
/* molette : zoom maison, un cran = 12 %, en douceur (la version de three.js divise par zéro si le zoom
   du navigateur est sous 100 %, et certaines souris envoient des crans énormes) */
G.zoomT=null;
addEventListener('wheel',e=>{if(e.target!==renderer.domElement)return;e.stopImmediatePropagation();e.preventDefault();if(!controls.enabled)return;
 // Maj + molette (Maj transforme parfois la molette en défilement horizontal) : taille du pinceau rond
 if((e.shiftKey||e.altKey)&&G.mode==='build'&&G.brushWheel){const v=e.deltaY||e.deltaX;if(v&&G.brushWheel(-Math.sign(v)))return}
 const d=e.deltaY*(e.deltaMode===1?33:e.deltaMode===2?600:1),n=clamp(d/100,-1,1);if(!n)return;
 const cur=G.zoomT??camera.position.distanceTo(controls.target);G.zoomT=clamp(cur*Math.pow(1.12,n),controls.minDistance,controls.maxDistance)},{capture:true,passive:false});
const _zo=new THREE.Vector3();
function applyZoom(dt){if(G.zoomT==null)return;_zo.subVectors(camera.position,controls.target);const d=_zo.length();if(!(d>0)){G.zoomT=null;return}
 const tz=clamp(G.zoomT,controls.minDistance,controls.maxDistance),nd=d+(tz-d)*Math.min(1,dt*12);_zo.setLength(nd);camera.position.copy(controls.target).add(_zo);if(Math.abs(nd-tz)<.02)G.zoomT=null}

/* ===== Démarrage ===== */
const THEME_LOOK={
 digicore:{tops:['sweat','veste','tshirt'],cols:[0x1d1d22,0xe0218a,0x8b5cf6,0x3a3f4a],acc:['casque'],hairC:[0xff6fb5,0x8b5cf6,0x1b1512,0x38d6f2]},
 foret:{tops:['chemise','tshirt','pull','salopette'],cols:[0x2f7d32,0x8ab04a,0x8a5a3b,0xd8c49a],acc:['sac'],hairC:[0x3a2418,0x6a4426,0x8a3a1e]},
 metropole:{tops:['veste','chemise','tshirt','pull'],cols:[0x1d1d22,0x3a3f4a,0xf6f6f2,0x2f4a7a],acc:['lunettes','soleil'],hairC:[0x1b1512,0x3a2418,0x8a8a8a]},
 lofi:{tops:['sweat','tshirt','chemise','pull'],cols:[0xc0502e,0xf2c14e,0x7fb6e0,0xd8c49a],acc:['casquette','casque'],hairC:[0x3a2418,0x8a3a1e,0x1b1512,0xc8783a]},
 givre:{tops:['sweat','veste','pull'],cols:[0x7fb6e0,0xf6f6f2,0x3a6fb0,0x7a8494],acc:['bonnet','echarpe'],hairC:[0xf0e2b0,0xd9b46a,0x3a2418]},
 onirique:{tops:['holo','veste','sweat'],cols:[0x8b5cf6,0xff9ad9,0x7fb6e0,0xf6f6f2],acc:['aureole'],hairC:[0x8b5cf6,0xff6fb5,0xf0e2b0]}};
export function lookOf(m){const base=defaultLook(m.id+'look',THEME_LOOK[themeOf(m)],isPrem(m));let L=sanitizeLook(m.look,base);if(S.looks[m.id])L=sanitizeLook(S.looks[m.id],L);if(!isPrem(m))stripPremium(L);return L}
export const DATA=()=>data.DATA;

export async function boot(progress){
 if(!G.loaded)load();{const pq=new URLSearchParams(location.search).get('proj');if(pq)S.projects=pq==='all'?['train','aeroport','routes','eolien','barrage','universite','festival','hopital','activites','parcnat']:pq.split(',')}
 await Promise.all([loadAssets(p=>progress(.1+p*.5,'Arbres, voitures et trains…')),loadMintIndex(),loadVehIndex(),loadAnims()]);loadSoundPack();
 progress(.62,'Relief, rivières et autoroute…');await tick();
 propCfg.near=Q.P.near;propCfg.far=Q.P.far;
 buildWorld(projectOn('train'));buildAssembly(DATA().server.name);buildPrison();
 progress(.72,'La capitale…');await tick();
 const cap=capitalZone();cap.build();zones.set(cap.id,cap);
 progress(.8,'Les quartiers des membres…');await tick();
 assignSlots();buildMemberZones();
 progress(.9,'Grands projets, circulation, habitants…');await tick();
 updateHoles(true);buildLinks();
 for(const z of zones.values())refreshZoneCars(z);
 initTraffic();initTrain();flushProps();
 setHour(S.opt.hour);setQuality(S.opt.quality||'auto');resize();
 progress(1,'');
}
const tick=()=>new Promise(r=>setTimeout(r,0));
/* le paysage s'efface sous les quartiers ; la nature évite quartiers, routes et chantiers */
function roadRect(r,m=8){return{x0:Math.min(r.a[0],r.b[0],r.c?.[0]??1e9)-m,x1:Math.max(r.a[0],r.b[0],r.c?.[0]??-1e9)+m,z0:Math.min(r.a[1],r.b[1],r.c?.[1]??1e9)-m,z1:Math.max(r.a[1],r.b[1],r.c?.[1]??-1e9)+m}}
export function updateHoles(first){const rects=[...zones.values()].map(z=>z.rect());setHoles(rects);
 window.__zoneRects=rects.concat(PRISON_ROAD.map(r=>roadRect(r)),[roadRect(SPUR),{x0:PRISON.x-50,x1:PRISON.x+50,z0:PRISON.z-45,z1:PRISON.z+45}]);applyProjects(first)}

/* ===== Emplacements ===== */
const ORDER=(()=>{const a=[];for(let i=0;i<NS;i++)for(let j=0;j<NS;j++)if(!(i===CAP[0]&&j===CAP[1]))a.push([i,j]);return a.sort((p,q)=>(Math.max(Math.abs(p[0]-4),Math.abs(p[1]-4))-Math.max(Math.abs(q[0]-4),Math.abs(q[1]-4)))||(Math.hypot(p[0]-4,p[1]-4)-Math.hypot(q[0]-4,q[1]-4))||(p[1]-q[1]))})();
export function slotOwner(i,j){for(const [id,s] of Object.entries(G.slots||{}))if(s[0]===i&&s[1]===j)return id;return null}
function assignSlots(){G.slots={};const used=new Set();
 for(const m of DATA().members){const s=S.slots[m.id];if(Array.isArray(s)&&s.length===2&&!(s[0]===CAP[0]&&s[1]===CAP[1])&&s[0]>=0&&s[0]<NS&&s[1]>=0&&s[1]<NS&&!used.has(s+'')){G.slots[m.id]=s;used.add(s+'')}}
 for(const m of DATA().members){if(G.slots[m.id])continue;const s=ORDER.find(p=>!used.has(p+''));if(!s)continue;G.slots[m.id]=s;used.add(s+'')}}
function buildMemberZones(){for(const m of DATA().members){if(!G.slots[m.id])continue;makeZone(m)}}
export function makeZone(m){const old=zones.get(m.id);if(old){old.group.parent?.remove(old.group)}
 const size=zoneSizeOf(m),theme=themeOf(m),saved=S.cities[m.id];let z;
 if(saved&&saved.size===size){z=Zone.load(m.id,{...saved,slot:G.slots[m.id],theme})}
 else{z=new Zone(m.id,{slot:G.slots[m.id],size,theme,owner:m.id});z.prem=isPrem(m);if(m.id===S.me)wildZone(z);else generateTown(z,m.level,1)}
 z.owner=m.id;z.prem=isPrem(m);z.build();zones.set(m.id,z);return z}
export function moveZone(m,i,j){const old=zones.get(m.id);if(old){S.cities[m.id]=old.serialize();delete S.cities[m.id].h;delete S.cities[m.id].wl}G.slots[m.id]=[i,j];S.slots[m.id]=[i,j];
 const z=makeZone(m);refreshZoneCars(z);updateHoles(false);flushProps();saveZone(z)}
export function saveZone(z){if(!z||z.id.startsWith('__'))return;S.cities[z.id]=z.serialize();save()}

/* ===== Collisions et sol ===== */
export function zoneOf(x,z){for(const zn of zones.values())if(zn.contains(x,z))return zn;return null}
export function blocked(x,z,r=.35){if(G.inside)return G.inside.blocked(x,z,r);
 if(Math.abs(x)>HALF-60||Math.abs(z)>HALF-60)return true;
 const zn=zoneOf(x,z);if(zn){if(zn.blocked(x,z,r))return true;for(const c of zn.circles||[])if(Math.abs(c.x-x)<c.r+r&&Math.abs(c.z-z)<c.r+r&&Math.hypot(c.x-x,c.z-z)<c.r+r)return true;if(zn.waterAt(x,z))return true;}
 for(const c of colliders){if(c.circle){if(Math.hypot(c.x-x,c.z-z)<c.r+r)return true}else if(x>c.x0-r&&x<c.x1+r&&z>c.z0-r&&z<c.z1+r)return true}
 for(const c of projColliders)if(x>c.x0-r&&x<c.x1+r&&z>c.z0-r&&z<c.z1+r)return true;
 if(Math.hypot(x-ASM.x,z-ASM.z)<ASM.R+1)for(const s of asmColliders)if(segDist(x,z,s.ax,s.az,s.bx,s.bz)<r+.25)return true;
 if(!zn){const d=deckAt(x,z);if(d==null&&onLink(x,z)==null&&(inRiver(x,z)||groundAt(x,z)<WATER_Y+.15))return true}
 if(G.solid&&G.solid(x,z,r))return true;
 return false}
export function groundY(x,z){const g=groundY0(x,z),r=G.rampY?.(x,z);return r!=null&&r>g?r:g}
function groundY0(x,z){if(G.inside)return G.inside.floor;const a=asmHeight(x,z);if(a!=null)return a;const zn=zoneOf(x,z);
 if(zn){const t=zn.toTile(x,z),o=zn.inside(t.x,t.z)?zn.occ[zn.idx(t.x,t.z)]:-1;let h=zn.hAt(x,z);const ry=zn.roadY(x-zn.ox,z-zn.oz);if(ry!=null&&ry>h-.6)h=ry;return o>=0&&zn.b[o]?._y!=null?Math.max(h,zn.b[o]._y+.06):h}
 const d=deckAt(x,z),g=groundAt(x,z);if(d!=null&&d>g-1.5)return Math.max(d,g);const l=onLink(x,z);if(l!=null)return Math.max(l,g);return Math.max(g,WATER_Y)}

/* ===== Personnages ===== */
const npcGroup=new THREE.Group();scene.add(npcGroup);
function spawnPerson(look,q=1){const p=new Person(look,{q});npcGroup.add(p.group);return p}
function addLabel(p,m){const role=roleOf(m);const s=labelSprite(m.name,role.color,S.pp[m.id]||m.avatar,isPrem(m));s.position.y=2.02;p.group.add(s);p.label=s;const b=bubbleSprite();b.position.y=2.45;p.group.add(b);p.bubble=b}
export function say(p,txt,d=3.5){if(!p.bubble)return;p.bubble.userData.say(txt);p.sayT=d;p.play(Math.random()<.5?'parle':(p.trait.emotes[0]||'salut'),Math.min(d,2.5))}
function randomWalkable(zn,r){for(let k=0;k<30;k++){const x=zn.ox+r()*zn.n*TILE,z=zn.oz+r()*zn.n*TILE;if(!blocked(x,z,.5))return[x,z]}return null}
function placePerson(p,x,z){p.group.position.set(x,groundY(x,z),z);p.pos={x,z}}
export function spawnCitizen(x,z){const zn=zoneOf(x,z)||[...zones.values()][0];const p=spawnPerson(defaultLook('cit'+Math.random(),null,false),.55);placePerson(p,x,z);p.group.rotation.y=Math.random()*TAU;G.citizens.push({p,home:zn,state:'idle',t:2});return p}
export function spawnPeople(){
 for(const n of G.npcs){npcGroup.remove(n.p.group)}for(const c of G.citizens)npcGroup.remove(c.p.group);G.npcs=[];G.citizens=[];
 const sess=new Set(DATA().voice);const seatPool=seats.filter(s=>!s.president&&s.row<=3);let si=0;
 for(const m of DATA().members){if(m.id===S.me)continue;const p=spawnPerson(lookOf(m),.85);addLabel(p,m);const n={p,m,state:'idle',t:Math.random()*3,home:zones.get(m.id)};
  if(m.prison||G.jail?.has(m.id)){n.where='prison';const r=rng(hash(m.id));placePerson(p,PRISON.x+(r()-.5)*30,PRISON.z+(r()-.5)*14)}
  else if(sess.has(m.id)){n.where='seance';const s=m.gov==='Président'?seats.find(s=>s.president):seatPool[(si++*37+11)%seatPool.length];n.seat=s;p.sit=1;p.group.position.set(s.x,s.y-sitY(p),s.z);p.group.rotation.y=s.rot;p.pos={x:s.x,z:s.z}}
  else if(n.home){n.where='home';const q=randomWalkable(n.home,rng(hash(m.id)))||[n.home.ox+8,n.home.oz+8];placePerson(p,...q)}
  G.npcs.push(n)}
 // habitants anonymes
 const N=Math.round((MOBILE?22:60)*Q.P.people);const zs=[...zones.values()];const r=rng(99);
 for(let i=0;i<N;i++){const zn=zs[i%zs.length];const L=defaultLook('cit'+i,null,false);const p=spawnPerson(L,.55);const q=randomWalkable(zn,r);if(!q){npcGroup.remove(p.group);continue}placePerson(p,...q);G.citizens.push({p,home:zn,state:'idle',t:r()*4})}
 // le bot du serveur, devant l'Assemblée
 const gl={...defaultLook('gris-bot',null,false),skin:0xb8c4cc,hairStyle:'rase',hairC:0x8a96a0,topC:0x3a3f4a,botC:0x3a3f4a,acc:['casque'],trait:'calme',eyes:'grands',eyeC:0x38d6f2,beard:'non',top:'veste',top2C:0x38d6f2};
 const gp=spawnPerson(gl,.85);const bm={id:'__bot',name:DATA().bot.name+' (bot)',role:DATA().roles[0].id,level:99};addLabel(gp,{...bm});placePerson(gp,ASM.x+9,ASM.z+ASM.R+7);gp.group.rotation.y=Math.PI*.1;G.npcs.push({p:gp,m:bm,where:'bot',state:'idle',t:0,bot:true});
}
function wander(n,dt,zn,fast){const p=n.p;
 if(n.state==='idle'){n.t-=dt;p.speed=0;if(n.t<=0){const q=zn?randomWalkable(zn,Math.random):null;if(q){n.tgt=q;n.state='walk';n.stuck=0}else n.t=3}
  else if(Math.random()<dt*.08&&!p.emote)p.play(pick(Math.random,p.trait.emotes),2.2)}
 else if(n.state==='walk'){const dx=n.tgt[0]-p.pos.x,dz=n.tgt[1]-p.pos.z,d=Math.hypot(dx,dz);
  if(d<.6){n.state='idle';n.t=2+Math.random()*6;p.speed=0;return}
  const sp=(fast?3.6:1.5)*p.trait.speed,vx=dx/d*sp*dt,vz=dz/d*sp*dt;
  if(!blocked(p.pos.x+vx,p.pos.z+vz,.3)){p.pos.x+=vx;p.pos.z+=vz}else if(!blocked(p.pos.x+vx,p.pos.z,.3))p.pos.x+=vx;else if(!blocked(p.pos.x,p.pos.z+vz,.3))p.pos.z+=vz;else{if(++n.stuck>20){n.state='idle';n.t=.5}}
  p.speed=sp;p.group.rotation.y+=angDiff(Math.atan2(dx,dz),p.group.rotation.y)*Math.min(1,dt*8);p.group.position.set(p.pos.x,groundY(p.pos.x,p.pos.z),p.pos.z)}}
function updPeople(dt){VIEW.x=camera.position.x;VIEW.y=camera.position.y;VIEW.z=camera.position.z;const pp=G.player?G.player.group.position:camera.position,far=Q.P.people>.7?260:180;
 for(const n of G.npcs){const p=n.p,d=Math.hypot(p.group.position.x-pp.x,p.group.position.z-pp.z);p.group.visible=d<far;if(!p.group.visible)continue;
  if(n.where==='home')wander(n,dt,n.home);else if(n.where==='prison')wanderBox(n,dt);else if(n.where==='seance'){if(Math.random()<dt*.04)p.play(pick(Math.random,['parle','rire','reflechit']),2.5)}
  else if(n.bot&&Math.random()<dt*.05)p.play('salut',2);
  if(p.label)p.label.visible=d<70;if(gtaPerson(n,dt))continue;
  if(p.sayT>0){p.sayT-=dt;if(p.sayT<=0)p.bubble.visible=false}else if(d<22&&Math.random()<dt*.06)say(p,n.bot?pick(Math.random,['Bienvenue à l’Assemblée !','Séance en cours.','Le règlement est affiché.']):pick(Math.random,p.trait.say.concat(p.look.phrase?[p.look.phrase,p.look.phrase]:[])));
  p.update(dt)}
 for(const c of G.citizens){const p=c.p,d=Math.hypot(p.group.position.x-pp.x,p.group.position.z-pp.z);p.group.visible=d<far*.7;if(!p.group.visible)continue;if(gtaPerson(c,dt))continue;wander(c,dt,c.home);p.update(dt)}}
function wanderBox(n,dt){const p=n.p;if(n.state==='idle'){n.t-=dt;p.speed=0;if(n.t<=0){n.tgt=[PRISON.x+(Math.random()-.5)*50,PRISON.z+(Math.random()-.5)*16];n.state='walk';n.stuck=0}}else wander(n,dt,null)}

/* ===== Joueur ===== */
export function spawnPlayer(){const m=meM();if(G.player)npcGroup.remove(G.player.group);
 const p=spawnPerson(lookOf(m),1);p.isMe=true;addLabel(p,m);G.player=p;G.me=m;p.vy=0;
 const zn=zones.get(m.id);let x,z;if(G.jail?.has(m.id)){x=PRISON.x;z=PRISON.z}else if(zn){[x,z]=spawnPoint(zn)}else{x=ASM.x;z=ASM.z+ASM.R+14}
 placePerson(p,x,z);controls.target.set(x,p.group.position.y+1.5,z);camera.position.set(x-8,p.group.position.y+7,z+12);G.zoneAt=undefined}
function spawnPoint(zn){const c=zn.n*TILE/2;let best=null,bd=1e9;
 for(let k=0;k<zn.n*zn.n;k++){const t=zn.tiles[k];if(t!==T.PAVE&&t!==T.PATH)continue;const x=k%zn.n,y=Math.floor(k/zn.n),d=Math.hypot((x+.5)*TILE-c,(y+.5)*TILE-c);if(d<bd){const w=zn.world(x,y);if(!blocked(w.x,w.z,.5)){bd=d;best=[w.x,w.z]}}}
 if(!best)for(const [px,pz,hw] of zn.roadPts){const d=Math.hypot(px-c,pz-c)+hw;if(d<bd){const x=zn.ox+px,z=zn.oz+pz;if(!blocked(x,z,.5)){bd=d;best=[x,z]}}}
 if(!best){const x=zn.ox+c,z=zn.oz+c;if(!blocked(x,z,.5))best=[x,z]}
 return best||randomWalkable(zn,rng(7))||[zn.ox+4,zn.oz+4]}
export function visitPoint(zn){return spawnPoint(zn)}
export function teleport(x,z){if(G.inside)G.leaveInterior?.(true);if(drive.on)exitCar();if(G.riding)leaveTrain();if(G.seat)standUp();const p=G.player;const d=new THREE.Vector3().subVectors(camera.position,controls.target);
 let tx=x,tz=z;for(let k=0;k<40&&blocked(tx,tz,.5);k++){tx=x+(Math.random()-.5)*k*2;tz=z+(Math.random()-.5)*k*2}
 placePerson(p,tx,tz);controls.target.set(tx,p.group.position.y+1.5,tz);camera.position.copy(controls.target).add(d);G.walkTo=null}
export function visitZone(id){const zn=zones.get(id);if(!zn)return;teleport(...spawnPoint(zn))}

const fwd=new THREE.Vector3(),right=new THREE.Vector3();
function updPlayer(dt){const p=G.player;if(!p)return;const k=G.keys;
 if(G.riding){p.group.position.set(train.pos.x,train.pos.y+1.4,train.pos.z);p.pos={x:train.pos.x,z:train.pos.z};p.group.rotation.y=train.yaw;p.speed=0;p.sit=1;p.update(dt);
  const tgt=new THREE.Vector3(train.pos.x,train.pos.y+2.5,train.pos.z),dl=tgt.clone().sub(controls.target);controls.target.add(dl);camera.position.add(dl);return}
 if(drive.on){updDrive(dt);return}
 if(G.seat){p.sit=1;p.speed=0;p.update(dt);return}
 if(gtaPlayer(dt)){const tgt=new THREE.Vector3(p.group.position.x,p.group.position.y+1.5,p.group.position.z),dl=tgt.sub(controls.target);controls.target.add(dl);camera.position.add(dl);return}
 let mx=(k.d||k.right?1:0)-(k.a||k.q||k.left?1:0),mz=(k.w||k.z||k.up?1:0)-(k.s||k.down?1:0);mx+=G.joy?.x||0;mz+=G.joy?.y||0;
 camera.getWorldDirection(fwd);fwd.y=0;fwd.normalize();right.crossVectors(fwd,new THREE.Vector3(0,1,0));
 let vx=fwd.x*mz+right.x*mx,vz=fwd.z*mz+right.z*mx;const L=Math.hypot(vx,vz);
 if(L>.01){vx/=Math.max(1,L);vz/=Math.max(1,L);G.walkTo=null}
 else if(G.walkTo){const dx=G.walkTo[0]-p.pos.x,dz=G.walkTo[1]-p.pos.z,d=Math.hypot(dx,dz);if(d<.4)G.walkTo=null;else{vx=dx/d;vz=dz/d}}
 const run=k.shift||(G.joy&&Math.hypot(G.joy.x,G.joy.y)>.85),sp=(G.aim?2:run?5.8:1.9)*(.9+p.trait.speed*.1),m=Math.hypot(vx,vz);
 if(m>.01){const nx=p.pos.x+vx*sp*dt,nz=p.pos.z+vz*sp*dt;let moved=false;
  if(!blocked(nx,nz)){p.pos.x=nx;p.pos.z=nz;moved=true}else if(!blocked(nx,p.pos.z)){p.pos.x=nx;moved=true}else if(!blocked(p.pos.x,nz)){p.pos.z=nz;moved=true}
  if(!moved&&G.walkTo)G.walkTo=null;
  p.group.rotation.y+=angDiff(Math.atan2(vx,vz),p.group.rotation.y)*Math.min(1,dt*12);p.speed=moved?sp*m:0}else p.speed=0;
 const gy=groundY(p.pos.x,p.pos.z);
 if(k.space&&p.onGround){p.vy=5.2;p.onGround=false;p.play('saut',.6)}
 p.vy-=16*dt;let y=p.group.position.y+p.vy*dt;if(y<=gy){y=lerp(p.group.position.y,gy,Math.min(1,dt*18));if(Math.abs(y-gy)<.05)y=gy;p.vy=0;p.onGround=true}
 p.group.position.set(p.pos.x,y,p.pos.z);p.update(dt,{air:!p.onGround&&y>gy+.25});
 if(p.label)p.label.visible=!G.inside&&!G.aim&&camera.position.distanceTo(p.group.position)>7;
 if(p.onGround&&p.speed>.4){G.stepD=(G.stepD||0)+p.speed*dt;const L=p.speed>4?1.5:.72;if(G.stepD>L){G.stepD=0;stepSnd(p.speed>4?1.5:.8)}}
 // la caméra suit (ou les yeux du personnage en vue à la première personne)
 if(G.fp)fpCamera(dt);else{const tgt=new THREE.Vector3(p.pos.x,y+1.5,p.pos.z),delta=tgt.clone().sub(controls.target);controls.target.add(delta);camera.position.add(delta)}
 // vue en coupe dans l'Assemblée
 const inA=insideAsm(p.pos.x,p.pos.z);if(inA!==G.inAsm){G.inAsm=inA;setCutaway(inA);G.ui.banner?.(inA?'Assemblée générale':'Grande Place',inA?'Hémicycle · approche-toi d’un siège pour t’asseoir':'Capitale');}
 // changement de quartier
 if(!G.inside){const zn=zoneOf(p.pos.x,p.pos.z),zid=zn?zn.id:null;if(zid!==G.zoneAt){G.zoneAt=zid;G.ui.onZone?.(zn)}}
}

/* ===== Interactions (touche E) ===== */
export function contextAction(){const p=G.player;if(!p)return null;
 if(drive.on)return{label:'Sortir de la voiture',go:exitCar};
 if(G.riding)return train.state==='stop'?{label:'Descendre à '+(train.atStation?.n||'la gare'),go:leaveTrain}:{label:'Le train roule…',go:null};
 if(G.seat)return{label:'Se lever',go:standUp};
 {const ia=interiorAction();if(ia)return ia;if(G.inside)return null}
 if(trainOn()&&train.state==='stop'&&train.atStation&&Math.hypot(p.pos.x-train.atStation.x,p.pos.z-train.atStation.z)<48)return{label:'Monter dans le train',go:boardTrain};
 const rad=radioSpot();if(rad&&Math.hypot(p.pos.x-rad.x,p.pos.z-rad.z)<20)return{label:'Écouter la Radio',go:()=>G.ui.openPanel?.('musique')};
 if(G.inAsm){const s=seats.filter(s=>!G.npcs.some(n=>n.seat===s)).sort((a,b)=>Math.hypot(a.x-p.pos.x,a.z-p.pos.z)-Math.hypot(b.x-p.pos.x,b.z-p.pos.z))[0];if(s&&Math.hypot(s.x-p.pos.x,s.z-p.pos.z)<2.2)return{label:'S’asseoir',go:()=>sitOn(s)}}
 const hz=heistAction();if(hz)return hz;
 if(!G.inAsm&&p.onGround)return{label:'Prendre ma voiture',go:enterCar};
 return null}
function radioSpot(){const cap=zones.get('__capital');const b=cap?.b.find(b=>b.t==='radio');if(!b)return null;const [w,d]=cap.dims(b);return{x:cap.ox+(b.x+w/2)*TILE,z:cap.oz+(b.z+d/2)*TILE}}
export function sitOn(s){const p=G.player;G.seat=s;p.pos={x:s.x,z:s.z};p.group.position.set(s.x,s.y-sitY(p),s.z);p.group.rotation.y=s.rot;p.sit=1}
function standUp(){const p=G.player,s=G.seat;G.seat=null;p.sit=0;if(s){const nx=s.x+Math.sin(s.rot)*.9,nz=s.z+Math.cos(s.rot)*.9;p.pos={x:nx,z:nz};p.group.position.set(nx,groundY(nx,nz),nz)}}
function boardTrain(){G.riding=true;train.riders.add('me');G.player.sit=1;G.ui.toast?.('Tu es à bord. Prochain arrêt : '+(next()?.n||''))}
const next=()=>RAIL.stations[train.next];
function leaveTrain(){if(train.state!=='stop')return;G.riding=false;train.riders.delete('me');const s=train.atStation||RAIL.stations[0],P=RAIL.P[s.i];G.player.sit=0;teleport(s.x-P.tz*17,s.z+P.tx*17)}
/* ----- Conduite (physique réaliste : voir vehicles.js) ----- */
export function myVehicle(){const role=G.me?.role||'new',ok=garageFor(role);return ok.some(v=>v.slug===S.car)?S.car:defaultVeh(role)}
export function chooseVehicle(tab){const cur=()=>drive.on?drive.st:G.parked;
 openGarage(G.me?.role||'new',myVehicle(),s=>{S.car=s;save();if(drive.on){exitCar();removeParked()}enterCar();G.ui.toast?.(VEHB.get(s)?.n+' : bonne route !')},
  {tab,cash:()=>S.cash??0,spend:c=>{if((S.cash??0)<c){G.ui.toast?.('Pas assez d’argent');return false}S.cash-=c;save();G.ui.cash?.();return true},tune:slug=>tuneOf(S,slug),onTune:()=>save(),
   damage:()=>Math.round(cur()?.dmg||0),repair:()=>{repair(cur());G.ui.toast?.('Voiture réparée')}})}
function removeParked(){if(G.parked){removeVehicle(G.parked);G.parked=null}}
/* normale d'un obstacle au point (x,z) : direction moyenne vers l'espace libre */
const DIRS=[...Array(16)].map((_,i)=>[Math.sin(i/16*TAU),Math.cos(i/16*TAU)]);
export function wallNormal(x,z){let nx=0,nz=0;for(const r of [.45,1.1])for(const [a,b] of DIRS)if(!blocked(x+a*r,z+b*r,.05)){nx+=a;nz+=b}const q=Math.hypot(nx,nz);return q<1e-6?[0,0]:[nx/q,nz/q]}
function onRoad(x,z){if(G.inside)return true;if(asmHeight(x,z)!=null)return true;const zn=zoneOf(x,z);if(zn)return zn.roadY(x-zn.ox,z-zn.oz)!=null;return deckAt(x,z)!=null||onLink(x,z)!=null}
export const vEnv={groundY,road:onRoad,blocked:(x,z,r)=>blocked(x,z,r,true),normal:wallNormal,hitCar:(x,z,st)=>hitTraffic(x,z,st.info.w*.5,st.info.l*.5,st.yaw,st),
 onHit:(v,st,lx,lz,gx,gz,car)=>{crash(v);const c=Math.cos(st.yaw),s=Math.sin(st.yaw),px=st.x+s*lz+c*lx,pz=st.z+c*lz-s*lx;for(let i=0;i<Math.min(24,v*2);i++)emit('spark',px,st.y+.5+Math.random()*.4,pz,gx*3+(Math.random()-.5)*5,1+Math.random()*3,gz*3+(Math.random()-.5)*5);
  emit('dust',px,st.y+.4,pz,gx,1,gz,1.5);gtaCarHit(v,st,car);if(v>14)G.ui.toast?.('Choc à '+Math.round(v*3.6)+' km/h !')},
 onLand:(v,st)=>{thud();for(let i=0;i<6;i++)emit('dust',st.x+(Math.random()-.5)*st.info.w,st.y+.2,st.z+(Math.random()-.5)*st.info.l,(Math.random()-.5)*2,.5,(Math.random()-.5)*2,1.6)}};
function enterCar(){const p=G.player;if(!VEH.length)return;if(G.inside){G.ui.toast?.('Sors du bâtiment d’abord');return}let st=G.parked;
 if(!st||Math.hypot(st.x-p.pos.x,st.z-p.pos.z)>9||st.slug!==myVehicle()){removeParked();const slug=myVehicle(),I=VEHB.get(slug),yaw=p.group.rotation.y;
  // la voiture apparaît à côté du joueur, dans l'axe où il regarde, à un endroit libre
  let x=p.pos.x,z=p.pos.z;for(const d of [I.w+1,-(I.w+1),I.w+3,-(I.w+3),0]){const tx=p.pos.x+Math.cos(yaw)*d,tz=p.pos.z-Math.sin(yaw)*d;if(!blocked(tx,tz,I.w*.6)&&!blocked(tx+Math.sin(yaw)*I.l*.4,tz+Math.cos(yaw)*I.l*.4,.3)){x=tx;z=tz;break}}
  st=spawnVehicle(slug,x,groundY(x,z),z,yaw,tuneOf(S,slug),lookOf(G.me||meM()))}
 G.parked=null;drive.on=true;drive.st=st;st.off=false;drive.obj=st.g;st.cam.yaw=st.yaw;st.cam.pos=null;st.cam.mode=G.fp?'driver':(st.cam.mode==='driver'||st.cam.mode==='hood'?'chase':st.cam.mode);p.group.visible=false;controls.enabled=false;G.camLock=true;
 G.ui.toast?.(st.info.n+' · Z/W accélérer · S freiner / reculer · Espace frein à main · N nitro · K klaxon · C caméra · V vue conducteur · G garage · E sortir')}
export function exitCar(){if(!drive.on)return;const p=G.player,st=drive.st;drive.on=false;hudShow(null);st.snd?.stop();horn(false);siren(false);st.siren=false;st.dash.visible=false;st.shell.visible=true;for(const w of st.wheels)w.steer.visible=true;
 // on descend côté conducteur ; la voiture reste garée
 const side=st.info.w*.5+.7,x=st.x+Math.cos(st.yaw)*side,z=st.z-Math.sin(st.yaw)*side;st.vx=st.vz=st.yr=0;st.thr=st.brk=0;st.off=true;G.parked=st;p.group.visible=!G.fp;
 let tx=x,tz=z;if(blocked(tx,tz))[tx,tz]=[st.x-Math.cos(st.yaw)*side,st.z+Math.sin(st.yaw)*side];if(blocked(tx,tz))[tx,tz]=[st.x-Math.sin(st.yaw)*(st.info.l*.5+1),st.z-Math.cos(st.yaw)*(st.info.l*.5+1)];
 placePerson(p,tx,tz);p.onGround=true;p.vy=0;p.group.rotation.set(0,st.yaw,0);controls.enabled=true;G.camLock=G.fp;
 if(!G.fp){controls.target.set(tx,p.group.position.y+1.6,tz);camera.position.set(tx-Math.sin(st.yaw)*7,p.group.position.y+3.5,tz-Math.cos(st.yaw)*7);camera.fov=50;camera.updateProjectionMatrix()}}
function updDrive(dt){const k=G.keys,st=drive.st;const ax=G.joy?.y||0;
 const inp={thr:clamp((k.w||k.z||k.up?1:0)+Math.max(0,ax),0,1),brk:clamp((k.s||k.down?1:0)+Math.max(0,-ax),0,1),st:clamp((k.a||k.q||k.left?1:0)-(k.d||k.right?1:0)-(G.joy?.x||0),-1,1),hb:!!k.space,nos:!!k.n};
 st.cam.drag=G.dragging;stepVehicle(st,inp,dt,vEnv);vehCamera(st,camera,dt,controls);hudShow(st);carHitPeople(st,dt);if(st.siren)sirenLevel(Math.min(1,Math.hypot(st.vx,st.vz)/20));
 G.player.pos={x:st.x,z:st.z};driverPose(st,dt);
 const zn=zoneOf(st.x,st.z),zid=zn?zn.id:null;if(zid!==G.zoneAt){G.zoneAt=zid;G.ui.onZone?.(zn)}}

/* ----- Conducteur visible au volant (animation « Driving_Loop »), sauf en vue conducteur ----- */
const _sw=new THREE.Vector3(),_hq=new THREE.Quaternion(),_hd=new THREE.Vector3(),_er=new THREE.Vector3();
function driverPose(st,dt){const p=G.player,c=st.cam.mode,show=c!=='driver'&&c!=='hood';p.group.visible=show;if(p.label)p.label.visible=false;if(!show){p.group.position.set(st.x,st.y,st.z);return}
 st.body.updateMatrixWorld(true);_sw.copy(st.seat);st.body.localToWorld(_sw);st.body.getWorldQuaternion(_hq);if(!p._dc)p._dc=new THREE.Vector3(0,-1.15,-.15);
 p.group.quaternion.copy(_hq);p.group.position.copy(p._dc).applyQuaternion(_hq).add(_sw);p.speed=0;p.sit=0;p.update(dt,{drive:true});p.group.updateMatrixWorld(true);p.bones[3].getWorldPosition(_hd);
 _er.copy(_sw).sub(_hd);_er.y-=.1;_er.applyQuaternion(_hq.invert());p._dc.addScaledVector(_er,.5)}
/* ----- Vue à la première personne (à pied : yeux du personnage ; en voiture : place du conducteur) ----- */
G.fp=false;G.fpYaw=0;G.fpPitch=0;
export function toggleFP(){if(drive.on){const c=drive.st.cam;const i=c.mode==='driver';c.mode=i?'chase':'driver';c.pos=null;G.fp=!i;if(i){camera.fov=55;camera.updateProjectionMatrix()}return}
 G.fp=!G.fp;const p=G.player;if(!p)return;if(G.fp){G.fpYaw=p.group.rotation.y;G.fpPitch=0;controls.enabled=false;G.camLock=true;p.group.visible=false;camera.fov=70;camera.updateProjectionMatrix();G.ui.toast?.('Vue à la première personne · glisse pour regarder · V pour revenir')}
 else{controls.enabled=true;G.camLock=false;p.group.visible=true;camera.fov=50;camera.updateProjectionMatrix();const y=p.group.position.y;controls.target.set(p.pos.x,y+1.6,p.pos.z);camera.position.set(p.pos.x-Math.sin(G.fpYaw)*6,y+3,p.pos.z-Math.cos(G.fpYaw)*6)}}
const _fpd=new THREE.Vector3();
function fpCamera(dt){const p=G.player;if(!p)return;const eye=p.eyeY?.()??1.62;const bob=p.speed>.3&&p.onGround?Math.sin(G.time*p.speed*2.4)*.035*Math.min(1,p.speed/3):0;
 camera.position.set(p.pos.x,p.group.position.y+eye+bob,p.pos.z);_fpd.set(Math.sin(G.fpYaw)*Math.cos(G.fpPitch),Math.sin(G.fpPitch),Math.cos(G.fpYaw)*Math.cos(G.fpPitch));
 camera.up.set(0,1,0);camera.lookAt(_fpd.add(camera.position));controls.target.copy(camera.position).add(_fpd.sub(camera.position).setLength(.1))}
// regarder autour : glisser (souris / doigt) ou souris verrouillée (clic droit), en vue conducteur comme à pied
let lastPt=null;
addEventListener('pointermove',e=>{if(!G.camLock||G.mode!=='explore')return;const locked=document.pointerLockElement===renderer.domElement;
 let dx,dy;if(locked){dx=e.movementX;dy=e.movementY}else{if(!G.dragging||!lastPt){lastPt={x:e.clientX,y:e.clientY};return}dx=e.clientX-lastPt.x;dy=e.clientY-lastPt.y;lastPt={x:e.clientX,y:e.clientY}}
 const k=.0042;if(drive.on){const c=drive.st.cam;c.look=clamp(c.look-dx*k,-2.6,2.6);c.pitch=clamp((c.pitch||0)-dy*k,-.6,.5)}else if(G.fp){G.fpYaw-=dx*k;G.fpPitch=clamp(G.fpPitch-dy*k,-1.35,1.35)}});
addEventListener('pointerup',()=>{lastPt=null});addEventListener('pointerdown',e=>{lastPt={x:e.clientX,y:e.clientY}});
renderer.domElement.addEventListener('contextmenu',e=>{if(G.camLock&&G.mode==='explore'&&!G.aim){e.preventDefault();if(document.pointerLockElement)document.exitPointerLock();else renderer.domElement.requestPointerLock?.()}});

/* ===== Jour / nuit ===== */
function updTime(dt){if(S.opt.cycle){S.opt.hour=(S.opt.hour+dt/45)%24}setHour(S.opt.hour);const l=sky_.lamp;lampU.value=l;glowMat.color.setScalar(lerp(.55,1.6,l));for(const m of glowMats)m.emissiveIntensity=lerp(.35,2.2,l)}

/* ===== Boucle ===== */
let last=performance.now();
export function loop(){if(G.shotFrames!=null&&--G.shotFrames<0){window.__ready=true;return}requestAnimationFrame(loop);const now=performance.now(),dt=Math.min(.05,(now-last)/1000);last=now;G.time+=dt;
 windU.value=G.time;waterT.value=G.time;
 if(G.started&&G.mode!=='explore'&&G.fp&&!drive.on)toggleFP();
 if(G.started){updTime(dt);if(G.mode==='explore')updPlayer(dt);else G.builder?.update(dt);updPeople(dt)}
 animate(dt);animateProjects(dt);updTraffic(dt,camera.position,drive.on?drive.st:null);if(G.started){updGta(dt);updInterior(dt);updMap(dt);updJobs(dt);updWeather(dt)}updFx(dt);updTracers(dt);
 if(G.camFix){controls.maxDistance=9000;controls.minDistance=0;camera.position.set(...G.camFix.p);if(G.camFix.t.length===3)controls.target.set(...G.camFix.t)}if(!G.camLock){applyZoom(dt);controls.update()}camGuard();if(G.inside)interiorCam();setFocus(controls.target.x,controls.target.z);flushProps();updSun(controls.target);frameSky(G.time,camera.position);G.ui.frame?.(dt);
 renderer.render(scene,camera);autoQ(dt)}

/* caméra : plan proche adapté à la distance (évite le scintillement en zoomant / dézoomant),
   jamais sous le relief ; quartiers lointains masqués */
let cullT=0;
function camGuard(){const p=camera.position,dist=p.distanceTo(controls.target);
 const near=clamp(dist*.012,.15,3);if(Math.abs(near-camera.near)>camera.near*.15){camera.near=near;camera.updateProjectionMatrix()}
 if(!G.camFix&&!G.inside&&!(G.mode==='explore'&&insideAsm?.(p.x,p.z))){const zn=zoneOf(p.x,p.z),g=zn?zn.hAt(p.x,p.z):Math.max(groundAt(p.x,p.z),WATER_Y),min=g+(G.mode==='build'?3:.9);if(p.y<min)p.y=min}
 if(--cullT<0){cullT=15;const fr=Q.P.far*.95+320;for(const zn of zones.values()){const cx=zn.ox+zn.n*TILE/2,cz=zn.oz+zn.n*TILE/2;const d=Math.hypot(cx-p.x,cz-p.z);zn.group.visible=d<fr;if(zn.groundLow){const lo=d>760&&G.mode!=='build';zn.groundLow.visible=lo;zn.groundMesh.visible=!lo}
  // HLOD : distance au bord du quartier (pas à son centre)
  const L=zn.n*TILE,ex=Math.max(zn.ox-p.x,0,p.x-zn.ox-L),ez=Math.max(zn.oz-p.z,0,p.z-zn.oz-L),de=Math.hypot(ex,ez),D=LODD[Q.tier]||LODD.equilibre,k=G.mode==='build'?1.6:1;zn.setLod?.(de>D[1]*k?2:de>D[0]*k?1:0);zn.updChunks?.(p.x,p.z,D[2]*k)}}}
const LODD={haute:[650,1500,900],equilibre:[480,1100,650],eco:[340,800,440],mini:[220,520,300]};

/* ===== Prison ===== */
G.jail=new Map();
export function sendToPrison(id,secs=60){G.jail.set(id,Date.now()+secs*1000);const n=G.npcs.find(n=>n.m.id===id);if(n){n.where='prison';n.p.sit=0;n.seat=null;placePerson(n.p,PRISON.x,PRISON.z)}if(id===S.me)teleport(PRISON.x,PRISON.z)}
export function releaseCheck(){for(const [id,t] of G.jail)if(Date.now()>t){G.jail.delete(id);const n=G.npcs.find(n=>n.m.id===id);if(n&&n.home){n.where='home';const q=randomWalkable(n.home,Math.random);if(q)placePerson(n.p,...q)}if(id===S.me){G.ui.toast?.('Tu es libéré·e !');visitZone(S.me)}}}
setInterval(()=>{if(G.started)releaseCheck()},1000);

/* ===== Entrées ===== */
const KEYMAP={KeyN:'n',KeyW:'w',KeyZ:'z',KeyS:'s',KeyA:'a',KeyQ:'q',KeyD:'d',ArrowUp:'up',ArrowDown:'down',ArrowLeft:'left',ArrowRight:'right',ShiftLeft:'shift',ShiftRight:'shift',Space:'space'};
addEventListener('keydown',e=>{if(e.target.closest('input,textarea,select'))return;const k=KEYMAP[e.code];if(k){G.keys[k]=true;if(k==='space'||k.startsWith('up')||k==='down')e.preventDefault()}
 if(e.code==='KeyE'&&G.mode==='explore'){const a=contextAction();a?.go?.()}
 if(G.mode!=='explore'||!G.started)return;
 if(e.code==='KeyV')toggleFP();
 if(e.code==='KeyG')chooseVehicle();
 if(drive.on){const st=drive.st;if(e.code==='KeyC'){const c=st.cam;c.mode=CAMS[(CAMS.indexOf(c.mode)+1)%CAMS.length];c.pos=null;G.fp=c.mode==='driver';if(c.mode!=='driver'&&c.mode!=='hood'){camera.fov=55;camera.updateProjectionMatrix()}}
  if(e.code==='KeyL')st.lightsOn=!st.lightsOn;if(e.code==='KeyH'&&st.beacon){st.siren=!st.siren;siren(st.siren)}if(e.code==='KeyK')horn(true)}
 else gtaKey(e)});
addEventListener('keyup',e=>{if(e.code==='KeyK')horn(false)});
addEventListener('keyup',e=>{const k=KEYMAP[e.code];if(k)G.keys[k]=false});
addEventListener('blur',()=>{G.keys={}});
