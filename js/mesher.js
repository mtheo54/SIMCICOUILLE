/* mesher.js — petit constructeur de géométrie : boîtes, toits, cylindres, dômes…
   Tout est écrit dans des tableaux (position, normale, couleur, uv, case d'atlas) puis fusionné
   en une seule géométrie : un bâtiment ou un quartier entier = un seul appel de dessin. */
import * as THREE from '../vendor/three.module.min.js';
import {MOD} from './textures.js';

const _c=new THREE.Color();
const V=(x,y,z)=>new THREE.Vector3(x,y,z);
export class Mesher{
 constructor(){this.p=[];this.n=[];this.c=[];this.uv=[];this.cell=[];this.m=null}
 setMatrix(m){this.m=m;return this}
 /* quadrilatère a,b,c,d (sens anti-horaire vu de devant) */
 quad(a,b,c,d,cell,col,ua,ub,uc,ud){
  if(this.m){a=a.clone().applyMatrix4(this.m);b=b.clone().applyMatrix4(this.m);c=c.clone().applyMatrix4(this.m);d=d.clone().applyMatrix4(this.m)}
  const nn=new THREE.Vector3().subVectors(b,a).cross(new THREE.Vector3().subVectors(c,a));if(nn.lengthSq()<1e-12)nn.subVectors(c,b).cross(new THREE.Vector3().subVectors(d,b));nn.normalize();
  _c.set(col);
  for(const [P,U] of [[a,ua],[b,ub],[c,uc],[a,ua],[c,uc],[d,ud]]){this.p.push(P.x,P.y,P.z);this.n.push(nn.x,nn.y,nn.z);this.c.push(_c.r,_c.g,_c.b);this.uv.push(U[0],U[1]);this.cell.push(cell)}
 }
 tri(a,b,c,cell,col,ua,ub,uc){
  if(this.m){a=a.clone().applyMatrix4(this.m);b=b.clone().applyMatrix4(this.m);c=c.clone().applyMatrix4(this.m)}
  const nn=new THREE.Vector3().subVectors(b,a).cross(new THREE.Vector3().subVectors(c,a)).normalize();_c.set(col);
  for(const [P,U] of [[a,ua],[b,ub],[c,uc]]){this.p.push(P.x,P.y,P.z);this.n.push(nn.x,nn.y,nn.z);this.c.push(_c.r,_c.g,_c.b);this.uv.push(U[0],U[1]);this.cell.push(cell)}
 }
 /* mur rectangulaire vertical de a (bas gauche) à b (bas droit), hauteur h : fenêtres calées en nombre entier */
 wall(a,b,h,cell,col,fit=true){
  const [mw,mh]=MOD[cell];const W=Math.hypot(b.x-a.x,b.z-a.z);
  const nu=fit?Math.max(1,Math.round(W/mw)):W/mw,nv=fit?Math.max(1,Math.round(h/mh)):h/mh;
  this.quad(a,b,V(b.x,b.y+h,b.z),V(a.x,a.y+h,a.z),cell,col,[0,0],[nu,0],[nu,nv],[0,nv]);
 }
 flat(x0,z0,x1,z1,y,cell,col,up=true){const [mw,mh]=MOD[cell];
  if(up)this.quad(V(x0,y,z1),V(x1,y,z1),V(x1,y,z0),V(x0,y,z0),cell,col,[x0/mw,z1/mh],[x1/mw,z1/mh],[x1/mw,z0/mh],[x0/mw,z0/mh]);
  else this.quad(V(x0,y,z0),V(x1,y,z0),V(x1,y,z1),V(x0,y,z1),cell,col,[0,0],[1,0],[1,1],[0,1])}
 /* boîte posée au sol (cx,y,cz), largeur w (x), profondeur d (z), hauteur h.
    o.c : case des murs, o.t : case du dessus, o.col/o.top : couleurs, o.fit : caler les motifs, o.sides : [avant,droite,arrière,gauche] cases */
 box(cx,y,cz,w,h,d,o={}){
  const x0=cx-w/2,x1=cx+w/2,z0=cz-d/2,z1=cz+d/2,y1=y+h,c=o.c??0,col=o.col??0xffffff,fit=o.fit??true,s=o.sides||[c,c,c,c],sc=o.scol||[col,col,col,col];
  this.wall(V(x0,y,z1),V(x1,y,z1),h,s[0],sc[0],fit);this.wall(V(x1,y,z1),V(x1,y,z0),h,s[1],sc[1],fit);
  this.wall(V(x1,y,z0),V(x0,y,z0),h,s[2],sc[2],fit);this.wall(V(x0,y,z0),V(x0,y,z1),h,s[3],sc[3],fit);
  if(o.top!==false)this.flat(x0,z0,x1,z1,y1,o.t??0,o.top??col);
  if(o.bottom)this.flat(x0,z0,x1,z1,y,0,col,false);
  return this}
 /* toit à deux pans ; axis 'x' = faîtage parallèle à x */
 gable(cx,y,cz,w,d,h,o={}){
  const ov=o.ov??.4,rc=o.cell??9,rcol=o.col??0x9a4a32,wc=o.wall??0,wcol=o.wcol??0xffffff,ax=o.axis||(w>=d?'x':'z');
  const [mw,mh]=MOD[rc];
  if(ax==='x'){const x0=cx-w/2-ov,x1=cx+w/2+ov,z0=cz-d/2-ov,z1=cz+d/2+ov,yt=y+h,ye=y-ov*h/(d/2);
   const L=Math.hypot(d/2+ov,h+ov*h/(d/2));
   this.quad(V(x0,ye,z1),V(x1,ye,z1),V(x1,yt,cz),V(x0,yt,cz),rc,rcol,[0,0],[(x1-x0)/mw,0],[(x1-x0)/mw,L/mh],[0,L/mh]);
   this.quad(V(x1,ye,z0),V(x0,ye,z0),V(x0,yt,cz),V(x1,yt,cz),rc,rcol,[0,0],[(x1-x0)/mw,0],[(x1-x0)/mw,L/mh],[0,L/mh]);
   // dessous du débord
   this.quad(V(x0,ye,z1),V(x0,yt,cz),V(x1,yt,cz),V(x1,ye,z1),0,0x555555,[0,0],[0,1],[1,1],[1,0]);
   this.quad(V(x1,ye,z0),V(x1,yt,cz),V(x0,yt,cz),V(x0,ye,z0),0,0x555555,[0,0],[0,1],[1,1],[1,0]);
   const gx0=cx-w/2,gx1=cx+w/2;
   this.tri(V(gx1,y,cz+d/2),V(gx1,y,cz-d/2),V(gx1,yt,cz),wc,wcol,[0,0],[1,0],[.5,h/MOD[wc][1]]);
   this.tri(V(gx0,y,cz-d/2),V(gx0,y,cz+d/2),V(gx0,yt,cz),wc,wcol,[0,0],[1,0],[.5,h/MOD[wc][1]]);
  }else{const m=new THREE.Matrix4().makeRotationY(Math.PI/2).premultiply(new THREE.Matrix4().makeTranslation(cx,0,cz)).multiply(new THREE.Matrix4().makeTranslation(-cx,0,-cz));
   const old=this.m;this.m=old?old.clone().multiply(m):m;this.gable(cx,y,cz,d,w,h,{...o,axis:'x'});this.m=old}
  return this}
 /* toit en croupe (4 pans) */
 hip(cx,y,cz,w,d,h,o={}){
  const ov=o.ov??.35,rc=o.cell??9,rcol=o.col??0x9a4a32,x0=cx-w/2-ov,x1=cx+w/2+ov,z0=cz-d/2-ov,z1=cz+d/2+ov,yt=y+h;
  const r=Math.min(w,d)/2,lx=w>=d?(w-d)/2:0,lz=d>w?(d-w)/2:0,[mw,mh]=MOD[rc];
  const A=V(cx-lx,yt,cz-lz),B=V(cx+lx,yt,cz+lz),ye=y-ov*.5;
  const uvq=(L)=>[[0,0],[L/mw,0],[L/mw,r/mh],[0,r/mh]];
  if(w>=d){this.quad(V(x0,ye,z1),V(x1,ye,z1),V(cx+lx,yt,cz),V(cx-lx,yt,cz),rc,rcol,...uvq(x1-x0));this.quad(V(x1,ye,z0),V(x0,ye,z0),V(cx-lx,yt,cz),V(cx+lx,yt,cz),rc,rcol,...uvq(x1-x0));
   this.tri(V(x1,ye,z1),V(x1,ye,z0),V(cx+lx,yt,cz),rc,rcol,[0,0],[(z1-z0)/mw,0],[(z1-z0)/mw/2,r/mh]);this.tri(V(x0,ye,z0),V(x0,ye,z1),V(cx-lx,yt,cz),rc,rcol,[0,0],[(z1-z0)/mw,0],[(z1-z0)/mw/2,r/mh])}
  else{this.quad(V(x1,ye,z1),V(x1,ye,z0),V(cx,yt,cz-lz),V(cx,yt,cz+lz),rc,rcol,...uvq(z1-z0));this.quad(V(x0,ye,z0),V(x0,ye,z1),V(cx,yt,cz+lz),V(cx,yt,cz-lz),rc,rcol,...uvq(z1-z0));
   this.tri(V(x0,ye,z1),V(x1,ye,z1),V(cx,yt,cz+lz),rc,rcol,[0,0],[(x1-x0)/mw,0],[(x1-x0)/mw/2,r/mh]);this.tri(V(x1,ye,z0),V(x0,ye,z0),V(cx,yt,cz-lz),rc,rcol,[0,0],[(x1-x0)/mw,0],[(x1-x0)/mw/2,r/mh])}
  return this}
 /* toit mansardé (haussmannien) : brisis raide + terrasson, avec lucarnes */
 mansard(cx,y,cz,w,d,h,o={}){
  const ins=o.ins??1.3,rc=o.cell??10,rcol=o.col??0x5a6470,x0=cx-w/2,x1=cx+w/2,z0=cz-d/2,z1=cz+d/2,yt=y+h,[mw,mh]=MOD[rc];
  const X0=x0+ins,X1=x1-ins,Z0=z0+ins,Z1=z1-ins,L=Math.hypot(ins,h);
  const q=(a,b,c,dd,len)=>this.quad(a,b,c,dd,rc,rcol,[0,0],[len/mw,0],[len/mw,L/mh],[0,L/mh]);
  q(V(x0,y,z1),V(x1,y,z1),V(X1,yt,Z1),V(X0,yt,Z1),w);q(V(x1,y,z1),V(x1,y,z0),V(X1,yt,Z0),V(X1,yt,Z1),d);
  q(V(x1,y,z0),V(x0,y,z0),V(X0,yt,Z0),V(X1,yt,Z0),w);q(V(x0,y,z0),V(x0,y,z1),V(X0,yt,Z1),V(X0,yt,Z0),d);
  this.flat(X0,Z0,X1,Z1,yt,11,o.flat??0x8a8e94);
  if(o.dormers!==false){const n=Math.max(1,Math.round(w/3.2));for(let i=0;i<n;i++){const x=x0+(i+.5)*w/n;
   this.box(x,y+h*.15,z1-ins*.45,1.3,h*.62,ins*.7,{c:2,col:0xf2efe8,top:rcol,sides:[2,0,0,0]});
   this.box(x,y+h*.15,z0+ins*.45,1.3,h*.62,ins*.7,{c:2,col:0xf2efe8,top:rcol,sides:[0,0,2,0]})}}
  return this}
 /* pente unique (toit monopente / dent de scie) */
 shed(cx,y,cz,w,d,h,o={}){const rc=o.cell??12,rcol=o.col??0xb0b0b0,wc=o.wall??12,wcol=o.wcol??0xdddddd,x0=cx-w/2,x1=cx+w/2,z0=cz-d/2,z1=cz+d/2,[mw,mh]=MOD[rc],L=Math.hypot(d,h);
  this.quad(V(x0,y,z1),V(x1,y,z1),V(x1,y+h,z0),V(x0,y+h,z0),rc,rcol,[0,0],[w/mw,0],[w/mw,L/mh],[0,L/mh]);
  this.wall(V(x1,y,z0),V(x0,y,z0),h,o.back??5,o.bcol??0xffffff);
  this.tri(V(x1,y,z1),V(x1,y,z0),V(x1,y+h,z0),wc,wcol,[0,0],[d/MOD[wc][0],0],[d/MOD[wc][0],h/MOD[wc][1]]);
  this.tri(V(x0,y,z0),V(x0,y,z1),V(x0,y+h,z0),wc,wcol,[0,0],[d/MOD[wc][0],0],[0,h/MOD[wc][1]]);return this}
 /* cylindre / prisme à n côtés (option : rayon haut différent) */
 cyl(cx,y,cz,r,h,o={}){const n=o.seg??16,c=o.c??0,col=o.col??0xffffff,r2=o.r2??r,[mw,mh]=MOD[c],circ=TAU*r,nu=o.fit===false?circ/mw:Math.max(1,Math.round(circ/mw)),nv=o.fit===false?h/mh:Math.max(1,Math.round(h/mh));
  for(let i=0;i<n;i++){const a0=i/n*TAU+(o.rot||0),a1=(i+1)/n*TAU+(o.rot||0);
   const A=V(cx+Math.sin(a0)*r,y,cz+Math.cos(a0)*r),B=V(cx+Math.sin(a1)*r,y,cz+Math.cos(a1)*r),C=V(cx+Math.sin(a1)*r2,y+h,cz+Math.cos(a1)*r2),D=V(cx+Math.sin(a0)*r2,y+h,cz+Math.cos(a0)*r2);
   this.quad(A,B,C,D,c,col,[i/n*nu,0],[(i+1)/n*nu,0],[(i+1)/n*nu,nv],[i/n*nu,nv])}
  if(o.top!==false){const tc=o.t??0,tcol=o.top??col;for(let i=0;i<n;i++){const a0=i/n*TAU+(o.rot||0),a1=(i+1)/n*TAU+(o.rot||0);
   this.tri(V(cx,y+h,cz),V(cx+Math.sin(a0)*r2,y+h,cz+Math.cos(a0)*r2),V(cx+Math.sin(a1)*r2,y+h,cz+Math.cos(a1)*r2),tc,tcol,[0,0],[1,0],[1,1])}}
  return this}
 cone(cx,y,cz,r,h,o={}){const n=o.seg??16,c=o.c??0,col=o.col??0xffffff;
  for(let i=0;i<n;i++){const a0=i/n*TAU,a1=(i+1)/n*TAU;this.tri(V(cx+Math.sin(a0)*r,y,cz+Math.cos(a0)*r),V(cx+Math.sin(a1)*r,y,cz+Math.cos(a1)*r),V(cx,y+h,cz),c,col,[0,0],[1,0],[.5,1])}return this}
 /* dôme (demi-sphère aplatie) */
 dome(cx,y,cz,r,h,o={}){const n=o.seg??20,m=o.rings??8,c=o.c??0,col=o.col??0xffffff;
  const P=(i,j)=>{const a=i/n*TAU,t=j/m*Math.PI/2;return V(cx+Math.sin(a)*Math.cos(t)*r,y+Math.sin(t)*h,cz+Math.cos(a)*Math.cos(t)*r)};
  for(let i=0;i<n;i++)for(let j=0;j<m;j++){const A=P(i,j),B=P(i+1,j),C=P(i+1,j+1),D=P(i,j+1);
   if(j===m-1)this.tri(A,B,C,c,col,[i/n*8,j/m*4],[(i+1)/n*8,j/m*4],[(i+.5)/n*8,4]);else this.quad(A,B,C,D,c,col,[i/n*8,j/m*4],[(i+1)/n*8,j/m*4],[(i+1)/n*8,(j+1)/m*4],[i/n*8,(j+1)/m*4])}return this}
 sphere(cx,cy,cz,r,o={}){const n=o.seg??12,m=o.rings??8,col=o.col??0xffffff,sy=o.sy??1;
  const P=(i,j)=>{const a=i/n*TAU,t=j/m*Math.PI-Math.PI/2;return V(cx+Math.sin(a)*Math.cos(t)*r,cy+Math.sin(t)*r*sy,cz+Math.cos(a)*Math.cos(t)*r)};
  for(let i=0;i<n;i++)for(let j=0;j<m;j++){const A=P(i,j),B=P(i+1,j),C=P(i+1,j+1),D=P(i,j+1);if(j===0)this.tri(A,C,D,0,col,[0,0],[1,1],[0,1]);else if(j===m-1)this.tri(A,B,C,0,col,[0,0],[1,0],[1,1]);else this.quad(A,B,C,D,0,col,[0,0],[1,0],[1,1],[0,1])}return this}
 /* poutre entre deux points (section carrée) */
 beam(ax,ay,az,bx,by,bz,t,col){const a=V(ax,ay,az),b=V(bx,by,bz),dir=b.clone().sub(a),L=dir.length();if(L<1e-4)return this;
  const q=new THREE.Quaternion().setFromUnitVectors(V(0,1,0),dir.clone().normalize());const m=new THREE.Matrix4().compose(a,q,V(1,1,1));
  const old=this.m;this.m=old?old.clone().multiply(m):m;this.box(0,0,0,t,L,t,{col});this.m=old;return this}
 /* exécute fn avec une transformation locale (translation x,y,z + rotation ry) */
 at(x,y,z,ry,fn,s=1){const m=new THREE.Matrix4().compose(V(x,y,z),new THREE.Quaternion().setFromAxisAngle(V(0,1,0),ry),V(s,s,s));const old=this.m;this.m=old?old.clone().multiply(m):m;fn(this);this.m=old;return this}
 get count(){return this.p.length/3}
 geometry(){const g=new THREE.BufferGeometry();
  g.setAttribute('position',new THREE.Float32BufferAttribute(this.p,3));g.setAttribute('normal',new THREE.Float32BufferAttribute(this.n,3));
  g.setAttribute('color',new THREE.Float32BufferAttribute(this.c,3));g.setAttribute('uv',new THREE.Float32BufferAttribute(this.uv,2));
  g.setAttribute('cell',new THREE.Float32BufferAttribute(this.cell,1));g.computeBoundingSphere();return g}
 /* ajoute le contenu d'un autre Mesher transformé par m */
 append(o,m){const v=new THREE.Vector3(),nm=new THREE.Matrix3().getNormalMatrix(m);
  for(let i=0;i<o.p.length;i+=3){v.set(o.p[i],o.p[i+1],o.p[i+2]).applyMatrix4(m);this.p.push(v.x,v.y,v.z);v.set(o.n[i],o.n[i+1],o.n[i+2]).applyMatrix3(nm).normalize();this.n.push(v.x,v.y,v.z)}
  for(let i=0;i<o.c.length;i++)this.c.push(o.c[i]);for(let i=0;i<o.uv.length;i++)this.uv.push(o.uv[i]);for(let i=0;i<o.cell.length;i++)this.cell.push(o.cell[i]);return this}
}
const TAU=Math.PI*2;
export {V};
