/* armes.js — poings, épée, pistolet, fusil. Chaque arme peut recevoir des éléments incrustés (enchantements) :
   l'élément ajoute ses effets à chaque coup ou balle (feu, gel, foudre…) et colore l'arme et ses traînées. */
import * as THREE from '../vendor/three.module.min.js';
import { ents, rayon, G, groupes, TOUT, vec } from './physique.js';
import { scene } from './scene.js';
import { ELEMENTS, SORTS, GRIM, coutEnchant } from './magie.js';
import { acteurs, appliquer, couleur, explosion } from './sorts.js';
import * as V from './vfx.js';
import * as SON from './son.js';

export const ARMES = {
  poings: { nom: 'Poings', type: 'melee', deg: 12, portee: 1.5, cadence: .38, pousse: 9, emplacements: 1 },
  epee: { nom: 'Épée', type: 'melee', deg: 30, portee: 2.3, cadence: .55, pousse: 14, emplacements: 2 },
  pistolet: { nom: 'Pistolet', type: 'tir', deg: 22, cadence: .22, chargeur: 12, recharge: 1.3, dispersion: .012, pousse: 7, emplacements: 1 },
  fusil: { nom: 'Fusil', type: 'tir', deg: 15, cadence: .09, chargeur: 30, recharge: 1.9, dispersion: .02, pousse: 5, emplacements: 2, auto: true },
};
export const ORDRE = ['poings', 'epee', 'pistolet', 'fusil'];

/* attributs nommés (docs/MAGIE.md, section 4) ; sinon nom générique */
const NOMS = {
  epee: { feu: 'Lame ardente', glace: 'Morsure du froid', terre: 'Frappe sismique', tempete: 'Ouragan', obsidienne: 'Tranchant', vampirisme: 'Vampire', foudre: 'Électrochoc', sacre: 'Bénie', neant: 'Brise-sort', air: 'Lame de vent', petrification: 'Méduse', rouille: 'Rouilleuse', son: 'Résonance', sang: 'Vampirique', plasma: 'Sabre de plasma' },
  pistolet: { feu: 'Incendiaire', explosion: 'Explosive', glace: 'Givrante', foudre: 'Arc électrique', plasma: 'Perforante', poison: 'Toxique', lumiere: 'Solaire', brume: 'Spectrale', metal: 'Ricochet', gravite: 'Stabilisée', neant: 'Muette', sang: 'Vampirique', tempete: 'Impact', prisme: 'Laser', acide: 'Corrosive', magnetisme: 'Aimantée', temps: 'Chrono-visée', cristal: 'Fragmentante', nature: 'Entravante' },
  poings: { metal: 'Poings d’acier', feu: 'Poings ardents', foudre: 'Électrochoc', terre: 'Frappe sismique' },
};
NOMS.fusil = NOMS.pistolet;
export function nomAttribut(arme, el) { return NOMS[arme]?.[el] || `${ELEMENTS[el].nom}`; }

/* effets d'un élément incrusté : une fraction des effets de son sort principal */
export function effetsEnchant(el) {
  const E = ELEMENTS[el]; if (!E) return {};
  const s = SORTS[E.sorts[0]], base = s?.p.impact || s?.p.eff || {};
  const o = {};
  for (const [k, v] of Object.entries(base)) {
    if (typeof v !== 'number' || ['rayon', 'duree'].includes(k)) continue;
    if (k === 'deg') o.deg = Math.round(v * .25); else if (k === 'pousse' || k === 'leve' || k === 'attire') o[k] = v * .35;
    else if (['brule', 'gele', 'mouille', 'elec', 'poison', 'vol', 'corrode', 'saigne', 'fond', 'brise'].includes(k)) o[k] = v * .45;
    else if (['immobilise', 'aveugle', 'petrifie', 'peur', 'etourdit'].includes(k)) o[k] = Math.min(1.2, v * .3);
  }
  if (el === 'explosion') o.explo = 1;
  if (el === 'vie' || el === 'sang' || el === 'vampirisme' || el === 'mort') o.vol = Math.max(o.vol || 0, .15);
  return o;
}
function enchantsDe(arme) { return (GRIM.enchant[arme] || []).filter(e => ELEMENTS[e]); }
function fusionEffets(arme) {
  const tot = {};
  for (const el of enchantsDe(arme)) for (const [k, v] of Object.entries(effetsEnchant(el))) tot[k] = (tot[k] || 0) + v;
  return tot;
}

/* ---------- modèles ---------- */
const MATA = {
  acier: new THREE.MeshStandardMaterial({ color: 0xd0d6de, metalness: 1, roughness: .22 }),
  noir: new THREE.MeshStandardMaterial({ color: 0x1a1b1f, metalness: .6, roughness: .4 }),
  cuir: new THREE.MeshStandardMaterial({ color: 0x3a2618, roughness: .8 }),
  or: new THREE.MeshStandardMaterial({ color: 0xd8a840, metalness: 1, roughness: .3 }),
};
export function modeleArme(id) {
  const g = new THREE.Group();
  const M = (geo, mat, x = 0, y = 0, z = 0) => { const m = new THREE.Mesh(geo, mat); m.position.set(x, y, z); m.castShadow = true; g.add(m); return m; };
  if (id === 'epee') {
    const lame = new THREE.Shape(); lame.moveTo(-.028, 0); lame.lineTo(.028, 0); lame.lineTo(.022, .78); lame.lineTo(0, .86); lame.lineTo(-.022, .78); lame.closePath();
    const lg = new THREE.ExtrudeGeometry(lame, { depth: .008, bevelEnabled: true, bevelThickness: .004, bevelSize: .006, bevelSegments: 1 }); lg.translate(0, 0, -.004);
    g.userData.lame = M(lg, MATA.acier.clone(), 0, .1, 0);
    M(new THREE.BoxGeometry(.2, .025, .04), MATA.or, 0, .1, 0);
    M(new THREE.CylinderGeometry(.018, .02, .14, 10), MATA.cuir, 0, .03, 0);
    M(new THREE.SphereGeometry(.026, 10, 8), MATA.or, 0, -.045, 0);
    g.userData.pointe = new THREE.Vector3(0, .9, 0);
  } else if (id === 'pistolet') {
    M(new THREE.BoxGeometry(.035, .045, .2), MATA.noir, 0, .02, .05);
    M(new THREE.BoxGeometry(.03, .11, .045), MATA.noir, 0, -.04, -.025).rotation.x = -.25;
    const c = M(new THREE.CylinderGeometry(.009, .009, .05, 8), MATA.acier, 0, .03, .17); c.rotation.x = Math.PI / 2;
    g.userData.bouche = new THREE.Vector3(0, .03, .2);
  } else if (id === 'fusil') {
    M(new THREE.BoxGeometry(.045, .07, .42), MATA.noir, 0, .02, .1);
    M(new THREE.BoxGeometry(.035, .1, .045), MATA.noir, 0, -.05, 0).rotation.x = -.2;
    M(new THREE.BoxGeometry(.04, .09, .18), MATA.noir, 0, -.01, -.2);
    M(new THREE.BoxGeometry(.03, .12, .05), MATA.noir, 0, -.06, .14);
    const c = M(new THREE.CylinderGeometry(.012, .012, .22, 8), MATA.acier, 0, .035, .41); c.rotation.x = Math.PI / 2;
    M(new THREE.BoxGeometry(.03, .04, .12), MATA.noir, 0, .075, .1);
    g.userData.bouche = new THREE.Vector3(0, .035, .53);
  }
  return g;
}

/* ---------- état du joueur armé ---------- */
export class Arsenal {
  constructor(joueur) {
    this.j = joueur; this.actuelle = 'epee'; this.attente = 0; this.munitions = {}; this.rechargeT = 0;
    for (const id of ORDRE) this.munitions[id] = ARMES[id].chargeur || 0;
    this.modeles = {}; for (const id of ORDRE) if (id !== 'poings') this.modeles[id] = modeleArme(id);
    this.lueur = null; this.coupT = 0;
    this.trainee = new V.Trainee(0xd8e8ff, 14);
    this.equiper('epee');
  }
  equiper(id) {
    this.actuelle = id; const m = this.modeles[id];
    this.j.perso.tenir(id === 'poings' ? null : id, m || null);
    this.rechargeT = 0; this.majLueur(); SON.sUi(.7);
  }
  suivante(d = 1) { const i = ORDRE.indexOf(this.actuelle); this.equiper(ORDRE[(i + d + ORDRE.length) % ORDRE.length]); }
  /* couleur des éléments incrustés sur la lame / l'arme */
  majLueur() {
    const els = enchantsDe(this.actuelle), m = this.modeles[this.actuelle];
    if (!m) return;
    const col = els.length ? new THREE.Color(couleur(els[0])) : null;
    m.traverse(o => { if (o.isMesh && o.material.emissive) { o.material = o.material.clone(); o.material.emissive = col ? col.clone() : new THREE.Color(0); o.material.emissiveIntensity = col ? 1.4 : 0; } });
  }
  recharger() {
    const A = ARMES[this.actuelle]; if (A.type !== 'tir' || this.rechargeT > 0 || this.munitions[this.actuelle] === A.chargeur) return;
    this.rechargeT = A.recharge; this.j.perso.jouer('recharge', 1.2 / A.recharge * 1.3); SON.sUi(.5);
  }
  maj(dt, tir, tirMaintenu) {
    if (this.attente > 0) this.attente -= dt;
    if (this.coupT > 0) this.coupT -= dt;
    // traînée de la lame pendant les coups d'épée
    const me = this.modeles.epee;
    if (this.actuelle === 'epee' && me.parent) { const b = new THREE.Vector3(0, .15, 0), pt = new THREE.Vector3(0, .9, 0); me.localToWorld(b); me.localToWorld(pt); const els = enchantsDe('epee'); this.trainee.couleur(els.length ? couleur(els[0]) : 0xbfd8ff); this.trainee.maj(b, pt, this.coupT > 0); }
    else this.trainee.maj(new THREE.Vector3(), new THREE.Vector3(), false);
    if (this.rechargeT > 0) { this.rechargeT -= dt; if (this.rechargeT <= 0) this.munitions[this.actuelle] = ARMES[this.actuelle].chargeur; }
    const A = ARMES[this.actuelle];
    // particules d'enchantement sur la lame
    const els = enchantsDe(this.actuelle);
    if (els.length && this.modeles[this.actuelle] && Math.random() < dt * 20) {
      const m = this.modeles[this.actuelle], p = new THREE.Vector3(0, .1 + Math.random() * .7, 0); m.localToWorld(p);
      V.particule({ p, v: new THREE.Vector3(0, .5, 0), vie: .4, t0: .08, t1: 0, c0: new THREE.Color(couleur(els[Math.floor(Math.random() * els.length)])).multiplyScalar(2.5), cell: 0 });
    }
    if (this.attente > 0 || this.rechargeT > 0) return;
    if (A.type === 'melee' ? tir : (A.auto ? tirMaintenu : tir)) this.attaquer();
  }
  attaquer() {
    const A = ARMES[this.actuelle], j = this.j, id = this.actuelle;
    this.attente = A.cadence * (j.bonus.frenesie ? .65 : 1); j.attaqueT = .5;
    const eff = fusionEffets(id), els = enchantsDe(id), col = els.length ? couleur(els[0]) : 0xffffff;
    const mult = (j.bonus.frenesie ? 1.6 : 1) * (j.bonus.mutant ? 1.4 : 1) * (j.bonus.exo && A.type === 'melee' ? 2 : 1);
    if (A.type === 'melee') {
      j.perso.jouer(id === 'epee' ? 'epee' : (this._jab = !this._jab) ? 'jab' : 'cross', id === 'epee' ? 1.6 : 1.5);
      if (id === 'epee') this.coupT = .45;
      SON.sLame(j.pos);
      setTimeout(() => this.coupMelee(A, eff, els, col, mult), id === 'epee' ? 170 : 110);
      return;
    }
    if (this.munitions[id] <= 0) { this.recharger(); return; }
    this.munitions[id]--;
    j.perso.jouer('tir', 1.6);
    const m = this.modeles[id], bouche = m.userData.bouche.clone(); m.localToWorld(bouche);
    const disp = A.dispersion * (j.visee ? .35 : 1) * (j.vh > 3 ? 2 : 1);
    const dir = j.cible.clone().sub(bouche).normalize().add(V.R3(disp)).normalize();
    const h = rayon(bouche, dir, 200, groupes(G.JOUEUR, TOUT & ~(1 << G.JOUEUR)), j.col);
    const fin = h ? h.p : bouche.clone().addScaledVector(dir, 200);
    // touché ?
    let cible = h?.cible;
    for (const a of acteurs) { if (a === j || !a.vivant()) continue; const c = a.centre(), t = c.clone().sub(bouche).dot(dir); if (t < 0 || t > bouche.distanceTo(fin)) continue; const pr = bouche.clone().addScaledVector(dir, t); if (Math.abs(pr.y - c.y) < .9 && Math.hypot(pr.x - c.x, pr.z - c.z) < .38) { cible = a; break; } }
    const pt = cible?.centre && cible.vivant ? (() => { const c = cible.centre(); const t = c.clone().sub(bouche).dot(dir); return bouche.clone().addScaledVector(dir, t); })() : fin;
    V.rayonVisuel(bouche, pt, els.length ? col : 0xffe0a0, .012, .06);
    V.particule({ p: bouche, v: new THREE.Vector3(), vie: .05, t0: .25, t1: .1, c0: new THREE.Color(0xffd080).multiplyScalar(4), cell: 0 });
    V.lumiere(bouche, 0xffc070, 8, 5, .06);
    SON.sTir(bouche, id === 'fusil' ? .8 : 1);
    j.secouer(.05);
    const tous = { deg: A.deg * mult + (eff.deg || 0), pousse: A.pousse + (eff.pousse || 0), ...Object.fromEntries(Object.entries(eff).filter(([k]) => k !== 'deg' && k !== 'pousse' && k !== 'explo')) };
    if (cible) appliquer(cible, tous, { source: j, point: pt, dir, el: els[0] });
    V.etincelles(pt, 6, els.length ? col : 0xffd080, 4);
    if (eff.explo) explosion(pt, 1.6, 18, 10, { source: j, el: 'explosion' });
    if (!cible && h && Math.abs(h.n.y) > .5) V.marque(pt, .12, 'brule', 15);
    if (this.munitions[id] <= 0) this.recharger();
  }
  coupMelee(A, eff, els, col, mult) {
    const j = this.j, f = new THREE.Vector3(Math.sin(j.yaw), 0, Math.cos(j.yaw)), c = j.pos.clone().add(new THREE.Vector3(0, 1.1, 0));
    let touche = false;
    const tous = { deg: A.deg * mult + (eff.deg || 0), pousse: A.pousse + (eff.pousse || 0), ...Object.fromEntries(Object.entries(eff).filter(([k]) => k !== 'deg' && k !== 'pousse' && k !== 'explo')) };
    for (const a of acteurs) {
      if (a === j || !a.vivant()) continue;
      const d = a.centre().sub(c), L = d.length(); if (L > A.portee + .4) continue;
      if (d.setY(0).normalize().dot(f) < .35) continue;
      appliquer(a, tous, { source: j, point: c, dir: f.clone(), el: els[0] }); touche = true;
      V.etincelles(a.centre(), 8, els.length ? col : 0xffffff, 3);
      if (eff.explo) explosion(a.centre(), 1.8, 20, 12, { source: j, el: 'explosion' });
    }
    for (const e of [...ents]) {
      const t = vec(e.b.translation()), d = t.clone().sub(c), L = d.length(); if (L > A.portee + .6) continue;
      if (d.clone().setY(0).normalize().dot(f) < .3) continue;
      appliquer(e, { ...tous, deg: tous.deg * .7 }, { point: c, dir: f.clone().add(new THREE.Vector3(0, .3, 0)), el: els[0] }); touche = true;
    }
    // arc visuel de la lame
    const n = this.actuelle === 'epee' ? 16 : 6;
    for (let i = 0; i < n; i++) {
      const a = -1 + i / (n - 1) * 2, d = f.clone().applyAxisAngle(new THREE.Vector3(0, 1, 0), a * .9);
      V.particule({ p: c.clone().addScaledVector(d, A.portee * .8).add(new THREE.Vector3(0, -a * .3, 0)), v: d.clone().multiplyScalar(1.5), vie: .18, t0: .25, t1: .05, c0: new THREE.Color(els.length ? col : 0xd8e8ff).multiplyScalar(els.length ? 2.5 : 1.2), a0: .7, cell: 0 });
    }
    if (touche) { SON.sImpact(c, 1, .7); j.secouer(.12); }
    // une lame enchantée de feu enflamme ce qu'elle frappe, la glace gèle…
  }
}
export const capaciteUtilisee = () => { let n = 0; for (const k in GRIM.enchant) for (const el of GRIM.enchant[k]) n += coutEnchant(el); return n; };
