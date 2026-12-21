/* scene.js — rendu (lueur des sorts, ciel du soir, ombres) et l'arène d'entraînement :
   cercle runique au centre, zone de casse (caisses, barils, vitres, piliers, voitures), bassin, prairie inflammable,
   stand de tir, murs pour courir dessus, tour et plateformes. */
import * as THREE from '../vendor/three.module.min.js';
import { EffectComposer } from '../vendor/addons/postprocessing/EffectComposer.js';
import { RenderPass } from '../vendor/addons/postprocessing/RenderPass.js';
import { UnrealBloomPass } from '../vendor/addons/postprocessing/UnrealBloomPass.js';
import { OutputPass } from '../vendor/addons/postprocessing/OutputPass.js';
import { ShaderPass } from '../vendor/addons/postprocessing/ShaderPass.js';
import { R, solFixe, boite, objet, MATS, enregistrer } from './physique.js';
import { carModel } from './carmodel.js';
import { rng } from './util.js';

export let renderer, scene, camera, composer, soleil, bloom;
/* ---------- « impact frames » façon anime : sur un coup très fort, 2 images en encre noir et blanc puis rouge et noir,
   avec des lignes de vitesse qui partent du point d'impact ---------- */
let passeImpact = null;
const IMPACT = {
  uniforms: { tDiffuse: { value: null }, k: { value: 0 }, mode: { value: 0 }, lignes: { value: 0 }, c: { value: new THREE.Vector2(.5, .5) }, px: { value: new THREE.Vector2(1 / 1600, 1 / 900) }, asp: { value: 1 }, graine: { value: 0 } },
  vertexShader: 'varying vec2 vUv; void main(){ vUv = uv; gl_Position = projectionMatrix*modelViewMatrix*vec4(position,1.); }',
  fragmentShader: `uniform sampler2D tDiffuse; uniform float k, mode, lignes, asp, graine; uniform vec2 c, px; varying vec2 vUv;
    float h(float x){ return fract(sin(x*127.1+graine*31.7)*43758.5453); }
    float L(vec2 u){ vec3 q = texture2D(tDiffuse, u).rgb; q = q/(1.+q); return dot(q, vec3(.3,.59,.11)); }
    void main(){
      vec3 col = texture2D(tDiffuse, vUv).rgb;
      float l = L(vUv);
      // contours (Sobel) : le trait d'encre
      float gx = L(vUv+vec2(px.x,0.))-L(vUv-vec2(px.x,0.)), gy = L(vUv+vec2(0.,px.y))-L(vUv-vec2(0.,px.y));
      float gx2 = L(vUv+vec2(px.x*2.,0.))-L(vUv-vec2(px.x*2.,0.)), gy2 = L(vUv+vec2(0.,px.y*2.))-L(vUv-vec2(0.,px.y*2.));
      float bord = smoothstep(.04, .12, length(vec2(gx,gy)) + .5*length(vec2(gx2,gy2)));
      float g = clamp((l - .22) * 3.2 + .5, 0., 1.);       // contraste très poussé
      vec2 d = (vUv - c) * vec2(asp, 1.); float r = length(d), a = atan(d.y, d.x);
      vec3 cadre;
      if (mode < .5) cadre = vec3(1.55) * (1. - g) * (1. - bord);                       // négatif noir et blanc, traits noirs
      else cadre = mix(vec3(.02,0.,0.), vec3(2.4,.12,.05), step(.5, g)) + bord * vec3(1.8); // rouge et noir, traits blancs
      vec3 o = mix(col, cadre, k);
      float trait = step(.82, h(floor(a * 140.) + 3.)) * smoothstep(.12, .5, r) * (.6 + .4 * h(floor(a * 140.) + 7.));
      o = mix(o, (mode < .5 && k > .5) ? vec3(0.) : vec3(1.8), trait * lignes);
      gl_FragColor = vec4(o, 1.);
    }` };
const IMP = { t: 0, force: 0, attente: 0 };
export function impactFrame(p, force = 1) {
  if (IMP.attente > 0 && force < 2) return;
  const v = p.clone().project(camera); if (v.z > 1) return;
  IMP.t = 0; IMP.force = force; IMP.attente = force >= 2 ? .3 : .55;
  passeImpact.uniforms.c.value.set(v.x * .5 + .5, v.y * .5 + .5); passeImpact.uniforms.graine.value = Math.random() * 100;
}
/* déroulé : image 1 encre, image 2 rouge, puis lignes de vitesse qui s'estompent */
export function majImpact(dt) {
  if (!passeImpact) return;
  IMP.attente -= dt;
  if (IMP.force <= 0) { passeImpact.enabled = false; return; }
  IMP.t += dt; const u = passeImpact.uniforms, f = IMP.force, d1 = .045 * Math.min(2, f), d2 = d1 * 2, fin = d2 + .28;
  passeImpact.enabled = true; u.asp.value = innerWidth / innerHeight; u.px.value.set(1.5 / innerWidth, 1.5 / innerHeight);
  if (IMP.t < d1) { u.k.value = 1; u.mode.value = 0; u.lignes.value = 1; }
  else if (IMP.t < d2) { u.k.value = 1; u.mode.value = 1; u.lignes.value = 1; }
  else if (IMP.t < fin) { u.k.value = 0; u.lignes.value = 1 - (IMP.t - d2) / .28; }
  else { IMP.force = 0; passeImpact.enabled = false; }
}
export const ARENE = { taille: 70, eau: null, prairie: null, cellules: null, statiques: [], spawnJoueur: new THREE.Vector3(0, 1, 8), mannequins: [], spawnsEnnemis: [] };

/* ---------- rendu ---------- */
export function initRendu(canvas) {
  renderer = new THREE.WebGLRenderer({ canvas, antialias: true, powerPreference: 'high-performance' });
  renderer.setPixelRatio(Math.min(devicePixelRatio, 1.5));
  renderer.setSize(innerWidth, innerHeight);
  renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFSoftShadowMap;
  renderer.toneMapping = THREE.ACESFilmicToneMapping; renderer.toneMappingExposure = .8;
  scene = new THREE.Scene();
  scene.fog = new THREE.FogExp2(0x6a5a68, .0022);
  camera = new THREE.PerspectiveCamera(62, innerWidth / innerHeight, .08, 900);

  const dir = new THREE.Vector3().setFromSphericalCoords(1, THREE.MathUtils.degToRad(80), THREE.MathUtils.degToRad(215));
  const sky = ciel(dir); scene.add(sky);
  scene.add(new THREE.HemisphereLight(0x9fb4d8, 0x4a3a30, 1.1));
  soleil = new THREE.DirectionalLight(0xffc38a, 4.2);
  soleil.position.copy(dir).multiplyScalar(80); soleil.castShadow = true;
  const sc = soleil.shadow; sc.mapSize.set(2048, 2048); sc.camera.left = sc.camera.bottom = -45; sc.camera.right = sc.camera.top = 45; sc.camera.far = 220; sc.bias = -.0004; sc.normalBias = .03;
  scene.add(soleil, soleil.target);
  soleil.userData.dir = dir;

  // reflets doux : carte d'environnement tirée du ciel
  const pm = new THREE.PMREMGenerator(renderer);
  const envScene = new THREE.Scene(); envScene.add(ciel(dir));
  scene.environment = pm.fromScene(envScene, .02).texture; scene.environmentIntensity = .6;

  composer = new EffectComposer(renderer);
  composer.addPass(new RenderPass(scene, camera));
  bloom = new UnrealBloomPass(new THREE.Vector2(innerWidth, innerHeight), .75, .5, 1.05);
  composer.addPass(bloom);
  passeImpact = new ShaderPass(IMPACT); passeImpact.enabled = false; composer.addPass(passeImpact);
  composer.addPass(new OutputPass());
  addEventListener('resize', redim);
  return { renderer, scene, camera };
}
export function redim() {
  camera.aspect = innerWidth / innerHeight; camera.updateProjectionMatrix();
  renderer.setSize(innerWidth, innerHeight); composer.setSize(innerWidth, innerHeight);
}
/* ciel du crépuscule : dégradé maîtrisé (pas de soleil aveuglant qui ferait tout briller) */
function ciel(dir) {
  const m = new THREE.ShaderMaterial({
    side: THREE.BackSide, depthWrite: false, fog: false,
    uniforms: { uSol: { value: dir.clone() } },
    vertexShader: `varying vec3 vD; void main(){ vD = normalize(position); vec4 p = projectionMatrix*modelViewMatrix*vec4(position,1.); gl_Position = p.xyww; }`,
    fragmentShader: `varying vec3 vD; uniform vec3 uSol;
      void main(){
        float h = vD.y; float s = max(0., dot(normalize(vD), normalize(uSol)));
        vec3 zen = vec3(.10,.10,.26), mil = vec3(.42,.30,.46), hor = vec3(1.05,.62,.42), bas = vec3(.18,.13,.16);
        vec3 c = h > 0. ? mix(mix(hor, mil, smoothstep(0., .18, h)), zen, smoothstep(.15, .7, h)) : mix(hor*.6, bas, smoothstep(0., -.15, h));
        c += vec3(1., .55, .3) * pow(s, 8.) * .35 * smoothstep(-.1, .2, h + .1);
        c += vec3(1., .8, .55) * pow(s, 300.) * 1.0;
        gl_FragColor = vec4(c, 1.);
      }`,
  });
  const s = new THREE.Mesh(new THREE.SphereGeometry(500, 32, 16), m); s.frustumCulled = false; s.renderOrder = -1;
  return s;
}
/* l'ombre du soleil suit le joueur */
export function suivreOmbre(p) {
  const d = soleil.userData.dir;
  soleil.target.position.set(p.x, 0, p.z); soleil.position.set(p.x + d.x * 80, d.y * 80, p.z + d.z * 80);
}

/* ---------- textures dessinées ---------- */
function tex(w, h, dessin, rep = 1, srgb = true) {
  const c = document.createElement('canvas'); c.width = w; c.height = h; dessin(c.getContext('2d'), w, h);
  const t = new THREE.CanvasTexture(c); t.wrapS = t.wrapT = THREE.RepeatWrapping; t.repeat.set(rep, rep); t.anisotropy = 8;
  if (srgb) t.colorSpace = THREE.SRGBColorSpace; return t;
}
function grain(x, w, h, base, n, var_, r = rng(7)) {
  x.fillStyle = base; x.fillRect(0, 0, w, h);
  for (let i = 0; i < n; i++) { const v = (r() - .5) * var_; x.fillStyle = `rgba(${v > 0 ? 255 : 0},${v > 0 ? 255 : 0},${v > 0 ? 255 : 0},${Math.abs(v)})`; const s = 1 + r() * 3; x.fillRect(r() * w, r() * h, s, s); }
}
const T = {};
function textures() {
  T.dalles = tex(512, 512, (x, w, h) => {
    const r = rng(3); grain(x, w, h, '#7d756b', 9000, .14, r);
    const n = 4, s = w / n;
    for (let i = 0; i < n; i++) for (let j = 0; j < n; j++) {
      const v = (r() - .5) * 26; x.fillStyle = `rgba(${120 + v},${112 + v},${100 + v},.55)`; x.fillRect(i * s + 3, j * s + 3, s - 6, s - 6);
    }
    x.strokeStyle = 'rgba(30,26,22,.45)'; x.lineWidth = 4; for (let i = 0; i <= n; i++) { x.beginPath(); x.moveTo(i * s, 0); x.lineTo(i * s, h); x.stroke(); x.beginPath(); x.moveTo(0, i * s); x.lineTo(w, i * s); x.stroke(); }
  }, 1);
  T.terre = tex(512, 512, (x, w, h) => {
    const r = rng(11); grain(x, w, h, '#6b5a45', 14000, .2, r);
    for (let i = 0; i < 70; i++) { x.fillStyle = `rgba(${60 + r() * 50},${70 + r() * 50},${40 + r() * 20},.25)`; x.beginPath(); x.arc(r() * w, r() * h, 6 + r() * 30, 0, 6.28); x.fill(); }
  }, 1);
  T.herbe = tex(512, 512, (x, w, h) => {
    const r = rng(5); grain(x, w, h, '#4e6a2c', 16000, .22, r);
    for (let i = 0; i < 1600; i++) { x.strokeStyle = `rgba(${70 + r() * 60},${110 + r() * 60},${30 + r() * 30},.6)`; x.lineWidth = 1.5; const a = r() * w, b = r() * h; x.beginPath(); x.moveTo(a, b); x.lineTo(a + (r() - .5) * 6, b - 8 - r() * 8); x.stroke(); }
  }, 1);
  T.planches = tex(256, 256, (x, w, h) => {
    const r = rng(9); x.fillStyle = '#8a5f37'; x.fillRect(0, 0, w, h);
    for (let i = 0; i < 4; i++) {
      const y = i * h / 4, v = (r() - .5) * 30; x.fillStyle = `rgb(${140 + v},${98 + v * .8},${58 + v * .5})`; x.fillRect(0, y + 2, w, h / 4 - 4);
      for (let k = 0; k < 40; k++) { x.strokeStyle = `rgba(60,35,15,${.1 + r() * .2})`; x.beginPath(); const yy = y + 4 + r() * (h / 4 - 8); x.moveTo(0, yy); x.bezierCurveTo(w * .3, yy + (r() - .5) * 6, w * .6, yy + (r() - .5) * 6, w, yy); x.stroke(); }
    }
    x.strokeStyle = '#4a3018'; x.lineWidth = 10; x.strokeRect(5, 5, w - 10, h - 10); x.beginPath(); x.moveTo(10, 10); x.lineTo(w - 10, h - 10); x.stroke();
  }, 1);
  T.mur = tex(512, 512, (x, w, h) => {
    const r = rng(13); grain(x, w, h, '#8f857a', 9000, .16, r);
    const bh = h / 8;
    for (let j = 0; j < 8; j++) {
      const dec = j % 2 ? w / 6 : 0;
      for (let i = -1; i < 4; i++) { const v = (r() - .5) * 28; x.fillStyle = `rgba(${150 + v},${140 + v},${126 + v},.6)`; x.fillRect(dec + i * w / 3 + 3, j * bh + 3, w / 3 - 6, bh - 6); }
    }
  }, 1);
  T.rune = tex(1024, 1024, (x, w, h) => {
    x.clearRect(0, 0, w, h); x.translate(w / 2, h / 2); x.strokeStyle = 'rgba(160,200,255,.95)'; x.lineWidth = 6;
    for (const r of [480, 440, 300]) { x.beginPath(); x.arc(0, 0, r, 0, 6.28); x.stroke(); }
    const rr = rng(21);
    for (let i = 0; i < 24; i++) {
      x.save(); x.rotate(i / 24 * 6.28); x.translate(0, -460); x.lineWidth = 4;
      x.beginPath(); x.moveTo(-10, -12); x.lineTo(rr() * 20 - 10, 8); x.lineTo(10, -12); x.moveTo(0, -14); x.lineTo(0, 14); x.stroke(); x.restore();
    }
    x.lineWidth = 5; x.beginPath(); for (let i = 0; i <= 6; i++) { const a = i / 6 * 6.28 * 2 + .2; const px = Math.cos(a) * 300, py = Math.sin(a) * 300; i ? x.lineTo(px, py) : x.moveTo(px, py); } x.stroke();
  }, 1);
}

/* ---------- construction de l'arène ---------- */
const M = {};
function materiaux() {
  textures();
  M.dalles = new THREE.MeshStandardMaterial({ map: T.dalles, roughness: .85 });
  M.terre = new THREE.MeshStandardMaterial({ map: T.terre, roughness: .95 });
  M.herbe = new THREE.MeshStandardMaterial({ map: T.herbe, roughness: .95 });
  M.mur = new THREE.MeshStandardMaterial({ map: T.mur, roughness: .9 });
  M.bois = new THREE.MeshStandardMaterial({ map: T.planches, roughness: .8 });
  M.metal = new THREE.MeshStandardMaterial({ color: 0x6f7882, roughness: .45, metalness: .8 });
  M.baril = new THREE.MeshStandardMaterial({ color: 0xa8231a, roughness: .5, metalness: .5 });
  M.bande = new THREE.MeshStandardMaterial({ color: 0xf2c12e, roughness: .5, metalness: .3 });
  M.verre = new THREE.MeshPhysicalMaterial({ color: 0xcfeeff, roughness: .03, metalness: 0, transparent: true, opacity: .28, envMapIntensity: 1.5 });
  M.pierre = new THREE.MeshStandardMaterial({ color: 0x9a9286, roughness: .85 });
  M.rune = new THREE.MeshBasicMaterial({ map: T.rune, color: 0x7fb6ff, transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, toneMapped: false, opacity: .55 });
  M.eau = new THREE.MeshPhysicalMaterial({ color: 0x1d4a5c, roughness: .05, metalness: 0, transparent: true, opacity: .78, envMapIntensity: 1.4 });
  M.tronc = new THREE.MeshStandardMaterial({ color: 0x4a3524, roughness: .95 });
  M.feuilles = new THREE.MeshStandardMaterial({ color: 0x3d5a24, roughness: .9 });
  M.poteau = new THREE.MeshStandardMaterial({ color: 0x5a4a3a, roughness: .9 });
}
export const MAT = M;

function plan(w, d, mat, x, y, z, rep) {
  const g = new THREE.PlaneGeometry(w, d); g.rotateX(-Math.PI / 2);
  const uv = g.attributes.uv; for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i) * w / rep, uv.getY(i) * d / rep);
  const m = new THREE.Mesh(g, mat); m.position.set(x, y, z); m.receiveShadow = true; scene.add(m); return m;
}
/* bloc fixe (mur, marche, plateforme) avec collision */
export function bloc(w, h, d, x, y, z, mat = M.mur, rotY = 0) {
  const g = new THREE.BoxGeometry(w, h, d);
  const uv = g.attributes.uv, n = g.attributes.normal;
  for (let i = 0; i < uv.count; i++) { const ax = Math.abs(n.getX(i)), ay = Math.abs(n.getY(i)); const su = ax > .5 ? d : w, sv = ay > .5 ? d : h; uv.setXY(i, uv.getX(i) * su / 4, uv.getY(i) * sv / 4); }
  const m = new THREE.Mesh(g, mat); m.position.set(x, y, z); m.rotation.y = rotY; m.castShadow = m.receiveShadow = true; scene.add(m);
  const q = new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0, 1, 0), rotY);
  solFixe(boite(w / 2, h / 2, d / 2), { x, y, z }, { x: q.x, y: q.y, z: q.z, w: q.w });
  return m;
}

/* objets dynamiques */
export function caisse(x, y, z, s = 1) {
  const m = new THREE.Mesh(new THREE.BoxGeometry(s, s, s), M.bois); m.castShadow = m.receiveShadow = true; scene.add(m);
  return objet(m, { t: 'boite', hx: s / 2, hy: s / 2, hz: s / 2 }, 'bois', { x, y, z }, { nom: 'Caisse', dens: 70 });
}
export function baril(x, y, z, explosif = true) {
  const g = new THREE.Group();
  const corps = new THREE.Mesh(new THREE.CylinderGeometry(.33, .33, .95, 20), explosif ? M.baril : M.metal); corps.castShadow = corps.receiveShadow = true; g.add(corps);
  for (const yy of [-.3, .3]) { const b = new THREE.Mesh(new THREE.CylinderGeometry(.34, .34, .06, 20), explosif ? M.bande : M.metal); b.position.y = yy; g.add(b); }
  scene.add(g);
  return objet(g, { t: 'cyl', h: .475, r: .33 }, explosif ? 'baril' : 'metal', { x, y, z }, { nom: explosif ? 'Baril explosif' : 'Baril' });
}
export function vitre(x, y, z, rotY = 0) {
  const g = new THREE.Group();
  const v = new THREE.Mesh(new THREE.BoxGeometry(2, 2, .05), M.verre); g.add(v);
  const cadre = M.metal;
  for (const [w, h, px, py] of [[2.1, .08, 0, 1], [2.1, .08, 0, -1], [.08, 2.1, 1, 0], [.08, 2.1, -1, 0]]) { const b = new THREE.Mesh(new THREE.BoxGeometry(w, h, .09), cadre); b.position.set(px, py, 0); b.castShadow = true; g.add(b); }
  scene.add(g);
  const q = new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0, 1, 0), rotY);
  return objet(g, { t: 'boite', hx: 1.05, hy: 1.05, hz: .05 }, 'verre', { x, y, z }, { rot: { x: q.x, y: q.y, z: q.z, w: q.w }, nom: 'Vitre', seuil: 80, dens: 700 });
}
export function pilier(x, y, z) {
  const m = new THREE.Mesh(new THREE.CylinderGeometry(.45, .55, 3.6, 16), M.pierre); m.castShadow = m.receiveShadow = true; scene.add(m);
  return objet(m, { t: 'cyl', h: 1.8, r: .5 }, 'pierre', { x, y, z }, { nom: 'Pilier' });
}
export function voiture(slug, x, z, rotY, couleur) {
  const c = carModel(slug), D = c.dims;
  const mesh = new THREE.Mesh(c.inst.geo, c.inst.mats); mesh.castShadow = mesh.receiveShadow = true;
  if (couleur != null) { const p = c.inst.mats.find(m => m === c.paint); if (p) { const pm = p.clone(); pm.color = new THREE.Color(couleur); mesh.material = c.inst.mats.map(m => m === c.paint ? pm : m); } }
  const g = new THREE.Group(); mesh.position.y = -D.h / 2; g.add(mesh); scene.add(g);
  const q = new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0, 1, 0), rotY);
  return objet(g, { t: 'boite', hx: D.w / 2, hy: D.h / 2, hz: D.l / 2 }, 'voiture', { x, y: D.h / 2 + .05, z }, { rot: { x: q.x, y: q.y, z: q.z, w: q.w }, nom: 'Voiture', seuil: 3000 });
}

/* arbre inflammable (fixe) */
export function arbre(x, z, r) {
  const g = new THREE.Group();
  const h = 3.5 + r() * 2;
  const t = new THREE.Mesh(new THREE.CylinderGeometry(.16, .28, h, 8), M.tronc); t.position.y = h / 2; t.castShadow = true; g.add(t);
  const fm = M.feuilles.clone();
  for (let i = 0; i < 5; i++) {
    const f = new THREE.Mesh(new THREE.IcosahedronGeometry(1 + r() * .7, 1), fm);
    f.position.set((r() - .5) * 1.6, h - .2 + r() * 1.4, (r() - .5) * 1.6); f.castShadow = true; g.add(f);
  }
  g.position.set(x, 0, z); scene.add(g);
  solFixe(R.ColliderDesc.cylinder(h / 2, .3), { x, y: h / 2, z });
  ARENE.statiques.push({ p: new THREE.Vector3(x, h * .8, z), r: 1.8, feu: 0, carburant: 40, inflam: 1, mat: fm, brule: 0, obj: g, nom: 'Arbre' });
}

/* prairie : grille de cellules d'herbe haute qui peuvent brûler et propager le feu */
function prairie(x0, z0, w, d) {
  const N = 2, nx = w / N, nz = d / N;
  ARENE.prairie = { x0, z0, w, d, N, nx, nz };
  const cell = new Array(nx * nz).fill(0).map(() => ({ etat: 0, feu: 0, t: 0 }));
  ARENE.cellules = cell;
  // brins d'herbe instanciés
  const g = new THREE.PlaneGeometry(.08, .7, 1, 3); g.translate(0, .35, 0);
  const pos = g.attributes.position; for (let i = 0; i < pos.count; i++) { const y = pos.getY(i); pos.setX(i, pos.getX(i) * (1 - y / .75)); pos.setZ(i, (y / .7) ** 2 * .12); }
  const mat = new THREE.MeshStandardMaterial({ color: 0xffffff, roughness: .9, side: THREE.DoubleSide });
  const n = 9000, im = new THREE.InstancedMesh(g, mat, n); im.receiveShadow = true;
  const r = rng(42), m4 = new THREE.Matrix4(), q = new THREE.Quaternion(), s = new THREE.Vector3(), p = new THREE.Vector3(), col = new THREE.Color();
  const cellDe = new Int32Array(n);
  for (let i = 0; i < n; i++) {
    const px = x0 + r() * w, pz = z0 + r() * d;
    q.setFromEuler(new THREE.Euler((r() - .5) * .3, r() * 6.28, (r() - .5) * .3)); const k = .7 + r() * .8; s.set(k, k * (.8 + r() * .6), k);
    p.set(px, 0, pz); m4.compose(p, q, s); im.setMatrixAt(i, m4);
    col.setHSL(.2 + r() * .08, .45 + r() * .2, .22 + r() * .14); im.setColorAt(i, col);
    cellDe[i] = Math.min(nx - 1, Math.floor((px - x0) / N)) + Math.min(nz - 1, Math.floor((pz - z0) / N)) * nx;
  }
  im.userData.cellDe = cellDe; im.userData.base = im.instanceColor.array.slice(); im.userData.mat0 = [];
  for (let i = 0; i < n; i++) { im.getMatrixAt(i, m4); im.userData.mat0.push(m4.clone()); }
  scene.add(im);
  ARENE.prairie.im = im;
}

export function construireArene() {
  materiaux();
  const A = ARENE.taille, r = rng(99);
  // sol
  plan(A * 2 + 40, A * 2 + 40, M.terre, 0, 0, 0, 6);
  solFixe(boite(A + 20, .5, A + 20), { x: 0, y: -.5, z: 0 });
  const cercle = new THREE.Mesh(new THREE.CircleGeometry(13, 64).rotateX(-Math.PI / 2), M.dalles); cercle.position.y = .015; cercle.receiveShadow = true;
  const uv = cercle.geometry.attributes.uv; for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i) * 26 / 3, uv.getY(i) * 26 / 3); scene.add(cercle);
  const rune = new THREE.Mesh(new THREE.PlaneGeometry(24, 24).rotateX(-Math.PI / 2), M.rune); rune.position.y = .03; rune.renderOrder = 3; scene.add(rune);
  ARENE.rune = rune;
  plan(30, 26, M.herbe, -45, .01, -2, 4);

  // enceinte de pierre (on peut courir dessus)
  const H = 5;
  bloc(A * 2, H, 1.6, 0, H / 2, -A); bloc(A * 2, H, 1.6, 0, H / 2, A); bloc(1.6, H, A * 2, -A, H / 2, 0); bloc(1.6, H, A * 2, A, H / 2, 0);
  // rampes vers le chemin de ronde
  for (const [x, z, ry] of [[A - 9, -A + 3, 0], [-A + 9, A - 3, Math.PI]]) {
    const g = new THREE.BoxGeometry(3, .4, 12); const m = new THREE.Mesh(g, M.dalles); const ang = Math.atan2(H, 12);
    m.position.set(x, H / 2, z + (ry ? -6 : 6) * 0 ); m.rotation.set(ry ? ang : -ang, 0, 0); m.position.set(x, H / 2 - .1, z + (ry ? -5.5 : 5.5)); m.castShadow = m.receiveShadow = true; scene.add(m);
    const qq = new THREE.Quaternion().setFromEuler(m.rotation); solFixe(boite(1.5, .2, 6.1), m.position, { x: qq.x, y: qq.y, z: qq.z, w: qq.w });
  }

  // murs de parcours (course murale) et plateformes
  bloc(18, 4.5, .8, 22, 2.25, 16, M.mur);
  bloc(18, 4.5, .8, 22, 2.25, 22, M.mur);
  bloc(.8, 6, 14, 40, 3, -22, M.mur);
  bloc(6, .6, 6, 30, 3, 34, M.dalles); bloc(4, .6, 4, 36, 5.5, 40, M.dalles); bloc(6, 9, 6, 44, 4.5, 46, M.mur);
  bloc(5, 1.2, 3, 8, .6, 24, M.dalles); bloc(5, 2.4, 3, 13, 1.2, 26, M.dalles);
  // tour au nord-ouest
  bloc(8, 6, 8, -48, 3, -48, M.mur);
  for (let i = 0; i < 5; i++) bloc(2.6, .5, 2.2, -42.6, 1.2 * (i + 1) - .25, -39 - i * 2.2, M.dalles);

  // zone de casse (nord)
  for (let i = 0; i < 4; i++) for (let j = 0; j < 3; j++) for (let k = 0; k < 3 - j; k++) caisse(-14 + i * 4 + k * 1.05 + j * .52, .5 + j * 1.0, -26 + (i % 2) * 1.5);
  for (let i = 0; i < 8; i++) baril(-2 + (i % 4) * .8, .48, -30 + Math.floor(i / 4) * .8, i % 3 !== 2);
  for (let i = 0; i < 5; i++) vitre(6 + i * 2.6, 1.07, -22, 0);
  for (let i = 0; i < 4; i++) pilier(-26 + i * 4, 1.8, -38);
  voiture('realistic-modern-car', 14, -34, .4, 0x2a4f8a);
  voiture('yellow-taxi-cab', 22, -30, -1.1, null);
  voiture('blue-pickup-truck', 4, -40, 1.6, null);

  // bassin (est)
  const ex = 42, ez = -2, ew = 18, ed = 14, hb = 1.0;
  ARENE.eau = { x0: ex - ew / 2, x1: ex + ew / 2, z0: ez - ed / 2, z1: ez + ed / 2, y: .8, fond: 0 };
  bloc(ew + 1.2, hb, .6, ex, hb / 2, ez - ed / 2 - .3, M.dalles); bloc(ew + 1.2, hb, .6, ex, hb / 2, ez + ed / 2 + .3, M.dalles);
  bloc(.6, hb, ed, ex - ew / 2 - .3, hb / 2, ez, M.dalles); bloc(.6, hb, ed, ex + ew / 2 + .3, hb / 2, ez, M.dalles);
  bloc(2, .5, 1.2, ex - ew / 2 - 1.5, .25, ez, M.dalles);   // marche pour entrer dans le bassin
  const eau = plan(ew, ed, M.eau, ex, ARENE.eau.y, ez, 4); eau.renderOrder = 4; eau.receiveShadow = false; ARENE.eauMesh = eau;
  plan(ew, ed, new THREE.MeshStandardMaterial({ color: 0x1f2c2a, roughness: 1 }), ex, .02, ez, 4);

  // prairie (ouest)
  prairie(-60, -15, 30, 26);
  for (let i = 0; i < 7; i++) arbre(-58 + r() * 26, -13 + r() * 22, r);

  // stand de tir (sud) : mannequins sur poteaux
  for (let i = 0; i < 6; i++) {
    const x = -22 + i * 6, z = 34 + (i % 2) * 6;
    const p = new THREE.Mesh(new THREE.BoxGeometry(2, .15, 2), M.dalles); p.position.set(x, .08, z); p.receiveShadow = true; scene.add(p);
    ARENE.mannequins.push(new THREE.Vector3(x, 0, z));
  }
  ARENE.spawnsEnnemis.push(new THREE.Vector3(-30, 0, 30), new THREE.Vector3(30, 0, -10), new THREE.Vector3(-10, 0, -48), new THREE.Vector3(50, 0, 30), new THREE.Vector3(-50, 0, 40));
  // braseros (lumière chaude permanente)
  ARENE.braseros = [];
  for (const [x, z] of [[11, 11], [-11, 11], [11, -11], [-11, -11]]) {
    const b = new THREE.Mesh(new THREE.CylinderGeometry(.5, .35, 1, 12), M.metal); b.position.set(x, .5, z); b.castShadow = true; scene.add(b);
    solFixe(R.ColliderDesc.cylinder(.5, .5), { x, y: .5, z });
    ARENE.braseros.push(new THREE.Vector3(x, 1.1, z));
  }
}

/* dans l'eau ? renvoie la profondeur (0 si hors du bassin) */
export function profondeurEau(p) {
  const E = ARENE.eau; if (!E) return 0;
  if (p.x < E.x0 || p.x > E.x1 || p.z < E.z0 || p.z > E.z1) return 0;
  return Math.max(0, E.y - p.y);
}
export function dansBassin(p) { const E = ARENE.eau; return E && p.x > E.x0 && p.x < E.x1 && p.z > E.z0 && p.z < E.z1; }
