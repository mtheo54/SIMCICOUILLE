/* jobs.js — le téléphone (touche J ou bouton 📱) et ses petits boulots :
   🍕 livraison de repas (à pied ou en voiture), 🚕 taxi (un client t'attend au bord de la route),
   🏁 course contre la montre (anneaux à franchir), 💰 contrat de braquage (une cible, un bonus si tu sèmes la police).
   Chaque mission pose un repère GPS (itinéraire violet + colonne lumineuse), affiche un minuteur et paie à l'arrivée. */
import * as THREE from '../vendor/three.module.min.js';
import {scene} from './render.js';
import {G,groundY,blocked} from './game.js';
import {drive} from './traffic.js';
import {S,save} from './data.js';
import {Person,defaultLook} from './people.js';
import {allPlaces,doorOf,placeName,KINDS} from './places.js';
import {setWaypoint,clearWaypoint,gps,_dbg} from './map.js';
import {gtaState} from './gta.js';
import {ding,pickup,cashSound,beep,doorSnd,unlockAudio} from './sfx.js';
import {clamp,MOBILE,esc} from './util.js';
import {W,WEATHER_MODES,setWeather} from './weather.js';

const fmt=n=>Math.round(n).toLocaleString('fr-FR')+' €';
const fmtD=m=>m>=1000?(m/1000).toFixed(1).replace('.',',')+' km':Math.round(m/10)*10+' m';
const fmtT=s=>{s=Math.max(0,Math.ceil(s));return Math.floor(s/60)+':'+String(s%60).padStart(2,'0')};
const rnd=(a,b)=>a+Math.random()*(b-a);
const J={job:null,el:null,ph:null,offers:null,tok:0,rings:[]};
export const jobState=J;

function here(){const I=G.inside;if(I){const o=I.out||I.parentI?.out;if(o)return{x:o.x,z:o.z}}const p=drive.on?drive.st:G.player?.group.position;return p?{x:p.x,z:p.z}:null}
function speed(){return drive.on?Math.hypot(drive.st.vx,drive.st.vz):G.player?.speed||0}
/* un lieu au hasard parmi certains genres, à une distance donnée d'un point */
function pickPlace(kinds,from,dmin,dmax,not){const C=[],all=[];for(const p of allPlaces(k=>kinds.includes(k))){if(not&&p.b===not)continue;const d=doorOf(p.z,p.b),dist=Math.hypot(d.x-from.x,d.z-from.z);const o={...p,x:d.x+d.nx*3,z:d.z+d.nz*3,dist};all.push(o);if(dist>=dmin&&dist<=dmax)C.push(o)}
 if(C.length)return C[Math.floor(Math.random()*C.length)];if(!all.length)return null;all.sort((a,b)=>Math.abs(a.dist-(dmin+dmax)/2)-Math.abs(b.dist-(dmin+dmax)/2));return all[Math.floor(Math.random()*Math.min(4,all.length))]}
const nameOf=p=>placeName(p.z,p.b,p.k);

/* ======================= Les offres ======================= */
const TYPES={
 food:{ic:'🍕',n:'Livraison de repas',d:'Récupère une commande dans un resto et livre-la avant que ça refroidisse. À pied ou en voiture.'},
 taxi:{ic:'🚕',n:'Taxi',d:'Un client t’attend au bord de la route. Conduis-le à destination, vite et sans casse : il laisse un pourboire.',car:true},
 race:{ic:'🏁',n:'Course contre la montre',d:'Franchis tous les anneaux avant la fin du chrono. Plus tu es rapide, plus ça paie.',car:true},
 heist:{ic:'💰',n:'Contrat de braquage',d:'Un commanditaire veut une cible précise. Braque-la (arme en main), puis sème la police : il double ta part.'}};
function makeOffers(){const h=here();if(!h)return[];const O=[];
 const a=pickPlace(['food'],h,100,650),b=a&&pickPlace(['house','apart','office','hotel'],a,220,1000,a.b);
 if(a&&b){const d=Math.hypot(a.x-h.x,a.z-h.z)+Math.hypot(b.x-a.x,b.z-a.z);O.push({t:'food',a,b,pay:Math.round(60+Math.hypot(b.x-a.x,b.z-a.z)*.22),info:nameOf(a)+' → '+nameOf(b)+' · '+fmtD(d)})}
 O.push({t:'taxi',pay:0,info:'Client à proximité · 150 à 500 €'});
 O.push({t:'race',pay:0,info:'Parcours de 0,8 à 1,8 km · jusqu’à 700 €'});
 const cds=G.heistCD||{};const t=pickPlace(['bank','shop','gas','pharma','food','museum'],h,150,1400);
 if(t)O.push({t:'heist',a:t,pay:0,info:KINDS[t.k].ic+' '+nameOf(t)+' · '+fmtD(t.dist)+(t.k==='bank'?' · gros coup':'')});
 return O}

/* ======================= Démarrage / fin ======================= */
function hasCar(){return drive.on}
function accept(o){unlockAudio();if(J.job)abort(true);if(TYPES[o.t].car&&!hasCar()){G.ui.toast?.('Il te faut une voiture : monte dans la tienne (E) ou ouvre le garage (G)');return}
 const j={t:o.t,ic:TYPES[o.t].ic,n:TYPES[o.t].n,stage:0,time:null,el:0,o};J.job=j;closePhone();
 if(o.t==='food'){j.a=o.a;j.b=o.b;goTo(j,o.a,'Récupère la commande · '+nameOf(o.a))}
 else if(o.t==='taxi'){if(!taxiStart(j)){J.job=null;G.ui.toast?.('Pas de client dans le coin, essaie plus près des rues');return}}
 else if(o.t==='race'){if(!raceStart(j)){J.job=null;G.ui.toast?.('Pas de parcours possible ici : va sur une route');return}}
 else if(o.t==='heist'){j.a=o.a;goTo(j,o.a,'Braque · '+nameOf(o.a))}
 G.ui.banner?.(j.ic+' '+j.n,j.step);pickup();hud()}
function goTo(j,p,step){j.tgt={x:p.x,z:p.z,label:p.label||nameOf(p)};j.step=step;J.tok++;setWaypoint(j.tgt.x,j.tgt.z,j.tgt.label,{quiet:true,job:J.tok})}
function finish(pay,why){const j=J.job;if(!j)return;pay=Math.round(pay);S.cash=(S.cash??0)+pay;const st=S.jobs||(S.jobs={n:0,earned:0,best:{}});st.n++;st.earned+=pay;save();G.ui.cash?.();cashSound();
 G.ui.banner?.('MISSION RÉUSSIE · +'+fmt(pay),why||'');cleanup()}
function fail(why){if(!J.job)return;beep();G.ui.banner?.('MISSION RATÉE',why||'');cleanup()}
function abort(silent){if(!J.job)return;if(!silent)G.ui.toast?.('Mission abandonnée');cleanup()}
function cleanup(){const j=J.job;J.job=null;if(gps.wp?.job)clearWaypoint();if(j?.client){const p=j.client;setTimeout(()=>p.group.parent?.remove(p.group),j.stage>=2?5000:0)}for(const r of J.rings)scene.remove(r);J.rings=[];hud()}
/* crochets appelés par gta.js / interiors.js */
export function jobHeistDone(I){const j=J.job;if(j?.t==='heist'&&j.stage<=1&&I?.b===j.a.b){j.stage=2;j.step='Sème la police pour encaisser (le commanditaire double ta part)';clearWaypoint();hud()}}
export function jobEscaped(bag){const j=J.job;if(j?.t==='heist'&&j.stage===2)finish(Math.max(600,bag),'Le commanditaire a payé ta part')}
export function jobFailed(why){if(J.job)fail(why)}

/* ======================= Taxi ======================= */
function taxiStart(j){const g=_dbg.graph(),h=here(),C=[];for(let i=0;i<g.n;i+=3){if(g.ped[i])continue;const d=Math.hypot(g.X[i]-h.x,g.Z[i]-h.z);if(d>90&&d<380)C.push(i)}
 for(let k=0;k<30&&C.length;k++){const i=C[Math.floor(Math.random()*C.length)],nb=g.adj[i][0];if(nb==null)continue;const dx=g.X[nb]-g.X[i],dz=g.Z[nb]-g.Z[i],L=Math.hypot(dx,dz)||1;
  for(const s of [1,-1]){const x=g.X[i]-dz/L*5*s,z=g.Z[i]+dx/L*5*s;if(blocked(x,z,.4))continue;
   const p=new Person(defaultLook('taxi'+Math.random(),null,false),{q:.7});scene.add(p.group);p.pos={x,z};p.group.position.set(x,groundY(x,z),z);j.client=p;j.wait=0;
   goTo(j,{x:g.X[i],z:g.Z[i],label:'Client'},'Va chercher le client (il fait signe)');return true}}
 return false}
function taxiUpd(j,dt,h){const p=j.client;if(!p)return;
 if(j.stage===0){p.update(dt);const t=drive.on?drive.st:null;if(t){const yaw=Math.atan2(t.x-p.pos.x,t.z-p.pos.z);p.group.rotation.y=yaw}if((j.wait-=dt)<0){j.wait=3;p.play('salut',2.2)}
  const d=Math.hypot(p.pos.x-h.x,p.pos.z-h.z);if(d<13&&drive.on&&speed()<3.5){p.group.visible=false;doorSnd();j.stage=1;j.dmg0=drive.st.dmg||0;j.off=0;
   const dst=pickPlace(['bank','police','hospital','station','hotel','food','shop','cinema','museum','townhall','school','arcade','library','culture','church'],h,350,1500);
   if(!dst){fail('Le client a changé d’avis');return}j.dst=dst;const D=Math.hypot(dst.x-h.x,dst.z-h.z);goTo(j,dst,'Dépose le client · '+nameOf(dst));j.time=j.max=Math.round(D*1.5/11+25);j.D=D;
   G.ui.toast?.('« '+['Bonjour ! ','Salut, '][Math.random()*2|0]+nameOf(dst)+', s’il vous plaît. »')}}
 else if(j.stage===1){if(!drive.on){j.off+=dt;if(j.off>10){fail('Le client est parti à pied');return}if(j.off<dt*1.5)G.ui.toast?.('Remonte dans la voiture, le client attend !')}else j.off=0;
  const dm=(drive.st.dmg||0)-j.dmg0;if(dm>(j.lastDm||0)+4){j.lastDm=dm;G.ui.toast?.(['« Hé ! Doucement ! »','« Vous êtes fou ?! »','« Ma nuque… »','« Je vais pas vous noter 5 étoiles… »'][Math.random()*4|0])}
  if(Math.hypot(j.tgt.x-h.x,j.tgt.z-h.z)<15&&drive.on&&speed()<4){const st=drive.st,s=Math.sin(st.yaw),c=Math.cos(st.yaw),x=st.x+c*2.2,z=st.z-s*2.2;p.pos={x,z};p.group.position.set(x,groundY(x,z),z);p.group.visible=true;p.play('salut',2);doorSnd();j.stage=2;
   const tip=Math.max(0,1-dm/35)*(j.time>0?1:.3),base=45+j.D*.28;finish(base+base*.6*tip,'Course '+fmt(base)+(tip>.05?' · pourboire '+fmt(base*.6*tip):' · pas de pourboire'))}}}

/* ======================= Course ======================= */
const RING_G=()=>new THREE.TorusGeometry(5.6,.32,8,40);
function raceStart(j){const g=_dbg.graph(),h=here(),s=_dbg.nearestNode(h.x,h.z,true);if(!s||s.d>40)return false;
 for(let k=0;k<10;k++){const C=[];for(let i=0;i<g.n;i+=5){if(g.ped[i])continue;const d=Math.hypot(g.X[i]-h.x,g.Z[i]-h.z);if(d>550&&d<1300)C.push(i)}if(!C.length)return false;
  const t=C[Math.floor(Math.random()*C.length)],P=_dbg.astar(s.i,t,true);if(!P||P.length<8)continue;let L=0;const cps=[];let acc=0;
  for(let i=1;i<P.length;i++){const d=Math.hypot(P[i][0]-P[i-1][0],P[i][1]-P[i-1][1]);L+=d;acc+=d;if(acc>=140||i===P.length-1){acc=0;const a=P[Math.max(0,i-1)],b=P[Math.min(P.length-1,i+1)];cps.push({x:P[i][0],z:P[i][1],yaw:Math.atan2(b[0]-a[0],b[1]-a[1])})}}
  if(L<500||L>2200||cps.length<3)continue;
  j.cps=cps;j.ci=0;j.L=L;j.max=Math.round(L/12.5+12);j.count=3.2;j.step='Prépare-toi…';
  for(let i=0;i<2;i++){const m=new THREE.Mesh(RING_G(),new THREE.MeshBasicMaterial({color:i?0xffffff:0xffd23f,transparent:true,opacity:i?.28:.85,depthWrite:false}));scene.add(m);J.rings.push(m)}
  placeRings(j);return true}
 return false}
function placeRings(j){for(let i=0;i<2;i++){const c=j.cps[j.ci+i],m=J.rings[i];m.visible=!!c;if(!c)continue;m.position.set(c.x,groundY(c.x,c.z)+5.2,c.z);m.rotation.set(0,c.yaw,0);m.scale.setScalar(i?.8:1);if(j.ci+i===j.cps.length-1)m.material.color.set(i?0xffffff:0x46e07a)}
 const c=j.cps[j.ci];J.tok++;j.tgt={x:c.x,z:c.z,label:'Anneau '+(j.ci+1)+'/'+j.cps.length};setWaypoint(c.x,c.z,j.tgt.label,{quiet:true,job:J.tok})}
function raceUpd(j,dt,h){if(j.count>0){const was=Math.ceil(j.count);j.count-=dt;const n=Math.ceil(j.count);if(n!==was&&n>0){beep();big(String(n))}if(j.count<=0){ding();big('PARTEZ !');G.ui.toast?.(fmtD(j.L)+' · '+j.cps.length+' anneaux');j.time=j.max;j.step='Franchis les anneaux'}return}
 if(!drive.on){j.off=(j.off||0)+dt;if(j.off>8){fail('Tu as quitté la voiture');return}}else j.off=0;
 J.rings[0].rotation.z+=dt*.8;const c=j.cps[j.ci];if(Math.hypot(c.x-h.x,c.z-h.z)<11.5){j.ci++;pickup(.8);if(j.ci>=j.cps.length){const used=j.max-j.time,best=(S.jobs?.best?.race)||0;
   const pay=150+j.L*.2*(1+j.time/j.max);finish(pay,'Temps '+fmtT(used)+' · '+(j.time/j.max>.3?'or 🥇':j.time/j.max>.12?'argent 🥈':'bronze 🥉'));return}placeRings(j)}}

function big(t){css();let e=document.getElementById('jcd');if(!e){e=document.createElement('div');e.id='jcd';document.body.append(e)}e.textContent=t;e.classList.remove('on');void e.offsetWidth;e.classList.add('on')}
/* ======================= Boucle ======================= */
let hudT=0,bound=false;
export function updJobs(dt){if(!bound){bound=true;bind()}const j=J.job;if(!j||!G.started)return;const h=here();if(!h)return;
 if(j.time!=null){j.time-=dt;if(j.time<=0&&!j.late){if(j.t==='race'){fail('Temps écoulé');return}j.late=true;beep();G.ui.toast?.('En retard ! La paie sera réduite')}}
 if(j.tgt&&(!gps.wp||!gps.wp.job)&&j.t!=='heist'){J.tok++;setWaypoint(j.tgt.x,j.tgt.z,j.tgt.label,{quiet:true,job:J.tok})}
 if(j.t==='food'){const r=drive.on?14:4.5;if(Math.hypot(j.tgt.x-h.x,j.tgt.z-h.z)<r&&!G.inside){if(j.stage===0){j.stage=1;pickup();const d=Math.hypot(j.b.x-h.x,j.b.z-h.z);j.D=d;j.time=j.max=Math.round(d*1.45/(drive.on?10:4.6)+20);goTo(j,j.b,'Livre la commande · '+nameOf(j.b));G.ui.toast?.('🍕 Commande récupérée ! '+fmtT(j.time)+' pour livrer')}
   else{const base=55+j.D*.22;finish(j.late?base*.45:base*(1+.5*j.time/j.max),j.late?'Livré en retard':'Livré chaud ! pourboire '+fmt(base*.5*j.time/j.max))}}}
 else if(j.t==='taxi')taxiUpd(j,dt,h);
 else if(j.t==='race')raceUpd(j,dt,h);
 else if(j.t==='heist'){if(j.stage===0&&G.inside?.b===j.a.b){j.stage=1;clearWaypoint();j.step='Sors une arme et braque la caisse / le coffre (E)';hud()}
  else if(j.stage===1&&!G.inside&&!gtaState.bag){j.stage=0;goTo(j,j.a,'Braque · '+nameOf(j.a))}
  else if(j.stage===0&&(!gps.wp||!gps.wp.job)){J.tok++;setWaypoint(j.tgt.x,j.tgt.z,j.tgt.label,{quiet:true,job:J.tok})}}
 if((hudT+=dt)>.2){hudT=0;hud()}}

/* ======================= Interface ======================= */
const CSS=`#jobh{position:fixed;right:22px;top:250px;z-index:36;display:flex;align-items:center;gap:12px;padding:8px 14px 8px 12px;border-radius:2px;background:linear-gradient(90deg,rgba(8,10,14,.82),rgba(8,10,14,.6));border-left:3px solid #ffb72b;color:#fff;font:600 14px system-ui,sans-serif;box-shadow:0 8px 28px #0006;pointer-events:none;max-width:min(420px,60vw)}
#jobh .ic{font-size:22px}#jobh b{font:700 17px var(--f2,system-ui);letter-spacing:.04em;text-transform:uppercase}#jobh small{display:block;font-weight:500;opacity:.75;font-size:12.5px}#jobh .tm{font:700 28px var(--f2,system-ui);font-variant-numeric:tabular-nums;min-width:62px;text-align:right}#jobh .tm.red{color:#ff5a5a;animation:jbl .6s infinite alternate}#jobh .ds{opacity:.8;font-size:12px;white-space:nowrap}
@keyframes jbl{to{opacity:.45}}
#phone .wx{display:flex;align-items:center;gap:6px;margin:10px 4px 0;font-size:12.5px}#phone .wx span{flex:1;opacity:.75}#phone .wx button{background:#ffffff12;border:1px solid #ffffff1c;border-radius:10px;width:40px;height:34px;font-size:17px;cursor:pointer}#phone .wx button.on{background:#c76bff44;border-color:#c76bff}
#jcd{position:fixed;left:50%;top:38%;transform:translate(-50%,-50%);z-index:40;font:800 130px var(--f2,system-ui),sans-serif;color:#fff;text-shadow:0 6px 30px #000c,0 0 2px #000;pointer-events:none;opacity:0;white-space:nowrap}#jcd.on{animation:jcd .95s ease-out forwards}@keyframes jcd{0%{opacity:0;transform:translate(-50%,-50%) scale(1.6)}15%{opacity:1;transform:translate(-50%,-50%) scale(1)}75%{opacity:1}100%{opacity:0;transform:translate(-50%,-50%) scale(.9)}}
#phone{position:fixed;right:22px;bottom:22px;z-index:60;width:330px;max-height:min(640px,86vh);overflow:auto;border-radius:34px;padding:18px 14px 18px;background:linear-gradient(#15171f,#0a0b10);border:6px solid #050507;outline:1px solid #ffffff22;box-shadow:0 20px 60px #000b;color:#eef;font:14px system-ui,sans-serif;animation:phin .25s ease-out}
@keyframes phin{from{transform:translateY(40px);opacity:0}}
#phone .top{display:flex;justify-content:space-between;align-items:center;font-weight:700;margin:0 6px 10px}#phone .top button{background:#ffffff14;border:0;color:#fff;border-radius:50%;width:30px;height:30px;cursor:pointer;font-size:15px}
#phone .st{font-size:12px;opacity:.7;margin:0 6px 10px}
#phone .of{display:block;width:100%;text-align:left;background:#ffffff0a;border:1px solid #ffffff10;border-radius:14px;padding:10px 12px;margin:0 0 8px;color:inherit;cursor:pointer;font:inherit}
#phone .of:hover{background:#ffffff18;border-color:#ffb72b88}#phone .of b{font:700 17px var(--f2,system-ui);letter-spacing:.03em}#phone .of span{display:block;font-size:12.5px;opacity:.75;margin:3px 0}#phone .of em{font-style:normal;font-size:12px;color:#7ee08f}#phone .of i{font-style:normal;font-size:11px;color:#ffcf5a;margin-left:6px}
#phone .cur{background:#2a1640;border:1px solid #c76bff66;border-radius:16px;padding:10px 12px;margin-bottom:10px}#phone .cur button{margin-top:8px;background:#ff5a5a22;border:1px solid #ff5a5a66;color:#fff;border-radius:10px;padding:6px 10px;cursor:pointer;font:inherit}
@media (max-width:760px){#jobh{top:300px;right:10px;max-width:62vw;padding:6px 10px;font-size:12px;gap:8px}#jobh small{font-size:11px}#jcd{font-size:72px}#jobh .tm{font-size:17px;min-width:48px}#phone{left:10px;right:10px;width:auto;bottom:10px}}`;
let cssOn=false;function css(){if(cssOn)return;cssOn=true;const s=document.createElement('style');s.textContent=CSS;document.head.append(s)}
function hud(){css();if(!J.el){J.el=document.createElement('div');J.el.id='jobh';document.body.append(J.el)}
 const j=J.job;J.el.style.display=j&&G.mode==='explore'&&G.started?'':'none';if(!j)return;const h=here(),d=j.tgt&&h?Math.hypot(j.tgt.x-h.x,j.tgt.z-h.z):null;
 J.el.innerHTML=`<span class="ic">${j.ic}</span><div><b>${esc(j.n)}</b><small>${esc(j.step||'')}</small></div>${d!=null&&!(j.t==='heist'&&j.stage)?`<span class="ds">${fmtD(gps.wp?.job?gps.len||d:d)}</span>`:''}${j.time!=null?`<span class="tm${j.time<15?' red':''}">${fmtT(j.time)}</span>`:j.count>0?`<span class="tm">${Math.ceil(j.count)}</span>`:''}`}
export function openPhone(){css();if(J.ph){closePhone();return}if(!G.started||G.mode!=='explore')return;unlockAudio();pickup(.4);J.offers=makeOffers();const st=S.jobs||{n:0,earned:0};
 J.ph=document.createElement('div');J.ph.id='phone';const j=J.job;
 J.ph.innerHTML=`<div class="top"><span>📱 Petits boulots</span><button data-x>✕</button></div><div class="st">${st.n} mission${st.n>1?'s':''} réussie${st.n>1?'s':''} · ${fmt(st.earned)} gagnés</div>`+
  (j?`<div class="cur"><b>${j.ic} ${esc(j.n)}</b><div style="font-size:12.5px;opacity:.8;margin-top:3px">${esc(j.step||'')}</div><button data-ab>Abandonner</button></div>`:'')+
  J.offers.map((o,i)=>{const T=TYPES[o.t];return`<button class="of" data-i="${i}"><b>${T.ic} ${T.n}</b>${T.car&&!drive.on?'<i>🚗 voiture</i>':''}<span>${esc(T.d)}</span><span>${esc(o.info)}</span>${o.pay?`<em>≈ ${fmt(o.pay)} et plus</em>`:''}</button>`}).join('')+
  `<div class="wx"><span>Météo</span>${Object.entries(WEATHER_MODES).map(([k,v])=>`<button data-w="${k}" class="${W.mode===k?'on':''}" title="${v}">${v.split(' ')[0]}</button>`).join('')}</div><div class="st" style="margin-top:6px">Touche J pour ouvrir / fermer · M pour la carte</div>`;
 J.ph.onclick=e=>{const w=e.target.closest('[data-w]');if(w){setWeather(w.dataset.w);J.ph.querySelectorAll('[data-w]').forEach(b=>b.classList.toggle('on',b===w));return}if(e.target.closest('[data-x]'))closePhone();else if(e.target.closest('[data-ab]')){abort();closePhone()}else{const b=e.target.closest('[data-i]');if(b)accept(J.offers[+b.dataset.i])}};
 document.body.append(J.ph)}
export function closePhone(){J.ph?.remove();J.ph=null}
function bind(){G.jobs={heistDone:jobHeistDone,escaped:jobEscaped,failed:jobFailed};addEventListener('keydown',e=>{if(e.target.closest?.('input,textarea,select')||!G.started)return;if(e.code==='KeyJ'&&G.mode==='explore'){openPhone()}else if(e.code==='Escape'&&J.ph)closePhone()});
 const vb=document.getElementById('vbtn');if(vb&&!document.getElementById('b-job')){const b=document.createElement('button');b.className='glass';b.id='b-job';b.innerHTML='<svg class="i" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round"><rect x="6.5" y="2.5" width="11" height="19" rx="2.5"/><path d="M10.5 18.5h3"/></svg><span>Téléphone</span><kbd>J</kbd>';b.onclick=openPhone;vb.append(b)}}
