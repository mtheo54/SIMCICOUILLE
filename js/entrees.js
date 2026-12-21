/* entrees.js — clavier et souris (touches physiques : ZQSD sur clavier français = WASD sur clavier anglais). */
export const IN = { touches: new Set(), appuis: new Set(), relaches: new Set(), boutons: [false, false, false], clics: [false, false, false], finClics: [false, false, false], dx: 0, dy: 0, molette: 0, verrou: false, bloque: false, sansVerrou: false };

let cible = null;
export function initEntrees(canvas) {
  cible = canvas;
  addEventListener('keydown', e => {
    if (e.target.closest?.('input,textarea')) return;
    if (['Tab', 'Space', 'ControlLeft', 'AltLeft'].includes(e.code) || e.code.startsWith('Digit')) e.preventDefault();
    if (!IN.touches.has(e.code)) IN.appuis.add(e.code);
    IN.touches.add(e.code);
  });
  addEventListener('keyup', e => { IN.touches.delete(e.code); IN.relaches.add(e.code); });
  addEventListener('blur', () => { IN.touches.clear(); IN.boutons = [false, false, false]; });
  canvas.addEventListener('mousedown', e => {
    if (IN.bloque) return;
    if (!IN.verrou) { canvas.requestPointerLock?.(); }
    IN.boutons[e.button] = true; IN.clics[e.button] = true;
  });
  addEventListener('mouseup', e => { if (IN.boutons[e.button]) IN.finClics[e.button] = true; IN.boutons[e.button] = false; });
  addEventListener('mousemove', e => { if (IN.verrou || (IN.sansVerrou && !IN.bloque)) { IN.dx += e.movementX; IN.dy += e.movementY; } });
  // si la page interdit de verrouiller la souris (cadre protégé), on joue avec le curseur visible
  document.addEventListener('pointerlockerror', () => { IN.sansVerrou = true; });
  addEventListener('wheel', e => { if (IN.verrou || IN.sansVerrou) { IN.molette += Math.sign(e.deltaY); e.preventDefault(); } }, { passive: false });
  addEventListener('contextmenu', e => e.preventDefault());
  document.addEventListener('pointerlockchange', () => { IN.verrou = document.pointerLockElement === canvas; if (!IN.verrou) IN.boutons = [false, false, false]; });
}
export function verrouiller() { cible?.requestPointerLock?.(); }
export function liberer() { if (document.pointerLockElement) document.exitPointerLock(); }
export const tient = c => IN.touches.has(c);
export const appui = c => IN.appuis.has(c);
/* fin d'image : on vide les événements ponctuels */
export function finImage() { IN.appuis.clear(); IN.relaches.clear(); IN.clics = [false, false, false]; IN.finClics = [false, false, false]; IN.dx = IN.dy = 0; IN.molette = 0; }

/* nom affiché d'une touche, selon la disposition du clavier quand le navigateur la connaît (AZERTY sinon) */
const AZ = { KeyW: 'Z', KeyA: 'Q', KeyQ: 'A', KeyZ: 'W', Semicolon: 'M' };
let carte = null;
navigator.keyboard?.getLayoutMap?.().then(m => { carte = m; }).catch(() => {});
export function nomTouche(code) {
  if (carte && carte.get(code)) return carte.get(code).toUpperCase();
  if (AZ[code]) return AZ[code];
  return { Space: 'Espace', ShiftLeft: 'Maj', ControlLeft: 'Ctrl', Tab: 'Tab', Escape: 'Échap' }[code] || code.replace(/^Key|^Digit/, '');
}
