/* interface.js — HUD (vie, mana, endurance, dashs, barre de sorts, arme) et le GRIMOIRE :
   fusion des éléments (alambic), écriture des pages au tracé de runes, enchantement des armes, maîtrise, commandes. */
import * as THREE from '../vendor/three.module.min.js';
import { camera } from './scene.js';
import { ELEMENTS, SORTS, TRAITS, GRIM, fusion, niveauFusion, peutFusionner, glyphe, maitrise, sauver, coutEnchant, pointsEnchant, toutDecouvrir } from './magie.js';
import { ARMES, ORDRE, nomAttribut, effetsEnchant } from './armes.js';
import { nomTouche } from './entrees.js';
import { contreparties, puissanceNiveau } from './sorts.js';
import { sUi, sEcrit, sMagie } from './son.js';
import { esc } from './util.js';

const $ = s => document.querySelector(s);
const hex = n => '#' + (n >>> 0).toString(16).padStart(6, '0');
/* couleur assez claire pour être lisible sur fond sombre */
const clair = n => { const c = new THREE.Color(n), l = c.r * .3 + c.g * .59 + c.b * .11; return l < .35 ? c.lerp(new THREE.Color(1, 1, 1), .55).getHex() : n; };
let J = null, ARS = null, jeu = null;

/* ---------- médaillon d'un élément (dessiné sur un canvas) ---------- */
const cacheMed = new Map();
export function medaillon(id, taille = 64) {
  const k = id + '@' + taille; if (cacheMed.has(k)) return cacheMed.get(k);
  const E = ELEMENTS[id], c = document.createElement('canvas'); c.width = c.height = taille * 2; const x = c.getContext('2d'), S = taille * 2, col = hex(E.col);
  const g = x.createRadialGradient(S / 2, S / 2, 0, S / 2, S / 2, S / 2);
  g.addColorStop(0, col + 'aa'); g.addColorStop(.55, col + '33'); g.addColorStop(1, 'rgba(0,0,0,0)');
  x.fillStyle = g; x.fillRect(0, 0, S, S);
  x.strokeStyle = col; x.lineWidth = S * .025; x.beginPath(); x.arc(S / 2, S / 2, S * .42, 0, 6.28); x.stroke();
  x.globalAlpha = .45; x.lineWidth = S * .012; x.beginPath(); x.arc(S / 2, S / 2, S * .36, 0, 6.28); x.stroke(); x.globalAlpha = 1;
  // glyphe
  const pts = glyphe(id); x.strokeStyle = '#fff'; x.lineWidth = S * .045; x.lineCap = x.lineJoin = 'round'; x.shadowColor = col; x.shadowBlur = S * .12;
  x.beginPath(); pts.forEach(([a, b], i) => { const px = S / 2 + a * S * .26, py = S / 2 + b * S * .26; i ? x.lineTo(px, py) : x.moveTo(px, py); }); x.stroke();
  x.shadowBlur = 0;
  // niveau
  if (E.niv > 1) { x.fillStyle = 'rgba(10,8,16,.85)'; x.beginPath(); x.arc(S * .8, S * .2, S * .12, 0, 6.28); x.fill(); x.fillStyle = '#ffe08a'; x.font = `800 ${S * .14}px "Barlow Condensed",sans-serif`; x.textAlign = 'center'; x.textBaseline = 'middle'; x.fillText(E.niv, S * .8, S * .205); }
  cacheMed.set(k, c); return c;
}
/* les médaillons sont des <canvas> repeints après chaque rendu (pas d'adresse « data: », interdite sur certaines pages) */
const med = (id, t = 56, cls = '') => `<canvas class="med ${cls}" data-med="${id}" data-t="${t}" width="${t * 2}" height="${t * 2}" style="width:${t}px;height:${t}px" title="${esc(ELEMENTS[id].nom)}"></canvas>`;
function peindre(racine) { racine?.querySelectorAll('canvas[data-med]').forEach(c => { if (c.dataset.ok) return; const src = medaillon(c.dataset.med, +c.dataset.t); c.getContext('2d').drawImage(src, 0, 0); c.dataset.ok = 1; }); }

/* ======================================================================
   HUD
   ====================================================================== */
export function initInterface(joueur, arsenal, etatJeu) {
  J = joueur; ARS = arsenal; jeu = etatJeu;
  $('#hud').innerHTML = `
    <div id="vitaux">
      <div class="barre vie"><i></i><b></b><span>Vie</span></div>
      <div class="barre mana"><i></i><b></b><span>Mana</span></div>
      <div class="barre surch"><i></i><span>Surcharge</span></div>
      <div class="barre endu"><i></i></div>
      <div id="dashs"></div>
    </div>
    <div id="sortsBar"></div>
    <div id="arme"></div>
    <div id="viseur"><i></i><i></i><i></i><i></i><b></b></div>
    <div id="aide"><kbd>Clic droit</kbd> sort · <kbd>Clic gauche</kbd> arme · <kbd>Tab</kbd> maintenu : roue des sorts · <kbd>G</kbd> grimoire · <kbd>V</kbd> ennemis · <kbd>H</kbd> aide</div>
    <div id="tuto"></div>
    <div id="incant"><svg viewBox="0 0 100 100"><circle cx="50" cy="50" r="44"/></svg><span></span></div>
    <div id="infoSort"></div>
    <div id="roue"></div>
    <div id="annonces"></div>
    <div id="chiffres"></div>
    <div id="fil"></div>
    <div id="voile"></div><div id="flash"></div>`;
  addEventListener('keydown', e => { if (e.code === 'KeyH' && jeu.enJeu()) basculerAide(); });
  renduBarreSorts(); renduTuto();
}
let aideOuverte = false;
function basculerAide() { aideOuverte = !aideOuverte; $('#aidePlus')?.remove(); if (aideOuverte) { const d = document.createElement('div'); d.id = 'aidePlus'; d.className = 'panneau'; d.innerHTML = commandesHtml(); $('#hud').appendChild(d); } }

export function renduBarreSorts() {
  const el = $('#sortsBar'); if (!el) return;
  el.innerHTML = GRIM.pages.map((p, i) => {
    const s = SORTS[p.sort];
    return `<div class="slot${i === jeu.pageActive ? ' on' : ''}" data-i="${i}" style="--c:${hex(ELEMENTS[p.el].col)}">${med(p.el, 44)}<em>${i + 1}</em><u></u><small>${esc(s.nom)}</small></div>`;
  }).join('') + Array.from({ length: GRIM.pagesMax - GRIM.pages.length }, (_, i) => `<div class="slot vide"><em>${GRIM.pages.length + i + 1}</em></div>`).join('');
  peindre(el);
}
export function majHud(dt) {
  const vie = J.vie / J.vieMax, mana = J.mana / J.manaMax;
  $('.vie i').style.width = vie * 100 + '%'; $('.vie b').textContent = Math.ceil(J.vie);
  $('.mana i').style.width = mana * 100 + '%'; $('.mana b').textContent = GRIM.manaInfini ? '∞' : Math.floor(J.mana);
  $('.endu i').style.width = J.endu / J.enduMax * 100 + '%';
  const sc = jeu.surcharge || 0; $('.surch i').style.width = sc + '%'; $('.surch').classList.toggle('chaud', sc > 70); $('.surch').classList.toggle('vide', sc <= 0 && !(jeu.bloqueSorts > 0));
  const I = jeu.incant, ic = $('#incant');
  if (I) { ic.classList.add('on'); ic.style.setProperty('--c', hex(clair(ELEMENTS[I.page.el].col))); ic.querySelector('circle').style.strokeDashoffset = 276.5 * (1 - Math.min(1, I.t / I.duree)); ic.querySelector('span').textContent = 'Incantation'; }
  else if (jeu.bloqueSorts > 0) { ic.classList.add('on', 'bloque'); ic.querySelector('circle').style.strokeDashoffset = 276.5 * (1 - jeu.bloqueSorts / 3); ic.querySelector('span').textContent = 'Surchauffe'; }
  else ic.classList.remove('on', 'bloque');
  $('#dashs').innerHTML = Array.from({ length: J.dashMax }, (_, i) => `<i class="${i < J.dashs ? 'ok' : ''}"></i>`).join('');
  // recharges des sorts
  document.querySelectorAll('#sortsBar .slot[data-i]').forEach(s => {
    const i = +s.dataset.i, p = GRIM.pages[i], r = jeu.recharges[i] || 0, S = SORTS[p.sort];
    s.querySelector('u').style.height = (S.recharge ? Math.max(0, r / S.recharge) * 100 : 0) + '%';
    s.classList.toggle('on', i === jeu.pageActive); s.classList.toggle('sec', J.mana < S.cout);
  });
  // arme
  const A = ARMES[ARS.actuelle], els = GRIM.enchant[ARS.actuelle] || [];
  $('#arme').innerHTML = `<b>${A.nom}</b>${A.type === 'tir' ? `<span>${ARS.rechargeT > 0 ? 'Recharge…' : ARS.munitions[ARS.actuelle] + ' / ' + A.chargeur}</span>` : ''}<div>${els.map(e => med(e, 22)).join('')}</div><small><kbd>F</kbd> changer</small>`; peindre($('#arme'));
  // viseur coloré selon le sort choisi
  const p = GRIM.pages[jeu.pageActive]; if (p) $('#viseur').style.setProperty('--c', hex(ELEMENTS[p.el].col));
  $('#viseur').classList.toggle('vise', J.visee);
  // voile rouge de dégâts, voile bleuté du ralenti
  J.flashDegats = Math.max(0, (J.flashDegats || 0) - dt * 2.5);
  $('#voile').style.boxShadow = `inset 0 0 ${120 + (1 - vie) * 200}px rgba(${J.flashDegats > 0 ? '200,20,20' : '120,0,0'},${Math.min(.75, J.flashDegats * .6 + Math.max(0, .45 - vie) * 1.2)})`;
  document.body.classList.toggle('ralenti', jeu.ralenti());
}
/* fiche courte du sort choisi (au-dessus de la barre) */
function chipsContre(niv) {
  const c = contreparties(niv), L = [];
  if (niv > 1) L.push(`<i class="pw">Puissance ×${puissanceNiveau(niv).toFixed(1).replace('.', ',')}</i>`);
  if (c.incantation) L.push(`<i>Incantation ${String(c.incantation).replace('.', ',')} s</i>`);
  if (c.surcharge) L.push(`<i>Surcharge +${c.surcharge}</i>`);
  if (c.sang) L.push(`<i class="sang">Coûte ${c.sang} % de vie</i>`);
  if (c.epuisement) L.push(`<i>Épuisement ${c.epuisement} s</i>`);
  return L.join('');
}
let infoT = null;
export function infoSort(page) {
  const d = $('#infoSort'); if (!d || !page) return; const S = SORTS[page.sort], E = ELEMENTS[page.el];
  d.style.setProperty('--c', hex(E.col));
  d.innerHTML = `<b>${esc(S.nom)}</b><span>${esc(E.nom)} · niveau ${E.niv}</span><p>${esc(S.desc)}</p><div class="chips">${chipsContre(E.niv)}</div>`;
  d.classList.add('on'); clearTimeout(infoT); infoT = setTimeout(() => d.classList.remove('on'), 2600);
}
/* roue des sorts (Tab maintenu) */
export function roue(ouverte, sel = -1) {
  const r = $('#roue'); if (!r) return;
  if (!ouverte) { r.classList.remove('on'); r.innerHTML = ''; return; }
  const n = GRIM.pages.length;
  r.classList.add('on');
  r.innerHTML = GRIM.pages.map((p, i) => { const a = i / n * Math.PI * 2 - Math.PI / 2, x = Math.cos(a) * 150, y = Math.sin(a) * 150; return `<div class="part${i === sel ? ' sel' : ''}" style="--c:${hex(ELEMENTS[p.el].col)};transform:translate(${x}px,${y}px)">${med(p.el, 56)}<b>${esc(SORTS[p.sort].nom)}</b><span>niv. ${ELEMENTS[p.el].niv}</span></div>`; }).join('') + `<div class="centre">${sel >= 0 ? esc(SORTS[GRIM.pages[sel].sort].nom) : 'Bouge la souris'}</div>`;
  peindre(r);
}
/* premiers pas : une liste qui se coche toute seule */
const ETAPES = [['bouger', 'Se déplacer (ZQSD)'], ['sauter', 'Sauter (Espace)'], ['sort', 'Lancer un sort (clic droit)'], ['roue', 'Changer de sort (molette, 1 à 6, ou Tab maintenu)'], ['arme', 'Frapper avec l’arme (clic gauche)'], ['dash', 'Dash (A)'], ['grimoire', 'Ouvrir le grimoire (G)']];
const faites = new Set(JSON.parse(localStorage.getItem('arene_tuto') || '[]'));
function renduTuto() {
  const d = $('#tuto'); if (!d) return;
  if (ETAPES.every(([k]) => faites.has(k))) { d.innerHTML = ''; return; }
  d.innerHTML = `<h4>Premiers pas</h4>${ETAPES.map(([k, n]) => `<div class="${faites.has(k) ? 'ok' : ''}"><i></i>${esc(n)}</div>`).join('')}`;
}
export function tuto(k) { if (faites.has(k)) return; faites.add(k); localStorage.setItem('arene_tuto', JSON.stringify([...faites])); sUi(1.6); renduTuto(); if (ETAPES.every(([e]) => faites.has(e))) annonce('Bien joué ! Ouvre le grimoire (G) pour essayer d’autres sorts.', 4); }

export function flash(k = 1) { const v = $('#flash'); if (!v) return; v.style.transition = 'none'; v.style.opacity = Math.min(1, k); requestAnimationFrame(() => { v.style.transition = 'opacity 1.6s ease-out'; v.style.opacity = 0; }); }
export function annonce(txt, duree = 2.5) {
  const d = document.createElement('div'); d.className = 'annonce'; d.textContent = txt; $('#annonces').appendChild(d);
  setTimeout(() => d.classList.add('fin'), duree * 1000); setTimeout(() => d.remove(), duree * 1000 + 600);
}
/* chiffres de dégâts flottants */
const chiffres = [];
export function chiffre(p, n, col) {
  if (n < 1) { const last = chiffres[chiffres.length - 1]; if (last && last.p.distanceTo(p) < 1.5 && last.age < .6) { last.n += n; return; } }
  const d = document.createElement('div'); d.className = 'chiffre'; d.style.color = hex(col); $('#chiffres').appendChild(d);
  chiffres.push({ d, p: p.clone(), n, age: 0, vx: (Math.random() - .5) * 40 });
}
export function majChiffres(dt) {
  const v = new THREE.Vector3();
  for (let i = chiffres.length - 1; i >= 0; i--) {
    const c = chiffres[i]; c.age += dt;
    if (c.age > 1 || c.n < .5 && c.age > .1) { c.d.remove(); chiffres.splice(i, 1); continue; }
    v.copy(c.p); v.y += c.age * 1.2; v.project(camera);
    if (v.z > 1) { c.d.style.display = 'none'; continue; }
    if (Math.round(c.n) < 1) { c.d.style.display = 'none'; continue; }
    c.d.style.display = ''; c.d.textContent = Math.round(c.n);
    c.d.style.transform = `translate(${(v.x * .5 + .5) * innerWidth + c.vx * c.age}px,${(-v.y * .5 + .5) * innerHeight}px) translate(-50%,-50%) scale(${Math.min(1.4, .7 + c.n / 50)})`;
    c.d.style.opacity = 1 - Math.max(0, c.age - .6) / .4;
  }
}
export function tue(e) {
  const d = document.createElement('div'); d.textContent = `${e.nom} ${e.type === 'mannequin' ? 'détruit' : 'vaincu'}`; $('#fil').prepend(d);
  setTimeout(() => d.remove(), 4000);
}

/* ======================================================================
   GRIMOIRE
   ====================================================================== */
let onglet = 'sorts', filtreNiv = 0, recherche = '', selA = null, selB = null, pageCible = 0, armeSel = 'epee', ouvert = false;
export const grimoireOuvert = () => ouvert;
export function ouvrirGrimoire(o = true) {
  ouvert = o; $('#grimoire').classList.toggle('ouvert', o);
  if (o) { renduGrimoire(); sMagie(null, 1.2, .25); } else { sauver(); renduBarreSorts(); ARS.majLueur(); }
}
function renduGrimoire() {
  const g = $('#grimoire');
  g.innerHTML = `
  <div class="livre">
    <header>
      <h1>Grimoire</h1>
      <nav>${[['sorts', 'Sorts'], ['fusion', 'Fusion'], ['pages', 'Pages'], ['enchant', 'Enchantement'], ['maitrise', 'Maîtrise'], ['commandes', 'Commandes']].map(([k, n]) => `<button data-onglet="${k}" class="${onglet === k ? 'on' : ''}">${n}</button>`).join('')}</nav>
      <label class="test" title="En mode test, tout est permis : pas besoin de maîtrise ni de tracer les runes."><input type="checkbox" id="modeTest" ${GRIM.test ? 'checked' : ''}> Mode test</label>
      <label class="test" title="Le mana ne baisse jamais."><input type="checkbox" id="manaInfini" ${GRIM.manaInfini ? 'checked' : ''}> Mana illimité</label>
      <button class="fermer" data-fermer>Fermer <kbd>G</kbd></button>
    </header>
    <div class="contenu">${onglet === 'sorts' ? ongletSorts() : onglet === 'fusion' ? ongletFusion() : onglet === 'pages' ? ongletPages() : onglet === 'enchant' ? ongletEnchant() : onglet === 'maitrise' ? ongletMaitrise() : commandesHtml()}</div>
  </div>`;
  peindre(g);
}
function ongletSorts() {
  return `<section class="plein bibli">
    <div class="barreBibli">
      <div class="cible">Mettre sur la page : ${Array.from({ length: GRIM.pagesMax }, (_, i) => `<button data-page="${i}" class="${i === pageCible ? 'on' : ''}">${i + 1}</button>`).join('')}</div>
      <div class="niveaux"><span>Niveau :</span>${[0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10].map(n => `<button data-niv="${n}" class="${n === filtreNiv ? 'on' : ''}">${n ? n : 'Tous'}</button>`).join('')}</div>
      <input id="chercheSort" placeholder="Chercher un sort ou un élément…" value="${esc(recherche)}">
    </div>
    <p class="note">Clique un sort pour le mettre sur la page ${pageCible + 1}. Plus le niveau est haut, plus le sort est puissant… et plus sa contrepartie est lourde.</p>
    <div id="listeSorts">${listeSorts()}</div></section>`;
}
function listeSorts() {
  const q = recherche.trim().toLowerCase();
  const ids = Object.keys(ELEMENTS).filter(id => !ELEMENTS[id].genere && (GRIM.test || GRIM.connus.has(id)) && (!filtreNiv || ELEMENTS[id].niv === filtreNiv))
    .sort((a, b) => ELEMENTS[a].niv - ELEMENTS[b].niv || ELEMENTS[a].nom.localeCompare(ELEMENTS[b].nom));
  let html = '', niv = 0;
  for (const id of ids) {
    const E = ELEMENTS[id];
    for (const s of E.sorts) {
      const S = SORTS[s]; if (q && !(S.nom + ' ' + E.nom).toLowerCase().includes(q)) continue;
      if (E.niv !== niv) { niv = E.niv; html += `<h5>Niveau ${niv}</h5>`; }
      const surPage = GRIM.pages.findIndex(p => p.sort === s);
      html += `<button class="carte" data-equiper="${id}|${s}" style="--c:${hex(E.col)}">${med(id, 44)}<div><b>${esc(S.nom)}</b><span>${esc(E.nom)}${surPage >= 0 ? ` · <em>page ${surPage + 1}</em>` : ''}</span><p>${esc(S.desc)}</p><div class="chips">${chipsContre(E.niv)}</div></div></button>`;
    }
  }
  return `<div class="cartes">${html || '<p class="note">Aucun sort trouvé.</p>'}</div>`;
}
function grilleElements(sel = [], attr = 'data-el') {
  const ids = [...GRIM.connus].filter(id => ELEMENTS[id]).sort((a, b) => ELEMENTS[a].niv - ELEMENTS[b].niv || ELEMENTS[a].nom.localeCompare(ELEMENTS[b].nom));
  let html = '', niv = 0;
  for (const id of ids) {
    const E = ELEMENTS[id];
    if (E.niv !== niv) { niv = E.niv; html += `<h5>Niveau ${niv}</h5>`; }
    html += `<button class="el${sel.includes(id) ? ' sel' : ''}" ${attr}="${id}" style="--c:${hex(E.col)}" title="${esc(E.desc)}">${med(id, 48)}<span>${esc(E.nom)}</span></button>`;
  }
  return `<div class="grille">${html}</div><p class="note">${GRIM.connus.size} éléments découverts. Fusionne-les pour en trouver d’autres : il n’y a pas de limite.${GRIM.test ? ' <button class="lien" data-tout>Tout découvrir (mode test)</button>' : ''}</p>`;
}
function traitsHtml(t) {
  return `<div class="traits">${TRAITS.map((n, i) => `<div><span>${n}</span><i style="--v:${Math.abs(t[i]) * 50}%;--d:${t[i] >= 0 ? 'right' : 'left'}"></i></div>`).join('')}</div>`;
}
function sortsHtml(id, choix = true) {
  return ELEMENTS[id].sorts.map(s => { const S = SORTS[s]; return `<button class="sort" ${choix ? `data-ecrire="${id}|${s}"` : ''}><b>${esc(S.nom)}</b><small>${S.p.canal ? 'continu' : S.recharge ? 'recharge ' + S.recharge + ' s' : 'immédiat'}</small><p>${esc(S.desc)}</p><div class="chips">${chipsContre(ELEMENTS[id].niv)}</div></button>`; }).join('');
}
function ongletFusion() {
  let res = '';
  if (selA && selB) {
    const r = fusion(selA, selB), E = ELEMENTS[r], ok = peutFusionner(selA, selB), nouveau = !GRIM.connus.has(r);
    res = `<div class="resultat" style="--c:${hex(E.col)}">
      ${med(r, 110, 'gros')}
      <h2>${esc(E.nom)} <small>niveau ${E.niv}</small></h2>
      ${nouveau ? `<p class="nouveau">${E.genere ? 'Fusion inconnue : un nouvel élément est né.' : 'Nouvelle découverte !'}</p>` : ''}
      <p>${esc(E.desc)}</p>
      ${traitsHtml(E.traits)}
      ${ok.ok ? `<h4>Écrire un sort de cet élément sur la page ${pageCible + 1}</h4><div class="sorts">${sortsHtml(r)}</div>` : `<p class="refus">${esc(ok.raison)}</p>`}
    </div>`;
  } else res = `<div class="resultat vide"><p>Choisis deux éléments à gauche.<br>Tu peux fusionner un élément avec lui-même, et des éléments déjà fusionnés entre eux.</p></div>`;
  return `<div class="deux">
    <section><h3>Éléments</h3>${grilleElements([selA, selB])}</section>
    <section class="alambic">
      <h3>Alambic</h3>
      <div class="slots"><div class="s">${selA ? med(selA, 72) : '<i>?</i>'}<span>${selA ? esc(ELEMENTS[selA].nom) : ''}</span></div><b>+</b><div class="s">${selB ? med(selB, 72) : '<i>?</i>'}<span>${selB ? esc(ELEMENTS[selB].nom) : ''}</span></div>
      ${selA ? '<button class="lien" data-vider>vider</button>' : ''}</div>
      <div class="cible">Page : ${GRIM.pages.map((p, i) => `<button data-page="${i}" class="${i === pageCible ? 'on' : ''}">${i + 1}</button>`).join('')}${GRIM.pages.length < GRIM.pagesMax ? `<button data-page="${GRIM.pages.length}" class="${pageCible === GRIM.pages.length ? 'on' : ''}">+</button>` : ''}</div>
      ${res}
    </section></div>`;
}
function ongletPages() {
  return `<div class="deux">
    <section><h3>Tes pages</h3><p class="note">Une page = un sort prêt à lancer (touches 1 à ${GRIM.pagesMax}). Choisis bien : tu ne peux pas tout avoir.</p>
      <div class="pages">${GRIM.pages.map((p, i) => { const S = SORTS[p.sort]; return `<div class="page${i === pageCible ? ' on' : ''}" data-page="${i}" style="--c:${hex(ELEMENTS[p.el].col)}">${med(p.el, 54)}<div><b>${i + 1}. ${esc(S.nom)}</b><small>${esc(ELEMENTS[p.el].nom)} · ${S.cout} mana · qualité ${Math.round((p.q || 1) * 100)} %</small><p>${esc(S.desc)}</p></div>${GRIM.pages.length > 1 ? `<button class="lien" data-effacer="${i}">effacer</button>` : ''}</div>`; }).join('')}</div></section>
    <section><h3>Écrire sur la page ${pageCible + 1}</h3><p class="note">Choisis un élément, puis le sort à écrire.</p>${grilleElements([selA])}
      ${selA ? `<h4>${esc(ELEMENTS[selA].nom)}</h4><div class="sorts">${sortsHtml(selA)}</div>` : ''}</section></div>`;
}
function ongletEnchant() {
  const A = ARMES[armeSel], els = GRIM.enchant[armeSel] || (GRIM.enchant[armeSel] = []), pts = pointsEnchant();
  const eff = {}; for (const e of els) for (const [k, v] of Object.entries(effetsEnchant(e))) eff[k] = (eff[k] || 0) + v;
  const NOMS = { deg: 'dégâts', brule: 'brûlure', gele: 'gel', mouille: 'mouille', elec: 'électricité', poison: 'poison', vol: 'vol de vie', corrode: 'corrosion', saigne: 'saignement', fond: 'fonte du métal', brise: 'brise-verre', pousse: 'recul', leve: 'soulève', attire: 'attire', immobilise: 'entrave', aveugle: 'aveugle', petrifie: 'pétrifie', peur: 'peur', etourdit: 'étourdit', explo: 'explosion' };
  return `<div class="deux">
    <section><h3>Armes</h3>
      <div class="armes">${ORDRE.map(id => `<button class="armeB${id === armeSel ? ' on' : ''}" data-arme="${id}"><b>${ARMES[id].nom}</b><span>${(GRIM.enchant[id] || []).map(e => med(e, 24)).join('') || '<em>aucun élément</em>'}</span></button>`).join('')}</div>
      <div class="capacite"><span>Capacité d’enchantement</span><i style="--v:${pts / GRIM.capacite * 100}%"></i><b>${pts} / ${GRIM.capacite}</b></div>
      <p class="note">Un élément de niveau <i>n</i> coûte <i>n</i> points. Retirer un élément est gratuit en mode test.</p>
      <h3>${A.nom} · ${A.emplacements} emplacement${A.emplacements > 1 ? 's' : ''}</h3>
      <div class="emplacements">${Array.from({ length: A.emplacements }, (_, i) => { const e = els[i]; return e ? `<div class="emp plein" style="--c:${hex(ELEMENTS[e].col)}">${med(e, 56)}<div><b>${esc(nomAttribut(armeSel, e))}</b><small>${esc(ELEMENTS[e].nom)} · ${coutEnchant(e)} pt</small></div><button class="lien" data-retirer="${i}">retirer</button></div>` : `<div class="emp">emplacement libre</div>`; }).join('')}</div>
      <h4>Effets à chaque coup</h4><p class="effets">${Object.entries(eff).map(([k, v]) => `<span>${NOMS[k] || k}${k === 'deg' ? ' +' + Math.round(v) : ''}</span>`).join('') || '—'}</p>
    </section>
    <section><h3>Incruster un élément</h3><p class="note">Clique un élément pour l’incruster dans ${A.nom.toLowerCase()}.</p>${grilleElements(els, 'data-incruster')}</section></div>`;
}
function ongletMaitrise() {
  const ids = [...GRIM.connus].filter(id => ELEMENTS[id]).sort((a, b) => maitrise(b) - maitrise(a));
  return `<section class="plein"><h3>Maîtrise des éléments</h3><p class="note">La maîtrise monte en lançant les sorts et en touchant. Pour écrire une fusion de niveau <i>n</i>, il faut ${'10 × n'} de maîtrise dans les deux ingrédients (sauf en mode test).</p>
    <div class="maitrises">${ids.map(id => `<div style="--c:${hex(ELEMENTS[id].col)}">${med(id, 34)}<span>${esc(ELEMENTS[id].nom)}</span><i style="--v:${maitrise(id)}%"></i><b>${Math.floor(maitrise(id))}</b></div>`).join('')}</div></section>`;
}
function commandesHtml() {
  const k = c => `<kbd>${nomTouche(c)}</kbd>`;
  const L = [
    [`${k('KeyW')}${k('KeyA')}${k('KeyS')}${k('KeyD')}`, 'Se déplacer'], [k('ShiftLeft'), 'Sprinter'], [k('Space'), 'Sauter · saut mural (contre un mur) · rebond juste après un écrasement'],
    [k('ControlLeft'), 'Glissade (en courant) · écrasement au sol (en l’air)'], [k('KeyQ'), 'Dash (3 charges)'], ['Courir le long d’un mur en sautant', 'Course murale'],
    ['Clic gauche', 'Frapper / tirer'], ['Clic droit', 'Lancer le sort choisi (maintenir pour les sorts continus)'], ['Molette · 1 à 6', 'Choisir le sort'],
    ['Clic molette (maintenu)', 'Viser (armes à feu)'], [k('KeyF'), 'Changer d’arme'], [k('KeyR'), 'Recharger'],
    [k('Tab') + ' maintenu', 'Roue des sorts (le temps ralentit)'], [k('KeyG'), 'Grimoire (sorts, fusions, pages, enchantements)'], [k('KeyV'), 'Faire venir une vague d’ennemis'], [k('KeyH'), 'Afficher cette aide en jeu'], [k('Escape'), 'Libérer la souris'],
  ];
  return `<section class="plein"><h3>Commandes</h3><table class="cmd">${L.map(([a, b]) => `<tr><td>${a}</td><td>${b}</td></tr>`).join('')}</table>
  <h4>Réactions à essayer</h4><ul class="astuces">
    <li><b>Feu</b> sur les caisses, les arbres ou la prairie : ça se propage. L’<b>eau</b> l’éteint.</li>
    <li><b>Eau</b> sur un ennemi puis <b>foudre</b> : dégâts doublés et étourdissement. Le bassin conduit l’électricité.</li>
    <li><b>Glace</b> jusqu’à figer un ennemi, puis un gros coup : il éclate.</li>
    <li>Les <b>barils rouges</b> explosent. La <b>télékinésie</b> peut les lancer, ou lancer une voiture.</li>
    <li><b>Cristallisation</b> rend les objets fragiles comme du verre. <b>Rouille</b> et <b>Lance de plasma</b> détruisent le métal.</li>
    <li>Le <b>trou noir</b> aspire tout, puis implose.</li>
  </ul></section>`;
}

/* ---------- tracé de runes (écriture d'une page) ---------- */
function tracerRunes(ids, fini) {
  const ov = document.createElement('div'); ov.id = 'runes';
  ov.innerHTML = `<div class="cadre"><h2>Trace les runes</h2><p>Repasse sur chaque glyphe en maintenant le clic. La précision donne la puissance du sort.</p><canvas width="520" height="520"></canvas><div class="etat"></div><button class="btn lien" data-passer>Écriture rapide (100 %)</button></div>`;
  document.body.appendChild(ov);
  const cv = ov.querySelector('canvas'), x = cv.getContext('2d'), S = 520;
  let n = 0, trait = [], scores = [], temps = 0, actif = false, t0 = performance.now();
  const pts = () => glyphe(ids[n]).map(([a, b]) => [S / 2 + a * S * .36, S / 2 + b * S * .36]);
  const echant = (P) => { const out = []; for (let i = 0; i < P.length - 1; i++) for (let k = 0; k < 20; k++) { const t = k / 20; out.push([P[i][0] + (P[i + 1][0] - P[i][0]) * t, P[i][1] + (P[i + 1][1] - P[i][1]) * t]); } out.push(P[P.length - 1]); return out; };
  function dessiner() {
    const col = hex(ELEMENTS[ids[n]].col), P = pts();
    x.clearRect(0, 0, S, S);
    x.strokeStyle = 'rgba(255,240,200,.08)'; x.lineWidth = 2; x.beginPath(); x.arc(S / 2, S / 2, S * .46, 0, 6.28); x.stroke();
    x.lineCap = x.lineJoin = 'round'; x.strokeStyle = col + '55'; x.lineWidth = 26; x.beginPath(); P.forEach(([a, b], i) => i ? x.lineTo(a, b) : x.moveTo(a, b)); x.stroke();
    x.fillStyle = col; x.beginPath(); x.arc(P[0][0], P[0][1], 12, 0, 6.28); x.fill();
    x.strokeStyle = '#fff'; x.shadowColor = col; x.shadowBlur = 18; x.lineWidth = 7; x.beginPath(); trait.forEach(([a, b], i) => i ? x.lineTo(a, b) : x.moveTo(a, b)); x.stroke(); x.shadowBlur = 0;
    ov.querySelector('.etat').textContent = `${ELEMENTS[ids[n]].nom} · glyphe ${n + 1} / ${ids.length}`;
  }
  const pos = e => { const r = cv.getBoundingClientRect(); return [(e.clientX - r.left) / r.width * S, (e.clientY - r.top) / r.height * S]; };
  cv.onpointerdown = e => { actif = true; trait = [pos(e)]; cv.setPointerCapture(e.pointerId); };
  cv.onpointermove = e => { if (!actif) return; trait.push(pos(e)); if (trait.length % 4 === 0) sEcrit(); dessiner(); };
  cv.onpointerup = () => {
    if (!actif) return; actif = false;
    const ref = echant(pts());
    // précision : distance moyenne du tracé au glyphe + couverture du glyphe
    let d = 0; for (const p of trait) { let m = 1e9; for (const q of ref) m = Math.min(m, Math.hypot(p[0] - q[0], p[1] - q[1])); d += m; } d /= Math.max(1, trait.length);
    let cov = 0; for (const q of ref) { let m = 1e9; for (const p of trait) m = Math.min(m, Math.hypot(p[0] - q[0], p[1] - q[1])); if (m < 28) cov++; } cov /= ref.length;
    const s = Math.max(0, Math.min(1, cov * (1 - Math.max(0, d - 8) / 50)));
    if (trait.length < 8) return;
    scores.push(s); trait = []; n++;
    if (n >= ids.length) {
      const moy = scores.reduce((a, b) => a + b, 0) / scores.length, tps = (performance.now() - t0) / 1000;
      const q = Math.round((.6 + moy * .5 - Math.max(0, tps - 6 * ids.length) * .01) * 100) / 100;
      ov.remove();
      if (moy < .25 && !GRIM.test) { annonce('La page a brûlé : tracé trop imprécis.'); fini(null); }
      else fini(Math.max(.6, Math.min(1.1, q)));
    } else dessiner();
  };
  ov.querySelector('[data-passer]').onclick = () => { ov.remove(); fini(1); };
  if (!GRIM.test) ov.querySelector('[data-passer]').remove();
  dessiner();
}

function ecrire(el, sort) {
  const ids = ELEMENTS[el].de ? [...ELEMENTS[el].de] : selA && selB ? [selA, selB] : [el];
  tracerRunes(ids.slice(0, 2), q => {
    if (q == null) return;
    GRIM.connus.add(el);
    const page = { el, sort, q };
    if (pageCible < GRIM.pages.length) GRIM.pages[pageCible] = page; else GRIM.pages.push(page);
    sauver(); renduBarreSorts(); sMagie(null, 1.5, .4);
    annonce(`${SORTS[sort].nom} écrit sur la page ${pageCible + 1} (qualité ${Math.round(q * 100)} %)`);
    renduGrimoire();
  });
}

/* clics dans le grimoire */
function equiper(el, sort) {
  GRIM.connus.add(el);
  const page = { el, sort, q: 1 };
  while (GRIM.pages.length < pageCible) GRIM.pages.push({ ...page });
  GRIM.pages[pageCible] = page; jeu.pageActive = pageCible;
  sauver(); renduBarreSorts(); sMagie(null, 1.5, .35);
  annonce(`${SORTS[sort].nom} sur la page ${pageCible + 1}`, 1.6);
  pageCible = (pageCible + 1) % GRIM.pagesMax;
  renduGrimoire();
}
export function initGrimoire() {
  const g = $('#grimoire');
  g.addEventListener('click', e => {
    const t = e.target.closest('button,[data-page],[data-el]'); if (!t) return;
    if (t.dataset.onglet) { onglet = t.dataset.onglet; selA = selB = null; sUi(1.1); renduGrimoire(); return; }
    if (t.hasAttribute('data-fermer')) { ouvrirGrimoire(false); jeu.reprendre(); return; }
    if (t.hasAttribute('data-vider')) { selA = selB = null; renduGrimoire(); return; }
    if (t.dataset.niv != null) { filtreNiv = +t.dataset.niv; renduGrimoire(); return; }
    if (t.dataset.equiper) { const [el, s] = t.dataset.equiper.split('|'); equiper(el, s); return; }
    if (t.hasAttribute('data-tout')) { toutDecouvrir(); sMagie(null, 1.4, .4); renduGrimoire(); return; }
    if (t.dataset.page != null && !t.dataset.effacer) { pageCible = +t.dataset.page; sUi(1.2); renduGrimoire(); return; }
    if (t.dataset.effacer != null) { GRIM.pages.splice(+t.dataset.effacer, 1); pageCible = Math.min(pageCible, GRIM.pages.length); jeu.pageActive = Math.min(jeu.pageActive, GRIM.pages.length - 1); sauver(); renduGrimoire(); return; }
    if (t.dataset.el) {
      const id = t.dataset.el; sUi(1.3);
      if (onglet === 'fusion') { if (!selA || (selA && selB)) { selA = id; selB = null; } else selB = id; }
      else selA = id;
      renduGrimoire(); return;
    }
    if (t.dataset.ecrire) { const [el, s] = t.dataset.ecrire.split('|'); ecrire(el, s); return; }
    if (t.dataset.arme) { armeSel = t.dataset.arme; renduGrimoire(); return; }
    if (t.dataset.incruster) {
      const id = t.dataset.incruster, A = ARMES[armeSel], els = GRIM.enchant[armeSel] || (GRIM.enchant[armeSel] = []);
      if (pointsEnchant() + coutEnchant(id) > GRIM.capacite) { annonce('Capacité d’enchantement dépassée (10 points).'); return; }
      if (els.length >= A.emplacements) els.shift();
      els.push(id); sMagie(null, 1.1, .3); annonce(`${nomAttribut(armeSel, id)} incrusté dans ${A.nom.toLowerCase()}`, 1.6); ARS.majLueur(); renduGrimoire(); return;
    }
    if (t.dataset.retirer != null) { (GRIM.enchant[armeSel] || []).splice(+t.dataset.retirer, 1); ARS.majLueur(); renduGrimoire(); }
  });
  g.addEventListener('input', e => { if (e.target.id === 'chercheSort') { recherche = e.target.value; const l = $('#listeSorts'); l.innerHTML = listeSorts(); peindre(l); } });
  g.addEventListener('change', e => { if (e.target.id === 'modeTest') { GRIM.test = e.target.checked; sauver(); renduGrimoire(); }
    if (e.target.id === 'manaInfini') { GRIM.manaInfini = e.target.checked; sauver(); } });
}
export { commandesHtml };
