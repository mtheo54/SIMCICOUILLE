/* places.js — ce qu'est chaque bâtiment (banque, commissariat, café, immeuble…), son icône, sa porte d'entrée.
   Partagé par la carte, le GPS, les intérieurs et les braquages. */
import {TYPES,TILE,typeOf} from './buildings.js';
import {zones} from './city.js';

export const KINDS={
 bank:{n:'Banque',ic:'🏦',col:'#2fa866',imp:3},police:{n:'Commissariat',ic:'🚓',col:'#3d6fe0',imp:3},hospital:{n:'Hôpital',ic:'🏥',col:'#e24b4b',imp:3},
 fire:{n:'Caserne de pompiers',ic:'🚒',col:'#e2742d',imp:2},gas:{n:'Station-service',ic:'⛽',col:'#e9b81c',imp:2},shop:{n:'Magasin',ic:'🛒',col:'#b26df0',imp:2},
 food:{n:'Café · restaurant',ic:'☕',col:'#ef8f3a',imp:2},pharma:{n:'Pharmacie',ic:'💊',col:'#25b86b',imp:2},hotel:{n:'Hôtel',ic:'🏨',col:'#c8a24a',imp:2},
 school:{n:'École',ic:'🏫',col:'#5aa0d6',imp:1},museum:{n:'Musée',ic:'🏛️',col:'#b89a6a',imp:2},cinema:{n:'Cinéma',ic:'🎬',col:'#d64a8a',imp:1},
 arcade:{n:'Salle d’arcade',ic:'🕹️',col:'#ff4fd8',imp:1},church:{n:'Église',ic:'⛪',col:'#a89c8a',imp:1},townhall:{n:'Mairie',ic:'🏛️',col:'#6a7fc0',imp:2},
 station:{n:'Gare',ic:'🚉',col:'#8a8f99',imp:2},library:{n:'Bibliothèque',ic:'📚',col:'#7a6ad0',imp:1},culture:{n:'Salle de spectacle',ic:'🎵',col:'#c04ad0',imp:1},
 office:{n:'Bureaux',ic:'💼',col:'#6e8199',imp:0},apart:{n:'Immeuble',ic:'🏢',col:'#9a8a78',imp:0},house:{n:'Maison',ic:'🏠',col:'#b49a80',imp:0},
 factory:{n:'Usine',ic:'🏭',col:'#7d7466',imp:0},gym:{n:'Salle de sport',ic:'🏋️',col:'#e05050',imp:1}};
/* couleur de fond des bâtiments sans genre particulier, par catégorie */
export const CATCOL={res:'#a58f78',com:'#9a6fc0',off:'#6f8299',sky:'#5f7594',ind:'#7d7466',pub:'#6a7fc0',cul:'#b25aa8',lei:'#4f8a45',mon:'#c9b98a',nrj:'#7aa0a8',oni:'#b07ad8'};
const RULES=[[/bank|banque/,'bank'],[/police|commissariat/,'police'],[/hospital|hopital|clinic/,'hospital'],[/fire_station|fire-station|pompiers/,'fire'],[/gas_station|gas-station/,'gas'],
 [/pharmac/,'pharma'],[/cafe|coffee|restaurant|pizza|fast_food|ramen|donut|ice_cream|bakery|diner/,'food'],[/hotel/,'hotel'],[/school|ecole|universit/,'school'],
 [/museum|musee|exhibition/,'museum'],[/cinema|multiplex/,'cinema'],[/arcade/,'arcade'],[/church|cathedral|chapel|baroque/,'church'],[/mairie|parlement|town_hall|city_hall|capitol/,'townhall'],
 [/train_station|gare/,'station'],[/bibliotheque|library/,'library'],[/studio|salleconcert|radio|dome|opera|theat/,'culture']];
const cache=new Map();
export function kindOf(id){let k=cache.get(id);if(k!==undefined)return k;const t=typeOf(id);if(!t)return null;const s=id.toLowerCase();k=null;
 for(const [re,v] of RULES)if(re.test(s)){k=v;break}
 if(!k){const c=t.cat;if(c==='com')k='shop';else if(c==='off')k='office';else if(c==='sky')k=/apartment|panel|hong|resid|tower_block/.test(s)?'apart':'office';
  else if(c==='res')k=/pavillon|chalet|villa|house|maison|cottage|bungalow|cabin/.test(s)&&!/storey_house_block/.test(s)?'house':'apart';else if(c==='ind')k=/ferme|farm/.test(s)?null:'factory';else if(c==='pub')k='townhall';else if(c==='cul')k='culture'}
 if(/maisonsdeville|three_storey_house|two_storey_house/.test(s))k='house';
 cache.set(id,k);return k}
export function catOf(id){return typeOf(id)?.cat||'res'}
/* rectangle monde d'un bâtiment */
export function rectOf(z,b){const [w,d]=z.dims(b);return{x0:z.ox+b.x*TILE,z0:z.oz+b.z*TILE,x1:z.ox+(b.x+w)*TILE,z1:z.oz+(b.z+d)*TILE,w:w*TILE,d:d*TILE}}
/* porte : milieu du côté qui donne sur la route la plus proche (sinon la façade du modèle) */
export function doorOf(z,b){if(b._door&&b._door.v===b.r)return b._door;const R=rectOf(z,b),cx=(R.x0+R.x1)/2,cz=(R.z0+R.z1)/2;
 // façade du modèle (rotation par quarts de tour : 0 = +z, 1 = +x, 2 = −z, 3 = −x)
 const side=((b.r||0)%4+4)%4;
 const o=[[cx,R.z1,0,1],[R.x1,cz,1,0],[cx,R.z0,0,-1],[R.x0,cz,-1,0]][side];b._door={x:o[0],z:o[1],nx:o[2],nz:o[3],side,v:b.r};return b._door}
/* tous les lieux (bâtiments) connus, filtrés */
export function* allPlaces(f){for(const z of zones.values())for(const b of z.b){const k=kindOf(b.t);if(!k)continue;if(f&&!f(k,b,z))continue;yield{z,b,k}}}
export function placeName(z,b,k){const t=typeOf(b.t),K=KINDS[k];if(!K)return t?.name||'Bâtiment';if(k==='apart'||k==='house'||k==='office')return t?.name||K.n;return K.n+(t&&!new RegExp(K.n,'i').test(t.name)?' · '+t.name:'')}
export function nearestPlace(x,z,R,f){let best=null,bd=R;for(const p of allPlaces(f)){const r=rectOf(p.z,p.b),dx=Math.max(r.x0-x,0,x-r.x1),dz=Math.max(r.z0-z,0,z-r.z1),d=Math.hypot(dx,dz);if(d<bd){bd=d;best=p}}return best}
