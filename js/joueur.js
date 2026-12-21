/* joueur.js — le joueur : déplacements nerveux (sprint, glissade, saut glissé, 3 dashs, écrasement au sol avec rebond,
   course murale, saut mural, nage), caméra à l'épaule, visée, vie / mana / endurance, chute en ragdoll. */
import * as THREE from '../vendor/three.module.min.js';
import { R, world, G, groupes, TOUT, enregistrer, rayon, souffle } from './physique.js';
import { camera, ARENE, profondeurEau, suivreOmbre } from './scene.js';
import { Perso, lookAleatoire } from './perso.js';
import { IN, tient, appui } from './entrees.js';
import { clamp, lerp } from './util.js';
import * as V from './vfx.js';
import { sPas, sSouffle, sTerre, sImpact } from './son.js';

const RAYON = .32, DEMI = .58;                 // capsule : hauteur totale 1,8 m
const GRAV = 24, SAUT = 8.6;
export const REGLAGES = { sensibilite: .0022, inverserY: false };

export class Joueur {
  constructor(scene) {
    this.perso = new Perso({ ...lookAleatoire(Math.random, { sil: 'm', top: 'veste', topC: 0x26232e, bottom: 'jogging', botC: 0x1a1a20 }), hairC: 0x2a1a10, hair: 'court', skin: 0xd09a74 }, { joueur: true });
    scene.add(this.perso.group);
    this.perso.onPas = () => { if (!this.sol) return; sPas(this.pos, this.vh > 6 ? .18 : .1); if (this.vh > 6) for (let i = 0; i < 3; i++) V.particule({ p: this.pos.clone().add(new THREE.Vector3((Math.random() - .5) * .4, .05, (Math.random() - .5) * .4)), v: new THREE.Vector3((Math.random() - .5), .6, (Math.random() - .5)), vie: .7, t0: .2, t1: .6, c0: new THREE.Color(0x8a7a68), a0: .35, cell: 1, add: false }); };
    const p = ARENE.spawnJoueur;
    this.corps = world.createRigidBody(R.RigidBodyDesc.kinematicPositionBased().setTranslation(p.x, p.y + DEMI + RAYON, p.z));
    this.col = world.createCollider(R.ColliderDesc.capsule(DEMI, RAYON).setCollisionGroups(groupes(G.JOUEUR, TOUT & ~(1 << G.RAGDOLL))), this.corps);
    enregistrer(this.col, this);
    this.kcc = world.createCharacterController(.03);
    this.kcc.enableAutostep(.45, .25, true); this.kcc.enableSnapToGround(.35); this.kcc.setMaxSlopeClimbAngle(50 * Math.PI / 180);
    this.kcc.setApplyImpulsesToDynamicBodies(true); this.kcc.setCharacterMass(80);
    this.v = new THREE.Vector3(); this.yaw = 0; this.pitch = -.12; this.camYaw = Math.PI; this.camPitch = -.15; this.camDist = 3.4;
    this.sol = false; this.solT = 0; this.sautBuf = 0;
    this.vie = 100; this.vieMax = 100; this.mana = 100; this.manaMax = 100; this.endu = 100; this.enduMax = 100;
    this.dashs = 3; this.dashMax = 3; this.dashRecharge = 0; this.dashT = 0; this.dashDir = new THREE.Vector3();
    this.glisseT = 0; this.ecrase = false; this.rebondT = 0; this.hauteurChute = 0;
    this.mur = null; this.murT = 0; this.sautsMuraux = 0; this.sautsAir = 0; this.sautsAirMax = 0;
    this.visee = false; this.viseeK = 0; this.mortT = 0; this.ragT = 0;
    this.bonus = {};          // effets actifs : {planer, vitesse, peau, intangible…} → secondes restantes
    this.pos = new THREE.Vector3(p.x, p.y, p.z); this.equipe = 'joueur';
    this.yaw = Math.PI; this.camYaw = Math.PI;
    this.cible = new THREE.Vector3(); this.dirVisee = new THREE.Vector3(0, 0, 1);
    this.st = {};
  }
  get vh() { return Math.hypot(this.v.x, this.v.z); }
  vivant() { return this.vie > 0; }
  /* position de la main droite (départ des sorts et des balles) */
  main() {
    const b = this.perso.h.bones.hand_r; return new THREE.Vector3().setFromMatrixPosition(b.matrixWorld);
  }
  tete() { return this.pos.clone().add(new THREE.Vector3(0, 1.62, 0)); }
  centre() { if (this.perso.rag) return this.perso.centreRag(); return this.pos.clone().add(new THREE.Vector3(0, 1, 0)); }
  teleporter(p) {
    const y = p.y + DEMI + RAYON + .05;
    this.corps.setTranslation({ x: p.x, y, z: p.z }, true); this.corps.setNextKinematicTranslation({ x: p.x, y, z: p.z });
    this.pos.set(p.x, p.y, p.z); this.v.set(0, 0, 0); this._camD = null;
  }

  /* ---------- dégâts et chocs ---------- */
  degats(n, source = null) {
    if (!this.vivant() || this.bonus.intangible) return;
    if (this.bonus.peau) n *= .3;
    this.vie = Math.max(0, this.vie - n); this.flashDegats = 1;
    if (this.vie <= 0) this.mourir(source);
  }
  soigner(n) { if (this.vivant()) this.vie = Math.min(this.vieMax, this.vie + n); }
  /* impulsion (souffle, coup) : au-delà d'un seuil, on part en ragdoll */
  choc(imp, point = null) {
    if (this.bonus.peau || this.bonus.intangible || this.bonus.exo) imp = imp.clone().multiplyScalar(.25);
    const f = imp.length() / 80;
    if (f > 7 && this.vivant()) {
      this.perso.ragdoll(this.v.clone(), imp, point); this.ragT = 1.6; this.col.setEnabled(false);
    } else { this.v.addScaledVector(imp, 1 / 80); if (imp.y > 1) this.sol = false; }
  }
  mourir() {
    if (!this.perso.rag) this.perso.ragdoll(this.v.clone(), null, null, true); else this.perso.etat = 'mort';
    this.mortT = 3.5; this.col.setEnabled(false);
  }
  reapparaitre() {
    const p = ARENE.spawnJoueur;
    if (this.perso.rag) this.perso.relever(0);
    this.perso.etat = 'sol';
    this.corps.setNextKinematicTranslation({ x: p.x, y: p.y + DEMI + RAYON + .05, z: p.z }); this.corps.setTranslation({ x: p.x, y: p.y + DEMI + RAYON + .05, z: p.z }, true);
    this.pos.copy(p); this.v.set(0, 0, 0); this.vie = this.vieMax; this.mana = this.manaMax; this.col.setEnabled(true);
  }

  /* ---------- caméra et visée ---------- */
  majCamera(dt) {
    const s = REGLAGES.sensibilite * (this.visee ? .6 : 1);
    this.camYaw -= IN.dx * s; this.camPitch = clamp(this.camPitch - IN.dy * s * (REGLAGES.inverserY ? -1 : 1), -1.35, 1.2);
    this.viseeK = lerp(this.viseeK, this.visee ? 1 : 0, Math.min(1, dt * 12));
    const f = new THREE.Vector3(Math.sin(this.camYaw) * Math.cos(this.camPitch), Math.sin(this.camPitch), Math.cos(this.camYaw) * Math.cos(this.camPitch));
    const droite = new THREE.Vector3(-Math.cos(this.camYaw), 0, Math.sin(this.camYaw));
    const centre = this.perso.rag ? this.perso.centreRag().add(new THREE.Vector3(0, .6, 0)) : this.pos.clone().add(new THREE.Vector3(0, 1.55 - (this.glisseT > 0 ? .5 : 0), 0));
    const dist = lerp(this.camDist, 1.6, this.viseeK), epaule = lerp(.55, .65, this.viseeK);
    const voulu = centre.clone().addScaledVector(f, -dist).addScaledVector(droite, epaule).add(new THREE.Vector3(0, .15, 0));
    // la caméra ne traverse pas les murs
    const dir = voulu.clone().sub(centre), L = dir.length(); dir.normalize();
    const h = rayon(centre, dir, L + .2, groupes(G.JOUEUR, (1 << G.DECOR) | (1 << G.OBJET)));
    const d = h ? Math.max(.4, h.t - .25) : L;
    this._camD = Math.min(d, this._camD == null ? d : this._camD + dt * 6);
    camera.position.copy(centre).addScaledVector(dir, this._camD);
    camera.lookAt(camera.position.clone().add(f));
    camera.fov = lerp(62, 48, this.viseeK) + (this.dashT > 0 ? 6 : 0) + clamp(this.vh - 9, 0, 10) * .6; camera.updateProjectionMatrix();
    // tremblement
    if (this.secousse > 0) { this.secousse = Math.max(0, this.secousse - dt * 2); const k = this.secousse * .08; camera.position.add(new THREE.Vector3((Math.random() - .5) * k, (Math.random() - .5) * k, (Math.random() - .5) * k)); }
    // point visé : rayon depuis la caméra
    const o = camera.position.clone(), fd = f.clone();
    const hv = rayon(o.clone().addScaledVector(fd, this._camD + .3), fd, 300, groupes(G.JOUEUR, TOUT & ~((1 << G.JOUEUR))), this.col);
    this.cible.copy(hv ? hv.p : o.clone().addScaledVector(fd, 300));
    this.cibleHit = hv;
    this.dirVisee.copy(fd);
  }
  secouer(k) { this.secousse = Math.min(1.5, (this.secousse || 0) + k); }

  /* ---------- déplacements ---------- */
  maj(dt, enJeu) {
    for (const k in this.bonus) { this.bonus[k] -= dt; if (this.bonus[k] <= 0) delete this.bonus[k]; }
    if (this.mortT > 0) { this.mortT -= dt; this.perso.maj(dt); this.majCamera(dt); if (this.mortT <= 0) this.reapparaitre(); return; }
    if (this.ragT > 0) {
      this.ragT -= dt; this.perso.maj(dt); this.majCamera(dt);
      if (this.ragT <= 0 && this.perso.vitesseRag() < 2.5) {
        const c = this.perso.centreRag(); this.perso.relever(Math.max(0, c.y - .9));
        this.pos.copy(this.perso.group.position); this.corps.setTranslation({ x: this.pos.x, y: this.pos.y + DEMI + RAYON + .1, z: this.pos.z }, true);
        this.col.setEnabled(true); this.v.set(0, 0, 0);
      } else if (this.ragT <= 0) this.ragT = .2;
      return;
    }
    // régénération
    this.mana = Math.min(this.manaMax, this.mana + dt * 7 * (this.bonus.reacteur ? 4 : 1));
    if (this.bonus.ascension) { this.mana = this.manaMax; this.vie = Math.min(this.vieMax, this.vie + dt * 20); if (Math.random() < dt * 30) V.particule({ p: this.pos.clone().add(new THREE.Vector3((Math.random() - .5) * 1.5, Math.random() * 2, (Math.random() - .5) * 1.5)), v: new THREE.Vector3(0, 2, 0), vie: .8, t0: .15, t1: 0, c0: new THREE.Color(0xfff0b0).multiplyScalar(3), cell: 0 }); }
    if (this.bonus.invisible) this.cache = .2;
    if (this.bonus.regen) this.soigner(dt * 5);
    if (this.bonus.frenesie) this.vie = Math.max(1, this.vie - dt * 2.5);
    if (this.st.immobilise > 0 || this.st.etourdi > 0) enJeu = false;
    if (this.dashs < this.dashMax) { this.dashRecharge += dt; if (this.dashRecharge > 1.4) { this.dashRecharge = 0; this.dashs++; } }
    this.majCamera(dt);

    const eau = profondeurEau(this.pos), nage = eau > 1.15, gueue = eau > .2;
    const av = (enJeu && tient('KeyW') ? 1 : 0) - (enJeu && tient('KeyS') ? 1 : 0), lat = (enJeu && tient('KeyD') ? 1 : 0) - (enJeu && tient('KeyA') ? 1 : 0);
    const f = new THREE.Vector3(Math.sin(this.camYaw), 0, Math.cos(this.camYaw)), dr = new THREE.Vector3(-f.z, 0, f.x);
    const veut = new THREE.Vector3().addScaledVector(f, av).addScaledVector(dr, lat); if (veut.lengthSq() > 1) veut.normalize();
    const sprint = enJeu && tient('ShiftLeft') && av > 0 && this.endu > 1 && !this.visee;
    if (sprint && this.vh > 3) this.endu = Math.max(0, this.endu - dt * 16); else this.endu = Math.min(this.enduMax, this.endu + dt * 24);
    let vmax = (sprint ? 8.6 : 5.4) * (this.bonus.vol ? 1.6 : 1); if (this.visee) vmax = 3.4; if (gueue) vmax *= nage ? .55 : .62; if (this.bonus.vitesse) vmax *= 1.7; if (this.bonus.peau) vmax *= .7; if (this.incante) vmax *= .4; if (this.bonus.epuise) vmax *= .55;

    // saut (avec mémoire courte et temps de grâce)
    if (enJeu && appui('Space')) this.sautBuf = .14; else this.sautBuf -= dt;
    this.solT = this.sol ? .12 : this.solT - dt;

    // dash
    if (enJeu && appui('KeyQ') && this.dashs > 0 && this.dashT <= 0 && !this.bonus.epuise && !this.incante) {
      this.dashs--; this.dashT = .17;
      this.dashDir.copy(veut.lengthSq() > .01 ? veut : f).normalize();
      this.v.x = this.dashDir.x * 24; this.v.z = this.dashDir.z * 24; this.v.y = Math.max(this.v.y, 1.2);
      sSouffle(this.pos, 1.4, .3, .4);
      for (let i = 0; i < 14; i++) V.particule({ p: this.pos.clone().add(new THREE.Vector3(0, .5 + Math.random(), 0)), v: this.dashDir.clone().multiplyScalar(-4).add(V.R3(1)), vie: .35, t0: .35, t1: 0, c0: new THREE.Color(0x9fd8ff).multiplyScalar(2), cell: 0 });
      this.perso.jouer('roulade', 2.2);
    }
    // glissade / écrasement
    const ctrl = enJeu && appui('ControlLeft');
    if (ctrl && this.sol && this.vh > 5.5 && this.glisseT <= 0) { this.glisseT = .9; const b = new THREE.Vector3(this.v.x, 0, this.v.z).normalize(); this.v.x += b.x * 3; this.v.z += b.z * 3; sSouffle(this.pos, .6, .5, .25); }
    if (ctrl && !this.sol && !this.ecrase && !nage && !this.bonus.vol) { this.ecrase = true; this.v.set(this.v.x * .2, -32, this.v.z * .2); this.hauteurDebut = this.pos.y; }
    if (this.glisseT > 0) { this.glisseT -= dt; if (!tient('ControlLeft') && this.glisseT < .6) this.glisseT = Math.min(this.glisseT, .1); }

    // accélération
    const glisse = this.glisseT > 0 && this.sol;
    if (this.dashT > 0) { this.dashT -= dt; if (this.dashT <= 0) { const h = new THREE.Vector3(this.v.x, 0, this.v.z); if (h.length() > 11) h.setLength(11); this.v.x = h.x; this.v.z = h.z; } }
    else if (glisse) { const fr = 1.6; this.v.x -= this.v.x * fr * dt; this.v.z -= this.v.z * fr * dt; }
    else {
      const acc = this.sol ? (this.vh > vmax + .5 ? 18 : 60) : (nage ? 20 : 14);
      const cible = veut.clone().multiplyScalar(vmax);
      const dvx = cible.x - this.v.x, dvz = cible.z - this.v.z, dl = Math.hypot(dvx, dvz);
      if (dl > 0) { const m = Math.min(dl, acc * dt); this.v.x += dvx / dl * m; this.v.z += dvz / dl * m; }
    }

    // course murale
    this.majMur(dt, f, veut, enJeu);

    // gravité
    if (this.dashT > 0) this.v.y = Math.max(this.v.y - GRAV * .2 * dt, 0);
    else if (this.mur) this.v.y = Math.max(this.v.y - GRAV * .25 * dt, -1.5);
    else if (nage) { this.v.y += (tient('Space') ? 6 : -1.5) * dt * 3; this.v.y *= 1 - dt * 3; }
    else if (this.bonus.vol) { const voulu = (enJeu && tient('Space') ? 9 : 0) - (enJeu && tient('ControlLeft') ? 9 : 0); this.v.y += (voulu - this.v.y) * Math.min(1, dt * 4); if (Math.random() < dt * 20) V.particule({ p: this.pos.clone(), v: new THREE.Vector3(0, -2, 0), vie: .5, t0: .3, t1: 0, c0: new THREE.Color(0xc0b0ff).multiplyScalar(2), cell: 0 }); }
    else if (this.bonus.planer && this.v.y < 0 && tient('Space')) this.v.y = Math.max(this.v.y - GRAV * .15 * dt, -2);
    else this.v.y -= GRAV * dt;

    // sauts
    if (this.sautBuf > 0) {
      if (glisse) { this.v.y = SAUT * .95; const h = new THREE.Vector3(this.v.x, 0, this.v.z).multiplyScalar(1.12); this.v.x = h.x; this.v.z = h.z; this.glisseT = 0; this.sautBuf = 0; this.sol = false; this.solT = 0; }
      else if (this.rebondT > 0) { this.v.y = SAUT * (1 + clamp(this.hauteurChute / 6, 0, 1)); this.rebondT = 0; this.sautBuf = 0; this.sol = false; this.solT = 0; V.onde(this.pos.clone().add(new THREE.Vector3(0, .05, 0)), 0x9fd8ff, 3, .35); }
      else if (this.solT > 0 && !nage) { this.v.y = SAUT * (this.bonus.exo ? 1.5 : 1); this.sautBuf = 0; this.sol = false; this.solT = 0; this.sautsMuraux = 0; }
      else if (this.mur) { const n = this.mur.n; this.v.set(n.x * 8 + f.x * 4, SAUT * .95, n.z * 8 + f.z * 4); this.mur = null; this.murT = 0; this.sautBuf = 0; this.sautsMuraux++; this.murInterdit = .25; sSouffle(this.pos, 1, .2, .3); }
      else if (!this.sol && this.sautsMuraux < 3) {
        const n = this.murProche();
        if (n) { this.v.set(n.x * 7.5, SAUT * .9, n.z * 7.5); this.sautsMuraux++; this.sautBuf = 0; sSouffle(this.pos, 1, .2, .3); }
        else if (this.sautsAir < this.sautsAirMax + (this.bonus.plume ? 1 : 0)) { this.v.y = SAUT * .9; this.sautsAir++; this.sautBuf = 0; V.onde(this.pos.clone(), 0xcfe9ff, 2, .3); }
      }
    }

    // déplacement physique
    const voulu = this.v.clone().multiplyScalar(dt);
    this.kcc.computeColliderMovement(this.col, voulu, R.QueryFilterFlags.EXCLUDE_SENSORS, groupes(G.JOUEUR, TOUT & ~((1 << G.RAGDOLL) | (1 << G.JOUEUR))));
    const m = this.kcc.computedMovement();
    const t = this.corps.translation();
    const n = { x: t.x + m.x, y: t.y + m.y, z: t.z + m.z };
    this.corps.setNextKinematicTranslation(n);
    const auSol = this.kcc.computedGrounded();
    if (voulu.y > 0 && m.y < voulu.y * .5) this.v.y = Math.min(this.v.y, 0);
    if (dt > 0) { if (Math.abs(m.x) < Math.abs(voulu.x) * .5) this.v.x *= .5; if (Math.abs(m.z) < Math.abs(voulu.z) * .5) this.v.z *= .5; }
    // atterrissage
    if (auSol && !this.sol) {
      const vy = this.vyPrec || 0;
      if (this.ecrase) {
        this.ecrase = false; this.hauteurChute = Math.max(0, (this.hauteurDebut || 0) - n.y + 2); this.rebondT = .3;
        const c = new THREE.Vector3(n.x, n.y - DEMI - RAYON, n.z);
        souffle(c, 4.5, 9, { leve: 1 }); this.onEcrase?.(c, 4.5);
        V.onde(c.clone().add(new THREE.Vector3(0, .05, 0)), 0xbfe0ff, 6, .5); V.etincelles(c, 16, 0xd8d0c0, 6); sTerre(c, .8); this.secouer(.6);
        for (let i = 0; i < 20; i++) V.fumee(c.clone().add(V.R3(1.5)).setY(c.y + .2), .6, 0x8a7a68);
      } else if (vy < -16) { const deg = (-vy - 16) * 3; if (!this.bonus.vol) this.degats(deg); sImpact(this.pos, 1, .5); }
      if (vy < -9) { const c = new THREE.Vector3(n.x, n.y - DEMI - RAYON + .05, n.z); for (let i = 0; i < 10; i++) { const a = i / 10 * 6.28; V.particule({ p: c, v: new THREE.Vector3(Math.cos(a) * 3, .4, Math.sin(a) * 3), vie: .7, t0: .25, t1: .7, c0: new THREE.Color(0x8a7a68), a0: .4, cell: 1, add: false, frein: 3 }); } }
      this.sautsAir = 0; this.sautsMuraux = 0;
    }
    if (this.rebondT > 0) this.rebondT -= dt;
    this.sol = auSol;
    if (this.sol && this.v.y < 0) this.v.y = -1;
    this.vyPrec = this.v.y;
    this.pos.set(n.x, n.y - DEMI - RAYON, n.z);
    if (this.pos.y < -30) { this.degats(999); }

    // orientation du personnage : vers la visée quand on vise ou qu'on agit, sinon vers la marche
    const agit = this.visee || this.perso.act || this.attaqueT > 0;
    let yawVoulu = this.yaw;
    if (agit) yawVoulu = this.camYaw; else if (this.vh > .5 && !this.mur) yawVoulu = Math.atan2(this.v.x, this.v.z);
    if (this.mur) yawVoulu = Math.atan2(this.mur.d.x, this.mur.d.z);
    this.yaw += Math.atan2(Math.sin(yawVoulu - this.yaw), Math.cos(yawVoulu - this.yaw)) * Math.min(1, dt * (agit ? 20 : 12));
    if (this.attaqueT > 0) this.attaqueT -= dt;
    this.perso.group.position.copy(this.pos); this.perso.group.rotation.y = this.yaw;
    this.perso.group.visible = !(this._camD < .5);
    const echelleVoulue = (this.perso.look.height || 1) * this.perso.h.scale * (this.bonus.mutant ? 1.35 : 1);
    this.perso.group.scale.setScalar(lerp(this.perso.group.scale.x, echelleVoulue, Math.min(1, dt * 4)));
    const mj = this.perso.h.mat, transp = !!this.bonus.invisible; if (mj.transparent !== transp) { mj.transparent = transp; mj.opacity = transp ? .2 : 1; mj.needsUpdate = true; }
    this.perso.maj(dt, { vitesse: this.sol ? this.vh : 0, air: !this.sol && !nage && !this.mur, glisse, nage, visee: this.visee, tangage: this.camPitch });
    if (this.mur) this.perso.piv.rotation.z = this.mur.cote * .35;
    // traînée en courant vite
    if (this.vh > 10 && Math.random() < .5) V.particule({ p: this.pos.clone().add(new THREE.Vector3(0, .3 + Math.random() * 1.2, 0)), v: new THREE.Vector3(), vie: .3, t0: .2, t1: 0, c0: new THREE.Color(0x9fd8ff), a0: .4, cell: 0 });
    suivreOmbre(this.pos);
  }

  /* mur proche (pour le saut mural) : normale du mur le plus proche */
  murProche() {
    const o = this.pos.clone().add(new THREE.Vector3(0, 1, 0));
    let best = null;
    for (let i = 0; i < 8; i++) {
      const a = i / 8 * Math.PI * 2, d = new THREE.Vector3(Math.sin(a), 0, Math.cos(a));
      const h = rayon(o, d, .85, groupes(G.JOUEUR, 1 << G.DECOR));
      if (h && Math.abs(h.n.y) < .3 && (!best || h.t < best.t)) best = h;
    }
    return best ? best.n.clone().setY(0).normalize() : null;
  }
  majMur(dt, f, veut, enJeu) {
    if (this.murInterdit > 0) { this.murInterdit -= dt; this.mur = null; return; }
    if (this.sol || !enJeu || this.vh < 4.5 || veut.lengthSq() < .1) { this.mur = null; this.murT = 0; return; }
    const o = this.pos.clone().add(new THREE.Vector3(0, 1, 0)), vh = new THREE.Vector3(this.v.x, 0, this.v.z).normalize();
    const gauche = new THREE.Vector3(vh.z, 0, -vh.x);
    for (const cote of [1, -1]) {
      const d = gauche.clone().multiplyScalar(cote);
      const h = rayon(o, d, .9, groupes(G.JOUEUR, 1 << G.DECOR));
      if (h && Math.abs(h.n.y) < .2) {
        if (!this.mur) { this.murT = 1.4; this.v.y = Math.max(this.v.y, 2.5); }
        const n = h.n.clone().setY(0).normalize(), le = vh.clone().sub(n.clone().multiplyScalar(vh.dot(n))).normalize();
        this.mur = { n, d: le, cote: -cote };
        this.murT -= dt;
        if (this.murT <= 0) { this.mur = null; this.murInterdit = .4; }
        const sp = Math.max(this.vh, 7); this.v.x = le.x * sp - n.x * 2; this.v.z = le.z * sp - n.z * 2;
        if (Math.random() < .3) V.particule({ p: h.p.clone(), v: n.clone().multiplyScalar(1.5), vie: .4, t0: .25, t1: 0, c0: new THREE.Color(0xd8d0c0), a0: .5, cell: 1, add: false });
        return;
      }
    }
    this.mur = null;
  }
}
