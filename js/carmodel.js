/* carmodel.js — générateur de véhicules détaillés (aucun fichier 3D : tout est construit en code).
   Carrosserie « lissée » par sections successives (super-ellipses) avec passages de roue découpés, habitacle creux
   (sièges, planche de bord, volant visibles à travers les vitres), pavillon vitré (pare-brise, vitres latérales,
   lunette, montants A/B/C), peinture vernie à reflets, chrome, optiques avant / arrière lumineuses, calandre,
   boucliers, rétroviseurs, plaques, échappements, roues (pneu à flanc bombé, jante à rayons, disque, étrier).
   Livrées (police, taxi, ambulance, pompiers, bus) peintes dans une texture qui suit la carrosserie.
   Repère : +z vers l'avant, +x vers la gauche du conducteur, y vers le haut, roues posées sur y = 0. */
import * as THREE from '../vendor/three.module.min.js';
import {mergeGeometries} from '../vendor/addons/utils/BufferGeometryUtils.js';

const clamp=(v,a,b)=>v<a?a:v>b?b:v,lerp=(a,b,t)=>a+(b-a)*t,sm=(a,b,x)=>{const t=clamp((x-a)/(b-a),0,1);return t*t*(3-2*t)};
const sp=(v,e)=>Math.sign(v)*Math.pow(Math.abs(v),e);

/* ======================= Matériaux ======================= */
export const MKEYS=['paint','glass','trim','chrome','head','drl','tail','interior','grille','tire','rim','disc','plate','dark','bred','bblue','amber'];
let M0=null;
/* les matériaux qui ne sont pas la peinture ignorent la couleur d'instance (circulation instanciée) */
function noInst(m){m.onBeforeCompile=s=>{s.vertexShader=s.vertexShader.replace('#include <color_vertex>','#if defined( USE_COLOR ) || defined( USE_INSTANCING_COLOR )\n vColor = vec3( 1.0 );\n#endif')};m.customProgramCacheKey=()=>'noinst';return m}
export function carMats(){if(M0)return M0;const S=(o)=>noInst(new THREE.MeshStandardMaterial(o)),P=(o)=>noInst(new THREE.MeshPhysicalMaterial(o));
 M0={glass:P({color:0x0a1014,metalness:0,roughness:.03,transparent:true,opacity:.6,envMapIntensity:2.4,clearcoat:1,clearcoatRoughness:0,depthWrite:false}),
  trim:S({color:0x0f1012,roughness:.5,metalness:.1}),chrome:S({color:0xe8ebef,roughness:.09,metalness:1,envMapIntensity:1.6}),
  head:P({color:0xd8e0e8,roughness:.04,metalness:.6,emissive:0xfff3dc,emissiveIntensity:0,clearcoat:1,envMapIntensity:2}),
  tail:P({color:0x3c0303,roughness:.08,metalness:.1,emissive:0xff1608,emissiveIntensity:.32,clearcoat:1,transparent:false}),
  interior:S({color:0x18191c,roughness:.9}),grille:S({color:0x0b0b0c,roughness:.45,metalness:.5}),
  tire:S({color:0x161616,roughness:.93}),rim:S({color:0xc9cdd3,roughness:.22,metalness:1,envMapIntensity:1.4}),disc:S({color:0x6a6e73,roughness:.4,metalness:.85}),
  plate:S({color:0xffffff,roughness:.45}),drl:S({color:0xffffff,emissive:0xeaf2ff,emissiveIntensity:1.4}),dark:S({color:0x050505,roughness:1}),
  bred:S({color:0x400000,emissive:0xff1010,emissiveIntensity:0}),bblue:S({color:0x000840,emissive:0x1a40ff,emissiveIntensity:0}),amber:S({color:0x553000,emissive:0xff9a10,emissiveIntensity:.3})};
 M0.rimDark=S({color:0x24262a,roughness:.3,metalness:.9});M0.rimGold=S({color:0xb08a3a,roughness:.25,metalness:1});
 M0.plate.map=plateTex();return M0}
/* éclairage nocturne partagé (phares / feux de toutes les voitures instanciées) */
export function carNight(k){const m=carMats();m.head.emissiveIntensity=k*2.2;m.tail.emissiveIntensity=.32+k*.9}
function plateTex(){const c=document.createElement('canvas');c.width=256;c.height=64;const x=c.getContext('2d');x.fillStyle='#f4f4f0';x.fillRect(0,0,256,64);x.fillStyle='#1d3ea8';x.fillRect(0,0,26,64);x.fillRect(230,0,26,64);
 x.fillStyle='#111';x.font='bold 40px monospace';x.textAlign='center';x.textBaseline='middle';x.fillText('DS-972-VR',128,34);x.strokeStyle='#111';x.lineWidth=3;x.strokeRect(2,2,252,60);const t=new THREE.CanvasTexture(c);t.colorSpace=THREE.SRGBColorSpace;return t}

/* ======================= Gabarits ======================= */
/* t : 0 = arrière, 1 = avant (fraction de la longueur). Hauteurs en fraction de H sauf mention. */
const BASE={n:4.2,pF:7,pR:7,pvF:5,pvR:5,clr:.15,R:.33,tw:.23,tail:.65,beltR:.65,beltF:.63,nose:.55,cowl:.64,wsTop:.47,rTop:.24,deck:.12,tumble:.13,floor:.32,bPil:[.355],sideFrom:0,rim:'5',roofCol:null,wing:0};
export const STYLES={
 sedan:{},
 limo:{cowl:.73,wsTop:.66,rTop:.15,deck:.08,bPil:[.5,.36,.24]},
 hatch:{tail:.66,beltR:.64,rTop:.1,deck:.025,cowl:.66,wsTop:.5,bPil:[.37],pR:9},
 wagon:{rTop:.07,deck:.02,tail:.66,bPil:[.42,.24]},
 coupe:{nose:.44,beltF:.6,beltR:.62,tail:.62,cowl:.6,wsTop:.43,rTop:.3,deck:.16,bPil:[.33],tumble:.16,n:3.8,R:.35,rim:'10'},
 sports:{nose:.4,beltF:.62,beltR:.66,tail:.64,clr:.11,cowl:.58,wsTop:.42,rTop:.32,deck:.18,bPil:[],tumble:.2,n:3.4,pF:5,R:.35,tw:.28,rim:'y',wing:0},
 super:{nose:.4,beltF:.66,beltR:.72,tail:.7,clr:.1,cowl:.6,wsTop:.47,rTop:.35,deck:.2,bPil:[],tumble:.22,n:3,pF:4.5,pvF:3.5,R:.36,tw:.3,rim:'y',wing:1,roofCol:0x111111},
 convertible:{nose:.44,beltF:.6,beltR:.63,tail:.63,cowl:.6,wsTop:.52,rTop:.52,deck:.5,open:1,bPil:[],rim:'10'},
 suv:{clr:.22,R:.38,tw:.26,n:5,nose:.55,beltF:.6,beltR:.62,tail:.66,cowl:.7,wsTop:.56,rTop:.07,deck:.02,tumble:.1,floor:.36,bPil:[.42,.23],rails:1,rim:'6'},
 minivan:{clr:.17,n:5,nose:.46,beltF:.5,beltR:.54,tail:.56,cowl:.79,wsTop:.61,rTop:.05,deck:.015,tumble:.08,bPil:[.55,.3],rim:'5'},
 pickup:{clr:.24,R:.39,tw:.27,n:6,nose:.58,beltF:.58,beltR:.56,tail:.56,cowl:.72,wsTop:.62,rTop:.47,deck:.43,bed:[.02,.41],tumble:.06,bPil:[.55],rim:'6'},
 kei:{clr:.16,R:.29,n:6.5,pF:10,pR:12,pvF:7,nose:.46,beltF:.5,beltR:.52,tail:.6,cowl:.84,wsTop:.72,rTop:.05,deck:.015,tumble:.05,bPil:[.47],rim:'s'},
 mini:{clr:.13,R:.28,n:4.5,nose:.52,beltF:.58,beltR:.6,tail:.6,cowl:.7,wsTop:.6,rTop:.13,deck:.05,tumble:.06,bPil:[.4],rim:'s',roofCol:0xf2f2f2},
 retro:{clr:.17,R:.31,n:2.7,pF:3.4,pR:3.4,pvF:3,pvR:3,nose:.5,beltF:.56,beltR:.56,tail:.5,cowl:.66,wsTop:.55,rTop:.22,deck:.08,tumble:.18,bPil:[.42],rim:'s'},
 van:{clr:.18,R:.36,tw:.24,n:7,pF:6,pR:14,pvF:4,pvR:12,nose:.38,beltF:.42,beltR:.46,tail:.98,cowl:.86,wsTop:.75,rTop:.03,deck:.008,tumble:.03,floor:.26,bPil:[.66],sideFrom:.63,rim:'s'},
 bus:{clr:.12,R:.5,tw:.3,n:12,pF:14,pR:14,pvF:9,pvR:9,nose:.3,beltF:.34,beltR:.36,tail:.38,cowl:.988,wsTop:.955,rTop:.025,deck:.006,tumble:.012,floor:.12,bPil:[.83,.66,.49,.32,.15],rim:'t',fo:2.6,ro:3.2},
 truck:{clr:.2,R:.5,tw:.3,n:8,pF:7,pR:14,pvF:5,pvR:14,nose:.34,beltF:.34,beltR:.3,tail:.3,cowl:.965,wsTop:.89,rTop:.79,deck:.775,tumble:.03,floor:.2,bPil:[],box:[.01,.765,.26,1],rim:'t',fo:1.3,ro:2.3},
 fire:{clr:.2,R:.52,tw:.32,n:8,pF:7,pR:14,pvF:5,pvR:14,nose:.36,beltF:.36,beltR:.32,tail:.32,cowl:.97,wsTop:.9,rTop:.72,deck:.7,tumble:.03,floor:.2,bPil:[.82],box:[.01,.69,.27,.86],ladder:1,rim:'t',fo:1.5,ro:2.2},
 ambulance:{clr:.18,R:.37,tw:.25,n:7,pF:6,pR:14,pvF:4,pvR:14,nose:.4,beltF:.42,beltR:.42,tail:.4,cowl:.92,wsTop:.82,rTop:.68,deck:.66,tumble:.04,floor:.26,bPil:[],box:[.01,.645,.3,1],rim:'s'}};

/* véhicules du jeu : gabarit, dimensions réelles (m), couleur, options */
export const CARS={
 'black-stretch-limousine':{st:'limo',l:7.6,w:1.95,h:1.46,col:0x0d0e10,rim:'10',chromeTrim:1},
 'supercar-with-scissor-doors':{st:'super',l:4.6,w:2.03,h:1.13,col:0xf2b411,rim:'y'},
 'electric-hypercar':{st:'super',l:4.75,w:2.0,h:1.17,col:0xeff2f5,rim:'y',wing:0,roofCol:0x0c0c0c},
 'luxury-convertible':{st:'convertible',l:4.9,w:1.92,h:1.34,col:0x6e1420,rim:'10'},
 'black-luxury-car':{st:'sedan',l:5.15,w:1.95,h:1.47,col:0x101114,rim:'10',chromeTrim:1},
 'grand-tourer-coupe':{st:'coupe',l:4.8,w:1.95,h:1.33,col:0x23395c},
 'armored-black-suv':{st:'suv',l:5.2,w:2.05,h:1.9,col:0x121315,rim:'6d'},
 'black-sports-car':{st:'sports',l:4.5,w:1.9,h:1.25,col:0x16171a,rim:'yd'},
 'european-police-car':{st:'hatch',l:4.33,w:1.82,h:1.48,col:0xf4f6f8,liv:'police',bar:1},
 'police-suv':{st:'suv',l:4.9,w:1.95,h:1.75,col:0xf4f6f8,liv:'police',bar:1},
 'unmarked-police-sedan':{st:'sedan',l:4.85,w:1.86,h:1.46,col:0x2b2f36,grillLights:1},
 'police-van':{st:'van',l:5.6,w:2.05,h:2.5,col:0xf4f6f8,liv:'police',bar:1},
 'realistic-modern-car':{st:'sedan',l:4.7,w:1.85,h:1.45,col:0x8f969e},
 'blue-hatchback-car':{st:'hatch',l:4.1,w:1.78,h:1.47,col:0x1d4fa8},
 'white-suv':{st:'suv',l:4.7,w:1.9,h:1.7,col:0xeef0f2},
 'blue-pickup-truck':{st:'pickup',l:5.6,w:2.0,h:1.85,col:0x1f3d6b},
 'gray-station-wagon':{st:'wagon',l:4.8,w:1.84,h:1.5,col:0x5d6168},
 'minivan':{st:'minivan',l:5.0,w:1.95,h:1.78,col:0x7a1c1c},
 'red-sedan-car':{st:'sedan',l:4.65,w:1.83,h:1.45,col:0xa8121a},
 'yellow-city-car':{st:'kei',l:3.1,w:1.6,h:1.6,col:0xf2c418},
 'japanese-kei-car':{st:'kei',l:3.4,w:1.48,h:1.75,col:0xdfe7ea,roofCol:0x222222},
 'classic-mini-city-car':{st:'mini',l:3.05,w:1.45,h:1.36,col:0x1b5e35},
 '1990s-compact-hatchback':{st:'hatch',l:3.85,w:1.68,h:1.42,col:0xb8272a,rim:'s',n:6,pF:12,pR:12},
 'vintage-round-economy-car':{st:'retro',l:4.0,w:1.6,h:1.5,col:0x8fb8c4},
 'yellow-taxi-cab':{st:'sedan',l:4.85,w:1.86,h:1.47,col:0xf5c400,liv:'taxi',taxi:1},
 'city-transit-bus':{st:'bus',l:11.8,w:2.55,h:3.1,col:0xeef1f4,liv:'bus'},
 'white-delivery-van':{st:'van',l:5.9,w:2.05,h:2.55,col:0xf2f3f4},
 'white-box-truck':{st:'truck',l:7.6,w:2.45,h:3.3,col:0xf0f1f2},
 'red-paramedic-ambulance':{st:'ambulance',l:6.3,w:2.25,h:2.75,col:0xf6f7f8,liv:'ambulance',bar:2},
 'red-fire-truck':{st:'fire',l:8.6,w:2.5,h:3.2,col:0xb40f12,liv:'fire',bar:2},
 'silver-sedan-car':{st:'sedan',l:4.8,w:1.84,h:1.45,col:0xb9bec5},
 'black-sedan-car':{st:'sedan',l:4.8,w:1.84,h:1.45,col:0x15171a},
 'white-car':{st:'hatch',l:4.3,w:1.8,h:1.45,col:0xf0f1f2}};
export function carSpec(slug){const c=CARS[slug]||CARS['realistic-modern-car'];return{...BASE,...STYLES[c.st],...c}}

/* ======================= Construction ======================= */
function interp(K,t){if(t<=K[0][0])return K[0][1];for(let i=1;i<K.length;i++)if(t<=K[i][0]){const [a,ya]=K[i-1],[b,yb]=K[i],u=(t-a)/(b-a||1);return lerp(ya,yb,(1-Math.cos(u*Math.PI))/2)}return K[K.length-1][1]}
function geoOf(P,N,UV,I){const g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.Float32BufferAttribute(P,3));if(UV)g.setAttribute('uv',new THREE.Float32BufferAttribute(UV,2));g.setIndex(I);if(N)g.setAttribute('normal',new THREE.Float32BufferAttribute(N,3));else g.computeVertexNormals();return g}
/* découpe d'une géométrie indexée en sous-géométries par matériau (tri par triangle) */
function splitBy(g,keyOf){const P=g.attributes.position.array,N=g.attributes.normal.array,U=g.attributes.uv?.array,I=g.index.array,out={};const a=new THREE.Vector3(),b=new THREE.Vector3(),c=new THREE.Vector3(),n=new THREE.Vector3(),m=new THREE.Vector3();
 for(let t=0;t<I.length;t+=3){const i0=I[t],i1=I[t+1],i2=I[t+2];a.fromArray(P,i0*3);b.fromArray(P,i1*3);c.fromArray(P,i2*3);n.subVectors(c,b).cross(m.subVectors(a,b));const ar=n.length();if(ar<1e-9)continue;n.divideScalar(ar);
  m.copy(a).add(b).add(c).divideScalar(3);const k=keyOf(m,n,i0,i1,i2);if(!k)continue;(out[k]||(out[k]=[])).push(i0,i1,i2)}
 const res={};for(const [k,L] of Object.entries(out)){const map=new Map(),p=[],nn=[],uu=[],ii=[];for(const i of L){let j=map.get(i);if(j===undefined){j=p.length/3;map.set(i,j);p.push(P[i*3],P[i*3+1],P[i*3+2]);nn.push(N[i*3],N[i*3+1],N[i*3+2]);if(U)uu.push(U[i*2],U[i*2+1]);else uu.push(0,0)}ii.push(j)}
  res[k]=geoOf(p,nn,uu,ii)}return res}
const norm=g=>{const o=g.index?g:g;for(const k of Object.keys(o.attributes))if(!['position','normal','uv'].includes(k))o.deleteAttribute(k);if(!o.attributes.uv)o.setAttribute('uv',new THREE.Float32BufferAttribute(new Float32Array(o.attributes.position.count*2),2));if(!o.index){const n=o.attributes.position.count,I=[];for(let i=0;i<n;i++)I.push(i);o.setIndex(I)}return o};
function put(parts,k,g,x=0,y=0,z=0,rx=0,ry=0,rz=0,sx=1,sy=1,sz=1){g=norm(g);g.applyMatrix4(new THREE.Matrix4().compose(new THREE.Vector3(x,y,z),new THREE.Quaternion().setFromEuler(new THREE.Euler(rx,ry,rz)),new THREE.Vector3(sx,sy,sz)));(parts[k]||(parts[k]=[])).push(g)}
const rbox=(w,h,d,r=.03,s=2)=>{const g=new THREE.BoxGeometry(w,h,d,s,s,s),p=g.attributes.position,v=new THREE.Vector3(),hw=w/2-r,hh=h/2-r,hd=d/2-r;for(let i=0;i<p.count;i++){v.fromBufferAttribute(p,i);const c=new THREE.Vector3(clamp(v.x,-hw,hw),clamp(v.y,-hh,hh),clamp(v.z,-hd,hd));const d2=v.clone().sub(c);if(d2.lengthSq()>1e-9)v.copy(c.add(d2.setLength(r)));p.setXYZ(i,v.x,v.y,v.z)}g.computeVertexNormals();return g};

export function buildCar(slug,lo=0){const S=carSpec(slug),L=S.l,W=S.w,H=S.h,R=S.R,parts={};
 const fo=S.fo??Math.min(1.05,L*.2),ro=S.ro??Math.min(1.1,L*.22),zF=L/2-fo-R*.15,zR=-L/2+ro+R*.15,tw=S.tw,wx=W/2-tw/2-.035;
 const clr=S.clr*H>0?S.clr:.15,bot0=Math.max(.12,clr*H*.7+.05),beltF=S.beltF*H,beltR=S.beltR*H,noseY=S.nose*H,tailY=S.tail*H,floorY=Math.max(bot0+.08,S.floor*H);
 const TOP=[[0,tailY-.03],[.035,tailY],[Math.max(.05,S.deck-.03),Math.max(tailY,beltR-.01)],[S.deck,beltR],[S.cowl,beltF],[.94,noseY+.02],[.985,noseY],[1,noseY-.04]];
 const hwOf=t=>{const u=t>.5?(t-.5)*2:(.5-t)*2,p=t>.5?S.pF:S.pR;return W/2*Math.pow(Math.max(0,1-Math.pow(u,p)),1/p)};
 const vOf=t=>{const u=t>.5?(t-.5)*2:(.5-t)*2,p=t>.5?S.pvF:S.pvR;return 1-Math.pow(Math.max(0,1-Math.pow(u,p)),1/p)};
 const NOTCH=[[S.deck+.006,S.cowl-.004,floorY]];if(S.bed)NOTCH.push([S.bed[0],S.bed[1],Math.max(floorY,H*.36)]);if(S.open)NOTCH[0]=[S.deck-.12,S.cowl-.004,floorY];
 const notch=t=>{for(const [a,b,f] of NOTCH){const e=.006;if(t>a-e&&t<b+e)return [sm(a-e,a+e,t)*(1-sm(b-e,b+e,t)),f]}return [0,0]};
 const tz=t=>-L/2+t*L;
 /* ---- caisse ---- */
 const M=lo?40:78,N=lo?32:60,P=[],UV=[],pushed=new Set();const wells=[zF,zR].concat(S.st==='bus'||S.st==='truck'||S.st==='fire'?[]:[]);const Ra=R+.065;
 for(let i=0;i<M;i++){const t=.5-.5*Math.cos(Math.PI*i/(M-1)),z=tz(t),hw=hwOf(t),top0=interp(TOP,t),bot=bot0+(t>.5?(S.st==='bus'?.05:.1):.08)*sm(.86,1,Math.abs(t-.5)*2+.5)*0;
  const v=vOf(t),mid=(top0+bot)*.5,top=lerp(top0,mid,v),bb=lerp(bot,mid,v),cy=(top+bb)/2,hh=(top-bb)/2,[nk,fy]=notch(t);
  for(let j=0;j<N;j++){const th=2*Math.PI*j/N,s=Math.sin(th),c=Math.cos(th);let x=hw*sp(s,2/S.n),y=cy-hh*sp(c,2/S.n);
   if(nk>0&&y>cy&&Math.abs(x)<hw-.075)y=lerp(y,fy,nk);
   // ailes : le dessus de caisse enveloppe toujours le passage de roue (bosse d'aile sur les voitures basses)
   if(y>cy&&!S.box)for(const zw of wells){const dz=Math.abs(z-zw),need=R+Ra+.03;if(dz<Ra+.3&&y<need){const k=sm(Ra+.3,Ra-.05,dz)*sm(hw*.5,hw*.85,Math.abs(x));y=Math.max(y,lerp(y,need,k))}}
   // passages de roue
   if(c>-.25)for(const zw of wells){const dz=z-zw;if(Math.abs(dz)<Ra&&Math.abs(x)>wx-tw/2-.09){const ay=R+Math.sqrt(Ra*Ra-dz*dz)*1.0;if(y<ay){y=ay;pushed.add(i*N+j)}}}
   P.push(x,y,z);UV.push(t,j/N)}}
 const I=[];for(let i=0;i<M-1;i++)for(let j=0;j<N;j++){const a=i*N+j,b=i*N+(j+1)%N,c=(i+1)*N+j,d=(i+1)*N+(j+1)%N;I.push(a,b,c,b,d,c)}
 const body=geoOf(P,null,UV,I);
 const inR=(m,a,b)=>m>a&&m<b;
 const bodyParts=splitBy(body,(m,n,i0,i1,i2)=>{const t=(m.z+L/2)/L,hw=hwOf(t),ax=Math.abs(m.x),top=interp(TOP,t),[nk]=notch(t);
  const pc=pushed.has(i0)+pushed.has(i1)+pushed.has(i2);if(pc>=2&&Math.abs(n.x)<.8)return'dark';
  if(nk>.5&&m.y<top-.02&&ax<hw-.06)return S.bed&&t<S.bed[1]+.01?'trim':'interior';
  if(nk>.3&&m.y>top-.04&&n.y>.3&&!(S.bed&&t<S.bed[1]+.01))return'trim';
  if(Math.abs(n.x)>.55&&m.y<bot0+.1)return'trim';
  if(Math.abs(n.x)>.5&&inR(m.y,bot0+.1,bot0+.2)&&(Math.abs(m.z-zF)<Ra+.12||Math.abs(m.z-zR)<Ra+.12)&&S.st!=='bus')return'trim';
  return'paint'});
 for(const [k,g] of Object.entries(bodyParts))(parts[k]||(parts[k]=[])).push(g);
 /* ---- pavillon vitré ---- */
 const RH=S.open?beltF+.42:H-(S.rails?.05:0)-(S.bar?.1:0)-(S.taxi?.02:0);
 const roof=t=>{const b=interp(TOP,t);if(t>=S.cowl||t<=S.deck)return b;if(t>S.wsTop){const s=(S.cowl-t)/(S.cowl-S.wsTop);return b+(RH-b)*Math.pow(Math.sin(s*Math.PI/2),S.st==='bus'||S.box?1:1.25)}
  if(t<S.rTop){const s=(t-S.deck)/(S.rTop-S.deck);return b+(RH-b)*Math.pow(Math.sin(s*Math.PI/2),1.1)}const u=(t-S.rTop)/(S.wsTop-S.rTop||1);return RH+.025*Math.sin(u*Math.PI)};
 const t0=S.open?S.wsTop-.002:S.deck,t1=S.cowl,GM=S.open?(lo?10:16):(lo?44:96),GK=lo?20:40,GP=[],GI=[];
 for(let i=0;i<GM;i++){const u=.5-.5*Math.cos(Math.PI*i/(GM-1)),t=lerp(t0,t1,u),b=interp(TOP,t)-.005,r=Math.max(b,S.open&&i===0?b+.38:roof(t)),hw=hwOf(t),z=tz(t);
  const wb=hw-.035,dh=r-b,tum=S.tumble*clamp(dh/.5,0,1)*(W/1.85),wt=Math.max(.05,wb-tum),rc=Math.min(.13,dh*.4)+1e-4,narrow=1-.08*(1-Math.min(1,Math.min(t-S.deck,S.cowl-t)/.06));
  for(let k=0;k<GK;k++){const f=k/(GK-1);let x,y;const seg=f<.5?f*2:(1-f)*2,sd=f<.5?1:-1;// seg : 0 = bas de vitre, 1 = milieu du toit
   if(seg<.55){const q=seg/.55;x=lerp(wb,wt+rc*.3,q);y=lerp(b,r-rc,q)}else if(seg<.8){const q=(seg-.55)/.25,a=q*Math.PI/2;x=wt+rc*.3-rc+Math.cos(a)*rc;y=r-rc+Math.sin(a)*rc}else{const q=(seg-.8)/.2;x=lerp(wt-rc*.7,0,q);y=r+.012*q}
   GP.push(sd*x*narrow,y,z)}}
 for(let i=0;i<GM-1;i++)for(let k=0;k<GK-1;k++){const a=i*GK+k,b=a+1,c=a+GK,d=c+1;GI.push(a,b,c,b,d,c)}
 const gh=geoOf(GP,null,null,GI);
 const gT=i=>lerp(t0,t1,.5-.5*Math.cos(Math.PI*i/(GM-1))),gS=k=>{const f=k/(GK-1);return f<.5?f*2:(1-f)*2};
 const roofK=S.roofCol!=null?'roof':'paint',gParts=splitBy(gh,(m,n,i0,i1,i2)=>{const i=Math.min(Math.floor(i0/GK),Math.floor(i1/GK),Math.floor(i2/GK)),k=Math.min(i0%GK,i1%GK,i2%GK),t=(gT(i)+gT(i+1))/2,sg=Math.max(gS(k),gS(k+1)),sl=Math.min(gS(k),gS(k+1));
  if(sl<.035)return'trim';
  if(S.open)return sg>.62||sl>.5?'trim':'glass';
  const inRoof=t>S.rTop&&t<S.wsTop;
  if(sl>=.6&&inRoof)return roofK;
  if(sl>=.6&&t>=S.wsTop&&t<S.wsTop+.012)return roofK;
  if(t>=S.wsTop){if(sl>=.45&&sg<=.66)return'trim';if(sg>.66&&t>S.wsTop+.012)return'glass';return sg<=.45?'glass':'trim'}
  if(t<=S.rTop){if(sl>=.42&&sg<=.66)return S.box?'paint':roofK;if(sl>=.6&&t>S.rTop-.012)return roofK;if(S.box)return'paint';return sg<=.42?(S.deck<.05&&t<S.deck+.03?'trim':'glass'):'glass'}
  if(sl>=.53)return'trim';for(const p of S.bPil)if(Math.abs(t-p)<(S.st==='bus'?.007:.016))return'trim';if(t<S.sideFrom)return'paint';return'glass'});
 for(const [k,g] of Object.entries(gParts))(parts[k]||(parts[k]=[])).push(g);
 /* ---- habitacle (vu à travers les vitres) ---- */
 const cabF=tz(S.cowl)-.05,cabR=tz(Math.max(S.deck,S.bed?S.bed[1]:S.deck))+.05,seatW=Math.min(.55,W*.27),sy=floorY;
 if(!S.box||true){const dashD=.5;put(parts,'interior',rbox(W-.22,.24,dashD,.05),0,beltF-.17,cabF-dashD/2+.02);
  const sw=new THREE.TorusGeometry(.18,.025,8,24);put(parts,'trim',sw,W*.22,beltF-.02,cabF-dashD-.02,-.5,0,0);
  const fz=lerp(cabF,cabR,S.st==='bus'?.08:.38);
  const sh=Math.min(1,(RH-sy-.12)/1.0);for(const sd of [1,-1]){put(parts,'interior',rbox(seatW,.14,.52,.05),sd*W*.22,sy+.2,fz);put(parts,'interior',rbox(seatW,.56*sh,.13,.05),sd*W*.22,sy+.2+.32*sh,fz-.3,-.18);put(parts,'interior',rbox(seatW*.55,.17,.11,.04),sd*W*.22,sy+.2+.7*sh,fz-.38,-.1)}
  const rz=fz-.95;if(rz-.4>cabR&&!S.box&&S.st!=='bus'){put(parts,'interior',rbox(W-.3,.15,.52,.05),0,sy+.2,rz);put(parts,'interior',rbox(W-.3,.5*sh,.13,.05),0,sy+.2+.3*sh,rz-.3,-.2)}
  if(S.st==='bus')for(let k=1;k<9;k++){const z=lerp(cabF-1.5,cabR+.5,k/9);for(const sd of [1,-1]){put(parts,'interior',rbox(.9,.12,.45,.04),sd*W*.25,sy+.45,z);put(parts,'interior',rbox(.9,.55,.1,.04),sd*W*.25,sy+.75,z-.22,-.15)}}}
 /* ---- caisson (camion, ambulance, pompiers) ---- */
 if(S.box){const [b0,b1,y0f,y1f]=S.box,z0=tz(b0),z1=tz(b1),y0=y0f*H,y1=y1f*H;put(parts,'paint',rbox(W,y1-y0,z1-z0,.06,3),0,(y0+y1)/2,(z0+z1)/2);
  if(S.ladder){for(const sd of [1,-1])put(parts,'chrome',new THREE.BoxGeometry(.06,.08,(z1-z0)*1.05),sd*.45,y1+.18,(z0+z1)/2+.3);for(let k=0;k<16;k++)put(parts,'chrome',new THREE.CylinderGeometry(.02,.02,.9,6),0,y1+.18,lerp(z0,z1,k/15)+.3,0,0,Math.PI/2);
   for(let k=0;k<4;k++)for(const sd of [1,-1])put(parts,'trim',rbox(.03,(y1-y0)*.6,(z1-z0)/4.4,.01),sd*(W/2+.01),(y0+y1)/2,lerp(z0,z1,(k+.5)/4))}
  if(S.st==='ambulance'||S.st==='truck')put(parts,'trim',rbox(W*.5,.05,.25,.02),0,y0-.05,z0-.12)}
 /* ---- détails : rétroviseurs, poignées, plaques, échappements, aileron, barre de toit, gyrophares, taxi ---- */
 const mz=tz(S.cowl)-.1,my=beltF+.08,mw=hwOf(S.cowl);if(!S.box||true)for(const sd of [1,-1]){put(parts,'paint',rbox(.2,.12,.09,.035),sd*(mw+.08),my,mz);put(parts,'trim',new THREE.BoxGeometry(.1,.03,.05),sd*(mw+.0),my-.02,mz+.01);put(parts,'chrome',new THREE.PlaneGeometry(.16,.09),sd*(mw+.08),my,mz-.047,0,Math.PI,0)}
 const ray=new THREE.Raycaster(),probe=new THREE.Mesh(body,new THREE.MeshBasicMaterial({side:THREE.DoubleSide}));probe.updateMatrixWorld();
 const surf=(x,y,dir)=>{ray.set(new THREE.Vector3(x,y,dir*(L/2+1)),new THREE.Vector3(0,0,-dir));const h=ray.intersectObject(probe)[0];return h?h.point.z:dir*L/2};
 {const py=bot0+.2,zf=surf(0,py,1);put(parts,'plate',new THREE.PlaneGeometry(.52,.12),0,py,zf+.012);const pyr=Math.min(tailY,1)-.3,zr=surf(0,pyr,-1);put(parts,'plate',new THREE.PlaneGeometry(.52,.12),0,pyr,zr-.012,0,Math.PI,0)}
 {const n=S.st==='sports'||S.st==='super'?2:1,ez=surf(W*.3,bot0+.12,-1);for(let k=0;k<n;k++)for(const sd of (S.st==='super'?[0]:n>1?[1,-1]:[-1])){const g=new THREE.CylinderGeometry(.045,.05,.16,14);put(parts,'chrome',g,sd*W*.32+(S.st==='super'?(k-.5)*.14:0),bot0+.1,ez+.03,Math.PI/2,0,0)}}
 if(S.wing){const wz=tz(.04),wy=tailY+.22;put(parts,'trim',rbox(W*.86,.03,.3,.012),0,wy,wz);for(const sd of [1,-1])put(parts,'trim',new THREE.BoxGeometry(.04,.2,.12),sd*W*.28,wy-.1,wz)}
 if(S.rails)for(const sd of [1,-1])put(parts,'trim',rbox(.05,.05,L*.36,.02),sd*W*.34,H-.03,tz((S.rTop+S.wsTop)/2));
 if(S.chromeTrim)for(const sd of [1,-1])put(parts,'chrome',rbox(.02,.02,L*.42,.008),sd*(hwOf(.5)-.005),beltF+.03,tz((S.deck+S.cowl)/2));
 if(S.bar===1){const by=RH+.02,bz=tz((S.rTop+S.wsTop)/2+.02);put(parts,'trim',rbox(W*.62,.05,.26,.02),0,by+.025,bz);put(parts,'bred',rbox(W*.27,.08,.22,.03),W*.15,by+.09,bz);put(parts,'bblue',rbox(W*.27,.08,.22,.03),-W*.15,by+.09,bz)}
 if(S.bar===2){const y=S.box?S.box[3]*H:RH,z=S.box?tz(S.box[1])-.15:tz(S.wsTop);for(const sd of [1,-1])put(parts,sd>0?'bred':'bblue',rbox(.35,.1,.18,.03),sd*W*.33,y+.05,z);put(parts,'bred',rbox(.12,.12,.12,.03),W*.4,y-.2,tz(S.box?S.box[0]:.02)-.05)}
 if(S.taxi){const z=tz((S.rTop+S.wsTop)/2);put(parts,'amber',rbox(.62,.16,.2,.04),0,RH+.08,z);put(parts,'trim',new THREE.BoxGeometry(.66,.03,.24),0,RH+.01,z)}
 const dec=(key,cx,cy,hx,hy,dir,shape,off=.005,nu=12,nv=7)=>{if(lo){nu=Math.max(3,nu>>1);nv=Math.max(2,nv>>1)}const P=[],Nn=[],I=[],ok=[];const V3=THREE.Vector3;
  for(let a=0;a<=nu;a++)for(let b=0;b<=nv;b++){let u=a/nu*2-1,v=b/nv*2-1;if(shape)[u,v]=shape(u,v);const x=cx+u*hx,y=cy+v*hy;ray.set(new V3(x,y,dir*(L/2+1)),new V3(0,0,-dir));const h=ray.intersectObject(probe)[0];
   // rayon raté ou impact sur le flanc (et non sur la face avant/arrière) : sommet invalide, ses triangles sont retirés (évite les pointes étirées)
   if(!h){P.push(x,y,dir*L/2);Nn.push(0,0,dir);ok.push(0);continue}const nn=h.face.normal.clone();if(nn.z*dir<0)nn.negate();P.push(h.point.x+nn.x*off,h.point.y+nn.y*off,h.point.z+nn.z*off);Nn.push(nn.x,nn.y,nn.z);ok.push(Math.abs(nn.z)>.2&&Math.abs(h.point.z)>L/2-.9?1:0)}
  for(let a=0;a<nu;a++)for(let b=0;b<nv;b++){const i=a*(nv+1)+b,j=i+nv+1;if(!(ok[i]&&ok[j]&&ok[i+1]&&ok[j+1]))continue;if(dir>0)I.push(i,j,i+1,i+1,j,j+1);else I.push(i,i+1,j,i+1,j+1,j)}
  if(!I.length)return;
  const g=geoOf(P,Nn,null,I);g.computeVertexNormals();(parts[key]||(parts[key]=[])).push(norm(g))};
 const rr=(r)=>(u,v)=>{const au=Math.abs(u),av=Math.abs(v),k=1-r;if(au>k&&av>k){const dx=au-k,dy=av-k,d=Math.hypot(dx,dy);if(d>r){const f=r/d;return[Math.sign(u)*(k+dx*f),Math.sign(v)*(k+dy*f)]}}return[u,v]};
 const slant=(sl,r)=>(u,v)=>{[u,v]=rr(r)(u,v);return[u,v+sl*(u+1)/2*(v>0?1:.3)]};
 const big=S.box||S.st==='bus'||S.st==='van';
 // avant
 if(S.st==='bus'){dec('trim',0,bot0+.35,W*.44,.18,1,rr(.3));for(const sd of [1,-1])dec('head',sd*W*.36,bot0+.42,W*.07,.06,1,rr(.6),.009)}
 else{const hy=noseY-(big?.16:.11),hh=big?.08:.05;for(const sd of [1,-1]){dec('chrome',sd*W*.335,hy,W*.12,hh+.012,1,slant(sd>0?.3:.3,.45),.004);dec('head',sd*W*.335,hy,W*.112,hh,1,slant(.3,.5),.008);dec('drl',sd*W*.335,hy+hh*.55,W*.1,.008,1,null,.011,10,2)}
  const gy=(bot0+.22+hy-hh)/2+.02,gh_=Math.max(.06,(hy-hh-.04-(bot0+.22))/2+.03);dec('chrome',0,gy,W*.21,gh_+.012,1,rr(.35),.004);dec('grille',0,gy,W*.2,gh_,1,rr(.35),.008);
  dec('trim',0,bot0+.11,W*.36,.06,1,rr(.5),.006);for(const sd of [1,-1])dec(S.grillLights?(sd>0?'bred':'bblue'):'chrome',sd*W*.38,bot0+.13,.045,.035,1,rr(1),.009,8,6)}
 // arrière
 {const ty=Math.min(tailY,big?1.05:tailY)-(big?.1:.15),th=big?.09:.055;for(const sd of [1,-1]){if(big&&S.st!=='bus'){dec('tail',sd*W*.43,ty,.07,th*1.6,-1,rr(.4),.008);dec('amber',sd*W*.43,ty-th*1.6-.06,.07,.04,-1,rr(.4),.008)}else{dec('tail',sd*W*.3,ty,W*.12,th,-1,slant(-.15,.4),.008,16,7);dec('amber',sd*W*.3,ty-th-.045,W*.09,.022,-1,rr(.5),.008)}}
  dec('trim',0,bot0+.1,W*.4,.07,-1,rr(.4),.006);if(!big)dec('chrome',0,ty+.005,W*.17,.012,-1,null,.007,8,2)}
 /* ---- roues ---- */
 const wheels=[];for(const [z,front] of [[zF,true],[zR,false]])for(const sd of [1,-1])wheels.push({x:sd*wx,y:R,z,r:R,front,s:sd});
 const wg={1:wheelGeo(R,tw,S.rim,1,lo),[-1]:wheelGeo(R,tw,S.rim,-1,lo)};
 /* ---- assemblage ---- */
 const keys=[],geos=[];for(const k of [...MKEYS,'roof']){const L_=parts[k];if(!L_?.length)continue;keys.push(k);geos.push(L_.length>1?mergeGeometries(L_,false):L_[0])}
 const merged=mergeGeometries(geos,true);merged.computeBoundingSphere();merged.computeBoundingBox();
 return{spec:S,geo:merged,keys,wheels,wheelGeo:wg,dims:{l:L,w:W,h:H,wb:zF-zR,zF,zR,R,wx}}}

/* roue : pneu (profil tourné, flanc bombé), jante (rayons), disque, étrier ; axe = x, face extérieure vers s */
const WCACHE=new Map();
export function wheelGeo(R,tw,style='5',s=1,lo=0){const key=[R,tw,style,s,lo].join();const SEG=lo?16:40;if(WCACHE.has(key))return WCACHE.get(key);const parts={};
 const rr=R*.66,prof=[];const n=12;for(let i=0;i<=n;i++){const a=i/n*Math.PI;prof.push(new THREE.Vector2(rr+(R-rr)*Math.sin(a)*.25+(R-rr)*(1-Math.cos(a))/2*(1),(-.5+i/n)*tw))}
 const pr=[new THREE.Vector2(rr*1.01,-tw*.5)];for(let i=0;i<=10;i++){const a=i/10;const bul=Math.sin(a*Math.PI);pr.push(new THREE.Vector2(lerp(rr*1.01,R,Math.min(1,a*1.6))+0,(-.5+a)*tw*(1+.06*bul)))}
 const tp=[];for(let i=0;i<=14;i++){const a=i/14,y=(-.5+a)*tw,sw=Math.pow(Math.abs(a-.5)*2,6);tp.push(new THREE.Vector2(R-(R-rr)*sw*.9-.012*Math.pow(Math.abs(a-.5)*2,2),y*(1+.05*Math.sin(a*Math.PI))))}
 tp.unshift(new THREE.Vector2(rr,-tw/2*.96));tp.push(new THREE.Vector2(rr,tw/2*.96));
 const tire=new THREE.LatheGeometry(tp,SEG);put(parts,'tire',tire,0,0,0,0,0,-Math.PI/2);
 const dark=style.endsWith('d'),st=style.replace('d',''),rimK=dark?'rimDark':'rim',face=s*tw*.36;
 // fût de jante + lèvre
 put(parts,rimK,new THREE.CylinderGeometry(rr*.99,rr*.99,tw*.85,32,1,true),0,0,0,0,0,Math.PI/2);
 put(parts,rimK,new THREE.TorusGeometry(rr*.97,.012,6,36),face,0,0,0,Math.PI/2,0);
 put(parts,'disc',new THREE.CylinderGeometry(rr*.78,rr*.78,.03,28),face-s*.09,0,0,0,0,Math.PI/2);
 put(parts,st==='y'?'bred':'trim',rbox(.06,.16,.1,.02),face-s*.06,rr*.55,-rr*.25);
 if(st==='s'||st==='t'){// jante tôle : voile plein avec trous, enjoliveur
  const disc=new THREE.CylinderGeometry(rr*.95,rr*.95,.02,32);put(parts,rimK,disc,face-s*.02,0,0,0,0,Math.PI/2);
  const hub=new THREE.CylinderGeometry(rr*.32,rr*.4,.08,20);put(parts,st==='t'?'trim':'chrome',hub,face,0,0,0,0,Math.PI/2);
  const nh=st==='t'?8:6;for(let k=0;k<nh;k++){const a=k/nh*Math.PI*2;put(parts,'dark',new THREE.CylinderGeometry(rr*.1,rr*.1,.025,10),face-s*.005,Math.cos(a)*rr*.66,Math.sin(a)*rr*.66,0,0,Math.PI/2)}
  for(let k=0;k<5;k++){const a=k/5*Math.PI*2;put(parts,'chrome',new THREE.CylinderGeometry(.014,.014,.03,6),face+s*.04,Math.cos(a)*rr*.22,Math.sin(a)*rr*.22,0,0,Math.PI/2)}}
 else{const ns=st==='10'?10:st==='6'?6:st==='y'?7:5;
  for(let k=0;k<ns;k++){const a=k/ns*Math.PI*2,len=rr*.72,g=rbox(.03,len,st==='10'?.045:.075,.012,1);const m=new THREE.Matrix4().makeRotationX(a);
   g.translate(0,len/2+rr*.22,0);g.applyMatrix4(m);if(st==='y'){g.applyMatrix4(new THREE.Matrix4().makeRotationX(.25))}g.translate(face-s*.025,0,0);(parts[rimK]||(parts[rimK]=[])).push(norm(g))}
  put(parts,rimK,new THREE.CylinderGeometry(rr*.26,rr*.3,.06,24),face-s*.02,0,0,0,0,Math.PI/2);put(parts,'chrome',new THREE.CylinderGeometry(rr*.12,rr*.12,.02,16),face+s*.005,0,0,0,0,Math.PI/2)}
 const keys=[],geos=[];for(const k of ['tire','rim','rimDark','disc','trim','chrome','dark','bred']){const L_=parts[k];if(!L_?.length)continue;keys.push(k);geos.push(L_.length>1?mergeGeometries(L_,false):L_[0])}
 const g=mergeGeometries(geos,true);const out={geo:g,keys};WCACHE.set(key,out);return out}

/* ======================= Peinture : joints, poignées, livrées (texture u = longueur, v = tour de caisse) ======================= */
const PCACHE=new Map();
export function paintMap(slug){if(PCACHE.has(slug))return PCACHE.get(slug);const S=carSpec(slug),c=document.createElement('canvas'),W=1024,Hc=512;c.width=W;c.height=Hc;const x=c.getContext('2d');
 x.fillStyle='#fff';x.fillRect(0,0,W,Hc);
 // v : 0 bas, .25 flanc droit (−x… côté s>0 = +x), .5 dessus, .75 flanc gauche
 const U=t=>t*W,V=v=>v*Hc,band=(v0,v1)=>[V(v0),V(v1)];const sideR=[.16,.36],sideL=[.64,.84];
 const line=(t,v0,v1)=>{x.fillStyle='rgba(20,22,26,.85)';x.fillRect(U(t)-1,V(v0),2.2,V(v1)-V(v0))};
 const doorCuts=S.st==='bus'?[]:[S.cowl-.015,...S.bPil.map(p=>p),Math.max(S.deck+.02,S.rTop-.03)].filter((v,i,a)=>a.indexOf(v)===i);
 if(!S.box&&S.st!=='bus'){for(const [a,b] of [sideR,sideL]){for(const t of doorCuts)line(t,a+.03,b);const hv=a<.5?b-.035:a+.035;for(const p of [S.cowl-.09,...S.bPil.map(p=>p-.07)]){x.fillStyle='rgba(30,30,34,.9)';x.fillRect(U(p)-12,V(hv)-3,24,6)}}
  x.fillStyle='rgba(20,22,26,.8)';x.fillRect(U(S.cowl+.012)-1,V(.4),2,V(.6)-V(.4));if(S.deck>.05)x.fillRect(U(S.deck-.012)-1,V(.4),2,V(.6)-V(.4));
  x.strokeStyle='rgba(20,22,26,.7)';x.lineWidth=2;x.strokeRect(U(.18)-10,V(sideR[1]-.06)-7,20,14)}
 const liv=S.liv,text=(t,s,v,col,size,mirror)=>{x.save();x.translate(U(t),V(v));mirror===2?x.scale(-1,-1):mirror?x.scale(1,-1):x.scale(-1,1);x.fillStyle=col;x.font=`900 ${size}px Arial,sans-serif`;x.textAlign='center';x.textBaseline='middle';x.fillText(s,0,0);x.restore()};
 if(liv==='police'){for(const [a,b] of [sideR,sideL]){const m=(a+b)/2;x.fillStyle='#1532a8';x.fillRect(U(.05),V(m-.05),U(.9),V(.1));x.fillStyle='#d01920';x.fillRect(U(.05),V(m+.05),U(.9),V(.012));x.fillRect(U(.05),V(m-.062),U(.9),V(.012))}
  text(.5,'POLICE',(sideR[0]+sideR[1])/2,'#fff',64,true);text(.5,'POLICE',(sideL[0]+sideL[1])/2,'#fff',64,false);text(.88,'POLICE',.5,'#1532a8',58,2)}
 if(liv==='taxi'){for(const [a,b] of [sideR,sideL]){const m=(a+b)/2+(a<.5?-.02:.02);for(let k=0;k<40;k++){x.fillStyle=k%2?'#111':'#fff';x.fillRect(U(.18)+k*16,V(m),16,8);x.fillStyle=k%2?'#fff':'#111';x.fillRect(U(.18)+k*16,V(m)+8,16,8)}}text(.45,'TAXI',.3,'#111',44,true);text(.45,'TAXI',.7,'#111',44,false)}
 if(liv==='ambulance'){for(const [a,b] of [sideR,sideL]){const m=(a+b)/2;x.fillStyle='#e8141c';x.fillRect(0,V(m-.03),W,V(.06));x.fillStyle='#ffd21a';for(let k=0;k<W;k+=48)x.fillRect(k,V(m+.03),24,V(.02))}text(.75,'SAMU',.27,'#e8141c',60,true);text(.75,'SAMU',.73,'#e8141c',60,false)}
 if(liv==='fire'){for(const [a,b] of [sideR,sideL]){const m=(a+b)/2;x.fillStyle='#f4f4f4';x.fillRect(0,V(m-.012),W,V(.024));x.fillStyle='#ffd21a';x.fillRect(0,V(m+.03),W,V(.01))}text(.85,'POMPIERS',.26,'#fff',40,true);text(.85,'POMPIERS',.74,'#fff',40,false)}
 if(liv==='bus'){for(const [a,b] of [sideR,sideL]){const m=(a+b)/2;x.fillStyle='#16a34a';x.fillRect(0,V(m-.05),W,V(.1));x.fillStyle='#0f2a5a';x.fillRect(0,V(m+.05),W,V(.02))}text(.55,'LIGNE 7 · CAPITALE',.3,'#fff',40,true);text(.55,'LIGNE 7 · CAPITALE',.7,'#fff',40,false)}
 const t=new THREE.CanvasTexture(c);t.colorSpace=THREE.SRGBColorSpace;t.anisotropy=8;PCACHE.set(slug,t);return t}
export function paintMat(slug,col){const S=carSpec(slug),liv=!!S.liv,metal=!liv&&S.st!=='bus'&&S.st!=='truck';
 return new THREE.MeshPhysicalMaterial({color:col??S.col,map:paintMap(slug),metalness:metal?.55:.1,roughness:metal?.3:.4,clearcoat:1,clearcoatRoughness:.05,envMapIntensity:1.25})}
/* matériaux dans l'ordre des groupes d'une géométrie */
export function matsFor(keys,slug,paint){const m=carMats(),S=carSpec(slug);return keys.map(k=>k==='paint'?paint:k==='roof'?(m['roof'+S.roofCol]||(m['roof'+S.roofCol]=noInst(new THREE.MeshPhysicalMaterial({color:S.roofCol,roughness:.25,metalness:.2,clearcoat:1})))):m[k]||m.trim)}

/* ======================= Modèle prêt à l'emploi (cache par modèle) ======================= */
/* regroupe plusieurs géométries à groupes (une par matériau) en une seule : un groupe par matériau */
function mergeKeyed(list){const by={};for(const {geo,keys,m} of list){for(const gr of geo.groups){const k=keys[gr.materialIndex];const sub=new THREE.BufferGeometry();for(const a of ['position','normal','uv'])sub.setAttribute(a,geo.attributes[a]);sub.setIndex(Array.from(geo.index.array.slice(gr.start,gr.start+gr.count)));const s2=sub.toNonIndexed?sub:sub;let g=s2.clone();if(m)g.applyMatrix4(m);(by[k]||(by[k]=[])).push(g)}}
 const keys=[],geos=[];for(const [k,L] of Object.entries(by)){keys.push(k);geos.push(L.length>1?mergeGeometries(L,false):L[0])}
 const g=mergeGeometries(geos,true);g.computeBoundingSphere();return{geo:g,keys}}
const MCACHE=new Map();
export function carModel(slug,lo=0){const ck=slug+(lo?'~':'');if(MCACHE.has(ck))return MCACHE.get(ck);const c=buildCar(slug,lo),paint=paintMat(slug);
 const m=carMats(),wk=c.wheelGeo[1].keys,wmat=wk.map(k=>m[k]||m.trim);
 const list=[{geo:c.geo,keys:c.keys}];for(const w of c.wheels)list.push({geo:c.wheelGeo[w.s].geo,keys:c.wheelGeo[w.s].keys,m:new THREE.Matrix4().makeTranslation(w.x,w.y,w.z)});
 const inst=mergeKeyed(list);
 const o={...c,paint,mats:matsFor(c.keys,slug,paint),wheelMats:wmat,inst:{geo:inst.geo,mats:matsFor(inst.keys,slug,paint)}};MCACHE.set(ck,o);return o}
