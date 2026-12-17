/* gta.js — mode « bac à sable criminel » :
   - argent, santé, armes (poings, couteau, batte, pistolet) tenues en main avec gestes d'attaque ;
   - personnages qui tombent (ragdoll), s'enfuient, se relèvent ; écrasement par les voitures (projetés en l'air) ;
   - niveau de recherche (1 à 5 étoiles) : policiers à pied puis voitures de police qui prennent en chasse ;
   - braquages : banques et commerces (touche E avec une arme), butin à mettre à l'abri en semant la police ;
   - menu d'objets à la Garry's Mod (touche P) : cônes, barils, caisses, ballons, tremplins, glissières, habitants. */
import * as THREE from '../vendor/three.module.min.js';
import {scene,camera} from './render.js';
import {G,blocked,groundY,zoneOf,sendToPrison,wallNormal,chooseVehicle,teleport,visitZone,exitCar,spawnCitizen} from './game.js';
import {drive,extraCars} from './traffic.js';
import {S,save} from './data.js';
import {zones} from './city.js';
import {MINT} from './mint.js';
import {TYPES,TILE} from './buildings.js';
import {Person,defaultLook} from './people.js';
import {spawnVehicle,stepVehicle,removeVehicle,damage,VEHB} from './vehicles.js';
import {emit,tracer} from './fx.js';
import {horn,gunshot,swing,hitFlesh,cashSound,pickup,alarm,beep,siren,sirenLevel,crash,thud,unlockAudio,gunClick,reloadSnd,hitMark,ricochet,bodyFall} from './sfx.js';
import {clamp,lerp,angDiff,MOBILE} from './util.js';

const fmt=n=>Math.round(n).toLocaleString('fr-FR')+' €';
const toast=t=>G.ui.toast?.(t);
const rnd=(a,b)=>a+Math.random()*(b-a);

/* ======================= Armes ======================= */
export const WEAPONS=[
 {id:'fists',n:'Poings',ic:'👊',range:1.35,dmg:22,cone:.9,anim:'punch',d:.38,cd:.45,knock:0},
 {id:'knife',n:'Couteau',ic:'🔪',range:1.55,dmg:55,cone:.8,anim:'stab',d:.32,cd:.4,knock:0},
 {id:'bat',n:'Batte',ic:'🏏',range:2.1,dmg:45,cone:1.3,anim:'swing',d:.55,cd:.7,knock:7},
 {id:'pistol',n:'Pistolet',ic:'🔫',range:80,dmg:34,anim:'shoot',d:.18,cd:.24,gun:true,mag:12,rl:1.3,spread:.006,kick:.025,snd:1},
 {id:'smg',n:'Mitraillette',ic:'🔫',range:60,dmg:17,anim:'shoot',d:.1,cd:.085,gun:true,auto:true,mag:30,rl:1.8,spread:.022,kick:.012,snd:.8},
 {id:'shotgun',n:'Fusil à pompe',ic:'💥',range:28,dmg:16,anim:'shoot',d:.3,cd:.9,gun:true,mag:6,rl:2.3,spread:.075,pellets:8,kick:.08,snd:1.6,knock:5}];
const M=(c,r=.5,m=0)=>new THREE.MeshStandardMaterial({color:c,roughness:r,metalness:m});
export function weaponMesh(id){const g=new THREE.Group(),add=(geo,mat,x,y,z)=>{const o=new THREE.Mesh(geo,mat);o.position.set(x,y,z);g.add(o);return o};
 // modèle construit le long de +z (avant), dessus vers +y ; rotation pour suivre l'avant-bras
 const gun=M(0x22252a,.35,.8),grip=M(0x15171a,.7),wood=M(0x6b4226,.6);
 if(id==='knife'){add(new THREE.BoxGeometry(.028,.03,.11),M(0x1a1a1a,.6),0,0,0);const b=add(new THREE.BoxGeometry(.006,.035,.17),M(0xd0d4d8,.2,1),0,.004,.14);b.scale.y=.9;add(new THREE.BoxGeometry(.05,.012,.012),M(0x888888,.3,1),0,0,.058)}
 else if(id==='bat'){const c=add(new THREE.CylinderGeometry(.034,.02,.82,12),M(0x9a6a3a,.55),0,0,.34);c.rotation.x=Math.PI/2;add(new THREE.SphereGeometry(.034,10,8),M(0x9a6a3a,.55),0,0,.75);const gr=add(new THREE.CylinderGeometry(.022,.022,.16,10),M(0x111111,.9),0,0,-.02);gr.rotation.x=Math.PI/2}
 else if(id==='pistol'){add(new THREE.BoxGeometry(.034,.045,.19),gun,0,.035,.06);const h=add(new THREE.BoxGeometry(.03,.11,.05),grip,0,-.02,-.01);h.rotation.x=-.25;add(new THREE.BoxGeometry(.012,.012,.03),M(0x111111),0,.06,.14)}
 else if(id==='smg'){add(new THREE.BoxGeometry(.045,.07,.3),gun,0,.035,.08);const h=add(new THREE.BoxGeometry(.035,.11,.045),grip,0,-.03,-.01);h.rotation.x=-.2;add(new THREE.BoxGeometry(.03,.16,.04),grip,0,-.06,.1);
  const b=add(new THREE.CylinderGeometry(.012,.012,.12,8),M(0x111111,.4,.8),0,.05,.28);b.rotation.x=Math.PI/2;add(new THREE.BoxGeometry(.03,.04,.16),grip,0,.02,-.14)}
 else if(id==='shotgun'){const b=add(new THREE.CylinderGeometry(.016,.016,.62,10),gun,0,.05,.3);b.rotation.x=Math.PI/2;const t=add(new THREE.CylinderGeometry(.014,.014,.5,10),gun,0,.02,.26);t.rotation.x=Math.PI/2;
  add(new THREE.BoxGeometry(.05,.06,.18),gun,0,.03,0);add(new THREE.BoxGeometry(.045,.05,.14),wood,0,.02,.24);const s=add(new THREE.BoxGeometry(.04,.09,.3),wood,0,-.02,-.2);s.rotation.x=.18;const h=add(new THREE.BoxGeometry(.032,.09,.04),wood,0,-.04,-.04);h.rotation.x=-.3}
 g.rotation.x=Math.PI/2;return g}
const ammo={};const magOf=i=>{const w=WEAPONS[i];if(!w.gun)return 0;if(ammo[w.id]==null)ammo[w.id]=w.mag;return ammo[w.id]};
function setWeapon(i){if(i<0||i>=WEAPONS.length)return;st.wT=performance.now();if(G.weapon!==i)pickup(.3);G.weapon=i;st.reload=0;const w=WEAPONS[i],p=G.player;if(p)p.hold(w.id==='fists'?null:w.id,w.id==='fists'?null:weaponMesh(w.id));
 if(!w.gun&&G.aim)setAim(false);hud();bar();if(!st.helped&&w.id!=='fists'){st.helped=true;toast(MOBILE?'Touche 👊 ou l’écran pour attaquer':(w.gun?'Clic gauche : tirer · maintiens le clic droit pour viser · R : recharger':'Clic gauche (ou F) : frapper'))}}
function reload(){const w=WEAPONS[G.weapon];if(!w.gun||st.reload>0||magOf(G.weapon)>=w.mag)return;st.reload=w.rl;st.rlW=G.weapon;G.player?.attack('reload',w.rl);reloadSnd(w.rl);bar()}
/* ======================= État ======================= */
const st={bloom:0,reload:0,hitT:0,killT:0,stars:0,heat:0,seenT:0,cool:0,hp:100,bag:0,heist:null,police:[],pcars:[],flash:0,cd:0,busted:0,hd:null};
function people(){const L=[];if(G.inside){for(const n of G.indoor||[])if(!n.gone)L.push(n);for(const o of st.police)L.push(o);return L}for(const n of G.npcs)if(!n.bot&&n.p.group.visible)L.push(n);for(const c of G.citizens)if(c.p.group.visible)L.push(c);for(const o of st.police)L.push(o);return L}
export function addLoot(n){st.bag+=n;hud()}
export function spawnGuard(p){st.police.push({p,cop:true,shootT:rnd(.6,1.5),guard:true});if(st.stars<3)crime(3,'vigiles alertés')}
export function gtaReady(){if(S.cash==null){S.cash=5000;save()}}

/* ======================= Crimes et recherche ======================= */
export function crime(n,why){const was=st.stars;st.stars=clamp(Math.max(st.stars,n),0,5);st.seenT=0;if(st.stars>was){beep();hud();if(why)toast('★ Recherché·e : '+why)}}
export function scare(x,z,R=26){for(const n of people()){if(n.cop)continue;const p=n.p,d=Math.hypot(p.pos.x-x,p.pos.z-z);if(d<R&&!p.rag){n.flee=rnd(6,10);n.fx=x;n.fz=z;if(Math.random()<.5)p.play('peur',.7)}}}

/* ======================= Ragdoll ======================= */
const rags=new Set();
export function knock(p,vx,vy,vz,ko=3.5){if(!p)return;p.knock(vx,vy,vz);p.koT=ko;p.y0=p.group.position.y;rags.add(p)}
function updRags(dt){for(const p of rags){const r=p.rag;if(!r){rags.delete(p);continue}r.t+=dt;const g=p.group.position;
 if(r.state==='air'){r.vy-=9.81*dt;let nx=g.x+r.vx*dt,nz=g.z+r.vz*dt;
  if(blocked(nx,nz,.2)){const [ax,az]=wallNormal(nx,nz),vn=r.vx*ax+r.vz*az;if(vn<0){r.vx-=1.5*vn*ax;r.vz-=1.5*vn*az}r.vx*=.5;r.vz*=.5;nx=g.x;nz=g.z;if(Math.abs(vn)>4)thud()}
  g.x=nx;g.z=nz;g.y+=r.vy*dt;const gy=groundY(g.x,g.z);
  if(g.y<=gy&&r.vy<0){g.y=gy;if(r.vy<-4){r.vy*=-.28;r.vx*=.55;r.vz*=.55;thud();emit('dust',g.x,gy+.2,g.z,0,.6,0,1.2)}else{r.state='down';r.t=0;r.vy=0}}}
 else{const f=Math.exp(-dt*5);r.vx*=f;r.vz*=f;const nx=g.x+r.vx*dt,nz=g.z+r.vz*dt;if(!blocked(nx,nz,.2)){g.x=nx;g.z=nz}g.y=groundY(g.x,g.z);
  if(r.t>(p.koT||3.5)&&!(p===G.player&&st.hp<=0)){p.rise();if(p.hp!=null&&p.hp<=0)p.hp=100;rags.delete(p)}}
 p.pos={x:g.x,z:g.z};p.update(dt)}}

/* ======================= Personnes : fuite et ragdoll (appelé par la boucle des habitants) ======================= */
export function gtaPerson(n,dt){const p=n.p;if(p.rag||p.getUp>0){if(!rags.has(p))p.update(dt);return true}
 if(n.flee>0){n.flee-=dt;const dx=p.pos.x-n.fx,dz=p.pos.z-n.fz,d=Math.hypot(dx,dz)||1,sp=5.2,vx=dx/d*sp*dt,vz=dz/d*sp*dt;
  if(!blocked(p.pos.x+vx,p.pos.z+vz,.3)){p.pos.x+=vx;p.pos.z+=vz}else if(!blocked(p.pos.x+vx,p.pos.z,.3))p.pos.x+=vx;else if(!blocked(p.pos.x,p.pos.z+vz,.3))p.pos.z+=vz;
  p.group.rotation.y+=angDiff(Math.atan2(dx,dz),p.group.rotation.y)*Math.min(1,dt*8);p.speed=sp;p.group.position.set(p.pos.x,groundY(p.pos.x,p.pos.z),p.pos.z);p.update(dt);
  if(n.flee<=0){n.state='idle';n.t=1;p.speed=0}return true}
 if(n.handsUp>0){n.handsUp-=dt;p.speed=0;if(!p.emote)p.play('mains',1);p.update(dt);return true}
 return false}

/* ======================= Écrasement : la voiture projette les piétons ======================= */
export function carHitPeople(car,dt){const c=Math.cos(car.yaw),s=Math.sin(car.yaw),I=car.info,spd=Math.hypot(car.vx,car.vz);if(spd<.6)return;
 const list=people();if(car!==drive.st&&G.player&&!drive.on)list.push({p:G.player,me:true});
 for(const n of list){const p=n.p;if(p.rag||!p.group.visible)continue;const dx=p.pos.x-car.x,dz=p.pos.z-car.z;if(Math.abs(dx)>8||Math.abs(dz)>8)continue;
  const f=dx*s+dz*c,l=dx*c-dz*s;if(Math.abs(f)>I.l/2+.3||Math.abs(l)>I.w/2+.3)continue;if(Math.abs(p.group.position.y-car.y)>2.5)continue;
  if(spd<2.6){// à basse vitesse on pousse la personne sur le côté
   const sd=Math.sign(l)||1,px=p.pos.x+c*sd*.15,pz=p.pos.z-s*sd*.15;if(!blocked(px,pz,.3)){p.pos.x=px;p.pos.z=pz;p.group.position.x=px;p.group.position.z=pz}continue}
  const up=1.8+spd*.28,side=(Math.sign(l)||1)*spd*.25;knock(p,car.vx*1.15+c*side,up,car.vz*1.15-s*side,4+spd*.12);hitFlesh();thud();
  for(let i=0;i<8;i++)emit('blood',p.pos.x,p.group.position.y+1,p.pos.z,(Math.random()-.5)*3+car.vx*.3,Math.random()*3,(Math.random()-.5)*3+car.vz*.3);
  if(n.me){st.hp-=spd*4;if(st.hp<=0)wasted();hud();continue}
  p.hp=(p.hp??100)-spd*6;car.cam&&(car.cam.shake=Math.min(1,car.cam.shake+.25));if(car===drive.st){damage(car,clamp(l,-I.w/2,I.w/2),Math.sign(f)*I.l/2,0,Math.sign(f),.25);crime(n.cop?3:1,n.cop?'policier renversé':'piéton renversé');scare(p.pos.x,p.pos.z)}}
 // objets du bac à sable
 for(const o of props){if(!o.dyn)continue;const dx=o.x-car.x,dz=o.z-car.z;if(Math.abs(dx)>7||Math.abs(dz)>7)continue;const f=dx*s+dz*c,l=dx*c-dz*s;
  if(Math.abs(f)<I.l/2+o.r&&Math.abs(l)<I.w/2+o.r&&o.y<car.y+I.h&&spd>1){const k=o.k==='ball'?1.6:1.2;o.vx=car.vx*k+c*Math.sign(l)*spd*.3;o.vz=car.vz*k-s*Math.sign(l)*spd*.3;o.vy=1.5+spd*.22;o.ax=rnd(-8,8);o.az=rnd(-8,8);o.air=true;o.moved=true;
   o.x=car.x+s*(Math.sign(f)*(I.l/2+o.r+.05))+c*l;o.z=car.z+c*(Math.sign(f)*(I.l/2+o.r+.05))-s*l;if(spd>4)thud()}}}

/* ======================= Attaques du joueur ======================= */
const _o=new THREE.Vector3(),_d=new THREE.Vector3(),_c=new THREE.Vector3(),_e=new THREE.Vector3();
/* rayon contre un personnage (capsule verticale) : distance le long du rayon, ou -1 ; h = hauteur touchée */
function rayPerson(o,d,p,maxT){const x=p.pos.x,z=p.pos.z,y0=p.group.position.y,s=p.group.scale.y||1;const dx=x-o.x,dz=z-o.z,h2=d.x*d.x+d.z*d.z;let t=h2>1e-6?(dx*d.x+dz*d.z)/h2:0;
 if(p.rag){// au sol : on vise le corps allongé
  t=clamp((x-o.x)*d.x+(y0+.2-o.y)*d.y+(z-o.z)*d.z,0,maxT);const px=o.x+d.x*t-x,py=o.y+d.y*t-(y0+.2),pz=o.z+d.z*t-z;return Math.hypot(px,py*2,pz)<.7?{t,h:.3}:null}
 if(t<0||t>maxT)return null;const px=o.x+d.x*t-x,pz=o.z+d.z*t-z;if(px*px+pz*pz>.36*.36)return null;const h=(o.y+d.y*t-y0)/s;if(h<0||h>1.85)return null;return{t,h}}
function targetsAll(){const L=people();if(G.player&&!G.player.rag)L.push({p:G.player,me:true});return L}
function shoot(w,p){const y0=p.group.position.y,yaw=p.group.rotation.y,fx=Math.sin(yaw),fz=Math.cos(yaw);
 // canon de l'arme (main droite)
 const mz=new THREE.Vector3(p.pos.x+fx*.55-fz*.2,y0+1.38*(p.group.scale.y||1),p.pos.z+fz*.55+fx*.2);
 let base=new THREE.Vector3(fx,0,fz),orig;
 if(G.aim||G.fp){camera.getWorldDirection(base);orig=camera.position.clone();// on part de la caméra pour viser exactement le centre de l'écran
  orig.addScaledVector(base,G.fp?.3:Math.max(0,base.dot(_c.copy(mz).sub(camera.position))))}
 else{// sans viser : aide à la visée vers la personne la plus proche devant
  orig=mz.clone();let best=null,bs=.32;for(const n of people()){if(n.p.rag)continue;const dx=n.p.pos.x-p.pos.x,dz=n.p.pos.z-p.pos.z,d=Math.hypot(dx,dz);if(d>w.range*.7||d<.5)continue;const a=Math.abs(angDiff(Math.atan2(dx,dz),yaw));if(a<bs){bs=a;best=n}}
  if(best){const t=new THREE.Vector3(best.p.pos.x,best.p.group.position.y+1.2,best.p.pos.z);base.copy(t).sub(orig).normalize();p.group.rotation.y=Math.atan2(base.x,base.z)}}
 emit('flash',mz.x,mz.y,mz.z,0,0,0,w.pellets?1.6:1);for(let i=0;i<3;i++)emit('exhaust',mz.x,mz.y,mz.z,base.x*2,.3,base.z*2,.6);
 let hitAny=false;const killed=[];
 for(let k=0;k<(w.pellets||1);k++){const sp=w.spread*(G.aim?.55:1)*(1+st.bloom*2)*(p.speed>2?2:1);const d=_d.copy(base);if(sp>0){d.x+=(Math.random()-.5)*2*sp;d.y+=(Math.random()-.5)*2*sp;d.z+=(Math.random()-.5)*2*sp;d.normalize()}
  // les murs et le sol arrêtent la balle
  let end=w.range;for(let t=.4;t<w.range;t+=.4){const x=orig.x+d.x*t,z=orig.z+d.z*t,y=orig.y+d.y*t;if(y<groundY(x,z)){end=t;break}if(blocked(x,z,.02)){const bh=G.bH?G.bH(x,z):99;if(y<bh){end=t;break}}}
  let hit=null,ht=end,hh=0;for(const n of people()){const r=rayPerson(orig,d,n.p,ht);if(r){ht=r.t;hit=n;hh=r.h}}
  // véhicules : la balle s'arrête sur la carrosserie
  let car=null;for(const c of [G.parked,...st.pcars,...(G.trafficCars?.()||[])]){if(!c||c===drive.st)continue;const dx=c.x-orig.x,dz=c.z-orig.z,t=dx*d.x+dz*d.z;if(t<0||t>ht)continue;const s_=Math.sin(c.yaw),c_=Math.cos(c.yaw),qx=orig.x+d.x*t-c.x,qz=orig.z+d.z*t-c.z,y=orig.y+d.y*t;
   if(Math.abs(qx*s_+qz*c_)<c.info.l/2&&Math.abs(qx*c_-qz*s_)<c.info.w/2&&y<c.y+c.info.h&&y>c.y){ht=t;car=c;hit=null}}
  const e=_e.copy(orig).addScaledVector(d,ht);tracer(k?e.clone().addScaledVector(d,-Math.min(ht,6)):mz.clone(),e.clone());
  if(hit){const head=hh>1.5;const dmg=w.dmg*(head?2.5:1);hitAny=true;if(hurt(hit,dmg,d.x*(w.knock||4),d.z*(w.knock||4),true,!!w.knock&&ht<10,head))killed.push(hit)}
  else if(car){for(let i=0;i<4;i++)emit('spark',e.x,e.y,e.z,(Math.random()-.5)*3,Math.random()*2,(Math.random()-.5)*3);if(car.info&&car.g)damage(car,0,0,d.x,d.z,.08);if(Math.random()<.3)ricochet();if(car.siren)crime(3,'tirs sur la police')}
  else if(ht<w.range-.5){for(let i=0;i<4;i++)emit('spark',e.x,e.y,e.z,(Math.random()-.5)*3,Math.random()*2,(Math.random()-.5)*3);emit('dust',e.x,e.y,e.z,0,.4,0,.6);if(Math.random()<.15)ricochet()}}
 if(hitAny){hitMark();st.hitT=.18;if(killed.length)st.killT=.35}
 crime(1,'coups de feu');scare(p.pos.x,p.pos.z,45)}
function attack(){const p=G.player;if(!p||drive.on||G.seat||G.riding||p.rag||st.cd>0||G.mode!=='explore'||st.dead)return;unlockAudio();const w=WEAPONS[G.weapon];
 if(w.gun){if(st.reload>0)return;if(magOf(G.weapon)<=0){gunClick();st.cd=.25;reload();return}
  st.cd=w.cd;ammo[w.id]--;p.attack('shoot',w.d);gunshot(w.snd);shoot(w,p);st.bloom=Math.min(1,st.bloom+(w.auto?.12:.35));
  if(G.aim){G.aimPitch=clamp(G.aimPitch+w.kick*(.6+Math.random()*.8),-1.2,1.2);G.aimYaw+=(Math.random()-.5)*w.kick*.6}else if(G.fp){G.fpPitch=clamp(G.fpPitch+w.kick,-1.35,1.35)}
  if(ammo[w.id]<=0)setTimeout(reload,w.cd*1000);bar();return}
 st.cd=w.cd;p.attack(w.anim,w.d);const yaw=p.group.rotation.y,fx=Math.sin(yaw),fz=Math.cos(yaw),y0=p.group.position.y;
 // corps à corps : on se tourne vers la cible la plus proche devant soi
 let best=null,bs=1.1;for(const n of people()){const q=n.p;if(q.rag)continue;const dx=q.pos.x-p.pos.x,dz=q.pos.z-p.pos.z,d=Math.hypot(dx,dz);if(d>w.range+1.2)continue;const a=Math.abs(angDiff(Math.atan2(dx,dz),yaw));if(a<bs){bs=a;best=q}}
 if(best)p.group.rotation.y=Math.atan2(best.pos.x-p.pos.x,best.pos.z-p.pos.z);
 swing();let any=false;
 setTimeout(()=>{const yw=p.group.rotation.y;for(const n of people()){const q=n.p;if(q.rag)continue;const dx=q.pos.x-p.pos.x,dz=q.pos.z-p.pos.z,d=Math.hypot(dx,dz);if(d>w.range+.3||Math.abs(q.group.position.y-y0)>1.2)continue;
   if(Math.abs(angDiff(Math.atan2(dx,dz),yw))>w.cone)continue;any=true;hurt(n,w.dmg,dx/d*(w.knock||2.5),dz/d*(w.knock||2.5),false,w.knock>0)}
  // frapper une voiture garée l'abîme
  if(!any&&G.parked&&Math.hypot(G.parked.x-p.pos.x,G.parked.z-p.pos.z)<G.parked.info.l/2+1.2){damage(G.parked,0,G.parked.info.l/2,fx,fz,w.id==='bat'?.5:.15);thud()}
  if(any){hitMark();st.hitT=.18;crime(1,'agression');scare(p.pos.x,p.pos.z,20)}},w.d*400)}
function hurt(n,dmg,vx,vz,gun,heavy,head){const p=n.p;if(n.me){if(!st.dead){st.hp-=dmg*.5;if(st.hp<=0)wasted();hud()}return false}const was=p.rag;p.hp=(p.hp??100)-dmg;if(p.rag){for(let i=0;i<4;i++)emit('blood',p.pos.x,p.group.position.y+.3,p.pos.z,vx*.2+(Math.random()-.5)*2,Math.random()*2,vz*.2+(Math.random()-.5)*2);p.koT=Math.max(p.koT||0,12);return false}hitFlesh();for(let i=0;i<6;i++)emit('blood',p.pos.x,p.group.position.y+1.2,p.pos.z,vx*.3+(Math.random()-.5)*2,Math.random()*2,vz*.3+(Math.random()-.5)*2);
 if(head&&gun)p.hp=Math.min(p.hp,0);if(p.hp<=0){knock(p,vx*.6,gun?1:2.5,vz*.6,25);bodyFall()}else if(heavy)knock(p,vx,2.6,vz,3.5);else{p.attack(head?'hithead':'hit');n.flee=rnd(6,9);n.fx=G.player.pos.x;n.fz=G.player.pos.z}
 if(n.cop){crime(Math.max(3,st.stars+1),'agression d’un policier');n.flee=0}return p.hp<=0}

/* ======================= Police ======================= */
const COP_LOOK=i=>({...defaultLook('flic'+i,null,false),top:'veste',topC:0x1c2b4d,top2C:0xe8ecf2,bottom:'jean',botC:0x1a2338,shoes:'ville',shoeC:0x111111,acc:['casquette'],hairStyle:'court',trait:'sportif',beard:'non'});
const copGroup=new THREE.Group();scene.add(copGroup);
function spawnPoint(min,max){const p=G.player.pos;for(let k=0;k<40;k++){const a=Math.random()*Math.PI*2,r=rnd(min,max),x=p.x+Math.sin(a)*r,z=p.z+Math.cos(a)*r;if(!blocked(x,z,.5)&&zoneOf(x,z))return[x,z]}return null}
function spawnCop(){const q=G.inside?[G.inside.entry.x+rnd(-.8,.8),G.inside.entry.z]:spawnPoint(28,48);if(!q)return;const p=new Person(COP_LOOK(st.police.length+Date.now()%97),{q:.7});copGroup.add(p.group);p.group.position.set(q[0],groundY(q[0],q[1]),q[1]);p.pos={x:q[0],z:q[1]};
 p.hold('pistol',weaponMesh('pistol'));st.police.push({p,cop:true,shootT:rnd(1,3)})}
function roadSpawn(min,max){const zn=zoneOf(G.player.pos.x,G.player.pos.z);if(!zn?.roadPts?.length)return null;const P=G.player.pos;let best=null;
 for(let k=0;k<60;k++){const q=zn.roadPts[Math.floor(Math.random()*zn.roadPts.length)],x=zn.ox+q[0],z=zn.oz+q[1],d=Math.hypot(x-P.x,z-P.z);if(d>min&&d<max&&!blocked(x,z,1.2)){best=[x,z,Math.atan2(P.x-x,P.z-z)];break}}return best}
function spawnPoliceCar(){const q=roadSpawn(55,110);if(!q)return;const slug=st.pcars.length%2?'police-suv':'european-police-car';if(!VEHB.get(slug))return;
 const c=spawnVehicle(slug,q[0],groundY(q[0],q[1]),q[1],q[2]);c.siren=true;c.lightsOn=true;c.ai={stuck:0,rev:0};st.pcars.push(c)}
function boxHit(x,z,hw,hl,yaw,o){const s=Math.sin(yaw),c=Math.cos(yaw),dx=o.x-x,dz=o.z-z;if(Math.abs(dx)>14||Math.abs(dz)>14)return null;
 const f=dx*s+dz*c,l=dx*c-dz*s,da=o.yaw-yaw,cs=Math.abs(Math.cos(da)),sn=Math.abs(Math.sin(da)),ef=cs*o.info.l*.48+sn*o.info.w*.48,el=sn*o.info.l*.48+cs*o.info.w*.48,pf=hl+ef-Math.abs(f),pl=hw+el-Math.abs(l);
 if(pf<=0||pl<=0)return null;const a=pf<pl,nf=a?Math.sign(f):0,nl=a?0:Math.sign(l);return{dx:s*nf+c*nl,dz:c*nf-s*nl,f:clamp(f,-hl,hl),l:clamp(l,-hw,hw),o:{st:o}}}
const pEnv={groundY,blocked:(x,z,r)=>blocked(x,z,r),normal:wallNormal,
 hitCar:(x,z,me)=>{const hw=me.info.w*.5,hl=me.info.l*.5;if(drive.on){const h=boxHit(x,z,hw,hl,me.yaw,drive.st);if(h)return h}for(const o of st.pcars)if(o!==me){const h=boxHit(x,z,hw,hl,me.yaw,o);if(h)return h}return null},
 onHit:(v,me)=>{if(Math.hypot(me.x-camera.position.x,me.z-camera.position.z)<60&&v>3)crash(v*.6)}};
function updPolice(dt){const P=G.player;if(!P)return;const me=drive.on?drive.st:{x:P.pos.x,z:P.pos.z,vx:0,vz:0};
 const want=st.stars?Math.min(G.inside?3:8,st.stars*2):0,wantCars=st.stars>=2?Math.min(3,st.stars-1):0;
 if(st.police.length<want&&Math.random()<dt*1.2)spawnCop();if(st.pcars.length<wantCars&&Math.random()<dt*.6)spawnPoliceCar();
 let seen=false,near=1e9;
 // policiers à pied : courent vers le joueur, tirent à partir de 3 étoiles, arrêtent au contact
 for(const o of st.police){const p=o.p;if(p.rag||p.getUp>0){if(!rags.has(p))p.update(dt);continue}
  const dx=me.x-p.pos.x,dz=me.z-p.pos.z,d=Math.hypot(dx,dz);near=Math.min(near,d);if(d<(25+st.stars*8))seen=true;
  if(!st.stars){// plus recherché : ils s'en vont
   p.speed=1.4;const a=Math.atan2(-dx,-dz);p.group.rotation.y=a;const nx=p.pos.x+Math.sin(a)*1.4*dt,nz=p.pos.z+Math.cos(a)*1.4*dt;if(!blocked(nx,nz,.3)){p.pos.x=nx;p.pos.z=nz}p.group.position.set(p.pos.x,groundY(p.pos.x,p.pos.z),p.pos.z);p.update(dt);o.leave=(o.leave||0)+dt;continue}
  const sp=d>3?5.6:0;p.speed=sp;p.group.rotation.y+=angDiff(Math.atan2(dx,dz),p.group.rotation.y)*Math.min(1,dt*8);
  if(sp){const vx=dx/d*sp*dt,vz=dz/d*sp*dt;if(!blocked(p.pos.x+vx,p.pos.z+vz,.3)){p.pos.x+=vx;p.pos.z+=vz}else if(!blocked(p.pos.x+vx,p.pos.z,.3))p.pos.x+=vx;else if(!blocked(p.pos.x,p.pos.z+vz,.3))p.pos.z+=vz}
  p.group.position.set(p.pos.x,groundY(p.pos.x,p.pos.z),p.pos.z);
  if(st.stars>=3&&d<24&&d>2.5){o.shootT-=dt;if(o.shootT<=0){o.shootT=rnd(.9,1.8);p.attack('shoot',.2);gunshot();const a=new THREE.Vector3(p.pos.x,p.group.position.y+1.4,p.pos.z),b=new THREE.Vector3(me.x+rnd(-1,1),(drive.on?drive.st.y+1:P.group.position.y+1.2),me.z+rnd(-1,1));tracer(a,b);emit('flash',a.x+Math.sin(p.group.rotation.y)*.5,a.y,a.z+Math.cos(p.group.rotation.y)*.5);
    if(Math.random()<.32){if(drive.on)damage(drive.st,rnd(-.8,.8),rnd(-2,2),0,0,.25);else if(!P.rag){st.hp-=rnd(6,11);hitFlesh();if(st.hp<=0)wasted()}hud()}}}
  else if(st.stars>=3)p.holdKind='pistol';
  if(d<1.5&&!drive.on&&!P.rag&&st.stars)busted();p.update(dt)}
 st.police=st.police.filter(o=>{if(o.leave>6||(Math.hypot(o.p.pos.x-me.x,o.p.pos.z-me.z)>140)){o.p.group.parent?.remove(o.p.group);return false}return true});
 // voitures de police : poursuite (pilote automatique sur le même modèle physique que le joueur)
 for(const c of st.pcars){const dx=me.x-c.x,dz=me.z-c.z,d=Math.hypot(dx,dz);near=Math.min(near,d);if(d<40+st.stars*10)seen=true;
  let inp={thr:0,brk:0,st:0,hb:false};
  if(st.stars){const tgt=Math.atan2(dx+(me.vx||0)*.6,dz+(me.vz||0)*.6),err=angDiff(tgt,c.yaw),spd=Math.hypot(c.vx,c.vz);
   inp.st=clamp(err*2.2,-1,1);inp.thr=d>9||drive.on?clamp(1-Math.abs(err)*.4,.35,1):0;inp.brk=!drive.on&&d<12?1:0;
   if(c.ai.rev>0){c.ai.rev-=dt;inp={thr:0,brk:1,st:-inp.st,hb:false}}else if(inp.thr>.3&&spd<.8){c.ai.stuck+=dt;if(c.ai.stuck>1.6){c.ai.rev=1.4;c.ai.stuck=0}}else c.ai.stuck=0;
   if(Math.abs(err)>2.2&&spd>8)inp.hb=true}
  else{inp.thr=.5;inp.st=.15;c.ai.leave=(c.ai.leave||0)+dt}
  stepVehicle(c,inp,dt,pEnv);carHitPeople(c,dt);c.dash.visible=false;
  if(drive.on&&st.stars&&d<8&&Math.hypot(drive.st.vx,drive.st.vz)<1.5){st.busted+=dt;if(st.busted>2.5)busted()}else if(!drive.on||d>8)st.busted=Math.max(0,st.busted-dt)}
 st.pcars=st.pcars.filter(c=>{if((c.ai.leave||0)>8||Math.hypot(c.x-me.x,c.z-me.z)>260){removeVehicle(c);return false}return true});
 extraCars.length=0;for(const c of st.pcars)extraCars.push({x:c.x,z:c.z,w:c.info.w,l:c.info.l,yaw:c.yaw,st:c});
 // sirène : plus forte quand les voitures sont proches
 const sirOn=st.pcars.length>0&&st.stars>0;if(sirOn!==!!st.sir){st.sir=sirOn;if(!(drive.on&&drive.st.siren))siren(sirOn)}if(sirOn)sirenLevel(clamp(1-near/150,0,1));
 // perte des étoiles quand on n'est plus vu
 if(st.stars){if(seen&&near<200)st.seenT=0;else{st.seenT+=dt;if(st.seenT>9+st.stars*2){st.stars--;st.seenT=0;hud();if(!st.stars)escaped()}}}}
function escaped(){toast('Tu as semé la police !');G.jobs?.escaped(st.bag);if(st.bag>0){S.cash+=st.bag;cashSound();toast('Butin mis à l’abri : +'+fmt(st.bag));st.bag=0;save()}hud()}
function clearPolice(){st.stars=0;st.seenT=0;for(const o of st.police)o.p.group.parent?.remove(o.p.group);st.police=[];for(const c of st.pcars)removeVehicle(c);st.pcars=[];extraCars.length=0;if(st.sir){siren(false);st.sir=false}stopHeist(false)}
function busted(){G.jobs?.failed('Arrêté·e par la police');const fine=Math.max(250,Math.round(S.cash*.1)),secs=15+st.stars*10;S.cash=Math.max(0,S.cash-fine);const lost=st.bag;st.bag=0;save();clearPolice();st.busted=0;
 G.ui.banner?.('ARRÊTÉ·E','Amende '+fmt(fine)+(lost?' · butin saisi ('+fmt(lost)+')':'')+' · '+secs+' s de prison');sendToPrison(S.me,secs);hud()}
function wasted(){if(st.dead)return;st.dead=true;G.jobs?.failed('K.O.');const P=G.player;if(drive.on)exitCar();if(!P.rag)knock(P,0,1,0,99);const fine=Math.max(200,Math.round(S.cash*.08));
 setTimeout(()=>{S.cash=Math.max(0,S.cash-fine);st.bag=0;save();clearPolice();st.hp=100;st.dead=false;P.rag=null;rags.delete(P);P.getUp=0;G.ui.banner?.('K.O.','Soigné·e à l’hôpital · frais '+fmt(fine));
  const cap=zones.get('__capital'),h=cap?.b.find(b=>b.t==='hopital');if(h){const [w,d]=cap.dims(h);teleport(cap.ox+(h.x+w/2)*TILE,cap.oz+(h.z+d+.6)*TILE)}else visitZone(S.me);hud()},3500)}

/* ======================= Braquages ======================= */
const CAT=new Map(TYPES.map(t=>[t[0],t[2]]));
function targets(){const out=[],P=G.player.pos;for(const z of zones.values()){if(Math.abs(z.ox+z.n*TILE/2-P.x)>z.n*TILE||Math.abs(z.oz+z.n*TILE/2-P.z)>z.n*TILE)continue;
 for(const b of z.b){const mi=MINT.get(b.t),name=mi?.n||'',bank=/bank|banque/i.test(b.t),shop=!bank&&((mi?.cat||CAT.get(b.t))==='com');if(!bank&&!shop)continue;
  const [w,d]=z.dims(b),x=z.ox+(b.x+w/2)*TILE,zz=z.oz+(b.z+d/2)*TILE,R=Math.max(w,d)*TILE/2;out.push({id:z.id+':'+b.x+':'+b.z,bank,x,z:zz,R,n:bank?'la banque':(name||'le commerce').toLowerCase().replace(/^/,'')})}}return out}
export function heistAction(){return null;if(!G.player||drive.on||st.heist||!G.weapon)return null;const P=G.player.pos;
 for(const t of targets()){const d=Math.hypot(P.x-t.x,P.z-t.z);if(d<t.R+6){const cd=(G.heistCD?.[t.id]||0)-Date.now();
   if(cd>0)continue;return{label:(t.bank?'💰 Braquer ':'💵 Braquer ')+t.n,go:()=>startHeist(t)}}}return null}
function startHeist(t){st.heist={t,time:0,dur:t.bank?28:11,loot:0,max:t.bank?rnd(18000,32000):rnd(700,2400)};alarm(true);crime(t.bank?3:1,'braquage en cours');
 for(const n of people()){if(Math.hypot(n.p.pos.x-t.x,n.p.pos.z-t.z)<t.R+18&&!n.cop){n.handsUp=st.heist.dur;n.p.play('mains',2)}}
 toast(t.bank?'Braquage ! Reste près de la banque jusqu’à la fin du compte à rebours.':'Braquage ! Reste près de la caisse.')}
function stopHeist(ok){const h=st.heist;if(!h)return;alarm(false);st.heist=null;for(const n of people())n.handsUp=0;
 if(ok){st.bag+=Math.round(h.max);G.heistCD[h.t.id]=Date.now()+5*60000;crime(h.t.bank?4:2,'braquage réussi');pickup();G.ui.banner?.('BRAQUAGE RÉUSSI','Butin '+fmt(h.max)+' · sème la police pour le mettre à l’abri')}
 else if(ok===false)toast('Braquage annulé');hud()}
function updHeist(dt){const h=st.heist;if(!h)return;const P=G.player.pos,d=Math.hypot(P.x-h.t.x,P.z-h.t.z);
 if(d>h.t.R+14||drive.on){stopHeist(false);return}h.time+=dt;if(h.time>=h.dur)stopHeist(true);else if(Math.floor(h.time)!==Math.floor(h.time-dt)){beep();if(st.stars<(h.t.bank?3:1))crime(h.t.bank?3:1)}hud()}

/* ======================= Bac à sable : objets ======================= */
const ITEMS=[
 {k:'cone',n:'Cône',ic:'🔶',r:.22,h:.7,dyn:1},{k:'barrel',n:'Baril',ic:'🛢️',r:.34,h:.9,dyn:1},{k:'crate',n:'Caisse',ic:'📦',r:.45,h:.9,dyn:1},{k:'ball',n:'Ballon géant',ic:'⚽',r:.5,h:1,dyn:1},
 {k:'ramp',n:'Tremplin',ic:'🛹',w:4,L:7,H:1.7},{k:'bigramp',n:'Grand tremplin',ic:'⛰️',w:5,L:12,H:3.6},{k:'barrier',n:'Glissière béton',ic:'🧱',w:3.2,d:.6,hh:.85},
 {k:'npc',n:'Habitant',ic:'🧍'},{k:'car',n:'Véhicule (garage)',ic:'🚗'}];
const IT=new Map(ITEMS.map(i=>[i.k,i]));
const props=[];let propGroup=null;
function propMesh(o){const I=IT.get(o.k),g=new THREE.Group(),add=(geo,mat,y=0)=>{const m=new THREE.Mesh(geo,mat);m.position.y=y;m.castShadow=true;m.receiveShadow=true;g.add(m);return m};
 if(o.k==='cone'){add(new THREE.ConeGeometry(.2,.62,16),M(0xff6a10,.6),.35);add(new THREE.CylinderGeometry(.13,.155,.1,16),M(0xffffff,.5),.36);add(new THREE.BoxGeometry(.44,.05,.44),M(0x222222,.9),.025)}
 else if(o.k==='barrel'){add(new THREE.CylinderGeometry(.33,.33,.88,18),M(0x2a6fb0,.45,.5),.44);for(const y of [.25,.63])add(new THREE.TorusGeometry(.335,.02,6,24),M(0x1d4f80,.4,.6),y).rotation.x=Math.PI/2}
 else if(o.k==='crate'){add(new THREE.BoxGeometry(.88,.88,.88),M(0xa27744,.8),.44);for(const s of [-1,1])add(new THREE.BoxGeometry(.9,.1,.9),M(0x7d5a30,.8),.44+s*.36)}
 else if(o.k==='ball'){const tex=document.createElement('canvas');tex.width=tex.height=64;const x=tex.getContext('2d');x.fillStyle='#fff';x.fillRect(0,0,64,64);x.fillStyle='#e23';for(let i=0;i<4;i++)x.fillRect(i*16,0,8,64);const t=new THREE.CanvasTexture(tex);t.colorSpace=THREE.SRGBColorSpace;
  add(new THREE.SphereGeometry(.5,24,16),new THREE.MeshStandardMaterial({map:t,roughness:.4}),.5)}
 else if(o.k==='ramp'||o.k==='bigramp'){const {w,L,H}=I,p=[-w/2,0,-L/2, w/2,0,-L/2, w/2,H,L/2, -w/2,H,L/2, -w/2,0,L/2, w/2,0,L/2],f=[0,2,1,0,3,2, 4,3,0, 5,1,2, 4,5,2,4,2,3, 0,1,5,0,5,4];
  const geo=new THREE.BufferGeometry();geo.setAttribute('position',new THREE.Float32BufferAttribute(p,3));geo.setIndex(f);const ng=geo.toNonIndexed();ng.computeVertexNormals();add(ng,M(0x8a8f96,.7,.2));
  for(let i=0;i<5;i++){const s=add(new THREE.BoxGeometry(w*.98,.02,.25),M(i%2?0xffd21a:0x222222,.6),0);const t=(i+.5)/5;s.position.set(0,H*t+.02,-L/2+L*t);s.rotation.x=-Math.atan2(H,L)}}
 else if(o.k==='barrier'){const geo=new THREE.BoxGeometry(I.w,I.hh,I.d);add(geo,M(0xc9c6bf,.85),I.hh/2);add(new THREE.BoxGeometry(I.w,.08,.36),M(0xb9b6af,.85),I.hh)}
 g.position.set(o.x,o.y,o.z);g.rotation.y=o.yaw;return g}
function addProp(k,x,z,yaw,save_=true){const I=IT.get(k);if(!I)return;if(!propGroup){propGroup=new THREE.Group();scene.add(propGroup)}
 const o={k,x,z,yaw,y:groundY(x,z),vx:0,vy:0,vz:0,ax:0,az:0,rx:0,rz:0,r:I.r||1,dyn:!!I.dyn,air:false};if(k==='ramp'||k==='bigramp'){o.y=groundY(x,z)-.02;o.base=o.y}
 o.g=propMesh(o);propGroup.add(o.g);props.push(o);if(save_)persist();return o}
function persist(){S.props=props.map(o=>({k:o.k,x:+o.x.toFixed(2),z:+o.z.toFixed(2),yaw:+o.yaw.toFixed(2)}));save()}
function removeProp(o){propGroup.remove(o.g);props.splice(props.indexOf(o),1);persist()}
/* hauteur d'un tremplin au point (x,z) */
export function rampY(x,z){let best=null;for(const o of props){if(o.k!=='ramp'&&o.k!=='bigramp')continue;const I=IT.get(o.k),dx=x-o.x,dz=z-o.z;if(Math.abs(dx)>I.L||Math.abs(dz)>I.L)continue;
  const s=Math.sin(o.yaw),c=Math.cos(o.yaw),f=dx*s+dz*c,l=dx*c-dz*s;if(Math.abs(l)>I.w/2||Math.abs(f)>I.L/2)continue;const y=o.base+(f+I.L/2)/I.L*I.H;if(best==null||y>best)best=y}return best}
/* obstacles fixes : glissières et objets posés */
export function solidAt(x,z,r){for(const o of props){if(o.k==='barrier'){const I=IT.get(o.k),dx=x-o.x,dz=z-o.z;if(Math.abs(dx)>3||Math.abs(dz)>3)continue;const s=Math.sin(o.yaw),c=Math.cos(o.yaw),f=dx*s+dz*c,l=dx*c-dz*s;if(Math.abs(f)<I.d/2+r&&Math.abs(l)<I.w/2+r)return true}
  else if(o.dyn&&!o.air&&o.k!=='ball'&&o.k!=='cone'&&!drive.on){if(Math.hypot(x-o.x,z-o.z)<o.r+r)return true}}
 const pk=G.parked;if(pk&&!(drive.on&&drive.st===pk)){const dx=x-pk.x,dz=z-pk.z;if(Math.abs(dx)<6&&Math.abs(dz)<6){const s=Math.sin(pk.yaw),c=Math.cos(pk.yaw),f=dx*s+dz*c,l=dx*c-dz*s;if(Math.abs(f)<pk.info.l/2+r&&Math.abs(l)<pk.info.w/2+r)return true}}
 return false}
let saveT=0;
function updProps(dt){const P=G.player;for(const o of props){if(!o.dyn)continue;
 // le joueur pousse les objets en marchant
 if(P&&!drive.on&&!o.air){const dx=o.x-P.pos.x,dz=o.z-P.pos.z,d=Math.hypot(dx,dz);if(d<o.r+.35&&d>.01&&(o.k==='ball'||o.k==='cone')){const k=(P.speed||1)*(o.k==='ball'?1.4:.8);o.vx+=dx/d*k;o.vz+=dz/d*k;o.vy=o.k==='ball'?2:0;o.air=o.k==='ball';o.moved=true}}
 if(!o.air&&Math.abs(o.vx)+Math.abs(o.vz)<.02){continue}
 o.vy-=9.81*dt;let nx=o.x+o.vx*dt,nz=o.z+o.vz*dt;if(blocked(nx,nz,o.r*.8)){const [ax,az]=wallNormal(nx,nz),vn=o.vx*ax+o.vz*az;if(vn<0){o.vx-=1.6*vn*ax;o.vz-=1.6*vn*az}nx=o.x;nz=o.z}o.x=nx;o.z=nz;o.y+=o.vy*dt;
 const gy=groundY(o.x,o.z);if(o.y<=gy){o.y=gy;if(o.vy<-2.5){o.vy*=-(o.k==='ball'?.62:.22);if(o.k!=='ball')thud()}else{o.vy=0;o.air=false}const f=Math.exp(-dt*(o.k==='ball'?.8:4));o.vx*=f;o.vz*=f;o.ax*=Math.exp(-dt*3);o.az*=Math.exp(-dt*3)}else o.air=true;
 o.rx+=o.ax*dt;o.rz+=o.az*dt;if(o.k==='ball'){o.rx+=o.vz*dt/o.r;o.rz-=o.vx*dt/o.r}
 if(!o.air&&o.k!=='ball'){const q=Math.PI/2;o.rx=lerp(o.rx,Math.round(o.rx/q)*q,Math.min(1,dt*6));o.rz=lerp(o.rz,Math.round(o.rz/q)*q,Math.min(1,dt*6))}
 o.g.position.set(o.x,o.y+(o.k==='ball'?0:Math.abs(Math.sin(o.rx))*(o.r*.3)+Math.abs(Math.sin(o.rz))*(o.r*.3)),o.z);o.g.rotation.set(o.rx,o.yaw,o.rz)}
 if((saveT+=dt)>5){saveT=0;if(props.some(o=>o.moved)){props.forEach(o=>o.moved=false);persist()}}}
function placeItem(k){const P=G.player;if(!P)return;const I=IT.get(k);closeSpawn();if(k==='car'){chooseVehicle();return}
 const yaw=P.group.rotation.y,dist=k==='bigramp'?9:k==='ramp'?6:k==='barrier'?3:2.4,x=P.pos.x+Math.sin(yaw)*dist,z=P.pos.z+Math.cos(yaw)*dist;
 if(k==='npc'){spawnCitizen(x,z);pickup();return}
 if(blocked(x,z,.3)){toast('Pas de place ici');return}addProp(k,x,z,yaw);pickup();toast(I.ic+' '+I.n+' posé·e · P pour le menu, Suppr pour retirer l’objet visé')}
function deleteAimed(){const P=G.player;if(!P||!props.length)return;const yaw=P.group.rotation.y;let best=null,bs=1e9;
 for(const o of props){const dx=o.x-P.pos.x,dz=o.z-P.pos.z,d=Math.hypot(dx,dz);if(d>14)continue;const a=Math.abs(angDiff(Math.atan2(dx,dz),yaw));const sc=d+a*6;if(sc<bs){bs=sc;best=o}}
 if(best){removeProp(best);toast('Objet retiré')}}
let spawnEl=null;
function openSpawn(){if(spawnEl){closeSpawn();return}spawnEl=document.createElement('div');spawnEl.id='spawnm';
 spawnEl.innerHTML=`<div class="sp-box"><div class="sp-top"><b>Faire apparaître</b><span style="flex:1"></span><button class="sp-x" aria-label="Fermer">✕</button></div>
  <div class="sp-grid">${ITEMS.map(i=>`<button data-k="${i.k}"><span>${i.ic}</span>${i.n}</button>`).join('')}</div>
  <div class="sp-row"><button data-del>🗑️ Retirer l’objet visé</button><button data-clear>Tout retirer (${props.length})</button></div>
  <h4>Armes</h4><div class="sp-grid">${WEAPONS.map((w,i)=>`<button data-w="${i}" class="${G.weapon===i?'on':''}"><span>${wIcon(w.id)}</span>${w.n} <kbd>${i+1}</kbd></button>`).join('')}</div>
  <p class="sp-help">Objets : la voiture les renverse, les tremplins font sauter. Braquages : approche-toi d’une banque ou d’un commerce avec une arme et appuie sur E. Sème la police pour garder le butin.</p></div>`;
 document.body.append(spawnEl);spawnEl.onclick=e=>{if(e.target===spawnEl)closeSpawn()};spawnEl.querySelector('.sp-x').onclick=closeSpawn;
 spawnEl.querySelectorAll('[data-k]').forEach(b=>b.onclick=()=>placeItem(b.dataset.k));spawnEl.querySelectorAll('[data-w]').forEach(b=>b.onclick=()=>{setWeapon(+b.dataset.w);closeSpawn()});
 spawnEl.querySelector('[data-del]').onclick=()=>{deleteAimed();closeSpawn()};spawnEl.querySelector('[data-clear]').onclick=()=>{while(props.length)removeProp(props[0]);closeSpawn()}}
function closeSpawn(){spawnEl?.remove();spawnEl=null}

/* ======================= Interface ======================= */
/* icônes vectorielles des armes (silhouettes, viewBox 64×32) */
export const WICON={
 fists:'<path d="M19 11a3 3 0 016 0v4h1v-6a3 3 0 016 0v6h1V9a3 3 0 016 0v6h1v-5a3 3 0 015.5 0V20c0 5-3.5 8-8 8H27c-4.5 0-8-3-8-7.5z"/><path d="M12 17c1.5-2.6 5-3 7-1.2V22h-4.3c-2.6 0-3.9-2.4-2.7-5z"/>',
 knife:'<path d="M3 19.5C13 13 25 11 37 11v8.5z"/><rect x="37" y="7" width="3.2" height="16.5" rx="1"/><rect x="40.5" y="12" width="20" height="6.6" rx="3"/>',
 bat:'<path d="M9 14.6l34-3.4c7-.7 15-1 17.5 1.8.9 1-.1 2.4-1 2.9-2.6 1.4-9.6 1.3-16.5.6L9 17.4z"/><rect x="3" y="12.6" width="6.5" height="6.8" rx="2"/>',
 pistol:'<path d="M12 8h41l2 2v5H31.5l-1.2 2.4h-3.8L24 29h-9.5l3.6-13.8H12z"/><path d="M27 17.5c0 3 1.5 4.5 4.5 4.5h3V19h-2.5c-1 0-1.7-.6-1.7-1.5z"/>',
 smg:'<path d="M3 9.5h8v-2h33v2h12v5H44v2.5H34.5l-1 2.5h-4l-2.6 9.5H19l2.8-12H11v3H4z"/><rect x="35" y="16" width="5.5" height="13" rx="1"/>',
 shotgun:'<path d="M2 11h49l11 .8v3.6H44v2.4H33v-2.4H23.5L16 25.5H5.5l6.5-8.5H2z"/><rect x="38" y="15.4" width="11" height="4" rx="1.5"/>'};
export const wIcon=(id,cls='')=>`<svg class="wi ${cls}" viewBox="0 0 64 32" fill="currentColor">${WICON[id]||''}</svg>`;
const STAR='<svg viewBox="0 0 24 24"><path d="M12 2.6l2.9 6.2 6.8.8-5 4.7 1.3 6.7L12 17.6 6 21l1.3-6.7-5-4.7 6.8-.8z"/></svg>';
const CSS=`#gta{position:fixed;top:84px;right:22px;z-index:35;display:flex;flex-direction:column;align-items:flex-end;gap:2px;pointer-events:none;font:700 15px var(--f2,system-ui),sans-serif;color:#fff;text-shadow:0 1px 2px #000,0 0 12px #0008;transition:top .35s ease}
body.calm #gta{top:22px}
#gta .cash{font:700 36px/1 var(--f2,system-ui);letter-spacing:.02em;color:#fff}#gta .cash i{font-style:normal;color:#8fe6a0;margin-left:2px}#gta .bag{font:600 18px var(--f2,system-ui);color:#ffd56a;letter-spacing:.04em}
#gta .stars{display:flex;gap:3px;margin-top:4px}#gta .stars svg{width:24px;height:24px;fill:#ffffff1c;stroke:#ffffff90;stroke-width:1.3;filter:drop-shadow(0 1px 2px #000a)}#gta .stars svg.on{fill:#fff;stroke:#fff}#gta .stars.blink svg.on{animation:gb .55s steps(2) infinite}
@keyframes gb{50%{fill:#ffffff30;stroke:#ffffff70}}
#gta .wpn{display:flex;align-items:center;gap:10px;margin-top:8px;padding:6px 4px 6px 12px;background:linear-gradient(90deg,transparent,rgba(0,0,0,.45));font:700 26px/1 var(--f2,system-ui);letter-spacing:.02em}#gta .wpn .wi{width:64px;height:32px;filter:drop-shadow(0 1px 2px #000)}#gta .wpn small{font:600 16px var(--f2,system-ui);opacity:.6;margin-left:2px}#gta .wpn em{font:600 15px var(--f2,system-ui);color:#ffd56a;font-style:normal;letter-spacing:.08em;text-transform:uppercase}
#gta .heist{width:230px;margin-top:8px;background:rgba(8,10,14,.72);border-left:3px solid #ffb72b;padding:7px 10px;font:600 15px var(--f2,system-ui);letter-spacing:.04em;text-transform:uppercase;text-shadow:none}#gta .heist div{height:4px;background:#ffffff22;margin-top:5px;overflow:hidden}#gta .heist div b{display:block;height:100%;background:#ffb72b}
#hpb{position:fixed;left:16px;bottom:12px;z-index:30;width:250px;display:flex;gap:3px;pointer-events:none}#hpb i{flex:1;height:7px;background:rgba(0,0,0,.55);box-shadow:0 0 0 1px rgba(0,0,0,.4);overflow:hidden}#hpb i b{display:block;height:100%;background:#58c26a;transition:width .3s}#hpb i.low b{background:#e24a3b;animation:gb2 .8s infinite alternate}#hpb i.arm b{background:#5aa7e6}
@keyframes gb2{to{opacity:.45}}
#gtab{position:fixed;right:14px;bottom:200px;z-index:35;display:flex;flex-direction:column;gap:10px}#gtab .car,#gtab.drv .foot{display:none}#gtab.drv .car{display:block}#gtab button{width:56px;height:56px;border-radius:50%;border:1.5px solid #ffffff40;background:rgba(8,10,14,.55);font-size:22px;color:#fff;touch-action:manipulation}
@media (max-width:760px){#gta{top:192px}#gta .cash{font-size:26px}#gta .stars svg{width:18px;height:18px}#gta .wpn{font-size:20px}#gta .wpn .wi{width:44px;height:22px}#hpb{width:140px}}
#wbar{position:fixed;left:50%;bottom:16px;transform:translateX(-50%);z-index:34;display:flex;align-items:flex-end;gap:3px;font:600 12px var(--f2,system-ui),sans-serif;color:#fff;transition:opacity .4s,transform .4s}
#wbar.idle{opacity:.38;transform:translateX(-50%) translateY(6px)}#wbar:hover{opacity:1;transform:translateX(-50%)}
#wbar button{position:relative;width:78px;height:50px;border:0;background:rgba(8,10,14,.62);color:#ffffffb0;cursor:pointer;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:2px;transition:background .15s,color .15s}
#wbar button:first-child{border-radius:3px 0 0 3px}#wbar button:last-of-type{border-radius:0 3px 3px 0}
#wbar button .wi{width:46px;height:23px}#wbar button small{font:600 11px var(--f2,system-ui);letter-spacing:.1em;text-transform:uppercase;opacity:.75;white-space:nowrap;max-width:72px;overflow:hidden;text-overflow:ellipsis}#wbar button kbd{position:absolute;left:5px;top:3px;font:700 10px var(--f2,system-ui);opacity:.5;background:none;border:0;padding:0;min-width:0;color:inherit}
#wbar button.on{background:rgba(255,255,255,.92);color:#111}#wbar button.on small{opacity:.8}#wbar button:not(.on):hover{background:rgba(30,34,44,.85);color:#fff}
#wbar .tip{position:absolute;bottom:60px;left:50%;transform:translateX(-50%);white-space:nowrap;font:600 13px var(--f2,system-ui);letter-spacing:.06em;color:#ffffffcc;text-shadow:0 1px 3px #000;opacity:.9}#wbar .tip kbd{background:#ffffffe6;color:#111;border:0;border-radius:2px;padding:0 5px;font:700 11px/16px var(--f2,system-ui);min-width:0}
#wbar.idle .tip{opacity:0}
#xh{position:fixed;left:50%;top:50%;width:0;height:0;z-index:33;pointer-events:none;--g:8px}#xh i{position:absolute;background:#fff;box-shadow:0 0 2px #000c}#xh i:nth-child(1){width:2px;height:8px;left:-1px;top:calc(-1*var(--g) - 8px)}#xh i:nth-child(2){width:2px;height:8px;left:-1px;top:var(--g)}
#xh i:nth-child(3){height:2px;width:8px;top:-1px;left:calc(-1*var(--g) - 8px)}#xh i:nth-child(4){height:2px;width:8px;top:-1px;left:var(--g)}#xh b{position:absolute;width:3px;height:3px;left:-1.5px;top:-1.5px;border-radius:50%;background:#fff;box-shadow:0 0 2px #000}
#xh.hit i{background:#ff5050}#xh.kill b{width:14px;height:14px;left:-7px;top:-7px;background:none;border:2px solid #ff3030;border-radius:0;transform:rotate(45deg)}#xh.melee i{display:none}
body:has(#wbar:not([style*="none"])) #act{bottom:96px}
@media (max-width:760px){#wbar{bottom:156px}#wbar button{width:46px;height:40px}#wbar button .wi{width:34px;height:17px}#wbar button small,#wbar button kbd{display:none}#wbar.idle{opacity:.7}body:has(#wbar:not([style*="none"])) #act{bottom:34px}}
#spawnm{position:fixed;inset:0;z-index:60;background:rgba(4,5,8,.55);display:flex;align-items:center;justify-content:center;backdrop-filter:blur(6px)}#spawnm .sp-box{position:relative;background:rgba(12,14,19,.92);color:#eef;border:1px solid #ffffff14;border-radius:4px;padding:20px;width:min(640px,94vw);max-height:86vh;overflow:auto;font:14px system-ui,sans-serif;box-shadow:0 30px 80px #0009}
#spawnm .sp-box::before{content:"";position:absolute;left:0;top:0;width:56px;height:3px;background:#ffb72b}
#spawnm .sp-top{display:flex;align-items:center;gap:10px;margin-bottom:12px}#spawnm .sp-top b{font:700 26px var(--f2,system-ui);letter-spacing:.04em;text-transform:uppercase}#spawnm .sp-x{background:#ffffff10;color:#fff;border:0;border-radius:3px;width:34px;height:34px;cursor:pointer}
#spawnm .sp-grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(130px,1fr));gap:6px}#spawnm button{background:#ffffff0a;color:#eef;border:1px solid #ffffff12;border-radius:3px;padding:10px;cursor:pointer;font:600 13px inherit;display:flex;align-items:center;gap:8px}
#spawnm button span{font-size:20px}#spawnm button span .wi{width:36px;height:18px;display:block}#spawnm button:hover{background:#ffffff16}#spawnm button.on{border-color:#ffb72b;background:#ffb72b1f}#spawnm .sp-row{display:flex;gap:8px;margin-top:10px}#spawnm h4{margin:16px 0 8px;font:600 13px var(--f2,system-ui);letter-spacing:.18em;opacity:.6;text-transform:uppercase}#spawnm .sp-help{opacity:.6;font-size:12px;margin:12px 0 0}#spawnm kbd{opacity:.6;font-size:11px}`;
function hud(){if(!st.hd){const css=document.createElement('style');css.textContent=CSS;document.head.append(css);st.hd=document.createElement('div');st.hd.id='gta';document.body.append(st.hd);
  if(MOBILE||matchMedia('(pointer:coarse)').matches){const b=document.createElement('div');b.id='gtab';b.innerHTML='<button class="foot" data-a aria-label="Attaquer">👊</button><button class="foot" data-w aria-label="Changer d’arme">🔁</button><button class="foot" data-s aria-label="Objets">📦</button><button class="car" data-k="space" aria-label="Frein à main">🅿️</button><button class="car" data-k="n" aria-label="Nitro">🔥</button><button class="car" data-h aria-label="Klaxon">📯</button>';document.body.append(b);
   b.querySelectorAll('[data-k]').forEach(x=>{const k=x.dataset.k;x.onpointerdown=e=>{e.preventDefault();G.keys[k]=true};x.onpointerup=x.onpointercancel=x.onpointerleave=()=>{G.keys[k]=false}});
   const hn=b.querySelector('[data-h]');hn.onpointerdown=e=>{e.preventDefault();horn(true)};hn.onpointerup=hn.onpointercancel=hn.onpointerleave=()=>horn(false);
   b.querySelector('[data-a]').onclick=attack;b.querySelector('[data-w]').onclick=()=>setWeapon((G.weapon+1)%WEAPONS.length);b.querySelector('[data-s]').onclick=openSpawn;st.btn=b}}
 const w=WEAPONS[G.weapon],h=st.heist;st.hd.style.display=G.started&&G.mode==='explore'?'':'none';if(st.btn){st.btn.style.display=G.started&&G.mode==='explore'?'':'none';st.btn.classList.toggle('drv',!!drive.on)}
 const sw=w.gun?`<div class="wpn">${st.reload>0&&st.rlW===G.weapon?'<em>Recharge…</em>':`<span>${magOf(G.weapon)}<small>/ ${w.mag}</small></span>`}${wIcon(w.id)}</div>`:(G.weapon>0?`<div class="wpn">${wIcon(w.id)}</div>`:'');
 st.hd.innerHTML=`<div class="cash">${fmt(S.cash??0).replace(/\s?€/,'')}<i>€</i></div>${st.bag?`<div class="bag">Butin ${fmt(st.bag)}</div>`:''}<div class="stars${st.stars&&st.seenT>2?' blink':''}">${[1,2,3,4,5].map(i=>STAR.replace('<svg',`<svg class="${i<=st.stars?'on':''}"`)).join('')}</div>
  ${!drive.on&&!G.seat?sw:''}
  ${h?`<div class="heist">Braquage · ${h.t.n} · ${Math.ceil(h.dur-h.time)} s<div><b style="width:${h.time/h.dur*100}%"></b></div></div>`:''}${G.heistUI?`<div class="heist">${G.heistUI.label.replace(/^\S+ /,'')} · ${G.heistUI.left} s<div><b style="width:${G.heistUI.p*100}%"></b></div></div>`:''}`;
 if(!st.hpEl){st.hpEl=document.createElement('div');st.hpEl.id='hpb';st.hpEl.innerHTML='<i class="hp"><b></b></i><i class="arm"><b></b></i>';document.body.append(st.hpEl)}
 st.hpEl.style.display=st.hd.style.display;const hp=Math.max(0,st.hp);st.hpEl.querySelector('.hp b').style.width=hp+'%';st.hpEl.querySelector('.hp').classList.toggle('low',hp<35);st.hpEl.querySelector('.arm b').style.width=(drive.on?100-drive.st.dmg:0)+'%';st.hpEl.querySelector('.arm').style.visibility=drive.on?'':'hidden'}

/* ======================= Visée à l'épaule (clic droit maintenu) ======================= */
let aimK=0,aimDist=null;
function canAim(){const w=WEAPONS[G.weapon];return G.started&&G.mode==='explore'&&G.player&&!drive.on&&!G.seat&&!G.riding&&!G.fp&&!G.player.rag&&w?.gun}
function setAim(on){if(on===G.aim)return;if(on&&!canAim())return;G.aim=on;const p=G.player;
 if(on){const d=new THREE.Vector3();camera.getWorldDirection(d);G.aimYaw=Math.atan2(d.x,d.z);G.aimPitch=clamp(Math.asin(d.y)+.12,-.6,.6);aimDist=camera.position.distanceTo(controls().target);G.camLock=true;controls().enabled=false;p.aiming=true}
 else{p&&(p.aiming=false);if(p?.label)p.label.visible=true;G.camLock=false;controls().enabled=true;const c=controls(),y=p.group.position.y;c.target.set(p.pos.x,y+1.5,p.pos.z);const D=Math.max(4,aimDist||7);
  camera.position.set(p.pos.x-Math.sin(G.aimYaw)*D*Math.cos(.35),y+1.5+D*Math.sin(.35),p.pos.z-Math.cos(G.aimYaw)*D*Math.cos(.35));camera.fov=50;camera.updateProjectionMatrix()}
 xhair()}
const controls=()=>G.controls;
function aimCamera(dt){const p=G.player;if(!G.aim){aimK=0;return}if(!canAim()){setAim(false);return}aimK=Math.min(1,aimK+dt*7);
 p.group.rotation.y=G.aimYaw;p.aimPitch=G.aimPitch;if(p.label)p.label.visible=false;const y=p.group.position.y+1.55*(p.group.scale.y||1),sy=Math.sin(G.aimYaw),cy=Math.cos(G.aimYaw),cp=Math.cos(G.aimPitch),sp=Math.sin(G.aimPitch);
 // caméra par-dessus l'épaule droite (−x local = droite du personnage)
 let D=2.7;const sx=p.pos.x-cy*.72,sz=p.pos.z+sy*.72;
 for(let t=.3;t<D;t+=.25){const x=sx-sy*cp*t,z=sz-cy*cp*t;if(blocked(x,z,.15)){D=Math.max(.5,t-.3);break}}
 const tx=sx-sy*cp*D,ty=y-sp*D+.05,tz=sz-cy*cp*D,k=Math.min(1,dt*14+(aimK<1?.2:0));camera.position.x+=(tx-camera.position.x)*k;camera.position.y+=(ty-camera.position.y)*k;camera.position.z+=(tz-camera.position.z)*k;
 camera.lookAt(camera.position.x+sy*cp,camera.position.y+sp,camera.position.z+cy*cp);const f=lerp(camera.fov,44,Math.min(1,dt*10));if(Math.abs(f-camera.fov)>.05){camera.fov=f;camera.updateProjectionMatrix()}
 controls().target.set(camera.position.x+sy*cp*3,camera.position.y+sp*3,camera.position.z+cy*cp*3)}

/* ======================= Interface : barre d'armes, viseur, munitions ======================= */
let barEl=null,xhEl=null;
function bar(){if(!barEl){barEl=document.createElement('div');barEl.id='wbar';document.body.append(barEl);barEl.onclick=e=>{const b=e.target.closest('[data-i]');if(b){setWeapon(+b.dataset.i);unlockAudio()}}}
 const show=G.started&&G.mode==='explore'&&!drive.on&&!G.seat&&!G.riding;barEl.style.display=show?'':'none';if(!show)return;const w=WEAPONS[G.weapon];
 barEl.innerHTML=WEAPONS.map((x,i)=>`<button data-i="${i}" class="${i===G.weapon?'on':''}" title="${x.n}"><kbd>${i+1}</kbd>${wIcon(x.id)}<small>${x.n}</small></button>`).join('')+
  (MOBILE?'':`<div class="tip">${w.gun?'<kbd>Clic</kbd> tirer · <kbd>Clic droit</kbd> viser · <kbd>R</kbd> recharger':w.id==='fists'?'<kbd>F</kbd> frapper · <kbd>1</kbd>–<kbd>6</kbd> armes · <kbd>M</kbd> carte · <kbd>J</kbd> téléphone':'<kbd>Clic</kbd> ou <kbd>F</kbd> frapper'}</div>`);
 barEl.classList.toggle('idle',!MOBILE&&performance.now()-(st.wT||0)>3500&&performance.now()-(G.startT||0)>12000);hud()}
function xhair(){if(!xhEl){xhEl=document.createElement('div');xhEl.id='xh';xhEl.innerHTML='<i></i><i></i><i></i><i></i><b></b>';document.body.append(xhEl)}
 const w=WEAPONS[G.weapon],on=G.started&&G.mode==='explore'&&!drive.on&&(G.aim||(G.fp&&!G.seat))&&w;xhEl.style.display=on?'':'none';if(!on)return;
 const g=6+(w.spread||.01)*260*(G.aim?.55:1)*(1+st.bloom*2);xhEl.style.setProperty('--g',g.toFixed(1)+'px');xhEl.classList.toggle('hit',st.hitT>0);xhEl.classList.toggle('kill',st.killT>0);xhEl.classList.toggle('melee',!w.gun)}

/* ======================= Entrées ======================= */
export function gtaKey(e){if(!G.started||G.mode!=='explore')return;const c=e.code;
 if(/^Digit[1-6]$/.test(c)&&!drive.on)setWeapon(+c[5]-1);
 else if(c==='KeyF')attack();else if(c==='KeyR')reload();else if(c==='KeyP')openSpawn();else if(c==='Delete'||c==='Backspace'&&e.shiftKey)deleteAimed();else if(c==='Escape'){closeSpawn();setAim(false)}
 else if(c==='Tab'&&!drive.on){e.preventDefault();setWeapon((G.weapon+1)%WEAPONS.length)}}
/* souris : clic droit maintenu = viser ; clic gauche = attaquer (arme en main) — un glisser sans arme tourne la caméra comme avant */
let fireHeld=false,lmb=null;
addEventListener('mousedown',e=>{if(!G.started||G.mode!=='explore'||e.target.tagName!=='CANVAS'||G.touchT>performance.now()-800)return;
 if(e.button===2&&canAim()){setAim(true);e.preventDefault()}
 else if(e.button===0&&(G.aim||G.fp)&&!drive.on){fireHeld=true;attack()}
 else if(e.button===0)lmb={x:e.clientX,y:e.clientY,t:performance.now()}});
addEventListener('touchstart',()=>{G.touchT=performance.now()},{passive:true});
addEventListener('mouseup',e=>{if(e.button===2&&G.aim)setAim(false);if(e.button===0){fireHeld=false;
  // clic bref sans viser : on attaque si une arme est en main (sinon la marche au clic garde la main)
  if(lmb&&!G.aim&&!G.fp&&G.weapon>0&&Math.hypot(e.clientX-lmb.x,e.clientY-lmb.y)<6&&performance.now()-lmb.t<400&&e.target.tagName==='CANVAS')attack();lmb=null}});
addEventListener('mousemove',e=>{if(!G.aim)return;const k=.0032*(camera.fov/50);G.aimYaw-=(e.movementX||0)*k;G.aimPitch=clamp(G.aimPitch-(e.movementY||0)*k,-1.1,1.1)});
addEventListener('blur',()=>{fireHeld=false;setAim(false)});

/* ======================= Boucle ======================= */
let hudT=0,barT=0,started=false;
export function updGta(dt){if(!G.player)return;if(!started){started=true;G.startT=performance.now();G.weapon=0;G.aim=false;G.aimYaw=0;G.aimPitch=0;G.armed=()=>G.weapon>0&&G.mode==='explore';G.heistCD={};G.ui.cash=hud;gtaReady();for(const o of S.props||[])addProp(o.k,o.x,o.z,o.yaw,false);G.rampY=rampY;G.solid=solidAt;hud();bar()}
 st.cd=Math.max(0,st.cd-dt);st.bloom=Math.max(0,st.bloom-dt*2.2);st.hitT-=dt;st.killT-=dt;
 if(st.reload>0){st.reload-=dt;if(st.reload<=0){const w=WEAPONS[st.rlW];if(w)ammo[w.id]=w.mag;bar()}}
 if(fireHeld&&WEAPONS[G.weapon].auto&&st.cd<=0&&(G.aim||G.fp))attack();
 aimCamera(dt);xhair();if((barT+=dt)>.25){barT=0;bar()}updRags(dt);updProps(dt);updPolice(dt);updHeist(dt);if(st.hp<100&&!st.stars&&!st.dead)st.hp=Math.min(100,st.hp+dt*2);
 if((hudT+=dt)>.5){hudT=0;hud()}}
export function gtaPlayer(dt){const P=G.player;if(P&&(P.rag||P.getUp>0)){if(!rags.has(P))P.update(dt);return true}return false}
export function gtaCarHit(v,st_,car){const o=car?.o?.st;if(o&&v>2){o.vx+=st_.vx*.35;o.vz+=st_.vz*.35;damage(o,0,0,0,0,v/12);if(st.stars)crime(Math.min(5,st.stars+(v>8?1:0)))}}
export const gtaState=st;
