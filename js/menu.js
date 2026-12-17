/* menu.js — écran titre façon jeu de baston / JRPG stylé / jeu de glisse graffiti :
   JOUER · PERSONNAGE (grille des membres) · GRAPHISMES (Qualité ↔ Performance) · COMMANDES.
   Il s'affiche AVANT de charger le moteur 3D : la qualité choisie s'applique dès la création du rendu. */
import {S,load,save,roleOf} from './data.js';
import * as data from './data.js';
import {MOBILE} from './util.js';

const $=s=>document.querySelector(s),esc=s=>String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const initials=n=>String(n||'?').replace(/[^\p{L}\p{N} ]/gu,'').trim().split(/\s+/).map(w=>w[0]).join('').slice(0,2).toUpperCase()||'?';
const TIERS=[
 {k:'haute',n:'QUALITÉ',s:'Haute',beau:5,flu:2,d:'Ombres fines, forêts denses, grande distance de vue. Pour un PC avec une vraie carte graphique.'},
 {k:'equilibre',n:'ÉQUILIBRÉ',s:'Équilibrée',beau:4,flu:3,d:'Le bon compromis : jolie et fluide sur la plupart des ordinateurs récents.'},
 {k:'eco',n:'PERFORMANCE',s:'Économie',beau:3,flu:4,d:'Moins d’arbres et de passants, ombres simples. Pour un portable ou un PC de bureau.'},
 {k:'mini',n:'ULTRA LÉGER',s:'PC modeste',beau:2,flu:5,d:'Sans ombres, vue plus courte, résolution réduite. Pour les petits PC et les vieux téléphones.'}];
const ITEMS=[['play','JOUER','Entrer dans la ville'],['char','PERSONNAGE','Qui es-tu sur le serveur ?'],['gfx','GRAPHISMES','Qualité ou performance'],['keys','COMMANDES','Comment on joue']];

/* même détection que le moteur (sans le charger) */
function detect(){let gpu='';try{const g=document.createElement('canvas').getContext('webgl');const e=g&&g.getExtension('WEBGL_debug_renderer_info');gpu=e?g.getParameter(e.UNMASKED_RENDERER_WEBGL):''}catch(e){}
 const cores=navigator.hardwareConcurrency||4,mem=navigator.deviceMemory||8;
 if(/SwiftShader|llvmpipe|Software|Basic Render/i.test(gpu))return'mini';
 if(MOBILE)return/Adreno \(TM\) [1-6]|Mali-[GT]\d|PowerVR/i.test(gpu)||mem<=4?'mini':'eco';
 if(/Intel/i.test(gpu)&&!/Arc|Iris Xe/i.test(gpu))return cores<=4||mem<=4?'mini':'eco';
 if(cores<=4||mem<=4)return'eco';
 if(/NVIDIA|GeForce|RTX|Radeon RX|Apple M\d/i.test(gpu))return'haute';
 return'equilibre'}

const st={sec:0,focus:'menu',q:null,rec:'equilibre',ci:0,gi:0,busy:false};
const D=()=>data.DATA;
function avatar(m,cls=''){const src=S.pp[m.id]||m.avatar,c=roleOf(m).color;return src?`<img class="mv-av ${cls}" style="--c:${c}" src="${esc(src)}" alt="">`:`<span class="mv-av ${cls}" style="--c:${c}">${esc(initials(m.name))}</span>`}
const meM=()=>D().members.find(m=>m.id===S.me)||D().members[0];
const tierOf=k=>TIERS.find(t=>t.k===k)||TIERS[1];
const bars=(n,lab)=>`<div class="mv-meter"><span>${lab}</span><i>${[1,2,3,4,5].map(i=>`<b class="${i<=n?'on':''}"></b>`).join('')}</i></div>`;

export function menu(){window.__menu=true;load();st.rec=detect();st.q=(S.opt.quality&&S.opt.quality!=='auto'&&tierOf(S.opt.quality).k===S.opt.quality)?S.opt.quality:st.rec;
 if(!S.me||!D().members.some(m=>m.id===S.me))S.me=D().members[0].id;st.ci=Math.max(0,D().members.findIndex(m=>m.id===S.me));st.gi=TIERS.findIndex(t=>t.k===st.q);
 const L=$('#loader');L.innerHTML=`<div class="mv-bg"><i class="mv-stripes"></i><i class="mv-dots"></i><i class="mv-slash"></i></div>
 <header class="mv-title"><span class="mv-tag">${esc(D().server.name)}</span><h1><b>VILLE</b><em>DU SERVEUR</em></h1></header>
 <nav class="mv-menu" id="mv-menu">${ITEMS.map(([k,n,s],i)=>`<button class="mv-it" data-i="${i}" style="--d:${i}"><b>${n}</b><small>${s}</small></button>`).join('')}</nav>
 <section class="mv-panel" id="mv-panel"></section>
 <footer class="mv-foot"><span><kbd>↑</kbd><kbd>↓</kbd> Choisir</span><span><kbd>Entrée</kbd> Valider</span><span><kbd>Échap</kbd> Retour</span><span class="mv-ver">v9</span></footer>
 <div class="mv-load" id="mv-load" hidden><div class="mv-wipe"></div><div class="mv-lbox"><h2>CHARGEMENT<em>…</em></h2><div class="mv-prog"><i id="ld-bar"></i></div><div id="ld-txt">Chargement du moteur…</div><div id="ld-err"></div><p class="mv-tip" id="mv-tip"></p></div></div>`;
 L.classList.add('mv');render();
 L.addEventListener('click',onClick);addEventListener('keydown',onKey);
 if(sessionStorage.getItem('vs-autoplay')){sessionStorage.removeItem('vs-autoplay');play()}}

function render(){$$('.mv-it').forEach((b,i)=>{b.classList.toggle('on',i===st.sec);b.classList.toggle('dim',st.focus!=='menu'&&i!==st.sec)});
 const P=$('#mv-panel'),k=ITEMS[st.sec][0],m=meM(),t=tierOf(st.q);P.className='mv-panel p-'+k+(st.focus==='panel'?' focus':'');
 if(k==='play')P.innerHTML=`<div class="mv-card mv-play"><div class="mv-who">${avatar(m,'big')}<div><small>TU JOUES</small><b>${esc(m.name)}</b><span style="color:${roleOf(m).color}">${esc(roleOf(m).name)}</span></div></div>
  <div class="mv-sum"><div><small>GRAPHISMES</small><b>${t.n}</b><span>${t.s}${t.k===st.rec?' · recommandé':''}</span></div><div><small>TON QUARTIER</small><b>64 × 64</b><span>tuiles à construire</span></div></div>
  <button class="mv-go" id="mv-go"><b>JOUER</b><small>Entrée</small></button></div>`;
 else if(k==='char')P.innerHTML=`<div class="mv-card"><h3>CHOISIS TON PERSONNAGE</h3><div class="mv-roster" id="mv-roster">${D().members.map((mm,i)=>`<button class="mv-fighter${mm.id===S.me?' on':''}${st.focus==='panel'&&i===st.ci?' cur':''}" data-ci="${i}" style="--c:${roleOf(mm).color}">${avatar(mm)}<b>${esc(mm.name)}</b><small>${esc(roleOf(mm).name)}</small>${mm.id===S.me?'<em class="mv-p1">P1</em>':''}</button>`).join('')}</div></div>`;
 else if(k==='gfx')P.innerHTML=`<div class="mv-card"><h3>GRAPHISMES <small>Qualité ↔ Performance</small></h3><div class="mv-tiers">${TIERS.map((x,i)=>`<button class="mv-tier${x.k===st.q?' on':''}${st.focus==='panel'&&i===st.gi?' cur':''}" data-q="${x.k}" data-gi="${i}" style="--d:${i}">
  ${x.k===st.rec?'<em class="mv-rec">RECOMMANDÉ</em>':''}<b>${x.n}</b><small>${x.s}</small>${bars(x.beau,'Beauté')}${bars(x.flu,'Fluidité')}<p>${x.d}</p></button>`).join('')}</div>
  <p class="mv-note">Recommandé pour cet appareil : <b>${tierOf(st.rec).n}</b>. Tu pourras changer plus tard dans Réglages.</p></div>`;
 else P.innerHTML=`<div class="mv-card mv-keys"><h3>COMMANDES</h3><ul>
  <li><kbd>ZQSD</kbd>/<kbd>WASD</kbd><span>Marcher · <kbd>Maj</kbd> courir</span></li><li><kbd>E</kbd><span>Interagir : s’asseoir, monter en voiture, prendre le train, écouter la radio</span></li>
  <li><kbd>1</kbd>–<kbd>6</kbd> ou <kbd>Tab</kbd><span>Choisir une arme (poings, couteau, batte, pistolet, mitraillette, fusil à pompe)</span></li>
  <li><kbd>Clic droit</kbd> maintenu<span>Viser par-dessus l’épaule · <kbd>Clic gauche</kbd> tirer / frapper · <kbd>R</kbd> recharger</span></li>
  <li><kbd>E</kbd> devant une porte<span>Entrer dans le bâtiment (banques, magasins, cafés, immeubles, commissariat, cinéma…)</span></li>
  <li><kbd>M</kbd><span>Grande carte : clique pour poser un repère, le GPS trace l’itinéraire</span></li><li><kbd>J</kbd><span>Téléphone : petits boulots (livraison, taxi, course, braquage) et météo</span></li>
  <li><kbd>G</kbd><span>Garage · <kbd>V</kbd> vue à la 1re personne · <kbd>P</kbd> objets (rampes, barrières…)</span></li>
  <li><kbd>Molette</kbd><span>Zoomer / dézoomer · clic droit pour tourner la caméra</span></li><li><kbd>B</kbd><span>Mode construction de ton quartier (64 × 64)</span></li>
  <li><kbd>Route</kbd><span>Hors de ton carré, trace routes et chemins pour relier les quartiers des autres</span></li><li><kbd>Ctrl Z</kbd><span>Annuler en construction</span></li></ul>${MOBILE?'<p class="mv-note">Sur téléphone : joystick à gauche, bouton d’action en bas.</p>':''}</div>`}
const $$=s=>[...document.querySelectorAll(s)];

function onClick(e){if(st.busy)return;const it=e.target.closest('.mv-it');if(it){const i=+it.dataset.i;if(i===st.sec&&ITEMS[i][0]==='play'){play();return}st.sec=i;st.focus=ITEMS[i][0]==='play'?'menu':'panel';render();return}
 if(e.target.closest('#mv-go')){play();return}
 const f=e.target.closest('.mv-fighter');if(f){st.ci=+f.dataset.ci;S.me=D().members[st.ci].id;save(true);render();return}
 const q=e.target.closest('.mv-tier');if(q){st.q=q.dataset.q;st.gi=+q.dataset.gi;S.opt.quality=st.q;save(true);render()}}
function onKey(e){if(st.busy||!$('#loader'))return;const k=e.key;const cols=()=>{const g=$(st.sec===1?'#mv-roster':'.mv-tiers');if(!g)return 1;return getComputedStyle(g).gridTemplateColumns.split(' ').length||1};
 if(st.focus==='menu'){if(k==='ArrowDown'||k==='s'){st.sec=(st.sec+1)%ITEMS.length}else if(k==='ArrowUp'||k==='z'||k==='w'){st.sec=(st.sec+ITEMS.length-1)%ITEMS.length}
  else if(k==='Enter'||k===' '){if(ITEMS[st.sec][0]==='play')return play();st.focus='panel'}else return;e.preventDefault();render();return}
 const sec=ITEMS[st.sec][0];if(k==='Escape'||k==='Backspace'){st.focus='menu';render();return}
 if(sec==='char'||sec==='gfx'){const n=sec==='char'?D().members.length:TIERS.length,c=cols();let i=sec==='char'?st.ci:st.gi;
  if(k==='ArrowRight')i=Math.min(n-1,i+1);else if(k==='ArrowLeft')i=Math.max(0,i-1);else if(k==='ArrowDown')i=Math.min(n-1,i+c);else if(k==='ArrowUp')i=Math.max(0,i-c);
  else if(k==='Enter'||k===' '){if(sec==='char')S.me=D().members[i].id;else{st.q=TIERS[i].k;S.opt.quality=st.q}save(true);st.focus='menu';st.sec=0;render();e.preventDefault();return}else return;
  e.preventDefault();if(sec==='char'){st.ci=i;S.me=D().members[i].id;save(true)}else{st.gi=i;st.q=TIERS[i].k;S.opt.quality=st.q;save(true)}render();$('.mv-fighter.cur,.mv-tier.cur')?.scrollIntoView({block:'nearest'});return}
 if(k==='Enter'){play()}}

const TIPS=['Astuce : hors de ton carré, seules les routes et les chemins sont permis. Relie ta ville à celle de tes potes !','Astuce : en construction, l’outil Relief monte, creuse et aplanit le terrain.','Astuce : approche-toi de la Radio, à l’est de la capitale, et appuie sur E.','Astuce : les ministres lancent les grands projets (gare, aéroport, éoliennes…) depuis l’onglet Gouvernement.','Astuce : trop lent ? Choisis PERFORMANCE ou ULTRA LÉGER dans GRAPHISMES.'];
async function play(){if(st.busy)return;st.busy=true;S.opt.quality=st.q;save(true);removeEventListener('keydown',onKey);
 const ld=$('#mv-load');ld.hidden=false;$('#mv-tip').textContent=TIPS[Math.floor(Math.random()*TIPS.length)];$('#loader').classList.add('loading');
 await new Promise(r=>setTimeout(r,450));
 try{const ui=await import('./ui.js');await ui.start({fromMenu:true})}catch(e){console.error(e);const t=$('#ld-txt');if(t)t.textContent='Erreur de chargement : '+e.message}}
