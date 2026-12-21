/* main.js — démarrage et boucle du bac à sable de combat (sorts, fusions, armes enchantées, physique). */
import * as THREE from '../vendor/three.module.min.js';
import { initPhysique, world, synchroniser, R } from './physique.js';
import { initRendu, construireArene, composer, scene, camera, ARENE, renderer } from './scene.js';
import { loadHumans } from './human.js';
import { initVfx, majVfx, lumiere } from './vfx.js';
import { Joueur } from './joueur.js';
import { Arsenal } from './armes.js';
import { ennemis, placerMannequins, vague, lierEnnemis, Leurre } from './ennemis.js';
import { acteurs, lancer, arreterCanal, canalActif, majSorts, majEtats, lierSorts, MONDE, contactsViolents } from './sorts.js';
import { SORTS, GRIM, charger } from './magie.js';
import { initEntrees, IN, finImage, appui, liberer } from './entrees.js';
import * as UI from './interface.js';
import { debloquerSon, placerAuditeur } from './son.js';

const $ = s => document.querySelector(s);
const TEST = new URLSearchParams(location.search).has('test');   // captures automatiques : pas de verrouillage de souris
const etat = {
  demarre: false, pause: false, pageActive: 0, recharges: [],
  enJeu: () => etat.demarre && !etat.pause,
  reprendre: () => { etat.pause = false; IN.bloque = false; $('#c').requestPointerLock?.(); },
  ralenti: () => MONDE.echelle < 1,
  invoquerLeurres: (n, d) => { for (let i = 0; i < n; i++) leurres.push(new Leurre(joueur, i, d)); },
};
const leurres = [];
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
  lierSorts(joueur, UI); lierEnnemis(joueur, UI);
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
  UI.annonce('Bienvenue dans l’arène. Tab ouvre le grimoire.', 4);
});
document.addEventListener('pointerlockchange', () => {
  if (!document.pointerLockElement && etat.demarre && !UI.grimoireOuvert() && !IN.sansVerrou) { $('#pauseMsg').hidden = false; }
  else $('#pauseMsg').hidden = true;
});
$('#pauseMsg').addEventListener('click', () => { $('#c').requestPointerLock?.(); });

let prec = performance.now(), acc = 0;
function boucle(t) {
  requestAnimationFrame(boucle);
  let dt = Math.min(.05, (t - prec) / 1000); prec = t;
  const enJeu = etat.enJeu() && (!!document.pointerLockElement || TEST || IN.sansVerrou);

  // grimoire
  if (etat.demarre && appui('Tab')) {
    if (UI.grimoireOuvert()) { UI.ouvrirGrimoire(false); etat.reprendre(); }
    else { arreterCanal(); etat.pause = true; IN.bloque = true; liberer(); UI.ouvrirGrimoire(true); }
  }
  if (UI.grimoireOuvert() && appui('Escape')) { UI.ouvrirGrimoire(false); etat.pause = false; IN.bloque = false; }

  if (enJeu) {
    // choix du sort
    for (let i = 0; i < 9; i++) if (appui('Digit' + (i + 1)) && GRIM.pages[i]) { etat.pageActive = i; UI.renduBarreSorts(); }
    if (IN.molette) { const n = GRIM.pages.length; etat.pageActive = ((etat.pageActive + IN.molette) % n + n) % n; UI.renduBarreSorts(); }
    if (appui('KeyF')) arsenal.suivante(IN.touches.has('ShiftLeft') ? -1 : 1);
    if (appui('KeyR')) arsenal.recharger();
    if (appui('KeyV')) { vague(5); UI.annonce('Une vague d’ennemis arrive !', 2); }
    joueur.visee = IN.boutons[1];
    // lancer un sort
    const page = GRIM.pages[etat.pageActive];
    if (page && IN.clics[2] && joueur.vivant() && !joueur.perso.rag) {
      const S = SORTS[page.sort], r = etat.recharges[etat.pageActive] || 0;
      const cout = S.p.canal ? S.cout * .25 : S.cout;
      if (r > 0) { } else if (joueur.mana < cout) UI.annonce('Pas assez de mana', 1);
      else {
        const res = lancer(page, joueur, etat);
        if (res) { joueur.mana -= cout; etat.recharges[etat.pageActive] = S.recharge; joueur.attaqueT = .6; }
      }
    }
    arsenal.maj(dt, IN.clics[0] && !joueur.perso.rag, IN.boutons[0] && !joueur.perso.rag);
  } else if (canalActif()) arreterCanal();
  for (let i = 0; i < etat.recharges.length; i++) if (etat.recharges[i] > 0) etat.recharges[i] -= dt;

  if (!etat.pause) {
    joueur.maj(dt, enJeu);
    // physique à pas fixe (ralentie pendant le sort Ralenti)
    acc += dt * MONDE.echelle;
    let n = 0;
    while (acc >= 1 / 60 && n < 4) { world.step(file); contactsViolents(file); acc -= 1 / 60; n++; }
    synchroniser();
    for (const e of [...ennemis]) e.maj(dt);
    for (let i = leurres.length - 1; i >= 0; i--) if (!leurres[i].maj(dt)) leurres.splice(i, 1);
    majEtats(joueur, dt);
    majSorts(dt * (MONDE.echelle < 1 ? .5 : 1), canalActif(), !IN.boutons[2]);
    majVfx(dt);
    UI.majHud(dt); UI.majChiffres(dt);
  }
  composer.render();
  finImage();
}

demarrer().catch(e => { console.error(e); progression(1, 'Erreur : ' + e.message); });
