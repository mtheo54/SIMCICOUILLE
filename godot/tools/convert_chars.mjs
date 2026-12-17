// Convertit les personnages du jeu web (assets/chars/*.json = glTF intégré, assets/anim/ubc.json = animations)
// en fichiers .gltf pour Godot :
//  - male.gltf / female.gltf : corps + yeux + sourcils, squelette, toutes les animations (boucles nommées *_Loop) ;
//  - par sommet : COLOR_0 = (position sur le bras, position sur la jambe, poids « pied », 1) et TEXCOORD_1.x = hauteur,
//    ce qui permet au shader de dessiner les vêtements (haut, bas, chaussures) comme dans la version web ;
//  - cheveux / barbe / sourcils : copiés tels quels (hair_*.gltf).
// Usage : node godot/tools/convert_chars.mjs   (depuis la racine du dépôt)
import fs from 'node:fs';
import path from 'node:path';

const SRC = 'assets/chars';
const OUT = 'godot/assets/chars';
fs.mkdirSync(OUT, { recursive: true });

// ---------------------------------------------------------------- maths (matrices 4x4 colonne par colonne)
const mul = (a, b) => { const o = new Array(16).fill(0); for (let c = 0; c < 4; c++) for (let r = 0; r < 4; r++) for (let k = 0; k < 4; k++) o[c * 4 + r] += a[k * 4 + r] * b[c * 4 + k]; return o; };
const trs = (n) => {
  if (n.matrix) return n.matrix.slice();
  const [x, y, z, w] = n.rotation || [0, 0, 0, 1]; const [sx, sy, sz] = n.scale || [1, 1, 1]; const [tx, ty, tz] = n.translation || [0, 0, 0];
  return [
    (1 - 2 * (y * y + z * z)) * sx, (2 * (x * y + z * w)) * sx, (2 * (x * z - y * w)) * sx, 0,
    (2 * (x * y - z * w)) * sy, (1 - 2 * (x * x + z * z)) * sy, (2 * (y * z + x * w)) * sy, 0,
    (2 * (x * z + y * w)) * sz, (2 * (y * z - x * w)) * sz, (1 - 2 * (x * x + y * y)) * sz, 0,
    tx, ty, tz, 1];
};
const apply = (m, v) => [m[0] * v[0] + m[4] * v[1] + m[8] * v[2] + m[12], m[1] * v[0] + m[5] * v[1] + m[9] * v[2] + m[13], m[2] * v[0] + m[6] * v[1] + m[10] * v[2] + m[14]];
const sub = (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]];
const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];

// ---------------------------------------------------------------- lecture des accessors
function bufferOf(g) {
  const uri = g.buffers[0].uri; return Buffer.from(uri.slice(uri.indexOf(',') + 1), 'base64');
}
const COMP = { 5120: Int8Array, 5121: Uint8Array, 5122: Int16Array, 5123: Uint16Array, 5125: Uint32Array, 5126: Float32Array };
const NC = { SCALAR: 1, VEC2: 2, VEC3: 3, VEC4: 4, MAT4: 16 };
function read(g, buf, i) {
  const a = g.accessors[i], bv = g.bufferViews[a.bufferView], T = COMP[a.componentType], n = NC[a.type];
  const off = (bv.byteOffset || 0) + (a.byteOffset || 0), stride = bv.byteStride || T.BYTES_PER_ELEMENT * n;
  const out = new Float32Array(a.count * n);
  const dv = new DataView(buf.buffer, buf.byteOffset);
  for (let k = 0; k < a.count; k++) for (let c = 0; c < n; c++) {
    const p = off + k * stride + c * T.BYTES_PER_ELEMENT;
    let v;
    switch (a.componentType) {
      case 5126: v = dv.getFloat32(p, true); break; case 5123: v = dv.getUint16(p, true); break; case 5121: v = dv.getUint8(p); break;
      case 5125: v = dv.getUint32(p, true); break; case 5122: v = dv.getInt16(p, true); break; default: v = dv.getInt8(p);
    }
    if (a.normalized) v = a.componentType === 5121 ? v / 255 : a.componentType === 5123 ? v / 65535 : v;
    out[k * n + c] = v;
  }
  return out;
}

// Ajoute des données à la fin du buffer (un seul buffer, en data URI) et renvoie l'index de l'accessor.
function makeWriter(g, buf) {
  const chunks = [buf]; let len = buf.length;
  const pad = () => { const p = (4 - (len % 4)) % 4; if (p) { chunks.push(Buffer.alloc(p)); len += p; } };
  return {
    add(arr, type, extra = {}) {
      pad();
      const b = Buffer.from(arr.buffer, arr.byteOffset, arr.byteLength);
      g.bufferViews.push({ buffer: 0, byteOffset: len, byteLength: b.length });
      chunks.push(b); len += b.length;
      const n = NC[type], count = arr.length / n;
      const acc = { bufferView: g.bufferViews.length - 1, componentType: 5126, count, type, ...extra };
      if (extra.minmax) { delete acc.minmax; const mn = new Array(n).fill(Infinity), mx = new Array(n).fill(-Infinity); for (let k = 0; k < count; k++) for (let c = 0; c < n; c++) { mn[c] = Math.min(mn[c], arr[k * n + c]); mx[c] = Math.max(mx[c], arr[k * n + c]); } acc.min = mn; acc.max = mx; }
      g.accessors.push(acc); return g.accessors.length - 1;
    },
    finish() { pad(); const all = Buffer.concat(chunks); g.buffers = [{ byteLength: all.length, uri: 'data:application/octet-stream;base64,' + all.toString('base64') }]; },
  };
}

// ---------------------------------------------------------------- animations
const anim = JSON.parse(fs.readFileSync('assets/anim/ubc.json', 'utf8'));
const dec = (s) => { const b = Buffer.from(s, 'base64'); return b.buffer.slice(b.byteOffset, b.byteOffset + b.length); };

function convert(name) {
  const g = JSON.parse(fs.readFileSync(path.join(SRC, name + '.json'), 'utf8'));
  const buf = bufferOf(g);
  const W = makeWriter(g, buf);
  // matrices monde au repos
  const parent = new Array(g.nodes.length).fill(-1);
  g.nodes.forEach((n, i) => (n.children || []).forEach((c) => (parent[c] = i)));
  const world = [];
  const wm = (i) => world[i] || (world[i] = parent[i] < 0 ? trs(g.nodes[i]) : mul(wm(parent[i]), trs(g.nodes[i])));
  const byName = {}; g.nodes.forEach((n, i) => (byName[n.name] = i));
  const pos = (n) => { const m = wm(byName[n]); return [m[12], m[13], m[14]]; };
  const skin = g.skins[0];
  const jointName = skin.joints.map((j) => g.nodes[j].name);
  const grpOf = (n) => {
    if (/^Head/.test(n)) return 6; if (/neck/.test(n)) return 0;
    if (/_l$/.test(n) && /arm|hand|index|middle|ring|pinky|thumb/.test(n)) return 1;
    if (/_r$/.test(n) && /arm|hand|index|middle|ring|pinky|thumb/.test(n)) return 2;
    if (/foot|ball/.test(n)) return 5; if (/thigh_l|calf_l/.test(n)) return 3; if (/thigh_r|calf_r/.test(n)) return 4; return 0;
  };
  const grp = jointName.map(grpOf);
  const sh = { l: pos('upperarm_l'), r: pos('upperarm_r') }, wr = { l: pos('hand_l'), r: pos('hand_r') };
  const hip = { l: pos('thigh_l'), r: pos('thigh_r') }, ank = { l: pos('foot_l'), r: pos('foot_r') };

  // nœud du corps (le maillage le plus gros, qui n'est ni les yeux ni les sourcils)
  g.nodes.forEach((n, ni) => {
    if (n.mesh === undefined) return;
    const mesh = g.meshes[n.mesh];
    const isBody = !/Face/.test(mesh.name) || /Superhero/i.test(n.name);
    const M = wm(ni);
    for (const prim of mesh.primitives) {
      const keep = ['POSITION', 'NORMAL', 'TEXCOORD_0', 'JOINTS_0', 'WEIGHTS_0'];
      const P = read(g, buf, prim.attributes.POSITION);
      const J = read(g, buf, prim.attributes.JOINTS_0), Wt = read(g, buf, prim.attributes.WEIGHTS_0);
      const n = P.length / 3;
      const col = new Float32Array(n * 4), uv2 = new Float32Array(n * 2);
      for (let i = 0; i < n; i++) {
        const v = apply(M, [P[i * 3], P[i * 3 + 1], P[i * 3 + 2]]);
        const acc = new Float32Array(7);
        for (let k = 0; k < 4; k++) acc[grp[J[i * 4 + k]]] += Wt[i * 4 + k];
        let gi = 0; for (let k = 1; k < 7; k++) if (acc[k] > acc[gi]) gi = k;
        let at = -1, lt = -1;
        if (gi === 1 || gi === 2) { const s = gi === 1 ? 'l' : 'r', a = sh[s], d = sub(wr[s], a); at = dot(sub(v, a), d) / dot(d, d); }
        if (gi >= 3 && gi <= 5) { const s = v[0] > 0 ? 'l' : 'r'; lt = (hip[s][1] - v[1]) / (hip[s][1] - ank[s][1]); }
        // codage 0..1 : 0 = « pas un bras / pas une jambe », sinon 0.1 + 0.75 * t
        col[i * 4] = at < -0.5 ? 0 : Math.min(1, 0.1 + 0.75 * Math.max(-0.12, at));
        col[i * 4 + 1] = lt < -0.5 ? 0 : Math.min(1, 0.1 + 0.75 * Math.max(-0.12, lt));
        col[i * 4 + 2] = acc[5];
        col[i * 4 + 3] = isBody ? 1 : 0;
        uv2[i * 2] = v[1]; uv2[i * 2 + 1] = 0;
      }
      const attrs = {};
      for (const k of keep) if (prim.attributes[k] !== undefined) attrs[k] = prim.attributes[k];
      attrs.COLOR_0 = W.add(col, 'VEC4');
      attrs.TEXCOORD_1 = W.add(uv2, 'VEC2');
      prim.attributes = attrs;
    }
  });

  // animations : rotation de chaque os (+ position du bassin)
  g.animations = [];
  const NA = anim.bones.length;
  for (const [clipName, c] of Object.entries(anim.clips)) {
    const qi = new Int16Array(dec(c.q)), p = new Float32Array(dec(c.p));
    const frames = c.n;
    const times = new Float32Array(frames); for (let f = 0; f < frames; f++) times[f] = f / anim.fps;
    const tAcc = W.add(times, 'SCALAR', { minmax: true });
    const samplers = [], channels = [];
    anim.bones.forEach((b, bi) => {
      const node = byName[b]; if (node === undefined) return;
      const q = new Float32Array(frames * 4);
      for (let f = 0; f < frames; f++) {
        let x = qi[(f * NA + bi) * 4] / 32767, y = qi[(f * NA + bi) * 4 + 1] / 32767, z = qi[(f * NA + bi) * 4 + 2] / 32767, w = qi[(f * NA + bi) * 4 + 3] / 32767;
        const l = Math.hypot(x, y, z, w) || 1; q[f * 4] = x / l; q[f * 4 + 1] = y / l; q[f * 4 + 2] = z / l; q[f * 4 + 3] = w / l;
      }
      samplers.push({ input: tAcc, output: W.add(q, 'VEC4'), interpolation: 'LINEAR' });
      channels.push({ sampler: samplers.length - 1, target: { node, path: 'rotation' } });
    });
    if (byName.pelvis !== undefined && p.length >= frames * 3) {
      samplers.push({ input: tAcc, output: W.add(p.slice(0, frames * 3), 'VEC3'), interpolation: 'LINEAR' });
      channels.push({ sampler: samplers.length - 1, target: { node: byName.pelvis, path: 'translation' } });
    }
    g.animations.push({ name: clipName, samplers, channels });
  }
  W.finish();
  g.asset.generator = 'Simcicouille convert_chars.mjs';
  fs.writeFileSync(path.join(OUT, name + '.gltf'), JSON.stringify(g));
  const head = pos('Head');
  console.log(name, 'tête à', head[1].toFixed(3), 'animations', g.animations.length, 'taille', (fs.statSync(path.join(OUT, name + '.gltf')).size / 1e6).toFixed(1), 'Mo');
}

convert('male');
convert('female');
for (const f of fs.readdirSync(SRC)) {
  if (/^(hair|eyebrows)_.*\.json$/.test(f)) fs.copyFileSync(path.join(SRC, f), path.join(OUT, f.replace(/\.json$/, '.gltf')));
  if (/\.webp$/.test(f)) fs.copyFileSync(path.join(SRC, f), path.join(OUT, f));
}
console.log('fichiers :', fs.readdirSync(OUT).length);
