/* perso.js — personnage réaliste animé (human.js + bibliothèque d'animations) et son ragdoll physique.
   Le ragdoll : 11 corps rigides (bassin, torse, tête, bras, avant-bras, cuisses, mollets) reliés par des rotules ;
   le squelette suit les corps tant que le personnage est au tapis, puis l'animation reprend en douceur. */
import * as THREE from '../vendor/three.module.min.js';
import { HUM, buildHuman, holdHuman } from './human.js';
import { R, world, G, groupes, enregistrer, oublier } from './physique.js';
import { clamp, lerp } from './util.js';

/* ---------- échantillonnage des clips ---------- */
function echantillon(nom, t, out, masque) {
  const A = HUM.A, c = A.C[nom]; if (!c) return false;
  const NA = A.NA, n = c.n;
  const f = c.loop ? (((t / c.dur) % 1 + 1) % 1) * (n - 1) : clamp(t * c.fps, 0, n - 1);
  const i0 = Math.floor(f), i1 = Math.min(n - 1, i0 + 1), u = f - i0;
  for (const k of masque) THREE.Quaternion.slerpFlat(out, k * 4, c.q, (i0 * NA + k) * 4, c.q, (i1 * NA + k) * 4, u);
  for (let j = 0; j < 3; j++) out[NA * 4 + j] = c.p[i0 * 3 + j] * (1 - u) + c.p[i1 * 3 + j] * u;
  return true;
}
function melange(a, b, w, masque, pos) {
  if (w <= 0) return; w = Math.min(1, w);
  for (const k of masque) THREE.Quaternion.slerpFlat(a, k * 4, a, k * 4, b, k * 4, w);
  if (pos) { const o = HUM.A.NA * 4; for (let j = 0; j < 3; j++) a[o + j] += (b[o + j] - a[o + j]) * w; }
}
export const dureeClip = (n) => HUM.A?.C[n]?.dur || 1;

/* actions ponctuelles : clip, vitesse de lecture, partie du corps */
const ACTIONS = {
  sort: { c: 'Spell_Simple_Shoot', r: 1.6, haut: true },
  sortCanal: { c: 'Spell_Simple_Idle_Loop', r: 1, haut: true, boucle: true },
  epee: { c: 'Sword_Attack', r: 1.5, haut: true },
  jab: { c: 'Punch_Jab', r: 1.5, haut: true },
  cross: { c: 'Punch_Cross', r: 1.4, haut: true },
  tir: { c: 'Pistol_Shoot', r: 1.4, haut: true },
  recharge: { c: 'Pistol_Reload', r: 1.2, haut: true },
  touche: { c: 'Hit_Chest', r: 1.3, haut: false },
  toucheTete: { c: 'Hit_Head', r: 1.3, haut: false },
  roulade: { c: 'Roll', r: 1.5, haut: false },
  ramasse: { c: 'PickUp_Table', r: 1.3, haut: true },
};

/* ---------- parties du ragdoll ---------- */
const PARTIES = [
  { k: 'bassin', os: 'pelvis', a: 'pelvis', b: 'spine_02', r: .13, p: null },
  { k: 'torse', os: 'spine_02', a: 'spine_02', b: 'neck_01', r: .15, p: 'bassin', j: 'spine_02' },
  { k: 'tete', os: 'Head', a: 'neck_01', b: '+tete', r: .11, p: 'torse', j: 'neck_01' },
  { k: 'brasG', os: 'upperarm_l', a: 'upperarm_l', b: 'lowerarm_l', r: .05, p: 'torse', j: 'upperarm_l' },
  { k: 'avbrasG', os: 'lowerarm_l', a: 'lowerarm_l', b: '+hand_l', r: .045, p: 'brasG', j: 'lowerarm_l' },
  { k: 'brasD', os: 'upperarm_r', a: 'upperarm_r', b: 'lowerarm_r', r: .05, p: 'torse', j: 'upperarm_r' },
  { k: 'avbrasD', os: 'lowerarm_r', a: 'lowerarm_r', b: '+hand_r', r: .045, p: 'brasD', j: 'lowerarm_r' },
  { k: 'cuisseG', os: 'thigh_l', a: 'thigh_l', b: 'calf_l', r: .075, p: 'bassin', j: 'thigh_l' },
  { k: 'molletG', os: 'calf_l', a: 'calf_l', b: '+foot_l', r: .06, p: 'cuisseG', j: 'calf_l' },
  { k: 'cuisseD', os: 'thigh_r', a: 'thigh_r', b: 'calf_r', r: .075, p: 'bassin', j: 'thigh_r' },
  { k: 'molletD', os: 'calf_r', a: 'calf_r', b: '+foot_r', r: .06, p: 'cuisseD', j: 'calf_r' },
];
const _m = new THREE.Matrix4(), _m2 = new THREE.Matrix4(), _p = new THREE.Vector3(), _q = new THREE.Quaternion(), _s = new THREE.Vector3(), _up = new THREE.Vector3(0, 1, 0);

export class Perso {
  constructor(look, opts = {}) {
    this.look = look;
    this.h = buildHuman(look);
    this.group = new THREE.Group();
    const piv = new THREE.Group(); piv.position.y = this.h.T.hipY; this.h.root.position.y = -this.h.T.hipY; piv.add(this.h.root);
    this.piv = piv; this.group.add(piv);
    this.group.scale.setScalar((look.height || 1) * this.h.scale);
    this.hb = HUM.A.bones.map(n => this.h.bones[n]);
    this.pel0 = this.h.bones.pelvis.position.clone();
    this.t = Math.random() * 5; this.ph = 0;
    this.etat = 'sol'; this.vitesse = 0; this.act = null; this.arme = null; this.lean = 0;
    this.P = null; this.atterrit = 0; this.releveT = 0;
    this.joueur = !!opts.joueur;
    this.teinte = null;
  }
  get pos() { return this.group.position; }
  hauteurYeux() { return (this.h.eyeY || 1.6) * this.group.scale.y; }

  /* objet tenu en main droite */
  tenir(kind, mesh) {
    if (this.tenu) { this.tenu.parent?.remove(this.tenu); this.tenu = null; }
    this.arme = kind || null;
    if (mesh) { holdHuman(this.h, kind === 'epee' || kind === 'baton' ? 'melee' : 'pistol', mesh); this.tenu = mesh; }
  }
  jouer(nom, vitesse = 1) { const A = ACTIONS[nom]; if (!A) return; this.act = { ...A, nom, e: 0, r: A.r * vitesse }; }
  arreter(nom) { if (this.act && this.act.nom === nom) this.act.fin = true; }

  /* o : {vitesse, air, glisse, nage, visee, tangage, accroupi} */
  maj(dt, o = {}) {
    this.t += dt;
    if (this.etat === 'rag' || this.etat === 'mort') { this.majRagdoll(); return; }
    if (this.etat === 'fige') return;
    const A = HUM.A, C = A.C, NA = A.NA, hb = this.hb;
    const T = this.T || (this.T = new Float32Array(A.PL)), S = this.S || (this.S = new Float32Array(A.PL)), X = this.X || (this.X = new Float32Array(A.PL));
    if (!this.P) { this.P = new Float32Array(A.PL); this.depuisOs(); }
    const sp = o.vitesse ?? this.vitesse; let bouge = false;
    if (this.releveT > 0) { this.releveT -= dt; echantillon('Crouch_Idle_Loop', .3, T, A.ALL); }
    else if (o.glisse) { echantillon('Crouch_Fwd_Loop', .2, T, A.ALL); }
    else if (o.nage) echantillon(sp > .5 ? 'Swim_Fwd_Loop' : 'Swim_Idle_Loop', this.t, T, A.ALL);
    else if (o.air) { echantillon('Jump_Loop', .4 + Math.sin(this.t * 2) * .15, T, A.ALL); this.atterrit = .22; }
    else if (sp < .15) {
      this.ph = 0;
      echantillon(this.arme === 'epee' ? 'Sword_Idle' : 'Idle_Loop', this.t, T, A.ALL);
      if (this.atterrit > 0) { this.atterrit -= dt; echantillon('Jump_Land', (.22 - this.atterrit) * 2, S, A.ALL); melange(T, S, this.atterrit / .22, A.ALL, true); }
    } else {
      bouge = true;
      let a, b, w;
      if (o.accroupi) { a = b = 'Crouch_Fwd_Loop'; w = 0; }
      else if (sp < 3) { a = 'Walk_Loop'; b = 'Jog_Fwd_Loop'; w = clamp((sp - 1.6) / 1.4, 0, 1); }
      else { a = 'Jog_Fwd_Loop'; b = 'Sprint_Loop'; w = clamp((sp - 3.2) / 3, 0, 1); }
      const ca = C[a], cb = C[b], sc = this.group.scale.y;
      const rate = ((1 - w) * Math.min(sp, 9) / (ca.speed * ca.dur) + w * Math.min(sp, 9) / (cb.speed * cb.dur)) / sc;
      this.ph = (this.ph + dt * rate) % 1;
      echantillon(a, this.ph * ca.dur, T, A.ALL);
      if (w > 0) { echantillon(b, this.ph * cb.dur, S, A.ALL); melange(T, S, w, A.ALL, true); }
      if (this.atterrit > 0) this.atterrit -= dt;
      const prev = this._pas || 0; const pas = Math.floor(this.ph * 2); if (pas !== prev) { this._pas = pas; this.onPas?.(); }
    }
    // arme en main : posture du haut du corps
    if (this.arme && !o.glisse && !o.nage) {
      if (this.arme === 'pistolet' || this.arme === 'fusil') {
        if (o.visee) {
          echantillon('Pistol_Aim_Neutral', 0, S, A.ALL);
          const ap = o.tangage || 0;
          if (ap > .05) { echantillon('Pistol_Aim_Up', 0, X, A.ALL); melange(S, X, Math.min(1, ap * 1.6), A.ALL); }
          else if (ap < -.05) { echantillon('Pistol_Aim_Down', 0, X, A.ALL); melange(S, X, Math.min(1, -ap * 1.6), A.ALL); }
          melange(T, S, 1, A.UPPER);
        } else { echantillon('Pistol_Idle_Loop', this.t, S, A.ALL); melange(T, S, bouge ? .7 : 1, bouge ? A.ARMS : A.UPPER); }
      } else if (this.arme === 'epee') { echantillon('Sword_Idle', this.t, S, A.ALL); melange(T, S, bouge ? .55 : .9, bouge ? A.ARMR : A.ARMS); }
    }
    // action ponctuelle (sort, coup, tir…)
    if (this.act) {
      const a = this.act, c = C[a.c]; a.e += dt;
      const at = a.boucle ? this.t * a.r : a.e * a.r;
      if (!c || (!a.boucle && at >= c.dur) || (a.boucle && a.fin)) this.act = null;
      else {
        echantillon(a.c, at, S, A.ALL);
        const w = a.boucle ? Math.min(1, a.e / .12) : Math.min(1, a.e / .06, (c.dur - at) / (a.r * .15));
        const haut = a.haut && (bouge || o.air);
        melange(T, S, w, haut || a.haut ? A.UPPER : A.ALL, !(haut || a.haut));
      }
    }
    // fondu vers la pose cible
    const k = 1 - Math.exp(-dt * 22), P = this.P;
    for (const i of A.ALL) THREE.Quaternion.slerpFlat(P, i * 4, P, i * 4, T, i * 4, k);
    for (let j = 0; j < 3; j++) P[NA * 4 + j] += (T[NA * 4 + j] - P[NA * 4 + j]) * k;
    for (const i of A.ALL) hb[i].quaternion.fromArray(P, i * 4);
    hb[0].position.set(P[NA * 4], P[NA * 4 + 1], P[NA * 4 + 2]);
    // inclinaison dans les virages
    const yaw = this.group.rotation.y, dy = Math.atan2(Math.sin(yaw - (this.lastYaw ?? yaw)), Math.cos(yaw - (this.lastYaw ?? yaw))) / Math.max(dt, 1e-3);
    this.lastYaw = yaw; this.lean = lerp(this.lean, clamp(-dy * sp * .03, -.25, .25), Math.min(1, dt * 6));
    this.piv.rotation.z = bouge ? this.lean : lerp(this.piv.rotation.z, 0, Math.min(1, dt * 8));
    this.piv.rotation.x = lerp(this.piv.rotation.x, o.glisse ? -.25 : 0, Math.min(1, dt * 10));
  }
  depuisOs() { const A = HUM.A, NA = A.NA; for (let k = 0; k < NA; k++) this.hb[k].quaternion.toArray(this.P, k * 4); const p = this.hb[0].position; this.P[NA * 4] = p.x; this.P[NA * 4 + 1] = p.y; this.P[NA * 4 + 2] = p.z; }

  /* ---------- ragdoll ---------- */
  ragdoll(vitesse, impulsion = null, pointImpact = null, mort = false) {
    if (this.rag) { if (impulsion) this.pousserRag(impulsion, pointImpact); if (mort) this.etat = 'mort'; return; }
    this.group.updateMatrixWorld(true);
    const bw = n => this.h.bones[n].matrixWorld;
    const pos = n => new THREE.Vector3().setFromMatrixPosition(bw(n));
    const sc = this.group.scale.y, corps = {}, parts = [];
    for (const P of PARTIES) {
      const a = pos(P.a);
      let b;
      if (P.b === '+tete') b = pos('Head').add(new THREE.Vector3(0, .24 * sc, 0).applyQuaternion(new THREE.Quaternion().setFromRotationMatrix(bw('Head'))));
      else if (P.b[0] === '+') { const fin = pos(P.b.slice(1)); b = fin.clone().add(fin.clone().sub(a).multiplyScalar(.3)); }
      else b = pos(P.b);
      const d = b.clone().sub(a), L = Math.max(.05, d.length()), r = P.r * sc;
      const q = new THREE.Quaternion().setFromUnitVectors(_up, d.clone().normalize());
      const mil = a.clone().add(b).multiplyScalar(.5);
      const body = world.createRigidBody(R.RigidBodyDesc.dynamic().setTranslation(mil.x, mil.y, mil.z).setRotation(q)
        .setLinearDamping(.15).setAngularDamping(2.2).setCcdEnabled(P.k === 'bassin' || P.k === 'torse'));
      const col = world.createCollider(R.ColliderDesc.capsule(Math.max(.01, L / 2 - r * .6), r).setDensity(P.k === 'torse' || P.k === 'bassin' ? 1100 : 900)
        .setFriction(.9).setRestitution(.05).setCollisionGroups(groupes(G.RAGDOLL, (1 << G.DECOR) | (1 << G.OBJET))), body);
      enregistrer(col, this);
      if (vitesse) body.setLinvel({ x: vitesse.x, y: vitesse.y, z: vitesse.z }, true);
      const M0 = new THREE.Matrix4().compose(mil, q, new THREE.Vector3(1, 1, 1));
      const off = M0.clone().invert().multiply(bw(P.os));
      const e = { P, body, col, off, os: this.h.bones[P.os] };
      corps[P.k] = e; parts.push(e);
    }
    // rotules
    for (const e of parts) {
      const P = e.P; if (!P.p) continue;
      const parent = corps[P.p], j = pos(P.j);
      const loc = (b) => { const t = b.translation(), r = b.rotation(); const inv = new THREE.Quaternion(r.x, r.y, r.z, r.w).invert(); return j.clone().sub(new THREE.Vector3(t.x, t.y, t.z)).applyQuaternion(inv); };
      const a1 = loc(parent.body), a2 = loc(e.body);
      world.createImpulseJoint(R.JointData.spherical({ x: a1.x, y: a1.y, z: a1.z }, { x: a2.x, y: a2.y, z: a2.z }), parent.body, e.body, true);
    }
    this.rag = { corps, parts, t: 0 };
    this.etat = mort ? 'mort' : 'rag';
    this.act = null;
    if (impulsion) this.pousserRag(impulsion, pointImpact);
  }
  pousserRag(imp, point) {
    const parts = this.rag.parts;
    for (const e of parts) {
      const t = e.body.translation();
      let k = 1 / parts.length;
      if (point) { const d = Math.hypot(t.x - point.x, t.y - point.y, t.z - point.z); k *= 2.2 / (1 + d * 3); }
      e.body.applyImpulse({ x: imp.x * k, y: imp.y * k, z: imp.z * k }, true);
    }
  }
  majRagdoll() {
    const rag = this.rag; if (!rag) return;
    for (const e of rag.parts) {
      const t = e.body.translation(), r = e.body.rotation();
      _m.compose(_p.set(t.x, t.y, t.z), _q.set(r.x, r.y, r.z, r.w), _s.set(1, 1, 1)).multiply(e.off);
      const os = e.os; os.parent.updateWorldMatrix(true, false);
      _m2.copy(os.parent.matrixWorld).invert().multiply(_m);
      _m2.decompose(_p, _q, _s);
      os.quaternion.copy(_q);
      if (e.P.k === 'bassin') os.position.copy(_p);
      os.updateMatrixWorld(false);
    }
  }
  centreRag() { const t = this.rag?.corps.bassin.body.translation(); return t ? new THREE.Vector3(t.x, t.y, t.z) : this.group.position.clone(); }
  vitesseRag() { const v = this.rag?.corps.torse.body.linvel(); return v ? Math.hypot(v.x, v.y, v.z) : 0; }
  /* fin du ragdoll : on se relève à l'endroit où le bassin est tombé */
  relever(sol = 0) {
    if (!this.rag) return;
    const c = this.centreRag();
    const tor = this.rag.corps.torse.body.translation();
    for (const e of this.rag.parts) { oublier(e.col); world.removeRigidBody(e.body); }
    this.rag = null;
    this.group.position.set(c.x, sol, c.z);
    this.group.rotation.y = Math.atan2(tor.x - c.x, tor.z - c.z) + Math.PI;
    this.h.bones.pelvis.position.copy(this.pel0);
    this.depuisOs();
    this.etat = 'sol'; this.releveT = .55;
  }
  detruire() {
    if (this.rag) { for (const e of this.rag.parts) { oublier(e.col); world.removeRigidBody(e.body); } this.rag = null; }
    this.group.parent?.remove(this.group); this.h.mat.dispose();
  }
  /* couleur d'état (gel bleuté, pétrifié gris, brûlé noirci, électrisé) */
  teindre(c, k) {
    const u = this.h.mat.userData; if (!this._em) { this._em = new THREE.Color(); }
    this.h.mat.emissive = this.h.mat.emissive || new THREE.Color();
    if (!c || k <= 0) { this.h.mat.emissive.copy(this.emisBase || new THREE.Color(0)); this.h.mat.color.copy(this.couleurBase || new THREE.Color(1, 1, 1)); return; }
    this.h.mat.emissive.copy(c).multiplyScalar(k * .5); this.h.mat.color.setRGB(1, 1, 1).lerp(c, k * .6);
  }
}

/* apparence aléatoire */
const PEAUX = [0xffe0cc, 0xf6d0b4, 0xeec1a2, 0xe0ac8a, 0xd09a74, 0xb97f5a, 0xa06a46, 0x8a5637, 0x6e432a];
const CHEVEUX = [0x1b1512, 0x3a2418, 0x6a4426, 0x8a3a1e, 0xd9b46a, 0xeeeeee];
export function lookAleatoire(r = Math.random, opts = {}) {
  const p = a => a[Math.floor(r() * a.length)];
  return {
    sil: opts.sil || (r() < .5 ? 'f' : 'm'), skin: p(PEAUX), hairC: p(CHEVEUX), hair: p(['court', 'rase', 'long', 'queue', 'chignon']),
    top: opts.top || p(['tshirt', 'sweat', 'veste', 'chemise']), topC: opts.topC ?? p([0x1d1d22, 0x3a3f4a, 0x7a2030, 0x2f4a7a, 0x4a5a2a, 0xd8c49a]),
    bottom: opts.bottom || p(['jean', 'jogging']), botC: opts.botC ?? p([0x22252b, 0x2a3550, 0x3a3f4a, 0x4a4036]), shoeC: p([0x111111, 0xeeeeee, 0x5a3a20]),
    shoes: 'baskets', height: .95 + r() * .1, beard: r() < .3 ? 'oui' : 'non', acc: opts.acc || [],
  };
}
