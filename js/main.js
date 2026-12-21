/* main.js — démarrage et boucle du bac à sable de combat (sorts, fusions, armes enchantées, physique). */
import * as THREE from '../vendor/three.module.min.js';
import { initPhysique, world, synchroniser, R } from './physique.js';
import { initRendu, construireArene, composer, scene, camera, ARENE, renderer, majImpact, impactFrame } from './scene.js';
import { loadHumans } from './human.js';
import { initVfx, majVfx, lumiere } from './vfx.js';
import { Joueur } from './joueur.js';
import { Arsenal } from './armes.js';
import { ennemis, placerMannequins, vague, lierEnnemis, Leurre, invoquer } from './ennemis.js';
import { acteurs, lancer, arreterCanal, canalActif, majSorts, majEtats, lierSorts, MONDE, contactsViolents, contreparties } from './sorts.js';
import { SORTS, GRIM, charger, ELEMENTS } from './magie.js';
import './magie10.js';
import { initEntrees, IN, finImage, appui, liberer } from './entrees.js';
import * as UI from './interface.js';
import { debloquerSon, placerAuditeur } from './son.js';

const $ = s => document.querySelector(s);
const TEST = new URLSearchParams(location.search).has('test');   // captures automatiques : pas de verrouillage de souris
const etat = {
  demarre: false, pause: false, pageActive: 0, recharges: [], surcharge: 0, surchargeT: 0, bloqueSorts: 0, incant: null, roue: null,
  enJeu: () => etat.demarre && !etat.pause,
  reprendre: () => { etat.pause = false; IN.bloque = false; $('#c').requestPointerLock?.(); },
  ralenti: () => MONDE.echelle < 1,
  invoquerLeurres: (n, d) => { for (let i = 0; i < n; i++) leurres.push(new Leurre(joueur, i, d)); },
  invoquer: (P, p) => invoquer(P, p),
  historique: [],
  /* retour dans le temps : position et vie d'il y a s secondes */
  retour: (s) => {
    const h = etat.historique, i = Math.max(0, h.length - 1 - Math.round(s * 10)), e = h[i]; if (!e) return;
    for (let k = h.length - 1; k > i; k -= 2) { const q = h[k]; for (let j = 0; j < 3; j++) particuleRetour(q.p); }
    joueur.teleporter(e.p.clone()); joueur.vie = Math.max(joueur.vie, e.vie); h.length = i + 1; UI.flash(.35); UI.annonce('Retour dans le temps', 1.5);
  },
};
const leurres = [];
let particuleRetour = () => {}, V = null;
let joueur, arsenal, file;

function progression(k, txt) { $('#charge i').style.width = Math.round(k * 100) + '%'; $('#charge span').textContent = txt; }

async function demarrer() {
  progression(.05, 'Moteur physique…');
  await initPhysique();
  initRendu($('#c'));
  progression(.2, 'Personnages et animations…');
  const ok = await loadHumans();
  if (!ok) { progression(1, 'Impossible de charger les personnages.'); return; }
  progression(.6, 'L’arène…');
  await new Promise(r => setTimeout(r, 30));
  construireArene();
  initVfx(scene, camera);
  for (const p of ARENE.braseros) { const l = lumiere(p, 0xff8a3a, 10, 12); l.vacille = true; }
  charger();
  joueur = new Joueur(scene); acteurs.push(joueur);
  arsenal = new Arsenal(joueur);
  lierSorts(joueur, UI, etat); lierEnnemis(joueur, UI);
  V = await import('./vfx.js'); particuleRetour = p => V.particule({ p: p.clone().add(new THREE.Vector3(0, 1 + Math.random(), 0)), v: new THREE.Vector3(), vie: .8, t0: .3, t1: 0, c0: new THREE.Color(0xa0c8ff).multiplyScalar(2), cell: 0 });
  placerMannequins();
  initEntrees($('#c'));
  UI.initInterface(joueur, arsenal, etat); UI.initGrimoire();
  placerAuditeur(camera);
  file = new R.EventQueue(true);
  progression(1, 'Prêt');
  // première image (compile les shaders avant le clic)
  joueur.majCamera(0); composer.render();
  $('#charge').classList.add('fini');
  $('#jouer').hidden = false;
  window.__jeu = { ents: (await import('./physique.js')).ents, joueur, arsenal, ennemis, etat, vague, scene, camera, world, GRIM, SORTS, lancer, UI };
  requestAnimationFrame(boucle);
}

$('#jouer').addEventListener('click', () => {
  debloquerSon(); etat.demarre = true; $('#titre').classList.add('cache'); $('#c').requestPointerLock?.();
  UI.annonce('Bienvenue dans l’arène ! Clic droit pour lancer un sort, G pour le grimoire.', 5);
});
document.addEventListener('pointerlockchange', () => {
  if (!document.pointerLockElement && etat.demarre && !UI.grimoireOuvert() && !IN.sansVerrou) { $('#pauseMsg').hidden = false; }
  else $('#pauseMsg').hidden = true;
});
$('#pauseMsg').addEventListener('click', () => { $('#c').requestPointerLock?.(); });

function effectuer(page, cout) {
  const S = SORTS[page.sort], niv = ELEMENTS[page.el].niv, C = contreparties(niv);
  const res = lancer(page, joueur, etat); if (!res) return;
  UI.tuto('sort');
  joueur.mana -= cout; etat.recharges[etat.pageActive] = joueur.bonus.ascension ? Math.min(S.recharge, .5) : S.recharge; joueur.attaqueT = .6;
  if (joueur.bonus.ascension) return;
  // contreparties
  if (C.sang) { const n = joueur.vieMax * C.sang / 100; joueur.vie = Math.max(1, joueur.vie - n); joueur.flashDegats = 1; UI.chiffre(joueur.pos.clone().setY(joueur.pos.y + 2.2), n, 0xd01030); }
  if (C.epuisement) { joueur.bonus.epuise = C.epuisement; UI.annonce('Épuisé…', 1.2); }
  if (C.surcharge) ajouterSurcharge(C.surcharge);
  if (niv >= 5) impactFrame(joueur.main(), niv >= 8 ? 2 : 1);
}
function ajouterSurcharge(n) {
  etat.surcharge += n; etat.surchargeT = 1.5;
  if (etat.surcharge >= 100) {
    etat.surcharge = 0; etat.bloqueSorts = 3; joueur.st.etourdi = 1.2; joueur.degats(15);
    UI.annonce('SURCHARGE !', 1.6); UI.flash(.4); V.explosionVisuelle(joueur.centre(), 1.6, 0xff5020, false); joueur.secouer(.6);
  }
}
/* aperçu au sol de la zone touchée par le sort choisi */
let viseeMesh = null;
const FORMES_ZONE = ['zone', 'pilier', 'nuke', 'pluie', 'tornade', 'singularite', 'bigbang', 'genese', 'teleport', 'orbital', 'construit', 'invoque', 'mur'];
function rayonVisee(S) {
  const P = S.p;
  if (S.forme === 'zone') return P.soi ? 0 : P.rayon;
  if (S.forme === 'nuke') return P.rayon * .5; if (S.forme === 'pluie') return P.rayon < 40 ? P.rayon : 0; if (S.forme === 'bigbang') return P.rayon * .5;
  if (S.forme === 'genese') return P.rayon * .6; if (S.forme === 'teleport') return .8; if (S.forme === 'orbital') return 2.5; if (S.forme === 'construit') return 7; if (S.forme === 'invoque') return 3; if (S.forme === 'mur') return P.type === 'dome' ? 0 : 2;
  if (S.forme === 'projectile' && P.impact?.rayon >= 2) return P.impact.rayon;
  return P.rayon || 0;
}
function majVisee() {
  const page = GRIM.pages[etat.pageActive];
  if (!viseeMesh) {
    viseeMesh = new THREE.Group();
    const anneau = new THREE.Mesh(new THREE.RingGeometry(.94, 1, 64).rotateX(-Math.PI / 2), new THREE.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: .8, depthWrite: false, toneMapped: false }));
    const disque = new THREE.Mesh(new THREE.CircleGeometry(1, 64).rotateX(-Math.PI / 2), new THREE.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: .12, depthWrite: false, toneMapped: false }));
    viseeMesh.add(anneau, disque); viseeMesh.renderOrder = 9; scene.add(viseeMesh);
  }
  const S = page && SORTS[page.sort], r = S && FORMES_ZONE.concat('projectile').includes(S.forme) ? rayonVisee(S) : 0;
  const h = joueur.cibleHit;
  if (!etat.demarre || etat.pause || !r || !h || h.p.distanceTo(joueur.pos) > 90 || Math.abs(h.n.y) < .5) { viseeMesh.visible = false; return; }
  viseeMesh.visible = true; viseeMesh.position.set(h.p.x, h.p.y + .06, h.p.z); viseeMesh.scale.setScalar(r);
  const c = new THREE.Color(ELEMENTS[page.el].col).multiplyScalar(1.6); viseeMesh.children.forEach(m => m.material.color.copy(c));
  viseeMesh.children[0].material.opacity = .55 + Math.sin(performance.now() * .006) * .25;
}
let prec = performance.now(), acc = 0;
function boucle(t) {
  requestAnimationFrame(boucle);
  let dt = Math.min(.05, (t - prec) / 1000); prec = t;
  const enJeu = etat.enJeu() && (!!document.pointerLockElement || TEST || IN.sansVerrou);

  // grimoire (G) ; Échap le ferme
  if (etat.demarre && appui('KeyG')) {
    if (UI.grimoireOuvert()) { UI.ouvrirGrimoire(false); etat.reprendre(); }
    else { arreterCanal(); etat.incant = null; etat.pause = true; IN.bloque = true; liberer(); UI.ouvrirGrimoire(true); UI.tuto('grimoire'); }
  }
  if (UI.grimoireOuvert() && appui('Escape')) { UI.ouvrirGrimoire(false); etat.pause = false; IN.bloque = false; }

  // roue des sorts : Tab maintenu, la souris choisit, le temps ralentit
  if (enJeu && IN.touches.has('Tab')) {
    if (!etat.roue) etat.roue = { x: 0, y: 0, sel: etat.pageActive };
    const R = etat.roue; R.x += IN.dx; R.y += IN.dy; IN.dx = IN.dy = 0;
    const L = Math.hypot(R.x, R.y); if (L > 40) { R.x *= 60 / L; R.y *= 60 / L; const n = GRIM.pages.length; const a = Math.atan2(R.y, R.x) + Math.PI / 2; R.sel = ((Math.round(a / (Math.PI * 2) * n) % n) + n) % n; }
    UI.roue(true, R.sel);
  } else if (etat.roue) { const s = etat.roue.sel; etat.roue = null; UI.roue(false); if (GRIM.pages[s] && s !== etat.pageActive) { etat.pageActive = s; UI.renduBarreSorts(); UI.infoSort(GRIM.pages[s]); UI.tuto('roue'); } }
  if (etat.roue) dt *= .25;

  if (enJeu) {
    // choix du sort
    for (let i = 0; i < 9; i++) if (appui('Digit' + (i + 1)) && GRIM.pages[i]) { etat.pageActive = i; UI.renduBarreSorts(); UI.infoSort(GRIM.pages[i]); UI.tuto('roue'); }
    if (IN.molette && !etat.roue) { const n = GRIM.pages.length; etat.pageActive = ((etat.pageActive + IN.molette) % n + n) % n; UI.renduBarreSorts(); UI.infoSort(GRIM.pages[etat.pageActive]); UI.tuto('roue'); }
    if (['KeyW', 'KeyA', 'KeyS', 'KeyD'].some(k => IN.touches.has(k))) UI.tuto('bouger');
    if (appui('Space')) UI.tuto('sauter'); if (appui('KeyQ')) UI.tuto('dash'); if (IN.clics[0]) UI.tuto('arme');
    if (appui('KeyF')) arsenal.suivante(IN.touches.has('ShiftLeft') ? -1 : 1);
    if (appui('KeyR')) arsenal.recharger();
    if (appui('KeyV')) { vague(5); UI.annonce('Une vague d’ennemis arrive !', 2); }
    joueur.visee = IN.boutons[1];
    // lancer un sort (les sorts de haut niveau s'incantent d'abord : on est ralenti et un gros coup interrompt)
    const page = GRIM.pages[etat.pageActive];
    if (page && IN.clics[2] && joueur.vivant() && !joueur.perso.rag && !etat.incant && !etat.roue) {
      const S = SORTS[page.sort], r = etat.recharges[etat.pageActive] || 0, niv = ELEMENTS[page.el].niv, C = contreparties(niv);
      const cout = joueur.bonus.ascension || GRIM.manaInfini ? 0 : S.p.canal ? S.cout * .25 : S.cout;
      if (etat.bloqueSorts > 0) UI.annonce('Surchauffe : attends un instant', 1);
      else if (r > 0) { } else if (joueur.mana < cout) UI.annonce('Pas assez de mana', 1);
      else if (C.incantation > 0 && !joueur.bonus.ascension) { etat.incant = { page, t: 0, duree: C.incantation, vie0: joueur.vie, cout, cercleT: 0 }; joueur.perso.jouer('sortCanal'); }
      else effectuer(page, cout);
    }
    if (etat.incant) {
      const I = etat.incant; I.t += dt; I.cercleT -= dt;
      const col = ELEMENTS[I.page.el].col;
      if (I.cercleT <= 0) { I.cercleT = .3; V.cercle(joueur.pos.clone().setY(joueur.pos.y + .05), col, 1.2 + I.t * 1.6, .5); }
      for (let i = 0; i < 3; i++) { const m = joueur.main(), d = V.R3(1).normalize().multiplyScalar(1.2); V.particule({ p: m.clone().add(d), v: d.multiplyScalar(-2.2), vie: .45, t0: .12, t1: .03, c0: new THREE.Color(col).multiplyScalar(3), cell: 0 }); }
      if (joueur.vie < I.vie0 - 8 || joueur.perso.rag || !joueur.vivant()) { etat.incant = null; joueur.perso.arreter('sortCanal'); UI.annonce('Incantation brisée !', 1.4); V.etincelles(joueur.main(), 30, col, 6); ajouterSurcharge(15); }
      else if (I.t >= I.duree) { etat.incant = null; joueur.perso.arreter('sortCanal'); effectuer(I.page, I.cout); }
    }
    joueur.incante = !!etat.incant;
    arsenal.maj(dt, IN.clics[0] && !joueur.perso.rag, IN.boutons[0] && !joueur.perso.rag);
  } else if (canalActif()) arreterCanal();
  for (let i = 0; i < etat.recharges.length; i++) if (etat.recharges[i] > 0) etat.recharges[i] -= dt;
  // la surcharge redescend quand on arrête de lancer
  etat.surchargeT -= dt; if (etat.surchargeT <= 0) etat.surcharge = Math.max(0, etat.surcharge - dt * 12);
  if (etat.bloqueSorts > 0) etat.bloqueSorts -= dt;
  majVisee();

  if (!etat.pause) {
    // micro-arrêt à l'impact (sensation de coup)
    if (MONDE.hitstop > 0) { MONDE.hitstop -= dt; dt *= .15; }
    joueur.maj(dt, enJeu);
    etat.histT = (etat.histT || 0) + dt; if (etat.histT > .1) { etat.histT = 0; etat.historique.push({ p: joueur.pos.clone(), vie: joueur.vie }); if (etat.historique.length > 300) etat.historique.shift(); }
    // physique à pas fixe (ralentie pendant le sort Ralenti)
    acc += dt * MONDE.echelle;
    let n = 0;
    while (acc >= 1 / 60 && n < 4) { world.step(file); contactsViolents(file); acc -= 1 / 60; n++; }
    synchroniser();
    for (const e of [...ennemis]) e.maj(dt);
    for (let i = leurres.length - 1; i >= 0; i--) if (!leurres[i].maj(dt)) leurres.splice(i, 1);
    majEtats(joueur, dt);
    if (GRIM.manaInfini) joueur.mana = joueur.manaMax;
    majSorts(dt * (MONDE.echelle < 1 ? .5 : 1), canalActif(), !IN.boutons[2]);
    majVfx(dt); majImpact(dt);
    UI.majHud(dt); UI.majChiffres(dt);
  }
  composer.render();
  finImage();
}

demarrer().catch(e => { console.error(e); progression(1, 'Erreur : ' + e.message); });
