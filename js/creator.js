/* creator.js — créateur de personnage (façon Mii) : aperçu 3D qui tourne, onglets, couleurs, personnalité. */
import * as THREE from '../vendor/three.module.min.js';
import {getAux,auxCanvas,studio} from './aux.js';
import {Person,PS,LOOK,TRAITS,TRAIT_IDS,PREM_ITEMS,sanitizeLook,stripPremium,loadAnims} from './people.js';
import {S,save,meM,isPrem} from './data.js';
import {G,lookOf} from './game.js';
import {$,esc,hex} from './util.js';
import {HUM} from './human.js';

let scn=null,cam=null,P=null,L=null,open=false,tab='corps',dragX=null,yaw=.4;
const TABS=[['corps','Corps'],['visage','Visage'],['cheveux','Cheveux'],['tenue','Tenue'],['acc','Accessoires'],['perso','Personnalité']];
const col=c=>'#'+c.toString(16).padStart(6,'0');
export function openCreator(){const m=meM();if(!m)return;L=JSON.parse(JSON.stringify(lookOf(m)));open=true;loadAnims();$('#creator').hidden=false;
 if(!scn){scn=studio();const fl=new THREE.Mesh(new THREE.CircleGeometry(1.1,48).rotateX(-Math.PI/2),new THREE.MeshStandardMaterial({color:0xe9e4f2,roughness:.9}));scn.add(fl);cam=new THREE.PerspectiveCamera(28,1,.1,50);
  $('#cr-view').appendChild(auxCanvas);auxCanvas.addEventListener('pointerdown',e=>{dragX=e.clientX;auxCanvas.setPointerCapture(e.pointerId)});auxCanvas.addEventListener('pointermove',e=>{if(dragX!=null){yaw+=(e.clientX-dragX)*.012;dragX=e.clientX}});auxCanvas.addEventListener('pointerup',()=>dragX=null)}
 else $('#cr-view').appendChild(auxCanvas);
 if(P)scn.remove(P.group);P=new Person(L,{q:1});scn.add(P.group);P.play('salut',2);renderTabs();loop()}
export function closeCreator(){open=false;$('#creator').hidden=true}
function loop(){if(!open)return;requestAnimationFrame(loop);const w=$('#cr-view').clientWidth,h=$('#cr-view').clientHeight;if(!w)return;
 const aux=getAux();aux.setPixelRatio(Math.min(devicePixelRatio,2));aux.setSize(w,h,false);auxCanvas.style.width=w+'px';auxCanvas.style.height=h+'px';cam.aspect=w/h;cam.updateProjectionMatrix();
 const ht=1.78*L.height*PS;cam.position.set(0,ht*.62,ht*3.3);cam.lookAt(0,ht*.47,0);P.group.rotation.y=yaw+Math.sin(performance.now()/2400)*.15;P.update(1/60);
 if(!P.emote&&Math.random()<.004)P.play(P.trait.emotes[Math.floor(Math.random()*P.trait.emotes.length)],2.2);aux.setClearColor(0x000000,0);aux.render(scn,cam)}
function rebuild(){P.setLook(L)}
function chips(key,list,multi){const prem=isPrem(meM());return`<div class="chips">${list.map(([id,n,p])=>{const on=multi?L[key].includes(id):L[key]===id;const lock=p&&!prem;
 return`<button class="chip${on?' on':''}${lock?' lock':''}" data-k="${key}" data-v="${id}"${multi?' data-multi="1"':''}${lock?' disabled title="Réservé aux membres Onirique"':''}>${esc(n)}${p?' <i class="star"></i>':''}</button>`}).join('')}</div>`}
function swatches(key,list){return`<div class="sw">${list.map(c=>`<button class="swc${L[key]===c?' on':''}" style="--c:${col(c)}" data-k="${key}" data-c="${c}" aria-label="${col(c)}"></button>`).join('')}<label class="swc pick" title="Couleur libre"><input type="color" data-k="${key}" value="${col(L[key])}"></label></div>`}
function slider(key,label,a,b,step){return`<label class="sl"><span>${label}</span><input type="range" min="${a}" max="${b}" step="${step}" value="${L[key]}" data-k="${key}" data-num="1"></label>`}
function toggle(key,label){return`<label class="tg"><input type="checkbox" data-k="${key}"${L[key]?' checked':''}><span>${label}</span></label>`}
const H=(t)=>`<h4>${t}</h4>`;
function renderTabs(){$('#cr-tabs').innerHTML=TABS.map(([id,n])=>`<button class="${id===tab?'on':''}" data-tab="${id}">${n}</button>`).join('');
 let h='';
 if(tab==='corps')h=H('Silhouette')+chips('sil',LOOK.sil)+H('Gabarit')+slider('height','Taille',.85,1.18,.01)+slider('build','Carrure',0,1,.01)+slider('head','Tête',.88,1.18,.01)+H('Peau')+swatches('skin',LOOK.skin);
 else if(tab==='visage'&&HUM.ready)h=H('Pilosité')+chips('beard',LOOK.beard)+`<p class="hint">La barbe s’affiche sur les silhouettes masculines. Le visage suit maintenant un modèle 3D réaliste : la couleur des sourcils suit celle des cheveux.</p>`;
 else if(tab==='visage')h=H('Yeux')+chips('eyes',LOOK.eyes)+swatches('eyeC',LOOK.eyeC)+H('Sourcils')+chips('brows',LOOK.brows)+H('Bouche')+chips('mouth',LOOK.mouth)+H('Nez')+chips('nose',LOOK.nose)+H('Barbe')+chips('beard',LOOK.beard)+H('Détails')+toggle('blush','Joues roses')+toggle('freckles','Taches de rousseur');
 else if(tab==='cheveux')h=H('Coupe')+chips('hairStyle',LOOK.hair)+H('Couleur')+swatches('hairC',LOOK.hairC);
 else if(tab==='tenue')h=H('Haut')+chips('top',LOOK.top)+swatches('topC',LOOK.cloth)+H('Détail du haut')+swatches('top2C',LOOK.cloth)+H('Bas')+chips('bottom',LOOK.bottom)+swatches('botC',LOOK.cloth)+H('Chaussures')+chips('shoes',LOOK.shoes)+swatches('shoeC',LOOK.cloth);
 else if(tab==='acc')h=H('Accessoires (plusieurs possibles)')+chips('acc',LOOK.acc,true)+`<p class="hint">Un seul couvre-chef à la fois. Les éléments marqués d’une étoile sont réservés aux membres Onirique.</p>`;
 else h=H('Caractère')+`<div class="traits">${TRAIT_IDS.map(id=>`<button class="trait${L.trait===id?' on':''}" data-k="trait" data-v="${id}"><b>${esc(TRAITS[id].n)}</b><span>${esc(TRAITS[id].d)}</span></button>`).join('')}</div>`+H('Ta phrase fétiche')+`<input class="txt" maxlength="60" data-k="phrase" placeholder="Ce que ton perso dit en se baladant" value="${esc(L.phrase||'')}">`;
 $('#cr-body').innerHTML=h}
document.addEventListener('click',e=>{const t=e.target.closest('#creator [data-tab]');if(t){tab=t.dataset.tab;renderTabs();return}
 const c=e.target.closest('#creator .chip, #creator .trait');if(c&&!c.disabled){const k=c.dataset.k,v=c.dataset.v;if(c.dataset.multi){const s=new Set(L.acc);s.has(v)?s.delete(v):s.add(v);L.acc=[...s];L=sanitizeLook(L,L);if(!isPrem(meM()))stripPremium(L)}else L[k]=v;
  if(k==='trait')P.play(TRAITS[v].emotes[0],2.2);rebuild();renderTabs();return}
 const s=e.target.closest('#creator .swc[data-c]');if(s){L[s.dataset.k]=+s.dataset.c;rebuild();renderTabs();return}
 if(e.target.closest('#cr-save')){S.looks[S.me]=L;save();G.player?.setLook(L);G.ui.refreshMe?.();closeCreator();G.ui.toast?.('Apparence enregistrée.')}
 if(e.target.closest('#cr-cancel'))closeCreator();
 if(e.target.closest('#cr-random')){const ids=k=>LOOK[k].map(x=>x[0]);const r=a=>a[Math.floor(Math.random()*a.length)];
  Object.assign(L,{hairStyle:r(ids('hair')),hairC:r(LOOK.hairC),topC:r(LOOK.cloth),top2C:r(LOOK.cloth),botC:r(LOOK.cloth),top:r(ids('top').filter(t=>!PREM_ITEMS.has(t))),eyes:r(ids('eyes')),mouth:r(ids('mouth')),trait:r(TRAIT_IDS)});rebuild();renderTabs()}});
document.addEventListener('input',e=>{const i=e.target.closest('#creator [data-k]');if(!i||i.classList.contains('chip'))return;const k=i.dataset.k;
 if(i.type==='checkbox')L[k]=i.checked;else if(i.type==='color')L[k]=parseInt(i.value.slice(1),16);else if(i.dataset.num)L[k]=+i.value;else L[k]=i.value;if(k!=='phrase')rebuild()});
