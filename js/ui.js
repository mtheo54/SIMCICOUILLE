/* ui.js — interface : écran d'accueil, carte du joueur, barre d'outils de construction, catalogue,
   panneau latéral (Ma ville, Membres, Carte, Musique, Réglages), invites d'action, joystick mobile. */
import * as THREE from '../vendor/three.module.min.js';
import {renderer,camera,Q,setQuality,QP} from './render.js';
import {toggleFP,chooseVehicle} from './game.js';
import {G,boot,loop,spawnPeople,spawnPlayer,visitZone,teleport,contextAction,moveZone,slotOwner,makeZone,sendToPrison,zoneOf,groundY,blocked} from './game.js';
import {B,TOOLS,DECOS,TERRAIN_MODES,enterBuild,exitBuild,setTool,pickType,rotate,reroll,setPal,delSel,moveSel,undo,redo,thumb,pointerDown,pointerMove,pointerUp,myZone,resetZone,setRoadType,setRoadWidth} from './builder.js';
import {ROAD_TYPES,bez,roadPreview} from './roads.js';
import {PROJECTS,MINISTRIES,canRun,ministerOf,toggleProject} from './projects.js';
import {openCreator} from './creator.js';
import {zones,wildZone} from './city.js';
import {CATS,TYPES,typeOf,PALETTES,TILE} from './buildings.js';
import {NS,CAP,slotOrigin,SLOT,RAIL,HW,RIVERS,LAKE,SITES,PRISON_P} from './world.js';
import {ASM} from './assembly.js';
import {PRISON} from './landscape.js';
import {train,trainOn} from './traffic.js';
import {S,save,load,setData,meM,memberById,roleOf,isPrem,themeOf,TH,zoneSizeOf,projectOn} from './data.js';
import * as data from './data.js';
import {$,$$,esc,initials,MOBILE,clamp} from './util.js';

const D=()=>data.DATA;
/* ---------- Icônes (traits simples) ---------- */
const I={
 select:'<path d="M5 3l14 8-6 2-2 6z"/>',road:'<path d="M8 3L5 21M16 3l3 18M12 4v3M12 10v3M12 16v3"/>',path:'<circle cx="7" cy="18" r="2"/><circle cx="12" cy="12" r="2"/><circle cx="17" cy="6" r="2"/>',
 pave:'<rect x="3" y="3" width="8" height="8"/><rect x="13" y="3" width="8" height="8"/><rect x="3" y="13" width="8" height="8"/><rect x="13" y="13" width="8" height="8"/>',
 water:'<path d="M12 3c4 5 6 8 6 11a6 6 0 01-12 0c0-3 2-6 6-11z"/>',grass:'<path d="M4 20c2-5 3-8 3-12M10 20c0-4 1-9 3-13M16 20c0-3 1-6 4-9"/>',
 deco:'<path d="M12 21v-6M12 15l-6-1 6-11 6 11z"/>',bull:'<path d="M4 20h16M6 16l4-10 4 2-4 10M14 8l5 2"/>',
 build:'<path d="M3 21h18M5 21V9l7-5 7 5v12M10 21v-6h4v6"/>',walk:'<circle cx="12" cy="4.5" r="2"/><path d="M12 7v6l-3 8M12 13l3 8M8 10h8"/>',
 map:'<path d="M9 4L3 6v14l6-2 6 2 6-2V4l-6 2z"/><path d="M9 4v14M15 6v14"/>',users:'<circle cx="9" cy="8" r="3"/><path d="M3 20c0-3 3-5 6-5s6 2 6 5"/><circle cx="17" cy="9" r="2.5"/><path d="M16 15c3 0 5 2 5 4"/>',
 music:'<path d="M9 18V5l11-2v13"/><circle cx="6" cy="18" r="3"/><circle cx="17" cy="16" r="3"/>',gear:'<circle cx="12" cy="12" r="3"/><path d="M12 2v3M12 19v3M2 12h3M19 12h3M5 5l2 2M17 17l2 2M5 19l2-2M17 7l2-2"/>',
 city:'<path d="M3 21V10l5-3v14M8 21V4l7 3v14M15 21v-9l6 2v7M3 21h18"/>',sun:'<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M2 12h2M20 12h2M5 5l1.5 1.5M17.5 17.5L19 19M5 19l1.5-1.5M17.5 6.5L19 5"/>',
 undo:'<path d="M9 14L4 9l5-5"/><path d="M4 9h11a5 5 0 010 10h-3"/>',redo:'<path d="M15 14l5-5-5-5"/><path d="M20 9H9a5 5 0 000 10h3"/>',rot:'<path d="M20 12a8 8 0 11-3-6.3"/><path d="M20 4v5h-5"/>',
 dice:'<rect x="4" y="4" width="16" height="16" rx="3"/><circle cx="9" cy="9" r="1"/><circle cx="15" cy="15" r="1"/><circle cx="15" cy="9" r="1"/><circle cx="9" cy="15" r="1"/>',
 trash:'<path d="M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13"/>',move:'<path d="M12 3v18M3 12h18M12 3l-3 3M12 3l3 3M12 21l-3-3M12 21l3-3M3 12l3-3M3 12l3 3M21 12l-3-3M21 12l-3 3"/>',
 close:'<path d="M6 6l12 12M18 6L6 18"/>',car:'<path d="M5 16h14v-4l-2-5H7l-2 5z"/><circle cx="8" cy="17" r="1.6"/><circle cx="16" cy="17" r="1.6"/>',train:'<rect x="6" y="3" width="12" height="13" rx="3"/><path d="M6 10h12M9 20l-2 2M15 20l2 2"/><circle cx="9" cy="13" r="1"/><circle cx="15" cy="13" r="1"/>',
 star:'<path d="M12 3l2.6 5.6 6 .7-4.5 4.1 1.2 6L12 16.5 6.7 19.4l1.2-6L3.4 9.3l6-.7z"/>',home:'<path d="M3 11l9-7 9 7M5 10v10h14V10"/>',play:'<path d="M7 4l13 8-13 8z"/>',pause:'<path d="M7 4h3v16H7zM14 4h3v16h-3z"/>',
 terrain:'<path d="M2 19l6-9 4 5 3-4 7 8z"/><path d="M15 5v4M13 7h4"/>',gov:'<path d="M3 21h18M5 21v-8M9 21v-8M15 21v-8M19 21v-8M3 13h18L12 5z"/>',radio:'<rect x="3" y="9" width="18" height="12" rx="2"/><circle cx="15" cy="15" r="3"/><path d="M7 13h3M7 17h3M6 9l12-6"/>',
 upload:'<path d="M12 16V4M7 9l5-5 5 5M4 20h16"/>',user:'<circle cx="12" cy="8" r="4"/><path d="M4 21c0-4 4-7 8-7s8 3 8 7"/>'};
export const ico=(k,c='')=>`<svg class="i ${c}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">${I[k]||''}</svg>`;
function avatar(m,sz=36){const src=S.pp[m.id]||m.avatar,c=roleOf(m).color;return src?`<img class="av" style="width:${sz}px;height:${sz}px;border-color:${c}" src="${esc(src)}" alt="">`:`<span class="av" style="width:${sz}px;height:${sz}px;border-color:${c};background:${c}33;color:${c}">${esc(initials(m.name))}</span>`}

/* ---------- Toasts / bannière ---------- */
let toastT=0;
G.ui.toast=(t)=>{const e=$('#toast');e.textContent=t;e.classList.add('on');clearTimeout(toastT);toastT=setTimeout(()=>e.classList.remove('on'),3200)};
G.ui.banner=(a,b)=>{const e=$('#banner');e.innerHTML=`<b>${esc(a)}</b><span>${esc(b||'')}</span>`;e.classList.remove('on');void e.offsetWidth;e.classList.add('on')};
G.ui.onZone=(zn)=>{if(G.inAsm)return;if(!zn){return}if(zn.id==='__capital'){G.ui.banner('Capitale',D().server.name);return}const m=memberById(zn.id);if(m)G.ui.banner('Quartier de '+m.name,TH[zn.theme].label+' · '+zn.n+' × '+zn.n+' tuiles')};
G.ui.onZoneChange=()=>{if(panel==='ville')renderPanel()};
G.ui.openPanel=k=>{panel=k;renderPanel();renderTop()};

/* ---------- Écran d'accueil ---------- */
export async function start(o={}){
 const bar=$('#ld-bar'),txt=$('#ld-txt');
 try{await boot((p,t)=>{bar.style.width=(p*100).toFixed(0)+'%';if(t)txt.textContent=t})}catch(e){console.error(e);txt.textContent='Erreur de chargement : '+e.message;return}
 const q=new URLSearchParams(location.search);if(q.has('shot')){G.shotFrames=+(q.get('f')||4);if(q.get('me'))S.me=q.get('me');if(!S.me)S.me=D().members[0].id;enter();if(q.get('mode')==='build')setMode('build');if(q.get('panel')){panel=q.get('panel');renderPanel();renderTop()}if(q.get('cat')){cat=q.get('cat');renderBuild()}
  if(q.get('tp')){const [a,b]=q.get('tp').split(',').map(Number);teleport(a,b)}if(q.get('h'))S.opt.hour=+q.get('h');S.opt.cycle=false;if(q.get('p')){const v=q.get('p').split(',').map(Number);const t=(q.get('t')||'').split(',').map(Number);G.camFix={p:v,t}}if(q.get('creator'))openCreator()}
 loop();if(!q.has('shot')){if(!S.me||!memberById(S.me))S.me=D().members[0].id;enter()}}
function enter(){const mz=zones.get(S.me);if(mz&&!S.cities[S.me]){wildZone(mz);mz.build();import('./traffic.js').then(t=>t.refreshZoneCars(mz));import('./assets.js').then(a=>a.flushProps())}
 $('#loader').classList.add('out');setTimeout(()=>$('#loader').remove(),700);$('#hud').hidden=false;
 spawnPeople();spawnPlayer();G.started=true;refreshMe();renderTop();G.ui.banner('Quartier de '+meM().name,'Bienvenue à '+D().server.name);
 setTimeout(()=>G.ui.toast(MOBILE?'Joystick pour marcher · bouton d’action pour interagir':'ZQSD ou WASD pour marcher · Maj pour courir · E pour interagir · clic pour aller quelque part'),1200)}

/* ---------- Carte du joueur ---------- */
export function refreshMe(){const m=meM();const zn=zones.get(m.id);
 $('#me').innerHTML=`<button class="me-av" id="me-pp" title="Changer ma photo">${avatar(m,52)}<i>${ico('upload')}</i></button>
 <div class="me-t"><b>${esc(m.name)}</b><span><i class="dot" style="background:${roleOf(m).color}"></i>${esc(roleOf(m).name)}${isPrem(m)?' · <em class="prem">Onirique</em>':''}</span>
 <small>Niv. ${m.level} · ${zn?zn.n+' × '+zn.n+' tuiles':''}</small></div><button class="btn sm" id="me-edit">${ico('user')}Apparence</button>`;
 if(G.player&&G.player.label){const p=G.player;p.group.remove(p.label);import('./people.js').then(({labelSprite})=>{const s=labelSprite(m.name,roleOf(m).color,S.pp[m.id]||m.avatar,isPrem(m));s.position.y=1.85;p.group.add(s);p.label=s})}}
G.ui.refreshMe=refreshMe;
document.addEventListener('click',e=>{if(e.target.closest('#me-edit'))openCreator();if(e.target.closest('#me-pp'))$('#pp-file').click()});
$('#pp-file').onchange=e=>{const f=e.target.files[0];if(!f)return;const img=new Image();const url=URL.createObjectURL(f);img.onload=()=>{const c=document.createElement('canvas');c.width=c.height=128;const x=c.getContext('2d');const s=Math.min(img.width,img.height);x.drawImage(img,(img.width-s)/2,(img.height-s)/2,s,s,0,0,128,128);S.pp[S.me]=c.toDataURL('image/jpeg',.85);save();URL.revokeObjectURL(url);refreshMe();G.ui.toast('Photo de profil mise à jour.')};img.src=url;e.target.value=''};

/* ---------- Barre du haut ---------- */
function renderTop(){const b=G.mode==='build';
 $('#top').innerHTML=`<div class="seg"><button class="${!b?'on':''}" data-mode="explore">${ico('walk')}<span>Explorer</span></button><button class="${b?'on':''}" data-mode="build">${ico('build')}<span>Construire</span></button></div>
 <div class="clock"><button class="ib" id="cyc" title="${S.opt.cycle?'Mettre le temps en pause':'Faire défiler le temps'}">${ico(S.opt.cycle?'pause':'play')}</button>${ico('sun','dim')}<input type="range" id="hour" min="0" max="24" step=".1" value="${S.opt.hour}"><b id="hour-t"></b></div>
 <div class="tabs">${[['ville','city','Ma ville'],['gouv','gov','Gouvernement'],['membres','users','Membres'],['carte','map','Carte'],['musique','music','Radio et musique'],['reglages','gear','Réglages']].map(([k,i,n])=>`<button class="ib${panel===k?' on':''}" data-panel="${k}" title="${n}">${ico(i)}</button>`).join('')}</div>`;
 $('#buildbar').hidden=!b;if(b)renderBuild();updClock()}
function updClock(){const h=S.opt.hour,e=$('#hour-t');if(!e)return;e.textContent=String(Math.floor(h)).padStart(2,'0')+':'+String(Math.floor(h%1*60)).padStart(2,'0');const r=$('#hour');if(r&&document.activeElement!==r)r.value=h}
document.addEventListener('click',e=>{const m=e.target.closest('[data-mode]');if(m){setMode(m.dataset.mode);return}
 if(e.target.closest('#cyc')){S.opt.cycle=!S.opt.cycle;save();renderTop()}
 const p=e.target.closest('[data-panel]');if(p){panel=panel===p.dataset.panel?null:p.dataset.panel;renderPanel();renderTop()}});
document.addEventListener('input',e=>{if(e.target.id==='hour'){S.opt.hour=+e.target.value;updClock();save()}});
export function setMode(m){if(m==='build'){if(!enterBuild()){G.ui.toast('Tu n’as pas encore de terrain.');return}G.ui.toast('Clic gauche : outil · clic droit : tourner (ou annuler une route) · molette : zoom · ZQSD : déplacer')}else exitBuild();renderTop()}
addEventListener('keydown',e=>{if(e.target.closest('input,textarea,select')||!G.started)return;if(e.code==='KeyB')setMode(G.mode==='build'?'explore':'build');if(e.code==='KeyM'){panel=panel==='carte'?null:'carte';renderPanel();renderTop()}if(e.code==='Escape'&&panel&&G.mode!=='build'){panel=null;renderPanel();renderTop()}});

/* ---------- Construction : outils, catégories, catalogue ---------- */
let cat=null;
function renderBuild(){const z=myZone();
 $('#buildbar').innerHTML=`<div class="tools">${TOOLS.map(t=>`<button class="tool${B.tool===t.id?' on':''}" data-tool="${t.id}" title="${esc(t.n)} (${t.k}) — ${esc(t.d)}">${ico(t.id)}<span>${t.n}</span></button>`).join('')}
  <i class="sep"></i><button class="tool" id="b-undo" title="Annuler (Ctrl+Z)" ${B.undo.length?'':'disabled'}>${ico('undo')}<span>Annuler</span></button><button class="tool" id="b-redo" title="Rétablir (Ctrl+Y)" ${B.redo.length?'':'disabled'}>${ico('redo')}<span>Rétablir</span></button></div>
  <div class="cats">${CATS.map(c=>`<button class="cat${cat===c.id?' on':''}${c.prem?' prem':''}" data-cat="${c.id}">${esc(c.name)}</button>`).join('')}</div>`;
 const fly=$('#flyout');
 if(B.tool==='road'||(B.tool==='select'&&(B.selRoad>=0||B.selLink>=0))){fly.hidden=false;const R=ROAD_TYPES[B.road.t];
  fly.innerHTML=`<div class="fly-h"><b>${(B.selRoad>=0||B.selLink>=0)?'Route sélectionnée':'Tracer une route'}</b><span>${(B.selRoad>=0||B.selLink>=0)?'Change son type ou sa largeur, ou supprime-la':B.road.curve?'Départ · point de courbure · arrivée':'Départ · arrivée (la suivante repart de là)'} — clic droit ou Échap pour arrêter</span></div>
  <div class="rgroups">${['Piétons','Rues','Grands axes'].map(g=>`<div class="rgrp"><i>${g}</i><div class="rcards">${Object.entries(ROAD_TYPES).filter(([k,t])=>t.g===g).map(([k,t])=>`<button class="rcard${B.road.t===k?' on':''}" data-rt="${k}" title="${esc(t.d)}"><img src="${roadPreview(k)}" alt=""><span>${esc(t.n)}</span></button>`).join('')}</div></div>`).join('')}</div>
  <div class="rbig"><img src="${roadPreview(B.road.t,260,110)}" alt=""><div><b>${esc(R.n)}</b><p>${esc(R.d)}</p><small>${R.cars?'Voitures':'Sans voitures'} · ${R.w} m par défaut (${R.min} à ${R.max} m)${R.lamps?' · lampadaires':''}${R.trees?' · arbres':''}</small></div></div>
  <div class="row ropt">${(B.selRoad>=0||B.selLink>=0)?`<button class="btn sm danger" id="i-del">${ico('trash')}Supprimer</button>`:`<div class="seg sm"><button class="${!B.road.curve?'on':''}" data-curve="0">Droite</button><button class="${B.road.curve?'on':''}" data-curve="1">Courbe <kbd>C</kbd></button></div>`}
  <label class="sl"><span>Largeur <b id="rw-v">${B.road.w.toFixed(1)} m</b></span><input type="range" id="rw" min="${R.min}" max="${R.max}" step=".5" value="${B.road.w}"></label></div>`}
 else if(B.tool==='terrain'){fly.hidden=false;fly.innerHTML=`<div class="fly-h"><b>Relief</b><span>Pinceau rond : maintiens le clic et promène-le · <kbd>Maj</kbd> + molette ou <kbd>[</kbd> <kbd>]</kbd> pour le grossir ou le rapetisser</span></div>
  <div class="decos">${TERRAIN_MODES.map(([k,n])=>`<button class="chip${B.terr.mode===k?' on':''}" data-tm="${k}">${n}</button>`).join('')}</div>
  <div class="row ropt"><label class="sl"><span>Rayon du pinceau <b>${B.terr.size} m</b></span><input type="range" id="ts" min="4" max="80" step="1" value="${B.terr.size}"></label><label class="sl"><span>Force <b>${B.terr.str.toFixed(1)}</b></span><input type="range" id="tf" min=".2" max="3" step=".1" value="${B.terr.str}"></label></div>`}
 else if(B.tool==='water'||B.tool==='grass'){fly.hidden=false;const W_=B.tool==='water';fly.innerHTML=`<div class="fly-h"><b>${W_?'Eau':'Herbe'} · pinceau rond</b><span>Clique ou glisse pour peindre${W_?' un étang, un lac ou une rivière (il rejoint l’eau qu’il touche)':' de la pelouse (efface eau, allées et places)'} · <kbd>Maj</kbd> + molette ou <kbd>[</kbd> <kbd>]</kbd> pour la taille</span></div>
  <div class="row ropt"><div class="seg sm">${[[4,'S'],[12,'M'],[28,'L'],[55,'XL']].map(([v,n])=>`<button class="${B.wsize===v?'on':''}" data-bs="${v}">${n}</button>`).join('')}</div><label class="sl"><span>Rayon du pinceau <b>${B.wsize} m</b></span><input type="range" id="bs" min="4" max="80" step="1" value="${B.wsize}"></label></div>`}
 else if(B.tool==='deco'){fly.hidden=false;fly.innerHTML=`<div class="fly-h"><b>Nature</b><span>Clique ou glisse sur ton terrain pour planter</span></div><div class="decos">${DECOS.map(d=>`<button class="chip${B.deco===d.id?' on':''}" data-deco="${d.id}">${esc(d.n)}</button>`).join('')}</div>`}
 else if(cat){fly.hidden=false;const list=TYPES.filter(t=>t.cat===cat);const prem=isPrem(meM());
  fly.innerHTML=`<div class="fly-h"><b>${esc(CATS.find(c=>c.id===cat).name)}</b><span>${list.length} modèles · chaque pose crée une variante unique</span><button class="ib" data-cat="${cat}">${ico('close')}</button></div>
  <div class="cards">${list.map(t=>`<button class="card${B.type===t.id?' on':''}${t.prem&&!prem?' lock':''}" data-type="${t.id}" title="${esc(t.desc)}"><span class="th" data-th="${t.id}"></span><b>${esc(t.name)}</b><small>${t.w} × ${t.d}${t.prem?' · Onirique':''}</small></button>`).join('')}</div>`;
  $$('#flyout [data-th]').forEach(el=>thumb(el.dataset.th,z?z.theme:'metropole').then(u=>{el.style.backgroundImage=`url(${u})`}))}
 else fly.hidden=true;
 renderInspector()}
function renderInspector(){const el=$('#inspect');const z=myZone();let b=null,title='',desc='';
 let mint=false;if(B.tool==='place'&&B.type){const t=typeOf(B.type);title=t.name;desc=t.desc;mint=!!t.mint}else if(B.sel>=0&&z){b=z.b[B.sel];const t=typeOf(b.t);title=t.name;desc=t.desc;mint=!!t.mint}
 if(!title){el.hidden=true;return}el.hidden=false;const pal=b?b.p:B.pal;
 el.innerHTML=`<b>${esc(title)}</b><p>${esc(desc)}</p>
 <div class="row"><button class="btn sm" id="i-rot">${ico('rot')}Pivoter <kbd>R</kbd></button>${mint?'':`<button class="btn sm" id="i-var">${ico('dice')}Variante <kbd>V</kbd></button>`}</div>
 ${mint?'<p class="hint">Modèle 3D (CC0, mint.gg) : couleurs d’origine.</p>':`<div class="pals"><button class="pal${pal<0?' on':''}" data-pal="-1" title="Automatique (selon l’ambiance)">Auto</button>${PALETTES.map((p,i)=>`<button class="pal${pal===i?' on':''}" data-pal="${i}" title="${esc(p.n)}" style="--a:#${p.w.toString(16).padStart(6,'0')};--b:#${p.r.toString(16).padStart(6,'0')}"></button>`).join('')}</div>`}
 ${b?`<div class="row"><button class="btn sm" id="i-move">${ico('move')}Déplacer</button><button class="btn sm danger" id="i-del">${ico('trash')}Supprimer</button></div>`:`<p class="hint">Clique sur le terrain pour poser. Échap pour annuler.</p>`}`}
B.listeners.add(()=>{if(G.mode==='build')renderBuild()});
document.addEventListener('click',e=>{const t=e.target.closest('[data-tool]');if(t){setTool(t.dataset.tool);if(t.dataset.tool!=='deco')cat=cat;renderBuild();return}
 const c=e.target.closest('[data-cat]');if(c){cat=cat===c.dataset.cat?null:c.dataset.cat;if(B.tool==='deco')setTool('select');renderBuild();return}
 const ty=e.target.closest('[data-type]');if(ty){if(ty.classList.contains('lock')){G.ui.toast('Réservé aux membres Onirique.');return}pickType(ty.dataset.type);return}
 const d=e.target.closest('[data-deco]');if(d){B.deco=d.dataset.deco;renderBuild();return}
 const bs=e.target.closest('[data-bs]');if(bs){B.wsize=+bs.dataset.bs;renderBuild();return}
 const rt=e.target.closest('[data-rt]');if(rt){setRoadType(rt.dataset.rt);return}
 const cv=e.target.closest('[data-curve]');if(cv){B.road.curve=cv.dataset.curve==='1';renderBuild();return}
 const tmo=e.target.closest('[data-tm]');if(tmo){B.terr.mode=tmo.dataset.tm;renderBuild();return}
 const p=e.target.closest('[data-pal]');if(p){setPal(+p.dataset.pal);return}
 if(e.target.closest('#i-rot'))rotate();if(e.target.closest('#i-var'))reroll();if(e.target.closest('#i-del'))delSel();if(e.target.closest('#i-move'))moveSel();
 if(e.target.closest('#b-undo'))undo();if(e.target.closest('#b-redo'))redo()});

/* ---------- Panneau latéral ---------- */
let panel=null;
function renderPanel(){const el=$('#panel');if(!panel){el.hidden=true;return}el.hidden=false;const m=meM();let h='';
 if(panel==='ville'){const z=zones.get(m.id);const s=z?z.stats():null;
  h=`<h3>Ma ville</h3>${z?`<p class="sub">${esc(TH[z.theme].label)} · ${z.n} × ${z.n} tuiles (${(z.n*TILE)} m de côté)</p>
  <div class="stats">${[['Habitants',s.pop],['Emplois',s.jobs],['Bâtiments',s.count],['Arbres',s.trees],['Énergie',s.energy+' / '+s.need],['Bonheur',s.happy+' %']].map(([a,b])=>`<div><small>${a}</small><b>${b}</b></div>`).join('')}</div>
  <div class="bar"><i style="width:${s.happy}%"></i></div><p class="hint">Le bonheur monte avec les parcs, les arbres, la culture et une énergie suffisante. Pas d’argent : construis ce que tu veux.</p>
  <h4>Ambiance</h4><div class="chips">${Object.values(TH).map(t=>`<button class="chip${z.theme===t.id?' on':''}${t.prem&&!isPrem(m)?' lock':''}" data-theme="${t.id}" ${t.prem&&!isPrem(m)?'disabled':''}>${esc(t.label)}</button>`).join('')}</div>
  <div class="row"><button class="btn" data-mode="build">${ico('build')}Construire</button><button class="btn" id="go-home">${ico('home')}Y aller</button></div>
  <h4>Repartir de zéro</h4><div class="row"><button class="btn sm" data-reset="town">Nouvelle ville générée</button><button class="btn sm danger" data-reset="empty">Terrain vide</button></div>`:'<p>Pas de terrain.</p>'}`}
 else if(panel==='gouv'){const mem=D().members;
  h=`<h3>Gouvernement</h3><p class="sub">Chaque ministre lance (ou arrête) les grands projets de son ministère. Le Président peut tout faire.${m.gov?' Toi : <b>'+esc(m.gov)+'</b>.':' Tu n’as pas de ministère : tu peux suivre les projets.'}</p>
  ${Object.entries(MINISTRIES).map(([k,M])=>{const who=ministerOf(k,mem);const ps=PROJECTS.filter(p=>p.min===k);return`<div class="mini"><div class="mini-h"><span class="emo">${M.ico}</span><b>${esc(M.n)}</b><small>${who?esc(who.name):'Poste vacant'}</small></div>
   ${ps.map(p=>{const on=projectOn(p.id),can=canRun(m,p);return`<div class="proj${on?' on':''}"><div><b>${esc(p.n)}</b><small>${esc(p.d)}</small></div>${can?`<button class="btn sm${on?' danger':''}" data-proj="${p.id}">${on?'Arrêter':'Lancer'}</button>`:`<span class="st">${on?'En service':'En attente'}</span>`}</div>`}).join('')}</div>`}).join('')}
  <p class="hint">Les ministres viennent du champ « gov » du city.json (ex. « Ministre des Transports »).</p>`}
 else if(panel==='membres'){const sess=new Set(D().voice);
  h=`<h3>Membres <small>${D().members.length}</small></h3><div class="mlist">${D().members.map(x=>{const st=G.jail.has(x.id)||x.prison?'En prison':sess.has(x.id)?'En séance à l’Assemblée':'Dans son quartier';
   return`<div class="mrow">${avatar(x,38)}<div><b>${esc(x.name)}${isPrem(x)?' <em class="prem">Onirique</em>':''}</b><small><i class="dot" style="background:${roleOf(x).color}"></i>${esc(roleOf(x).name)} · niv. ${x.level}${x.gov?' · '+esc(x.gov):''}</small><small class="st">${st}</small></div>
   <div class="acts"><button class="ib" data-visit="${esc(x.id)}" title="Visiter">${ico('home')}</button>${roleOf(m).rank<=1&&x.id!==m.id?`<button class="ib" data-jail="${esc(x.id)}" title="Envoyer en prison (1 min)">${ico('close')}</button>`:''}</div></div>`}).join('')}</div>`}
 else if(panel==='carte'){h=`<h3>Carte</h3><p class="sub">Clique un quartier pour t’y rendre. Les terrains libres (en vert) peuvent accueillir ton quartier.</p><canvas id="mm" width="560" height="580"></canvas>
  <div class="legend"><span><i style="background:#f5b82e"></i>Capitale</span><span><i style="background:#8fd07a"></i>Libre</span><span><i style="background:#60a5fa"></i>Toi</span><span><i style="background:#f2c14e"></i>Autoroute</span><span><i style="background:#c9a55a"></i>Grand projet</span><span><i class="me-dot"></i>Ta position</span></div>
  <div class="row"><button class="btn sm" id="go-asm">${ico('city')}Assemblée</button><button class="btn sm" id="go-train">${ico('train')}Gare centrale</button><button class="btn sm" id="go-air">${ico('car')}Aéroport</button><button class="btn sm" id="go-radio">${ico('radio')}Radio</button></div>
  <label class="tg"><input type="checkbox" id="mm-move"><span>Déménager mon quartier en cliquant sur un terrain libre</span></label>`}
 else if(panel==='musique'){h=`<h3>Radio du serveur</h3><p class="sub">La Radio de la capitale diffuse les sons partagés par les membres. Ajoute tes fichiers audio pour les écouter pendant la balade.</p>
  <div class="tracks">${D().tracks.map((t,i)=>`<div class="trk"><button class="ib" data-play="${i}" ${t.url?'':'disabled'} title="${t.url?'Lire':'Aucun fichier'}">${ico(cur===i&&!audio.paused?'pause':'play')}</button><div><b>${esc(t.title)}</b><small>${esc(t.artist)}${t.date?' · '+esc(t.date):''}</small></div></div>`).join('')}</div>
  <label class="btn">${ico('upload')}Ajouter des fichiers audio<input type="file" id="aud" accept="audio/*" multiple hidden></label>
  <label class="sl"><span>Volume</span><input type="range" id="vol" min="0" max="1" step=".01" value="${audio.volume}"></label>`}
 else{h=`<h3>Réglages</h3><h4>Qualité graphique</h4><div class="chips">${[['auto','Automatique'],...Object.entries(QP).map(([k,v])=>[k,v.label])].map(([k,n])=>`<button class="chip${(S.opt.quality||'auto')===k?' on':''}" data-q="${k}">${n}</button>`).join('')}</div>
  <p class="hint">${Math.round(Q.fps||0)} images/s · résolution ×${Q.dpr.toFixed(2)} · détecté : ${esc(QP[Q.tier].label)}. « PC modeste » coupe les ombres, réduit la végétation et la distance d’affichage : à choisir sur un vieux PC ou un téléphone.</p>
  <h4>Membre Onirique</h4><label class="tg"><input type="checkbox" id="prem" ${isPrem(m)?'checked':''}><span>Débloquer l’ambiance, les bâtiments et les tenues Onirique</span></label>
  <h4>Données du serveur</h4><p class="hint">Importe le fichier city.json généré par le bot Discord (rôles, membres, salons vocaux, sons).</p>
  <div class="row"><label class="btn sm">${ico('upload')}Importer city.json<input type="file" id="json" accept="application/json,.json" hidden></label><button class="btn sm" id="who">${ico('user')}Changer de membre</button></div>
  <h4>Commandes</h4><ul class="keys"><li><kbd>ZQSD</kbd>/<kbd>WASD</kbd> marcher · <kbd>Maj</kbd> courir · <kbd>Espace</kbd> sauter</li><li><kbd>E</kbd> interagir (s’asseoir, train, voiture)</li><li><kbd>B</kbd> construire · <kbd>M</kbd> carte</li><li>Construction : <kbd>R</kbd> pivoter · <kbd>V</kbd> variante · <kbd>Suppr</kbd> supprimer · <kbd>Ctrl+Z</kbd> annuler</li></ul>`}
 el.innerHTML=`<button class="ib x" data-panel="${panel}">${ico('close')}</button>`+h;if(panel==='carte')drawMap()}
document.addEventListener('click',e=>{
 const th=e.target.closest('[data-theme]');if(th){S.themes[S.me]=th.dataset.theme;const z=zones.get(S.me);z.theme=th.dataset.theme;z.build();import('./assets.js').then(a=>a.flushProps());import('./game.js').then(g=>g.saveZone(z));renderPanel()}
 const rs=e.target.closest('[data-reset]');if(rs){resetZone(rs.dataset.reset);renderPanel()}
 if(e.target.closest('#go-home'))visitZone(S.me);
 const v=e.target.closest('[data-visit]');if(v){if(G.mode==='build')setMode('explore');const id=v.dataset.visit;if(G.jail.has(id)||memberById(id)?.prison)teleport(PRISON.x,PRISON.z-PRISON.d/2-8);else if(new Set(D().voice).has(id))teleport(ASM.x,ASM.z+ASM.R+6);else visitZone(id)}
 const j=e.target.closest('[data-jail]');if(j){sendToPrison(j.dataset.jail,60);G.ui.toast(memberById(j.dataset.jail).name+' part en prison pour une minute.');renderPanel()}
 if(e.target.closest('#go-asm')){if(G.mode==='build')setMode('explore');teleport(ASM.x,ASM.z+ASM.R+8)}
 if(e.target.closest('#go-train')){if(!trainOn()){G.ui.toast('Pas encore de train : le ministère des Transports doit lancer la ligne.');return}if(G.mode==='build')setMode('explore');const s=RAIL.stations[1],P=RAIL.P[s.i];teleport(s.x-P.tz*17,s.z+P.tx*17)}
 if(e.target.closest('#go-air')){if(!projectOn('aeroport')){G.ui.toast('Pas encore d’aéroport : le ministère des Transports doit le construire.');return}if(G.mode==='build')setMode('explore');const s=SITES.aeroport;teleport(s.x-40,s.z-62)}
 const q=e.target.closest('[data-q]');if(q){S.opt.quality=q.dataset.q;setQuality(q.dataset.q);save(true);renderPanel();G.ui.toast('Qualité changée : rechargement pour l’appliquer partout…');sessionStorage.setItem('vs-autoplay','1');setTimeout(()=>location.reload(),1200)}
 const pl=e.target.closest('[data-play]');if(pl)playTrack(+pl.dataset.play);
 const pj=e.target.closest('[data-proj]');if(pj){const id=pj.dataset.proj,on=!projectOn(id),p=PROJECTS.find(q=>q.id===id);G.ui.toast((on?'Projet lancé : ':'Projet arrêté : ')+p.n+(on&&id==='train'?' — relief en travaux…':''));setTimeout(()=>{toggleProject(id,on);import('./assets.js').then(a=>a.flushProps());renderPanel()},30)}
 if(e.target.closest('#go-radio')){if(G.mode==='build')setMode('explore');const cap=zones.get('__capital'),b=cap?.b.find(b=>b.t==='radio');if(b)teleport(cap.ox+b.x*TILE-6,cap.oz+(b.z+1)*TILE)}
 if(e.target.closest('#who')){location.reload()}});
document.addEventListener('change',e=>{
 if(e.target.id==='prem'){S.prem[S.me]=e.target.checked;save();const z=zones.get(S.me);if(z){z.prem=e.target.checked}refreshMe();renderPanel();G.ui.toast(e.target.checked?'Onirique activé.':'Onirique désactivé.')}
 if(e.target.id==='aud'){for(const f of e.target.files){D().tracks.unshift({title:f.name.replace(/\.[^.]+$/,''),artist:meM().name,date:'',url:URL.createObjectURL(f)})}renderPanel()}
 if(e.target.id==='json'){const f=e.target.files[0];if(!f)return;f.text().then(t=>{try{setData(JSON.parse(t));G.ui.toast('Données importées : rechargement…');setTimeout(()=>location.reload(),900)}catch(err){G.ui.toast('Fichier invalide : '+err.message)}})}
 if(e.target.id==='vol'){audio.volume=+e.target.value}});
document.addEventListener('input',e=>{if(e.target.id==='vol')audio.volume=+e.target.value;
 if(e.target.id==='rw'){setRoadWidth(+e.target.value);const v=$('#rw-v');if(v)v.textContent=B.road.w.toFixed(1)+' m'}
 if(e.target.id==='bs'){B.wsize=+e.target.value;e.target.previousElementSibling.querySelector('b').textContent=B.wsize+' m'}
 if(e.target.id==='ts'){B.terr.size=+e.target.value;e.target.previousElementSibling.querySelector('b').textContent=B.terr.size+' m'}
 if(e.target.id==='tf'){B.terr.str=+e.target.value;e.target.previousElementSibling.querySelector('b').textContent=B.terr.str.toFixed(1)}});

/* ---------- Musique ---------- */
const audio=new Audio();audio.volume=.6;let cur=-1;
function playTrack(i){const t=D().tracks[i];if(!t?.url)return;if(cur===i&&!audio.paused){audio.pause()}else{if(cur!==i){audio.src=t.url;cur=i}audio.play().catch(()=>{})}setTimeout(renderPanel,50)}
audio.onended=()=>{const n=D().tracks.findIndex((t,k)=>k>cur&&t.url);if(n>=0)playTrack(n);else renderPanel()};

/* ---------- Mini-carte ---------- */
const MMW=560,MMH=580,MB=4400;let mmScale=0,mmOx=0,mmOz=0;
function drawMap(){const c=$('#mm');if(!c)return;const x=c.getContext('2d'),S8=SLOT*TILE;
 const x0=-MB,z0=-MB*MMH/MMW;mmScale=MMW/(2*MB);mmOx=x0;mmOz=z0;const P=(a,b)=>[(a-x0)*mmScale,(b-z0)*mmScale];
 x.fillStyle='#2c3d26';x.fillRect(0,0,MMW,MMH);x.fillStyle='#5b5f63';x.fillRect(0,0,MMW,P(0,-2900)[1]*.55);
 const poly=(pts,w,col)=>{x.strokeStyle=col;x.lineWidth=w;x.lineJoin='round';x.beginPath();pts.forEach((p,i)=>{const [a,b]=P(p.x,p.z);i?x.lineTo(a,b):x.moveTo(a,b)});x.stroke()};
 x.fillStyle='#3a7fb0';const [lx,lz]=P(LAKE.x,LAKE.z);x.beginPath();x.ellipse(lx,lz,LAKE.rx*mmScale,LAKE.rz*mmScale,0,0,7);x.fill();
 for(const R of RIVERS)poly(R.P,3,'#3a7fb0');
 for(const [k,s] of Object.entries(SITES)){if(k==='capitale'||k==='prison')continue;const [a,b]=P(s.x-s.hw,s.z-s.hd);x.fillStyle=projectOn(k)?'#c9a55a':'rgba(255,255,255,.12)';x.fillRect(a,b,s.hw*2*mmScale,s.hd*2*mmScale)}
 if(trainOn()){poly(RAIL.P,2,'#d8d2c6');for(const s of RAIL.stations){const [a,b]=P(s.x,s.z);x.fillStyle='#fff';x.fillRect(a-3,b-3,6,6)}}
 poly(HW.P,4,'#f2c14e');
 const [px,pz]=P(PRISON_P.x,PRISON_P.z);x.fillStyle='#9a958c';x.fillRect(px-4,pz-3,8,6);
 for(let i=0;i<NS;i++)for(let j=0;j<NS;j++){const o=slotOrigin(i,j),[a,b]=P(o.x,o.z),w=S8*mmScale;const own=slotOwner(i,j),cap=i===CAP[0]&&j===CAP[1];
  x.fillStyle=cap?'#f5b82e':own===S.me?'#60a5fa':own?roleOf(memberById(own)).color+'cc':'rgba(143,208,122,.18)';x.beginPath();x.roundRect(a+.5,b+.5,w-1,w-1,3);x.fill();
  if(!own&&!cap){x.strokeStyle='#8fd07a';x.setLineDash([3,3]);x.lineWidth=1;x.stroke();x.setLineDash([])}
  x.fillStyle='#fff';x.font='600 9px system-ui';x.textAlign='center';const lb=cap?'Capitale':own?memberById(own).name:'';if(lb){x.fillText(lb.length>7?lb.slice(0,6)+'…':lb,a+w/2,b+w/2+3)}}
 for(const r of S.links||[]){const pts=[];for(let k=0;k<=12;k++)pts.push((([u,v])=>({x:u,z:v}))(bez(r,k/12)));poly(pts,ROAD_TYPES[r.t]?.ped?1.2:2,ROAD_TYPES[r.t]?.ped?'#c9b48a':'#e8e4da')}
 const p=G.player?.group.position;if(p){const [a,b]=P(p.x,p.z);x.fillStyle='#fff';x.strokeStyle='#111';x.lineWidth=2;x.beginPath();x.arc(a,b,5,0,7);x.fill();x.stroke()}
 if(trainOn()){const [tx,tz]=P(train.pos.x,train.pos.z);x.fillStyle='#ff5470';x.beginPath();x.arc(tx,tz,4,0,7);x.fill()}}
document.addEventListener('click',e=>{if(e.target.id!=='mm')return;const r=e.target.getBoundingClientRect();const wx=(e.clientX-r.left)*(MMW/r.width)/mmScale+mmOx,wz=(e.clientY-r.top)*(MMH/r.height)/mmScale+mmOz;
 for(let i=0;i<NS;i++)for(let j=0;j<NS;j++){const o=slotOrigin(i,j);if(wx>=o.x&&wx<o.x+SLOT*TILE&&wz>=o.z&&wz<o.z+SLOT*TILE){const own=slotOwner(i,j);
  if($('#mm-move')?.checked&&!own&&!(i===CAP[0]&&j===CAP[1])){if(G.mode==='build')setMode('explore');moveZone(meM(),i,j);visitZone(S.me);G.ui.toast('Quartier déménagé.');drawMap();return}
  if(G.mode==='build')setMode('explore');if(own)visitZone(own);else teleport(o.x+SLOT*TILE/2,o.z+SLOT*TILE/2);return}}
 if(G.mode==='build')setMode('explore');teleport(wx,wz)});

/* ---------- Souris sur la scène ---------- */
const cv=renderer.domElement;let down=null;
cv.addEventListener('pointerdown',e=>{down={x:e.clientX,y:e.clientY,b:e.button};if(G.mode==='build'){pointerDown(e)}G.dragging=true});
cv.addEventListener('pointermove',e=>{if(G.mode==='build')pointerMove(e)});
addEventListener('pointerup',e=>{G.dragging=false;if(G.mode==='build'){pointerUp(e);down=null;return}
 if(down&&e.target===cv&&down.b===0&&Math.hypot(e.clientX-down.x,e.clientY-down.y)<6&&G.player&&!G.seat&&!G.riding&&!G.aim&&!(G.armed?.()&&e.pointerType!=='touch')){const r=cv.getBoundingClientRect();const ray=new THREE.Raycaster();ray.setFromCamera(new THREE.Vector2((e.clientX-r.left)/r.width*2-1,-(e.clientY-r.top)/r.height*2+1),camera);
  const y=G.player.group.position.y;const h=new THREE.Vector3();if(ray.ray.intersectPlane(new THREE.Plane(new THREE.Vector3(0,1,0),-y),h)&&h.distanceTo(G.player.group.position)<80)G.walkTo=[h.x,h.z]}down=null});
cv.addEventListener('contextmenu',e=>e.preventDefault());

/* ---------- Invite d'action, horloge, mini-carte : à chaque image ---------- */
let acc=0,topT=performance.now();
addEventListener('mousemove',e=>{if(e.clientY<130||e.clientX<380&&e.clientY<110)topT=performance.now()});addEventListener('keydown',e=>{if(e.code==='Escape')topT=performance.now()});
G.ui.frame=(dt)=>{if(!G.started)return;acc+=dt;
 const a=G.mode==='explore'?contextAction():null,el=$('#act');
 if(a){el.hidden=false;const k=a.label;if(el.dataset.k!==k){el.dataset.k=k;el.innerHTML=`${MOBILE?'':'<kbd>E</kbd>'}<span>${esc(k)}</span>`}el.classList.toggle('off',!a.go)}else el.hidden=true;
 if(acc>.5){acc=0;document.body.classList.toggle('calm',!MOBILE&&G.mode==='explore'&&!panel&&!G.inside&&performance.now()-topT>6000);const vb=$('#vbtn');vb.hidden=G.mode!=='explore';$('#b-fp').classList.toggle('on',!!G.fp);updClock();if(panel==='carte')drawMap()}};
$('#act').onclick=()=>{const a=contextAction();a?.go?.()};
$('#b-fp').onclick=e=>{e.currentTarget.blur();toggleFP()};$('#b-gar').onclick=e=>{e.currentTarget.blur();chooseVehicle()};

/* ---------- Joystick mobile ---------- */
if(MOBILE||matchMedia('(pointer:coarse)').matches){const j=$('#joy'),k=j.querySelector('i');j.hidden=false;let id=null,cx=0,cy=0;
 j.addEventListener('pointerdown',e=>{id=e.pointerId;const r=j.getBoundingClientRect();cx=r.left+r.width/2;cy=r.top+r.height/2;j.setPointerCapture(id);mv(e)});
 const mv=e=>{if(e.pointerId!==id)return;let dx=(e.clientX-cx)/50,dy=(e.clientY-cy)/50;const l=Math.hypot(dx,dy);if(l>1){dx/=l;dy/=l}G.joy={x:dx,y:-dy};k.style.transform=`translate(${dx*40}px,${dy*40}px)`};
 j.addEventListener('pointermove',mv);j.addEventListener('pointerup',()=>{id=null;G.joy=null;k.style.transform=''})}
