/* vehicles.js — véhicules réalistes (33 modèles CC0 de mint.gg, à l'échelle réelle) et conduite physique.
   Chaque rôle du serveur a son garage (les rôles supérieurs ont aussi accès aux véhicules des rôles en dessous) ;
   les véhicules de service (taxi, bus, camion, ambulance, pompiers…) sont ouverts à tous.
   Physique : modèle « bicyclette » — puissance et couple limités par l'adhérence, traînée aérodynamique calée sur
   la vitesse de pointe réelle, résistance au roulement, freinage, frein à main (dérive), pente, transfert de charge
   (tangage / roulis), suspension qui suit le relief des quatre roues, boîte automatique, son de moteur synthétisé.
   Roues séparées du modèle (rotation, braquage), habitacle détaillé, carrosserie déformable, préparation (atelier), nitro. */
import * as THREE from '../vendor/three.module.min.js';
import {scene,Q,sky_} from './render.js';
import {carModel,carSpec,paintMat,matsFor,carMats} from './carmodel.js';
import {clamp,lerp,angDiff} from './util.js';
import {EngineSound} from './sfx.js';
import {emit} from './fx.js';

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
  const cs=carSpec(m.slug);m.l=cs.l;m.w=cs.w;m.h=cs.h;
  const o={...m,mass,P,vmax:v,mu,steer:steer*Math.PI/180,cyl,diesel:fuel==='d',ev:!cyl,cab:cab||0,wb:m.l*.6,
   CdA:Math.max(.3,(P*.92-Crr*mass*g*v)*2/(1.2*v*v*v)),gears:cyl?(mass>5000?[.2,.36,.52,.7,.86,1]:[.2,.34,.5,.66,.82,1]):[1],red:cyl?(fuel==='d'?3800:cyl>=8?7000:6500):16000};
  VEH.push(o);VEHB.set(m.slug,o)}}catch(e){console.warn('Véhicules indisponibles',e)}}
/* véhicules accessibles à un rôle */
export function garageFor(role){const r=ROLE_RANK[role]??0;return VEH.filter(v=>v.role==='tr'||(ROLE_RANK[v.role]??0)<=r)}
export function defaultVeh(role){const own=VEH.filter(v=>v.role===role);return (own[0]||VEH.find(v=>v.role==='hab')||VEH[0])?.slug}

/* ----- modèles : carrosserie + roues séparées (détectées dans le maillage), chargés à la demande ----- */
const done=new Map(),pending=new Map();
export const vehNow=s=>done.get(s)||null;
export function vehModel(slug){if(done.has(slug))return Promise.resolve(done.get(slug));
 try{const c=carModel(slug,1);const o={geo:c.inst.geo,mat:c.inst.mats,car:c};done.set(slug,o);return Promise.resolve(o)}catch(e){console.warn('Véhicule',slug,e);return Promise.resolve(null)}}
/* ----- feux : halos additifs (phares, feux stop, gyrophares) ----- */
let glowT=null;function glowTex(){if(glowT)return glowT;const c=document.createElement('canvas');c.width=c.height=64;const x=c.getContext('2d'),g=x.createRadialGradient(32,32,0,32,32,32);
 g.addColorStop(0,'rgba(255,255,255,1)');g.addColorStop(.25,'rgba(255,255,255,.7)');g.addColorStop(1,'rgba(255,255,255,0)');x.fillStyle=g;x.fillRect(0,0,64,64);return glowT=new THREE.CanvasTexture(c)}
function halo(col,s){const m=new THREE.Sprite(new THREE.SpriteMaterial({map:glowTex(),color:col,blending:THREE.AdditiveBlending,depthWrite:false,transparent:true}));m.scale.setScalar(s);return m}

/* ----- préparation (atelier) ----- */
export const TUNE={
 eng:{n:'Moteur',lv:['Origine','Stage 1 (+18 %)','Stage 2 (+35 %)','Stage 3 (+55 %)'],cost:[0,1500,4000,9000],v:[0,.18,.35,.55]},
 turbo:{n:'Turbo',lv:['Sans','Turbo (+12 %)'],cost:[0,3500],v:[0,.12]},
 brk:{n:'Freins',lv:['Origine','Sport (+20 %)','Course (+40 %)'],cost:[0,1000,3000],v:[0,.2,.4]},
 tyre:{n:'Pneus',lv:['Origine','Sport (+7 % d’adhérence)','Semi-slicks (+14 %)'],cost:[0,1200,3500],v:[0,.07,.14]},
 sus:{n:'Suspension',lv:['Origine','Sport (−4 cm)','Course (−8 cm)'],cost:[0,800,2000],v:[0,.04,.08]},
 armor:{n:'Blindage',lv:['Aucun','Renforcé (−40 % de dégâts)','Blindé (−70 %)'],cost:[0,2500,7000],v:[1,.6,.3]},
 nos:{n:'Nitro',lv:['Sans','Nitro (touche N)'],cost:[0,5000],v:[0,1]}};
export const PAINT=[null,0xd22a2a,0x1f5fd0,0x1d9a4a,0xf2c230,0xf07a20,0x8a3fd0,0xf2f2f2,0x1a1a1a,0x9aa3ad,0xff5fa8,0x30c8d8];
export function tuneOf(S,slug){S.tune=S.tune||{};return S.tune[slug]||(S.tune[slug]={eng:0,turbo:0,brk:0,tyre:0,sus:0,armor:0,nos:0,paint:0})}

/* ----- véhicule piloté ----- */
export function spawnVehicle(slug,x,y,z,yaw,tune={},look=null){const info=VEHB.get(slug)||VEH[0];const g=new THREE.Group(),body=new THREE.Group(),shell=new THREE.Group();g.add(body);body.add(shell);scene.add(g);
 const T={P:1+TUNE.eng.v[tune.eng||0]+TUNE.turbo.v[tune.turbo||0],brk:1+TUNE.brk.v[tune.brk||0],mu:1+TUNE.tyre.v[tune.tyre||0],low:TUNE.sus.v[tune.sus||0],armor:TUNE.armor.v[tune.armor||0],nos:!!tune.nos,paint:PAINT[tune.paint||0]};
 const st={em:{},slug:info.slug,info,T,g,body,shell,x,y,z,yaw,vx:0,vz:0,vy:0,yr:0,steer:0,thr:0,brk:0,rpm:900,gear:1,pitch:0,roll:0,pr:0,rr:0,bp:0,br:0,slip:0,air:false,hit:0,dmg:0,dead:false,nos:1,nosOn:false,spin:0,wheels:[],
  cam:{yaw,mode:'chase',look:0,pos:null,shake:0},snd:new EngineSound({...info,turbo:!!tune.turbo}),emitT:0};
 {const c=carModel(info.slug);const paint=T.paint?paintMat(info.slug,new THREE.Color(T.paint)):c.paint;const mats=matsFor(c.keys,info.slug,paint).map(m=>{const M=carMats();for(const k of ['tail','head','bred','bblue'])if(m===M[k])return st.em[k]||(st.em[k]=m.clone());return m});
  st.paintMat=paint;st.gm=suspOf(info,c.dims);const bg=c.geo.clone();st.orig=bg.attributes.position.array.slice();const o=new THREE.Mesh(bg,mats);o.castShadow=true;o.receiveShadow=true;shell.add(o);st.mesh=o;
  for(const w of c.wheels){const steer=new THREE.Group();steer.position.set(w.x,w.y,w.z);const sp=new THREE.Mesh(c.wheelGeo[w.s].geo,c.wheelMats);sp.castShadow=true;steer.add(sp);body.add(steer);st.wheels.push({...w,steer,sp,camber:0,base:w.y,comp:0})}}
 const {w,h,l}=info,hy=clamp(h*.42,.6,1.05),by=clamp(h*.5,.75,1.3);
 st.head=[1,-1].map(s=>{const o=halo(0xfff4d8,.55);o.position.set(s*w*.33,hy,l/2-.05);shell.add(o);return o});
 st.tail=[1,-1].map(s=>{const o=halo(0xff2a1a,.45);o.position.set(s*w*.36,by,-l/2+.05);shell.add(o);return o});
 st.rev=halo(0xffffff,.35);st.rev.position.set(0,by-.1,-l/2+.04);shell.add(st.rev);
 if(/police|ambulance|fire/.test(info.slug)){st.beacon=[[1,0xff2020],[-1,0x2050ff]].map(([s,c])=>{const o=halo(c,.9);o.position.set(s*w*.22,h+.05,info.cab?l*.32:-.1);shell.add(o);return o})}
 st.spot=new THREE.SpotLight(0xfff0d0,0,90,.48,.55,1.3);st.spot.position.set(0,hy,l/2);st.spot.target.position.set(0,-1.5,l/2+20);shell.add(st.spot,st.spot.target);
 st.exh=[[info.cyl>=8?-1:0,1],[1,1]].filter(([a])=>a!==0).map(([sd])=>new THREE.Vector3(sd*w*.3,clamp(h*.22,.3,.6),-l/2+.05));if(!st.exh.length)st.exh=[new THREE.Vector3(w*.3,.33,-l/2+.05)];
 buildCabin(st,look);if(st.hoodMat)st.hoodMat.color.copy(st.paintMat.color);st.yc=y+st.gm.s0*0+st.gm.hc;g.position.set(x,y,z);g.rotation.y=yaw;return st}
const eyeOf=i=>i.cab?Math.min(i.h-.55,2.3):clamp(i.h*.76,1.05,1.75);

/* ----- habitacle : planche de bord, compteurs animés, écran, volant avec mains, sièges, console, contre-portes, rétroviseur ----- */
function buildCabin(st,look){const I=st.info,{w,h,l}=I,dash=new THREE.Group();dash.visible=false;st.body.add(dash);st.dash=dash;const ey=eyeOf(I);
 const lux=['fond','admin'].includes(I.role),M=(c,r=.8,m=0)=>new THREE.MeshStandardMaterial({color:c,roughness:r,metalness:m}),B=(sx,sy,sz,mat,x,y,z,rx=0)=>{const o=new THREE.Mesh(new THREE.BoxGeometry(sx,sy,sz),mat);o.position.set(x,y,z);o.rotation.x=rx;dash.add(o);return o};
 const sx=w*.21,sz=I.cab?l/2-1.35:-l*.03;st.seat=new THREE.Vector3(sx,ey,sz);
 const plast=M(0x1e2126,.85),soft=M(lux?0x3b2a20:0x2a2d33,.9),leather=M(lux?0x5a3a26:0x2b2e34,.7),trim=M(lux?0x6b4a2a:0x3c4048,.5,lux?0:.6),chrome=M(0xbfc4ca,.25,1);
 // planche de bord + casquette des compteurs
 B(w*.9,.26,.55,plast,0,ey-.5,sz+.98);B(w*.9,.06,.42,soft,0,ey-.36,sz+.92,-.22);B(w*.88,.03,.06,trim,0,ey-.42,sz+.7);
 B(.42,.12,.16,plast,sx,ey-.27,sz+.86,-.3);
 // compteurs (texture dessinée en direct)
 const cv=document.createElement('canvas');cv.width=512;cv.height=192;const ct=new THREE.CanvasTexture(cv);ct.colorSpace=THREE.SRGBColorSpace;st.cluster={cv,ct,t:0};
 const cl=new THREE.Mesh(new THREE.PlaneGeometry(.38,.14),new THREE.MeshBasicMaterial({map:ct,toneMapped:false}));cl.position.set(sx,ey-.29,sz+.79);cl.rotation.set(-.35,Math.PI,0);dash.add(cl);
 // écran central
 const sc=document.createElement('canvas');sc.width=384;sc.height=240;const sx2=sc.getContext('2d');const gr=sx2.createLinearGradient(0,0,256,160);gr.addColorStop(0,'#0b2040');gr.addColorStop(1,'#123a5a');sx2.fillStyle=gr;sx2.fillRect(0,0,256,160);
 sx2.strokeStyle='#3fa9ff';sx2.lineWidth=3;sx2.beginPath();sx2.moveTo(20,140);sx2.bezierCurveTo(80,90,120,120,170,60);sx2.lineTo(236,30);sx2.stroke();sx2.fillStyle='#ffcc33';sx2.beginPath();sx2.arc(170,60,6,0,7);sx2.fill();sx2.fillStyle='#cfe8ff';sx2.font='bold 18px sans-serif';sx2.fillText('GPS · '+I.n,12,24);
 const sct=new THREE.CanvasTexture(sc);sct.colorSpace=THREE.SRGBColorSpace;st.gps={cv:sc,ct:sct};const scr=new THREE.Mesh(new THREE.PlaneGeometry(.26,.162),new THREE.MeshBasicMaterial({map:sct,toneMapped:false}));scr.position.set(0,ey-.33,sz+.84);scr.rotation.set(-.25,Math.PI,0);dash.add(scr);
 for(const s of [-1,1])B(.1,.05,.02,chrome,s*.06,ey-.44,sz+.74);
 // volant + colonne + mains
 const wg=new THREE.Group();wg.position.set(sx,ey-.36,sz+.56);wg.rotation.x=-.42;dash.add(wg);const wheel=new THREE.Group();wg.add(wheel);st.wheelG=wheel;
 wheel.add(new THREE.Mesh(new THREE.TorusGeometry(.185,.022,10,36),M(0x16181b,.55)));const hub=new THREE.Mesh(new THREE.CylinderGeometry(.06,.07,.05,20),plast);hub.rotation.x=Math.PI/2;wheel.add(hub);
 for(const a of [0,Math.PI,-Math.PI/2]){const sp=new THREE.Mesh(new THREE.BoxGeometry(.16,.03,.02),plast);sp.position.set(Math.cos(a)*.09,Math.sin(a)*.09,0);sp.rotation.z=a;wheel.add(sp)}
 const logo=new THREE.Mesh(new THREE.CircleGeometry(.025,16),chrome);logo.position.z=-.03;logo.rotation.y=Math.PI;wheel.add(logo);
 const col=new THREE.Mesh(new THREE.CylinderGeometry(.035,.045,.32,12),plast);col.rotation.x=Math.PI/2;col.position.z=.16;wg.add(col);
 const skin=new THREE.MeshStandardMaterial({color:look?.skin||0xd6a77a,roughness:.7}),sleeve=new THREE.MeshStandardMaterial({color:look?.topC||0x335577,roughness:.8});
 for(const s of [-1,1]){const hd=new THREE.Mesh(new THREE.SphereGeometry(.045,12,10),skin);hd.scale.set(1,1.25,.9);hd.position.set(s*.175,.04,-.02);wheel.add(hd);
  const arm=new THREE.Mesh(new THREE.CapsuleGeometry(.04,.36,4,10),sleeve);arm.position.set(s*.2,-.06,-.26);arm.rotation.x=1.2;arm.rotation.z=-s*.25;wg.add(arm)}
 // sièges conducteur et passager
 for(const x of [sx,-sx]){B(.5,.13,.52,leather,x,ey-.78,sz+.02);const bk=B(.5,.66,.13,leather,x,ey-.42,sz-.27,-.18);B(.27,.2,.11,leather,x,ey+.03,sz-.36,-.1);
  for(const k of [-1,1])B(.06,.58,.16,leather,x+k*.24,ey-.45,sz-.25,-.18)}
 // console centrale, levier, frein à main
 B(.24,.22,.75,plast,0,ey-.75,sz+.25);B(.2,.02,.5,trim,0,ey-.635,sz+.2);const lev=new THREE.Mesh(new THREE.CylinderGeometry(.012,.015,.14,8),plast);lev.position.set(0,ey-.56,sz+.38);dash.add(lev);
 const knob=new THREE.Mesh(new THREE.SphereGeometry(.03,12,10),chrome);knob.position.set(0,ey-.48,sz+.38);dash.add(knob);
 // contre-portes avec accoudoir et poignée
 for(const s of [-1,1]){B(.06,.5,1.6,soft,s*w*.45,ey-.62,sz+.1);B(.1,.04,.6,trim,s*w*.43,ey-.42,sz+.05);B(.03,.03,.12,chrome,s*w*.425,ey-.3,sz+.4)}
 // plancher, pavillon, montants, rétroviseur, pare-soleil
 B(w*.9,.03,2.2,M(0x18191c,1),0,ey-.98,sz+.3);const roofY=Math.min(h-.08,ey+.42);B(w*.86,.05,1.7,M(lux?0xd8d0c4:0x34363b,.95),0,roofY,sz-.1);
 for(const s of [1,-1]){const a=new THREE.Vector3(s*w*.44,ey-.32,sz+.95),b=new THREE.Vector3(s*w*.41,roofY,sz+.62),L=a.distanceTo(b);const pl=new THREE.Mesh(new THREE.BoxGeometry(.07,L,.09),plast);pl.position.copy(a).add(b).multiplyScalar(.5);pl.lookAt(b);pl.rotateX(Math.PI/2);dash.add(pl);
  B(.32,.015,.18,soft,s*w*.22,roofY-.04,sz+.6,.2)}
 // capot, montants de vitres et pare-brise (en vue conducteur on remplace la coque du modèle par cet habitacle complet)
 const belt=ey-.37,paint=new THREE.MeshStandardMaterial({color:st.T.paint||0x6a6e75,roughness:.35,metalness:.5});st.hoodMat=paint;
 if(!I.cab){const hl=l/2-.15-(sz+1.15);const hood=B(w*.9,.06,hl,paint,0,belt-.05,sz+1.15+hl/2,.06);}
 for(const s of [-1,1]){B(.06,.06,1.6,paint,s*w*.46,belt,sz+.1);B(.05,.05,1.5,plast,s*w*.43,roofY-.02,sz-.05)}
 const ws=new THREE.Mesh(new THREE.PlaneGeometry(w*.84,Math.max(.4,roofY-belt)/Math.cos(.6)),new THREE.MeshStandardMaterial({color:0x9fc2d8,transparent:true,opacity:.1,roughness:0,metalness:.8,depthWrite:false}));
 ws.position.set(0,(roofY+belt)/2,sz+.78);ws.rotation.set(.6,Math.PI,0);dash.add(ws);
 B(.24,.065,.025,plast,0,roofY-.12,sz+.66);const glass=new THREE.Mesh(new THREE.PlaneGeometry(.22,.055),new THREE.MeshStandardMaterial({color:0x8fa3b5,roughness:.05,metalness:1}));glass.position.set(0,roofY-.12,sz+.646);glass.rotation.y=Math.PI;dash.add(glass)}
function drawCluster(st){const c=st.cluster;if(!c)return;const x=c.cv.getContext('2d'),I=st.info,kmh=Math.hypot(st.vx,st.vz)*3.6;x.fillStyle='#07080a';x.fillRect(0,0,512,192);
 const dial=(cx,v,max,lab,red)=>{x.strokeStyle='#2a2f38';x.lineWidth=10;x.beginPath();x.arc(cx,100,78,Math.PI*.75,Math.PI*2.25);x.stroke();
  for(let i=0;i<=10;i++){const a=Math.PI*.75+i/10*Math.PI*1.5;x.strokeStyle=red&&i>=8?'#ff4040':'#cfd6e0';x.lineWidth=3;x.beginPath();x.moveTo(cx+Math.cos(a)*66,100+Math.sin(a)*66);x.lineTo(cx+Math.cos(a)*78,100+Math.sin(a)*78);x.stroke()}
  const a=Math.PI*.75+clamp(v/max,0,1)*Math.PI*1.5;x.strokeStyle='#ff5a2a';x.lineWidth=5;x.beginPath();x.moveTo(cx,100);x.lineTo(cx+Math.cos(a)*70,100+Math.sin(a)*70);x.stroke();
  x.fillStyle='#e9eef5';x.font='bold 13px sans-serif';x.textAlign='center';x.fillText(lab,cx,150)};
 dial(110,kmh,Math.max(160,Math.ceil(I.vmax*3.6/40)*40),'km/h');dial(402,st.rpm,I.red,I.ev?'kW':'tr/min ×1000',true);
 x.fillStyle='#7cf';x.font='bold 40px sans-serif';x.textAlign='center';x.fillText(Math.round(kmh),256,92);x.font='bold 22px sans-serif';x.fillStyle='#fff';x.fillText(st.fwd<-.5?'R':I.cyl?st.gear:'D',256,130);
 x.fillStyle=st.dmg>60?'#ff5050':'#6c7';x.fillRect(206,160,100*(1-st.dmg/100),6);c.ct.needsUpdate=true}
export function removeVehicle(st){if(!st)return;if(st.g.parent)st.g.parent.remove(st.g);st.snd?.stop()}

/* ----- dégâts : la carrosserie se déforme autour du point d'impact ----- */
export function damage(st,lx,lz,nx,nz,amt){if(!st.mesh)return;const I=st.info;amt*=st.T.armor;st.dmg=Math.min(100,st.dmg+amt*14);if(st.dmg>=100&&!st.dead){st.dead=true}
 const P=st.mesh.geometry.attributes.position,a=P.array,o=st.orig,R=.7+amt*.6,py=I.h*.45,d=Math.min(.28,amt*.22);
 for(let i=0;i<a.length;i+=3){const dx=a[i]-lx,dy=(a[i+1]-py)*.8,dz=a[i+2]-lz,q=Math.hypot(dx,dy,dz);if(q>R)continue;const f=(1-q/R)**2*(.65+.7*Math.abs(Math.sin(i*12.9898)));
  a[i]-=nx*d*f;a[i+2]-=nz*d*f;a[i+1]-=d*f*.25;const ex=a[i]-o[i],ey=a[i+1]-o[i+1],ez=a[i+2]-o[i+2],e=Math.hypot(ex,ey,ez);if(e>.38){const k=.38/e;a[i]=o[i]+ex*k;a[i+1]=o[i+1]+ey*k;a[i+2]=o[i+2]+ez*k}}
 P.needsUpdate=true;st.mesh.geometry.computeVertexNormals();
 // une roue peut se fausser
 if(amt>1.2&&st.wheels.length){let best=null,bd=1e9;for(const w of st.wheels){const q=Math.hypot(w.x-lx,w.z-lz);if(q<bd){bd=q;best=w}}if(best&&bd<1.6)best.camber=clamp(best.camber+(Math.random()-.5)*.25,-.3,.3)}}
export function repair(st){if(!st)return;st.dmg=0;st.dead=false;if(st.mesh){st.mesh.geometry.attributes.position.array.set(st.orig);st.mesh.geometry.attributes.position.needsUpdate=true;st.mesh.geometry.computeVertexNormals()}for(const w of st.wheels)w.camber=0}

/* ----- géométrie de suspension : raideur calée sur une fréquence propre réaliste (1,2 Hz camion … 1,9 Hz sportive),
   amortissement ~0,4 du critique, centre de gravité (hauteur), inerties de tangage / roulis / lacet ----- */
function suspOf(I,d){const m=I.mass,sport=I.P/m>180,big=m>5000,f=big?1.15:sport?1.85:m>2200?1.35:1.5,w2=(2*Math.PI*f)**2,kc=m/4*w2;
 const hc=clamp(I.h*(big?.34:sport?.32:.36),.42,1.2);
 return{W:[[d.wx,d.zF,1],[-d.wx,d.zF,1],[d.wx,d.zR,0],[-d.wx,d.zR,0]].map(([x,z,f])=>({x,z,front:!!f,comp:G9/w2,g:null,N:0})),
  k:kc,c:2*.42*Math.sqrt(kc*m/4),s0:G9/w2,trav:big?.2:sport?.1:.14,hc,zF:d.zF,zR:d.zR,R:d.R,
  Ip:m*(I.l*I.l+I.h*I.h)/15,Ir:m*(I.w*I.w+I.h*I.h)/11,Iz:m*(I.l*I.l+I.w*I.w)/13,
  drive:/super|sports|electric|hypercar|armored|police-suv|pickup|white-suv/.test(I.slug)?(I.ev||/hypercar|armored|suv/.test(I.slug)?'awd':'rwd'):/limousine|luxury|grand|unmarked|truck|bus|fire|ambulance|van/.test(I.slug)?'rwd':'fwd'}}
/* pneu : courbe de Pacejka simplifiée (adhérence maximale vers 8° de dérive, puis légère chute en glisse) */
const pac=a=>Math.sin(1.55*Math.atan(10.5*a-.9*(10.5*a-Math.atan(10.5*a))));

/* entrées : thr 0..1, brk 0..1 (frein / marche arrière), st -1..1, hb frein à main, nos nitro */
const G9=9.81;
export function stepVehicle(st,inp,dt,env){const I=st.info;if(env?.road&&((st.gT=(st.gT||0)+dt)>.2)){st.gT=0;st.onRoad=env.road(st.x,st.z);st.gk=st.onRoad?1:.72}inp={thr:inp.thr||0,brk:inp.brk||0,st:inp.st||0,hb:!!inp.hb,nos:!!inp.nos};let rem=Math.min(dt,.1);while(rem>1e-4){const h=Math.min(rem,1/120);step(st,I,inp,h,env);rem-=h}
 // pose : position du centre de gravité, tangage / roulis issus de la suspension simulée (pivot au centre de gravité)
 const gm=st.gm,cp=Math.cos(st.pitch),sp=Math.sin(st.pitch),cr=Math.cos(st.roll),sr=Math.sin(st.roll),c=Math.cos(st.yaw),s=Math.sin(st.yaw);
 // R·(0,−hc,0) : décalage du pivot
 const ox=gm.hc*sr,oy=-gm.hc*cr*cp,oz=gm.hc*cr*sp;st.y=st.yc-gm.hc;
 st.g.position.set(st.x+c*ox+s*oz,st.yc+oy-st.T.low,st.z-s*ox+c*oz);st.g.rotation.set(0,st.yaw,0);st.body.rotation.set(-st.pitch,0,st.roll,'YXZ');
 // roues : rotation selon la vitesse (ou patinage), braquage des roues avant, débattement de la suspension
 const vf=st.fwd||0;for(let i=0;i<st.wheels.length;i++){const w=st.wheels[i],W=gm.W[i]||gm.W[0];const lock=st.brk>.5&&inp.hb&&!w.front,spinX=st.spinW&&!lock&&(gm.drive==='awd'||(gm.drive==='rwd')!==w.front)?Math.sign(st.thr>0?1:vf)*14:0;
  w.sp.rotation.x+=(lock?0:vf/w.r+spinX)*dt;w.steer.rotation.set(0,w.front?st.steer:0,w.camber);w.steer.position.y=w.base+clamp(W.comp-gm.s0,-gm.s0-.12,gm.trav+.02)}
 // feux
 const night=sky_.lamp>.15,on=(night||st.lightsOn)&&!st.dead,inCab=st.cam.mode==='driver'||st.cam.mode==='hood';for(const o of st.head){o.material.opacity=on?1:0;o.visible=!inCab}st.spot.intensity=on&&Q.tier!=='mini'?1200:0;
 for(const o of st.tail)o.material.opacity=st.brk>.05&&st.fwd>-.5?1:on?.45:0;st.rev.material.opacity=st.fwd<-.3&&st.brk>.05?1:0;
 if(st.beacon){const t=performance.now()/1000,a=st.siren?1:0;st.beacon.forEach((o,k)=>o.material.opacity=a*(Math.sin(t*14+k*Math.PI)>0?1:.1));if(st.em.bred)st.em.bred.emissiveIntensity=a*(Math.sin(t*14)>0?3:0);if(st.em.bblue)st.em.bblue.emissiveIntensity=a*(Math.sin(t*14)>0?0:3)}
 if(st.em.tail)st.em.tail.emissiveIntensity=st.brk>.05&&st.fwd>-.5?2.6:on?.9:.32;if(st.em.head)st.em.head.emissiveIntensity=on?2.2:0;
 if(st.wheelG)st.wheelG.rotation.z=-st.steer*7;if(st.dash.visible&&(st.cluster.t+=dt)>.06){st.cluster.t=0;drawCluster(st)}
 // particules : échappement, nitro, fumée de pneus, moteur abîmé
 st.emitT+=dt;const rate=I.ev||st.dead||st.off?0:2.5+st.thr*10,wx=(v)=>{const q=v.clone();q.applyEuler(st.body.rotation);q.applyAxisAngle(_Y,st.yaw);return q.add(st.g.position)};
 if(rate&&st.emitT>1/rate){st.emitT=0;for(const e of st.exh){const p=wx(e);emit('exhaust',p.x,p.y,p.z,-s*(1+st.thr*2)+st.vx*.3+(Math.random()-.5)*.4,.2,-c*(1+st.thr*2)+st.vz*.3+(Math.random()-.5)*.4,1+st.thr*.6);if(st.nosOn)emit('nitro',p.x,p.y,p.z,-s*6,0,-c*6)}}
 if(st.slip>3.5&&!st.air&&Math.hypot(st.vx,st.vz)>3&&Math.random()<dt*30)for(const sd of [1,-1]){const p=wx(new THREE.Vector3(sd*I.w*.38,.15,-I.l*.32));emit(st.onRoad===false?'dust':'tire',p.x,p.y,p.z,(Math.random()-.5),.4,(Math.random()-.5))}
 if(st.dmg>45&&Math.random()<dt*(st.dmg-40)*.25){const p=wx(new THREE.Vector3(0,I.h*.7,I.l*.38));emit('dark',p.x,p.y,p.z,(Math.random()-.5)*.5,1,(Math.random()-.5)*.5,.6+st.dmg/100);if(st.dead&&Math.random()<.5)emit('fire',p.x,p.y-.2,p.z,0,.5,0)}
 st.idleOnly=st.thr<.05;st.snd?.update(st)}
const _Y=new THREE.Vector3(0,1,0);
/* points du pourtour de la caisse (repère véhicule) pour les collisions */
const RING=[[.5,.5],[.5,0],[.5,-.5],[.25,.5],[.25,-.5],[0,.5],[0,-.5],[-.25,.5],[-.25,-.5],[-.5,.5],[-.5,0],[-.5,-.5]];
function step(st,I,inp,dt,env){const T=st.T,gm=st.gm,m=I.mass;let c=Math.cos(st.yaw),s=Math.sin(st.yaw);
 let vf=st.vx*s+st.vz*c,vl=st.vx*c-st.vz*s;st.fwd=vf;
 const spd=Math.abs(vf),mu=I.mu*T.mu*(st.surf||1)*(st.gk||1);
 const maxSt=I.steer/(1+Math.pow(spd/22,1.6)*.9),tgt=inp.st*maxSt,rate=(inp.st?1.6:2.6)*I.steer;st.steer+=clamp(tgt-st.steer,-rate*dt,rate*dt);
 let thr=st.dead?0:inp.thr,brk=inp.brk,rev=false;if(brk>0&&vf<1.2&&!thr){rev=true;thr=st.dead?0:brk;brk=0}if(thr>0&&vf<-1.2&&!rev){brk=thr;thr=0}
 st.thr=thr;st.brk=brk||inp.hb?Math.max(brk,inp.hb?.6:0):0;
 st.nosOn=T.nos&&inp.nos&&st.nos>0&&thr>0&&!rev;if(st.nosOn)st.nos=Math.max(0,st.nos-dt/4);else if(T.nos)st.nos=Math.min(1,st.nos+dt/25);
 /* --- suspension : 4 ressorts-amortisseurs + butées ; points de caisse (coins bas / toit) pour les tonneaux --- */
 const cp=Math.cos(st.pitch),sp=Math.sin(st.pitch),cr=Math.cos(st.roll),sr=Math.sin(st.roll),up=cp*cr,hc=gm.hc;
 const H=(x,yl,z)=>st.yc+(x*sr+(yl-hc)*cr)*cp+z*sp;// hauteur monde d'un point de la caisse
 let Fv=0,tP=0,tR=0,Nf=0,Nr=0,n=0;const gs=[];
 for(const W of gm.W){const wx=st.x+s*W.z+c*W.x,wz=st.z+c*W.z-s*W.x,g=env.groundY(wx,wz);gs.push(g);const comp=g-H(W.x,0,W.z)+gm.s0;
  const gv=W.g==null?0:clamp((g-W.g)/dt,-1.2,1.2);W.g=g;const x1=W.x*cr+hc*sr,z2=-(W.x*sr-hc*cr)*sp+W.z*cp;
  const vpt=st.vy+z2*st.pr+x1*cp*st.rr;let F=0;
  if(comp>0&&up>.3){F=gm.k*comp+gm.c*(gv-vpt);if(comp>gm.s0+gm.trav)F+=gm.k*12*(comp-gm.s0-gm.trav)+gm.c*3*(gv-vpt);F=Math.max(0,F)*up;n++}
  W.comp=comp;W.N=F;Fv+=F;tP+=F*z2;tR+=F*x1*cp;if(W.front)Nf+=F;else Nr+=F}
 // plan du sol sous la voiture (pente pour la gravité, contact de la caisse)
 const [gFL,gFR,gRL,gRR]=gs,dz=gm.zF-gm.zR||1,dx=2*gm.W[0].x||1,gz=((gFL+gFR)-(gRL+gRR))/2/dz,gx=((gFL+gRL)-(gFR+gRR))/2/dx,g0=(gFL+gFR+gRL+gRR)/4-gz*(gm.zF+gm.zR)/2;
 let body=0,bfr=0;const L2=I.l*.47,W2=I.w*.46;
 if(up<.85||st.air||st.yc-hc<g0+.3){for(const yl of [.28,I.h*.97])for(const bx of [W2,-W2])for(const bz of [L2,-L2]){const h=H(bx,yl,bz),gp=g0+gx*bx+gz*bz,d=gp-h;if(d<=0)continue;
  const x1=bx*cr-(yl-hc)*sr,z2=-(bx*sr+(yl-hc)*cr)*sp+bz*cp,vpt=st.vy+z2*st.pr+x1*cp*st.rr;const F=Math.max(0,gm.k*8*d-gm.c*4*vpt);Fv+=F;tP+=F*z2;tR+=F*x1*cp;body++;bfr+=F}}
 const Ntot=Nf+Nr;st.air=!n&&!body;
 /* --- pneus : dérive avant / arrière (courbe de Pacejka), charge de chaque essieu, cercle d'adhérence --- */
 let Fx=0,Fl=0,Tz=0;const cd=Math.cos(st.steer),sd=Math.sin(st.steer),zF=gm.zF,zR=gm.zR;st.spinW=false;
 if(Ntot>0){const drv=gm.drive==='awd'?Ntot:gm.drive==='rwd'?Nr:Nf;
  const Pw=I.P*T.P*(st.dmg>75?.6:1)*(st.nosOn?1.6:1),gearTop=I.vmax*Math.sqrt(T.P)*I.gears[st.gear-1];let Fe=0;
  if(thr>0&&up>.5){const v=Math.max(spd,2.5);Fe=Pw/v*thr;if(rev){Fe=-Fe*.6;if(vf<-7)Fe=0}if(!rev&&I.cyl&&spd>gearTop*1.02&&st.gear===I.gears.length&&!st.nosOn)Fe=0}
  const lim=mu*drv*1.05;if(Math.abs(Fe)>lim){st.spinW=Math.abs(Fe)>lim*1.4;Fe=Math.sign(Fe)*lim*.9}
  const bMax=brk*mu*Ntot*.95*T.brk,hbF=inp.hb?mu*Nr*.75:0;
  // frein : s'oppose à la vitesse sans l'inverser
  const bF=Math.min(bMax+hbF,Math.abs(vf)*m/dt);Fx+=Fe-Math.sign(vf)*bF;
  // dérive
  const vlf=vl+st.yr*zF,vlr=vl+st.yr*zR,vLf=vf*cd+vlf*sd,vTf=vlf*cd-vf*sd;
  const aF=Math.atan2(Math.abs(vTf),Math.abs(vLf)+.4),aR=Math.atan2(Math.abs(vlr),Math.abs(vf)+.4);
  const useR=clamp(Math.abs((gm.drive==='fwd'?0:Fe)-(inp.hb?hbF*Math.sign(vf):0))/(mu*Nr+1),0,.98),circR=Math.sqrt(1-useR*useR)*(inp.hb?.38:1);
  const useF=clamp(Math.abs(gm.drive==='rwd'?0:Fe)/(mu*Nf+1),0,.98),circF=Math.sqrt(1-useF*useF);
  const mF=m*Nf/Ntot,mR=m*Nr/Ntot;
  let Fyf=-Math.sign(vTf)*pac(aF)*mu*Nf*circF,Fyr=-Math.sign(vlr)*pac(aR)*mu*Nr*circR;
  Fyf=clamp(Fyf,-mF*Math.abs(vTf)/dt*.8,mF*Math.abs(vTf)/dt*.8);Fyr=clamp(Fyr,-mR*Math.abs(vlr)/dt*.8,mR*Math.abs(vlr)/dt*.8);
  Fx+=-Fyf*sd;Fl+=Fyf*cd+Fyr;Tz+=zF*Fyf*cd+zR*Fyr;
  st.slip=Math.max(Math.abs(vlr)*(aR>.16?1:.3),st.spinW?5:0)*(inp.hb&&spd>4?1.6:1);
  // résistance au roulement + pente (composante horizontale de la réaction du sol)
  Fx+=-Math.sign(vf)*Math.min(spd*4,1)*.012*Ntot-Ntot*gz*cp;Fl+=-Ntot*gx*cr;
  // pignon de transfert de charge : couple de tangage / roulis dû aux forces au sol (sous le centre de gravité)
  tP+=Fx*hc;tR+=Fl*hc}
 else st.slip=0;
 if(body){// caisse qui frotte au sol : forte décélération, lacet amorti
  const fr=Math.min(1,.55*bfr*dt/m/Math.max(.5,Math.hypot(vf,vl)));vf*=1-fr;vl*=1-fr;st.yr*=1-Math.min(1,bfr*dt/m*.4)}
 // traînée aérodynamique
 Fx+=-.5*1.2*I.CdA*vf*Math.abs(vf);Fl+=-.5*1.2*I.CdA*3*vl*Math.abs(vl);
 vf+=Fx/m*dt;vl+=Fl/m*dt;
 // à l'arrêt : l'adhérence statique tient la voiture
 if(Ntot>0&&!thr&&Math.abs(vf)<.35&&Math.abs(vl)<.6&&Math.abs(gz)<.4){vf*=.6;vl*=.6;if(!brk)st.brk=0;st.yr*=.6}
 // ESP discret : ramène le lacet vers la trajectoire voulue (désactivé au frein à main pour les dérapages)
 if(Ntot>0&&spd>3&&!inp.hb){const wb=gm.zF-gm.zR,yk=clamp(vf*Math.tan(st.steer)/wb,-mu*G9/spd,mu*G9/spd);Tz+=(yk-st.yr)*gm.Iz*(thr>.9&&gm.drive!=='fwd'?1.2:2.6)*Math.min(1,Ntot/(m*G9))}
 st.yr+=Tz/gm.Iz*dt;if(Ntot>0&&spd<1.5&&!thr)st.yr*=1-dt*4;
 if(st.air){// en l'air : contrôle d'assiette léger (comme dans les GTA)
  if(Math.abs(st.pr)<1.2)st.pr+=(inp.brk-inp.thr)*.9*dt;if(Math.abs(st.rr)<1.5)st.rr+=-inp.st*1.4*dt;st.yr*=1-dt*.05}
 st.vx=s*vf+c*vl;st.vz=c*vf-s*vl;st.yaw+=st.yr*dt;const c2=Math.cos(st.yaw),s2=Math.sin(st.yaw);
 /* --- vertical + rotations (pivot au centre de gravité) --- */
 const vyB=st.vy;st.vy+=(Fv/m-G9)*dt;st.pr+=tP/gm.Ip*dt;st.rr+=tR/gm.Ir*dt;
 if(!st.air){st.pr*=1-dt*.6;st.rr*=1-dt*.6}
 st.yc+=st.vy*dt;st.pitch+=st.pr*dt;st.roll+=st.rr*dt;
 if(st.roll>Math.PI)st.roll-=2*Math.PI;if(st.roll<-Math.PI)st.roll+=2*Math.PI;if(st.pitch>Math.PI)st.pitch-=2*Math.PI;if(st.pitch<-Math.PI)st.pitch+=2*Math.PI;
 // garde-fou : jamais sous le sol
 const gmin=Math.min(...gs);if(st.yc<gmin+.15){st.yc=gmin+.15;if(st.vy<0)st.vy=0}
 // atterrissage
 if(st.wasAir&&!st.air){const land=-vyB;if(land>4){st.cam.shake=Math.min(1,land/12);env.onLand?.(land,st);if(land>10)damage(st,0,0,0,0,(land-6)/12)}}
 st.wasAir=st.air;if(st.air)st.airT=(st.airT||0)+dt;else st.airT=0;
 // sur le toit / sur le flanc : remise sur les roues après 3 s d'immobilité
 if(up<.35&&!st.air&&Math.hypot(st.vx,st.vz)<1.5){st.flipT=(st.flipT||0)+dt;if(st.flipT>3){st.flipT=0;st.roll=0;st.pitch=0;st.rr=st.pr=0;st.yc=gmin+hc+.5;st.vy=0}}else st.flipT=0;
 /* --- collisions (inchangé) : la caisse rebondit, glisse le long des murs et pivote selon le point de choc --- */
 const nx=st.x+st.vx*dt,nz=st.z+st.vz*dt,L=I.l*.96,W=I.w*.9,gnd=st.yc-hc;
 const hits=(x,z)=>{let hx=0,hz=0,n=0,px=0,pz=0;for(const [f,l] of RING){const wx=x+s2*f*L+c2*l*W,wz=z+c2*f*L-s2*l*W;if(env.blocked(wx,wz,.08)&&!(st.air&&gnd>env.groundY(wx,wz)+3.5)){n++;px+=f*L;pz+=l*W;const g=env.normal(wx,wz);hx+=g[0];hz+=g[1]}}return n?{n,hx,hz,f:px/n,l:pz/n}:null};
 const hc2=hits(nx,nz),car=env.hitCar?.(nx,nz,st);
 if(!hc2&&!car){st.x=nx;st.z=nz}
 else{let gx_,gz_;if(hc2){gx_=hc2.hx;gz_=hc2.hz;const q=Math.hypot(gx_,gz_);if(q<1e-6){gx_=-st.vx;gz_=-st.vz}}else{gx_=-car.dx;gz_=-car.dz}const q=Math.hypot(gx_,gz_)||1;gx_/=q;gz_/=q;
  const vn=st.vx*gx_+st.vz*gz_;if(vn<0){const e=.18,imp=-vn;st.vx-=(1+e)*vn*gx_;st.vz-=(1+e)*vn*gz_;st.vx*=.92;st.vz*=.92;
   if(hc2){const arm=hc2.f*(gz_*s2+gx_*c2)-hc2.l*(gz_*c2-gx_*s2);st.yr+=clamp(arm*imp*.06,-2.5,2.5);
    // gros choc sur un coin à grande vitesse : la caisse se soulève (tonneau possible)
    if(imp>12){const lat=-(gx_*c2-gz_*s2);st.rr+=clamp(lat*imp*.035,-2.2,2.2);st.pr+=clamp(-hc2.f/L*imp*.03,-1.5,1.5);st.vy+=imp*.06}}
   if(imp>1.5){st.hit=Math.max(st.hit,imp);st.cam.shake=Math.min(1,imp/15);const lx=hc2?hc2.l:0,lz=hc2?hc2.f:(car.f||0);env.onHit?.(imp,st,lx,lz,gx_,gz_,car);
    if(imp>3)damage(st,lx,lz,-(gx_*c2-gz_*s2),-(gx_*s2+gz_*c2),imp/9)}}
  const tx=st.x+st.vx*dt,tz=st.z+st.vz*dt;if(!hits(tx,tz)&&!env.hitCar?.(tx,tz,st)){st.x=tx;st.z=tz}
  else if(hits(st.x,st.z)){st.x+=gx_*.04;st.z+=gz_*.04}}
 /* --- boîte de vitesses / régime --- */
 if(I.cyl){const n=I.gears.length,vm=I.vmax*Math.sqrt(T.P);if(st.gear<n&&spd>vm*I.gears[st.gear-1]*.93)st.gear++;else if(st.gear>1&&spd<vm*I.gears[st.gear-2]*.62)st.gear--;
  const lo=st.gear>1?vm*I.gears[st.gear-2]*.5:0,top=vm*I.gears[st.gear-1];const r=900+(I.red-900)*clamp((spd-lo*.3)/(top-lo*.3||1),0,1);st.rpm=lerp(st.rpm,(st.air||st.spinW)&&thr>0?I.red*.95:thr>0&&spd<2?2000+thr*1800:r,Math.min(1,dt*8))}
 else st.rpm=spd/I.vmax*I.red}

/* ----- caméras : poursuite (douce), poursuite lointaine, conducteur (habitacle), capot ----- */
export const CAMS=['chase','far','driver','hood'];
const _t=new THREE.Vector3(),_p=new THREE.Vector3();
export function vehCamera(st,cam,dt,controls){const I=st.info,c=st.cam;
 const spd=Math.hypot(st.vx,st.vz),drift=Math.atan2(st.vx,st.vz),inCab=c.mode==='driver'||c.mode==='hood';const ref=spd>2&&!inCab?st.yaw+clamp(angDiff(drift,st.yaw),-.5,.5)*.5:st.yaw;
 c.yaw+=angDiff(ref,c.yaw)*Math.min(1,dt*(inCab?20:3.2));if(!c.drag)c.look*=Math.pow(.3,dt);c.shake=Math.max(0,c.shake-dt*2.5);
 const yaw=c.yaw+c.look,s=Math.sin(yaw),co=Math.cos(yaw),sh=c.shake*c.shake*.35+Math.min(.02,st.slip*.003)+(st.air?0:Math.min(.012,spd*.0003));
 st.shell.visible=c.mode!=='driver';for(const w of st.wheels)w.steer.visible=c.mode!=='driver';
 if(inCab){st.dash.visible=c.mode==='driver';const loc=c.mode==='driver'?st.seat.clone():new THREE.Vector3(0,I.h+.12,I.cab?I.l*.3:I.l*.12);
  st.g.updateMatrixWorld(true);loc.applyMatrix4(st.body.matrixWorld);cam.position.copy(loc);
  _t.set(Math.sin(c.look),-.07+(c.pitch||0),Math.cos(c.look)).transformDirection(st.body.matrixWorld);cam.up.set(0,1,0);cam.lookAt(_t.add(loc));
  if(sh)cam.position.add(new THREE.Vector3((Math.random()-.5)*sh,(Math.random()-.5)*sh,(Math.random()-.5)*sh));cam.fov=lerp(cam.fov,72+spd*.12+(st.nosOn?8:0),Math.min(1,dt*3));cam.updateProjectionMatrix();
  controls.target.copy(cam.position).add(_t.sub(loc).setLength(.1));return}
 st.dash.visible=false;const far=c.mode==='far',D=(far?9:4.2)+I.l*(far?1.2:.95),H=(far?4.5:1.5)+I.h*(far?.9:.55);
 _p.set(st.x-s*D,st.y+H,st.z-co*D);
 if(!c.pos)c.pos=_p.clone();c.pos.lerp(_p,Math.min(1,dt*(far?4:6)));
 cam.position.copy(c.pos);if(sh)cam.position.add(new THREE.Vector3((Math.random()-.5)*sh*2,(Math.random()-.5)*sh*2,(Math.random()-.5)*sh*2));
 const look=_t.set(st.x+s*I.l*.6,st.y+I.h*.75,st.z+co*I.l*.6);cam.lookAt(look);controls.target.copy(look);
 cam.fov=lerp(cam.fov,55+Math.min(18,spd*.22)+(st.nosOn?10:0),Math.min(1,dt*2));cam.updateProjectionMatrix()}

/* ----- compteur à l'écran (HUD) ----- */
let hud=null,hudSt=null,hudT0=0;
const ARC=2*Math.PI*80*.75,CIRC=2*Math.PI*80;
export function hudShow(st){if(!hud){hud=document.createElement('div');hud.id='vhud';
  const ticks=[...Array(9)].map((_,i)=>{const a=(135+i*270/8)*Math.PI/180,c=Math.cos(a),s=Math.sin(a);return`<line x1="${(100+c*70).toFixed(1)}" y1="${(100+s*70).toFixed(1)}" x2="${(100+c*62).toFixed(1)}" y2="${(100+s*62).toFixed(1)}"/>`}).join('');
  hud.innerHTML=`<div class="vh-name"></div><div class="vh-dial"><svg viewBox="0 0 200 200"><circle class="tr" cx="100" cy="100" r="80" stroke-dasharray="${ARC} ${CIRC}" transform="rotate(135 100 100)"/><circle class="red" cx="100" cy="100" r="80" transform="rotate(135 100 100)"/>
   <circle class="rpm" cx="100" cy="100" r="80" stroke-dasharray="0 ${CIRC}" transform="rotate(135 100 100)"/><g class="tk">${ticks}</g><circle class="nos" cx="100" cy="100" r="90" stroke-dasharray="0 ${CIRC}" transform="rotate(135 100 100)"/></svg>
   <div class="vh-c"><b>0</b><span>km/h</span><i class="vh-gear">N</i></div></div><div class="vh-dmg"><span>Carrosserie</span><i><b></b></i></div><div class="vh-help">Z/W gaz · S frein · Espace frein à main · N nitro · K klaxon · C caméra · V vue conducteur · L phares · E sortir</div>`;
  const css=document.createElement('style');css.textContent=`#vhud{position:fixed;right:26px;bottom:20px;z-index:40;width:206px;color:#fff;font:600 13px var(--f2,system-ui),sans-serif;pointer-events:none;text-shadow:0 1px 3px #000a}
#vhud .vh-name{text-align:center;font:600 14px var(--f2,system-ui);letter-spacing:.18em;text-transform:uppercase;opacity:.8;margin-bottom:-6px}
#vhud .vh-dial{position:relative;width:206px;height:206px}#vhud svg{position:absolute;inset:0;width:100%;height:100%;filter:drop-shadow(0 2px 6px #0009)}
#vhud circle{fill:none;stroke-linecap:butt}#vhud .tr{stroke:rgba(0,0,0,.45);stroke-width:10}#vhud .red{stroke:#e2463a;stroke-width:10;opacity:.75}#vhud .rpm{stroke:#fff;stroke-width:10;transition:stroke-dasharray .06s linear}#vhud .rpm.hi{stroke:#ff5a48}
#vhud .tk line{stroke:#ffffffa0;stroke-width:2}#vhud .nos{stroke:#59b8ff;stroke-width:3;opacity:.9}
#vhud .vh-c{position:absolute;inset:0;display:flex;flex-direction:column;align-items:center;justify-content:center;padding-top:8px}#vhud .vh-c b{font:700 62px/0.9 var(--f2,system-ui);font-variant-numeric:tabular-nums;letter-spacing:-.01em}#vhud .vh-c span{font:600 13px var(--f2,system-ui);letter-spacing:.22em;opacity:.7;text-transform:uppercase}
#vhud .vh-gear{margin-top:8px;font:700 20px/26px var(--f2,system-ui);font-style:normal;min-width:30px;text-align:center;border:1.5px solid #ffffff80;border-radius:3px;background:rgba(0,0,0,.35)}
#vhud .vh-dmg{display:flex;align-items:center;gap:8px;margin:-14px 18px 0;font:600 11px var(--f2,system-ui);letter-spacing:.14em;text-transform:uppercase;opacity:.85}#vhud .vh-dmg i{flex:1;height:4px;background:rgba(0,0,0,.5)}#vhud .vh-dmg b{display:block;height:100%;background:#fff}
#vhud .vh-help{position:fixed;left:50%;bottom:86px;transform:translateX(-50%);width:max-content;max-width:90vw;text-align:center;font:600 13px var(--f2,system-ui);letter-spacing:.06em;opacity:0;transition:opacity .6s;background:rgba(8,10,14,.6);padding:6px 14px;border-radius:3px}#vhud .vh-help.on{opacity:.9}
@media (max-width:760px){#vhud{bottom:auto;top:186px;right:auto;left:10px;transform:scale(.62);transform-origin:0 0}#vhud .vh-help{display:none}}`;document.head.append(css);document.body.append(hud)}
 hud.style.display=st?'':'none';if(st!==hudSt){hudSt=st;hudT0=performance.now()}if(!st)return;
 hud.querySelector('.vh-help').classList.toggle('on',performance.now()-hudT0<9000);
 hud.querySelector('.vh-name').textContent=st.info.n+(st.dead?' · hors service':'');
 const kmh=Math.round(Math.hypot(st.vx,st.vz)*3.6);hud.querySelector('.vh-c b').textContent=kmh;hud.querySelector('.vh-gear').textContent=st.fwd<-.5?'R':st.info.cyl?(kmh<1&&!st.thr?'N':st.gear):'D';
 const rf=clamp(st.rpm/(st.info.red*1.1),0,1),R=hud.querySelector('.rpm');R.setAttribute('stroke-dasharray',`${(ARC*rf).toFixed(1)} ${CIRC}`);R.classList.toggle('hi',rf>.88);
 const red=hud.querySelector('.red');if(!red.dataset.k){red.dataset.k=1;red.setAttribute('stroke-dasharray',`0 ${(ARC*.9).toFixed(1)} ${(ARC*.1).toFixed(1)} ${CIRC}`)}
 const d=hud.querySelector('.vh-dmg b');d.style.width=(100-st.dmg)+'%';d.style.background=st.dmg>60?'#e2463a':st.dmg>30?'#f2c14e':'#fff';
 const n=hud.querySelector('.nos');n.style.display=st.T.nos?'':'none';n.setAttribute('stroke-dasharray',`${(ARC*st.nos).toFixed(1)} ${CIRC}`)}

/* ----- garage : choix du véhicule selon le rôle + atelier de préparation ----- */
const GCSS=`#vgar{position:fixed;inset:0;z-index:60;background:rgba(6,8,14,.55);display:flex;align-items:center;justify-content:center;backdrop-filter:blur(4px)}
#vgar .vg-box{background:#151821;color:#eef;border-radius:18px;padding:16px 18px;width:min(960px,94vw);max-height:88vh;overflow:auto;font:14px system-ui,sans-serif;box-shadow:0 20px 60px rgba(0,0,0,.5)}
#vgar .vg-top{display:flex;gap:12px;align-items:center;position:sticky;top:-16px;background:#151821;padding:4px 0 8px;z-index:1}#vgar .vg-top b{font-size:20px}#vgar .vg-top .sp{flex:1}#vgar .cash{color:#7ee787;font-weight:700}
#vgar .tabs{display:flex;gap:6px}#vgar .tabs button{background:#ffffff10;color:#eef;border:0;border-radius:9px;padding:7px 12px;cursor:pointer;font:600 13px inherit}#vgar .tabs button.on{background:#5b9dff;color:#fff}
#vgar .vg-x{background:#ffffff14;color:#fff;border:0;border-radius:10px;width:34px;height:34px;font-size:16px;cursor:pointer}#vgar h4{margin:12px 0 6px;font-size:13px;opacity:.75;text-transform:uppercase;letter-spacing:.05em}
#vgar .vg-grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(150px,1fr));gap:8px}#vgar .vg-c{background:#1f2330;border:2px solid transparent;border-radius:12px;padding:6px;color:#eef;text-align:left;cursor:pointer;display:flex;flex-direction:column;gap:2px}
#vgar .vg-c img{width:100%;aspect-ratio:1.6;object-fit:cover;border-radius:8px;background:#fff}#vgar .vg-c small{opacity:.6;font-size:11px}#vgar .vg-c.on{border-color:#5b9dff}#vgar .vg-c:hover:not(:disabled){background:#283045}#vgar .vg-c:disabled{opacity:.38;cursor:not-allowed}
#vgar .up{display:grid;grid-template-columns:140px 1fr;gap:8px 14px;align-items:center;margin-top:8px}#vgar .up .lv{display:flex;gap:6px;flex-wrap:wrap}#vgar .up .lv button{background:#1f2330;color:#eef;border:1px solid #ffffff1a;border-radius:9px;padding:6px 10px;cursor:pointer;font:12px inherit}
#vgar .up .lv button.on{background:#2f6f3f;border-color:#4ade80}#vgar .up .lv button:disabled{opacity:.4;cursor:not-allowed}#vgar .vpal{display:flex;gap:6px;flex-wrap:wrap}#vgar .vpal button{width:28px;height:28px;border-radius:50%;border:2px solid #ffffff33;cursor:pointer}#vgar .vpal button.on{border-color:#fff}
#vgar .rep{margin-top:14px;display:flex;gap:10px;align-items:center}#vgar .rep button{background:#5b9dff;color:#fff;border:0;border-radius:10px;padding:8px 14px;font:600 13px inherit;cursor:pointer}`;
const fmt=n=>Math.round(n).toLocaleString('fr-FR')+' €';
export function openGarage(role,cur,onPick,o={}){document.getElementById('vgar')?.remove();const ok=new Set(garageFor(role).map(v=>v.slug));let tab=o.tab||'cars';
 const el=document.createElement('div');el.id='vgar';if(!document.getElementById('vgarcss'))document.head.append(Object.assign(document.createElement('style'),{id:'vgarcss',textContent:GCSS}));document.body.append(el);
 const close=()=>el.remove();el.onclick=e=>{if(e.target===el)close()};
 const render=()=>{const groups=['fond','admin','modo','hab','new','tr'],v=VEHB.get(cur),t=o.tune?.(cur);
  el.innerHTML=`<div class="vg-box"><div class="vg-top"><b>Garage</b><div class="tabs"><button data-t="cars" class="${tab==='cars'?'on':''}">Véhicules</button><button data-t="tune" class="${tab==='tune'?'on':''}">Atelier · ${v?.n||''}</button></div><span class="sp"></span><span class="cash">${o.cash?fmt(o.cash()):''}</span><button class="vg-x" aria-label="Fermer">✕</button></div>
  ${tab==='cars'?`<p style="opacity:.6;font-size:12px;margin:2px 0 0">Ton rôle donne accès à ses véhicules et à ceux des rôles en dessous. Véhicules de service ouverts à tous.</p>`+groups.map(g=>{const L=VEH.filter(v=>v.role===g);if(!L.length)return'';return`<h4>${ROLE_GARAGE[g]}</h4><div class="vg-grid">${L.map(v=>`<button class="vg-c${v.slug===cur?' on':''}" data-s="${v.slug}" ${ok.has(v.slug)?'':'disabled'}>
   <img src="${v.th}" alt=""><b>${v.n}</b><small>${Math.round(v.vmax*3.6)} km/h · ${Math.round(v.P/1000*1.36)} ch · ${v.l.toFixed(1)} m${ok.has(v.slug)?'':' · 🔒'}</small></button>`).join('')}</div>`}).join('')
  :`<div style="display:flex;gap:16px;align-items:center;margin-top:6px"><img src="${v?.th}" style="width:150px;border-radius:10px;background:#fff"><div><b style="font-size:18px">${v?.n}</b><br><small style="opacity:.65">${Math.round(v.vmax*3.6)} km/h d’origine · ${Math.round(v.P/1000*1.36)} ch · ${v.mass} kg</small></div></div>
   <div class="up">${Object.entries(TUNE).map(([k,u])=>`<b>${u.n}</b><div class="lv">${u.lv.map((n,i)=>`<button data-k="${k}" data-i="${i}" class="${t[k]===i?'on':''}" ${i>t[k]&&o.cash()<u.cost[i]?'disabled':''}>${n}${i>t[k]&&u.cost[i]?' · '+fmt(u.cost[i]):''}</button>`).join('')}</div>`).join('')}
   <b>Peinture</b><div class="vpal">${PAINT.map((c,i)=>`<button data-p="${i}" class="${t.paint===i?'on':''}" title="${i?'':'Origine'}" style="background:${c==null?'linear-gradient(135deg,#fff,#888)':'#'+c.toString(16).padStart(6,'0')}"></button>`).join('')}<small style="opacity:.6;align-self:center">300 €</small></div></div>
   <div class="rep">${o.damage?.()>0?`<button data-rep>Réparer (${fmt(o.damage()*20)})</button>`:'<small style="opacity:.6">Véhicule en parfait état.</small>'}<small style="opacity:.6">Les améliorations s’appliquent la prochaine fois que tu montes dans la voiture.</small></div>`}</div>`;
  el.querySelector('.vg-x').onclick=close;el.querySelectorAll('[data-t]').forEach(b=>b.onclick=()=>{tab=b.dataset.t;render()});
  el.querySelectorAll('.vg-c').forEach(b=>b.onclick=()=>{close();onPick(b.dataset.s)});
  el.querySelectorAll('[data-k]').forEach(b=>b.onclick=()=>{const k=b.dataset.k,i=+b.dataset.i,u=TUNE[k];if(i>t[k]){if(!o.spend(u.cost[i]))return}t[k]=i;o.onTune?.();render()});
  el.querySelectorAll('[data-p]').forEach(b=>b.onclick=()=>{const i=+b.dataset.p;if(i!==t.paint&&!o.spend(300))return;t.paint=i;o.onTune?.();render()});
  el.querySelector('[data-rep]')?.addEventListener('click',()=>{if(o.spend(o.damage()*20)){o.repair();render()}})};
 render()}
