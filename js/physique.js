/* physique.js — monde physique (Rapier) et matériaux réalistes.
   Chaque objet dynamique est une « entité » : un corps rigide, un maillage, un matériau (bois, métal, verre, pierre…)
   et un état (en feu, mouillé, gelé, électrisé). Les sorts agissent sur ces états et sur les corps. */
import * as THREE from '../vendor/three.module.min.js';
import RAPIER from '../vendor/rapier/rapier.mjs';

export let R = null, world = null;
export const ents = [];              // entités dynamiques (objets du décor)
const byCollider = new Map();        // handle du collider → entité ou personnage
export const GRAVITE = -9.81;

/* groupes de collision : 0 décor, 1 joueur, 2 ennemis, 3 ragdolls, 4 objets, 5 projectiles */
export const G = { DECOR: 0, JOUEUR: 1, ENNEMI: 2, RAGDOLL: 3, OBJET: 4 };
export const groupes = (membre, filtres) => ((1 << membre) << 16) | filtres;
export const TOUT = 0xffff;

/* matériaux : densité (kg/m³, creux pour le métal), inflammabilité, conductivité, résistance (points de vie),
   fragile (se brise net), friction, rebond */
export const MATS = {
  bois:   { dens: 550, inflam: 1, cond: 0, pv: 90, friction: .7, rebond: .15, couleur: 0x9a6b3f },
  metal:  { dens: 900, inflam: 0, cond: 1, pv: 600, friction: .45, rebond: .1, couleur: 0x8a9099 },
  baril:  { dens: 300, inflam: 0, cond: 1, pv: 45, friction: .5, rebond: .1, explosif: true, couleur: 0xb3261e },
  verre:  { dens: 2500, inflam: 0, cond: 0, pv: 12, friction: .3, rebond: .05, fragile: true, couleur: 0xbfe6ff },
  pierre: { dens: 2300, inflam: 0, cond: 0, pv: 400, friction: .8, rebond: .05, couleur: 0x8c877d },
  voiture:{ dens: 180, inflam: 0, cond: 1, pv: 800, friction: .6, rebond: .05, couleur: 0x444444 },
  glace:  { dens: 900, inflam: 0, cond: 0, pv: 40, friction: .03, rebond: .05, fragile: true, couleur: 0xbfeaff },
};

export async function initPhysique() {
  await RAPIER.init();
  R = RAPIER;
  world = new R.World({ x: 0, y: GRAVITE, z: 0 });
  world.timestep = 1 / 60;
  return world;
}

export function enregistrer(collider, cible) { byCollider.set(collider.handle, cible); }
export function cibleDe(collider) { return collider ? byCollider.get(collider.handle) : null; }
export function oublier(collider) { if (collider) byCollider.delete(collider.handle); }

/* ---------- décor fixe ---------- */
export function solFixe(forme, pos, rot = null, opts = {}) {
  const b = world.createRigidBody(R.RigidBodyDesc.fixed().setTranslation(pos.x, pos.y, pos.z));
  if (rot) b.setRotation(rot, false);
  const c = world.createCollider(forme.setFriction(opts.friction ?? .8).setCollisionGroups(groupes(G.DECOR, TOUT)), b);
  if (opts.cible) enregistrer(c, opts.cible);
  return { b, c };
}
export const boite = (hx, hy, hz) => R.ColliderDesc.cuboid(hx, hy, hz);

/* ---------- objets dynamiques ---------- */
/* forme : {t:'boite',hx,hy,hz} | {t:'cyl',h,r} | {t:'boule',r} ; mesh : Object3D déjà placé dans la scène */
export function objet(mesh, forme, matNom, pos, opts = {}) {
  const M = MATS[matNom];
  const desc = R.RigidBodyDesc.dynamic().setTranslation(pos.x, pos.y, pos.z)
    .setLinearDamping(.05).setAngularDamping(.25).setCcdEnabled(!!opts.ccd);
  if (opts.rot) desc.setRotation(opts.rot);
  const b = world.createRigidBody(desc);
  let cd;
  if (forme.t === 'boite') cd = R.ColliderDesc.cuboid(forme.hx, forme.hy, forme.hz);
  else if (forme.t === 'cyl') cd = R.ColliderDesc.cylinder(forme.h, forme.r);
  else cd = R.ColliderDesc.ball(forme.r);
  cd.setDensity(opts.dens ?? M.dens).setFriction(M.friction).setRestitution(M.rebond)
    .setCollisionGroups(groupes(G.OBJET, TOUT)).setActiveEvents(R.ActiveEvents.CONTACT_FORCE_EVENTS)
    .setContactForceEventThreshold(opts.seuil ?? 600);
  const c = world.createCollider(cd, b);
  const e = {
    b, c, mesh, mat: matNom, M, forme, pv: opts.pv ?? M.pv, pvMax: opts.pv ?? M.pv,
    feu: 0, carburant: M.inflam ? (opts.carburant ?? 18) : 0, mouille: 0, gel: 0, elec: 0,
    teinte: null, morceaux: opts.morceaux, nom: opts.nom || matNom, mort: false,
  };
  enregistrer(c, e);
  ents.push(e);
  return e;
}

export function retirer(e) {
  if (e.mort) return;
  e.mort = true;
  oublier(e.c);
  world.removeRigidBody(e.b);
  e.mesh.parent?.remove(e.mesh);
  const i = ents.indexOf(e); if (i >= 0) ents.splice(i, 1);
}

/* copie les positions physiques vers les maillages */
const _q = new THREE.Quaternion();
export function synchroniser() {
  for (const e of ents) {
    if (e.b.isSleeping()) continue;
    const t = e.b.translation(), r = e.b.rotation();
    e.mesh.position.set(t.x, t.y, t.z);
    e.mesh.quaternion.set(r.x, r.y, r.z, r.w);
    if (t.y < -40) retirer(e);
  }
}

/* ---------- requêtes ---------- */
const _ray = { o: null, d: null };
export function rayon(o, d, max, filtre = TOUT, exclure = null) {
  if (filtre === TOUT) filtre = 0xffffffff;   // requête : membre de tous les groupes
  const ray = new R.Ray(o, d);
  const hit = world.castRayAndGetNormal(ray, max, true, undefined, filtre, exclure || undefined, exclure?.parent?.() || undefined);
  if (!hit) return null;
  const p = ray.pointAt(hit.timeOfImpact);
  return { t: hit.timeOfImpact, p: new THREE.Vector3(p.x, p.y, p.z), n: new THREE.Vector3(hit.normal.x, hit.normal.y, hit.normal.z), c: hit.collider, cible: cibleDe(hit.collider) };
}

/* tous les colliders dans une sphère */
export function dansSphere(centre, r, cb) {
  const s = new R.Ball(r);
  world.intersectionsWithShape(centre, { x: 0, y: 0, z: 0, w: 1 }, s, c => { cb(c, cibleDe(c)); return true; });
}

/* ---------- forces ---------- */
/* impulsion radiale (explosion, souffle) : décroît avec la distance, plafonnée selon la masse */
export function souffle(centre, rayonM, force, opts = {}) {
  // on collecte d'abord les corps (Rapier n'accepte pas de modifier le monde pendant une requête), puis on pousse
  const corps = new Map();
  dansSphere(centre, rayonM, (c) => { const b = c.parent(); if (b && b.isDynamic()) corps.set(b.handle, b); });
  for (const b of corps.values()) {
    const t = b.translation();
    const d = new THREE.Vector3(t.x - centre.x, t.y - centre.y + (opts.leve ?? .6), t.z - centre.z);
    const dist = Math.max(.3, d.length());
    const k = Math.pow(Math.max(0, 1 - dist / rayonM), 1.3);
    if (k <= 0) continue;
    d.normalize();
    const m = b.mass();
    const imp = Math.min(force * k * m, force * 40 * k);   // les objets très lourds bougent moins
    b.applyImpulse({ x: d.x * imp, y: d.y * imp, z: d.z * imp }, true);
    b.applyTorqueImpulse({ x: (Math.random() - .5) * imp * .3, y: (Math.random() - .5) * imp * .3, z: (Math.random() - .5) * imp * .3 }, true);
  }
}

/* impulsion dirigée sur un corps */
export function pousser(b, dir, imp) {
  if (!b.isDynamic()) return;
  b.applyImpulse({ x: dir.x * imp, y: dir.y * imp, z: dir.z * imp }, true);
}

export const vec = (o) => new THREE.Vector3(o.x, o.y, o.z);
