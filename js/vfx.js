/* vfx.js — effets visuels : particules (feu, fumée, étincelles, magie), lumières dynamiques,
   ondes de choc, rayons, traces au sol. Tout passe par deux grands lots de particules instanciées
   (additif pour ce qui brille, normal pour ce qui fume) : quelques appels de dessin seulement. */
import * as THREE from '../vendor/three.module.min.js';

let scene = null, camera = null;
const MAX = 6000;

/* ---------- atlas de textures (dessiné au lancement) : 0 lueur, 1 fumée, 2 étincelle, 3 flocon/cristal ---------- */
function atlas() {
  const S = 128, c = document.createElement('canvas'); c.width = S * 4; c.height = S;
  const x = c.getContext('2d');
  // lueur douce
  let g = x.createRadialGradient(S / 2, S / 2, 0, S / 2, S / 2, S / 2);
  g.addColorStop(0, 'rgba(255,255,255,1)'); g.addColorStop(.25, 'rgba(255,255,255,.65)'); g.addColorStop(1, 'rgba(255,255,255,0)');
  x.fillStyle = g; x.fillRect(0, 0, S, S);
  // fumée : plusieurs bouffées
  for (let i = 0; i < 26; i++) {
    const a = Math.random() * 6.28, r = Math.random() * S * .22, cx = S + S / 2 + Math.cos(a) * r, cy = S / 2 + Math.sin(a) * r, rr = S * (.14 + Math.random() * .16);
    g = x.createRadialGradient(cx, cy, 0, cx, cy, rr);
    g.addColorStop(0, 'rgba(255,255,255,.22)'); g.addColorStop(1, 'rgba(255,255,255,0)');
    x.fillStyle = g; x.beginPath(); x.arc(cx, cy, rr, 0, 6.28); x.fill();
  }
  // étincelle : point très dur
  g = x.createRadialGradient(S * 2.5, S / 2, 0, S * 2.5, S / 2, S * .22);
  g.addColorStop(0, 'rgba(255,255,255,1)'); g.addColorStop(.35, 'rgba(255,255,255,.9)'); g.addColorStop(1, 'rgba(255,255,255,0)');
  x.fillStyle = g; x.fillRect(S * 2, 0, S, S);
  // cristal / flocon : étoile à 6 branches
  x.save(); x.translate(S * 3.5, S / 2); x.strokeStyle = 'rgba(255,255,255,.95)'; x.lineWidth = 6; x.lineCap = 'round';
  for (let i = 0; i < 6; i++) { x.rotate(Math.PI / 3); x.beginPath(); x.moveTo(0, 0); x.lineTo(0, S * .42); x.moveTo(0, S * .25); x.lineTo(S * .1, S * .34); x.moveTo(0, S * .25); x.lineTo(-S * .1, S * .34); x.stroke(); }
  x.restore();
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace;
  return t;
}

const VS = `
attribute vec3 iPos; attribute vec4 iCol; attribute vec3 iData; // taille, rotation, cellule
varying vec4 vCol; varying vec2 vUv;
void main(){
  vCol=iCol;
  float c=iData.z; vUv=vec2((uv.x+c)/4.,uv.y);
  vec4 mv=modelViewMatrix*vec4(iPos,1.);
  float s=sin(iData.y),co=cos(iData.y);
  vec2 p=vec2(position.x*co-position.y*s,position.x*s+position.y*co)*iData.x;
  mv.xy+=p;
  gl_Position=projectionMatrix*mv;
}`;
const FS = `
uniform sampler2D map; varying vec4 vCol; varying vec2 vUv;
void main(){ vec4 t=texture2D(map,vUv); gl_FragColor=vec4(vCol.rgb*t.rgb, vCol.a*t.a); if(gl_FragColor.a<.003) discard; }`;

class Lot {
  constructor(tex, additif) {
    const g = new THREE.InstancedBufferGeometry();
    const q = new THREE.PlaneGeometry(1, 1);
    g.index = q.index; g.attributes.position = q.attributes.position; g.attributes.uv = q.attributes.uv;
    this.pos = new Float32Array(MAX * 3); this.col = new Float32Array(MAX * 4); this.dat = new Float32Array(MAX * 3);
    g.setAttribute('iPos', new THREE.InstancedBufferAttribute(this.pos, 3).setUsage(THREE.DynamicDrawUsage));
    g.setAttribute('iCol', new THREE.InstancedBufferAttribute(this.col, 4).setUsage(THREE.DynamicDrawUsage));
    g.setAttribute('iData', new THREE.InstancedBufferAttribute(this.dat, 3).setUsage(THREE.DynamicDrawUsage));
    g.instanceCount = 0;
    const m = new THREE.ShaderMaterial({
      vertexShader: VS, fragmentShader: FS, uniforms: { map: { value: tex } }, transparent: true, depthWrite: false,
      blending: additif ? THREE.AdditiveBlending : THREE.NormalBlending,
    });
    this.mesh = new THREE.Mesh(g, m); this.mesh.frustumCulled = false; this.mesh.renderOrder = additif ? 11 : 10;
    this.g = g; this.p = [];
  }
}
let lotA, lotN;

/* ---------- particules ---------- */
/* o : {p:Vector3, v:Vector3, vie, t0 (taille début), t1 (taille fin), c0, c1 (Color), a0, a1 (opacité), cell, grav, frein, rot, vrot, add} */
export function particule(o) {
  const L = o.add === false ? lotN : lotA;
  if (L.p.length >= MAX) L.p.shift();
  L.p.push({
    p: o.p.clone(), v: o.v ? o.v.clone() : new THREE.Vector3(), age: 0, vie: o.vie ?? 1,
    t0: o.t0 ?? .4, t1: o.t1 ?? o.t0 ?? .4, c0: o.c0 || new THREE.Color(1, 1, 1), c1: o.c1 || o.c0 || new THREE.Color(1, 1, 1),
    a0: o.a0 ?? 1, a1: o.a1 ?? 0, cell: o.cell ?? 0, grav: o.grav ?? 0, frein: o.frein ?? 0,
    rot: o.rot ?? Math.random() * 6.28, vrot: o.vrot ?? 0, mont: o.mont ?? 0,
  });
}
const _c = new THREE.Color();
function majLot(L, dt) {
  let n = 0;
  const P = L.p;
  for (let i = P.length - 1; i >= 0; i--) {
    const q = P[i]; q.age += dt;
    if (q.age >= q.vie) { P[i] = P[P.length - 1]; P.pop(); continue; }
  }
  for (const q of P) {
    const k = q.age / q.vie;
    q.v.y += (q.grav + q.mont) * dt;
    if (q.frein) q.v.multiplyScalar(Math.max(0, 1 - q.frein * dt));
    q.p.addScaledVector(q.v, dt); q.rot += q.vrot * dt;
    _c.copy(q.c0).lerp(q.c1, k);
    const a = q.a0 + (q.a1 - q.a0) * k, s = q.t0 + (q.t1 - q.t0) * k;
    L.pos[n * 3] = q.p.x; L.pos[n * 3 + 1] = q.p.y; L.pos[n * 3 + 2] = q.p.z;
    L.col[n * 4] = _c.r; L.col[n * 4 + 1] = _c.g; L.col[n * 4 + 2] = _c.b; L.col[n * 4 + 3] = a * Math.min(1, q.age * 30);
    L.dat[n * 3] = s; L.dat[n * 3 + 1] = q.rot; L.dat[n * 3 + 2] = q.cell;
    n++;
  }
  L.g.instanceCount = n;
  for (const k of ['iPos', 'iCol', 'iData']) { const at = L.g.attributes[k]; at.needsUpdate = true; at.clearUpdateRanges?.(); at.addUpdateRange?.(0, n * at.itemSize); }
}

/* ---------- lumières dynamiques : un petit lot de PointLight attribué aux sources les plus fortes ---------- */
const NL = 8;
let feux = [];
const sources = [];
export function lumiere(p, couleur, intensite, portee, duree = 0) {
  const s = { p: p.clone ? p.clone() : p, couleur: new THREE.Color(couleur), i: intensite, portee, duree, age: 0, suivre: null };
  sources.push(s);
  return s;
}
export function eteindre(s) { const i = sources.indexOf(s); if (i >= 0) sources.splice(i, 1); }
function majLumieres(dt) {
  for (let i = sources.length - 1; i >= 0; i--) {
    const s = sources[i]; s.age += dt;
    if (s.suivre) s.p.copy(s.suivre);
    if (s.duree && s.age >= s.duree) sources.splice(i, 1);
  }
  const cp = camera.position;
  const tri = sources.map(s => [s, (s.duree ? s.i * (1 - s.age / s.duree) : s.i) / (1 + s.p.distanceTo(cp) * .05)]).sort((a, b) => b[1] - a[1]);
  for (let i = 0; i < NL; i++) {
    const L = feux[i], e = tri[i];
    if (!e) { L.intensity = 0; continue; }
    const s = e[0], k = s.duree ? Math.pow(1 - s.age / s.duree, 1.5) : 1;
    L.position.copy(s.p); L.color.copy(s.couleur); L.intensity = s.i * k * (s.vacille ? .8 + Math.random() * .4 : 1); L.distance = s.portee;
  }
}

/* ---------- objets à durée de vie (anneaux, rayons, marques au sol) ---------- */
const objets = [];
export function ephemere(obj, duree, maj) { scene.add(obj); objets.push({ obj, duree, age: 0, maj }); return obj; }
function majObjets(dt) {
  for (let i = objets.length - 1; i >= 0; i--) {
    const o = objets[i]; o.age += dt;
    const k = Math.min(1, o.age / o.duree);
    if (o.maj) o.maj(o.obj, k, dt);
    if (o.age >= o.duree) { scene.remove(o.obj); o.obj.traverse?.(m => { m.geometry?.dispose(); }); objets.splice(i, 1); }
  }
}

/* onde de choc : anneau qui s'élargit au sol ou en l'air */
let texAnneau = null;
function anneauTex() {
  if (texAnneau) return texAnneau;
  const S = 256, c = document.createElement('canvas'); c.width = c.height = S; const x = c.getContext('2d');
  const g = x.createRadialGradient(S / 2, S / 2, S * .3, S / 2, S / 2, S / 2);
  g.addColorStop(0, 'rgba(255,255,255,0)'); g.addColorStop(.75, 'rgba(255,255,255,.9)'); g.addColorStop(1, 'rgba(255,255,255,0)');
  x.fillStyle = g; x.fillRect(0, 0, S, S);
  texAnneau = new THREE.CanvasTexture(c); return texAnneau;
}
export function onde(p, couleur, rayonFin, duree = .45, horizontal = true) {
  const m = new THREE.Mesh(new THREE.PlaneGeometry(2, 2), new THREE.MeshBasicMaterial({ map: anneauTex(), color: couleur, transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, toneMapped: false }));
  m.position.copy(p); if (horizontal) m.rotation.x = -Math.PI / 2; else m.lookAt(camera.position);
  m.renderOrder = 12;
  ephemere(m, duree, (o, k) => { const s = .2 + rayonFin * (1 - Math.pow(1 - k, 3)); o.scale.setScalar(s); o.material.opacity = (1 - k) * 1.2; });
}

/* cercle runique (sous les pieds au lancement d'un sort puissant, ou devant la main) */
let texCercle = null;
function cercleTex() {
  if (texCercle) return texCercle;
  const S = 512, c = document.createElement('canvas'); c.width = c.height = S; const x = c.getContext('2d');
  x.translate(S / 2, S / 2); x.strokeStyle = '#fff'; x.lineCap = 'round';
  x.lineWidth = 6; x.beginPath(); x.arc(0, 0, S * .47, 0, 6.28); x.stroke();
  x.lineWidth = 3; x.beginPath(); x.arc(0, 0, S * .4, 0, 6.28); x.stroke(); x.beginPath(); x.arc(0, 0, S * .22, 0, 6.28); x.stroke();
  for (let i = 0; i < 32; i++) { x.save(); x.rotate(i / 32 * 6.28); x.translate(0, -S * .435); x.lineWidth = 3; x.beginPath(); const k = i % 4; x.moveTo(-6, -8); x.lineTo(k * 3 - 4, 8); x.lineTo(6, -8); if (k % 2) { x.moveTo(0, -10); x.lineTo(0, 10); } x.stroke(); x.restore(); }
  x.lineWidth = 3; x.beginPath(); for (let i = 0; i <= 5; i++) { const a = i / 5 * 6.28 * 2 - Math.PI / 2; const px = Math.cos(a) * S * .4, py = Math.sin(a) * S * .4; i ? x.lineTo(px, py) : x.moveTo(px, py); } x.stroke();
  texCercle = new THREE.CanvasTexture(c); return texCercle;
}
export function cercle(p, couleur, r, duree = 1, sol = true) {
  const m = new THREE.Mesh(new THREE.PlaneGeometry(2 * r, 2 * r), new THREE.MeshBasicMaterial({ map: cercleTex(), color: new THREE.Color(couleur).multiplyScalar(2.5), transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, toneMapped: false, side: THREE.DoubleSide }));
  m.position.copy(p); if (sol) m.rotation.x = -Math.PI / 2; else m.lookAt(camera.position);
  m.renderOrder = 12;
  ephemere(m, duree, (o, k) => { o.material.opacity = Math.min(1, k * 6) * (1 - k) * 1.4; o.scale.setScalar(.6 + Math.min(1, k * 3) * .4); if (sol) o.rotation.z += .03; else o.rotateZ(.05); });
}
/* colonne de lumière qui monte (sorts de très haut niveau) */
export function colonne(p, couleur, niv) {
  const m = new THREE.Mesh(new THREE.CylinderGeometry(.6, 1.2, 30, 24, 1, true), new THREE.MeshBasicMaterial({ color: new THREE.Color(couleur).multiplyScalar(3), transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, toneMapped: false, side: THREE.DoubleSide }));
  m.position.copy(p).setY(p.y + 15);
  ephemere(m, .9, (o, k) => { o.material.opacity = (1 - k) * .7; o.scale.set(1 + k * niv * .2, 1, 1 + k * niv * .2); });
  lumiere(p.clone().setY(p.y + 2), couleur, 40 + niv * 10, 16, .6);
}
/* traînée de lame : ruban entre la base et la pointe de l'arme sur les dernières images */
export class Trainee {
  constructor(couleur, n = 14) {
    this.n = n; this.pts = []; this.g = new THREE.BufferGeometry();
    this.pos = new Float32Array(n * 2 * 3); this.al = new Float32Array(n * 2);
    this.g.setAttribute('position', new THREE.BufferAttribute(this.pos, 3)); this.g.setAttribute('a', new THREE.BufferAttribute(this.al, 1));
    const idx = []; for (let i = 0; i < n - 1; i++) { const a = i * 2; idx.push(a, a + 1, a + 2, a + 1, a + 3, a + 2); } this.g.setIndex(idx);
    this.m = new THREE.Mesh(this.g, new THREE.ShaderMaterial({ transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide, uniforms: { c: { value: new THREE.Color(couleur) } },
      vertexShader: 'attribute float a; varying float v; void main(){ v = a; gl_Position = projectionMatrix*modelViewMatrix*vec4(position,1.); }',
      fragmentShader: 'uniform vec3 c; varying float v; void main(){ gl_FragColor = vec4(c*2.*v, v); }' }));
    this.m.frustumCulled = false; this.m.renderOrder = 13; scene.add(this.m);
  }
  couleur(c) { this.m.material.uniforms.c.value.set(c); }
  maj(base, pointe, actif) {
    if (actif) this.pts.unshift([base.clone(), pointe.clone()]); else this.pts.unshift(this.pts[0] || [base.clone(), pointe.clone()]);
    if (this.pts.length > this.n) this.pts.length = this.n;
    for (let i = 0; i < this.n; i++) {
      const q = this.pts[Math.min(i, this.pts.length - 1)];
      q[0].toArray(this.pos, i * 6); q[1].toArray(this.pos, i * 6 + 3);
      const a = actif ? (1 - i / this.n) * .9 : 0; this.al[i * 2] = a * .2; this.al[i * 2 + 1] = a;
    }
    this.g.attributes.position.needsUpdate = true; this.g.attributes.a.needsUpdate = true;
  }
}

/* marque au sol (brûlure, gel, flaque) qui s'estompe lentement */
const texMarque = {};
function marqueTex(type) {
  if (texMarque[type]) return texMarque[type];
  const S = 256, c = document.createElement('canvas'); c.width = c.height = S; const x = c.getContext('2d');
  for (let i = 0; i < 40; i++) {
    const a = Math.random() * 6.28, r = Math.random() * S * .25, cx = S / 2 + Math.cos(a) * r, cy = S / 2 + Math.sin(a) * r, rr = S * (.08 + Math.random() * .16);
    const g = x.createRadialGradient(cx, cy, 0, cx, cy, rr);
    const col = type === 'brule' ? '10,8,6' : type === 'gel' ? '220,240,255' : type === 'eau' ? '40,60,80' : type === 'poison' ? '60,140,40' : '20,10,30';
    g.addColorStop(0, `rgba(${col},${type === 'eau' ? .25 : .45})`); g.addColorStop(1, `rgba(${col},0)`);
    x.fillStyle = g; x.beginPath(); x.arc(cx, cy, rr, 0, 6.28); x.fill();
  }
  return texMarque[type] = new THREE.CanvasTexture(c);
}
export function marque(p, r, type, duree = 30) {
  const m = new THREE.Mesh(new THREE.PlaneGeometry(r * 2, r * 2), new THREE.MeshBasicMaterial({ map: marqueTex(type), transparent: true, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -2 }));
  m.rotation.x = -Math.PI / 2; m.rotation.z = Math.random() * 6.28; m.position.set(p.x, p.y + .02, p.z); m.renderOrder = 2;
  ephemere(m, duree, (o, k) => { o.material.opacity = k < .8 ? 1 : (1 - k) / .2; });
}

/* rayon lumineux entre deux points (foudre, laser, plasma) */
export function rayonVisuel(a, b, couleur, largeur = .12, duree = .12, zigzag = 0) {
  const pts = [];
  const n = zigzag ? 14 : 2;
  for (let i = 0; i <= n - 1; i++) {
    const t = i / (n - 1), p = a.clone().lerp(b, t);
    if (zigzag && i > 0 && i < n - 1) p.add(new THREE.Vector3((Math.random() - .5) * zigzag, (Math.random() - .5) * zigzag, (Math.random() - .5) * zigzag));
    pts.push(p);
  }
  const grp = new THREE.Group();
  const mat = new THREE.MeshBasicMaterial({ color: couleur, transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, toneMapped: false });
  const coeur = new THREE.MeshBasicMaterial({ color: 0xffffff, transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, toneMapped: false });
  for (let i = 0; i < pts.length - 1; i++) {
    const p0 = pts[i], p1 = pts[i + 1], L = p0.distanceTo(p1);
    for (const [m, w] of [[mat, largeur], [coeur, largeur * .35]]) {
      const c = new THREE.Mesh(new THREE.CylinderGeometry(w, w, L, 6, 1, true), m);
      c.position.copy(p0).lerp(p1, .5); c.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), p1.clone().sub(p0).normalize());
      grp.add(c);
    }
  }
  grp.renderOrder = 12;
  ephemere(grp, duree, (o, k) => { mat.opacity = 1 - k; coeur.opacity = 1 - k; });
  return grp;
}

/* ---------- recettes de particules ---------- */
const C = (h) => new THREE.Color(h);
const rnd = (s) => (Math.random() - .5) * 2 * s;
export const R3 = (s) => new THREE.Vector3(rnd(s), rnd(s), rnd(s));

export function flamme(p, k = 1, couleur = null) {
  particule({ p: p.clone().add(R3(.15 * k)), v: new THREE.Vector3(rnd(.3), 1.2 + Math.random() * 1.4, rnd(.3)).multiplyScalar(k), vie: .45 + Math.random() * .35,
    t0: .45 * k, t1: .1 * k, c0: couleur ? C(couleur).multiplyScalar(3) : C(0xffc05a).multiplyScalar(3), c1: C(0xff3a08), a0: .9, a1: 0, cell: 0 });
  if (Math.random() < .35) particule({ p: p.clone().add(new THREE.Vector3(0, .6 * k, 0)), v: new THREE.Vector3(rnd(.3), 1 + Math.random(), rnd(.3)), vie: 1.6 + Math.random(),
    t0: .5 * k, t1: 1.6 * k, c0: C(0x2a2522), c1: C(0x403a36), a0: .45, a1: 0, cell: 1, add: false, vrot: rnd(1) });
  if (Math.random() < .2) particule({ p: p.clone(), v: new THREE.Vector3(rnd(1.5), 2 + Math.random() * 3, rnd(1.5)), vie: .8, t0: .06, t1: .02, c0: C(0xffb040).multiplyScalar(4), cell: 2, grav: -2 });
}
export function fumee(p, k = 1, couleur = 0x3a3634) {
  particule({ p: p.clone().add(R3(.3 * k)), v: new THREE.Vector3(rnd(.4), .6 + Math.random() * .8, rnd(.4)), vie: 2 + Math.random() * 1.5, t0: .6 * k, t1: 2.4 * k,
    c0: C(couleur), c1: C(couleur).multiplyScalar(1.4), a0: .5, a1: 0, cell: 1, add: false, vrot: rnd(.8), frein: .3 });
}
export function etincelles(p, n, couleur = 0xffc060, vitesse = 6) {
  for (let i = 0; i < n; i++) particule({ p, v: R3(1).normalize().multiplyScalar(vitesse * (.3 + Math.random())), vie: .3 + Math.random() * .5, t0: .09, t1: .02,
    c0: C(couleur).multiplyScalar(4), c1: C(couleur), cell: 2, grav: -9, frein: 1.5 });
}
/* explosion : boule de feu, fumée, étincelles, onde de choc, lumière */
export function explosionVisuelle(p, r, couleur = 0xff7a1a, fumeeOk = true) {
  const n = Math.min(90, 20 + r * 14);
  for (let i = 0; i < n; i++) {
    const d = R3(1).normalize();
    particule({ p: p.clone().addScaledVector(d, Math.random() * r * .3), v: d.multiplyScalar(r * (1.5 + Math.random() * 2.5)), vie: .35 + Math.random() * .4,
      t0: r * .45, t1: r * .15, c0: C(0xfff0c0).multiplyScalar(4), c1: C(couleur), a0: 1, a1: 0, cell: 0, frein: 4 });
  }
  if (fumeeOk) for (let i = 0; i < n * .5; i++) {
    const d = R3(1).normalize(); d.y = Math.abs(d.y);
    particule({ p: p.clone().addScaledVector(d, r * .3), v: d.multiplyScalar(r * (.4 + Math.random())), vie: 2.5 + Math.random() * 2, t0: r * .4, t1: r * 1.1,
      c0: C(0x2b2724), c1: C(0x5a5550), a0: .65, a1: 0, cell: 1, add: false, frein: 1.4, mont: .5, vrot: rnd(.6) });
  }
  etincelles(p, Math.min(60, 10 + r * 8), 0xffb84a, r * 3);
  const fb = new THREE.Mesh(new THREE.IcosahedronGeometry(1, 3), new THREE.MeshBasicMaterial({ color: new THREE.Color(0xffc070).multiplyScalar(4), transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, toneMapped: false }));
  fb.position.copy(p); ephemere(fb, .45, (o, k) => { o.scale.setScalar(r * (.3 + .9 * Math.sqrt(k))); o.material.opacity = (1 - k) * (1 - k); o.material.color.setRGB(4, 2.4 - k * 1.8, 1.2 - k * 1.1); });
  onde(new THREE.Vector3(p.x, Math.max(.05, p.y - r * .3), p.z), couleur, r * 2.2, .5);
  lumiere(p, couleur, r * 30, r * 9, .6);
}
/* gerbe magique colorée (impact de sort) */
export function gerbe(p, couleur, n = 24, vitesse = 5, taille = .25) {
  const c = C(couleur);
  for (let i = 0; i < n; i++) particule({ p, v: R3(1).normalize().multiplyScalar(vitesse * (.3 + Math.random())), vie: .4 + Math.random() * .5, t0: taille, t1: 0,
    c0: c.clone().multiplyScalar(3), c1: c, cell: 0, frein: 3 });
}
export function flocons(p, n, r = 1) {
  for (let i = 0; i < n; i++) particule({ p: p.clone().add(R3(r)), v: R3(1).multiplyScalar(1.5), vie: .8 + Math.random() * .8, t0: .14, t1: .05,
    c0: C(0xdff6ff).multiplyScalar(2), c1: C(0x9ad8ff), cell: 3, grav: -1.5, vrot: rnd(3), frein: 1 });
}
export function gouttes(p, n, v, couleur = 0x7fc4ff) {
  for (let i = 0; i < n; i++) particule({ p: p.clone().add(R3(.1)), v: v.clone().add(R3(1.5)), vie: .6 + Math.random() * .5, t0: .12, t1: .05,
    c0: C(couleur).multiplyScalar(1.6), c1: C(couleur), a0: .8, a1: 0, cell: 0, grav: -9.8 });
}

/* ---------- initialisation et mise à jour ---------- */
export function initVfx(sc, cam) {
  scene = sc; camera = cam;
  const t = atlas();
  lotA = new Lot(t, true); lotN = new Lot(t, false);
  scene.add(lotN.mesh, lotA.mesh);
  for (let i = 0; i < NL; i++) { const L = new THREE.PointLight(0xffffff, 0, 10, 2); L.castShadow = false; scene.add(L); feux.push(L); }
}
export function majVfx(dt) {
  majLot(lotA, dt); majLot(lotN, dt); majLumieres(dt); majObjets(dt);
}
export const compteParticules = () => lotA.p.length + lotN.p.length;
