// Pictogrammes des menus (assets/ui/menus.png, cases de 256 px, 8 par ligne). Ordre repris par scripts/ui/picto.gd.
// Lancer : node tools/icones/make_menus.js
const { chromium } = require('playwright');
const path = require('path');
const N = '#0b0716', B = '#fbf8f0', G = '#c9c4d6';
const d = (s, f = B, w = 10) => `<path d="${s}" fill="${f}" ${w ? `stroke="${N}" stroke-width="${w}" stroke-linejoin="round" paint-order="stroke"` : ''}/>`;
const l = (s, c = B, w = 14) => `<path d="${s}" fill="none" stroke="${N}" stroke-width="${w + 12}" stroke-linecap="round" stroke-linejoin="round"/><path d="${s}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;
const c = (x, y, r, f = B, w = 10) => `<circle cx="${x}" cy="${y}" r="${r}" fill="${f}" ${w ? `stroke="${N}" stroke-width="${w}" paint-order="stroke"` : ''}/>`;
const g = (t, s) => `<g transform="${t}">${s}</g>`;
const dents = (n, R, r, a) => { const p = []; for (let i = 0; i < n; i++) for (const [k, q] of [[-a, r], [-a * .7, R], [a * .7, R], [a, r]]) { const t = (i + k) * 2 * Math.PI / n; p.push((Math.cos(t) * q).toFixed(1) + ' ' + (Math.sin(t) * q).toFixed(1)); } return 'M' + p.join('L') + 'Z'; };
const I = {
  reprendre: d('M-52 -84L82 0L-52 84Z') + d('M-52 84L82 0L-52 26Z', G, 0),
  forge: d('M-92 -20H40C52 -20 60 -30 92 -30C88 6 62 22 30 24L38 48H60V78H-56V48H-34L-26 24C-62 22 -86 6 -92 -20Z') + d('M-56 78H60V62H-56Z', G, 0) + g('translate(8 -62) rotate(24)', d('M-34 -18H34V14H-34Z') + d('M-7 14H7V40H-7Z', G)) + d('M-74 -62L-66 -80L-58 -62L-40 -54L-58 -46L-66 -28L-74 -46L-92 -54Z', '#ffd23f', 7),
  fiche: g('rotate(-10) translate(-22 2)', d('M-52 -78H48V80H-52Z', G)) + g('rotate(8) translate(16 0)', d('M-54 -82H54V82H-54Z') + c(0, -30, 25, N, 0) + d('M-36 34C-32 2 32 2 36 34Z', N, 0) + d('M-36 48H36V58H-36Z', N, 0)),
  carte: d('M-90 -62L-32 -80L30 -60L90 -80V62L30 82L-32 60L-90 80Z') + d('M-32 -80L30 -60V82L-32 60Z', G, 0) + l('M-66 40C-46 10 -20 38 2 8C14 -8 28 -4 40 -18', '#ff2440', 9) + g('translate(56 -34)', d('M0 34C-26 6 -26 -30 0 -32C26 -30 26 6 0 34Z', '#ff2440', 8) + c(0, -8, 8, B, 0)),
  reglages: d(dents(8, 92, 66, .3)) + c(0, 0, 34, N, 0) + c(0, 0, 18, G, 0),
  monde: c(-4, 6, 78) + `<path d="M-82 6H74M-4 -72C-50 -30 -50 42 -4 84M-4 -72C42 -30 42 42 -4 84M-70 -32H62M-70 44H62" fill="none" stroke="${N}" stroke-width="9"/>` + d('M66 -92L75 -66L98 -58L75 -50L66 -24L57 -50L34 -58L57 -66Z', '#ffd23f', 9),
  banc: c(0, 14, 74) + c(0, 14, 56, G, 0) + d('M-16 -92H16V-62H-16Z') + d('M56 -66L74 -48L62 -38L46 -54Z') + d('M-7 20L30 -26L9 26Z', '#ff2440', 7) + c(1, 18, 11, N, 0),
  accueil: d('M0 -88L94 -8L74 12L64 4V80H-64V4L-74 12L-94 -8Z') + d('M-20 80V26H20V80Z', N, 0) + d('M0 -88L94 -8L74 12L0 -52Z', G, 0),
  quitter: d('M-78 -86H20V86H-78Z') + d('M-60 -68H2V68H-60Z', N, 0) + d('M-60 -68L-10 -48V88L-60 68Z', G, 8) + c(-22, 14, 7, N, 0) + d('M34 -14H60V-38L98 0L60 38V14H34Z', '#ff2440'),
  image: d('M-92 -72H92V72H-92Z') + d('M-78 -58H78V58H-78Z', '#2f6bff', 0) + c(40, -26, 17, '#ffd23f', 0) + d('M-78 58L-28 -18L12 34L34 8L78 58Z', B, 0) + d('M-28 -18L12 34L-6 58H-40Z', G, 0),
  ecran: d('M-94 -78H94V46H-94Z') + d('M-80 -64H80V32H-80Z', N, 0) + d('M-22 46H22L32 74H-32Z', G) + d('M-54 70H54V86H-54Z') + l('M-56 -28V-48H-34M56 -4V16H34', B, 7),
  son: d('M-92 -30H-56L-12 -72V72L-56 30H-92Z') + d('M-56 30L-12 72V0H-92V30Z', G, 0) + l('M16 -30C34 -12 34 12 16 30') + l('M46 -58C84 -24 84 24 46 58'),
  commandes: d('M-50 -52C-86 -52 -98 20 -92 56C-86 84 -58 76 -40 40H40C58 76 86 84 92 56C98 20 86 -52 50 -52Z') + d('M-92 56C-86 84 -58 76 -40 40H-66Z M92 56C86 84 58 76 40 40H66Z', G, 0) + d('M-58 -30H-44V-16H-30V-2H-44V12H-58V-2H-72V-16H-58Z', N, 0) + c(52, -24, 9, '#ff2440', 0) + c(36, -8, 9, '#2f6bff', 0) + c(68, -8, 9, '#ffd23f', 0) + c(52, 8, 9, '#3fc978', 0),
  jeu: g('rotate(45)', d('M-12 -98L0 -112L12 -98V30H-12Z') + d('M0 -112L12 -98V30H0Z', G, 0) + d('M-40 30H40V48H-40Z', '#ffd23f') + d('M-9 48H9V88H-9Z')) + g('rotate(-45)', d('M-12 -98L0 -112L12 -98V30H-12Z') + d('M0 -112L12 -98V30H0Z', G, 0) + d('M-40 30H40V48H-40Z', '#ffd23f') + d('M-9 48H9V88H-9Z')),
  acces: d('M-96 0C-52 -66 52 -66 96 0C52 66 -52 66 -96 0Z') + c(0, 0, 36, '#2f6bff', 0) + c(0, 0, 18, N, 0) + c(11, -12, 9, B, 0),
  puce: l('M-40 -88V-60M0 -88V-60M40 -88V-60M-40 88V60M0 88V60M40 88V60M-88 -40H-60M-88 0H-60M-88 40H-60M88 -40H60M88 0H60M88 40H60', G, 10) + d('M-62 -62H62V62H-62Z') + d('M-36 -36H36V36H-36Z', N, 0) + d('M6 -28L-18 6H-2L-6 28L18 -6H2Z', '#ffd23f', 0),
  quetes: d('M-62 -84H54V66H-62Z') + d('M-62 -84H54V-66H-62Z', G, 0) + d('M54 66C54 92 88 92 88 66V50H54Z', G) + d('M-62 66C-62 92 -30 92 -30 66H54C54 84 62 88 70 88H-44C-56 88 -62 80 -62 66Z', G, 8) + d('M-18 -52H10L4 10H-12Z', '#ff2440', 0) + c(-4, 32, 12, '#ff2440', 0),
};
(async () => {
  const k = Object.values(I), H = Math.ceil(k.length / 8) * 256;
  const nav = await chromium.launch();
  const page = await nav.newPage({ viewport: { width: 2048, height: H } });
  await page.setContent(`<body style="margin:0;background:transparent"><div style="display:grid;grid-template-columns:repeat(8,256px)">${k.map(s => `<svg width="256" height="256" viewBox="-120 -120 240 240" style="display:block">${s}</svg>`).join('')}</div></body>`);
  await page.screenshot({ path: path.join(__dirname, '../../assets/ui/menus.png'), omitBackground: true });
  await nav.close();
  console.log(Object.keys(I).join(' '));
})();
