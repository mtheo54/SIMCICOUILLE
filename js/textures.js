/* textures.js — textures dessinées à la volée (aucun fichier image) :
   atlas de façades (couleur + masque fenêtres/rugosité/métal), atlas des routes et chemins
   selon les raccords, herbe, pavés, et le matériau unique des bâtiments. */
import * as THREE from '../vendor/three.module.min.js';
import {canvas,rng,MOBILE} from './util.js';

const CS=MOBILE?256:512;            // taille d'une case d'atlas
export const AT=4;                  // atlas 4x4
const SZ=CS*AT;
export const CELL={PLAIN:0,BRICK:1,PLASTER:2,HAUSS:3,MODERN:4,OFFICE:5,BALC:6,WOOD:7,SHOP:8,TILE:9,SLATE:10,FLAT:11,METAL:12,BRICKP:13,STONE:14,CYBER:15};
/* Taille d'un motif (m) : largeur, hauteur. Le générateur divise les coordonnées par ces valeurs. */
export const MOD={0:[4,4],1:[3,3],2:[3,3.1],3:[3.2,3.4],4:[4,3.2],5:[2,3.6],6:[4,3],7:[3,3],8:[4,4.2],9:[1.6,1.6],10:[1.6,1.6],11:[8,8],12:[1.2,4],13:[1.5,1.5],14:[2,2],15:[2,3.6]};

function noiseFill(x,x0,y0,w,h,base,amt,r,n=900,sz=3){x.fillStyle=base;x.fillRect(x0,y0,w,h);for(let i=0;i<n;i++){const v=(r()-.5)*amt;x.fillStyle=v>0?`rgba(255,255,255,${v})`:`rgba(0,0,0,${-v})`;x.fillRect(x0+r()*w,y0+r()*h,sz*r()+1,sz*r()+1)}}
/* Couleur de façade : blanc cassé (teinté ensuite par la couleur du sommet) */
const WALL='#ecebe8';

function drawCell(c,m,i,r){
 const x0=(i%AT)*CS,y0=Math.floor(i/AT)*CS,S=CS,u=S/100; // u = 1% de la case
 const R=(a,b,w,h,col)=>{c.fillStyle=col;c.fillRect(x0+a*u,y0+b*u,w*u,h*u)};
 const M=(a,b,w,h,col)=>{m.fillStyle=col;m.fillRect(x0+a*u,y0+b*u,w*u,h*u)};
 // masque : R = fenêtre éclairable, G = rugosité, B = métal
 M(0,0,100,100,'rgb(0,235,0)');
 const glass=(a,b,w,h,lit=true,refl='#2b3a4a')=>{const g=c.createLinearGradient(x0+a*u,y0+b*u,x0+(a+w)*u,y0+(b+h)*u);g.addColorStop(0,'#5d7690');g.addColorStop(.45,refl);g.addColorStop(1,'#1a2430');c.fillStyle=g;c.fillRect(x0+a*u,y0+b*u,w*u,h*u);
  c.fillStyle='rgba(255,255,255,.08)';c.beginPath();c.moveTo(x0+a*u,y0+(b+h*.7)*u);c.lineTo(x0+(a+w*.6)*u,y0+b*u);c.lineTo(x0+(a+w*.8)*u,y0+b*u);c.lineTo(x0+a*u,y0+(b+h*.95)*u);c.fill();
  M(a,b,w,h,lit?'rgb(255,30,60)':'rgb(0,30,60)')};
 const frame=(a,b,w,h,t,col)=>{R(a-t,b-t,w+2*t,t,col);R(a-t,b+h,w+2*t,t,col);R(a-t,b,t,h,col);R(a+w,b,t,h,col)};
 switch(i){
  case 0:noiseFill(c,x0,y0,S,S,WALL,.05,r,1200,4);M(0,0,100,100,'rgb(0,220,0)');break;
  case 1:{ // brique + fenêtre à encadrement blanc
   brick(c,x0,y0,S,S,r,'#efe9e4');
   R(28,22,44,50,'#f4f1ea');glass(32,26,36,42);R(49,26,2,42,'#f4f1ea');R(32,45,36,2,'#f4f1ea');R(25,72,50,5,'#d8d2c8');R(25,18,50,4,'#e4ded4');break}
  case 2:{ // enduit + fenêtre haute à volets
   noiseFill(c,x0,y0,S,S,WALL,.06,r,1500,3);
   glass(36,18,28,58);R(49,18,2,58,'#f3f3f3');R(36,40,28,1.6,'#f3f3f3');R(36,58,28,1.6,'#f3f3f3');frame(36,18,28,58,1.6,'#f3f3f3');
   for(const sx of [20,64]){R(sx,17,15,60,'#8aa0a0');for(let k=0;k<12;k++)R(sx+1,19+k*4.8,13,1.4,'rgba(0,0,0,.18)')}
   R(32,77,36,3,'#d9d4cc');break}
  case 3:{ // pierre de taille haussmannienne + balcon fer forgé
   noiseFill(c,x0,y0,S,S,'#efe8dc',.05,r,1200,3);for(let k=0;k<6;k++)R(0,k*17,100,.7,'rgba(90,70,50,.22)');
   R(30,10,40,4,'#e6dccb');R(27,8,46,2.5,'#f4eee4');glass(32,15,36,62);R(49,15,2,62,'#f2ede4');frame(32,15,36,62,2,'#f2ede4');
   R(26,66,48,3,'#e0d8c8');m.fillStyle='rgb(0,120,200)';c.strokeStyle='#23252a';c.lineWidth=u*.8;
   for(let k=0;k<13;k++){c.beginPath();c.moveTo(x0+(28+k*3.5)*u,y0+69*u);c.lineTo(x0+(28+k*3.5)*u,y0+81*u);c.stroke()}
   R(27,69,46,1.4,'#23252a');R(27,80,46,1.4,'#23252a');R(25,81,50,3.5,'#d6cdbd');break}
  case 4:{ // moderne : bandeau vitré horizontal
   noiseFill(c,x0,y0,S,S,WALL,.04,r,800,3);glass(4,28,92,44);for(const k of [4,27,50,73,96])R(k-.6,28,1.2,44,'#2a2e33');R(0,72,100,3,'#c8c6c2');R(0,25,100,3,'#dedcd8');break}
  case 5:{ // mur-rideau de bureaux
   glass(0,0,100,100,true,'#355a7a');for(const k of [0,50,100])R(k-1.5,0,3,100,'#9aa4ae');R(0,0,100,3,'#9aa4ae');R(0,80,100,20,'#47637c');M(0,80,100,20,'rgb(0,40,90)');R(0,80,100,1.6,'#9aa4ae');M(0,0,100,3,'rgb(0,60,220)');break}
  case 6:{ // béton + balcons
   noiseFill(c,x0,y0,S,S,'#e4e2dc',.07,r,1800,3);glass(10,18,46,54);glass(62,18,28,40);R(10,44,46,1.2,'#d0d0d0');R(32,18,1.2,54,'#d0d0d0');
   R(6,72,88,6,'#d4d1ca');R(6,60,88,12,'rgba(210,230,240,.55)');M(6,60,88,12,'rgb(0,40,40)');R(6,60,88,1.2,'#9a9a9a');break}
  case 7:{ // bardage bois
   for(let k=0;k<12;k++){noiseFill(c,x0,y0+k*S/12,S,S/12,k%2?'#e8e2d8':'#ece6dc',.07,r,90,6);R(0,k*8.33,100,.8,'rgba(60,40,20,.35)')}
   R(29,22,42,50,'#f1eee8');glass(32,25,36,44);R(49,25,2,44,'#f1eee8');R(32,46,36,2,'#f1eee8');R(26,72,48,4,'#d8d0c2');break}
  case 8:{ // devanture de boutique
   noiseFill(c,x0,y0,S,S,WALL,.05,r,600,3);R(0,0,100,22,'#ecebe8');R(0,22,100,4,'#cfcac2');
   glass(6,30,60,66,true,'#4a6070');glass(72,34,22,62,true,'#3a4a58');frame(6,30,60,66,1.5,'#26292e');frame(72,34,22,62,1.5,'#26292e');R(82.5,34,1,62,'#26292e');
   R(0,96,100,4,'#a8a29a');M(0,0,100,22,'rgb(150,200,0)');break}
  case 9:{ // tuiles
   for(let k=0;k<8;k++)for(let j=0;j<9;j++){const ox=(k%2)*6.25;const v=.86+r()*.14;c.fillStyle=`rgb(${236*v|0},${232*v|0},${226*v|0})`;c.beginPath();c.ellipse(x0+(j*12.5+ox)*u,y0+(k*12.5+9)*u,6.4*u,8*u,0,0,Math.PI);c.fill();R(j*12.5+ox-6.2,k*12.5,12.4,1,'rgba(0,0,0,.25)')}
   M(0,0,100,100,'rgb(0,200,0)');break}
  case 10:{ // ardoises
   for(let k=0;k<10;k++)for(let j=0;j<8;j++){const ox=(k%2)*6.25,v=.8+r()*.2;c.fillStyle=`rgb(${230*v|0},${232*v|0},${236*v|0})`;c.fillRect(x0+(j*12.5+ox)*u,y0+k*10*u,12*u,9.4*u)}
   M(0,0,100,100,'rgb(0,150,20)');break}
  case 11:noiseFill(c,x0,y0,S,S,'#e2e2df',.12,r,5000,2);for(let k=1;k<4;k++){R(k*25,0,.5,100,'rgba(0,0,0,.12)');R(0,k*25,100,.5,'rgba(0,0,0,.12)')}M(0,0,100,100,'rgb(0,250,0)');break;
  case 12:{ // tôle ondulée
   for(let k=0;k<10;k++){const g=c.createLinearGradient(x0+k*10*u,0,x0+(k+1)*10*u,0);g.addColorStop(0,'#c9c9c9');g.addColorStop(.5,'#f2f2f2');g.addColorStop(1,'#bdbdbd');c.fillStyle=g;c.fillRect(x0+k*10*u,y0,10*u,S)}
   M(0,0,100,100,'rgb(0,110,150)');R(0,0,100,2,'#9a9a9a');break}
  case 13:brick(c,x0,y0,S,S,r,'#efe9e4');break;
  case 14:{noiseFill(c,x0,y0,S,S,'#e8e4dc',.08,r,1500,3);for(let k=0;k<4;k++){R(0,k*25,100,.8,'rgba(60,50,40,.3)');for(let j=0;j<3;j++)R(((k%2)*16+j*33),k*25,.8,25,'rgba(60,50,40,.3)')}M(0,0,100,100,'rgb(0,230,0)');break}
  case 15:{ // verre sombre + filets néon
   glass(0,0,100,100,true,'#1b1830');for(const k of [0,50,100])R(k-1,0,2,100,'#2c2840');R(0,0,100,2.5,'#2c2840');R(0,88,100,3,'#ffffff');M(0,88,100,3,'rgb(255,60,0)');break}
 }
}
function brick(c,x0,y0,w,h,r,mortar){c.fillStyle=mortar;c.fillRect(x0,y0,w,h);const rows=16,bh=h/rows,bw=w/6;
 for(let k=0;k<rows;k++)for(let j=-1;j<7;j++){const ox=(k%2)*bw/2,v=.72+r()*.2;c.fillStyle=`rgb(${235*v|0},${226*v|0},${220*v|0})`;c.fillRect(x0+j*bw+ox+1,y0+k*bh+1,bw-2,bh-2)}}

let facadeMat=null;
/* Matériau unique des bâtiments : atlas + masque, fenêtres qui s'allument la nuit au hasard */
export const lampU={value:0};
export function buildingMaterial(){
 if(facadeMat)return facadeMat;
 const cc=canvas(SZ),mc=canvas(SZ),cx=cc.getContext('2d'),mx=mc.getContext('2d'),r=rng(7);
 for(let i=0;i<16;i++)drawCell(cx,mx,i,r);
 const col=new THREE.CanvasTexture(cc);col.colorSpace=THREE.SRGBColorSpace;col.anisotropy=8;col.generateMipmaps=true;col.minFilter=THREE.LinearMipmapLinearFilter;
 const msk=new THREE.CanvasTexture(mc);msk.anisotropy=8;
 const mat=new THREE.MeshStandardMaterial({map:col,roughnessMap:msk,metalnessMap:msk,vertexColors:true,roughness:1,metalness:1,envMapIntensity:1});
 mat.onBeforeCompile=sh=>{
  sh.uniforms.lamp=lampU;
  sh.vertexShader=sh.vertexShader.replace('#include <common>','#include <common>\nattribute float cell;varying float vCell;varying vec2 vRaw;varying vec3 vWp;')
   .replace('#include <uv_vertex>','#include <uv_vertex>\nvCell=cell;vRaw=uv;')
   .replace('#include <worldpos_vertex>','#include <worldpos_vertex>\nvWp=(modelMatrix*vec4(transformed,1.)).xyz;');
  sh.fragmentShader=sh.fragmentShader.replace('#include <common>',`#include <common>
uniform float lamp;varying float vCell;varying vec2 vRaw;varying vec3 vWp;
vec2 auv(vec2 r){float c=floor(vCell+.5);vec2 o=vec2(mod(c,${AT}.),floor(c/${AT}.));vec2 f=.004+fract(r)*.992;return vec2((o.x+f.x)/${AT}.,1.-(o.y+1.-f.y)/${AT}.);}
#if __VERSION__ >= 300
vec4 aTex(sampler2D t,vec2 r){return textureGrad(t,auv(r),dFdx(r)/${AT}.,dFdy(r)/${AT}.);}
#else
vec4 aTex(sampler2D t,vec2 r){return texture2D(t,auv(r));}
#endif
float h21(vec2 p){return fract(sin(dot(p,vec2(41.3,289.1)))*45758.5453);}`)
   .replace('#include <map_fragment>','vec4 sampledDiffuseColor=aTex(map,vRaw);diffuseColor*=sampledDiffuseColor;vec4 mk=aTex(roughnessMap,vRaw);')
   .replace('#include <roughnessmap_fragment>','float roughnessFactor=roughness*mix(mk.g,.95,0.);')
   .replace('#include <metalnessmap_fragment>','float metalnessFactor=metalness*mk.b;')
   .replace('#include <emissivemap_fragment>',`{float id=h21(floor(vRaw)+floor(vWp.xz*.031));float lit=step(.6,id)*mk.r*lamp;
     vec3 wc=mix(vec3(1.,.72,.38),vec3(.85,.9,1.),step(.85,id));totalEmissiveRadiance+=wc*lit*(.5+.5*fract(id*13.))*.95;}`);
 };
 mat.customProgramCacheKey=()=>'bld1';
 facadeMat=mat;return mat;
}
/* Matériau pour les néons et surfaces lumineuses (couleur par sommet) */
export const neonMat=new THREE.MeshBasicMaterial({vertexColors:true,toneMapped:false});

/* ===== Routes : atlas 4x4 indexé par le masque des voisins (N=1,E=2,S=4,W=8) ===== */
function roadAtlas(kind){
 const S=MOBILE?256:512,c=canvas(S*4),x=c.getContext('2d'),r=rng(kind==='road'?3:5);
 for(let mask=0;mask<16;mask++){const x0=(mask%4)*S,y0=Math.floor(mask/4)*S;x.save();x.beginPath();x.rect(x0,y0,S,S);x.clip();
  const n=mask&1,e=mask&2,s=mask&4,w=mask&8,deg=!!n+!!e+!!s+!!w,u=S/100;
  if(kind==='road'){
   // trottoir partout, puis chaussée sur les branches
   noiseFill(x,x0,y0,S,S,'#b9b5ae',.08,r,800,3);for(let k=0;k<=10;k++){x.fillStyle='rgba(0,0,0,.08)';x.fillRect(x0+k*10*u,y0,1,S);x.fillRect(x0,y0+k*10*u,S,1)}
   const A=12,B=88; // bords de chaussée
   const asph=(a,b,w,h)=>noiseFill(x,x0+a*u,y0+b*u,w*u,h*u,'#4a4d52',.07,r,500,2);
   asph(A,A,B-A,B-A);if(n)asph(A,0,B-A,A);if(s)asph(A,B,B-A,100-B);if(e)asph(B,A,100-B,B-A);if(w)asph(0,A,A,B-A);
   // bordures
   x.fillStyle='#d9d6cf';const curb=(a,b,w,h)=>x.fillRect(x0+a*u,y0+b*u,w*u,h*u);
   if(!n)curb(A,A-1.2,B-A,1.2);if(!s)curb(A,B,B-A,1.2);if(!w)curb(A-1.2,A,1.2,B-A);if(!e)curb(B,A,1.2,B-A);
   if(n){curb(A-1.2,0,1.2,A);curb(B,0,1.2,A)}if(s){curb(A-1.2,B,1.2,100-B);curb(B,B,1.2,100-B)}if(w){curb(0,A-1.2,A,1.2);curb(0,B,A,1.2)}if(e){curb(B,A-1.2,100-B,1.2);curb(B,B,100-B,1.2)}
   x.fillStyle='rgba(255,255,255,.85)';
   if(deg<=2&&((n&&s&&!e&&!w)||(e&&w&&!n&&!s))){ // ligne pointillée centrale
    for(let k=0;k<5;k++){if(n)x.fillRect(x0+49.3*u,y0+(k*20+4)*u,1.4*u,10*u);else x.fillRect(x0+(k*20+4)*u,y0+49.3*u,10*u,1.4*u)}}
   else if(deg===2){ // virage : ligne courbe
    x.strokeStyle='rgba(255,255,255,.8)';x.lineWidth=1.3*u;x.setLineDash([8*u,8*u]);x.beginPath();
    const cxp=x0+(e?100:0)*u,cyp=y0+(s?100:0)*u;x.arc(cxp,cyp,50*u,0,Math.PI*2);x.stroke();x.setLineDash([])}
   else if(deg>=3){ // passages piétons
    const zebra=(hor,pos)=>{for(let k=0;k<8;k++){if(hor)x.fillRect(x0+(A+3+k*9.5)*u,y0+pos*u,5*u,7*u);else x.fillRect(x0+pos*u,y0+(A+3+k*9.5)*u,7*u,5*u)}};
    if(n)zebra(true,A+1);if(s)zebra(true,B-8);if(w)zebra(false,A+1);if(e)zebra(false,B-8)}
   else if(deg===1){x.fillRect(x0+(A+4)*u,y0+(n?B-6:s?A+4:A+4)*u,0,0)}
  }else{ // chemin piéton : pavés clairs + herbe autour
   x.fillStyle='rgba(0,0,0,0)';x.clearRect(x0,y0,S,S);
   const A=30,B=70;const pav=(a,b,w,h)=>{noiseFill(x,x0+a*u,y0+b*u,w*u,h*u,'#d8ccb4',.1,r,300,3);x.strokeStyle='rgba(90,70,50,.25)';x.lineWidth=1;for(let k=a;k<a+w;k+=5){x.beginPath();x.moveTo(x0+k*u,y0+b*u);x.lineTo(x0+k*u,y0+(b+h)*u);x.stroke()}for(let k=b;k<b+h;k+=5){x.beginPath();x.moveTo(x0+a*u,y0+k*u);x.lineTo(x0+(a+w)*u,y0+k*u);x.stroke()}};
   pav(A,A,B-A,B-A);if(n)pav(A,0,B-A,A);if(s)pav(A,B,B-A,100-B);if(e)pav(B,A,100-B,B-A);if(w)pav(0,A,A,B-A);
  }
  x.restore()}
 const t=new THREE.CanvasTexture(c);t.colorSpace=THREE.SRGBColorSpace;t.anisotropy=8;return t}
export const roadTex=roadAtlas('road'),pathTex=roadAtlas('path');

/* Herbe et sols (répétés en coordonnées monde) */
function tile(draw,size=512){const c=canvas(size),x=c.getContext('2d');draw(x,size,rng(11));const t=new THREE.CanvasTexture(c);t.wrapS=t.wrapT=THREE.RepeatWrapping;t.colorSpace=THREE.SRGBColorSpace;t.anisotropy=8;return t}
export const grassTex=tile((x,S,r)=>{noiseFill(x,0,0,S,S,'#e4e8dc',.16,r,14000,2);for(let i=0;i<40;i++){const cx=r()*S,cy=r()*S,rr=30+r()*70,c=r()<.5?'90,110,40':'255,250,220';for(const ox of [-S,0,S])for(const oy of [-S,0,S]){const g=x.createRadialGradient(cx+ox,cy+oy,0,cx+ox,cy+oy,rr);g.addColorStop(0,`rgba(${c},.07)`);g.addColorStop(1,`rgba(${c},0)`);x.fillStyle=g;x.fillRect(cx+ox-rr,cy+oy-rr,rr*2,rr*2)}}for(let i=0;i<2200;i++){const v=r();x.strokeStyle=v>.5?'rgba(255,255,255,.18)':'rgba(40,60,20,.16)';x.lineWidth=1;const a=r()*S,b=r()*S;x.beginPath();x.moveTo(a,b);x.lineTo(a+(r()-.5)*3,b-3-r()*5);x.stroke()}});
export const paveTex=tile((x,S,r)=>{noiseFill(x,0,0,S,S,'#c9c2b6',.1,r,5000,2);x.strokeStyle='rgba(80,70,60,.3)';x.lineWidth=2;for(let k=0;k<=8;k++){x.beginPath();x.moveTo(0,k*S/8);x.lineTo(S,k*S/8);x.stroke();for(let j=0;j<=8;j++){const o=(k%2)*S/16;x.beginPath();x.moveTo(j*S/8+o,k*S/8);x.lineTo(j*S/8+o,(k+1)*S/8);x.stroke()}}});
export const rockTex=tile((x,S,r)=>{noiseFill(x,0,0,S,S,'#d8d8d8',.18,r,8000,4)});
