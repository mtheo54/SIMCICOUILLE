/* sorts.js — tout ce qui se passe quand un sort est lancé, et les réactions physiques du monde :
   le feu se propage (caisses, arbres, prairie), l'eau l'éteint et mouille, la foudre suit l'eau et le métal,
   la glace fige et rend glissant, les explosions soufflent les objets et projettent les corps en ragdoll. */
import * as THREE from '../vendor/three.module.min.js';
import { R, world, ents, MATS, G, groupes, TOUT, rayon, souffle, pousser, retirer, objet, cibleDe, solFixe, boite, vec, enregistrer, oublier } from './physique.js';
import { scene, camera, ARENE, MAT, dansBassin, caisse, baril, impactFrame } from './scene.js';
import { ELEMENTS, SORTS, gagnerMaitrise } from './magie.js';
import * as V from './vfx.js';
import * as SON from './son.js';
import { clamp, lerp } from './util.js';

export const acteurs = [];                 // joueur, ennemis, leurres
export const MONDE = { echelle: 1, ralentiT: 0, echelleR: .3, hitstop: 0 };
let joueur = null, ui = null;
let etat_ = {};
export function lierSorts(j, interfaceJeu, etat) { joueur = j; ui = interfaceJeu; etat_ = etat || {}; }

const C = h => new THREE.Color(h);
const UP = new THREE.Vector3(0, 1, 0);

/* ---------- style visuel d'un élément ---------- */
function famille(id) {
  const n = id.replace(/^g_/, '');
  if (/feu|lave|plasma|soleil|explosion|etoile|cendre/.test(n)) return 'feu';
  if (/glace|blizzard/.test(n)) return 'glace';
  if (/foudre|orage|velocite|chrono|magnet/.test(n)) return 'foudre';
  if (/eau|maree|vapeur/.test(n)) return 'eau';
  if (/terre|metal|obsidienne|sable|rouille|petrif|mecanique|gravite/.test(n)) return 'terre';
  if (/ombre|neant|cauchemar|singularite|mort|vampir|sang/.test(n)) return 'ombre';
  if (/lumiere|sacre|prisme|cristal|rempart|miroir/.test(n)) return 'lumiere';
  if (/nature|poison|spores|acide|vie/.test(n)) return 'nature';
  if (/air|tempete|plume|son|espace|brume|illusion|esprit/.test(n)) return 'air';
  const t = ELEMENTS[id]?.traits || [0, 0, 0, 0, 0, 0];
  if (t[0] > .5) return 'feu'; if (t[0] < -.5) return 'glace'; if (t[3] > .8) return 'foudre'; if (t[5] < -.5) return 'ombre'; return 'arcane';
}
export function couleur(el) { return ELEMENTS[el]?.col ?? 0xb06bff; }
/* une particule de traînée selon l'élément */
function trace(el, p, k = 1) {
  const f = famille(el), col = couleur(el);
  switch (f) {
    case 'feu': V.flamme(p, .6 * k, col); break;
    case 'glace': V.particule({ p, v: V.R3(.4), vie: .5, t0: .3 * k, t1: 0, c0: C(0xcff6ff).multiplyScalar(2), c1: C(col), cell: 0 }); if (Math.random() < .4) V.flocons(p, 1, .2); break;
    case 'foudre': V.particule({ p: p.clone().add(V.R3(.15)), v: V.R3(2), vie: .15, t0: .25 * k, t1: 0, c0: C(0xffffff).multiplyScalar(3), c1: C(col), cell: 2 }); break;
    case 'eau': V.gouttes(p, 1, V.R3(.5), col); V.particule({ p, v: V.R3(.3), vie: .35, t0: .3 * k, t1: .1, c0: C(col).multiplyScalar(1.2), a0: .6, cell: 0 }); break;
    case 'terre': V.particule({ p, v: V.R3(.4), vie: .8, t0: .3 * k, t1: .6 * k, c0: C(0x8a7a60), a0: .45, cell: 1, add: false }); break;
    case 'ombre': V.particule({ p: p.clone().add(V.R3(.1)), v: V.R3(.5), vie: .6, t0: .4 * k, t1: .1, c0: C(0x160a24), a0: .8, cell: 1, add: false }); V.particule({ p, v: V.R3(.3), vie: .3, t0: .25 * k, t1: 0, c0: C(col).multiplyScalar(2.5), cell: 0 }); break;
    case 'nature': V.particule({ p, v: V.R3(.6), vie: .6, t0: .22 * k, t1: 0, c0: C(col).multiplyScalar(2), cell: 0, grav: -1 }); break;
    case 'air': V.particule({ p, v: V.R3(.6), vie: .4, t0: .35 * k, t1: .5, c0: C(col), a0: .35, cell: 1 }); break;
    default: V.particule({ p, v: V.R3(.4), vie: .4, t0: .3 * k, t1: 0, c0: C(col).multiplyScalar(2.5), cell: 0 });
  }
}

/* ======================================================================
   EFFETS : appliquer un ensemble d'effets à une cible (acteur, objet, arbre)
   k = intensité (1 = coup complet, dt pour les effets continus)
   ====================================================================== */
const _d = new THREE.Vector3();
export function appliquer(cible, eff, o = {}) {
  if (!cible) return;
  const k = o.k ?? 1, el = o.el;
  if (cible.degats) return appliquerActeur(cible, eff, o, k);
  if (cible.b) return appliquerObjet(cible, eff, o, k);
  if (cible.inflam != null && eff.brule) cible.feu = Math.max(cible.feu, eff.brule * 6);
}
function dirDe(cible, o) {
  if (o.dir) return o.dir.clone();
  const c = cible.centre ? cible.centre() : vec(cible.b.translation());
  return o.point ? c.sub(o.point).normalize() : new THREE.Vector3(0, 1, 0);
}
function appliquerActeur(a, eff, o, k) {
  if (!a.vivant()) { if ((eff.pousse || eff.leve) && a.perso?.rag) a.perso.pousserRag(dirDe(a, o).multiplyScalar((eff.pousse || 0) * 10 * k).add(new THREE.Vector3(0, (eff.leve || 0) * 10 * k, 0)), o.point); return; }
  const ami = o.source && o.source.equipe === a.equipe && !a.st?.confusion;
  const st = a.st || (a.st = {});
  if (eff.soinAllie && (ami || a === o.source)) a.soigner(eff.soinAllie * k);
  if (ami && !eff.toucheAmis) return;
  let deg = (eff.deg || 0) * k * (o.puissance || 1) * multNiveau(o);
  if (st.mouille > 0 && eff.elec) deg *= 2;
  if (st.corrode > 0) deg *= 1.3;
  if (st.marque > 0) deg *= 1.25;
  if (o.source && o.source.bonus?.mutant) deg *= 1.4;
  if (o.epargne && a === o.epargne) deg *= .2;
  if (st.gel >= 1 && (eff.pousse || 0) * k > 10) { deg += 30; st.gel = 0; V.flocons(a.centre(), 40, .6); SON.sGlace(a.pos, .7); }   // le bloc de glace éclate
  if (eff.brule) { st.feu = Math.max(st.feu || 0, eff.brule * 4 * Math.min(1, k * 4)); if (st.mouille > 0) { st.feu = 0; V.fumee(a.centre(), 1, 0xcfd6dc); } }
  if (eff.eteint) { if (st.feu > 0) { st.feu = 0; V.fumee(a.centre(), 1.2, 0xd8e0e6); SON.sFeu(a.pos, .2); } }
  if (eff.mouille) st.mouille = Math.max(st.mouille || 0, 8);
  if (eff.gele) { st.gel = Math.min(1.5, (st.gel || 0) + eff.gele * k); st.feu = 0; if (st.gel >= 1) st.geleT = 3.5; }
  if (eff.elec) { st.elec = .9; if (st.mouille > 0) st.etourdi = Math.max(st.etourdi || 0, 1.5); }
  if (eff.poison) st.poison = Math.max(st.poison || 0, 6 * eff.poison);
  if (eff.immobilise) st.immobilise = Math.max(st.immobilise || 0, eff.immobilise * Math.min(1, k * 3 + .3));
  if (eff.aveugle) st.aveugle = Math.max(st.aveugle || 0, eff.aveugle * Math.min(1, k * 3 + .3));
  if (eff.ralentit) st.ralenti = Math.max(st.ralenti || 0, 1.5);
  if (eff.etourdit) st.etourdi = Math.max(st.etourdi || 0, eff.etourdit);
  if (eff.petrifie) { st.petrifie = eff.petrifie; SON.sTerre(a.pos, .6); }
  if (eff.peur) st.peur = eff.peur;
  if (eff.confusion) st.confusion = Math.max(st.confusion || 0, 1.5);
  if (eff.possession && a !== joueur) { st.possession = eff.possession; a.equipe = 'joueur'; ui?.annonce(`${a.nom || 'L’ennemi'} se bat pour toi`); }
  if (eff.corrode) st.corrode = 6;
  if (eff.marque) st.marque = Math.max(st.marque || 0, eff.marque);
  if (eff.efface && a !== joueur && a !== o.source) { a.vie = 0; for (let i = 0; i < 40; i++) V.particule({ p: a.centre().add(V.R3(.6)), v: V.R3(2), vie: .8, t0: .2, t1: 0, c0: C(0xffffff).multiplyScalar(2), cell: 0 }); a.mourir?.(); if (a.perso) { a.perso.group.visible = false; } if (a.mortT) a.mortT = .2; return; }
  if (eff.saigne) st.saigne = 4;
  if (eff.bulle) { st.bulle = eff.bulle; }
  if (eff.apesanteur) st.apesanteur = .3;
  if (eff.enlise) st.enlise = .3;
  if (eff.glisse) st.glisse = .3;
  if (deg > 0) {
    if (deg > 14 && a !== joueur) { st.flash = .09; MONDE.hitstop = Math.max(MONDE.hitstop, Math.min(.07, deg / 900)); }
    if (deg >= 45 && a !== joueur && o.source === joueur && k >= .5) { impactFrame(a.centre(), deg >= 150 ? 2 : 1); MONDE.hitstop = Math.max(MONDE.hitstop, deg >= 150 ? .16 : .1); joueur.secouer(.35); }
    a.degats(deg, o.source, o.el);
    if (o.source && eff.vol) o.source.soigner?.(deg * eff.vol);
    ui?.chiffre(a.centre ? a.centre().add(new THREE.Vector3(0, .9, 0)) : a.pos, deg, couleur(o.el || 'arcane'));
    if (o.el) gagnerMaitrise(o.el, Math.min(2, deg / 40));
  }
  // forces
  let imp = null;
  if (eff.pousse) { imp = dirDe(a, o).setY(0).normalize().multiplyScalar(eff.pousse * 10 * k); imp.y += eff.pousse * 3 * k; }
  if (eff.leve) { imp = imp || new THREE.Vector3(); imp.y += eff.leve * 10 * k; }
  if (eff.attire && o.point) { const d = o.point.clone().sub(a.centre()); const L = d.length(); if (L > .8) { imp = imp || new THREE.Vector3(); imp.addScaledVector(d.normalize(), eff.attire * 10 * k); imp.y += eff.attire * 1.5 * k; } }
  if (eff.ecrase) { imp = new THREE.Vector3(0, -600, 0); st.etourdi = 1.5; }
  if (imp && imp.lengthSq() > 1) a.choc(imp, o.point);
}
function appliquerObjet(e, eff, o, k) {
  if (e.mort) return;
  const M = e.M, b = e.b;
  let deg = (eff.deg || 0) * k * (o.puissance || 1) * multNiveau(o);
  if (eff.fond && e.M.cond) deg *= 3;
  if (eff.brise && M.fragile) deg += 40 * k;
  if (e.cristal) deg *= 2.5;
  if (e.gel > 0 && (eff.pousse || 0) * k > 8) deg += 40;
  if (eff.corrode && M.cond) { deg += 70 * eff.corrode * k; e.rouille = 1; teinter(e, C(0x8a4520), .6); }
  if (eff.brule && M.inflam && !e.mouille) { e.feu = Math.max(e.feu, eff.brule * 5); }
  if (eff.brule && e.mat === 'baril' && k > .2) deg += 30;
  if (eff.eteint && e.feu > 0) { e.feu = 0; V.fumee(vec(b.translation()), 1.2, 0xd8e0e6); }
  if (eff.mouille) e.mouille = 10;
  if (eff.gele) { e.gel = Math.min(1, e.gel + eff.gele * k); if (e.gel > .5) { teinter(e, C(0xbfeaff), .7); e.c.setFriction(.03); e.feu = 0; } }
  if (eff.elec && M.cond) { V.etincelles(vec(b.translation()), 6, 0x9fd8ff, 4); }
  if (eff.cristal && !e.cristal) { e.cristal = true; e.M = { ...M, fragile: true }; e.pv = Math.min(e.pv, 15); teinter(e, C(0xc8b8ff), .8, 0x6040c0); }
  if ((eff.desintegre && b.mass() < 300) || eff.efface) { desintegrer(e); return; }
  if (eff.apesanteur) { b.setGravityScale(-.08, true); e.flotte = 1; b.setAngularDamping(.4); }
  if (deg > 0) { e.pv -= deg; if (e.pv <= 0) { casser(e, o.point); return; } }
  if (!b.isDynamic()) return;
  const m = b.mass(), t = vec(b.translation());
  if (eff.pousse) { const d = dirDe(e, o); d.y = Math.max(d.y, .15); pousser(b, d.normalize(), Math.min(eff.pousse * m * k * .9, eff.pousse * 120 * k)); }
  if (eff.leve) pousser(b, UP, Math.min(eff.leve * m * k * .8, eff.leve * 150 * k));
  if (eff.attire && o.point) { const d = o.point.clone().sub(t); if (d.length() > 1) pousser(b, d.normalize(), Math.min(eff.attire * m * k * .6, eff.attire * 90 * k)); }
  if (eff.attireMetal && o.point && M.cond) { const d = o.point.clone().sub(t); if (d.length() > 1.5) pousser(b, d.normalize(), Math.min(eff.attireMetal * m * k * .8, eff.attireMetal * 400 * k)); }
  if (eff.ecrase) pousser(b, new THREE.Vector3(0, -1, 0), m * 25);
}
function teinter(e, c, k, emis = 0) {
  e.mesh.traverse(m => {
    if (!m.isMesh) return;
    if (!m.userData.mat0) m.userData.mat0 = m.material;
    const src = Array.isArray(m.userData.mat0) ? m.userData.mat0 : [m.userData.mat0];
    const nm = src.map(x => { const y = x.clone(); y.color = (y.color || C(0xffffff)).clone().lerp(c, k); if (emis) { y.emissive = C(emis); y.emissiveIntensity = .3; } return y; });
    m.material = Array.isArray(m.userData.mat0) ? nm : nm[0];
  });
}

/* ---------- objets qui se brisent ---------- */
const debris = [];
export function casser(e, point) {
  if (e.mort) return;
  const t = vec(e.b.translation()), v = e.b.linvel();
  retirer(e);
  if (e.lumiere) { V.eteindre(e.lumiere); e.lumiere = null; }
  const n = e.mat === 'verre' || e.cristal ? 12 : e.mat === 'bois' ? 7 : e.mat === 'pierre' ? 6 : 0;
  if (e.mat === 'baril') { setTimeout(() => explosion(t, 4.2, 60, 38, { brule: 1, source: null, el: 'explosion' }), 60); return; }
  if (e.mat === 'voiture') { explosion(t, 5, 70, 45, { brule: 1, el: 'explosion' }); return; }
  if (e.mat === 'verre' || e.cristal) SON.sVerre(t); else SON.sImpact(t, 1.5, .8);
  const mat = e.cristal ? new THREE.MeshPhysicalMaterial({ color: 0xc8b8ff, transparent: true, opacity: .6, roughness: .1 }) : e.mat === 'verre' ? MAT.verre : e.mat === 'bois' ? MAT.bois : MAT.pierre;
  for (let i = 0; i < n; i++) {
    const s = e.mat === 'verre' || e.cristal ? [.15 + Math.random() * .25, .15 + Math.random() * .3, .03] : e.mat === 'bois' ? [.8, .12, .18] : [.35, .3, .3];
    const m = new THREE.Mesh(new THREE.BoxGeometry(...s), mat); m.castShadow = true; scene.add(m);
    const p = t.clone().add(V.R3(.5));
    const d = objet(m, { t: 'boite', hx: s[0] / 2, hy: s[1] / 2, hz: s[2] / 2 }, e.mat === 'verre' || e.cristal ? 'verre' : e.mat === 'bois' ? 'bois' : 'pierre', p, { pv: 9999, carburant: 6 });
    d.debris = true; d.feu = e.feu * .5;
    d.b.setLinvel({ x: v.x + (Math.random() - .5) * 4, y: v.y + Math.random() * 3, z: v.z + (Math.random() - .5) * 4 }, true);
    d.b.setAngvel({ x: Math.random() * 10, y: Math.random() * 10, z: Math.random() * 10 }, true);
    debris.push({ e: d, t: 10 + Math.random() * 4 });
  }
  for (let i = 0; i < 10; i++) V.fumee(t, .5, e.mat === 'bois' ? 0x6a5a48 : 0x8a8580);
}
function desintegrer(e) {
  const t = vec(e.b.translation());
  for (let i = 0; i < 30; i++) V.particule({ p: t.clone().add(V.R3(.6)), v: V.R3(2), vie: .8, t0: .2, t1: 0, c0: C(0x9a60ff).multiplyScalar(3), cell: 0, frein: 2 });
  retirer(e);
}

/* ---------- explosion ---------- */
export function explosion(p, r, deg, force, o = {}) {
  if (r >= 4 && joueur && p.distanceTo(joueur.pos) < 70) { impactFrame(p, r >= 10 ? 2 : 1); MONDE.hitstop = Math.max(MONDE.hitstop, r >= 10 ? .18 : .09); }
  V.explosionVisuelle(p, r * .8, o.col || 0xff7a1a);
  SON.sExplosion(p, Math.min(1.5, r / 4));
  V.marque(new THREE.Vector3(p.x, .01, p.z), r * .7, 'brule', 40);
  souffle(p, r * 1.6, force * .9, { leve: .8 });
  for (const a of acteurs) {
    const c = a.centre(); const d = c.distanceTo(p); if (d > r * 1.4) continue;
    const kk = Math.pow(1 - d / (r * 1.4), 1.2);
    appliquer(a, { deg: deg * kk, pousse: force * kk * 2.5, leve: force * kk * 1.2, brule: o.brule ? o.brule * kk : 0 }, { point: p, source: o.source, el: o.el, k: 1, epargne: o.epargne });
  }
  for (const e of [...ents]) { const t = vec(e.b.translation()); const d = t.distanceTo(p); if (d < r) appliquerObjet(e, { deg: deg * (1 - d / r), brule: o.brule ? .8 : 0 }, { point: p, k: 1 }); }
  if (o.brule) allumerZone(p, r * .8);
  if (joueur) { const d = joueur.pos.distanceTo(p); joueur.secouer(Math.max(0, 1.2 - d / (r * 4))); }
}

/* ======================================================================
   FEU : objets, arbres, prairie
   ====================================================================== */
export function allumerZone(p, r) {
  for (const e of ents) if (e.M.inflam && vec(e.b.translation()).distanceTo(p) < r) e.feu = Math.max(e.feu, 3);
  for (const s of ARENE.statiques) if (s.p.distanceTo(p) < r + s.r) s.feu = Math.max(s.feu, 4);
  enflammerHerbe(p, r);
}
function celluleA(x, z) {
  const P = ARENE.prairie; if (!P) return -1;
  const i = Math.floor((x - P.x0) / P.N), j = Math.floor((z - P.z0) / P.N);
  if (i < 0 || j < 0 || i >= P.nx || j >= P.nz) return -1; return i + j * P.nx;
}
export function enflammerHerbe(p, r) {
  const P = ARENE.prairie; if (!P) return;
  for (let dx = -r; dx <= r; dx += P.N) for (let dz = -r; dz <= r; dz += P.N) {
    if (dx * dx + dz * dz > r * r) continue;
    const i = celluleA(p.x + dx, p.z + dz); if (i < 0) continue;
    const c = ARENE.cellules[i]; if (c.etat === 0 && !c.mouille) { c.etat = 1; c.t = 3.5 + Math.random() * 2; }
  }
}
function eteindreHerbe(p, r) {
  const P = ARENE.prairie; if (!P) return;
  for (let dx = -r; dx <= r; dx += P.N) for (let dz = -r; dz <= r; dz += P.N) { const i = celluleA(p.x + dx, p.z + dz); if (i < 0) continue; const c = ARENE.cellules[i]; c.mouille = 15; if (c.etat === 1) { c.etat = 2; } }
}
let herbeT = 0, herbeSale = false;
const lumieresHerbe = [];
function majFeu(dt) {
  // objets
  for (const e of [...ents]) {
    if (e.mouille > 0) e.mouille -= dt;
    if (e.feu > 0 && e.mouille > 0) { e.feu = 0; V.fumee(vec(e.b.translation()), 1, 0xd8e0e6); }
    if (e.feu > 0) {
      const t = vec(e.b.translation());
      e.carburant -= dt; e.feu = e.carburant > 0 ? Math.min(6, e.feu + dt * .6) : e.feu - dt;
      if (Math.random() < dt * 30) V.flamme(t.clone().add(V.R3(.35)), .7 + Math.min(1, e.feu / 4) * .5);
      if (!e.lumiere) { e.lumiere = V.lumiere(t, 0xff7a2a, 14, 9); e.lumiere.vacille = true; }
      e.lumiere.p.copy(t);
      e.pv -= dt * 6; if (!e.noirci && e.carburant < 8) { e.noirci = true; teinter(e, C(0x1a1410), .75); }
      if (e.pv <= 0) { casser(e); continue; }
      // propagation
      for (const f of ents) if (f !== e && f.M.inflam && f.feu <= 0 && !(f.mouille > 0) && vec(f.b.translation()).distanceTo(t) < 1.5 && Math.random() < dt * .8) f.feu = 1.5;
      for (const s of ARENE.statiques) if (s.feu <= 0 && s.p.distanceTo(t) < s.r + 1.2 && Math.random() < dt * .5) s.feu = 2;
      if (t.y < 1) enflammerHerbe(t, 1.2);
      for (const a of acteurs) if (a.vivant() && a.centre().distanceTo(t) < 1.4) appliquer(a, { deg: 8, brule: .3 }, { k: dt, el: 'feu' });
      if (e.feu <= 0 || e.carburant <= 0 && e.feu <= 0) { V.eteindre(e.lumiere); e.lumiere = null; e.feu = 0; }
    } else if (e.lumiere) { V.eteindre(e.lumiere); e.lumiere = null; }
    if (e.gel > 0) { e.gel -= dt * .05; if (e.gel <= 0) { e.c.setFriction(e.M.friction); } }
    if (e.flotte > 0) { e.flotte -= dt * .12; if (e.flotte <= 0) e.b.setGravityScale(1, true); }
  }
  // arbres
  for (const s of ARENE.statiques) {
    if (s.feu <= 0) continue;
    s.carburant -= dt; if (s.carburant <= 0) { s.feu -= dt; } else s.feu = Math.min(8, s.feu + dt);
    for (let i = 0; i < 3; i++) if (Math.random() < dt * 25) V.flamme(s.p.clone().add(V.R3(1.3)), 1.2);
    if (!s.lumiere && s.feu > 0) { s.lumiere = V.lumiere(s.p, 0xff6a20, 26, 16); s.lumiere.vacille = true; }
    s.brule = Math.min(1, s.brule + dt * .03); s.mat.color.setRGB(1, 1, 1).lerp(C(0x150f0a), s.brule);
    if (Math.random() < dt) enflammerHerbe(new THREE.Vector3(s.p.x, 0, s.p.z), 2.5);
    for (const a of acteurs) if (a.vivant() && a.centre().distanceTo(s.p) < 2.4) appliquer(a, { deg: 10, brule: .4 }, { k: dt, el: 'feu' });
    if (s.feu <= 0) { V.eteindre(s.lumiere); s.lumiere = null; s.feu = 0; }
  }
  // prairie
  const P = ARENE.prairie; if (!P) return;
  herbeT -= dt; let actives = 0;
  const brulantes = [];
  for (let i = 0; i < ARENE.cellules.length; i++) {
    const c = ARENE.cellules[i];
    if (c.mouille > 0) c.mouille -= dt;
    if (c.etat !== 1) continue;
    actives++; c.t -= dt;
    const x = P.x0 + (i % P.nx + .5) * P.N, z = P.z0 + (Math.floor(i / P.nx) + .5) * P.N;
    brulantes.push([x, z]);
    if (Math.random() < dt * 9) V.flamme(new THREE.Vector3(x + (Math.random() - .5) * P.N, .1, z + (Math.random() - .5) * P.N), .9);
    if (Math.random() < dt * 1.2) {
      const voisins = [i - 1, i + 1, i - P.nx, i + P.nx]; const v = voisins[Math.floor(Math.random() * 4)];
      if (v >= 0 && v < ARENE.cellules.length && ARENE.cellules[v].etat === 0 && !(ARENE.cellules[v].mouille > 0)) { ARENE.cellules[v].etat = 1; ARENE.cellules[v].t = 3 + Math.random() * 2.5; }
    }
    for (const a of acteurs) if (a.vivant() && Math.abs(a.pos.x - x) < 1.2 && Math.abs(a.pos.z - z) < 1.2 && a.pos.y < 1) appliquer(a, { deg: 6, brule: .25 }, { k: dt, el: 'feu' });
    for (const s of ARENE.statiques) if (s.feu <= 0 && Math.hypot(s.p.x - x, s.p.z - z) < 2 && Math.random() < dt * .3) s.feu = 2;
    if (c.t <= 0) { c.etat = 2; herbeSale = true; V.marque(new THREE.Vector3(x, .01, z), 1.6, 'brule', 90); }
  }
  // lumières : quelques-unes réparties sur le front de flammes
  while (lumieresHerbe.length < Math.min(3, Math.ceil(actives / 12))) { const l = V.lumiere(new THREE.Vector3(), 0xff6a20, 18, 14); l.vacille = true; lumieresHerbe.push(l); }
  while (lumieresHerbe.length > Math.min(3, Math.ceil(actives / 12))) V.eteindre(lumieresHerbe.pop());
  lumieresHerbe.forEach((l, i) => { const b = brulantes[Math.floor((i + .5) / lumieresHerbe.length * brulantes.length)]; if (b) l.p.set(b[0], 1, b[1]); });
  if (herbeSale && herbeT <= 0) {
    herbeT = .5; herbeSale = false;
    const im = P.im, cd = im.userData.cellDe, m = new THREE.Matrix4(), s = new THREE.Vector3(), q = new THREE.Quaternion(), p = new THREE.Vector3();
    for (let i = 0; i < cd.length; i++) {
      const c = ARENE.cellules[cd[i]];
      if (c.etat === 2 && !c.fait) { im.userData.mat0[i].decompose(p, q, s); s.y *= .15; m.compose(p, q, s); im.setMatrixAt(i, m); im.setColorAt(i, C(0x110d0a)); }
    }
    for (const c of ARENE.cellules) if (c.etat === 2) c.fait = true;
    im.instanceMatrix.needsUpdate = true; im.instanceColor.needsUpdate = true;
  }
}

/* ======================================================================
   PROJECTILES
   ====================================================================== */
const projectiles = [];
const geoBoule = new THREE.SphereGeometry(1, 16, 12);
function meshProjectile(sort, el, taille) {
  const col = couleur(el), g = new THREE.Group();
  if (sort.p.roche) {
    const m = new THREE.Mesh(new THREE.DodecahedronGeometry(taille * 1.3, 0), MAT.pierre); m.castShadow = true; g.add(m); return g;
  }
  if (sort.p.glace || sort.p.lame) {
    const m = new THREE.Mesh(new THREE.ConeGeometry(taille * .6, taille * 6, 6), new THREE.MeshPhysicalMaterial({ color: sort.p.lame ? 0x1a1420 : 0xcff4ff, roughness: .05, metalness: sort.p.lame ? .6 : 0, transparent: !sort.p.lame, opacity: .85, emissive: sort.p.lame ? 0x200030 : 0x3a8ac0, emissiveIntensity: .6 }));
    m.rotation.x = Math.PI / 2; g.add(m); return g;
  }
  const coeur = new THREE.Mesh(geoBoule, new THREE.MeshBasicMaterial({ color: C(0xffffff).lerp(C(col), .35).multiplyScalar(3), toneMapped: false }));
  coeur.scale.setScalar(taille * .55); g.add(coeur);
  const halo = new THREE.Mesh(geoBoule, new THREE.MeshBasicMaterial({ color: C(col).multiplyScalar(2), transparent: true, opacity: .45, blending: THREE.AdditiveBlending, depthWrite: false, toneMapped: false }));
  halo.scale.setScalar(taille); g.add(halo);
  return g;
}
function lancerProjectile(sort, el, depart, dir, source, puissance) {
  const p = sort.p, nb = p.nb || 1;
  for (let i = 0; i < nb; i++) {
    const d = dir.clone();
    if (nb > 1) { const a = (i - (nb - 1) / 2) * (p.ecart || .2) / Math.max(1, nb - 1) * 2; d.applyAxisAngle(UP, a); }
    const mesh = meshProjectile(sort, el, p.taille || .3); mesh.position.copy(depart); scene.add(mesh);
    const lum = sort.p.roche ? null : V.lumiere(depart, couleur(el), 6 + (p.taille || .3) * 12, 7);
    projectiles.push({ sort, el, p: depart.clone(), v: d.multiplyScalar(p.v), mesh, lum, vie: 4, source, puissance, cible: null, delai: i * .06 });
  }
}
function majProjectiles(dt) {
  for (let i = projectiles.length - 1; i >= 0; i--) {
    const q = projectiles[i];
    if (q.delai > 0) { q.delai -= dt; continue; }
    q.vie -= dt;
    q.v.y -= 9.8 * (q.sort.p.g || 0) * dt;
    // tête chercheuse
    if (q.sort.p.tete) {
      if (!q.cible || !q.cible.vivant()) q.cible = plusProche(q.p, 30, q.source, q.v);
      if (q.cible) { const d = q.cible.centre().sub(q.p).normalize().multiplyScalar(q.v.length()); q.v.lerp(d, Math.min(1, dt * 3.5)); }
    }
    const pas = q.v.clone().multiplyScalar(dt), L = pas.length();
    const exclu = q.source?.col;
    let hit = rayon(q.p, pas.clone().normalize(), L + (q.sort.p.taille || .3) * .5, TOUT, exclu);
    // acteurs proches de la trajectoire
    let touche = null;
    for (const a of acteurs) {
      if (a === q.source || !a.vivant() || (a.equipe === q.source?.equipe && !a.st?.confusion)) continue;
      if (a.bonus?.intangible) continue;
      const c = a.centre(), t = clamp(c.clone().sub(q.p).dot(pas) / (L * L || 1), 0, 1), pr = q.p.clone().addScaledVector(pas, t);
      if (Math.abs(pr.y - c.y) < .95 && Math.hypot(pr.x - c.x, pr.z - c.z) < .45 + (q.sort.p.taille || .3) * .5 && (!hit || t * L < hit.t)) { touche = a; hit = { p: pr, n: q.v.clone().normalize().negate(), cible: a, t: t * L }; }
    }
    // dômes
    for (const m of murs) if (m.dome && !m.fini && q.source !== m.source) { const d0 = q.p.distanceTo(m.p), d1 = q.p.clone().add(pas).distanceTo(m.p); if ((d0 > m.r) !== (d1 > m.r)) { hit = { p: q.p.clone(), n: q.p.clone().sub(m.p).normalize(), cible: null, t: 0 }; m.pv -= 10; } }
    // miroir : on renvoie
    if (touche && touche.bonus?.miroir) { q.v.reflect(hit.n).multiplyScalar(1.1); q.source = touche; V.gerbe(hit.p, 0xd0f0ff, 16, 4); SON.sMagie(hit.p, 2, .3); continue; }
    if (hit) { impact(q, hit); finProjectile(q, i); continue; }
    q.p.add(pas); q.mesh.position.copy(q.p);
    if (q.sort.p.glace || q.sort.p.lame) q.mesh.lookAt(q.p.clone().add(q.v));
    else q.mesh.rotation.x += dt * 8;
    if (q.lum) q.lum.p.copy(q.p);
    for (let k = 0; k < 3; k++) trace(q.el, q.p.clone().addScaledVector(pas, -k / 3), (q.sort.p.taille || .3) * 2.2);
    if (q.vie <= 0) { if (q.sort.p.roche || q.sort.p.impact?.explo) impact(q, { p: q.p, n: UP.clone() }); finProjectile(q, i); }
  }
}
function finProjectile(q, i) { scene.remove(q.mesh); if (q.lum) V.eteindre(q.lum); projectiles.splice(i, 1); }
function impact(q, hit) {
  const I = q.sort.p.impact || {}, el = q.el, col = couleur(el), p = hit.p.clone().addScaledVector(hit.n, .05);
  const o = { point: p, source: q.source, el, puissance: q.puissance, dir: q.v.clone().normalize() };
  if (I.explo) explosion(p, I.rayon || 3, I.deg || 30, I.pousse || 10, { brule: I.brule, source: q.source, el, col });
  else {
    V.gerbe(p, col, 26, 6, .3); V.lumiere(p, col, 14, 6, .3);
    if (I.rayon > 0) { zoneInstant(p, I.rayon, I, o); V.onde(p, col, I.rayon * 1.6, .4, Math.abs(hit.n.y) > .6); }
    else appliquer(hit.cible || cibleDe(hit.c), I, o);
    sonElement(el, p);
  }
  // effets d'impact spéciaux
  if (q.sort.p.roche) {
    const m = new THREE.Mesh(new THREE.DodecahedronGeometry((q.sort.p.taille || .4) * 1.3, 0), MAT.pierre); m.castShadow = true; scene.add(m);
    const r = objet(m, { t: 'boule', r: (q.sort.p.taille || .4) * 1.1 }, 'pierre', p.clone().addScaledVector(hit.n, .5), { pv: 300 });
    r.b.setLinvel({ x: q.v.x * .4, y: q.v.y * .4, z: q.v.z * .4 }, true); debris.push({ e: r, t: 25 });
    V.etincelles(p, 12, 0xd0c0a0, 5); for (let i = 0; i < 8; i++) V.fumee(p, .5, 0x8a7a68);
  }
  if (I.flaque) zones.push(creerZone({ rayon: I.rayon || 2, duree: I.duree || 8, eff: { deg: I.flaque === 'feu' ? 12 : 22, brule: 1 }, visuel: I.flaque === 'feu' ? 'feuSol' : 'lave' }, el, new THREE.Vector3(p.x, .02, p.z), q.source));
  if (I.chaine) for (let i = 1; i <= I.chaine; i++) setTimeout(() => explosion(p.clone().add(new THREE.Vector3((Math.random() - .5) * 8, 0, (Math.random() - .5) * 8)).setY(.8), 3, 30, 12, { brule: 1, source: q.source, el }), i * 220);
  if (I.bulle && hit.cible) { /* géré par l'état "bulle" */ }
  if (famille(el) === 'feu') { allumerZone(p, (I.rayon || 1) * .6); V.marque(new THREE.Vector3(p.x, .01, p.z), (I.rayon || 1) * .6, 'brule'); }
  if (famille(el) === 'glace') { V.flocons(p, 20, .5); V.marque(new THREE.Vector3(p.x, .01, p.z), 1.2, 'gel'); }
  if (famille(el) === 'eau') { eteindreHerbe(p, 2); V.gouttes(p, 20, hit.n.clone().multiplyScalar(3)); }
}
function sonElement(el, p) {
  const f = famille(el);
  if (f === 'feu') SON.sFeu(p, .6); else if (f === 'glace') SON.sGlace(p); else if (f === 'foudre') SON.sElec(p); else if (f === 'eau') SON.sEau(p, .5, .3);
  else if (f === 'terre') SON.sImpact(p, 1.5, .8); else SON.sMagie(p, .7, .35);
}
/* applique des effets à tout ce qui est dans une sphère */
function zoneInstant(p, r, eff, o) {
  for (const a of acteurs) { const d = a.centre().distanceTo(p); if (d < r + .3) appliquer(a, eff, { ...o, k: (o.k ?? 1) * (1 - d / (r + .3) * .5) }); }
  for (const e of [...ents]) { const d = vec(e.b.translation()).distanceTo(p); if (d < r) appliquer(e, eff, { ...o, k: (o.k ?? 1) * (1 - d / r * .5) }); }
  if (eff.brule) allumerZone(p, r * .7);
  if (eff.eteint || eff.mouille) { eteindreHerbe(p, r); for (const s of ARENE.statiques) if (s.p.distanceTo(p) < r + s.r) { s.feu = 0; } }
}
export function plusProche(p, max, source, dir = null) {
  let best = null, bd = max;
  for (const a of acteurs) {
    if (a === source || !a.vivant() || (source && a.equipe === source.equipe && !a.st?.confusion) || a.leurre && source?.equipe === 'joueur') continue;
    const c = a.centre(), d = c.distanceTo(p); if (d > bd) continue;
    if (dir && c.clone().sub(p).normalize().dot(dir.clone().normalize()) < .3) continue;
    best = a; bd = d;
  }
  return best;
}

/* ======================================================================
   ZONES persistantes (nuages, flaques, verglas, champs…)
   ====================================================================== */
const zones = [];
function creerZone(p, el, centre, source) {
  const z = { p: centre.clone(), r: p.rayon, r0: p.rayon, croit: p.croit, suit: p.suit, duree: p.duree, t: 0, eff: p.eff || {}, el, source, visuel: p.visuel || famille(el), sol: p.sol, nuage: p.nuage, frappeT: 0 };
  if (p.soleilFixe) { const s = new THREE.Mesh(new THREE.SphereGeometry(2.4, 32, 16), new THREE.MeshBasicMaterial({ color: C(0xffe0a0).multiplyScalar(5), toneMapped: false })); s.position.copy(centre).setY(16); scene.add(s); z.soleilMesh = s; z.lum = V.lumiere(centre.clone().setY(15), 0xffd890, 220, 60); }
  if (p.gelBassin && ARENE.eau) gelerBassin(p.duree);
  // anneau lumineux au sol
  const anneau = new THREE.Mesh(new THREE.RingGeometry(z.r * .96, z.r, 64).rotateX(-Math.PI / 2), new THREE.MeshBasicMaterial({ color: C(couleur(el)).multiplyScalar(1.5), transparent: true, opacity: .5, blending: THREE.AdditiveBlending, depthWrite: false, toneMapped: false }));
  anneau.position.set(centre.x, .05, centre.z); scene.add(anneau); z.anneau = anneau;
  if (p.sol === 'glace' || p.visuel === 'lave') {
    const sol = new THREE.Mesh(new THREE.CircleGeometry(z.r, 48).rotateX(-Math.PI / 2), p.visuel === 'lave'
      ? new THREE.MeshStandardMaterial({ color: 0x3a0a00, emissive: 0xff3a00, emissiveIntensity: 1.6, roughness: .6 })
      : new THREE.MeshPhysicalMaterial({ color: 0xd6f4ff, roughness: .02, transparent: true, opacity: .55, clearcoat: 1 }));
    sol.position.set(centre.x, .04, centre.z); sol.renderOrder = 3; scene.add(sol); z.solMesh = sol;
    if (p.visuel === 'lave') { z.lum = V.lumiere(centre.clone().setY(.6), 0xff4a10, 18, 9); z.lum.vacille = true; }
  }
  if (z.nuage) {
    const n = new THREE.Group();
    for (let i = 0; i < 14; i++) { const s = new THREE.Mesh(new THREE.SphereGeometry(1, 10, 8), new THREE.MeshStandardMaterial({ color: 0x3a3e4a, roughness: 1, transparent: true, opacity: .85 })); s.scale.set(1.6 + Math.random() * 1.6, .8 + Math.random() * .5, 1.6 + Math.random() * 1.6); s.position.set((Math.random() - .5) * z.r * 1.4, Math.random() * .6, (Math.random() - .5) * z.r * 1.4); n.add(s); }
    n.position.set(centre.x, 11, centre.z); scene.add(n); z.nuageMesh = n;
  }
  return z;
}
function majZones(dt) {
  for (let i = zones.length - 1; i >= 0; i--) {
    const z = zones[i]; z.t += dt;
    const fin = z.t >= z.duree, k = Math.min(1, z.t / .3) * (z.duree - z.t < .6 ? Math.max(0, (z.duree - z.t) / .6) : 1);
    if (z.suit && z.source) { z.p.set(z.source.pos.x, z.p.y, z.source.pos.z); z.anneau.position.set(z.p.x, .05, z.p.z); }
    if (z.croit) { z.r = z.r0 + (z.croit - z.r0) * Math.min(1, z.t / (z.duree * .7)); const sc = z.r / z.r0; z.anneau.scale.set(sc, 1, sc); if (z.solMesh) z.solMesh.scale.set(sc, 1, sc); }
    if (z.eff.gaz) { let boum = false; for (const e of ents) if (e.feu > 0 && vec(e.b.translation()).distanceTo(z.p) < z.r + 1) boum = true; for (const a of acteurs) if (a.st?.feu > 0 && a.pos.distanceTo(z.p) < z.r + 1) boum = true; for (const q of projectiles) if (famille(q.el) === 'feu' && q.p.distanceTo(z.p) < z.r) boum = true; for (const y of zones) if (y !== z && y.eff.brule && y.p.distanceTo(z.p) < z.r + y.r) boum = true;
      if (boum) { z.t = z.duree; explosion(z.p.clone().setY(1.2), z.r + 1.5, 70, 32, { brule: 1, source: z.source, el: 'explosion' }); } }
    if (z.soleilMesh) { z.soleilMesh.material.color.setScalar(5 * k).multiply(C(0xffe0a0)); z.lum.i = 220 * k; }
    z.anneau.material.opacity = .5 * k;
    if (z.solMesh) z.solMesh.material.opacity = (z.visuel === 'lave' ? 1 : .55) * k, z.solMesh.material.transparent = true;
    // effets continus
    const eff = z.eff;
    for (const a of acteurs) {
      const d = Math.hypot(a.pos.x - z.p.x, a.pos.z - z.p.z); if (d > z.r || a.pos.y > z.p.y + 6) continue;
      appliquer(a, eff, { k: dt, point: z.p, source: z.source, el: z.el });
      if (eff.cache && a.equipe === 'joueur') a.cache = .2;
    }
    if (eff.apesanteur || eff.gele || eff.brule || eff.poison || eff.desintegre || eff.corrode || eff.attireMetal) for (const e of [...ents]) { const t = vec(e.b.translation()); if (Math.hypot(t.x - z.p.x, t.z - z.p.z) < z.r) appliquer(e, eff, { k: dt, point: z.p, el: z.el }); }
    if (eff.apesanteur) for (const e of ents) { const t = vec(e.b.translation()); if (Math.hypot(t.x - z.p.x, t.z - z.p.z) < z.r && t.y < 5) { e.b.applyImpulse({ x: 0, y: e.b.mass() * 12 * dt, z: 0 }, true); } }
    if (eff.brule && Math.random() < dt * 2) allumerZone(z.p, z.r * .7);
    // éclairs du nuage
    if (eff.frappe) {
      z.frappeT -= dt;
      if (z.frappeT <= 0) {
        z.frappeT = eff.frappe > 1 ? .35 : .7;
        const cibles = acteurs.filter(a => a.vivant() && a !== z.source && a.equipe !== z.source?.equipe && Math.hypot(a.pos.x - z.p.x, a.pos.z - z.p.z) < z.r);
        let pt;
        if (cibles.length) { const c = cibles[Math.floor(Math.random() * cibles.length)]; pt = c.pos.clone().addScaledVector(c.vel || new THREE.Vector3(), eff.frappe > 1 ? .5 : 0); }
        else pt = z.p.clone().add(new THREE.Vector3((Math.random() - .5) * z.r * 1.6, 0, (Math.random() - .5) * z.r * 1.6));
        frappeCiel('foudre', pt.setY(0), 2.2, { deg: 40, elec: 1, pousse: 8 }, z.source, z.el);
      }
    }
    // visuels
    const n = Math.min(14, z.r * z.r * .35) * dt * 30;
    for (let j = 0; j < n; j++) {
      const a = Math.random() * 6.28, rr = Math.sqrt(Math.random()) * z.r, p = new THREE.Vector3(z.p.x + Math.cos(a) * rr, z.p.y + .1, z.p.z + Math.sin(a) * rr);
      visuelZone(z, p, k);
    }
    if (fin) { scene.remove(z.anneau); if (z.solMesh) scene.remove(z.solMesh); if (z.nuageMesh) scene.remove(z.nuageMesh); if (z.soleilMesh) scene.remove(z.soleilMesh); if (z.lum) V.eteindre(z.lum); zones.splice(i, 1); }
    else if (z.nuageMesh) { z.nuageMesh.rotation.y += dt * .1; z.nuageMesh.children.forEach(s => s.material.opacity = .85 * k); }
  }
}
function visuelZone(z, p, k) {
  const col = couleur(z.el), f = z.visuel;
  if (Math.random() > .35) return;
  if (f === 'feuSol') { V.flamme(p, .8); return; }
  if (f === 'radiation') { V.particule({ p: p.clone().setY(.2 + Math.random() * 2), v: new THREE.Vector3(0, .6, 0), vie: 1.5, t0: .25, t1: .05, c0: C(0x7aff40).multiplyScalar(2), a0: .7 * k, cell: 0 }); return; }
  if (f === 'hiver') { V.particule({ p: p.clone().setY(3 + Math.random() * 8), v: new THREE.Vector3(.5, -1.5, 0), vie: 3, t0: .12, t1: .08, c0: C(0x8a8a90), a0: .8, cell: 3, add: false }); return; }
  if (f === 'gelee') { V.particule({ p: p.clone().setY(.1 + Math.random() * .4), v: V.R3(.6), vie: .8, t0: .3, t1: .1, c0: C(0x707078), a0: .9, cell: 0, add: false }); return; }
  if (f === 'lave') { if (Math.random() < .3) V.flamme(p, .6); V.particule({ p, v: new THREE.Vector3(0, .5, 0), vie: .6, t0: .3, t1: 0, c0: C(0xff8a2a).multiplyScalar(3), cell: 0 }); return; }
  if (z.eff.cache || z.el === 'brume' || z.el === 'vapeur' || z.el === 'sable' || z.el === 'cendre') { V.particule({ p: p.clone().setY(.4 + Math.random() * 2.2), v: V.R3(.5), vie: 2.5, t0: 1.4, t1: 2.6, c0: C(col).multiplyScalar(.7), a0: .4 * k, cell: 1, add: false, vrot: .3 }); if (z.el === 'cendre') V.particule({ p: p.clone().setY(4), v: new THREE.Vector3(0, -2, 0), vie: 2, t0: .06, t1: .03, c0: C(0xff8a2a).multiplyScalar(4), cell: 2 }); return; }
  if (z.el === 'poison' || z.el === 'spores') { V.particule({ p: p.clone().setY(.3 + Math.random() * 1.5), v: V.R3(.4), vie: 2, t0: .9, t1: 1.8, c0: C(col).multiplyScalar(.6), a0: .35 * k, cell: 1, add: false }); return; }
  if (z.el === 'blizzard' || z.sol === 'glace') { V.flocons(p.clone().setY(Math.random() * 4), 1, .2); return; }
  if (z.eff.apesanteur) { V.particule({ p, v: new THREE.Vector3(0, 1.5, 0), vie: 1.5, t0: .12, t1: 0, c0: C(col).multiplyScalar(2), cell: 0 }); return; }
  V.particule({ p, v: new THREE.Vector3(0, 1 + Math.random(), 0), vie: .9, t0: .2, t1: 0, c0: C(col).multiplyScalar(2.2), a0: k, cell: 0 });
}
/* frappe depuis le ciel (foudre, colonne solaire, lames, rocher) */
function frappeCiel(type, p, r, eff, source, el) {
  const haut = p.clone().add(new THREE.Vector3((Math.random() - .5) * 2, 22, (Math.random() - .5) * 2));
  if (type === 'foudre') { V.rayonVisuel(haut, p, 0x9fd8ff, .15, .2, 2.2); V.rayonVisuel(haut, p, 0xffffff, .06, .12, 1.4); SON.sElec(p, 1); V.lumiere(p.clone().setY(3), 0xbfe4ff, 80, 30, .25); V.etincelles(p, 20, 0xbfe4ff, 8); V.marque(p, r * .6, 'brule'); }
  else if (type === 'soleil') {
    const col = new THREE.Mesh(new THREE.CylinderGeometry(r, r * 1.2, 60, 24, 1, true), new THREE.MeshBasicMaterial({ color: C(0xffc060).multiplyScalar(3), transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, toneMapped: false, side: THREE.DoubleSide }));
    col.position.copy(p).setY(30); V.ephemere(col, .9, (o, k) => { o.material.opacity = (1 - k); o.scale.set(1 - k * .5, 1, 1 - k * .5); });
    explosion(p, r, eff.deg, eff.pousse, { brule: 1, source, el, col: 0xffa040 }); return;
  }
  else if (type === 'acier') { for (let i = 0; i < 14; i++) { const a = p.clone().add(new THREE.Vector3((Math.random() - .5) * r * 2, 0, (Math.random() - .5) * r * 2)); V.rayonVisuel(a.clone().setY(12), a, 0xd8e0ea, .04, .2); V.etincelles(a, 4, 0xe0e8f0, 4); } SON.sTir(p, 1.2); }
  else if (type === 'roche') { explosion(p, r, eff.deg || 40, eff.pousse || 20, { source, el, col: 0xa08060 }); return; }
  else if (type === 'meteore') { tomber(p, source, el, eff); return; }
  else if (type === 'barre') { V.rayonVisuel(p.clone().setY(80), p, 0xffffff, .3, .3); V.rayonVisuel(p.clone().setY(80), p, 0xa0c0ff, .8, .2); explosion(p.clone().setY(.5), r * 1.4, eff.deg, eff.pousse, { source, el, col: 0xd0e0ff }); V.marque(p, r, 'brule', 60); return; }
  else if (type === 'comete') { tomber(p, source, el, { deg: eff.deg, pousse: eff.pousse }); setTimeout(() => { explosion(p.clone().setY(1), r, eff.deg, eff.pousse, { source, el, col: 0xa0e0ff }); V.flocons(p.clone().setY(3), 120, r * .5); ui?.flash(.6); for (let i = 0; i < 12; i++) zoneInstant(p.clone().add(V.R3(r * .5)).setY(1), 3, { gele: .5 }, { source, el, point: p }); }, 1450); return; }
  else if (type === 'glace') { V.flocons(p.clone().setY(1.5), 200, r * .4); V.onde(p.clone().setY(.1), 0xd0f8ff, r * 2, .6); V.marque(p, r * .7, 'gel', 40); SON.sGlace(p, 1); V.lumiere(p.clone().setY(2), 0xbfeaff, 80, r * 3, .4); }
  zoneInstant(p.clone().setY(.9), r, eff, { point: p, source, el, k: 1 });
  if (eff.brule) allumerZone(p, r);
}

/* ======================================================================
   MURS, DÔMES, PILIERS
   ====================================================================== */
const murs = [];
function creerMur(sort, el, centre, dir, source) {
  const p = sort.p, m = { t: 0, duree: p.duree, type: p.type, el, source, eff: p.eff, p: centre.clone(), objets: [] };
  if (p.type === 'dome') {
    m.dome = true; m.r = p.rayon; m.pv = 150;
    const mat = new THREE.MeshPhysicalMaterial({ color: p.dore ? 0xffe8a0 : 0xc8b8ff, roughness: .05, transparent: true, opacity: .25, emissive: p.dore ? 0x806020 : 0x5030a0, emissiveIntensity: .4, side: THREE.DoubleSide, depthWrite: false });
    const s = new THREE.Mesh(new THREE.SphereGeometry(m.r, 40, 20, 0, Math.PI * 2, 0, Math.PI / 2), mat); s.position.copy(centre).setY(0); scene.add(s); m.mesh = s;
    const fil = new THREE.Mesh(new THREE.SphereGeometry(m.r * 1.002, 14, 7, 0, Math.PI * 2, 0, Math.PI / 2), new THREE.MeshBasicMaterial({ color: C(couleur(el)).multiplyScalar(2), wireframe: true, transparent: true, opacity: .25, toneMapped: false }));
    s.add(fil); SON.sGlace(centre, .6); V.onde(centre.clone().setY(.1), couleur(el), m.r * 1.3, .5);
  } else {
    const L = p.longueur, H = p.hauteur, cote = new THREE.Vector3(-dir.z, 0, dir.x);
    m.a = centre.clone().addScaledVector(cote, -L / 2); m.b = centre.clone().addScaledVector(cote, L / 2); m.dir = dir.clone();
    if (p.type === 'pierre') {
      const geo = new THREE.BoxGeometry(L, H, .9); const mesh = new THREE.Mesh(geo, MAT.mur); mesh.castShadow = mesh.receiveShadow = true;
      mesh.position.copy(centre).setY(-H / 2); mesh.rotation.y = Math.atan2(dir.x, dir.z); scene.add(mesh); m.mesh = mesh; m.H = H;
      const q = new THREE.Quaternion().setFromEuler(mesh.rotation);
      m.corps = world.createRigidBody(R.RigidBodyDesc.kinematicPositionBased().setTranslation(centre.x, -H / 2, centre.z).setRotation(q));
      world.createCollider(R.ColliderDesc.cuboid(L / 2, H / 2, .45).setCollisionGroups(groupes(G.DECOR, TOUT)), m.corps);
      SON.sTerre(centre, 1); for (let i = 0; i < 16; i++) V.fumee(centre.clone().addScaledVector(cote, (Math.random() - .5) * L), .7, 0x8a7a68);
      zoneInstant(centre.clone().setY(1), 1.5, { leve: 10 }, { point: centre.clone().setY(-1) });
    } else if (p.type === 'ronces') {
      const g = new THREE.Group(), mat = new THREE.MeshStandardMaterial({ color: 0x3a4a1a, roughness: .9 });
      for (let i = 0; i < L * 6; i++) { const c = new THREE.Mesh(new THREE.ConeGeometry(.05, .5 + Math.random() * .6, 4), mat); const t = Math.random(); c.position.copy(m.a).lerp(m.b, t).add(new THREE.Vector3((Math.random() - .5) * .6, Math.random() * H, (Math.random() - .5) * .6)); c.rotation.set(Math.random() * 3, Math.random() * 3, Math.random() * 3); g.add(c); }
      for (let i = 0; i < L * 2; i++) { const s = new THREE.Mesh(new THREE.TorusGeometry(.4 + Math.random() * .3, .04, 4, 12), mat); s.position.copy(m.a).lerp(m.b, Math.random()).setY(.3 + Math.random() * H * .8); s.rotation.set(Math.random() * 3, Math.random() * 3, 0); g.add(s); }
      scene.add(g); m.mesh = g; g.scale.y = .01;
    }
  }
  murs.push(m);
}
function majMurs(dt) {
  for (let i = murs.length - 1; i >= 0; i--) {
    const m = murs[i]; m.t += dt;
    const fin = m.t >= m.duree || (m.dome && m.pv <= 0);
    if (m.type === 'pierre' && m.corps) {
      const k = m.t < .25 ? m.t / .25 : fin ? 0 : m.duree - m.t < .5 ? (m.duree - m.t) / .5 : 1;
      const y = -m.H / 2 + m.H * k; m.mesh.position.y = y; const tr = m.corps.translation(); m.corps.setNextKinematicTranslation({ x: tr.x, y, z: tr.z });
    }
    if (m.type === 'ronces') m.mesh.scale.y = Math.min(1, m.t / .3) * (m.duree - m.t < .5 ? (m.duree - m.t) / .5 : 1);
    if (m.dome) {
      m.mesh.material.opacity = .25 * Math.min(1, m.t / .2) * (m.duree - m.t < .5 ? Math.max(0, (m.duree - m.t) / .5) : 1);
      for (const a of acteurs) { if (a.equipe === m.source?.equipe) continue; const d = Math.hypot(a.pos.x - m.p.x, a.pos.z - m.p.z); if (d < m.r && a.vivant()) { const n = a.pos.clone().sub(m.p).setY(0).normalize(); a.choc(n.multiplyScalar(300)); } }
    }
    if (m.a && (m.type === 'feu' || m.type === 'ronces')) {
      for (let j = 0; j < (m.type === 'feu' ? 6 : 0); j++) { const p = m.a.clone().lerp(m.b, Math.random()); V.flamme(p.setY(.1), 1.3); }
      if (m.type === 'feu' && !m.lum) { m.lum = V.lumiere(m.p.clone().setY(1), 0xff6a20, 30, 14); m.lum.vacille = true; }
      for (const a of acteurs) {
        if (a === m.source || !a.vivant()) continue;
        const ab = m.b.clone().sub(m.a), t = clamp(a.pos.clone().sub(m.a).dot(ab) / ab.lengthSq(), 0, 1), pr = m.a.clone().addScaledVector(ab, t);
        if (Math.hypot(a.pos.x - pr.x, a.pos.z - pr.z) < .8) appliquer(a, m.eff, { k: dt, source: m.source, el: m.el, point: pr });
      }
      if (m.type === 'feu' && Math.random() < dt * 2) { allumerZone(m.a.clone().lerp(m.b, Math.random()), 1.2); }
    }
    if (fin) {
      if (m.mesh) scene.remove(m.mesh);
      if (m.corps) world.removeRigidBody(m.corps);
      if (m.lum) V.eteindre(m.lum);
      if (m.dome && m.pv <= 0) { SON.sVerre(m.p); V.gerbe(m.p.clone().setY(m.r * .5), couleur(m.el), 60, 8, .3); }
      murs.splice(i, 1);
    }
  }
}
function creerPilier(sort, el, p, source) {
  const P = sort.p;
  if (P.eau) {
    for (let i = 0; i < 80; i++) V.gouttes(p.clone().add(V.R3(.4)).setY(.1), 1, new THREE.Vector3((Math.random() - .5) * 2, 12 + Math.random() * 10, (Math.random() - .5) * 2));
    for (let i = 0; i < 30; i++) V.particule({ p: p.clone().add(V.R3(.6)).setY(Math.random() * 6), v: new THREE.Vector3(0, 8, 0), vie: .9, t0: .8, t1: 1.6, c0: C(0xcfe8ff), a0: .4, cell: 1 });
    SON.sEau(p, 1, 1.2); V.marque(p, 2, 'eau');
  } else {
    const geo = new THREE.CylinderGeometry(P.rayon * .8, P.rayon, P.hauteur, 8, 1); const m = new THREE.Mesh(geo, MAT.pierre); m.castShadow = m.receiveShadow = true;
    m.position.copy(p).setY(-P.hauteur / 2); scene.add(m);
    const corps = world.createRigidBody(R.RigidBodyDesc.kinematicPositionBased().setTranslation(p.x, -P.hauteur / 2, p.z));
    world.createCollider(R.ColliderDesc.cylinder(P.hauteur / 2, P.rayon * .9).setCollisionGroups(groupes(G.DECOR, TOUT)), corps);
    murs.push({ t: 0, duree: 8, type: 'pilier', mesh: m, corps, H: P.hauteur, p: p.clone(), maj: true });
    SON.sTerre(p, 1); for (let i = 0; i < 14; i++) V.fumee(p.clone().add(V.R3(1)).setY(.2), .7, 0x8a7a68); V.etincelles(p, 14, 0xc0a880, 6);
  }
  zoneInstant(p.clone().setY(.6), P.rayon + .4, { leve: P.leve, ...(P.eff || {}) }, { point: p.clone().setY(-1), source, el });
  if (joueur) joueur.secouer(.3);
}
// mise à jour des piliers (montée, descente)
function majPiliers() {
  for (const m of murs) if (m.type === 'pilier') {
    const k = m.t < .18 ? m.t / .18 : m.duree - m.t < .6 ? Math.max(0, (m.duree - m.t) / .6) : 1;
    const y = -m.H / 2 + m.H * k; m.mesh.position.y = y; m.corps.setNextKinematicTranslation({ x: m.p.x, y, z: m.p.z });
  }
}

/* ======================================================================
   SORTS CONTINUS (rayons, cônes, saisie) et cas particuliers
   ====================================================================== */
let canal = null;              // sort maintenu en cours
let saisie = null;             // objet tenu par télékinésie
const speciaux = [];           // singularités, tornades, vagues, leurres, objets animés, étoile
let rayonMesh = null;
function meshRayon() {
  if (rayonMesh) return rayonMesh;
  const g = new THREE.Group();
  const m1 = new THREE.Mesh(new THREE.CylinderGeometry(1, 1, 1, 10, 1, true), new THREE.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: .6, blending: THREE.AdditiveBlending, depthWrite: false, toneMapped: false }));
  const m2 = new THREE.Mesh(new THREE.CylinderGeometry(.35, .35, 1, 8, 1, true), new THREE.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: .95, blending: THREE.AdditiveBlending, depthWrite: false, toneMapped: false }));
  g.add(m1, m2); g.renderOrder = 12; rayonMesh = g; return g;
}
function poserRayon(mesh, a, b, larg, col) {
  const L = a.distanceTo(b); mesh.position.copy(a).lerp(b, .5); mesh.quaternion.setFromUnitVectors(UP, b.clone().sub(a).normalize());
  mesh.scale.set(larg * (1 + Math.sin(performance.now() * .03) * .15), L, larg * (1 + Math.sin(performance.now() * .03) * .15));
  mesh.children[0].material.color.copy(C(col).multiplyScalar(2.5));
}

/* ======================================================================
   LANCER un sort (appelé par le jeu)
   ====================================================================== */
export function lancer(page, lanceur, etat) {
  const sort = SORTS[page.sort], el = page.el; if (!sort) return false;
  const P = sort.p, puissance = (page.q || 1) * (lanceur.bonus?.frenesie ? 1.6 : 1);
  const main = lanceur.main(), cible = lanceur.cible.clone(), dir = cible.clone().sub(main).normalize();
  const col = couleur(el);
  gagnerMaitrise(el, .6 / ELEMENTS[el].niv);
  effetLancement(lanceur, el, ELEMENTS[el].niv, main);
  switch (sort.forme) {
    case 'projectile': lancerProjectile(sort, el, main, dir, lanceur, puissance); SON.sMagie(main, famille(el) === 'feu' ? .6 : 1.1, .3); SON.sSouffle(main, 1, .3, .35); break;
    case 'zone': {
      const pt = P.soi ? lanceur.pos.clone() : (lanceur.cibleHit ? lanceur.cibleHit.p.clone() : cible.clone()); pt.y = Math.max(0, pt.y);
      if (P.instant) {
        const go = () => {
          if (P.ciel) frappeCiel(P.ciel, pt, P.rayon, P.eff, lanceur, el);
          else if (P.explo) explosion(pt.clone().setY(pt.y + .5), P.rayon, P.eff.deg, P.eff.pousse, { brule: P.eff.brule, source: lanceur, el, col });
          else { zoneInstant(pt.clone().setY(pt.y + .9), P.rayon, P.eff, { point: pt, source: lanceur, el, puissance }); V.onde(pt.clone().setY(pt.y + .1), col, P.rayon * 1.5, .5); V.gerbe(pt.clone().setY(1), col, 50, P.rayon * 1.5, .35); sonElement(el, pt); if (P.eff.aveugle) V.lumiere(pt.clone().setY(2), 0xffffff, 120, 30, .3); }
        };
        if (P.delai) { marqueurVisee(pt, P.rayon, col, P.delai); setTimeout(go, P.delai * 1000); } else go();
      } else { zones.push(creerZone(P, el, pt, lanceur)); sonElement(el, pt); V.onde(pt.clone().setY(.1), col, P.rayon * 1.4, .5); }
      break;
    }
    case 'mur': {
      const f = new THREE.Vector3(dir.x, 0, dir.z).normalize();
      const pt = P.type === 'dome' ? lanceur.pos.clone() : (lanceur.cibleHit && lanceur.cibleHit.p.distanceTo(lanceur.pos) < 18 ? lanceur.cibleHit.p.clone() : lanceur.pos.clone().addScaledVector(f, 6));
      pt.y = 0; creerMur(sort, el, pt, f, lanceur); if (P.type === 'feu') SON.sFeu(pt, .9);
      break;
    }
    case 'pilier': { const pt = lanceur.cibleHit ? lanceur.cibleHit.p.clone() : cible.clone(); if (pt.distanceTo(lanceur.pos) > 40) return false; pt.y = Math.max(0, pt.y - (lanceur.cibleHit && Math.abs(lanceur.cibleHit.n.y) > .5 ? 0 : 1)); creerPilier(sort, el, pt, lanceur); break; }
    case 'chaine': chaine(sort, el, lanceur, main, dir, puissance); break;
    case 'soi': soi(sort, el, lanceur); break;
    case 'teleport': {
      const h = rayon(lanceur.tete(), lanceur.dirVisee, P.portee, groupes(G.JOUEUR, (1 << G.DECOR) | (1 << G.OBJET)));
      const arr = h ? h.p.clone().addScaledVector(lanceur.dirVisee, -.7) : lanceur.tete().addScaledVector(lanceur.dirVisee, P.portee);
      const sol = rayon(arr.clone().add(new THREE.Vector3(0, .5, 0)), new THREE.Vector3(0, -1, 0), 40, groupes(G.JOUEUR, (1 << G.DECOR) | (1 << G.OBJET)));
      const fin = sol ? sol.p : arr.setY(0);
      poussiereMagique(lanceur.pos.clone().setY(lanceur.pos.y + 1), col); lanceur.teleporter(fin); poussiereMagique(fin.clone().setY(fin.y + 1), col); SON.sMagie(fin, 1.6, .45);
      break;
    }
    case 'singularite': {
      const pt = (lanceur.cibleHit ? lanceur.cibleHit.p.clone() : cible.clone()); pt.y = Math.max(1.2, pt.y + 1.2);
      speciaux.push(creerSingularite(P, el, pt, lanceur)); break;
    }
    case 'vague': speciaux.push({ type: 'vague', t: 0, P, el, source: lanceur, p: lanceur.pos.clone(), dir: new THREE.Vector3(dir.x, 0, dir.z).normalize(), touches: new Set() }); SON.sEau(lanceur.pos, 1, 2); break;
    case 'tornade': { const pt = (lanceur.cibleHit ? lanceur.cibleHit.p.clone() : lanceur.pos.clone().addScaledVector(dir, 8)); pt.y = 0; speciaux.push({ type: 'tornade', t: 0, P, el, source: lanceur, p: pt, dir: new THREE.Vector3(dir.x, 0, dir.z).normalize() }); SON.sSouffle(pt, .5, 2, .8); break; }
    case 'invocation': etat.invoquerLeurres?.(P.nb, P.duree); SON.sMagie(lanceur.pos, 1.3, .5); break;
    case 'tourelle': {
      const pt = lanceur.cibleHit && lanceur.cibleHit.p.distanceTo(lanceur.pos) < 30 ? lanceur.cibleHit.p.clone() : lanceur.pos.clone().addScaledVector(new THREE.Vector3(dir.x, 0, dir.z).normalize(), 5);
      for (let i = 0; i < P.nb; i++) poserAllie(P, el, P.modele === 'drone' ? lanceur.pos.clone().add(new THREE.Vector3(0, 2.5, 0)) : pt.clone().setY(0).add(new THREE.Vector3(i * 1.5, 0, 0)), lanceur);
      break;
    }
    case 'invoque': { const pt = lanceur.cibleHit && lanceur.cibleHit.p.distanceTo(lanceur.pos) < 30 ? lanceur.cibleHit.p.clone() : lanceur.pos.clone().addScaledVector(dir, 4); pt.y = 0; etat.invoquer?.(P, pt); SON.sMagie(pt, .6, .5); V.onde(pt.clone().setY(.1), col, 5, .6); break; }
    case 'nuke': { const pt = lanceur.cibleHit ? lanceur.cibleHit.p.clone() : cible.clone(); lancerNuke(P, el, pt, lanceur); break; }
    case 'pluie': speciaux.push({ type: 'pluie', t: 0, P, el, source: lanceur, n: 0, nukeT: 1, p: (lanceur.cibleHit && P.rayon < 40 ? lanceur.cibleHit.p.clone() : lanceur.pos.clone()).setY(0) }); if (P.peste) zones.push(creerZone({ rayon: Math.min(P.rayon, 40), duree: P.duree + 6, eff: { poison: 1.5 } }, 'poison', lanceur.pos.clone().setY(.02), lanceur)); ui?.annonce(sort.nom, 2); break;
    case 'orbital': speciaux.push({ type: 'orbital', t: 0, P, el, source: lanceur }); break;
    case 'portail': { const a = creerPortail(lanceur.pos.clone().addScaledVector(new THREE.Vector3(dir.x, 0, dir.z).normalize(), 3), col), pt = lanceur.cibleHit ? lanceur.cibleHit.p.clone() : cible.clone(); const b = creerPortail(pt.setY(0).addScaledVector(new THREE.Vector3(dir.x, 0, dir.z).normalize(), -1.5), col); speciaux.push({ type: 'portail', t: 0, duree: P.duree, a, b, el }); SON.sMagie(pt, .9, .5); break; }
    case 'poche': creerPoche(lanceur, P); break;
    case 'construit': { const pt = lanceur.cibleHit ? lanceur.cibleHit.p.clone() : lanceur.pos.clone().addScaledVector(dir, 8); nanoforge(pt.setY(0), P); break; }
    case 'melange': { const s = { source: lanceur }; melangerMonde(s); ui?.flash(.5); ui?.annonce('Les mondes se mélangent', 2.5); SON.sMagie(lanceur.pos, .4, .7); break; }
    case 'bigbang': { const pt = lanceur.cibleHit ? lanceur.cibleHit.p.clone() : cible.clone(); pt.y = 1.5; speciaux.push({ type: 'bigbang', t: 0, R: P.rayon, p: pt, source: lanceur }); break; }
    case 'genese': { const pt = lanceur.cibleHit && lanceur.cibleHit.p.distanceTo(lanceur.pos) < 50 ? lanceur.cibleHit.p.clone() : lanceur.pos.clone().addScaledVector(dir, 14); pt.y = 0; genese(pt, P.rayon, lanceur); break; }
    case 'animation': {
      const h = lanceur.cibleHit; const e = h?.cible && h.cible.b ? h.cible : ents.filter(x => !x.debris).sort((a, b) => vec(a.b.translation()).distanceTo(cible) - vec(b.b.translation()).distanceTo(cible))[0];
      if (!e) return false; speciaux.push({ type: 'anime', t: 0, duree: P.duree, e, source: lanceur, sautT: .5, el }); poussiereMagique(vec(e.b.translation()), 0xffd060); SON.sMagie(vec(e.b.translation()), .8, .5);
      break;
    }
    case 'cone': case 'rayon': case 'saisie':
      if (!P.canal) { cone(sort, el, lanceur, 1, puissance); break; }
      canal = { page, sort, el, lanceur, t: 0, puissance }; lanceur.perso.jouer('sortCanal');
      if (sort.forme === 'saisie') demarrerSaisie(lanceur, P);
      return 'canal';
  }
  lanceur.perso.jouer('sort');
  return true;
}
export function arreterCanal() {
  if (!canal) return;
  if (canal.sort.forme === 'saisie') lacherSaisie(canal.lanceur);
  canal.lanceur.perso.arreter('sortCanal');
  canal = null; if (rayonMesh) rayonMesh.visible = false;
}
export const canalActif = () => canal;

function marqueurVisee(p, r, col, duree) {
  const m = new THREE.Mesh(new THREE.RingGeometry(r * .85, r, 48).rotateX(-Math.PI / 2), new THREE.MeshBasicMaterial({ color: C(col).multiplyScalar(2), transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, toneMapped: false }));
  m.position.copy(p).setY(p.y + .06);
  V.ephemere(m, duree, (o, k) => { o.scale.setScalar(1.3 - k * .3); o.material.opacity = .4 + Math.sin(k * 30) * .3; o.rotation.z = k * 3; });
}
function poussiereMagique(p, col) { for (let i = 0; i < 40; i++) V.particule({ p: p.clone().add(V.R3(.5)), v: V.R3(2.5), vie: .7, t0: .25, t1: 0, c0: C(col).multiplyScalar(2.5), cell: 0, frein: 2 }); V.lumiere(p, col, 20, 8, .4); }

function cone(sort, el, l, k, puissance) {
  const P = sort.p, main = l.main(), d = l.dirVisee.clone(), col = couleur(el), f = famille(el);
  const inst = !P.canal;
  const eff = P.eff, opts = { source: l, el, puissance, k, dir: d };
  // cibles dans le cône
  const dans = (p) => { const v = p.clone().sub(main); const L = v.length(); return L < P.portee && v.normalize().dot(d) > Math.cos(P.angle); };
  for (const a of acteurs) if (a !== l && dans(a.centre())) appliquer(a, eff, { ...opts, point: main });
  for (const e of [...ents]) { const t = vec(e.b.translation()); if (dans(t)) appliquer(e, eff, { ...opts, point: eff.attire || eff.attireMetal ? main.clone().addScaledVector(d, 1.5) : main }); }
  if (eff.brule) for (let i = 0; i < 3; i++) { const p = main.clone().addScaledVector(d, Math.random() * P.portee); if (p.y < 1.2) enflammerHerbe(p, 1); }
  if (eff.eteint || eff.mouille) for (let i = 0; i < 3; i++) { const p = main.clone().addScaledVector(d, Math.random() * P.portee); eteindreHerbe(p, 1.5); for (const s of ARENE.statiques) if (s.p.distanceTo(p) < s.r + 1) s.feu = 0; }
  if (eff.brise) for (const e of [...ents]) if (e.M.fragile && dans(vec(e.b.translation()))) casser(e);
  // visuel
  const n = inst ? 90 : 10;
  for (let i = 0; i < n; i++) {
    const a = Math.random() * 6.28, s = Math.random() * Math.tan(P.angle);
    const perp = new THREE.Vector3().crossVectors(d, UP).normalize(), up2 = new THREE.Vector3().crossVectors(perp, d);
    const vd = d.clone().addScaledVector(perp, Math.cos(a) * s).addScaledVector(up2, Math.sin(a) * s).normalize();
    const v = vd.multiplyScalar(P.portee * (inst ? 2.2 : 1.6) * (.6 + Math.random() * .4));
    if (eff.attire || eff.attireMetal) { const p0 = main.clone().addScaledVector(vd.clone().normalize(), P.portee); V.particule({ p: p0, v: v.clone().negate().multiplyScalar(.9), vie: .5, t0: .25, t1: .05, c0: C(col).multiplyScalar(1.5), a0: .6, cell: 0 }); continue; }
    if (f === 'feu') V.particule({ p: main.clone(), v, vie: .55, t0: .2, t1: .9, c0: C(0xffd070).multiplyScalar(3), c1: C(0xff3a08), a0: .9, cell: 0, frein: 1 });
    else if (f === 'eau') { V.particule({ p: main.clone(), v, vie: .6, t0: .12, t1: .4, c0: C(0xcfe8ff).multiplyScalar(1.3), a0: .7, cell: 0, grav: -6 }); }
    else if (f === 'air') V.particule({ p: main.clone(), v, vie: .45, t0: .3, t1: 1.2, c0: C(0xe8f4ff), a0: .25, cell: 1 });
    else V.particule({ p: main.clone(), v, vie: .45, t0: .2, t1: .6, c0: C(col).multiplyScalar(2), a0: .7, cell: 0 });
  }
  if (inst) { sonElement(el, main); SON.sSouffle(main, f === 'air' ? .8 : 1.2, .5, .7); l.perso.jouer('sort'); }
  else if (Math.random() < .1) { if (f === 'feu') SON.sFeu(main, .35); else if (f === 'eau') SON.sEau(main, .3, .3); }
}
function rayonCanal(dt) {
  const { sort, el, lanceur: l, puissance } = canal, P = sort.p, main = l.main(), col = couleur(el);
  const dir = l.cible.clone().sub(main).normalize();
  const h = rayon(main, dir, P.portee, groupes(G.JOUEUR, TOUT & ~(1 << G.JOUEUR)), l.col);
  let fin = h ? h.p : main.clone().addScaledVector(dir, P.portee);
  // acteurs touchés par le rayon
  let cible = h ? (h.cible?.degats ? h.cible : null) : null;
  for (const a of acteurs) {
    if (a === l || !a.vivant()) continue;
    const c = a.centre(), t = c.clone().sub(main).dot(dir); if (t < 0 || t > main.distanceTo(fin)) continue;
    const pr = main.clone().addScaledVector(dir, t); if (pr.distanceTo(c) < .6) { cible = a; fin = pr; break; }
  }
  const m = meshRayon(); if (!m.parent) scene.add(m); m.visible = true; poserRayon(m, main, fin, P.largeur || .1, col);
  if (cible) appliquer(cible, P.eff, { k: dt, source: l, el, puissance, point: fin, dir });
  else if (h?.cible) appliquer(h.cible, P.eff, { k: dt, source: l, el, puissance, point: fin, dir });
  if (P.eff.brule && fin.y < 1) enflammerHerbe(fin, 1);
  if (Math.random() < dt * 40) V.etincelles(fin, 2, col, 4);
  if (Math.random() < dt * 20) trace(el, fin, 1);
  if (!canal.lum) canal.lum = V.lumiere(fin, col, 25, 8);
  canal.lum.p.copy(fin); canal.lum.duree = 0;
  if (P.divise && h) {
    for (let i = 0; i < P.divise; i++) {
      const r = h.n.clone().add(V.R3(.9)).normalize(); const h2 = rayon(fin.clone().addScaledVector(h.n, .05), r, 14, TOUT);
      const b = h2 ? h2.p : fin.clone().addScaledVector(r, 14);
      if (Math.random() < .5) V.rayonVisuel(fin, b, col, .05, .05);
      if (h2?.cible) appliquer(h2.cible, P.eff, { k: dt * .5, source: l, el, point: b });
    }
  }
  if (Math.random() < dt * 6) SON.sElec(main, .12);
}
function chaine(sort, el, l, main, dir, puissance) {
  const P = sort.p, col = couleur(el);
  let prem = plusProche(main.clone().addScaledVector(dir, 8), P.portee, l, dir);
  // sinon : ce qui est visé (objet métallique, sol)
  const touches = new Set(); let de = main;
  if (!prem) {
    const fin = l.cibleHit ? l.cibleHit.p : main.clone().addScaledVector(dir, P.portee);
    V.rayonVisuel(main, fin, col, .1, .18, 1); V.rayonVisuel(main, fin, 0xffffff, .04, .1, .8); SON.sElec(fin, .8);
    if (l.cibleHit?.cible) appliquer(l.cibleHit.cible, P.eff, { source: l, el, point: fin });
    if (l.cibleHit && dansBassin(fin)) electriserBassin(l, P.eff, el);
    l.perso.jouer('sort'); return;
  }
  let c = prem;
  for (let i = 0; i <= P.sauts && c; i++) {
    const p = c.centre();
    V.rayonVisuel(de, p, col, .1, .2, 1.2); V.rayonVisuel(de, p, 0xffffff, .04, .12, .8); V.etincelles(p, 10, col, 5);
    appliquer(c, P.eff, { source: l, el, point: de, puissance: puissance * (1 - i * .15) });
    if (c.st?.mouille > 0 && dansBassin(c.pos)) electriserBassin(l, P.eff, el);
    touches.add(c); de = p;
    let suiv = null, bd = c.st?.mouille > 0 ? 14 : 9;
    for (const a of acteurs) { if (touches.has(a) || a === l || !a.vivant() || a.equipe === l.equipe) continue; const d = a.centre().distanceTo(p); if (d < bd) { bd = d; suiv = a; } }
    c = suiv;
  }
  V.lumiere(main, col, 40, 12, .2); SON.sElec(main, .9); l.perso.jouer('sort');
}
function electriserBassin(source, eff, el) {
  const E = ARENE.eau; if (!E) return;
  for (let i = 0; i < 8; i++) { const a = new THREE.Vector3(E.x0 + Math.random() * (E.x1 - E.x0), E.y, E.z0 + Math.random() * (E.z1 - E.z0)), b = a.clone().add(V.R3(2)).setY(E.y); V.rayonVisuel(a, b, 0x9fd8ff, .05, .25, .6); }
  for (const a of acteurs) if (a !== source && dansBassin(a.pos) && a.pos.y < E.y) appliquer(a, { deg: eff.deg || 20, elec: 1 }, { source, el, k: 1 });
}
function soi(sort, el, l) {
  const P = sort.p, col = couleur(el);
  if (P.soin) { l.soigner(P.soin); for (let i = 0; i < 40; i++) V.particule({ p: l.pos.clone().add(new THREE.Vector3((Math.random() - .5) * 1.2, Math.random() * .3, (Math.random() - .5) * 1.2)), v: new THREE.Vector3(0, 1.5 + Math.random() * 1.5, 0), vie: 1.2, t0: .18, t1: 0, c0: C(col).multiplyScalar(2.5), cell: 0 }); SON.sMagie(l.pos, 1.5, .4); }
  if (P.saut) { l.v.y = P.saut; l.sol = false; for (let i = 0; i < 40; i++) V.particule({ p: l.pos.clone(), v: new THREE.Vector3((Math.random() - .5) * 4, -2 - Math.random() * 3, (Math.random() - .5) * 4), vie: 1.2, t0: .5, t1: 1.6, c0: C(0xe8eef2), a0: .5, cell: 1 }); SON.sSouffle(l.pos, .6, .6, .8); }
  if (P.ralenti) { MONDE.ralentiT = P.ralenti; MONDE.echelleR = .3; SON.sMagie(l.pos, .5, .6); }
  if (P.stase) { MONDE.ralentiT = P.stase; MONDE.echelleR = .02; SON.sMagie(l.pos, .3, .8); ui?.annonce('Le temps s’arrête', 2); }
  if (P.retour) etat_.retour?.(P.retour);
  if (P.bonus) for (const k in P.bonus) { l.bonus[k] = P.bonus[k]; }
  if (P.bonus?.etoile) speciaux.push({ type: 'etoile', t: 0, duree: P.bonus.etoile, source: l, el, a: 0 });
  V.onde(l.pos.clone().setY(l.pos.y + .1), col, 3, .5); poussiereMagique(l.pos.clone().setY(l.pos.y + 1), col);
}

/* télékinésie */
function demarrerSaisie(l, P) {
  const h = rayon(l.tete(), l.dirVisee, P.portee, groupes(G.JOUEUR, TOUT & ~(1 << G.JOUEUR)), l.col);
  let cible = null;
  if (h?.cible?.b && h.cible.b.isDynamic()) cible = { e: h.cible, b: h.cible.b };
  else if (h?.cible?.perso) { const a = h.cible; if (!a.perso.rag) a.choc(new THREE.Vector3(0, 900, 0)); if (a.perso.rag) cible = { a, b: a.perso.rag.corps.torse.body }; }
  else {
    // l'objet le plus proche de la visée
    let best = null, bd = 3;
    for (const e of ents) { const t = vec(e.b.translation()); const v = t.clone().sub(l.tete()); const L = v.length(); if (L > P.portee) continue; const d = v.normalize().distanceTo(l.dirVisee) * L; if (d < bd) { bd = d; best = e; } }
    if (best) cible = { e: best, b: best.b };
  }
  saisie = cible;
  if (saisie) { saisie.b.wakeUp(); SON.sMagie(l.pos, .5, .4); }
}
function majSaisie(dt) {
  const l = canal.lanceur; if (!saisie) { if (Math.random() < .2) demarrerSaisie(l, canal.sort.p); return; }
  const b = saisie.b; if (saisie.e?.mort) { saisie = null; return; }
  const but = l.tete().addScaledVector(l.dirVisee, 4.2).add(new THREE.Vector3(0, .3, 0));
  const t = vec(b.translation()), d = but.sub(t), m = b.mass();
  const v = b.linvel(), vv = d.multiplyScalar(10).sub(new THREE.Vector3(v.x, v.y, v.z));
  const kmax = saisie.e?.mat === 'voiture' ? .25 : 1;
  b.applyImpulse({ x: vv.x * m * .25 * kmax, y: (vv.y * .25 * kmax + 9.81 * dt) * m, z: vv.z * m * .25 * kmax }, true);
  b.setAngvel({ x: b.angvel().x * .9, y: b.angvel().y * .9 + .05, z: b.angvel().z * .9 }, true);
  if (Math.random() < dt * 40) V.particule({ p: t.clone().add(V.R3(.6)), v: V.R3(.6), vie: .5, t0: .18, t1: 0, c0: C(0xa080ff).multiplyScalar(2.5), cell: 0 });
  if (Math.random() < dt * 10) V.rayonVisuel(l.main(), t, 0xa080ff, .02, .06, .4);
  l.mana -= dt * (saisie.e?.mat === 'voiture' ? 14 : 5);
}
function lacherSaisie(l) {
  if (!saisie) return;
  const b = saisie.b, m = b.mass();
  const f = saisie.e?.mat === 'voiture' ? 22 : 34;
  b.applyImpulse({ x: l.dirVisee.x * f * m, y: (l.dirVisee.y * f + 2) * m, z: l.dirVisee.z * f * m }, true);
  if (saisie.e) saisie.e.lance = 2.5;
  if (saisie.a) { saisie.a.lanceT = 2; }
  V.onde(vec(b.translation()), 0xa080ff, 2, .3, false); SON.sSouffle(vec(b.translation()), .7, .4, .7);
  saisie = null;
}

/* singularité / trou noir */
function creerSingularite(P, el, p, source) {
  const g = new THREE.Group(), col = C(couleur(el) === 0x200830 ? 0xb070ff : couleur(el));
  const noyau = new THREE.Mesh(new THREE.SphereGeometry(.6, 32, 16), new THREE.MeshBasicMaterial({ color: 0x000000 })); g.add(noyau);
  // halo de bord (lueur qui entoure l'horizon)
  const halo = new THREE.Mesh(new THREE.SphereGeometry(.72, 32, 16), new THREE.ShaderMaterial({
    transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, uniforms: { c: { value: col.clone().multiplyScalar(2.2) } },
    vertexShader: 'varying vec3 n; varying vec3 v; void main(){ n = normalize(normalMatrix*normal); vec4 mv = modelViewMatrix*vec4(position,1.); v = normalize(-mv.xyz); gl_Position = projectionMatrix*mv; }',
    fragmentShader: 'uniform vec3 c; varying vec3 n; varying vec3 v; void main(){ float f = pow(1. - abs(dot(n, v)), 3.); gl_FragColor = vec4(c*f, f); }' }));
  g.add(halo);
  // disque d'accrétion : anneau dégradé qui tourne
  const disque = new THREE.Mesh(new THREE.RingGeometry(.75, 2.2, 96, 1), new THREE.ShaderMaterial({
    transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, side: THREE.DoubleSide, uniforms: { t: { value: 0 }, c: { value: col.clone() } },
    vertexShader: 'varying vec2 vP; void main(){ vP = position.xy; gl_Position = projectionMatrix*modelViewMatrix*vec4(position,1.); }',
    fragmentShader: `uniform float t; uniform vec3 c; varying vec2 vP;
      void main(){ float r = length(vP); float a = atan(vP.y, vP.x);
        float bande = .5 + .5*sin(a*3. + r*9. - t*7.) * sin(a*7. - r*5. + t*3.);
        float k = smoothstep(2.2, 1.0, r) * smoothstep(.72, .95, r);
        vec3 col = mix(c*2.5, vec3(1.,.85,1.)*3., smoothstep(1.3, .8, r));
        gl_FragColor = vec4(col * (0.35 + bande*.8) * k, k); }` }));
  disque.rotation.x = -Math.PI / 2.3; g.add(disque);
  g.userData.disque = disque;
  g.position.copy(p); g.scale.setScalar(.01); scene.add(g);
  SON.sMagie(p, .3, .7);
  return { type: 'singularite', t: 0, P, el, source, p, mesh: g, lum: V.lumiere(p, 0x9a60ff, 30, P.rayon * 1.5) };
}
function majSpeciaux(dt) {
  for (let i = speciaux.length - 1; i >= 0; i--) {
    const s = speciaux[i]; s.t += dt; let fini = false;
    if (s.type === 'singularite') {
      const P = s.P, taille = Math.min(1, s.t / .4) * (P.rayon / 10 + .5) * (1 + Math.sin(s.t * 20) * .02);
      s.mesh.scale.setScalar(taille); s.mesh.userData.disque.material.uniforms.t.value = s.t; s.mesh.userData.disque.rotation.z += dt * 1.5;
      for (const e of [...ents]) {
        const t = vec(e.b.translation()), d = s.p.clone().sub(t), L = d.length(); if (L > P.rayon * 1.5) continue;
        if (L < .9 * taille + .4 && e.b.mass() < 400) { desintegrer(e); continue; }
        e.b.applyImpulse({ x: d.x / L * P.force * e.b.mass() * dt * 1.5, y: d.y / L * P.force * e.b.mass() * dt * 1.5 + 9.8 * e.b.mass() * dt * .7, z: d.z / L * P.force * e.b.mass() * dt * 1.5 }, true);
      }
      for (const a of acteurs) { if (a === s.source || !a.vivant()) continue; const L = a.centre().distanceTo(s.p); if (L < P.rayon * 1.5) appliquer(a, { attire: P.force * .8, deg: L < 2 ? 30 : 4 }, { k: dt, point: s.p, source: s.source, el: s.el }); }
      for (let j = 0; j < 4; j++) { const a = Math.random() * 6.28, r = P.rayon * (.8 + Math.random() * .6), p = s.p.clone().add(new THREE.Vector3(Math.cos(a) * r, (Math.random() - .5) * 2, Math.sin(a) * r)); V.particule({ p, v: s.p.clone().sub(p).multiplyScalar(1.6).add(new THREE.Vector3(-Math.sin(a), 0, Math.cos(a)).multiplyScalar(4)), vie: .6, t0: .15, t1: .02, c0: C(0xc090ff).multiplyScalar(2.5), cell: 0 }); }
      if (s.t >= P.duree) { fini = true; scene.remove(s.mesh); V.eteindre(s.lum); if (P.fin) explosion(s.p, P.fin, 70, 60, { source: s.source, el: s.el, col: 0xb070ff }); else V.gerbe(s.p, 0x9a60ff, 50, 6); }
    } else if (s.type === 'vague') {
      const P = s.P, avance = P.vitesse * s.t, c = s.p.clone().addScaledVector(s.dir, avance + 1.5), cote = new THREE.Vector3(-s.dir.z, 0, s.dir.x);
      for (let j = 0; j < 20; j++) { const p = c.clone().addScaledVector(cote, (Math.random() - .5) * P.largeur).setY(Math.random() * 2.2); V.particule({ p, v: s.dir.clone().multiplyScalar(P.vitesse).add(new THREE.Vector3(0, 2 + Math.random() * 3, 0)), vie: .6, t0: .35, t1: .9, c0: C(0xbfe2ff).multiplyScalar(1.2), a0: .55, cell: Math.random() < .5 ? 1 : 0, grav: -8 }); }
      const ab = cote.clone().multiplyScalar(P.largeur / 2);
      for (const a of acteurs) { if (a === s.source || s.touches.has(a)) continue; const v = a.pos.clone().sub(c); if (Math.abs(v.dot(s.dir)) < 1.5 && Math.abs(v.dot(cote)) < P.largeur / 2) { s.touches.add(a); appliquer(a, P.eff, { source: s.source, el: s.el, dir: s.dir.clone().add(new THREE.Vector3(0, .3, 0)) }); } }
      for (const e of ents) { if (s.touches.has(e)) continue; const t = vec(e.b.translation()), v = t.sub(c); if (Math.abs(v.dot(s.dir)) < 1.5 && Math.abs(v.dot(cote)) < P.largeur / 2) { s.touches.add(e); appliquer(e, P.eff, { dir: s.dir.clone(), el: s.el }); } }
      eteindreHerbe(c, P.largeur / 2); for (const st of ARENE.statiques) if (st.p.distanceTo(c) < P.largeur / 2) st.feu = 0;
      if (Math.random() < dt * 4) V.marque(c.clone().setY(0), 2.5, 'eau', 20);
      if (s.t > P.duree) fini = true;
    } else if (s.type === 'tornade') {
      const P = s.P; s.p.addScaledVector(s.dir, P.vitesse * dt);
      for (let j = 0; j < 12; j++) { const h = Math.random() * 9, r = .4 + h * .35, a = s.t * 9 + Math.random() * 6.28; V.particule({ p: s.p.clone().add(new THREE.Vector3(Math.cos(a) * r, h, Math.sin(a) * r)), v: new THREE.Vector3(-Math.sin(a) * 6, 1, Math.cos(a) * 6), vie: .5, t0: .6, t1: 1.2, c0: C(0xb8b0a0), a0: .35, cell: 1, add: false }); }
      for (const e of ents) { const t = vec(e.b.translation()), d = s.p.clone().sub(t); d.y = 0; const L = d.length(); if (L > P.rayon * 1.6) continue; const m = e.b.mass(), tang = new THREE.Vector3(-d.z, 0, d.x).normalize(); const k = Math.min(m, 600) * dt; e.b.applyImpulse({ x: (d.x / L * 9 + tang.x * 14) * k, y: (t.y < 8 ? 16 : 6) * k, z: (d.z / L * 9 + tang.z * 14) * k }, true); }
      for (const a of acteurs) { if (a === s.source || !a.vivant()) continue; const L = Math.hypot(a.pos.x - s.p.x, a.pos.z - s.p.z); if (L < P.rayon) appliquer(a, { leve: 4, attire: 3, deg: 6 }, { k: dt * 4, point: s.p.clone().setY(4), source: s.source, el: s.el }); }
      if (s.t > P.duree) fini = true;
    } else if (s.type === 'anime') {
      const e = s.e; if (e.mort || s.t > s.duree) { fini = true; } else {
        s.sautT -= dt; const t = vec(e.b.translation());
        if (Math.random() < dt * 20) V.particule({ p: t.clone().add(V.R3(.5)), v: new THREE.Vector3(0, 1, 0), vie: .5, t0: .15, t1: 0, c0: C(0xffd060).multiplyScalar(2.5), cell: 0 });
        if (s.sautT <= 0) {
          s.sautT = 1.1; const c = plusProche(t, 40, s.source);
          if (c) { const d = c.centre().sub(t); d.y = 0; const L = d.length(); d.normalize(); const m = e.b.mass(); e.b.applyImpulse({ x: d.x * Math.min(L, 9) * m * .9, y: m * 5.5, z: d.z * Math.min(L, 9) * m * .9 }, true); e.b.applyTorqueImpulse({ x: (Math.random() - .5) * m * 2, y: m, z: (Math.random() - .5) * m * 2 }, true); }
        }
        for (const a of acteurs) { if (a === s.source || a.equipe === s.source.equipe || !a.vivant()) continue; const v = e.b.linvel(); const sp = Math.hypot(v.x, v.y, v.z); if (sp > 4 && a.centre().distanceTo(t) < 1.4) appliquer(a, { deg: sp * 3, pousse: sp * 1.5 }, { point: t, source: s.source, el: s.el, k: .2 }); }
      }
    } else if (s.type === 'etoile') {
      const l = s.source; s.a += dt * 3.5; const p = l.pos.clone().add(new THREE.Vector3(Math.cos(s.a) * 1.8, 1.6 + Math.sin(s.a * 2) * .3, Math.sin(s.a) * 1.8));
      if (!s.mesh) { s.mesh = new THREE.Mesh(geoBoule, new THREE.MeshBasicMaterial({ color: C(0xfff0b0).multiplyScalar(4), toneMapped: false })); s.mesh.scale.setScalar(.22); scene.add(s.mesh); s.lum = V.lumiere(p, 0xffd060, 30, 10); }
      s.mesh.position.copy(p); s.lum.p.copy(p); V.flamme(p, .4, 0xffe080);
      for (const a of acteurs) if (a !== l && a.vivant() && a.equipe !== l.equipe && a.centre().distanceTo(l.pos.clone().setY(l.pos.y + 1)) < 3.5) appliquer(a, { deg: 22, brule: .5 }, { k: dt, source: l, el: s.el, point: p });
      for (const e of ents) if (e.M.inflam && vec(e.b.translation()).distanceTo(p) < 1.5) e.feu = Math.max(e.feu, 2);
      if (s.t > s.duree) { fini = true; scene.remove(s.mesh); V.eteindre(s.lum); }
    }
    else if (s.type === 'allie') fini = majAllie(s, dt);
    else if (s.type === 'nuke') fini = majNuke(s, dt);
    else if (s.type === 'pluie') fini = majPluie(s, dt);
    else if (s.type === 'chute') fini = majChute(s, dt);
    else if (s.type === 'orbital') fini = majOrbital(s, dt);
    else if (s.type === 'portail') fini = majPortail(s, dt);
    else if (s.type === 'bigbang') fini = majBigBang(s, dt);
    else if (s.type === 'poche') { if (s.t > s.duree) { scene.remove(s.g); world.removeRigidBody(s.corps); fini = true; } }
    if (fini) speciaux.splice(i, 1);
  }
}

/* objets lancés (télékinésie) : dégâts au contact selon la vitesse */
function majObjetsLances(dt) {
  for (const e of ents) {
    if (!(e.lance > 0)) continue; e.lance -= dt;
    const v = e.b.linvel(), sp = Math.hypot(v.x, v.y, v.z); if (sp < 5) continue;
    const t = vec(e.b.translation());
    for (const a of acteurs) if (a !== joueur && a.vivant() && a.centre().distanceTo(t) < 1.3) { appliquer(a, { deg: sp * Math.min(6, Math.sqrt(e.b.mass()) * .4), pousse: sp * 1.2 }, { point: t, source: joueur, el: 'telekinesie', k: 1 }); e.lance = 0; }
  }
}

/* ---------- débris : disparition ---------- */
function majDebris(dt) {
  for (let i = debris.length - 1; i >= 0; i--) { const d = debris[i]; d.t -= dt; if (d.t <= 0 || d.e.mort) { if (!d.e.mort) retirer(d.e); debris.splice(i, 1); } }
}

/* chocs violents entre objets (événements de contact) : casse le verre, fait exploser les barils */
let tempsMonde = 0;
export function contactsViolents(queue) {
  tempsMonde += 1 / 60;
  queue.drainContactForceEvents(ev => {
    if (tempsMonde < 3) return;   // le décor se pose au démarrage
    const f = ev.totalForceMagnitude();
    for (const h of [ev.collider1(), ev.collider2()]) {
      const c = world.getCollider(h); const e = cibleDe(c); if (!e || !e.b || e.mort) continue;
      const seuil = e.b.mass() * 9.81 * (e.M.fragile ? 8 : e.mat === 'baril' ? 60 : 1e9);
      if (f > seuil) { e.pv -= f / 60; if (e.pv <= 0) casser(e); }
    }
  });
}

/* ---------- état des acteurs (feu, poison, gel…) ---------- */
export function majEtats(a, dt) {
  const st = a.st || (a.st = {});
  for (const k of ['marque', 'mouille', 'immobilise', 'aveugle', 'ralenti', 'etourdi', 'peur', 'confusion', 'corrode', 'saigne', 'bulle', 'apesanteur', 'enlise', 'glisse', 'elec']) if (st[k] > 0) st[k] = Math.max(0, st[k] - dt);
  if (st.feu > 0) {
    st.feu -= dt; a.degats(7 * dt, null, 'feu');
    if (Math.random() < dt * 25) V.flamme(a.centre().add(V.R3(.3)), .6);
    if (dansBassin(a.pos) && a.pos.y < ARENE.eau.y) { st.feu = 0; V.fumee(a.centre(), 1, 0xd8e0e6); }
  }
  if (st.poison > 0) { st.poison -= dt; a.degats(6 * dt, null, 'poison'); if (Math.random() < dt * 6) V.particule({ p: a.centre().add(V.R3(.3)), v: new THREE.Vector3(0, .8, 0), vie: .8, t0: .2, t1: .4, c0: C(0x8be03a), a0: .6, cell: 0 }); }
  if (st.saigne > 0) { a.degats(4 * dt, null, 'sang'); if (Math.random() < dt * 8) V.gouttes(a.centre(), 1, new THREE.Vector3(0, -1, 0), 0x900010); }
  if (st.gel > 0 && !(st.geleT > 0)) st.gel = Math.max(0, st.gel - dt * .25);
  if (st.geleT > 0) { st.geleT -= dt; if (st.geleT <= 0) { st.gel = 0; V.flocons(a.centre(), 20, .5); SON.sGlace(a.pos, .4); } }
  if (st.petrifie > 0) st.petrifie -= dt;
  if (st.possession > 0) { st.possession -= dt; if (st.possession <= 0) a.equipe = 'ennemi'; }
  if (st.elec > 0 && Math.random() < dt * 15) V.etincelles(a.centre().add(V.R3(.4)), 1, 0x9fd8ff, 2);
  if (a.pos && dansBassin(a.pos) && a.pos.y < ARENE.eau.y - .2) st.mouille = 8;
  if (st.mouille > 0 && Math.random() < dt * 4) V.gouttes(a.centre().add(V.R3(.2)), 1, new THREE.Vector3(0, -1, 0));
  // teinte du corps
  const p = a.perso; if (!p) return;
  if (st.flash > 0) { st.flash -= dt; p.teindre(C(0xffffff), .9); return; }
  if (st.petrifie > 0) p.teindre(C(0x8a8a80), 1);
  else if (st.geleT > 0) p.teindre(C(0x9fe0ff), .9);
  else if (st.feu > 0) p.teindre(C(0xff6a20), .35);
  else if (st.poison > 0) p.teindre(C(0x8be03a), .4);
  else if (st.elec > 0) p.teindre(C(0x9fd8ff), .5);
  else if (st.marque > 0) p.teindre(C(0xffd040), .25);
  else p.teindre(null, 0);
}

/* ---------- boucle ---------- */
export function majSorts(dt, enCanal, relache) {
  if (canal) {
    canal.t += dt;
    const P = canal.sort.p, cout = canal.sort.cout * dt;
    if (canal.lanceur.mana < cout || relache || !canal.lanceur.vivant()) arreterCanal();
    else {
      canal.lanceur.mana -= canal.sort.forme === 'saisie' ? 0 : cout;
      if (canal.sort.forme === 'rayon') rayonCanal(dt);
      else if (canal.sort.forme === 'cone') cone(canal.sort, canal.el, canal.lanceur, dt, canal.puissance);
      else if (canal.sort.forme === 'saisie') majSaisie(dt);
      if (canal && canal.sort.forme !== 'saisie' && Math.random() < dt * 4) gagnerMaitrise(canal.el, .2);
    }
  }
  if (!canal && rayonMesh) rayonMesh.visible = false;
  if (MONDE.ralentiT > 0) { MONDE.ralentiT -= dt; MONDE.echelle = MONDE.echelleR; if (MONDE.ralentiT <= 0) MONDE.echelle = 1; }
  majProjectiles(dt); majZones(dt); majMurs(dt); majPiliers(); majSpeciaux(dt); majFeu(dt); majDebris(dt); majObjetsLances(dt);
}
export { zones, murs };

/* ======================================================================
   HAUTS NIVEAUX : alliés mécaniques, nukes, pluies, laser orbital, portails,
   dimension de poche, nanoforge, fusion des mondes, Big Bang, Genèse
   ====================================================================== */
const MATM = {
  metal: new THREE.MeshStandardMaterial({ color: 0x8a929c, metalness: .85, roughness: .35 }),
  sombre: new THREE.MeshStandardMaterial({ color: 0x2a2d33, metalness: .6, roughness: .45 }),
  oeil: (c) => new THREE.MeshBasicMaterial({ color: C(c).multiplyScalar(3), toneMapped: false }),
};
function modeleAllie(type, col) {
  const g = new THREE.Group(), M = (geo, m, x = 0, y = 0, z = 0) => { const o = new THREE.Mesh(geo, m); o.position.set(x, y, z); o.castShadow = true; g.add(o); return o; };
  if (type === 'tourelle') {
    M(new THREE.CylinderGeometry(.45, .6, .5, 12), MATM.sombre, 0, .25); M(new THREE.CylinderGeometry(.12, .12, .7, 8), MATM.metal, 0, .8);
    const t = new THREE.Group(); t.position.y = 1.2; g.add(t); g.userData.tete = t;
    const h = new THREE.Mesh(new THREE.SphereGeometry(.32, 16, 12), MATM.metal); h.castShadow = true; t.add(h);
    const c = new THREE.Mesh(new THREE.BoxGeometry(.1, .1, .7), MATM.sombre); c.position.z = .4; t.add(c);
    const o = new THREE.Mesh(new THREE.SphereGeometry(.07, 8, 6), MATM.oeil(col)); o.position.set(0, .1, .27); t.add(o);
    g.userData.bouche = new THREE.Vector3(0, 0, .8); g.userData.hauteur = 1.2;
  } else if (type === 'drone') {
    M(new THREE.BoxGeometry(.5, .16, .5), MATM.sombre); const rot = [];
    for (const [x, z] of [[.35, .35], [-.35, .35], [.35, -.35], [-.35, -.35]]) { const r = M(new THREE.TorusGeometry(.16, .02, 4, 16), MATM.metal, x, .05, z); r.rotation.x = Math.PI / 2; const p = M(new THREE.BoxGeometry(.3, .01, .04), MATM.metal, x, .06, z); rot.push(p); }
    const o = M(new THREE.SphereGeometry(.08, 8, 6), MATM.oeil(col), 0, -.05, .25); g.scale.setScalar(.7); g.userData.rotors = rot; g.userData.tete = g; g.userData.bouche = new THREE.Vector3(0, -.05, .3); g.userData.hauteur = 0;
  } else if (type === 'titan' || type === 'colosse') {
    const s = type === 'colosse' ? 2.6 : 1;
    for (const x of [-.45, .45]) { M(new THREE.BoxGeometry(.4, 1.6, .5), MATM.sombre, x, .8); M(new THREE.BoxGeometry(.5, .2, .8), MATM.metal, x, .1, .1); }
    M(new THREE.BoxGeometry(1.5, 1.3, 1), MATM.metal, 0, 2.3); M(new THREE.BoxGeometry(.6, .45, .55), MATM.sombre, 0, 3.15);
    M(new THREE.BoxGeometry(.4, .08, .05), MATM.oeil(col), 0, 3.2, .29);
    for (const x of [-1, 1]) { M(new THREE.BoxGeometry(.35, 1.3, .35), MATM.sombre, x * .95, 2.1); M(new THREE.CylinderGeometry(.12, .12, .8, 8), MATM.metal, x * .95, 1.4, .3).rotation.x = Math.PI / 2; }
    g.scale.setScalar(s * 1.6); g.userData.tete = g; g.userData.bouche = new THREE.Vector3(.95, 1.4, .8); g.userData.hauteur = 0; g.userData.geant = s;
  } else if (type === 'usine') {
    M(new THREE.BoxGeometry(4, 3, 4), MATM.sombre, 0, 1.5); M(new THREE.CylinderGeometry(.4, .5, 3, 10), MATM.metal, 1.2, 4, 1.2);
    M(new THREE.BoxGeometry(1.6, 1.8, .1), MATM.oeil(col), 0, .9, 2.01); g.userData.tete = g; g.userData.bouche = new THREE.Vector3(0, 1, 2.2); g.userData.hauteur = 0;
  }
  return g;
}
function poserAllie(P, el, p, source) {
  const col = couleur(el), m = modeleAllie(P.modele, col); m.position.copy(p); scene.add(m);
  const a = { type: 'allie', modele: P.modele, mesh: m, p: p.clone(), t: 0, duree: P.duree, cadence: P.cadence, deg: P.deg, tir: .5, el, source, col, a: Math.random() * 6.28 };
  V.gerbe(p.clone().setY(p.y + 1), col, 40, 4); SON.sMagie(p, .8, .4); if (P.modele === 'titan' || P.modele === 'colosse') { SON.sTerre(p, 1); V.onde(p.clone().setY(.1), col, 8, .6); }
  speciaux.push(a); return a;
}
function majAllie(s, dt) {
  const m = s.mesh, u = m.userData;
  if (s.modele === 'drone') {
    s.a += dt * .8; const l = s.source, i = speciaux.filter(x => x.modele === 'drone').indexOf(s);
    const but = l.pos.clone().add(new THREE.Vector3(Math.cos(s.a + i * 2.1) * 3.2, 3.6 + Math.sin(s.t * 2 + i) * .3, Math.sin(s.a + i * 2.1) * 3.2));
    s.p.lerp(but, Math.min(1, dt * 3)); m.position.copy(s.p); u.rotors.forEach(r => r.rotation.y += dt * 40);
  }
  if (s.modele === 'titan') {
    const c = plusProche(s.p, 60, s.source);
    if (c) { const d = c.pos.clone().sub(s.p).setY(0); const L = d.length(); if (L > 6) { s.p.addScaledVector(d.normalize(), dt * 3); s.pas = (s.pas || 0) + dt; if (s.pas > .7) { s.pas = 0; SON.sTerre(s.p, .5); V.onde(s.p.clone().setY(.05), 0xa09080, 3, .4); if (joueur) joueur.secouer(.08); } } }
    m.position.copy(s.p); m.position.y = Math.abs(Math.sin(s.t * 4.5)) * .15;
  }
  s.tir -= dt;
  const cible = plusProche(m.localToWorld(new THREE.Vector3(0, u.hauteur || 0, 0)), s.modele === 'colosse' ? 90 : 45, s.source);
  if (cible) { const look = cible.centre(); if (u.tete === m) { if (s.modele !== 'drone') m.rotation.y = Math.atan2(look.x - s.p.x, look.z - s.p.z); else m.lookAt(look); } else { const lp = u.tete.parent.worldToLocal(look.clone()); u.tete.rotation.y = Math.atan2(lp.x, lp.z); } }
  if (s.tir <= 0 && cible) {
    s.tir = s.cadence;
    if (s.modele === 'usine') { const d = poserAllie({ modele: 'drone', duree: 20, cadence: .5, deg: 6 }, s.el, s.p.clone().add(new THREE.Vector3(0, 3, 2.5)), s.source); d.source = s.source; }
    else {
      const o = m.localToWorld(u.bouche.clone()), c = cible.centre(), gros = s.modele === 'titan' || s.modele === 'colosse';
      V.rayonVisuel(o, c, gros ? s.col : 0xffd080, gros ? .12 * (u.geant || 1) : .015, gros ? .25 : .06);
      V.lumiere(o, gros ? s.col : 0xffc070, gros ? 30 : 6, gros ? 14 : 5, .08);
      gros ? SON.sElec(o, .6) : SON.sTir(o, .5);
      appliquer(cible, { deg: s.deg, pousse: gros ? 14 : 3 }, { source: s.source, point: o, el: s.el });
      if (gros) explosion(c, s.modele === 'colosse' ? 5 : 2.5, s.deg * .4, 14, { source: s.source, el: s.el, col: s.col });
    }
  }
  if (s.t > s.duree) { V.gerbe(s.p.clone().setY(s.p.y + 1), s.col, 40, 5); scene.remove(m); return true; }
  return false;
}

/* ---------- nukes ---------- */
function lancerNuke(P, el, pt, source) {
  const n = { type: 'nuke', t: 0, P, el, p: pt.clone().setY(0), source, phase: 0, col: couleur(el) };
  if (P.pose) { const b = new THREE.Mesh(new THREE.CylinderGeometry(.35, .35, .9, 16), new THREE.MeshStandardMaterial({ color: 0x3a4a2a, metalness: .6, roughness: .4, emissive: 0x40ff40, emissiveIntensity: .2 })); b.position.copy(n.p).setY(.45); b.castShadow = true; scene.add(b); n.engin = b; }
  if (P.ciel) { const m = new THREE.Mesh(new THREE.ConeGeometry(.6, 4, 12), new THREE.MeshStandardMaterial({ color: 0xd8d8d0, metalness: .5, roughness: .4 })); m.rotation.x = Math.PI; scene.add(m); n.missile = m; }
  marqueurVisee(n.p, P.rayon * .5, 0xff3030, P.delai);
  ui?.annonce(`☢ ${P.annihile ? 'Annihilation' : 'Impact'} dans ${P.delai} s`, Math.min(3, P.delai));
  speciaux.push(n);
}
function majNuke(n, dt) {
  const P = n.P, k = P.echelle || 1;
  if (n.phase === 0) {
    n.bip = (n.bip || 0) - dt; if (n.bip <= 0) { n.bip = Math.max(.15, (P.delai - n.t) * .25); SON.sCharge(n.p, .12); }
    if (n.missile) { const r = n.t / P.delai, h = 120 * (1 - r) ** 1.5; n.missile.position.set(n.p.x, h + 1, n.p.z); V.flamme(n.missile.position.clone().setY(h + 3), 1.5); V.fumee(n.missile.position.clone().setY(h + 4), 1.2, 0x9a9290); }
    if (n.engin) n.engin.material.emissiveIntensity = .2 + (Math.sin(n.t * (6 + n.t * 4)) * .5 + .5) * 1.5;
    if (n.t >= P.delai) {
      n.phase = 1; n.t0 = n.t; if (n.engin) scene.remove(n.engin); if (n.missile) scene.remove(n.missile);
      const R = P.rayon;
      ui?.flash(1); V.lumiere(n.p.clone().setY(R * .3), 0xfff0d0, 400 * k, R * 4, 2.5);
      SON.sExplosion(n.p, 3); setTimeout(() => SON.sExplosion(n.p, 2.5), 250); setTimeout(() => SON.sTerre(n.p, 1.5), 500);
      // boule de feu (ou sphère blanche d'annihilation)
      const boule = new THREE.Mesh(new THREE.SphereGeometry(1, 40, 24), new THREE.MeshBasicMaterial({ color: P.annihile ? C(0xffffff).multiplyScalar(4) : C(0xffb060).multiplyScalar(4), transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, toneMapped: false }));
      boule.position.copy(n.p); V.ephemere(boule, P.annihile ? 2.5 : 3.5, (o, kk) => { o.scale.setScalar(R * (P.annihile ? 1 : .35) * Math.min(1, kk * 4)); o.material.opacity = (1 - kk) * 1.2; if (!P.annihile) o.material.color.copy(C(0xffd090).lerp(C(0xff3a10), kk).multiplyScalar(4 * (1 - kk) + .5)); });
      V.onde(n.p.clone().setY(.2), 0xffe0c0, R * 2.4, 1.6); V.onde(n.p.clone().setY(R * .2), 0xffffff, R * 1.5, .8, false);
      // dégâts : tout dans le rayon, le lanceur moins touché
      const epargne = source => source === n.source ? .2 : 1;
      if (P.annihile) {
        for (const e of [...ents]) if (vec(e.b.translation()).distanceTo(n.p) < R) desintegrer(e);
        for (const a of [...acteurs]) if (a !== n.source && a.vivant() && a.pos.distanceTo(n.p) < R) appliquer(a, { efface: 1 }, { source: n.source });
      } else {
        explosion(n.p.clone().setY(1), R * .5, P.deg, 60 * k, { brule: 1, source: n.source, el: n.el, col: 0xff8a30, epargne: n.source });
        for (const e of [...ents]) { const d = vec(e.b.translation()).distanceTo(n.p); if (d < R) appliquerObjet(e, { deg: P.deg * (1 - d / R), brule: 1, pousse: 30 * (1 - d / R), leve: 12 * (1 - d / R) }, { point: n.p, k: 1 }); }
        for (const a of acteurs) { if (!a.vivant()) continue; const d = a.pos.distanceTo(n.p); if (d < R && d > R * .5) appliquer(a, { deg: P.deg * .4 * (1 - d / R) * epargne(a), pousse: 40 * (1 - d / R), leve: 20 * (1 - d / R), brule: .6 }, { point: n.p, source: n.source, el: n.el }); }
        for (const s of ARENE.statiques) if (s.p.distanceTo(n.p) < R) s.feu = Math.max(s.feu, 6);
        enflammerHerbe(n.p, Math.min(R, 40));
        V.marque(n.p.clone().setY(.01), R * .45, 'brule', 120);
        if (P.radiation) zones.push(creerZone({ rayon: R * .45, duree: P.radiation, eff: { poison: 1.2 }, visuel: 'radiation' }, 'radiation', n.p.clone().setY(.02), n.source));
      }
      if (joueur) joueur.secouer(Math.max(.4, 2.2 - joueur.pos.distanceTo(n.p) / (R * 2)));
    }
  } else {
    const t = n.t - n.t0, R = P.rayon;
    if (!P.annihile && t < 6) {
      // champignon : colonne puis chapeau
      const H = Math.min(R * 1.3, 18 + R * .8), hT = Math.min(1, t / 3);
      for (let i = 0; i < 6 * k; i++) {
        const y = Math.random() * H * hT, r = R * .06 * (1 + y / H);
        V.particule({ p: n.p.clone().add(new THREE.Vector3((Math.random() - .5) * r, y, (Math.random() - .5) * r)), v: new THREE.Vector3(0, 4 + R * .1, 0), vie: 3 + Math.random() * 2, t0: R * .12, t1: R * .2, c0: C(t < 1.5 ? 0x8a4a2a : 0x4a3a34), c1: C(0x6a605a), a0: .7, a1: 0, cell: 1, add: false, frein: .5, vrot: .3 });
        const a = Math.random() * 6.28, rr = R * (.15 + Math.random() * .35) * hT;
        V.particule({ p: n.p.clone().add(new THREE.Vector3(Math.cos(a) * rr * .4, H * hT, Math.sin(a) * rr * .4)), v: new THREE.Vector3(Math.cos(a) * rr * .3, 1.5, Math.sin(a) * rr * .3), vie: 5 + Math.random() * 3, t0: R * .2, t1: R * .45, c0: C(t < 2 ? 0xa05a2a : 0x5a4a42), c1: C(0x7a706a), a0: .75, a1: 0, cell: 1, add: false, frein: .4, vrot: .2 });
        if (t < 2.5) V.particule({ p: n.p.clone().add(new THREE.Vector3((Math.random() - .5) * R * .1, Math.random() * H * hT * .9, (Math.random() - .5) * R * .1)), v: new THREE.Vector3(0, 6, 0), vie: .8, t0: R * .1, t1: R * .05, c0: C(0xffa040).multiplyScalar(3), c1: C(0xff3a10), cell: 0 });
      }
      // poussière qui file au ras du sol
      if (t < 2) for (let i = 0; i < 8; i++) { const a = Math.random() * 6.28; const r0 = R * t * .7; V.particule({ p: n.p.clone().add(new THREE.Vector3(Math.cos(a) * r0, .4, Math.sin(a) * r0)), v: new THREE.Vector3(Math.cos(a) * R * .4, .5, Math.sin(a) * R * .4), vie: 1.5, t0: 1.5, t1: 3, c0: C(0x8a7a68), a0: .5, cell: 1, add: false, frein: 1 }); }
    }
    if (t > 8) return true;
  }
  return false;
}

/* ---------- pluies (météores, barres divines, apocalypse) ---------- */
function majPluie(s, dt) {
  const P = s.P; s.prochain = (s.prochain ?? 0) - dt;
  if (s.prochain <= 0 && s.n < P.nb) {
    s.prochain = P.duree / P.nb; s.n++;
    let pt;
    const cibles = P.cibles ? acteurs.filter(a => a.vivant() && a !== s.source && a.equipe !== s.source.equipe) : [];
    if (cibles.length) pt = cibles[Math.floor(Math.random() * cibles.length)].pos.clone();
    else { const a = Math.random() * 6.28, r = Math.sqrt(Math.random()) * P.rayon; pt = s.p.clone().add(new THREE.Vector3(Math.cos(a) * r, 0, Math.sin(a) * r)); }
    pt.y = 0;
    if (P.ciel === 'meteore') tomber(pt, s.source, s.el, P.eff);
    else frappeCiel(P.ciel, pt, 3, P.eff, s.source, s.el);
  }
  if (P.nukes && s.t > s.nukeT) { s.nukeT = s.t + P.duree / (P.nukes + 1); const a = Math.random() * 6.28, r = Math.random() * P.rayon * .8; lancerNuke({ rayon: 16, deg: 160, delai: 2.5, radiation: 12, ciel: true, echelle: .7 }, 'ogive', s.p.clone().add(new THREE.Vector3(Math.cos(a) * r, 0, Math.sin(a) * r)), s.source); }
  return s.t > P.duree + 1;
}
/* météore : un rocher en feu qui tombe en biais puis explose */
function tomber(pt, source, el, eff) {
  const dep = pt.clone().add(new THREE.Vector3((Math.random() - .5) * 30, 60, (Math.random() - .5) * 30));
  const m = new THREE.Mesh(new THREE.DodecahedronGeometry(1.1, 0), new THREE.MeshStandardMaterial({ color: 0x3a2a22, emissive: 0xff4a10, emissiveIntensity: 1.2, roughness: .9 }));
  m.position.copy(dep); scene.add(m);
  const lum = V.lumiere(dep, 0xff6a20, 30, 20);
  speciaux.push({ type: 'chute', t: 0, m, lum, dep, pt, duree: 1.4, source, el, eff });
}
function majChute(s) {
  const k = Math.min(1, s.t / s.duree); s.m.position.copy(s.dep).lerp(s.pt, k * k); s.m.rotation.x += .2; s.lum.p.copy(s.m.position);
  V.flamme(s.m.position, 1.8); V.fumee(s.m.position, 1, 0x3a3230);
  if (k >= 1) { scene.remove(s.m); V.eteindre(s.lum); explosion(s.pt.clone().setY(.6), 5, s.eff.deg || 70, s.eff.pousse || 30, { brule: 1, source: s.source, el: s.el, col: 0xff6a20 }); for (let i = 0; i < 4; i++) { const r = objet(new THREE.Mesh(new THREE.DodecahedronGeometry(.45, 0), MAT.pierre), { t: 'boule', r: .4 }, 'pierre', s.pt.clone().add(V.R3(1)).setY(1.5), { pv: 300 }); scene.add(r.mesh); r.b.setLinvel({ x: (Math.random() - .5) * 12, y: 6 + Math.random() * 6, z: (Math.random() - .5) * 12 }, true); debris.push({ e: r, t: 20 }); } return true; }
  return false;
}

/* ---------- laser orbital : rayon venu du ciel que l'on dirige ---------- */
function majOrbital(s, dt) {
  const l = s.source, but = (l.cibleHit ? l.cibleHit.p : l.cible).clone().setY(0);
  if (!s.p) s.p = but.clone();
  const d = but.clone().sub(s.p); const L = d.length(); if (L > .1) s.p.addScaledVector(d.normalize(), Math.min(L, dt * 16));
  if (!s.mesh) {
    s.mesh = new THREE.Mesh(new THREE.CylinderGeometry(s.P.rayon * .5, s.P.rayon * .5, 200, 16, 1, true), new THREE.MeshBasicMaterial({ color: C(couleur(s.el)).multiplyScalar(3), transparent: true, opacity: .8, blending: THREE.AdditiveBlending, depthWrite: false, toneMapped: false }));
    scene.add(s.mesh); s.lum = V.lumiere(s.p, couleur(s.el), 80, 20); SON.sElec(s.p, 1);
  }
  s.mesh.position.copy(s.p).setY(100); s.mesh.scale.x = s.mesh.scale.z = .8 + Math.sin(s.t * 40) * .2; s.lum.p.copy(s.p).setY(2);
  for (let i = 0; i < 4; i++) V.particule({ p: s.p.clone().add(V.R3(s.P.rayon * .5)).setY(.2), v: V.R3(4).setY(3 + Math.random() * 4), vie: .5, t0: .3, t1: 0, c0: C(couleur(s.el)).multiplyScalar(3), cell: 0 });
  if (Math.random() < dt * 8) V.marque(s.p.clone().setY(.01), 1.5, 'brule', 40);
  zoneInstant(s.p.clone().setY(.9), s.P.rayon, s.P.eff, { point: s.p, source: l, el: s.el, k: dt });
  enflammerHerbe(s.p, 2);
  if (joueur) joueur.secouer(dt * 2);
  if (s.t > s.P.duree) { scene.remove(s.mesh); V.eteindre(s.lum); return true; }
  return false;
}

/* ---------- portails ---------- */
function creerPortail(p, col) {
  const g = new THREE.Group();
  g.add(new THREE.Mesh(new THREE.TorusGeometry(1.2, .08, 8, 48), new THREE.MeshBasicMaterial({ color: C(col).multiplyScalar(3), toneMapped: false })));
  const d = new THREE.Mesh(new THREE.CircleGeometry(1.15, 48), new THREE.ShaderMaterial({ transparent: true, side: THREE.DoubleSide, depthWrite: false, uniforms: { t: { value: 0 }, c: { value: C(col) } },
    vertexShader: 'varying vec2 u; void main(){ u = position.xy; gl_Position = projectionMatrix*modelViewMatrix*vec4(position,1.); }',
    fragmentShader: 'uniform float t; uniform vec3 c; varying vec2 u; void main(){ float r = length(u), a = atan(u.y,u.x); float s = .5+.5*sin(a*5.+r*8.-t*6.); gl_FragColor = vec4(mix(c*.4, c*2.5+vec3(.4), s*(1.-r)), .85); }' }));
  g.add(d); g.userData.disque = d; g.position.copy(p).setY(1.3); scene.add(g); return g;
}
function majPortail(s, dt) {
  for (const m of [s.a, s.b]) { m.userData.disque.material.uniforms.t.value = s.t; m.rotation.y += dt * .3; }
  s.cd = (s.cd || 0) - dt;
  if (s.cd <= 0) for (const [de, vers] of [[s.a, s.b], [s.b, s.a]]) {
    for (const ac of acteurs) if (ac.vivant() && ac.pos.distanceTo(de.position.clone().setY(ac.pos.y)) < 1.1 && Math.abs(ac.pos.y + 1 - de.position.y) < 1.5) { ac.teleporter?.(vers.position.clone().setY(0).add(new THREE.Vector3(1.6, 0, 0))); s.cd = 1; V.gerbe(vers.position, couleur(s.el), 30, 4); SON.sMagie(vers.position, 1.6, .4); }
    for (const e of ents) { const t = vec(e.b.translation()); if (t.distanceTo(de.position) < 1.2) { const v = vers.position.clone().add(new THREE.Vector3(1.8, 0, 0)); e.b.setTranslation(v, true); s.cd = .3; } }
  }
  if (s.t > s.duree) { scene.remove(s.a); scene.remove(s.b); return true; }
  return false;
}

/* ---------- dimension de poche ---------- */
function creerPoche(l, P) {
  const p = l.pos.clone().add(new THREE.Vector3(0, 45, 0)), g = new THREE.Group();
  const sol = new THREE.Mesh(new THREE.CylinderGeometry(8, 7, 1, 32), new THREE.MeshStandardMaterial({ color: 0x2a2040, roughness: .5, metalness: .3, emissive: 0x3a1a7a, emissiveIntensity: .4 })); sol.receiveShadow = true; g.add(sol);
  const bord = new THREE.Mesh(new THREE.TorusGeometry(8, .1, 8, 64), new THREE.MeshBasicMaterial({ color: C(0x9a70ff).multiplyScalar(3), toneMapped: false })); bord.rotation.x = Math.PI / 2; bord.position.y = .5; g.add(bord);
  for (let i = 0; i < 6; i++) { const a = i / 6 * 6.28, c = new THREE.Mesh(new THREE.CylinderGeometry(.3, .35, 4, 10), MAT.pierre); c.position.set(Math.cos(a) * 6.5, 2.5, Math.sin(a) * 6.5); c.castShadow = true; g.add(c); }
  g.position.copy(p); scene.add(g);
  const corps = world.createRigidBody(R.RigidBodyDesc.fixed().setTranslation(p.x, p.y, p.z));
  world.createCollider(R.ColliderDesc.cylinder(.5, 7.6).setCollisionGroups(groupes(G.DECOR, TOUT)), corps);
  poussiereMagique(l.pos.clone().setY(l.pos.y + 1), 0x9a70ff); l.teleporter(p.clone().setY(p.y + .6)); poussiereMagique(p.clone().setY(p.y + 1.5), 0x9a70ff);
  SON.sMagie(p, .6, .6); ui?.annonce('Dimension de poche : saute dans le vide pour redescendre en planant.', 4);
  l.bonus.planer = Math.max(l.bonus.planer || 0, P.duree + 20);
  speciaux.push({ type: 'poche', t: 0, duree: P.duree, g, corps });
}

/* ---------- Big Bang, Genèse, Nanoforge, Fusion des mondes ---------- */
function majBigBang(s, dt) {
  const R = s.R;
  if (!s.m) {
    s.m = new THREE.Mesh(new THREE.SphereGeometry(1, 48, 32), new THREE.MeshBasicMaterial({ color: C(0xffffff).multiplyScalar(5), transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, toneMapped: false }));
    s.m.position.copy(s.p); scene.add(s.m); SON.sMagie(s.p, .2, .9); ui?.annonce('Big Bang', 3);
  }
  const k = Math.min(1, s.t / 2.2);
  s.m.scale.setScalar(.2 + R * k * k); s.m.material.opacity = s.t < 2.6 ? 1 : Math.max(0, 1 - (s.t - 2.6) / 1.2);
  if (s.t < 2.6) {
    const r = .2 + R * k * k;
    for (const e of [...ents]) if (vec(e.b.translation()).distanceTo(s.p) < r) desintegrer(e);
    for (const a of [...acteurs]) if (a !== s.source && a.vivant() && a.pos.distanceTo(s.p) < r) appliquer(a, { efface: 1 }, { source: s.source });
    for (const st of ARENE.statiques) if (st.p.distanceTo(s.p) < r && !st.efface) { st.efface = true; st.obj.visible = false; st.feu = 0; }
    if (joueur) joueur.secouer(dt * 3);
  }
  if (s.t > 2.6 && !s.flash) { s.flash = true; ui?.flash(1); impactFrame(s.p, 3); SON.sExplosion(s.p, 3); }
  if (s.t > 3.4 && !s.genese) { s.genese = true; genese(s.p, Math.min(R * .5, 25), s.source, true); }
  if (s.t > 4) { scene.remove(s.m); return true; }
  return false;
}
function genese(p, Ray, source, apres = false) {
  // colline herbeuse
  const h = Math.min(4, Ray * .25), r = Ray * .6;
  const geo = new THREE.SphereGeometry(r, 40, 16, 0, Math.PI * 2, 0, Math.PI / 2); geo.scale(1, h / r, 1);
  const colline = new THREE.Mesh(geo, new THREE.MeshStandardMaterial({ color: 0x4a7a2a, roughness: .95 })); colline.position.copy(p).setY(-.05); colline.receiveShadow = colline.castShadow = true; scene.add(colline);
  const corps = world.createRigidBody(R.RigidBodyDesc.fixed().setTranslation(p.x, -r * (1 - h / r) * 0 - (r * r - h * h) / (2 * h) + h, p.z));
  // une grande boule à moitié enterrée fait un relief doux et praticable
  const Rb = (r * r + h * h) / (2 * h); corps.setTranslation({ x: p.x, y: h - Rb, z: p.z }, false);
  world.createCollider(R.ColliderDesc.ball(Rb).setCollisionGroups(groupes(G.DECOR, TOUT)), corps);
  const rr = Math.random;
  for (let i = 0; i < 6; i++) { const a = rr() * 6.28, d = r * (.3 + rr() * .55); const x = p.x + Math.cos(a) * d, z = p.z + Math.sin(a) * d; arbreSur(x, z, h * (1 - (d / r) ** 2)); }
  for (let i = 0; i < 6; i++) { const a = rr() * 6.28, d = r + 2 + rr() * 4; if (i % 2) caisse(p.x + Math.cos(a) * d, 3 + i, p.z + Math.sin(a) * d); else baril(p.x + Math.cos(a) * d, 3 + i, p.z + Math.sin(a) * d, i % 3 === 0); }
  for (let i = 0; i < 160; i++) { const a = rr() * 6.28, d = rr() * r; V.particule({ p: p.clone().add(new THREE.Vector3(Math.cos(a) * d, rr() * h + .3, Math.sin(a) * d)), v: new THREE.Vector3(0, 1 + rr() * 2, 0), vie: 2 + rr(), t0: .15, t1: 0, c0: C([0x9aff9a, 0xffe080, 0xff9ad8][i % 3]).multiplyScalar(2), cell: 0 }); }
  for (const a of acteurs) if (a.equipe === 'joueur') a.soigner(100);
  if (!apres) { ui?.annonce('Genèse', 2.5); SON.sMagie(p, 1.2, .7); }
  V.onde(p.clone().setY(.2), 0x9aff9a, Ray * 1.5, 1);
}
function arbreSur(x, z, y) {
  const g = new THREE.Group(), hh = 3 + Math.random() * 2;
  const t = new THREE.Mesh(new THREE.CylinderGeometry(.14, .24, hh, 8), new THREE.MeshStandardMaterial({ color: 0x4a3524, roughness: .95 })); t.position.y = hh / 2; t.castShadow = true; g.add(t);
  const fm = new THREE.MeshStandardMaterial({ color: 0x4a7a2a, roughness: .9 });
  for (let i = 0; i < 4; i++) { const f = new THREE.Mesh(new THREE.IcosahedronGeometry(.9 + Math.random() * .6, 1), fm); f.position.set((Math.random() - .5) * 1.4, hh - .2 + Math.random(), (Math.random() - .5) * 1.4); f.castShadow = true; g.add(f); }
  g.position.set(x, y - .2, z); g.scale.setScalar(.01); scene.add(g);
  V.ephemere(new THREE.Object3D(), 1.2, (o, k) => g.scale.setScalar(Math.max(.01, k)));
  ARENE.statiques.push({ p: new THREE.Vector3(x, y + hh * .8, z), r: 1.6, feu: 0, carburant: 40, inflam: 1, mat: fm, brule: 0, obj: g, nom: 'Arbre' });
}
function nanoforge(p, P) {
  const rr = Math.random;
  for (let i = 0; i < P.nb; i++) {
    const a = i / P.nb * 6.28 + rr() * .3, d = 3 + rr() * 5, x = p.x + Math.cos(a) * d, z = p.z + Math.sin(a) * d;
    setTimeout(() => {
      const q = new THREE.Vector3(x, 1, z);
      for (let j = 0; j < 20; j++) V.particule({ p: q.clone().add(V.R3(1.5)), v: q.clone().sub(q.clone().add(V.R3(1.5))).multiplyScalar(2), vie: .4, t0: .12, t1: 0, c0: C(0xffd080).multiplyScalar(2.5), cell: 2 });
      if (i % 4 === 0) caisse(x, 3, z, 1.2); else if (i % 4 === 1) baril(x, 2, z, rr() < .5); else if (i % 4 === 2) caisse(x, 2, z, .8);
      else { const f = new THREE.Vector3(Math.cos(a), 0, Math.sin(a)); creerMur({ p: { type: 'pierre', longueur: 3, hauteur: 2, duree: 30, couleur: 0xc0a070 } }, 'nanoforge', q.setY(0), f, null); }
      SON.sImpact(q, 1, .3);
    }, i * 120);
  }
}
function melangerMonde(s) {
  const A = ARENE.taille - 6, rnd = () => (Math.random() * 2 - 1) * A;
  for (const a of acteurs) if (a !== s.source && a.teleporter && a.vivant()) { const p = new THREE.Vector3(rnd(), 0, rnd()); V.gerbe(a.centre(), 0xb080ff, 20, 4); a.teleporter(p); V.gerbe(p.clone().setY(1), 0xb080ff, 20, 4); }
  for (const e of ents) if (!e.debris && Math.random() < .6) { e.b.setTranslation({ x: rnd(), y: 4 + Math.random() * 10, z: rnd() }, true); e.b.setAngvel({ x: Math.random() * 6, y: Math.random() * 6, z: Math.random() * 6 }, true); }
  for (let i = 0; i < 6; i++) frappeCiel('foudre', new THREE.Vector3(rnd(), 0, rnd()), 2, {}, s.source, 'foudre');
}

/* bassin gelé : une plaque de glace solide sur l'eau */
function gelerBassin(duree) {
  const E = ARENE.eau; if (E.gele) return; E.gele = true;
  const w = E.x1 - E.x0, d = E.z1 - E.z0, cx = (E.x0 + E.x1) / 2, cz = (E.z0 + E.z1) / 2;
  const m = new THREE.Mesh(new THREE.BoxGeometry(w, .3, d), new THREE.MeshPhysicalMaterial({ color: 0xd8f4ff, roughness: .05, transparent: true, opacity: .8, clearcoat: 1 }));
  m.position.set(cx, E.y - .1, cz); m.receiveShadow = true; scene.add(m);
  const corps = world.createRigidBody(R.RigidBodyDesc.fixed().setTranslation(cx, E.y - .1, cz));
  world.createCollider(R.ColliderDesc.cuboid(w / 2, .15, d / 2).setFriction(.02).setCollisionGroups(groupes(G.DECOR, TOUT)), corps);
  SON.sGlace(m.position, 1);
  setTimeout(() => { scene.remove(m); world.removeRigidBody(corps); E.gele = false; }, duree * 1000);
}

/* effet de lancement : étincelles à la main, cercle runique au sol (niveau 3+), colonne de lumière (niveau 6+) */
function effetLancement(l, el, niv, main) {
  const col = couleur(el);
  for (let i = 0; i < 14; i++) V.particule({ p: main, v: V.R3(1).normalize().multiplyScalar(2 + Math.random() * 2), vie: .3, t0: .12, t1: 0, c0: C(col).multiplyScalar(3), cell: 2, frein: 4 });
  V.lumiere(main, col, 10 + niv * 3, 6, .25);
  if (niv >= 3) V.cercle(l.pos.clone().setY(l.pos.y + .05), col, 1.2 + niv * .25, .9 + niv * .08);
  if (niv >= 6) { V.cercle(main.clone(), col, .8 + niv * .08, .6, false); V.colonne(l.pos, col, niv); }
}

/* plus un sort est de haut niveau, plus il frappe fort (et plus sa contrepartie est lourde, voir CONTREPARTIES) */
export const puissanceNiveau = (niv) => 1 + (niv - 1) * .3;
function multNiveau(o) { const n = o.el && ELEMENTS[o.el] ? ELEMENTS[o.el].niv : 1; return o.source === joueur ? puissanceNiveau(n) : 1; }
/* contreparties d'un sort selon son niveau : incantation, surcharge, prix du sang, épuisement */
export function contreparties(niv) {
  return {
    incantation: niv >= 3 ? +(.25 * (niv - 2)).toFixed(2) : 0,
    surcharge: niv >= 4 ? (niv - 3) * 9 : 0,
    sang: niv >= 6 ? (niv - 5) * 4 : 0,
    epuisement: niv >= 8 ? 2 + (niv - 8) : 0,
  };
}
