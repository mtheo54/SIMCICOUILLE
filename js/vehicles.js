/* vehicles.js — véhicules réalistes (33 modèles CC0 de mint.gg, à l'échelle réelle) et conduite physique.
   Chaque rôle du serveur a son garage (les rôles supérieurs ont aussi accès aux véhicules des rôles en dessous) ;
   les véhicules de service (taxi, bus, camion, ambulance, pompiers…) sont ouverts à tous.
   Physique : modèle « bicyclette » — puissance et couple limités par l'adhérence, traînée aérodynamique calée sur
   la vitesse de pointe réelle, résistance au roulement, freinage, frein à main (dérive), pente, transfert de charge
   (tangage / roulis), suspension qui suit le relief des quatre roues, boîte automatique, son de moteur synthétisé. */
import * as THREE from '../vendor/three.module.min.js';
import {scene,Q,sky_} from './render.js';
import {geoFrom,texture} from './mint.js';
import {clamp,lerp,angDiff} from './util.js';

export const ROLE_RANK={new:0,hab:1,modo:2,admin:3,fond:4};
export const ROLE_GARAGE={fond:'Garage du fondateur',admin:'Garage des admins',modo:'Véhicules de la modération',hab:'Voitures des habitants',new:'Voitures des nouveaux',tr:'Véhicules de service'};
/* caractéristiques réelles approchées : masse (kg), puissance (kW), vitesse de pointe (km/h), adhérence, braquage (°),
   moteur (cylindres ; 0 = électrique ; d = diesel), cabine avancée (bus, camions) */
const SPEC={
 'black-stretch-limousine':[2900,300,210,.9,28,8],'supercar-with-scissor-doors':[1450,566,340,1.18,32,10],'electric-hypercar':[1950,1400,350,1.22,32,0],
 'luxury-convertible':[2500,420,250,1,32,12],'black-luxury-car':[2200,400,250,1,32,8],'grand-tourer-coupe':[1750,430,310,1.08,32,8],
 'armored-black-suv':[4300,330,170,.85,30,8,'d'],'black-sports-car':[1520,370,290,1.12,33,8],'european-police-car':[1550,165,225,1,33,4],
 'police-suv':[2250,300,210,.95,32,6],'unmarked-police-sedan':[1850,280,240,1,32,8],'police-van':[2900,130,155,.85,30,4,'d'],
 'realistic-modern-car':[1500,140,215,.97,34,4],'blue-hatchback-car':[1250,92,185,.97,35,4],'white-suv':[2000,185,205,.92,33,4],
 'blue-pickup-truck':[2600,290,180,.88,31,8],'gray-station-wagon':[1600,140,215,.96,34,4],'minivan':[1950,135,190,.9,33,4],
 'red-sedan-car':[1500,120,205,.96,34,4],'yellow-city-car':[650,20,90,.85,36,0],'japanese-kei-car':[850,47,130,.85,36,3],
 'classic-mini-city-car':[650,40,140,.95,36,4],'1990s-compact-hatchback':[950,55,165,.92,35,4],'vintage-round-economy-car':[820,30,115,.8,35,4],
 'yellow-taxi-cab':[1550,140,205,.96,34,4],'city-transit-bus':[12500,220,90,.78,40,6,'d',1],'white-delivery-van':[2700,120,160,.86,34,4,'d',.5],
 'white-box-truck':[7500,180,110,.78,38,6,'d',1],'red-paramedic-ambulance':[3800,160,145,.84,34,8,'d',.6],'red-fire-truck':[15000,330,110,.76,38,6,'d',1],
 'silver-sedan-car':[1500,130,210,.96,34,4],'black-sedan-car':[1550,150,215,.96,34,4],'white-car':[1450,120,205,.96,34,4]};

export const VEH=[];export const VEHB=new Map();
export async function loadVehIndex(){try{const j=await (await fetch('assets/veh/index.json')).json();
 for(const m of j){const s=SPEC[m.slug]||[1500,120,200,.95,34,4];const [mass,kw,vmax,mu,steer,cyl,fuel,cab]=s;
  const v=vmax/3.6,P=kw*1000,Crr=.012,g=9.81;
  const o={...m,mass,P,vmax:v,mu,steer:steer*Math.PI/180,cyl,diesel:fuel==='d',ev:!cyl,cab:cab||0,wb:m.l*.6,
   CdA:Math.max(.3,(P*.92-Crr*mass*g*v)*2/(1.2*v*v*v)),gears:cyl?(mass>5000?[.2,.36,.52,.7,.86,1]:[.2,.34,.5,.66,.82,1]):[1],red:cyl?(fuel==='d'?3800:cyl>=8?7000:6500):16000};
  VEH.push(o);VEHB.set(m.slug,o)}}catch(e){console.warn('Véhicules indisponibles',e)}}
/* véhicules accessibles à un rôle */
export function garageFor(role){const r=ROLE_RANK[role]??0;return VEH.filter(v=>v.role==='tr'||(ROLE_RANK[v.role]??0)<=r)}
export function defaultVeh(role){const own=VEH.filter(v=>v.role===role);return (own[0]||VEH.find(v=>v.role==='hab')||VEH[0])?.slug}

/* ----- modèles (géométrie + matériau PBR), chargés à la demande ----- */
const done=new Map(),pending=new Map();
export const vehNow=s=>done.get(s)||null;
export function vehModel(slug){if(done.has(slug))return Promise.resolve(done.get(slug));if(pending.has(slug))return pending.get(slug);
 const rich=Q.tier==='haute'||Q.tier==='equilibre',base='assets/veh/'+slug,info=VEHB.get(slug);
 const p=Promise.all([fetch(base+'.json').then(r=>r.json()),texture(base+'.col.webp',true)]).then(async([j,map])=>{
  const [mr,nrm]=await Promise.all([rich&&j.mr?texture(j.mr):null,rich&&j.nrm?texture(j.nrm):null]);const geo=await geoFrom(j);
  if(info?.flip)geo.rotateY(Math.PI);
  const mat=new THREE.MeshStandardMaterial({map,normalMap:nrm,normalScale:new THREE.Vector2(1,-1),roughnessMap:mr,metalnessMap:mr,roughness:mr?1:.5,metalness:mr?1:.3,envMapIntensity:1.2});
  const o={geo,mat};done.set(slug,o);pending.delete(slug);return o}).catch(e=>{console.warn('Véhicule',slug,e);pending.delete(slug);return null});
 pending.set(slug,p);return p}

/* ----- feux : halos additifs (phares, feux stop, gyrophares) ----- */
let glowT=null;function glowTex(){if(glowT)return glowT;const c=document.createElement('canvas');c.width=c.height=64;const x=c.getContext('2d'),g=x.createRadialGradient(32,32,0,32,32,32);
 g.addColorStop(0,'rgba(255,255,255,1)');g.addColorStop(.25,'rgba(255,255,255,.7)');g.addColorStop(1,'rgba(255,255,255,0)');x.fillStyle=g;x.fillRect(0,0,64,64);return glowT=new THREE.CanvasTexture(c)}
function halo(col,s){const m=new THREE.Sprite(new THREE.SpriteMaterial({map:glowTex(),color:col,blending:THREE.AdditiveBlending,depthWrite:false,transparent:true}));m.scale.setScalar(s);return m}

/* ----- véhicule du joueur ----- */
export function spawnVehicle(slug,x,y,z,yaw){const info=VEHB.get(slug)||VEH[0];const g=new THREE.Group(),body=new THREE.Group();g.add(body);scene.add(g);
 const st={slug:info.slug,info,g,body,x,y,z,yaw,vx:0,vz:0,vy:0,yr:0,steer:0,thr:0,brk:0,rpm:900,gear:1,pitch:0,roll:0,bp:0,br:0,slip:0,air:false,hit:0,lights:[],cam:{yaw,mode:'chase',look:0,pos:null}};
 vehModel(info.slug).then(m=>{if(!m||!g.parent)return;const o=new THREE.Mesh(m.geo,m.mat);o.castShadow=true;o.receiveShadow=true;body.add(o)});
 const {w,h,l}=info,hy=clamp(h*.42,.6,1.05),by=clamp(h*.5,.75,1.3);
 st.head=[1,-1].map(s=>{const o=halo(0xfff4d8,.55);o.position.set(s*w*.33,hy,l/2-.05);body.add(o);return o});
 st.tail=[1,-1].map(s=>{const o=halo(0xff2a1a,.45);o.position.set(s*w*.36,by,-l/2+.05);body.add(o);return o});
 st.rev=halo(0xffffff,.35);st.rev.position.set(0,by-.1,-l/2+.04);body.add(st.rev);
 if(/police|ambulance|fire/.test(info.slug)){st.beacon=[[1,0xff2020],[-1,0x2050ff]].map(([s,c])=>{const o=halo(c,.9);o.position.set(s*w*.22,h+.05,info.cab?l*.32:-.1);body.add(o);return o})}
 // phare réel pour la nuit (un seul projecteur, sans ombre)
 st.spot=new THREE.SpotLight(0xfff0d0,0,90,.48,.55,1.3);st.spot.position.set(0,hy,l/2);st.spot.target.position.set(0,-1.5,l/2+20);body.add(st.spot,st.spot.target);
 // tableau de bord et volant (vue conducteur)
 const dash=new THREE.Group();dash.visible=false;body.add(dash);st.dash=dash;const ey=eyeOf(info),dm=new THREE.MeshStandardMaterial({color:0x1d1f24,roughness:.85});
 const dz=st.cabZ=info.cab?l*(.5-.13-.25*info.cab*0):-l*.03;const sx=w*.2;st.seat=new THREE.Vector3(sx,ey,info.cab?l/2-1.35:dz);
 const db=new THREE.Mesh(new THREE.BoxGeometry(w*.86,.3,.55),dm);db.position.set(0,ey-.5,st.seat.z+.95);dash.add(db);
 const wheel=new THREE.Mesh(new THREE.TorusGeometry(.19,.025,8,28),new THREE.MeshStandardMaterial({color:0x111111,roughness:.6}));const wg=new THREE.Group();wg.position.set(sx,ey-.36,st.seat.z+.55);wg.rotation.x=-.45;wg.add(wheel);
 const sp=new THREE.Mesh(new THREE.BoxGeometry(.36,.03,.02),wheel.material);wheel.add(sp);dash.add(wg);st.wheel=wheel;
 // habitacle : pavillon et montants de pare-brise (les modèles n'ont pas d'intérieur visible depuis la place du conducteur)
 const roof=new THREE.Mesh(new THREE.BoxGeometry(w*.86,.05,1.6),new THREE.MeshStandardMaterial({color:0x2a2c31,roughness:.95}));roof.position.set(0,Math.min(h-.08,ey+.42),st.seat.z-.15);dash.add(roof);
 for(const sd of [1,-1]){const a=new THREE.Vector3(sd*w*.44,ey-.32,st.seat.z+.95),b=new THREE.Vector3(sd*w*.41,roof.position.y,st.seat.z+.62),L=a.distanceTo(b);
  const pl=new THREE.Mesh(new THREE.BoxGeometry(.07,L,.09),dm);pl.position.copy(a).add(b).multiplyScalar(.5);pl.lookAt(b);pl.rotateX(Math.PI/2);dash.add(pl)}
 g.position.set(x,y,z);g.rotation.y=yaw;return st}
const eyeOf=i=>i.cab?Math.min(i.h-.55,2.3):clamp(i.h*.76,1.05,1.75);
export function removeVehicle(st){if(st?.g.parent)st.g.parent.remove(st.g);stopAudio()}

/* entrées : thr 0..1, brk 0..1 (frein / marche arrière), st -1..1, hb frein à main */
const G9=9.81,_f=new THREE.Vector3();
export function stepVehicle(st,inp,dt,env){const I=st.info;let rem=dt;while(rem>1e-4){const h=Math.min(rem,1/120);step(st,I,inp,h,env);rem-=h}
 // pose : suspension qui suit les 4 roues + tangage / roulis dus aux accélérations
 const c=Math.cos(st.yaw),s=Math.sin(st.yaw),hl=I.l*.36,hw=I.w*.4,P=(fx,lx)=>env.groundY(st.x+s*fx+c*lx,st.z+c*fx-s*lx);
 const fl=P(hl,hw),fr=P(hl,-hw),rl=P(-hl,hw),rr=P(-hl,-hw);const tp=Math.atan2((fl+fr)-(rl+rr),4*hl),tr=Math.atan2((fl+rl)-(fr+rr),4*hw);
 st.pitch=lerp(st.pitch,tp,Math.min(1,dt*12));st.roll=lerp(st.roll,tr,Math.min(1,dt*12));
 st.g.position.set(st.x,st.y,st.z);st.g.rotation.set(0,st.yaw,0);st.body.rotation.set(-st.pitch+st.bp,0,st.roll+st.br,'YXZ');
 // feux
 const night=sky_.lamp>.15,on=night||st.lightsOn;for(const o of st.head)o.material.opacity=on?1:.0;st.spot.intensity=on&&Q.tier!=='mini'?1200:0;const inCab=st.cam.mode==='driver'||st.cam.mode==='hood';for(const o of st.head)o.visible=!inCab;
 for(const o of st.tail)o.material.opacity=st.brk>.05&&st.fwd>-.5?1:on?.45:0;st.rev.material.opacity=st.fwd<-.3&&st.brk>.05?1:0;
 if(st.beacon){const t=performance.now()/1000,a=st.siren?1:0;st.beacon.forEach((o,k)=>o.material.opacity=a*(Math.sin(t*14+k*Math.PI)>0?1:.1))}
 st.wheel.rotation.z=-st.steer*7;audio(st,dt)}

function step(st,I,inp,dt,env){const c=Math.cos(st.yaw),s=Math.sin(st.yaw);
 // vitesses dans le repère du véhicule
 let vf=st.vx*s+st.vz*c,vl=st.vx*c-st.vz*s;st.fwd=vf;
 const m=I.mass,mu=I.mu*(st.surf||1),spd=Math.abs(vf);
 // direction : braquage plus doux à haute vitesse, retour au centre
 const maxSt=I.steer/(1+Math.pow(spd/22,1.6)*.9),tgt=inp.st*maxSt,rate=(inp.st?1.6:2.6)*I.steer;st.steer+=clamp(tgt-st.steer,-rate*dt,rate*dt);
 // marche avant / arrière : S freine puis recule une fois arrêté
 let thr=inp.thr,brk=inp.brk,rev=false;if(brk>0&&vf<1.2&&!thr){rev=true;thr=brk;brk=0}if(thr>0&&vf<-1.2&&!rev){brk=thr;thr=0}
 st.thr=thr;st.brk=brk||inp.hb?Math.max(brk,inp.hb?.6:0):0;
 // moteur : puissance / vitesse, limitée par l'adhérence des roues motrices (~ 55 % du poids) et par le régime
 const maxF=mu*m*G9*.55,gearTop=I.vmax*I.gears[st.gear-1];let Fe=0;
 if(thr>0){const v=Math.max(spd,2.5);Fe=Math.min(I.P/v,maxF)*thr;if(rev){Fe=-Fe*.6;if(vf<-7)Fe=0}if(!rev&&I.cyl&&spd>gearTop*1.02&&st.gear===I.gears.length)Fe=0}
 const Fd=-.5*1.2*I.CdA*vf*Math.abs(vf),Fr=-Math.sign(vf)*Math.min(spd*4,1)*.012*m*G9;
 // pente
 const Fs=-m*G9*Math.sin(st.pitch);
 let a=(Fe+Fd+Fr+Fs)/m;
 // freins (≈ adhérence totale) et frein à main
 const bF=brk*mu*G9*.95+(inp.hb?mu*G9*.35:0);if(bF>0){const dv=bF*dt;if(Math.abs(vf+a*dt)<=dv){vf=0;a=0}else a-=Math.sign(vf)*bF}
 if(st.air)a=0;vf+=a*dt;
 // maintien à l'arrêt (frein de parking automatique) : pas de glissade en pente sans accélérer
 if(!thr&&!inp.hb&&Math.abs(vf)<.5&&Math.abs(st.pitch)<.35){vf=0;if(!brk)st.brk=0}
 // virage : vitesse de lacet du modèle bicyclette, limitée par l'adhérence latérale
 const latG=mu*G9*(inp.hb?.45:1);let yrT=vf*Math.tan(st.steer)/I.wb;const yrMax=latG/Math.max(spd,1)*1.08;if(!inp.hb)yrT=clamp(yrT,-yrMax,yrMax);else yrT*=1.35;
 st.yr+=(yrT-st.yr)*Math.min(1,dt*(st.air?0:7));st.yaw+=st.yr*dt;
 // dérive : la vitesse latérale est absorbée par les pneus, au plus de « latG » m/s² (au-delà on glisse)
 const dl=latG*dt*(st.air?0:1);st.slip=Math.abs(vl);vl=Math.abs(vl)<=dl?0:vl-Math.sign(vl)*dl;
 // accélérations ressenties -> caisse qui plonge / se cabre / prend du roulis
 const along=a,lat=vf*st.yr;st.bp=lerp(st.bp,clamp(-along*.006,-.04,.05),Math.min(1,dt*6));st.br=lerp(st.br,clamp(lat*.008,-.06,.06),Math.min(1,dt*6));
 // retour en coordonnées monde
 const c2=Math.cos(st.yaw),s2=Math.sin(st.yaw);st.vx=s2*vf+c2*vl;st.vz=c2*vf-s2*vl;
 // déplacement + collisions (coins avant / arrière)
 const nx=st.x+st.vx*dt,nz=st.z+st.vz*dt,hl=I.l*.45,hw=I.w*.42,dir=vf>=0?1:-1;
 const hitAt=(x,z)=>env.blocked(x+s2*hl*dir+c2*hw,z+c2*hl*dir-s2*hw,.15)||env.blocked(x+s2*hl*dir-c2*hw,z+c2*hl*dir+s2*hw,.15)||env.blocked(x+s2*hl*dir,z+c2*hl*dir,.2)||env.hitCar?.(x,z,st);
 if(!hitAt(nx,nz)){st.x=nx;st.z=nz}else{const imp=Math.abs(vf);st.hit=Math.max(st.hit,imp);st.vx*=-.25;st.vz*=-.25;st.yr*=.3;if(imp>3)env.onHit?.(imp)}
 // hauteur : suspension (suit le sol) ou chute libre (sauts sur les bosses)
 const gy=env.groundY(st.x,st.z);if(st.y>gy+.08&&st.vy<=0||st.air){st.vy-=G9*dt;st.y+=st.vy*dt;st.air=st.y>gy+.02;if(!st.air){st.y=gy;st.vy=0}}
 else{const ny=lerp(st.y,gy,Math.min(1,dt*22));st.vy=(ny-st.y)/dt*.6;st.y=ny;st.air=false}
 // boîte automatique
 if(I.cyl){const n=I.gears.length;if(st.gear<n&&spd>I.vmax*I.gears[st.gear-1]*.93)st.gear++;else if(st.gear>1&&spd<I.vmax*I.gears[st.gear-2]*.62)st.gear--;
  const lo=st.gear>1?I.vmax*I.gears[st.gear-2]*.5:0,top=I.vmax*I.gears[st.gear-1];const r=900+(I.red-900)*clamp((spd-lo*.3)/(top-lo*.3||1),0,1);st.rpm=lerp(st.rpm,thr>0&&spd<2?2000+thr*1500:r,Math.min(1,dt*8))}
 else st.rpm=spd/I.vmax*I.red}

/* ----- caméras : poursuite (douce), poursuite lointaine, capot, conducteur ----- */
export const CAMS=['chase','far','driver','hood'];
const _t=new THREE.Vector3(),_p=new THREE.Vector3();
export function vehCamera(st,cam,dt,controls){const I=st.info,c=st.cam;
 // le regard suit le cap avec du retard (ressenti de vitesse), un glisser à la souris permet de regarder autour
 const spd=Math.hypot(st.vx,st.vz),drift=Math.atan2(st.vx,st.vz);const ref=spd>2&&c.mode!=='driver'&&c.mode!=='hood'?st.yaw+clamp(angDiff(drift,st.yaw),-.5,.5)*.5:st.yaw;
 c.yaw+=angDiff(ref,c.yaw)*Math.min(1,dt*(c.mode==='driver'||c.mode==='hood'?20:3.2));if(!c.drag)c.look*=Math.pow(.3,dt);
 const yaw=c.yaw+c.look,s=Math.sin(yaw),co=Math.cos(yaw);
 if(c.mode==='driver'||c.mode==='hood'){st.dash.visible=c.mode==='driver';const loc=c.mode==='driver'?st.seat.clone():new THREE.Vector3(0,I.h+.12,I.cab?I.l*.3:I.l*.12);
  st.body.updateMatrixWorld(true);loc.applyMatrix4(st.body.matrixWorld);cam.position.copy(loc);
  _t.set(Math.sin(c.look),-.07+(c.pitch||0),Math.cos(c.look)).transformDirection(st.body.matrixWorld);cam.up.set(0,1,0);cam.lookAt(_t.add(loc));
  const sh=Math.min(.03,st.slip*.004)+(st.hit>0?.02:0);if(sh)cam.position.addScalar((Math.random()-.5)*sh);cam.fov=lerp(cam.fov,72+spd*.12,Math.min(1,dt*3));cam.updateProjectionMatrix();
  controls.target.copy(cam.position).add(_t.sub(loc).setLength(.1));st.hit=Math.max(0,st.hit-dt*20);return}
 st.dash.visible=false;const far=c.mode==='far',D=(far?9:4.2)+I.l*(far?1.2:.95),H=(far?4.5:1.5)+I.h*(far?.9:.55);
 _p.set(st.x-s*D,st.y+H,st.z-co*D);
 if(!c.pos)c.pos=_p.clone();c.pos.lerp(_p,Math.min(1,dt*(far?4:6)));
 cam.position.copy(c.pos);const look=_t.set(st.x+s*I.l*.6,st.y+I.h*.75,st.z+co*I.l*.6);cam.lookAt(look);controls.target.copy(look);
 cam.fov=lerp(cam.fov,55+Math.min(18,spd*.22),Math.min(1,dt*2));cam.updateProjectionMatrix();st.hit=Math.max(0,st.hit-dt*20)}

/* ----- tableau de bord (HUD) ----- */
let hud=null;
export function hudShow(st){if(!hud){hud=document.createElement('div');hud.id='vhud';hud.innerHTML=`<div class="vh-name"></div><div class="vh-spd"><b>0</b><span>km/h</span></div><div class="vh-row"><div class="vh-gear">N</div><div class="vh-rpm"><i></i></div></div><div class="vh-help">Z/W gaz · S frein/arrière · Espace frein à main · C caméra · V vue conducteur · L phares${''}</div>`;
  const css=document.createElement('style');css.textContent=`#vhud{position:fixed;right:18px;bottom:18px;z-index:40;background:rgba(12,14,20,.72);color:#fff;border-radius:16px;padding:12px 16px;font:600 13px system-ui,sans-serif;min-width:190px;backdrop-filter:blur(6px);pointer-events:none;box-shadow:0 6px 24px rgba(0,0,0,.35)}
#vhud .vh-name{opacity:.75;font-size:12px;margin-bottom:2px}#vhud .vh-spd b{font-size:44px;font-variant-numeric:tabular-nums;line-height:1}#vhud .vh-spd span{margin-left:6px;opacity:.7}
#vhud .vh-row{display:flex;gap:10px;align-items:center;margin-top:6px}#vhud .vh-gear{font-size:20px;width:26px;text-align:center;background:#ffffff1a;border-radius:6px}#vhud .vh-rpm{flex:1;height:8px;background:#ffffff22;border-radius:4px;overflow:hidden}
#vhud .vh-rpm i{display:block;height:100%;width:0;background:linear-gradient(90deg,#4ade80,#facc15 70%,#ef4444);transition:width .08s}#vhud .vh-help{margin-top:8px;font-weight:400;font-size:11px;opacity:.6;max-width:230px}
@media (max-width:700px){#vhud{bottom:auto;top:70px;right:8px;min-width:0;padding:8px 10px}#vhud .vh-spd b{font-size:30px}#vhud .vh-help{display:none}}`;document.head.append(css);document.body.append(hud)}
 hud.style.display=st?'':'none';if(!st)return;hud.querySelector('.vh-name').textContent=st.info.n;
 const kmh=Math.round(Math.hypot(st.vx,st.vz)*3.6);hud.querySelector('b').textContent=kmh;hud.querySelector('.vh-gear').textContent=st.fwd<-.5?'R':st.info.cyl?(kmh<1&&!st.thr?'N':st.gear):'D';
 hud.querySelector('.vh-rpm i').style.width=clamp(st.rpm/st.info.red*100,0,100)+'%'}

/* ----- son : moteur synthétisé (harmoniques de la fréquence d'allumage), crissement des pneus ----- */
let AC=null,A=null;export const vehAudio={vol:.5};
function initAudio(){try{AC=AC||new (window.AudioContext||window.webkitAudioContext)()}catch(e){return null}if(AC.state==='suspended')AC.resume();
 const out=AC.createGain();out.gain.value=0;out.connect(AC.destination);const lp=AC.createBiquadFilter();lp.type='lowpass';lp.Q.value=2;lp.connect(out);
 const o1=AC.createOscillator(),o2=AC.createOscillator(),o3=AC.createOscillator(),g1=AC.createGain(),g2=AC.createGain(),g3=AC.createGain();o1.type='sawtooth';o2.type='square';o3.type='sine';
 g1.gain.value=.5;g2.gain.value=.25;g3.gain.value=.6;o1.connect(g1).connect(lp);o2.connect(g2).connect(lp);o3.connect(g3).connect(lp);[o1,o2,o3].forEach(o=>o.start());
 const nb=AC.createBuffer(1,AC.sampleRate,AC.sampleRate),d=nb.getChannelData(0);for(let i=0;i<d.length;i++)d[i]=Math.random()*2-1;const ns=AC.createBufferSource();ns.buffer=nb;ns.loop=true;
 const bp=AC.createBiquadFilter();bp.type='bandpass';bp.frequency.value=1800;bp.Q.value=3;const ng=AC.createGain();ng.gain.value=0;ns.connect(bp).connect(ng).connect(AC.destination);ns.start();
 const wn=AC.createBufferSource();wn.buffer=nb;wn.loop=true;const wf=AC.createBiquadFilter();wf.type='lowpass';wf.frequency.value=500;const wg=AC.createGain();wg.gain.value=0;wn.connect(wf).connect(wg).connect(AC.destination);wn.start();
 return A={out,lp,o1,o2,o3,ng,wg,nodes:[o1,o2,o3,ns,wn]}}
function audio(st,dt){if(vehAudio.vol<=0){if(A)A.out.gain.value=0;return}if(!A&&!initAudio())return;const I=st.info,t=AC.currentTime,spd=Math.hypot(st.vx,st.vz),v=vehAudio.vol;
 if(I.ev){const f=60+spd*18;A.o1.frequency.setTargetAtTime(f*2,t,.05);A.o2.frequency.setTargetAtTime(f*3.01,t,.05);A.o3.frequency.setTargetAtTime(f,t,.05);A.lp.frequency.setTargetAtTime(900+spd*40,t,.05);
  A.out.gain.setTargetAtTime(v*(.02+st.thr*.05+Math.min(.04,spd*.001)),t,.05)}
 else{const f=st.rpm/60*I.cyl/2*(I.diesel?.9:1);A.o1.frequency.setTargetAtTime(f,t,.03);A.o2.frequency.setTargetAtTime(f*.5,t,.03);A.o3.frequency.setTargetAtTime(f*.25,t,.03);
  A.lp.frequency.setTargetAtTime((I.diesel?250:380)+st.thr*(I.cyl>=8?1800:1100)+st.rpm*.08,t,.04);A.out.gain.setTargetAtTime(v*(.045+st.thr*.09)*(I.mass>5000?1.3:1),t,.05)}
 A.ng.gain.setTargetAtTime(v*clamp((st.slip-2.5)*.03,0,.18)*(st.air?0:1),t,.05);A.wg.gain.setTargetAtTime(v*Math.min(.12,spd*spd*.00006),t,.1)}
export function stopAudio(){if(A){A.out.gain.value=0;A.ng.gain.value=0;A.wg.gain.value=0}}

/* ----- garage : choix du véhicule selon le rôle ----- */
export function openGarage(role,cur,onPick){document.getElementById('vgar')?.remove();const ok=new Set(garageFor(role).map(v=>v.slug));
 const el=document.createElement('div');el.id='vgar';const groups=['fond','admin','modo','hab','new','tr'];
 el.innerHTML=`<div class="vg-box"><div class="vg-top"><b>Garage</b><span>Ton rôle donne accès à ses véhicules et à ceux des rôles en dessous. Véhicules de service ouverts à tous.</span><button class="vg-x" aria-label="Fermer">✕</button></div>
 ${groups.map(g=>{const L=VEH.filter(v=>v.role===g);if(!L.length)return'';return`<h4>${ROLE_GARAGE[g]}</h4><div class="vg-grid">${L.map(v=>`<button class="vg-c${v.slug===cur?' on':''}" data-s="${v.slug}" ${ok.has(v.slug)?'':'disabled'}>
  <img src="${v.th}" alt=""><b>${v.n}</b><small>${Math.round(v.vmax*3.6)} km/h · ${Math.round(v.P/1000*1.36)} ch · ${v.l.toFixed(1)} m${ok.has(v.slug)?'':' · 🔒'}</small></button>`).join('')}</div>`}).join('')}</div>`;
 const css=document.getElementById('vgarcss')||Object.assign(document.createElement('style'),{id:'vgarcss',textContent:`#vgar{position:fixed;inset:0;z-index:60;background:rgba(6,8,14,.55);display:flex;align-items:center;justify-content:center;backdrop-filter:blur(4px)}
#vgar .vg-box{background:#151821;color:#eef;border-radius:18px;padding:16px 18px;width:min(940px,94vw);max-height:88vh;overflow:auto;font:14px system-ui,sans-serif;box-shadow:0 20px 60px rgba(0,0,0,.5)}
#vgar .vg-top{display:flex;gap:12px;align-items:baseline;position:sticky;top:-16px;background:#151821;padding:4px 0 8px;z-index:1}#vgar .vg-top b{font-size:20px}#vgar .vg-top span{opacity:.6;font-size:12px;flex:1}
#vgar .vg-x{background:#ffffff14;color:#fff;border:0;border-radius:10px;width:34px;height:34px;font-size:16px;cursor:pointer}#vgar h4{margin:12px 0 6px;font-size:13px;opacity:.75;text-transform:uppercase;letter-spacing:.05em}
#vgar .vg-grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(150px,1fr));gap:8px}#vgar .vg-c{background:#1f2330;border:2px solid transparent;border-radius:12px;padding:6px;color:#eef;text-align:left;cursor:pointer;display:flex;flex-direction:column;gap:2px}
#vgar .vg-c img{width:100%;aspect-ratio:1.6;object-fit:cover;border-radius:8px;background:#fff}#vgar .vg-c small{opacity:.6;font-size:11px}#vgar .vg-c.on{border-color:#5b9dff}#vgar .vg-c:hover:not(:disabled){background:#283045}#vgar .vg-c:disabled{opacity:.38;cursor:not-allowed}`});
 document.head.append(css);document.body.append(el);const close=()=>el.remove();el.querySelector('.vg-x').onclick=close;el.onclick=e=>{if(e.target===el)close()};
 el.querySelectorAll('.vg-c').forEach(b=>b.onclick=()=>{close();onPick(b.dataset.s)})}
