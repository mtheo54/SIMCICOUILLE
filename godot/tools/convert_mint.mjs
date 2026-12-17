// Convertit les bâtiments Mint du jeu web (assets/mint/<slug>.json + .col.webp) en fichiers .glb pour Godot.
// Usage (depuis la racine du dépôt) : node godot/tools/convert_mint.mjs [slug ...]
// Sortie : godot/assets/buildings/<slug>.glb, godot/assets/buildings/icons/<slug>.jpg, godot/data/buildings.json
// Licence des modèles : CC0 1.0 (mint.gg/free-3d-models), voir ASSETS-LICENCE.md.
import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';
import { MeshoptDecoder } from '../../vendor/meshopt_decoder.mjs';

const ROOT = path.resolve(path.dirname(new URL(import.meta.url).pathname.replace(/^\/([A-Za-z]:)/, '$1')), '../..');
const SRC = path.join(ROOT, 'assets/mint');
const OUT = path.join(ROOT, 'godot/assets/buildings');
const ICONS = path.join(OUT, 'icons');
fs.mkdirSync(ICONS, { recursive: true });
fs.mkdirSync(path.join(ROOT, 'godot/data'), { recursive: true });

const b64 = s => Buffer.from(s.slice(s.indexOf(',') + 1), 'base64');
const pad4 = b => b.length % 4 ? Buffer.concat([b, Buffer.alloc(4 - b.length % 4)]) : b;

async function decode(j) {
  await MeshoptDecoder.ready;
  let B = Buffer.from(j.gz, 'base64');
  if (B[0] === 0x1f && B[1] === 0x8b) B = zlib.gunzipSync(B);
  B = new Uint8Array(B.buffer, B.byteOffset, B.byteLength);
  let o = 0; const seg = k => { const s = B.subarray(o, o + j.len[k]); o += j.len[k]; return s; };
  const nv = j.nv;
  const P = new Uint16Array(nv * 4); MeshoptDecoder.decodeVertexBuffer(new Uint8Array(P.buffer), nv, 8, seg(0)); seg(1);
  const U = new Uint16Array(nv * 2); MeshoptDecoder.decodeVertexBuffer(new Uint8Array(U.buffer), nv, 4, seg(2));
  const I = j.iw === 2 ? new Uint16Array(j.ni) : new Uint32Array(j.ni);
  MeshoptDecoder.decodeIndexBuffer(new Uint8Array(I.buffer), j.ni, j.iw, seg(3));
  const s = j.scale, cx = (j.min[0] + j.max[0]) / 2, cz = (j.min[2] + j.max[2]) / 2;
  const ex = [0, 1, 2].map(c => (j.max[c] - j.min[c]) / j.qp);
  const pos = new Float32Array(nv * 3), uv = new Float32Array(nv * 2);
  for (let i = 0; i < nv; i++) {
    pos[i * 3] = (j.min[0] + P[i * 4] * ex[0] - cx) * s;
    pos[i * 3 + 1] = P[i * 4 + 1] * ex[1] * s;
    pos[i * 3 + 2] = (j.min[2] + P[i * 4 + 2] * ex[2] - cz) * s;
  }
  for (let i = 0; i < nv * 2; i++) uv[i] = U[i] / j.qu;
  // normales lissées pondérées par l'aire des triangles
  const nrm = new Float32Array(nv * 3);
  for (let t = 0; t < I.length; t += 3) {
    const a = I[t] * 3, b = I[t + 1] * 3, c = I[t + 2] * 3;
    const ux = pos[b] - pos[a], uy = pos[b + 1] - pos[a + 1], uz = pos[b + 2] - pos[a + 2];
    const vx = pos[c] - pos[a], vy = pos[c + 1] - pos[a + 1], vz = pos[c + 2] - pos[a + 2];
    const nx = uy * vz - uz * vy, ny = uz * vx - ux * vz, nz = ux * vy - uy * vx;
    for (const k of [a, b, c]) { nrm[k] += nx; nrm[k + 1] += ny; nrm[k + 2] += nz; }
  }
  for (let i = 0; i < nv; i++) {
    const k = i * 3, l = Math.hypot(nrm[k], nrm[k + 1], nrm[k + 2]) || 1;
    nrm[k] /= l; nrm[k + 1] /= l; nrm[k + 2] /= l;
  }
  return { pos, nrm, uv, idx: I.length > 0 && nv > 65535 ? Uint32Array.from(I) : I, nv };
}

function glb(name, g, images) {
  const bufs = []; let off = 0;
  const views = [];
  const add = (buf, target) => { const b = pad4(Buffer.from(buf.buffer, buf.byteOffset, buf.byteLength)); views.push({ buffer: 0, byteOffset: off, byteLength: buf.byteLength, ...(target ? { target } : {}) }); bufs.push(b); off += b.length; return views.length - 1; };
  const min = [1e9, 1e9, 1e9], max = [-1e9, -1e9, -1e9];
  for (let i = 0; i < g.nv; i++) for (let c = 0; c < 3; c++) { const v = g.pos[i * 3 + c]; if (v < min[c]) min[c] = v; if (v > max[c]) max[c] = v; }
  const vP = add(g.pos, 34962), vN = add(g.nrm, 34962), vU = add(g.uv, 34962), vI = add(g.idx, 34963);
  const accessors = [
    { bufferView: vP, componentType: 5126, count: g.nv, type: 'VEC3', min, max },
    { bufferView: vN, componentType: 5126, count: g.nv, type: 'VEC3' },
    { bufferView: vU, componentType: 5126, count: g.nv, type: 'VEC2' },
    { bufferView: vI, componentType: g.idx instanceof Uint32Array ? 5125 : 5123, count: g.idx.length, type: 'SCALAR' },
  ];
  const imgs = [], texs = [];
  const tex = buf => { if (!buf) return undefined; const v = add(new Uint8Array(buf.buffer, buf.byteOffset, buf.byteLength)); imgs.push({ bufferView: v, mimeType: 'image/webp' }); texs.push({ extensions: { EXT_texture_webp: { source: imgs.length - 1 } } }); return { index: texs.length - 1 }; };
  const base = tex(images.col), normal = tex(images.nrm), mr = tex(images.mr);
  const mat = { name: name + '_mat', pbrMetallicRoughness: { metallicFactor: mr ? 1 : 0, roughnessFactor: mr ? 1 : 0.85 } };
  if (base) mat.pbrMetallicRoughness.baseColorTexture = base;
  if (mr) mat.pbrMetallicRoughness.metallicRoughnessTexture = mr;
  if (normal) mat.normalTexture = normal;
  const json = {
    asset: { version: '2.0', generator: 'Simcicouille convert_mint', copyright: 'CC0 1.0 mint.gg' },
    extensionsUsed: ['EXT_texture_webp'], extensionsRequired: ['EXT_texture_webp'],
    scene: 0, scenes: [{ nodes: [0] }], nodes: [{ name, mesh: 0 }],
    meshes: [{ name, primitives: [{ attributes: { POSITION: 0, NORMAL: 1, TEXCOORD_0: 2 }, indices: 3, material: 0 }] }],
    materials: [mat], textures: texs, images: imgs, samplers: [], accessors, bufferViews: views,
    buffers: [{ byteLength: off }],
  };
  const bin = Buffer.concat(bufs);
  const js = Buffer.from(JSON.stringify(json)); const jsp = Buffer.concat([js, Buffer.alloc((4 - js.length % 4) % 4, 0x20)]);
  const head = Buffer.alloc(12); head.writeUInt32LE(0x46546c67, 0); head.writeUInt32LE(2, 4); head.writeUInt32LE(12 + 8 + jsp.length + 8 + bin.length, 8);
  const c0 = Buffer.alloc(8); c0.writeUInt32LE(jsp.length, 0); c0.writeUInt32LE(0x4e4f534a, 4);
  const c1 = Buffer.alloc(8); c1.writeUInt32LE(bin.length, 0); c1.writeUInt32LE(0x004e4942, 4);
  return Buffer.concat([head, c0, jsp, c1, bin]);
}

const index = JSON.parse(fs.readFileSync(path.join(SRC, 'index.json'), 'utf8'));
const want = new Set(process.argv.slice(2));
const catalogue = [];
for (const m of index.models) {
  const file = path.join(SRC, m.slug + '.json');
  if (!fs.existsSync(file)) continue;
  const entry = { id: m.slug, name: m.n, cat: m.cat, w: m.w, d: m.d, h: m.h };
  catalogue.push(entry);
  if (want.size && !want.has(m.slug)) continue;
  const j = JSON.parse(fs.readFileSync(file, 'utf8'));
  const g = await decode(j);
  const colPath = path.join(SRC, m.slug + '.col.webp');
  const images = { col: fs.existsSync(colPath) ? fs.readFileSync(colPath) : null, nrm: j.nrm ? b64(j.nrm) : null, mr: j.mr ? b64(j.mr) : null };
  fs.writeFileSync(path.join(OUT, m.slug + '.glb'), glb(m.slug, g, images));
  if (m.th) fs.writeFileSync(path.join(ICONS, m.slug + '.jpg'), b64(m.th));
  const ext = [0, 1, 2].map(c => { let a = 1e9, b = -1e9; for (let i = 0; i < g.nv; i++) { const v = g.pos[i * 3 + c]; a = Math.min(a, v); b = Math.max(b, v); } return +(b - a).toFixed(2); });
  entry.size = ext;
  process.stdout.write(`${m.slug} ${g.nv}v ${ext.join('x')}m\n`);
}
fs.writeFileSync(path.join(ROOT, 'godot/data/buildings.json'), JSON.stringify({ license: 'CC0 1.0 mint.gg/free-3d-models', models: catalogue }, null, 1));
console.log('catalogue:', catalogue.length, 'modèles');
