/* ennemis.js — mannequins d'entraînement, brutes au corps à corps, tireurs, et les doubles du sort Mirage.
   Tous réagissent aux états (gel, feu, aveuglement, peur, confusion, possession…) et partent en ragdoll
   quand on les souffle assez fort. */
import * as THREE from '../vendor/three.module.min.js';
import { R, world, G, groupes, TOUT, enregistrer, oublier, rayon } from './physique.js';
import { scene, ARENE, dansBassin } from './scene.js';
import { Perso, lookAleatoire } from './perso.js';
import { modeleArme } from './armes.js';
import { acteurs, majEtats, appliquer, MONDE, murs } from './sorts.js';
import * as V from './vfx.js';
import * as SON from './son.js';
import { clamp, rng } from './util.js';

const RAYON = .32, DEMI = .58, GRAV = 22;
export const ennemis = [];
let joueur = null, ui = null;
export function lierEnnemis(j, interfaceJeu) { joueur = j; ui = interfaceJeu; }

const TYPES = {
  mannequin: { nom: 'Mannequin', vie: 220, vitesse: 0, arme: null },
  brute: { nom: 'Brute', vie: 110, vitesse: 4.6, arme: 'epee', deg: 16, portee: 1.9, cadence: 1.3 },
  tireur: { nom: 'Tireur', vie: 80, vitesse: 4, arme: 'pistolet', deg: 9, portee: 22, cadence: 1.15 },
};

export class Ennemi {
  constructor(type, p) {
    const T = TYPES[type]; this.type = type; this.T = T; this.nom = T.nom;
    const r = rng(Math.random() * 1e9 | 0);
    const look = type === 'mannequin'
      ? { sil: 'm', skin: 0xc8a070, hairC: 0x222222, hair: 'rase', top: 'tshirt', topC: 0xd8c49a, bottom: 'jogging', botC: 0x8a6a40, shoeC: 0x5a3a20, height: 1, acc: [] }
      : lookAleatoire(r, { top: type === 'brute' ? 'debardeur' : 'veste', topC: type === 'brute' ? 0x7a2020 : 0x2a2a30, botC: 0x22252b });
    this.perso = new Perso(look); scene.add(this.perso.group);
    if (T.arme) this.perso.tenir(T.arme, modeleArme(T.arme));
    this.corps = world.createRigidBody(R.RigidBodyDesc.kinematicPositionBased().setTranslation(p.x, p.y + DEMI + RAYON, p.z));
    this.col = world.createCollider(R.ColliderDesc.capsule(DEMI, RAYON).setCollisionGroups(groupes(G.ENNEMI, TOUT & ~(1 << G.RAGDOLL))), this.corps);
    enregistrer(this.col, this);
    this.kcc = world.createCharacterController(.03); this.kcc.enableAutostep(.45, .25, true); this.kcc.enableSnapToGround(.35);
    this.pos = p.clone(); this.v = new THREE.Vector3(); this.vel = this.v; this.yaw = Math.random() * 6.28;
    this.vie = T.vie; this.vieMax = T.vie; this.equipe = 'ennemi'; this.st = {}; this.attente = 1 + Math.random(); this.ragT = 0; this.mortT = 0;
    this.errance = new THREE.Vector3(); this.origine = p.clone(); this.sol = true;
    if (type === 'mannequin') this.yaw = Math.PI;
    acteurs.push(this); ennemis.push(this);
  }
  centre() { if (this.perso.rag) return this.perso.centreRag(); return this.pos.clone().add(new THREE.Vector3(0, 1, 0)); }
  vivant() { return this.vie > 0; }
  soigner(n) { if (this.vivant()) this.vie = Math.min(this.vieMax, this.vie + n); }
  degats(n, source, el) {
    if (!this.vivant()) return;
    if (this.st.petrifie > 0) n *= .3;
    this.vie -= n; this.dernierCoup = 0;
    if (n > 6 && !this.perso.rag && !(this.st.geleT > 0) && !(this.st.petrifie > 0)) this.perso.jouer(Math.random() < .5 ? 'touche' : 'toucheTete', 1.4);
    if (source && source !== this && this.type !== 'mannequin') this.cibleForcee = source;
    if (this.vie <= 0) this.mourir(source);
  }
  choc(imp, point) {
    if (this.type === 'mannequin' && imp.length() < 1200) return;
    if (this.st.petrifie > 0) return;
    const f = imp.length() / 80;
    if (f > 4 || (this.st.geleT > 0 && f > 3)) {
      this.st.geleT = 0;
      this.perso.ragdoll(this.v.clone(), imp, point, !this.vivant());
      this.ragT = 1.8 + Math.random(); this.col.setEnabled(false);
    } else { this.v.addScaledVector(imp, 1 / 80); }
  }
  mourir() {
    this.vie = 0;
    if (!this.perso.rag) { this.perso.ragdoll(this.v.clone(), new THREE.Vector3((Math.random() - .5) * 40, 30, (Math.random() - .5) * 40), null, true); }
    else this.perso.etat = 'mort';
    this.col.setEnabled(false); this.mortT = this.type === 'mannequin' ? 5 : 14;
    if (this.st.possession > 0) this.equipe = 'ennemi';
    ui?.tue(this);
  }
  teleporter(p) { this.corps.setTranslation({ x: p.x, y: p.y + DEMI + RAYON, z: p.z }, true); this.pos.copy(p); }
  retirer() {
    oublier(this.col); world.removeRigidBody(this.corps); this.perso.detruire();
    acteurs.splice(acteurs.indexOf(this), 1); ennemis.splice(ennemis.indexOf(this), 1);
  }

  /* qui attaquer ? */
  choisirCible() {
    let best = null, bd = 60;
    for (const a of acteurs) {
      if (a === this || !a.vivant()) continue;
      const hostile = this.st.confusion > 0 ? true : a.equipe !== this.equipe;
      if (!hostile) continue;
      let d = a.pos.distanceTo(this.pos); if (a.leurre) d *= .6; if (a.cache > 0 || a.bonus?.intangible) d += 30;
      if (d < bd) { bd = d; best = a; }
    }
    if (this.cibleForcee?.vivant?.() && this.cibleForcee.equipe !== this.equipe && this.cibleForcee.pos.distanceTo(this.pos) < 40) best = this.cibleForcee;
    return best;
  }

  maj(dt) {
    const st = this.st;
    majEtats(this, dt);
    if (this.invoqueT > 0 && this.vivant()) { this.invoqueT -= dt; if (this.invoqueT <= 0) { V.gerbe(this.centre(), this.equipe === 'joueur' ? 0x80ffa0 : 0x9060ff, 30, 4); this.vie = 0; this.perso.group.visible = false; this.mortT = .1; this.col.setEnabled(false); return; } }
    if (this.mortT > 0) {
      this.mortT -= dt; this.perso.maj(dt);
      if (this.mortT <= 0) { if (this.type === 'mannequin') this.renaitre(); else this.retirer(); }
      return;
    }
    if (this.ragT > 0) {
      this.ragT -= dt; this.perso.maj(dt);
      if (this.ragT <= 0) { if (this.perso.vitesseRag() < 2) { const c = this.perso.centreRag(); this.perso.relever(Math.max(0, c.y - .9)); this.teleporter(this.perso.group.position.clone()); this.col.setEnabled(true); this.v.set(0, 0, 0); } else this.ragT = .2; }
      return;
    }
    if (this.type === 'mannequin') {
      this.dernierCoup = (this.dernierCoup || 0) + dt; if (this.dernierCoup > 3) this.vie = Math.min(this.vieMax, this.vie + dt * 40);
      this.perso.group.position.copy(this.pos); this.perso.group.rotation.y = this.yaw;
      if (st.geleT > 0 || st.petrifie > 0) { this.perso.etat = 'fige'; return; } else if (this.perso.etat === 'fige') this.perso.etat = 'sol';
      this.perso.maj(dt * MONDE.echelle, { vitesse: 0 });
      return;
    }
    const echelle = MONDE.echelle;
    dt *= echelle;
    const fige = st.geleT > 0 || st.petrifie > 0;
    if (fige) { this.perso.etat = 'fige'; this.v.x = this.v.z = 0; } else if (this.perso.etat === 'fige') this.perso.etat = 'sol';
    // décision
    const cible = fige ? null : this.choisirCible(); this.cible = cible;
    let veut = new THREE.Vector3(), vmax = this.T.vitesse * (st.ralenti > 0 ? .45 : 1) * (st.enlise > 0 ? .25 : 1);
    const bloque = fige || st.immobilise > 0 || st.etourdi > 0 || st.bulle > 0;
    if (!bloque) {
      if (st.peur > 0 && joueur) { veut.copy(this.pos).sub(joueur.pos).setY(0).normalize(); vmax *= 1.3; }
      else if (st.aveugle > 0) { if (Math.random() < dt) this.errance.set(Math.random() - .5, 0, Math.random() - .5).normalize(); veut.copy(this.errance); vmax *= .4; }
      else if (cible) {
        const d = cible.pos.clone().sub(this.pos); d.y = 0; const L = d.length(); d.normalize();
        if (this.type === 'brute') { if (L > this.T.portee * .8) veut.copy(d); }
        else if (this.type === 'tireur') {
          if (L > 16) veut.copy(d); else if (L < 8) veut.copy(d).negate();
          else { const c = new THREE.Vector3(-d.z, 0, d.x); veut.copy(c).multiplyScalar(Math.sin(performance.now() * .0007 + this.origine.x) > 0 ? 1 : -1); vmax *= .6; }
        }
        this.yawVoulu = Math.atan2(d.x, d.z);
        // attaque
        this.attente -= dt;
        if (this.attente <= 0 && L < this.T.portee) { this.attente = this.T.cadence * (.8 + Math.random() * .5); this.attaquer(cible, L); }
      }
    }
    // déplacement
    const acc = st.glisse > 0 ? 3 : 25;
    const vv = veut.multiplyScalar(vmax);
    if (!bloque) { this.v.x += clamp(vv.x - this.v.x, -acc * dt, acc * dt); this.v.z += clamp(vv.z - this.v.z, -acc * dt, acc * dt); }
    else { this.v.x *= 1 - Math.min(1, dt * (st.glisse > 0 ? .5 : 8)); this.v.z *= 1 - Math.min(1, dt * (st.glisse > 0 ? .5 : 8)); }
    if (st.bulle > 0) { this.v.y = (2.6 - (this.pos.y)) * 2; if (Math.random() < dt * 8) V.particule({ p: this.centre().add(V.R3(.8)), v: new THREE.Vector3(0, .3, 0), vie: .6, t0: .12, t1: 0, c0: new THREE.Color(0xbfe6ff).multiplyScalar(1.5), cell: 0 }); this.bulleMesh(true); }
    else { this.bulleMesh(false); if (st.apesanteur > 0) this.v.y = Math.min(this.v.y + 14 * dt, 2); else this.v.y -= GRAV * dt; }
    const voulu = this.v.clone().multiplyScalar(dt);
    this.kcc.computeColliderMovement(this.col, voulu, R.QueryFilterFlags.EXCLUDE_SENSORS, groupes(G.ENNEMI, TOUT & ~(1 << G.RAGDOLL)));
    const m = this.kcc.computedMovement(), t = this.corps.translation();
    this.corps.setNextKinematicTranslation({ x: t.x + m.x, y: t.y + m.y, z: t.z + m.z });
    this.sol = this.kcc.computedGrounded(); if (this.sol && this.v.y < 0) this.v.y = -1;
    this.pos.set(t.x + m.x, t.y + m.y - DEMI - RAYON, t.z + m.z);
    if (this.pos.y < -20) { this.vie = 0; this.mourir(); }
    // orientation et animation
    const vh = Math.hypot(this.v.x, this.v.z);
    if (this.yawVoulu != null && !fige) { const yv = st.peur > 0 ? Math.atan2(this.v.x, this.v.z) : this.yawVoulu; this.yaw += Math.atan2(Math.sin(yv - this.yaw), Math.cos(yv - this.yaw)) * Math.min(1, dt * 8); }
    this.perso.group.position.copy(this.pos); this.perso.group.rotation.y = this.yaw;
    if (!fige) this.perso.maj(dt, { vitesse: this.sol ? vh : 0, air: !this.sol && !(st.bulle > 0), visee: this.type === 'tireur' && cible && !(st.peur > 0), nage: dansBassin(this.pos) && this.pos.y < ARENE.eau.y - 1.1 });
  }
  bulleMesh(on) {
    if (on && !this._bulle) { this._bulle = new THREE.Mesh(new THREE.SphereGeometry(1.1, 24, 16), new THREE.MeshPhysicalMaterial({ color: 0xbfe6ff, transparent: true, opacity: .25, roughness: 0, transmission: 0, clearcoat: 1, depthWrite: false })); scene.add(this._bulle); }
    if (this._bulle) { if (on) this._bulle.position.copy(this.centre()); else { scene.remove(this._bulle); this._bulle = null; V.gouttes(this.centre(), 30, new THREE.Vector3(0, 1, 0)); SON.sEau(this.pos, .5, .2); } }
  }
  attaquer(cible, L) {
    if (this.type === 'brute') {
      this.perso.jouer('epee', 1.3); SON.sLame(this.pos);
      setTimeout(() => {
        if (!this.vivant() || this.ragT > 0 || this.st.geleT > 0) return;
        const d = cible.pos.distanceTo(this.pos);
        if (d < this.T.portee + .4) {
          if (cible.bonus?.intangible) return;
          const dir = cible.pos.clone().sub(this.pos).setY(0).normalize();
          appliquer(cible, { deg: this.T.deg, pousse: 9 }, { source: this, dir, point: this.centre() });
          V.etincelles(cible.centre ? cible.centre() : cible.pos, 6, 0xffffff, 3); SON.sImpact(cible.pos, 1, .6);
          if (cible === joueur) joueur.secouer(.25);
        }
      }, 300);
    } else if (this.type === 'tireur') {
      this.perso.jouer('tir', 1.5);
      const o = this.centre().add(new THREE.Vector3(0, .45, 0)), c = cible.centre ? cible.centre() : cible.pos.clone().setY(1);
      // couverture : un mur ou un dôme peut arrêter la balle
      const dir = c.clone().sub(o).normalize(), L2 = o.distanceTo(c);
      const h = rayon(o, dir, L2, groupes(G.ENNEMI, (1 << G.DECOR) | (1 << G.OBJET)), this.col);
      let fin = h ? h.p : c;
      for (const m of murs) if (m.dome && !(m.pv <= 0)) { const dc = c.distanceTo(m.p) < m.r, doo = o.distanceTo(m.p) < m.r; if (dc !== doo) { fin = c.clone().lerp(o, .3); m.pv -= 8; V.gerbe(fin, 0xc8b8ff, 8, 3); h ? 0 : 0; } }
      let chance = clamp(1 - L / 35 - (cible.vh || 0) * .05, .12, .8);
      if (this.st.aveugle > 0) chance = .05; if (cible.dashT > 0) chance = 0;
      const touche = !h && fin === c && Math.random() < chance;
      const vrai = touche ? c : fin.clone().add(V.R3(touche ? 0 : .6));
      V.rayonVisuel(o, vrai, 0xffc080, .012, .07); V.lumiere(o, 0xffc070, 6, 5, .06); SON.sTir(o, .8);
      if (touche) {
        if (cible.bonus?.miroir) { appliquer(this, { deg: this.T.deg * 1.5 }, { source: cible }); V.gerbe(c, 0xd0f0ff, 10, 3); return; }
        appliquer(cible, { deg: this.T.deg, pousse: 3 }, { source: this, dir, point: o });
        if (cible === joueur) joueur.secouer(.15);
      }
    }
  }
  renaitre() {
    if (this.perso.rag) this.perso.relever(0);
    this.teleporter(this.origine); this.vie = this.vieMax; this.st = {}; this.col.setEnabled(true); this.perso.etat = 'sol'; this.yaw = Math.PI;
    V.gerbe(this.centre(), 0xa0c8ff, 30, 3);
  }
}

/* ---------- doubles (sort Mirage) ---------- */
export class Leurre {
  constructor(j, i, duree) {
    this.perso = new Perso(j.perso.look); scene.add(this.perso.group);
    this.perso.h.mat.transparent = true; this.perso.h.mat.opacity = .8;
    const a = i / 3 * 6.28; this.pos = j.pos.clone().add(new THREE.Vector3(Math.cos(a) * 2, 0, Math.sin(a) * 2));
    this.v = new THREE.Vector3(); this.yaw = a; this.equipe = 'joueur'; this.leurre = true; this.vie = 1; this.duree = duree; this.st = {}; this.but = this.pos.clone();
    acteurs.push(this);
  }
  centre() { return this.pos.clone().add(new THREE.Vector3(0, 1, 0)); }
  vivant() { return this.vie > 0; }
  soigner() { }
  degats() { this.vie = 0; }
  choc() { this.vie = 0; }
  maj(dt) {
    this.duree -= dt;
    if (this.duree <= 0 || this.vie <= 0) { V.gerbe(this.centre(), 0xff9ae6, 30, 4); SON.sMagie(this.pos, 1.8, .25); this.perso.detruire(); acteurs.splice(acteurs.indexOf(this), 1); return false; }
    if (this.pos.distanceTo(this.but) < 1 || Math.random() < dt * .3) this.but = joueur.pos.clone().add(new THREE.Vector3((Math.random() - .5) * 14, 0, (Math.random() - .5) * 14));
    const d = this.but.clone().sub(this.pos).setY(0); const L = d.length(); if (L > .1) d.normalize();
    this.v.lerp(d.multiplyScalar(5.5), Math.min(1, dt * 4)); this.pos.addScaledVector(this.v, dt); this.pos.y = 0;
    this.yaw = Math.atan2(this.v.x, this.v.z);
    this.perso.group.position.copy(this.pos); this.perso.group.rotation.y = this.yaw; this.perso.maj(dt, { vitesse: this.v.length() });
    if (Math.random() < dt * 10) V.particule({ p: this.centre().add(V.R3(.4)), v: new THREE.Vector3(0, .4, 0), vie: .5, t0: .12, t1: 0, c0: new THREE.Color(0xff9ae6).multiplyScalar(2), cell: 0 });
    return true;
  }
}

/* ---------- vagues ---------- */
export function placerMannequins() { for (const p of ARENE.mannequins) new Ennemi('mannequin', p.clone()); }
export function vague(n = 5) {
  const S = ARENE.spawnsEnnemis;
  for (let i = 0; i < n; i++) {
    const s = S[i % S.length].clone().add(new THREE.Vector3((Math.random() - .5) * 4, 0, (Math.random() - .5) * 4));
    const e = new Ennemi(Math.random() < .55 ? 'brute' : 'tireur', s);
    V.gerbe(e.centre(), 0xff4040, 30, 3);
  }
  SON.sMagie(joueur.pos, .5, .4);
}
export const ennemisVivants = () => ennemis.filter(e => e.type !== 'mannequin' && e.vivant()).length;

/* invocations des sorts : doubles, clones, zombies (alliés) ou monstres d'une autre dimension (hostiles à tous) */
export function invoquer(P, centre) {
  for (let i = 0; i < P.nb; i++) {
    const a = i / P.nb * 6.28, p = centre.clone().add(new THREE.Vector3(Math.cos(a) * (1 + P.nb * .25), 0, Math.sin(a) * (1 + P.nb * .25)));
    const e = new Ennemi('brute', p);
    e.invoqueT = P.duree; e.T = { ...e.T, vitesse: 5.2, deg: 18 };
    if (P.hostiles) { e.equipe = 'monstre'; e.nom = 'Créature'; e.vie = e.vieMax = 160; e.perso.group.scale.multiplyScalar(1.35); e.perso.couleurBase = new THREE.Color(.5, .3, .8); e.perso.emisBase = new THREE.Color(0x30104a); }
    else { e.equipe = 'joueur'; e.nom = P.zombie ? 'Zombie' : 'Clone'; if (P.zombie) { e.perso.couleurBase = new THREE.Color(.55, .85, .5); } else { e.perso.emisBase = new THREE.Color(0x103020); } }
    for (let k = 0; k < 20; k++) V.particule({ p: p.clone().add(new THREE.Vector3((Math.random() - .5), Math.random() * 2, (Math.random() - .5))), v: new THREE.Vector3(0, 2, 0), vie: .8, t0: .25, t1: 0, c0: new THREE.Color(P.hostiles ? 0x9060ff : P.zombie ? 0x80c060 : 0x80ffa0).multiplyScalar(2), cell: 0 });
  }
}
