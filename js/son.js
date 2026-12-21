/* son.js — bruitages synthétisés (Web Audio) : aucun fichier, tout est fabriqué à partir de bruit et d'oscillateurs.
   Les sons sont placés dans l'espace : volume selon la distance, panoramique selon la caméra. */
let ctx = null, maitre = null, bruitBuf = null, auditeur = null;
export const SON = { volume: .7, coupe: false };

export function debloquerSon() {
  if (ctx) { if (ctx.state === 'suspended') ctx.resume(); return; }
  ctx = new (window.AudioContext || window.webkitAudioContext)();
  maitre = ctx.createGain(); maitre.gain.value = SON.volume;
  const comp = ctx.createDynamicsCompressor(); comp.threshold.value = -14; comp.ratio.value = 4;
  maitre.connect(comp).connect(ctx.destination);
  const n = ctx.sampleRate * 2; bruitBuf = ctx.createBuffer(1, n, ctx.sampleRate);
  const d = bruitBuf.getChannelData(0); for (let i = 0; i < n; i++) d[i] = Math.random() * 2 - 1;
}
export function placerAuditeur(cam) { auditeur = cam; }
export function volumeGeneral(v) { SON.volume = v; if (maitre) maitre.gain.value = v; }

/* sortie spatialisée : gain selon distance + panoramique */
function sortie(pos, vol = 1) {
  const g = ctx.createGain();
  let v = vol, pan = 0;
  if (pos && auditeur) {
    const dx = pos.x - auditeur.position.x, dy = pos.y - auditeur.position.y, dz = pos.z - auditeur.position.z;
    const d = Math.hypot(dx, dy, dz); v *= 1 / (1 + d * d * .004);
    // côté droit / gauche de la caméra
    const e = auditeur.matrixWorld.elements; pan = Math.max(-1, Math.min(1, (dx * e[0] + dy * e[1] + dz * e[2]) / (d + 1)));
  }
  g.gain.value = v;
  const p = ctx.createStereoPanner(); p.pan.value = pan * .8;
  g.connect(p).connect(maitre);
  return g;
}
function bruit(duree, dest, t0 = 0) {
  const s = ctx.createBufferSource(); s.buffer = bruitBuf; s.loop = true;
  s.start(ctx.currentTime + t0, Math.random() * 1.5); s.stop(ctx.currentTime + t0 + duree); s.connect(dest); return s;
}
function env(g, a, d, pic = 1, t0 = 0) {
  const t = ctx.currentTime + t0; g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(pic, t + a); g.gain.exponentialRampToValueAtTime(0.0001, t + a + d);
}
function filtre(type, f, q = 1) { const b = ctx.createBiquadFilter(); b.type = type; b.frequency.value = f; b.Q.value = q; return b; }
function osc(type, f, dest, duree, t0 = 0) { const o = ctx.createOscillator(); o.type = type; o.frequency.value = f; o.connect(dest); o.start(ctx.currentTime + t0); o.stop(ctx.currentTime + t0 + duree); return o; }

const ok = () => ctx && !SON.coupe;

export function sExplosion(pos, k = 1) {
  if (!ok()) return; const out = sortie(pos, 1.4 * k);
  const g = ctx.createGain(); env(g, .005, 1.6 * k, 1); const f = filtre('lowpass', 2200);
  f.frequency.setValueAtTime(3000, ctx.currentTime); f.frequency.exponentialRampToValueAtTime(90, ctx.currentTime + 1.4);
  bruit(2, f); f.connect(g).connect(out);
  const g2 = ctx.createGain(); env(g2, .005, .5, 1.2); const o = osc('sine', 70, g2, .6); o.frequency.exponentialRampToValueAtTime(28, ctx.currentTime + .5); g2.connect(out);
}
export function sSouffle(pos, aigu = 1, duree = .45, vol = .6) {
  if (!ok()) return; const out = sortie(pos, vol);
  const g = ctx.createGain(); env(g, duree * .35, duree * .65, 1); const f = filtre('bandpass', 600 * aigu, 1.2);
  f.frequency.setValueAtTime(300 * aigu, ctx.currentTime); f.frequency.exponentialRampToValueAtTime(1800 * aigu, ctx.currentTime + duree);
  bruit(duree + .1, f); f.connect(g).connect(out);
}
export function sFeu(pos, vol = .5) {
  if (!ok()) return; const out = sortie(pos, vol);
  const g = ctx.createGain(); env(g, .02, .5, 1); const f = filtre('bandpass', 900, .7); bruit(.6, f); f.connect(g).connect(out);
  for (let i = 0; i < 4; i++) { const c = ctx.createGain(); env(c, .001, .03, .6, Math.random() * .4); const h = filtre('highpass', 2500); bruit(.05, h, 0); h.connect(c).connect(out); }
}
export function sElec(pos, vol = .7) {
  if (!ok()) return; const out = sortie(pos, vol);
  const g = ctx.createGain(); env(g, .002, .35, 1); const o = osc('sawtooth', 110, g, .4); o.frequency.setValueAtTime(220, ctx.currentTime); o.frequency.exponentialRampToValueAtTime(40, ctx.currentTime + .35);
  const h = filtre('highpass', 1800); const g2 = ctx.createGain(); env(g2, .001, .3, .9); bruit(.35, h); h.connect(g2).connect(out); g.connect(out);
}
export function sGlace(pos, vol = .5) {
  if (!ok()) return; const out = sortie(pos, vol);
  for (let i = 0; i < 5; i++) { const g = ctx.createGain(); env(g, .002, .25, .5, i * .03); osc('triangle', 1800 + Math.random() * 2400, g, .3, i * .03); g.connect(out); }
  const h = filtre('highpass', 4000); const g = ctx.createGain(); env(g, .002, .2, .5); bruit(.25, h); h.connect(g).connect(out);
}
export function sEau(pos, vol = .6, duree = .5) {
  if (!ok()) return; const out = sortie(pos, vol);
  const g = ctx.createGain(); env(g, .03, duree, 1); const f = filtre('lowpass', 1400); bruit(duree + .1, f); f.connect(g).connect(out);
  for (let i = 0; i < 6; i++) { const b = ctx.createGain(); env(b, .002, .06, .3, Math.random() * duree); const o = osc('sine', 400 + Math.random() * 600, b, .08, Math.random() * duree); b.connect(out); }
}
export function sTerre(pos, vol = .9) {
  if (!ok()) return; const out = sortie(pos, vol);
  const g = ctx.createGain(); env(g, .01, .7, 1); const f = filtre('lowpass', 500); bruit(.8, f); f.connect(g).connect(out);
  const g2 = ctx.createGain(); env(g2, .005, .4, 1); osc('sine', 55, g2, .5); g2.connect(out);
}
export function sMagie(pos, hauteur = 1, vol = .45) {
  if (!ok()) return; const out = sortie(pos, vol);
  const g = ctx.createGain(); env(g, .01, .5, .6);
  const o = osc('sine', 440 * hauteur, g, .6); o.frequency.exponentialRampToValueAtTime(880 * hauteur, ctx.currentTime + .25);
  const o2 = osc('triangle', 660 * hauteur, g, .6); o2.frequency.exponentialRampToValueAtTime(1320 * hauteur, ctx.currentTime + .35);
  g.connect(out);
}
export function sCharge(pos, duree = .4) {
  if (!ok()) return; const out = sortie(pos, .25);
  const g = ctx.createGain(); env(g, duree * .8, duree * .2, .7); const o = osc('sine', 200, g, duree); o.frequency.exponentialRampToValueAtTime(900, ctx.currentTime + duree); g.connect(out);
}
export function sImpact(pos, dur = 1, vol = .7) {
  if (!ok()) return; const out = sortie(pos, vol);
  const g = ctx.createGain(); env(g, .002, .18, 1); const f = filtre('lowpass', 800 + dur * 1200); bruit(.2, f); f.connect(g).connect(out);
  const g2 = ctx.createGain(); env(g2, .002, .12, .8); osc('sine', 90 + dur * 40, g2, .15); g2.connect(out);
}
export function sVerre(pos) {
  if (!ok()) return; const out = sortie(pos, .7);
  for (let i = 0; i < 9; i++) { const g = ctx.createGain(); env(g, .001, .15 + Math.random() * .3, .35, Math.random() * .15); osc('sine', 2500 + Math.random() * 5000, g, .5, 0); g.connect(out); }
  const h = filtre('highpass', 3000); const g = ctx.createGain(); env(g, .001, .25, .8); bruit(.3, h); h.connect(g).connect(out);
}
export function sTir(pos, gros = 1) {
  if (!ok()) return; const out = sortie(pos, .9 * gros);
  const g = ctx.createGain(); env(g, .001, .12 * gros, 1); const f = filtre('lowpass', 3500); bruit(.2, f); f.connect(g).connect(out);
  const g2 = ctx.createGain(); env(g2, .001, .08, 1); const o = osc('square', 160, g2, .1); o.frequency.exponentialRampToValueAtTime(50, ctx.currentTime + .08); g2.connect(out);
}
export function sLame(pos) { sSouffle(pos, 2.2, .22, .5); }
export function sPas(pos, vol = .12) {
  if (!ok()) return; const out = sortie(pos, vol);
  const g = ctx.createGain(); env(g, .002, .07, 1); const f = filtre('bandpass', 700, .8); bruit(.1, f); f.connect(g).connect(out);
}
export function sEcrit() {
  if (!ok()) return; const out = sortie(null, .15);
  const g = ctx.createGain(); env(g, .005, .08, 1); const f = filtre('bandpass', 3200, 2); bruit(.1, f); f.connect(g).connect(out);
}
export function sUi(h = 1) {
  if (!ok()) return; const out = sortie(null, .2);
  const g = ctx.createGain(); env(g, .003, .12, .8); osc('sine', 880 * h, g, .15); g.connect(out);
}
