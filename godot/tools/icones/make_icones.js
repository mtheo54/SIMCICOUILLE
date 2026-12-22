// Logos des sorts, dessinés en SVG puis rangés dans une seule planche (assets/ui/sorts.png, cases de 192 px).
// Ordre des cases : RECETTES (un logo dessiné pour chacune), puis élément × forme (sorts fabriqués à la Forge),
// puis les 9 éléments seuls. Le même ordre est repris par scripts/ui/logos.gd.
// Lancer : node tools/icones/make_icones.js
const { chromium } = require('playwright');
const path = require('path');
const CASE = 192, COLS = 12;

// [couleur, ombre, clair]
const P = {
  feu: ['#ff5a1f', '#b3122a', '#ffd23f'], glace: ['#5cc8ff', '#2358c9', '#eafcff'], foudre: ['#ffe03a', '#ff8a00', '#ffffff'],
  vent: ['#3fe0a0', '#0c8577', '#e6fff2'], terre: ['#c98a4b', '#6d3f22', '#ffe0b0'], lumiere: ['#ffd76a', '#f08c1a', '#ffffff'],
  vide: ['#8a3dff', '#3a0f9c', '#e3c8ff'], arcane: ['#ff4fc8', '#8a1aa8', '#ffe0fa'], sang: ['#ff2440', '#8a0626', '#ffc2c2'],
  lune: ['#b9c8ff', '#4a58c4', '#ffffff'],
};
const N = '#0b0716';
const rad = a => a * Math.PI / 180;
const pt = (a, r, x = 0, y = 0) => [x + Math.cos(rad(a)) * r, y + Math.sin(rad(a)) * r];
const f = n => +n.toFixed(1);
const poly = (pts, fill, st = N, w = 9) => `<path d="M${pts.map(p => f(p[0]) + ' ' + f(p[1])).join('L')}Z" fill="${fill}" ${w ? `stroke="${st}" stroke-width="${w}" stroke-linejoin="round" paint-order="stroke"` : ''}/>`;
const d = (s, fill, st = N, w = 9) => `<path d="${s}" fill="${fill}" ${w ? `stroke="${st}" stroke-width="${w}" stroke-linejoin="round" paint-order="stroke"` : ''}/>`;
const g = (t, ...c) => `<g transform="${t}">${c.join('')}</g>`;
const cercle = (x, y, r, fill, w = 9, st = N) => `<circle cx="${x}" cy="${y}" r="${r}" fill="${fill}" ${w ? `stroke="${st}" stroke-width="${w}" paint-order="stroke"` : ''}/>`;
const etoile = (n, R, r, fill, dep = -90, w = 9) => { const p = []; for (let i = 0; i < n * 2; i++) p.push(pt(dep + i * 180 / n, i % 2 ? r : R)); return poly(p, fill, N, w); };
const trait = (s, c, w, cn = true) => (cn ? `<path d="${s}" fill="none" stroke="${N}" stroke-width="${w + 10}" stroke-linecap="round" stroke-linejoin="round"/>` : '') + `<path d="${s}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round"/>`;
// traînées effilées (vitesse) : lames pointues parallèles
const lame = (x, y, a, L, l, c, w = 7) => g(`translate(${x} ${y}) rotate(${a})`, poly([[0, -l], [L, 0], [0, l], [-l * 0.8, 0]], c, N, w));

// ---------------------------------------------------------------- éclairs, flammes, cristaux…
const flamme = (c) => d('M2 -92C10 -62 44 -48 38 -14C46 -20 50 -32 48 -44C72 -18 78 14 64 44C52 74 26 88 0 88C-30 88 -58 72 -66 40C-74 8 -58 -18 -42 -34C-42 -20 -36 -10 -28 -6C-34 -44 -16 -70 2 -92Z', c[0])
  + d('M-30 -4C-40 18 -48 48 -30 68C-20 80 -6 86 0 88C-30 88 -58 72 -66 40C-74 8 -58 -18 -42 -34C-42 -20 -36 -10 -28 -6Z', c[1], N, 0)
  + d('M6 -22C10 0 34 12 30 42C28 64 14 76 0 76C-18 76 -32 62 -30 42C-28 28 -20 22 -16 10C-10 16 -8 20 -6 26C0 10 -2 -6 6 -22Z', c[2], N, 0)
  + d('M4 30C8 42 16 48 12 60C8 70 -10 70 -13 58C-15 46 0 42 4 30Z', '#fff', N, 0);
const eclairF = (c) => poly([[26, -94], [-52, 12], [-8, 12], [-30, 94], [54, -20], [8, -20], [42, -94]], c[0])
  + poly([[26, -94], [-52, 12], [-30, 12], [30, -94]], c[2], N, 0) + poly([[-30, 94], [54, -20], [34, -20], [-14, 36]], c[1], N, 0);
const flocon = (c) => { let s = ''; for (let i = 0; i < 6; i++) s += g(`rotate(${i * 60})`, poly([[-9, 0], [-9, -48], [-30, -66], [-22, -78], [-9, -68], [0, -94], [9, -68], [22, -78], [30, -66], [9, -48], [9, 0]], c[0])); for (let i = 0; i < 6; i++) s += g(`rotate(${i * 60})`, poly([[-9, 0], [-9, -48], [-30, -66], [-22, -78], [-9, -68], [0, -94], [0, 0]], c[2], N, 0), poly([[0, 0], [0, -94], [9, -68], [22, -78], [30, -66], [9, -48], [9, 0]], c[0], N, 0)); return s + etoile(6, 30, 18, '#fff', -90, 6); };
const cristal = (c, h = 94, l = 44) => poly([[0, -h], [l, -h * .42], [l * .8, h * .5], [0, h], [-l * .8, h * .5], [-l, -h * .42]], c[0])
  + poly([[0, -h], [-l, -h * .42], [-l * .8, h * .5], [0, h], [-l * .16, h * .4], [-l * .22, -h * .3]], c[2], N, 0)
  + poly([[l, -h * .42], [l * .8, h * .5], [0, h], [-l * .16, h * .4], [l * .4, h * .3], [l * .42, -h * .3]], c[1], N, 0)
  + poly([[0, -h], [l, -h * .42], [l * .42, -h * .3], [-l * .22, -h * .3]], '#fff', N, 0);
const helice = (c) => { let s = ''; for (let i = 0; i < 3; i++) s += g(`rotate(${i * 120})`, d('M0 0C-34 -10 -52 -50 -22 -86C26 -98 74 -70 82 -30C60 -56 28 -62 12 -44C2 -32 6 -12 0 0Z', c[i ? 0 : 0]), d('M0 0C-34 -10 -52 -50 -22 -86C-30 -54 -20 -24 0 0Z', c[2], N, 0), d('M12 -44C28 -62 60 -56 82 -30C64 -66 34 -74 8 -64Z', c[1], N, 0)); return s + cercle(0, 0, 13, '#fff', 8); };
const rocher = (c) => poly([[-28, -80], [34, -86], [82, -30], [74, 42], [22, 84], [-50, 74], [-88, 18], [-72, -42]], c[0])
  + poly([[-28, -80], [34, -86], [14, -32], [-40, -22], [-72, -42]], c[2], N, 0) + poly([[82, -30], [74, 42], [22, 84], [30, 24], [14, -32], [34, -86]], c[1], N, 0)
  + trait('M-40 -22L-26 28L-50 74M-26 28L30 24', N, 6, false);
const soleil = (c) => etoile(8, 96, 44, c[1], -90) + etoile(8, 72, 40, c[0], -67.5, 0) + cercle(0, 0, 40, '#fff', 7) + `<path d="M-26 14A30 30 0 0 0 26 14A34 34 0 0 1 -26 14Z" fill="${c[0]}"/>`;
const vide = (c) => { let s = ''; for (let i = 0; i < 4; i++) s += g(`rotate(${i * 90})`, d('M-30 -58C10 -100 74 -84 94 -30C66 -58 34 -56 22 -36Z', c[0])); return s + cercle(0, 0, 54, c[2], 9) + cercle(6, 5, 46, c[0], 0) + cercle(0, 0, 38, N, 0) + etoile(4, 17, 5, '#fff', -90, 0); };
const goutte = (c) => d('M0 -94C20 -50 62 -20 62 28C62 64 34 88 0 88C-34 88 -62 64 -62 28C-62 -20 -20 -50 0 -94Z', c[0])
  + d('M0 -94C20 -50 62 -20 62 28C62 64 34 88 0 88C30 66 40 40 34 10C28 -24 8 -56 0 -94Z', c[1], N, 0) + d('M-40 20C-42 44 -30 60 -14 66C-22 50 -26 36 -24 16Z', '#fff', N, 0);
const gemme = (c) => cristal(c, 92, 50) + etoile(4, 26, 7, '#fff', -90, 0).replace('<path', '<path transform="translate(58 -62)"') + etoile(4, 18, 5, '#fff', -90, 0).replace('<path', '<path transform="translate(-60 54)"');
const lune = (c) => d('M34 -90C-40 -96 -92 -46 -88 14C-84 66 -36 98 20 90C52 86 76 66 86 44C40 62 -8 42 -20 2C-32 -38 -8 -74 34 -90Z', c[0])
  + d('M34 -90C-40 -96 -92 -46 -88 14C-84 66 -36 98 20 90C-30 80 -62 44 -60 2C-58 -40 -22 -80 34 -90Z', c[2], N, 0) + d('M20 90C52 86 76 66 86 44C62 54 36 54 16 44C22 62 24 76 20 90Z', c[1], N, 0)
  + `<path d="M-62 6C-54 16 -40 16 -32 6" fill="none" stroke="${N}" stroke-width="8" stroke-linecap="round"/>` + etoile(4, 26, 7, '#fff', -90, 7).replace('<path', '<path transform="translate(44 -26)"');
const EL = { feu: flamme, glace: flocon, foudre: eclairF, vent: helice, terre: rocher, lumiere: soleil, vide, arcane: gemme, sang: goutte, lune };
const el = (id) => EL[id](P[id]);

// ---------------------------------------------------------------- cercles, tornades, traînées…
const anneau = (c, y = 58, rx = 88, ry = 26) => `<ellipse cx="0" cy="${y}" rx="${rx}" ry="${ry}" fill="none" stroke="${N}" stroke-width="22"/><ellipse cx="0" cy="${y}" rx="${rx}" ry="${ry}" fill="${N}" fill-opacity=".55" stroke="${c[0]}" stroke-width="11"/><ellipse cx="0" cy="${y}" rx="${rx * .66}" ry="${ry * .62}" fill="none" stroke="${c[2]}" stroke-width="5" stroke-dasharray="16 9"/>`;
const comete = (c, tete) => lame(-6, 34, 137, 118, 30, c[1]) + lame(-34, 8, 137, 84, 20, c[0]) + lame(18, 44, 137, 92, 18, c[0]) + lame(6, 20, 137, 96, 14, c[2], 0) + g('translate(30 -28)', tete);
const tornade = (c) => { const e = [[-66, 78, 20], [-34, 60, 17], [-4, 44, 14], [24, 30, 11], [50, 18, 9], [74, 8, 6]]; let s = '';
  [...e].reverse().forEach(([y, r, h], i) => { const x = Math.sin(y / 26) * 12; s += `<ellipse cx="${f(x)}" cy="${y}" rx="${r}" ry="${h + 5}" fill="${i % 2 ? c[0] : c[1]}" stroke="${N}" stroke-width="9" paint-order="stroke"/><path d="M${f(x - r + 5)} ${y}A${r - 5} ${h} 0 0 0 ${f(x + r * .5)} ${f(y + h * .86)}" fill="none" stroke="${c[2]}" stroke-width="5" stroke-linecap="round"/>`; });
  return s + `<ellipse cx="${f(Math.sin(-66 / 26) * 12)}" cy="-68" rx="56" ry="11" fill="${N}"/>`; };
const pointe = (x, y, h, l, a, c) => g(`translate(${x} ${y}) rotate(${a})`, poly([[-l, 0], [-l * .7, -h * .55], [0, -h], [l * .8, -h * .5], [l, 0]], c[0]), poly([[-l, 0], [-l * .7, -h * .55], [0, -h], [-l * .1, 0]], c[2], N, 0), poly([[l * .35, 0], [0, -h], [l * .8, -h * .5], [l, 0]], c[1], N, 0));
const epee = (c, L = 1) => g(`scale(${L})`, poly([[0, 96], [-15, 66], [-15, -34], [15, -34], [15, 66]], c[2]), poly([[0, 96], [15, 66], [15, -34], [0, -34]], c[0], N, 0), poly([[-46, -48], [46, -48], [36, -28], [-36, -28]], c[1]), poly([[-8, -84], [8, -84], [8, -48], [-8, -48]], c[0]), cercle(0, -88, 11, '#fff', 8));
const petit = (x, y, s, r, x2) => g(`translate(${x} ${y}) rotate(${r}) scale(${s})`, x2);
const orbe = (x, y, r, a, c) => lame(x, y, a, r * 3.1, r * .8, c[1]) + cercle(x, y, r, c[0]) + cercle(x - r * .25, y - r * .28, r * .42, '#fff', 0);
const dechirure = (c) => poly([[14, -98], [40, -46], [22, -38], [50, 4], [24, 12], [38, 56], [-8, 98], [-20, 50], [-40, 42], [-18, 0], [-46, -10], [-18, -50], [-30, -62]], c[0]) + poly([[8, -74], [22, -42], [6, -34], [28, 4], [8, 14], [18, 48], [-6, 74], [-8, 40], [-22, 32], [-4, -4], [-24, -14], [-4, -46]], N, N, 0) + poly([[14, -98], [40, -46], [22, -38], [50, 4], [24, 12], [38, 56], [28, 14], [36, 6], [14, -36], [28, -44]], '#fff', N, 0);
const bouclier = (c) => d('M0 -94L76 -66C80 -4 58 60 0 94C-58 60 -80 -4 -76 -66Z', c[1]) + d('M0 -74L58 -52C60 -2 44 46 0 72C-44 46 -60 -2 -58 -52Z', c[0], N, 0) + d('M0 -74L-58 -52C-60 -2 -44 46 0 72Z', c[2], N, 0);
const eclats = (c, n, R, r, L, dep = 0) => { let s = ''; for (let i = 0; i < n; i++) { const [x, y] = pt(dep + i * 360 / n, R); s += lame(f(x), f(y), dep + i * 360 / n, L, r, i % 2 ? c[1] : c[0]); } return s; };
const debris = (c) => poly([[-84, -10], [-62, -20], [-56, 0], [-74, 10]], c[0], N, 7) + poly([[60, -34], [82, -40], [84, -18], [66, -14]], c[1], N, 7) + poly([[56, 30], [72, 24], [76, 40], [62, 46]], c[0], N, 7);
const nuage = d('M-70 -8C-96 -12 -94 -52 -64 -52C-58 -88 -10 -96 6 -68C30 -88 66 -70 62 -42C90 -40 92 -6 66 -4Z', '#eef2ff') + d('M-70 -8C-96 -12 -94 -52 -64 -52C-74 -30 -50 -20 -30 -24C0 -10 40 -14 62 -42C90 -40 92 -6 66 -4Z', '#7f8cc9', N, 0);

// ---------------------------------------------------------------- un logo par recette (même ordre que Runes.RECETTES)
const { feu: F, glace: G, foudre: E, vent: V, terre: T, lumiere: L, vide: D, arcane: A, sang: S, lune: U } = P;
const zed = (x, y, s) => petit(x, y, s, -8, trait('M-40 -44H40L-40 44H40', '#ffffff', 26));
const R = {
  'Boule de feu': comete(F, cercle(0, 0, 46, F[0]) + d('M-30 -20C-6 -44 34 -30 38 4C20 -16 -4 -16 -14 4C-24 0 -30 -8 -30 -20Z', F[2], N, 0) + cercle(6, 10, 15, '#fff', 0)),
  'Éclat de givre': g('rotate(45)', cristal(G, 96, 30)) + petit(-52, -34, .3, 20, cristal(G)) + petit(40, 58, .26, 60, cristal(G)),
  'Étincelle': petit(-8, 6, .86, 0, eclairF(E)) + petit(58, -54, .34, 0, etoile(4, 94, 24, '#fff', -90, 18)) + petit(-60, 54, .24, 0, etoile(4, 94, 24, E[2], -90, 22)),
  'Rafale': trait('M-86 -34H30C62 -34 62 -78 32 -78C14 -78 8 -62 16 -52', V[0], 15) + trait('M-66 2H62C96 2 94 48 62 48C44 48 38 32 48 22', V[2], 15) + trait('M-88 38H10C36 38 36 78 10 78C-4 78 -10 68 -4 58', V[1], 15),
  'Caillou': lame(-20, 30, 148, 78, 16, '#fff') + lame(8, 58, 148, 74, 13, T[2]) + lame(-40, -4, 148, 58, 12, T[2]) + petit(20, -14, .7, 12, rocher(T)),
  'Trait de lumière': g('rotate(-42)', poly([[-94, -9], [18, -13], [18, -44], [96, 0], [18, 44], [18, 13], [-94, 9]], L[0]), poly([[-94, 0], [40, 0], [18, 44], [18, 13], [-94, 9]], L[1], N, 0), poly([[-60, -5], [28, -7], [28, -22], [72, 0], [-60, 0]], '#fff', N, 0)) + petit(-46, -50, .3, 0, etoile(4, 94, 20, '#fff', -90, 20)),
  'Pulsion du vide': `<circle r="82" fill="none" stroke="${N}" stroke-width="24"/><circle r="82" fill="none" stroke="${D[1]}" stroke-width="13" stroke-dasharray="96 33"/><circle r="55" fill="none" stroke="${N}" stroke-width="24"/><circle r="55" fill="none" stroke="${D[0]}" stroke-width="13" stroke-dasharray="66 20.4"/>` + cercle(0, 0, 32, D[2]) + cercle(0, 0, 23, N, 0) + etoile(4, 16, 4, '#fff', -90, 0),
  'Missile arcanique': lame(-26, 46, 135, 66, 14, A[2]) + lame(-46, 14, 135, 58, 12, A[1]) + lame(14, 56, 135, 58, 12, A[1]) + petit(22, -22, .86, 45, poly([[0, -94], [34, -14], [14, 60], [0, 40], [-14, 60], [-34, -14]], A[0]) + poly([[0, -94], [-34, -14], [-14, 60], [0, 40]], A[2], N, 0) + poly([[34, -14], [14, 60], [0, 40], [8, -10]], A[1], N, 0)),
  'Saignée': petit(4, 6, .82, 0, goutte(S)) + g('rotate(-38)', poly([[-100, -4], [0, -13], [100, 0], [0, 13]], '#fff')) + petit(66, 60, .2, 0, goutte(S)),
  'Grosse boule de feu': eclats(F, 10, 58, 17, 40, 8) + cercle(0, 0, 66, F[0]) + d('M-50 -30C-20 -66 46 -56 58 -8C30 -40 -6 -34 -20 -4C-10 26 22 28 34 12C30 48 -26 50 -46 16C-54 2 -56 -16 -50 -30Z', F[2], N, 0) + cercle(6, 2, 13, '#fff', 0),
  'Tornade glacée': tornade(G) + petit(-66, 34, .3, 10, flocon(G)) + petit(64, 22, .26, 30, flocon(G)),
  'Tempête': petit(-42, 48, .46, 8, eclairF(E)) + petit(4, 56, .5, 8, eclairF(E)) + petit(48, 46, .42, 8, eclairF(E)) + nuage,
  'Faille': g('rotate(14)', dechirure(A)) + petit(-62, -46, .26, 0, etoile(4, 94, 22, A[2], -90, 24)) + petit(64, 52, .22, 0, etoile(4, 94, 22, '#fff', -90, 24)),
  'Éclipse': etoile(12, 97, 62, L[0], -90) + etoile(12, 82, 58, '#fff', -75, 0) + cercle(0, 0, 54, N, 0) + `<path d="M-46 -28A54 54 0 0 1 28 -46A66 66 0 0 0 -46 -28Z" fill="${D[0]}"/>` + petit(38, -38, .3, 0, etoile(4, 94, 20, '#fff', -90, 0)),
  'Singularité': lame(0, 0, -28, 104, 11, S[0]) + lame(0, 0, 152, 104, 11, S[0]) + lame(0, 0, 40, 98, 9, S[2]) + lame(0, 0, 220, 98, 9, S[2]) + lame(0, 0, 98, 100, 10, D[0]) + lame(0, 0, 278, 100, 10, D[0]) + cercle(0, 0, 42, S[0]) + cercle(0, 0, 31, N, 0) + `<path d="M-22 -10A25 25 0 0 1 14 -20A30 30 0 0 0 -22 -10Z" fill="#fff"/>`,
  'Cercle de lames': [0, 1, 2, 3, 4, 5].map(i => g(`rotate(${i * 60})`, d('M-14 -36C-24 -66 -8 -90 24 -98C16 -78 22 -60 20 -36Z', A[0]), d('M-14 -36C-24 -66 -8 -90 24 -98C2 -80 0 -60 2 -36Z', A[2], N, 0))).join('') + `<circle r="30" fill="${N}" stroke="${A[0]}" stroke-width="9"/>` + etoile(4, 20, 6, '#fff', -90, 0),
  'Orbes chercheurs': [0, 1, 2].map(i => { const a = i * 120 - 90, [x, y] = pt(a, 52); return orbe(f(x), f(y), 26, a + 100 + 180, A); }).join('') + etoile(4, 24, 8, '#fff', -90, 7),
  'Tapis de feu': anneau(F, 54, 90, 30) + petit(-48, 18, .5, -6, flamme(F)) + petit(48, 18, .5, 6, flamme(F)) + petit(0, 0, .72, 0, flamme(F)),
  'Jugement': etoile(10, 66, 44, L[1], -90).replace('<path', '<path transform="translate(0 48) scale(1.35 .5)"') + poly([[-34, -98], [34, -98], [16, 50], [-16, 50]], L[2], N, 0).replace('fill="#ffffff"', 'fill="#fff" fill-opacity=".35"') + petit(0, -6, .92, 0, epee(L)),
  'Tornade de feu': tornade(F) + petit(-66, 38, .3, -10, flamme(F)) + petit(62, 26, .34, 10, flamme(F)),
  'Trou noir': g('rotate(-20)', `<ellipse rx="98" ry="30" fill="${D[1]}" stroke="${N}" stroke-width="9" paint-order="stroke"/><ellipse rx="84" ry="20" fill="${D[2]}"/>`, cercle(0, 0, 50, D[0]), cercle(0, 0, 41, N, 0), `<path d="M-98 0A98 30 0 0 0 98 0A84 14 0 0 1 -98 0Z" fill="${D[0]}" stroke="${N}" stroke-width="7" paint-order="stroke"/><path d="M-80 8A84 22 0 0 0 80 8A84 12 0 0 1 -80 8Z" fill="#fff"/>`),
  'Soleil ardent': [0, 1, 2, 3, 4, 5, 6, 7].map(i => g(`rotate(${i * 45})`, d('M-22 -46C-22 -70 -4 -76 12 -98C12 -80 26 -66 22 -46Z', i % 2 ? L[0] : F[0]))).join('') + cercle(0, 0, 54, F[0]) + cercle(-5, -5, 42, L[0], 0) + cercle(-10, -10, 24, '#fff', 0),
  'Bouclier de givre': bouclier(G) + petit(0, -6, .5, 0, flocon(['#ffffff', '#fff', '#fff'])),
  'Pics de givre': anneau(G, 66, 88, 20) + pointe(-50, 66, 78, 20, -20, G) + pointe(50, 66, 86, 20, 20, G) + pointe(-20, 72, 122, 23, -7, G) + pointe(22, 74, 150, 25, 6, G),
  'Cristaux': [-90, -30, 30, 90, 150, 210].map((a, i) => g(`rotate(${a + 90}) translate(0 -54) scale(${i % 2 ? .4 : .48})`, cristal(i % 2 ? E : G, 94, 46))).join('') + petit(0, 0, .42, 0, etoile(8, 94, 40, '#fff', -90, 18)),
  'Rayon écarlate': g('rotate(-32)', poly([[-60, -15], [98, -30], [84, 0], [98, 30], [-60, 15]], S[0]), poly([[-60, -5], [92, -12], [86, 0], [92, 12], [-60, 5]], '#fff', N, 0)) + petit(-46, 30, .52, 0, goutte(S)) + petit(38, 40, .16, 0, goutte(S)) + petit(4, -46, .13, 0, goutte(S)),
  'Pluie de météores': [[-40, 8, .56], [44, -26, .46], [28, 58, .5]].map(([x, y, s]) => petit(x, y, s, 0, lame(10, -14, -58, 118, 34, F[1], 14) + lame(4, -8, -58, 96, 22, F[2], 0) + petit(0, 6, .5, 20, rocher([T[0], T[1], F[2]])))).join(''),
  'Pilier de roche': anneau(T, 72, 82, 18) + poly([[-32, 74], [-38, -48], [-16, -90], [22, -96], [40, -52], [34, 74]], T[0]) + poly([[-32, 74], [-38, -48], [-16, -90], [-6, -44], [-10, 74]], T[2], N, 0) + poly([[34, 74], [40, -52], [22, -96], [14, -46], [14, 74]], T[1], N, 0) + trait('M-36 -8L12 4L37 -10M-34 38L12 46L35 36', N, 5, false) + debris(T),
  'Mur de flammes': petit(-56, 2, .62, -4, flamme(F)) + petit(56, 2, .62, 4, flamme(F)) + petit(0, -12, .8, 0, flamme(F)) + poly([[-96, 58], [96, 50], [90, 78], [-90, 84]], F[1]),
  'Éclipse éternelle': [0, 1, 2, 3, 4, 5, 6, 7, 8].map(i => { const a = -180 + i * 22.5; const [x, y] = pt(a, 46); return lame(f(x), f(y) + 8, a, 48 - Math.abs(i - 4) * 5, 11, i % 2 ? L[2] : L[0]); }).join('') + cercle(0, 10, 58, D[0]) + cercle(0, 10, 49, N, 0) + d('M-42 10C-20 -20 20 -20 42 10C20 40 -20 40 -42 10Z', '#fff', N, 0) + cercle(0, 10, 19, D[0], 0) + d('M0 -8L6 10L0 28L-6 10Z', N, N, 0),
  'Ouragan primordial': [0, 1, 2, 3].map(i => g(`rotate(${i * 90})`, d('M0 -20C40 -30 50 -78 4 -96C62 -96 98 -40 78 6C66 -24 36 -30 20 0Z', i % 2 ? V[0] : V[2]))).join('') + [45, 165, 285].map(a => g(`rotate(${a}) translate(0 -66) scale(.34)`, eclairF(E))).join('') + cercle(0, 0, 21, N, 9) + cercle(0, 0, 13, E[0], 0),
  'Cœur de singularité': g('rotate(-18)', `<ellipse rx="98" ry="28" fill="none" stroke="${N}" stroke-width="22"/><ellipse rx="98" ry="28" fill="none" stroke="${D[0]}" stroke-width="12"/>`) + d('M0 84C-46 48 -76 16 -70 -26C-64 -68 -18 -74 0 -38C18 -74 64 -68 70 -26C76 16 46 48 0 84Z', S[0]) + d('M0 84C46 48 76 16 70 -26C66 -56 42 -66 24 -58C50 -40 44 20 0 84Z', S[1], N, 0) + poly([[2, -38], [-14, -10], [8, 4], [-10, 34], [2, 62], [24, 30], [14, 24], [30, -2], [8, -14]], N, N, 0) + d('M-54 -30C-52 -50 -38 -54 -28 -52C-40 -44 -46 -34 -46 -18Z', '#fff', N, 0) + g('rotate(-18)', `<path d="M-98 0A98 28 0 0 0 98 0" fill="none" stroke="${N}" stroke-width="22"/><path d="M-98 0A98 28 0 0 0 98 0" fill="none" stroke="${D[2]}" stroke-width="11"/>`),
  'Jugement dernier': `<ellipse cy="-70" rx="54" ry="15" fill="none" stroke="${N}" stroke-width="20"/><ellipse cy="-70" rx="54" ry="15" fill="none" stroke="${L[0]}" stroke-width="10"/>` + d('M-8 -6C-40 -58 -78 -52 -98 -28C-82 -24 -78 -18 -92 -4C-72 -4 -66 6 -74 20C-48 20 -24 18 -8 6Z', '#fff') + d('M8 -6C40 -58 78 -52 98 -28C82 -24 78 -18 92 -4C72 -4 66 6 74 20C48 20 24 18 8 6Z', '#fff') + petit(0, 6, .9, 0, epee(L)) + petit(-46, 52, .42, 14, epee(L)) + petit(46, 52, .42, -14, epee(L)),
  'Fusion nucléaire': d('M-22 74C-12 40 -14 20 -20 0H20C14 20 12 40 22 74Z', F[2]) + d('M-52 82C-46 60 -28 66 -20 70C-8 56 10 56 20 70C30 64 48 62 52 82Z', F[0]) + `<ellipse cy="14" rx="46" ry="11" fill="${F[0]}" stroke="${N}" stroke-width="9" paint-order="stroke"/>` + d('M-60 2C-98 0 -98 -48 -62 -50C-56 -90 -8 -104 8 -80C42 -100 72 -70 64 -46C98 -40 94 2 58 2Z', F[0]) + d('M-60 2C-98 0 -98 -48 -62 -50C-66 -28 -40 -14 -20 -22C10 -4 48 -12 64 -46C98 -40 94 2 58 2Z', F[1], N, 0) + d('M-38 -52C-30 -76 -8 -82 4 -66C-12 -66 -24 -60 -30 -46Z', '#fff', N, 0),
  'Croissant de lune': lame(-30, 40, 138, 84, 16, U[1]) + lame(-52, 6, 138, 58, 12, U[2]) + lame(14, 60, 138, 58, 12, U[2]) + petit(18, -16, .78, -30, lune(U)),
  'Berceuse': anneau(U, 62, 88, 22) + petit(-14, -8, .74, 0, lune(U)) + zed(44, -52, .34) + zed(72, -84, .2) + zed(38, 4, .22),
  'Marée haute': d('M-96 40C-78 -30 -20 -84 52 -66C92 -54 98 -8 66 4C44 10 26 -6 34 -26C0 -22 -6 20 30 44C52 58 80 56 98 50C92 84 40 96 -10 90C-52 86 -90 74 -96 40Z', U[1]) + d('M-96 40C-78 -30 -20 -84 52 -66C70 -60 82 -46 82 -30C60 -56 10 -44 -14 -6C-34 26 -14 66 20 90C-40 92 -92 76 -96 40Z', U[0], N, 0) + d('M52 -66C92 -54 98 -8 66 4C82 -14 78 -44 40 -50C10 -54 -30 -36 -52 6C-44 -40 0 -80 52 -66Z', '#fff', N, 0) + petit(62, -14, .3, 0, lune(U)),
  'Clair de lune': [0, 1, 2, 3, 4, 5, 6, 7].map(i => g(`rotate(${i * 45 + 22})`, poly([[-9, -52], [0, -100], [9, -52]], i % 2 ? L[0] : U[2]))).join('') + cercle(0, 0, 62, U[1]) + petit(0, 0, .6, 0, lune(['#ffffff', U[0], '#ffffff'])),
};

// ---------------------------------------------------------------- élément × forme
const FORME = {
  projectile: (e, c) => lame(-22, 40, 138, 94, 20, c[1]) + lame(-46, 8, 138, 62, 13, c[2]) + lame(16, 58, 138, 66, 13, c[2]) + petit(22, -20, .68, 0, e),
  rayon: (e, c) => g('rotate(-34)', poly([[-50, -14], [100, -32], [86, 0], [100, 32], [-50, 14]], c[0]), poly([[-50, -4], [94, -12], [88, 0], [94, 12], [-50, 4]], '#fff', N, 0)) + petit(-40, 28, .56, 0, e),
  cercle: (e, c) => anneau(c, 60, 90, 27) + petit(0, -8, .74, 0, e),
  nova: (e, c) => eclats(c, 8, 56, 14, 42, 22.5) + petit(0, 0, .56, 0, e),
  pluie: (e, c) => [[-44, 26, .4], [44, 6, .4], [4, 62, .36]].map(([x, y, s]) => lame(x + 6, y - 24, -72, 66, 11, c[1]) + petit(x, y, s, 0, e)).join(''),
  orbes: (e, c) => [0, 1, 2].map(i => { const a = i * 120 - 90, [x, y] = pt(a, 68); return orbe(f(x), f(y), 17, a - 80, c); }).join('') + petit(0, 0, .5, 0, e),
  mur: (e, c) => [-62, 0, 62].map((x, i) => poly([[x - 27, 84], [x - 27, -44 - (i % 2) * 24], [x, -66 - (i % 2) * 24], [x + 27, -44 - (i % 2) * 24], [x + 27, 84]], i % 2 ? c[0] : c[1])).join('') + petit(0, 10, .5, 0, e),
  bouclier: (e, c) => bouclier([c[1], c[0], c[1]]) + petit(0, -6, .54, 0, e),
  faille: (e, c) => g('rotate(14)', dechirure(c)) + petit(-46, 42, .42, 0, e),
};
const ELS = Object.keys(P), FORMES = Object.keys(FORME);
const cases = [...Object.values(R), ...ELS.flatMap(e => FORMES.map(m => FORME[m](el(e), P[e]))), ...ELS.map(el)];

(async () => {
  const lignes = Math.ceil(cases.length / COLS);
  const html = `<body style="margin:0;background:transparent"><div style="display:grid;grid-template-columns:repeat(${COLS},${CASE}px);width:${COLS * CASE}px">` + cases.map(s => `<svg width="${CASE}" height="${CASE}" viewBox="-110 -110 220 220" style="display:block">${s}</svg>`).join('') + '</div></body>';
  const nav = await chromium.launch();
  const page = await nav.newPage({ viewport: { width: COLS * CASE, height: lignes * CASE } });
  await page.setContent(html);
  await page.screenshot({ path: path.join(__dirname, '../../assets/ui/sorts.png'), omitBackground: true });
  await nav.close();
  console.log(cases.length, 'logos,', Object.keys(R).length, 'recettes,', COLS + '×' + lignes);
})();
