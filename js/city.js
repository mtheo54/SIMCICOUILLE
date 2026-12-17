/* city.js — les quartiers : tuiles (herbe, chemin, eau, pavé) posées sur un relief éditable,
   routes libres (droites ou courbes) par-dessus, bâtiments fusionnés posés sur fondations,
   décor libre, collisions, villes de départ organiques, capitale, sauvegarde compacte. */
import * as THREE from '../vendor/three.module.min.js';
import {scene,Q} from './render.js';
import {paveTex,grassTex,buildingMaterial,neonMat,CELL,lampU} from './textures.js';
import {generate,typeOf,TILE,PALETTES,autoPalette,STATS} from './buildings.js';
import {Mesher,V} from './mesher.js';
import {setProps} from './assets.js';
import {waterMat,glowMat,slotOrigin,SLOT,CAP,groundAt} from './world.js';
import {zoneLights} from './lights.js';
import {ROAD_TYPES,buildRoadMeshes,roadDressing,samplePts,bez,roadProfile,profileY} from './roads.js';
import {TH,S} from './data.js';
import {mintNow,mintModel,footprint} from './mint.js';
import {rng,pick,clamp,TAU,hash,fbm,smooth,lerp} from './util.js';

export const T={GRASS:0,ROAD:1,PATH:2,WATER:3,PAVE:4};
const DIRS=[[0,-1],[1,0],[0,1],[-1,0]];
const pathMat=new THREE.MeshStandardMaterial({map:paveTex,color:0xd8ccb8,roughness:.9,polygonOffset:true,polygonOffsetFactor:-1,polygonOffsetUnits:-2});
const paveMat=new THREE.MeshStandardMaterial({map:paveTex,roughness:.9,polygonOffset:true,polygonOffsetFactor:-1,polygonOffsetUnits:-2});
const zoneGround=new THREE.MeshStandardMaterial({map:grassTex,vertexColors:true,roughness:.95});

export const zones=new Map();
const animated=[];
const b64=a=>{const u=new Uint8Array(a.buffer,a.byteOffset,a.byteLength);let s='';for(let i=0;i<u.length;i+=8192)s+=String.fromCharCode.apply(null,u.subarray(i,i+8192));return btoa(s)};
const unb64=(s,Ctor)=>{const b=atob(s),u=new Uint8Array(b.length);for(let i=0;i<b.length;i++)u[i]=b.charCodeAt(i);return new Ctor(u.buffer)};

export class Zone{
 constructor(id,o){this.id=id;Object.assign(this,o);this.n=this.size;const n=this.n;if(!this.tiles)this.tiles=new Uint8Array(n*n);if(!this.b)this.b=[];if(!this.d)this.d=[];if(!this.roads)this.roads=[];
  const so=slotOrigin(this.slot[0],this.slot[1]),off=(SLOT-n)/2*TILE;this.ox=so.x+off;this.oz=so.z+off;
  if(!this.h){this.h=new Float32Array((n+1)*(n+1));this.resetHeights()}
  if(!this.wl)this.wl=new Float32Array(n*n).fill(NaN);
  this.group=new THREE.Group();scene.add(this.group);this.occ=new Int16Array(n*n).fill(-1);this.rocc=new Uint8Array(n*n);this.roadPts=[]}
 get T(){return TH[this.theme]||TH.metropole}
 idx(x,z){return z*this.n+x}
 inside(x,z){return x>=0&&z>=0&&x<this.n&&z<this.n}
 tile(x,z){return this.inside(x,z)?this.tiles[this.idx(x,z)]:-1}
 world(x,z){return{x:this.ox+(x+.5)*TILE,z:this.oz+(z+.5)*TILE}}
 toTile(wx,wz){return{x:Math.floor((wx-this.ox)/TILE),z:Math.floor((wz-this.oz)/TILE)}}
 contains(wx,wz){return wx>=this.ox&&wz>=this.oz&&wx<this.ox+this.n*TILE&&wz<this.oz+this.n*TILE}
 rect(){return{x0:this.ox,z0:this.oz,x1:this.ox+this.n*TILE,z1:this.oz+this.n*TILE}}
 /* ----- relief (sommets tous les 8 m ; le bord reste collé au paysage) ----- */
 hi(i,j){return j*(this.n+1)+i}
 locked(i,j){return i===0||j===0||i===this.n||j===this.n}
 resetHeights(){const n=this.n;for(let j=0;j<=n;j++)for(let i=0;i<=n;i++)this.h[this.hi(i,j)]=groundAt(this.ox+i*TILE,this.oz+j*TILE)}
 hl(x,z){const n=this.n,fx=clamp(x/TILE,0,n-.0001),fz=clamp(z/TILE,0,n-.0001),i=Math.floor(fx),j=Math.floor(fz),u=fx-i,v=fz-j,h=this.h,N=n+1,k=j*N+i,a=h[k],b=h[k+1],c=h[k+N],d=h[k+N+1];
  return u+v<1?a+(b-a)*u+(c-a)*v:d+(c-d)*(1-u)+(b-d)*(1-v)}
 hAt(wx,wz){return this.hl(wx-this.ox,wz-this.oz)}
 dims(b){const t=typeOf(b.t);return b.r%2?[t.d,t.w]:[t.w,t.d]}
 refreshB(){this.occ.fill(-1);this.b.forEach((b,i)=>{const [w,d]=this.dims(b);for(let z=b.z;z<b.z+d;z++)for(let x=b.x;x<b.x+w;x++)if(this.inside(x,z))this.occ[this.idx(x,z)]=i})}
 refreshOcc(){this.refreshB();this.rasterRoads()}
 /* tuiles couvertes par les routes + points d'échantillonnage pour les tests de proximité */
 rasterRoads(){this.rocc.fill(0);this.roadPts=[];this.roads.forEach((r,k)=>{const hw=(r.w||(ROAD_TYPES[r.t]||ROAD_TYPES.rue).w)/2,lift=.06+(k%12)*.004,pr=roadProfile(r.t);
  for(const p of samplePts(r,1.5)){const nx=-p.tz,nz=p.tx,y=Math.max(this.hl(p.x,p.z),this.hl(p.x+nx*hw,p.z+nz*hw),this.hl(p.x-nx*hw,p.z-nz*hw))+lift;this.roadPts.push([p.x,p.z,hw,nx,nz,y,pr]);for(let o=-hw+.3;o<=hw-.3;o+=1){const x=p.x-p.tz*o,z=p.z+p.tx*o,tx=Math.floor(x/TILE),tz=Math.floor(z/TILE);if(this.inside(tx,tz))this.rocc[this.idx(tx,tz)]=1}}});
  const B=this.rpB=new Map();for(const q of this.roadPts){const k=Math.floor(q[0]/16)*4096+Math.floor(q[1]/16);let a=B.get(k);if(!a)B.set(k,a=[]);a.push(q)}}
 nearRoad(x,z,m=4){const B=this.rpB;if(!B)return false;const e0=16+m,i0=Math.floor((x-e0)/16),i1=Math.floor((x+e0)/16),j0=Math.floor((z-e0)/16),j1=Math.floor((z+e0)/16);
  for(let i=i0;i<=i1;i++)for(let j=j0;j<=j1;j++){const a=B.get(i*4096+j);if(a)for(const [px,pz,hw] of a){const e=hw+m;if(Math.abs(px-x)<e&&Math.abs(pz-z)<e&&Math.hypot(px-x,pz-z)<e)return true}}return false}
 /* hauteur de la surface de route (chaussée bombée, trottoirs et terre-pleins surélevés), ou null hors route */
 roadY(x,z){const B=this.rpB;if(!B)return null;const i0=Math.floor((x-18)/16),i1=Math.floor((x+18)/16),j0=Math.floor((z-18)/16),j1=Math.floor((z+18)/16);let best=null,bd=1e9;
  for(let i=i0;i<=i1;i++)for(let j=j0;j<=j1;j++){const a=B.get(i*4096+j);if(a)for(const q of a){const dx=x-q[0],dz=z-q[1],d2=dx*dx+dz*dz;if(d2<bd&&d2<q[2]*q[2]+1){const off=dx*q[3]+dz*q[4];if(Math.abs(off)<=q[2]){bd=d2;best=q[5]+profileY(q[6],.5-off/(2*q[2]))}}}}
  return best}
 onRoad(wx,wz){return this.nearRoad(wx-this.ox,wz-this.oz,-.3)}
 canPlace(t,x,z,r,ignore=-1){const ty=typeOf(t);if(!ty)return false;const [w,d]=r%2?[ty.d,ty.w]:[ty.w,ty.d];
  for(let k=z;k<z+d;k++)for(let j=x;j<x+w;j++){if(!this.inside(j,k))return false;const i=this.idx(j,k),o=this.occ[i];if(o>=0&&o!==ignore)return false;if(this.tiles[i]===T.WATER||this.rocc[i])return false}
  return true}
 pathMask(x,z){let m=0;DIRS.forEach(([dx,dz],k)=>{const t=this.tile(x+dx,z+dz);if(t===T.PATH||t===T.PAVE)m|=1<<k});return m}
 /* orientation conseillée : façade vers la route (ou l'allée) la plus proche */
 bestRot(t,x,z){const ty=typeOf(t);let best=0,bs=-1;for(let r=0;r<4;r++){const [w,d]=r%2?[ty.d,ty.w]:[ty.w,ty.d];
  const c=[[(x+w/2)*TILE,(z+d)*TILE+4],[(x+w)*TILE+4,(z+d/2)*TILE],[(x+w/2)*TILE,z*TILE-4],[x*TILE-4,(z+d/2)*TILE]][r];
  let s=this.nearRoad(c[0],c[1],3)?5:0;const side=[[0,d,w,1],[w,0,1,d],[0,-1,w,1],[-1,0,1,d]][r];
  for(let k=0;k<side[3];k++)for(let j=0;j<side[2];j++){const tt=this.tile(x+side[0]+j,z+side[1]+k);if(tt===T.PATH||tt===T.PAVE)s+=1}
  if(s>bs){bs=s;best=r}}return best}
 stats(){let pop=0,jobs=0,green=0,energy=0,cult=0;for(const b of this.b){const s=STATS[b.t]||[0,0];pop+=s[0];jobs+=s[1];const c=typeOf(b.t).cat;if(c==='lei')green++;if(c==='cul')cult++;if(c==='nrj')energy+=b.t==='eolienne'?3:b.t==='solaire'?2:1}
  const trees=this.d.filter(d=>/Tree|Willow/.test(d.m)).length;const need=Math.ceil((pop+jobs)/300);const happy=clamp(Math.round(50+green*4+trees*.25+cult*3+Math.min(0,energy-need)*5-(jobs>pop*1.5?5:0)),0,100);
  return{pop,jobs,green,trees,energy,need,happy,roads:this.roads.length,count:this.b.length}}
 serialize(){const hs=new Int16Array(this.h.length);this.h.forEach((v,i)=>hs[i]=Math.round(clamp(v,-320,320)*100));const ws=new Int16Array(this.wl.length);this.wl.forEach((v,i)=>ws[i]=isNaN(v)?-32768:Math.round(clamp(v,-320,320)*100));
  const f=v=>Math.round(v*100)/100;
  return{v:5,slot:this.slot,size:this.n,theme:this.theme,tiles:b64(this.tiles),h:b64(hs),wl:b64(ws),roads:this.roads.map(r=>({t:r.t,w:r.w,a:r.a.map(f),b:r.b.map(f),c:r.c?r.c.map(f):null})),b:this.b.map(({t,x,z,r,v,p})=>({t,x,z,r,v,p})),d:this.d}}
 static load(id,o){const z=new Zone(id,{slot:o.slot,size:o.size,theme:o.theme,owner:id});
  try{const t=unb64(o.tiles,Uint8Array);if(t.length===z.tiles.length)z.tiles=t.map(v=>v===T.ROAD?T.GRASS:v)}catch(e){}
  try{if(o.h){const hs=unb64(o.h,Int16Array);if(hs.length===z.h.length){const n=z.n;hs.forEach((v,i)=>z.h[i]=v/100);for(let j=0;j<=n;j++)for(let i=0;i<=n;i++)if(z.locked(i,j))z.h[z.hi(i,j)]=groundAt(z.ox+i*TILE,z.oz+j*TILE)}}}catch(e){}
  try{if(o.wl){const ws=unb64(o.wl,Int16Array);if(ws.length===z.wl.length)ws.forEach((v,i)=>z.wl[i]=v===-32768?NaN:v/100)}}catch(e){}
  z.roads=(o.roads||[]).filter(r=>ROAD_TYPES[r.t]&&Array.isArray(r.a)&&Array.isArray(r.b));z.b=(o.b||[]).filter(b=>typeOf(b.t));z.d=o.d||[];return z}

 /* ---------- Maillages ---------- */
 groundColors(){const n=this.n,N=n+1,th=this.T,gc=new THREE.Color(th.ground),dry=new THREE.Color(th.snow?0xdfe6ee:0x9a9a5c),rock=new THREE.Color(0x8a857e),cc=new THREE.Color(),cl=this.groundGeo.attributes.color,h=this.h;
  for(let j=0;j<N;j++)for(let i=0;i<N;i++){const k=j*N+i,wx=this.ox+i*TILE,wz=this.oz+j*TILE;
   const sx=(h[j*N+Math.min(n,i+1)]-h[j*N+Math.max(0,i-1)])/(2*TILE),sz=(h[Math.min(n,j+1)*N+i]-h[Math.max(0,j-1)*N+i])/(2*TILE);
   cc.copy(gc).lerp(dry,fbm(wx*.02,wz*.02,3)*.5).multiplyScalar(.92+fbm(wx*.07+5,wz*.07,2)*.16).lerp(rock,smooth(.4,.9,Math.hypot(sx,sz)));cl.setXYZ(k,cc.r,cc.g,cc.b)}
  cl.needsUpdate=true}
 updateGround(){const g=this.groundGeo,p=g.attributes.position,N=this.n+1;for(let k=0;k<N*N;k++)p.setY(k,this.h[k]);p.needsUpdate=true;this.groundColors();g.computeVertexNormals();g.computeBoundingSphere()}
 buildGround(){const n=this.n,N=n+1;if(!this.groundGeo){const g=new THREE.BufferGeometry(),idx=[],pos=new Float32Array(N*N*3),uv=new Float32Array(N*N*2);
   for(let j=0;j<n;j++)for(let i=0;i<n;i++){const k=j*N+i;idx.push(k,k+N,k+1,k+1,k+N,k+N+1)}
   for(let j=0;j<N;j++)for(let i=0;i<N;i++){const k=j*N+i;pos[k*3]=i*TILE;pos[k*3+2]=j*TILE;uv[k*2]=(this.ox+i*TILE)/9;uv[k*2+1]=(this.oz+j*TILE)/9}
   g.setIndex(idx);g.setAttribute('position',new THREE.BufferAttribute(pos,3));g.setAttribute('uv',new THREE.BufferAttribute(uv,2));g.setAttribute('color',new THREE.BufferAttribute(new Float32Array(N*N*3),3));this.groundGeo=g;
   // version allégée (1 sommet sur 4) pour les quartiers lointains : mêmes sommets, moins de triangles
   const lo=new THREE.BufferGeometry(),li=[],s4=n%4?1:4;for(let j=0;j<n;j+=s4)for(let i=0;i<n;i+=s4){const k=j*N+i;li.push(k,k+N*s4,k+s4,k+s4,k+N*s4,k+N*s4+s4)}
   lo.setIndex(li);for(const a of ['position','uv','color','normal'])if(g.attributes[a])lo.setAttribute(a,g.attributes[a]);this.groundLowGeo=lo}
  this.updateGround();if(!this.groundLowGeo.attributes.normal)this.groundLowGeo.setAttribute('normal',this.groundGeo.attributes.normal);this.groundLowGeo.boundingSphere=null;this.groundLowGeo.boundingBox=null;return this.groundGeo}
 build(){
  this.refreshOcc();const g=this.group;while(g.children.length){const c=g.children.pop();c.traverse?.(o=>{if(o.geometry&&o.geometry!==this.groundGeo&&o.geometry!==this.groundLowGeo&&!o.userData.shared)o.geometry.dispose()})}
  for(let i=animated.length-1;i>=0;i--)if(animated[i].zone===this)animated.splice(i,1);
  const n=this.n,th=this.T,hl=(x,z)=>this.hl(x,z),N1=n+1;
  const add=(geo,mat,cast=false,recv=true)=>{const m=new THREE.Mesh(geo,mat);m.position.set(this.ox,0,this.oz);m.castShadow=cast;m.receiveShadow=recv;g.add(m);return m};
  this.groundMesh=add(this.buildGround(),zoneGround);this.groundMesh.userData.zone=this.id;
  this.groundLow=add(this.groundLowGeo,zoneGround);this.groundLow.visible=false;
  // eau, chemins, pavés (drapés sur le relief)
  const water=new Mesher(),paths=[],paves=[];
  for(let z=0;z<n;z++)for(let x=0;x<n;x++){const k=this.idx(x,z),t=this.tiles[k],x0=x*TILE,z0=z*TILE;
   if(t===T.WATER){const y=isNaN(this.wl[k])?Math.min(this.h[z*N1+x],this.h[z*N1+x+1],this.h[(z+1)*N1+x],this.h[(z+1)*N1+x+1])+.6:this.wl[k];water.flat(x0,z0,x0+TILE,z0+TILE,y,0,0xffffff)}
   else if(t===T.PATH)paths.push([x,z]);else if(t===T.PAVE)paves.push([x,z])}
  if(water.count)add(water.geometry(),waterMat,false,false).renderOrder=1;
  const drape=(list,lift)=>{const pos=[],uv=[];for(const [x,z] of list){const P=[[x,z],[x+1,z],[x+1,z+1],[x,z+1]].map(([i,j])=>[i*TILE,this.h[j*N1+i]+lift,j*TILE]);
    for(const k of [0,3,2,0,2,1]){pos.push(P[k][0],P[k][1],P[k][2]);uv.push((P[k][0]+this.ox)/6,(P[k][2]+this.oz)/6)}}
   const geo=new THREE.BufferGeometry();geo.setAttribute('position',new THREE.Float32BufferAttribute(pos,3));geo.setAttribute('uv',new THREE.Float32BufferAttribute(uv,2));geo.computeVertexNormals();return geo};
  if(paths.length)add(drape(paths,.05),pathMat);if(paves.length)add(drape(paves,.04),paveMat);
  // routes
  for(const m of buildRoadMeshes(this.roads,hl)){m.position.set(this.ox,0,this.oz);g.add(m)}
  {const fl=zoneLights(this,(x,z)=>this.roadY(x,z)??hl(x,z));fl.position.set(this.ox,0,this.oz);g.add(fl);this.lodDet=[fl]}
  // bâtiments (un seul maillage fusionné + néons)
  const M=new Mesher(),N=new Mesher(),props=[],r=rng(hash(this.id+'dress')),waitMint=new Set(),bv=this._bv=(this._bv||0)+1;
  this.lodFull=[];this.lodDet=[];const CHS=new Map(),CS=128;const chunkOf=(x,z)=>{const k=Math.floor(x/CS)+','+Math.floor(z/CS);let c=CHS.get(k);if(!c)CHS.set(k,c={x0:Math.floor(x/CS)*CS,z0:Math.floor(z/CS)*CS,M:new Mesher(),hl:[],mint:[],full:null,lo:null,lv:0});return c};const tallCh={x0:0,z0:0,M:new Mesher(),hl:null,mint:[],full:null,lo:null,lv:0,tall:1};
  roadDressing(this.roads,hl,M,N,props,r);for(const p of props){p.x+=this.ox;p.z+=this.oz}
  this.b.forEach((b,i)=>{const pal=b.p>=0&&PALETTES[b.p]?PALETTES[b.p]:autoPalette(th,b.v),key=b.t+'|'+b.v+'|'+(b.p??-1)+'|'+this.theme;
   let gen=cache.get(key);if(!gen){gen=generate(b.t,b.v,{w:pal.w,r:pal.r,a:pal.a},th);cache.set(key,gen);if(cache.size>600)cache.delete(cache.keys().next().value)}
   const [w,d]=this.dims(b),cx=(b.x+w/2)*TILE,cz=(b.z+d/2)*TILE,ry=b.r*Math.PI/2;
   let mn=1e9,mx=-1e9,sum=0,cnt=0;for(let j=b.z;j<=b.z+d;j++)for(let i=b.x;i<=b.x+w;i++){const h=this.h[j*N1+i];mn=Math.min(mn,h);mx=Math.max(mx,h);sum+=h;cnt++}
   const y=Math.max(sum/cnt,mx-1.2);b._y=y;
   const CH=(gen.h||0)>45?tallCh:chunkOf(cx,cz);if(y-mn>.1)CH.M.box(cx,mn-.5,cz,w*TILE-.2,y-mn+.56,d*TILE-.2,{c:CELL.STONE,col:0xb8b2a6,top:0xc8c2b6});
   const mat=new THREE.Matrix4().compose(V(cx,y,cz),new THREE.Quaternion().setFromAxisAngle(V(0,1,0),ry),V(1,1,1));
   CH.M.append(gen.m,mat);N.append(gen.n,mat);
   b._fp=gen.mint?mintNow(gen.mint)?.fp:(gen.fp!==undefined?gen.fp:(gen.fp=gen.m?.p?.length?footprint({attributes:{position:{array:gen.m.p}},index:null}):null));
   if(gen.mint){const mm=mintNow(gen.mint);if(mm){const o=new THREE.Mesh(mm.geo,mm.mat);o.position.set(this.ox+cx,y,this.oz+cz);o.rotation.y=ry;o.castShadow=true;o.receiveShadow=true;o.userData.shared=true;o.userData.zone=this.id;g.add(o);CH.mint.push(o)}
    else{waitMint.add(gen.mint);CH.M.box(cx,y,cz,w*TILE-3,Math.min(gen.h,30),d*TILE-3,{col:0xd8d4cc,top:0xb0aca4})}}
   const c=Math.cos(ry),s=Math.sin(ry);
   for(const p of gen.props)props.push({m:p.m,x:this.ox+cx+p.x*c+p.z*s,z:this.oz+cz-p.x*s+p.z*c,y:y+(p.y||0),r:(p.r||0)+ry,s:p.s||1,b:i});
   for(const a of gen.anim.concat(gen.animN)){const geo=a.geo.geometry(),mesh=new THREE.Mesh(geo,gen.animN.includes(a)?neonMat:buildingMaterial());const piv=new THREE.Group();
    piv.position.set(this.ox+cx+a.x*c+a.z*s,y+a.y,this.oz+cz-a.x*s+a.z*c);piv.rotation.y=ry;const spin=new THREE.Group();piv.add(spin);spin.add(mesh);mesh.castShadow=true;g.add(piv);this.lodDet.push(piv);animated.push({zone:this,o:spin,axis:a.axis,speed:a.speed})}
   b._h=gen.h;CH.hl?.push([cx,cz,y,w*TILE,d*TILE,gen.h||8,ry,pal.w,pal.r,typeOf(b.t)?.cat])});
  if(M.count){const bm=add(M.geometry(),buildingMaterial(),true,true);bm.userData.zone=this.id;this.lodFull.push(bm)}
  // bâtiments par blocs de 128 m : chaque bloc est coupé hors du champ de la caméra et a sa version « blocs » (HLOD) pour le lointain
  this.chunks=[...CHS.values(),tallCh];for(const c of this.chunks){if(c.M.count){c.full=add(c.M.geometry(),buildingMaterial(),true,true);c.full.userData.zone=this.id}c.M=null;
   if(c.hl?.length){c.lo=add(hlodGeo(c.hl),hlodMat(),false,false);c.lo.visible=false;c.lo.userData.zone=this.id}c.hl=null}
  this.hlod=null;this.lodLv=0;
  if(waitMint.size)Promise.all([...waitMint].map(mintModel)).then(()=>{if(this._bv===bv){this.build();import('./assets.js').then(a=>a.flushProps())}});
  if(N.count)this.lodDet.push(add(N.geometry(),glowMat));
  // les arbres des autres quartiers suivent le réglage de qualité (le sien reste complet)
  const keep=this.owner===S.me?1:Math.min(1,(Q.P.trees??1)*1.1);
  this.d.forEach((d,i)=>{if(keep<1&&/Tree|Willow|Bush|Grass|Flowers|Plant/.test(d.m)&&((i*2654435761)>>>0)/4294967296>keep)return;props.push({m:d.m,x:this.ox+d.x,z:this.oz+d.z,y:this.hl(d.x,d.z)-.05,r:d.r,s:d.s})});
  this.props=props;setProps('zone:'+this.id,props);
  this.colBoxes=this.b.map(b=>{const ty=typeOf(b.t);if(ty.cat==='lei'&&!['stade','piscine','granderoue','kiosque','parking'].includes(b.t))return null;const [w,d]=this.dims(b);const ins=ty.id==='pavillon'||ty.id==='chalet'?1.2:.6;
   const fp=b._fp;
   if(fp){const cx=this.ox+(b.x+w/2)*TILE,cz=this.oz+(b.z+d/2)*TILE,ry=b.r*Math.PI/2;return{x0:cx-fp.r,z0:cz-fp.r,x1:cx+fp.r,z1:cz+fp.r,fp,cx,cz,c:Math.cos(ry),s:Math.sin(ry)}}
   return{x0:this.ox+b.x*TILE+ins,z0:this.oz+b.z*TILE+ins,x1:this.ox+(b.x+w)*TILE-ins,z1:this.oz+(b.z+d)*TILE-ins}}).filter(Boolean);
  this.circles=props.filter(p=>/Tree|Willow|Rock_|Stump|Car|SUV|Taxi/.test(p.m)).map(p=>({x:p.x,z:p.z,r:/Rock/.test(p.m)?.5*p.s:/Tree|Willow|Stump/.test(p.m)?.35*p.s:1.2}));for(const q of this._poles||[])this.circles.push({x:q[0]+this.ox,z:q[1]+this.oz,r:.12});
 }
 blocked(wx,wz,r=.35){for(const c of this.colBoxes||[])if(wx>c.x0-r&&wx<c.x1+r&&wz>c.z0-r&&wz<c.z1+r){if(!c.fp)return c;
  // modèle détaillé : point ramené dans le repère du modèle (rotation inverse), puis test de la grille (rayon r compris)
  const dx=wx-c.cx,dz=wz-c.cz,lx=dx*c.c-dz*c.s,lz=dx*c.s+dz*c.c,f=c.fp,R=Math.ceil(r/f.res);const i0=Math.floor((lx-f.x0)/f.res),k0=Math.floor((lz-f.z0)/f.res);
  for(let k=k0-R;k<=k0+R;k++)for(let i=i0-R;i<=i0+R;i++){if(i<0||k<0||i>=f.nx||k>=f.nz)continue;if(f.c[k*f.nx+i]&&Math.hypot((i+.5)*f.res+f.x0-lx,(k+.5)*f.res+f.z0-lz)<r+f.res*.71)return c}}
  return null}
 waterAt(wx,wz){const t=this.toTile(wx,wz);return this.tile(t.x,t.z)===T.WATER}
}
/* niveau de détail d'un quartier : 0 complet · 1 sans détails (néons, lumières, éléments animés) · 2 blocs simplifiés */
Zone.prototype.setLod=function(lv){if(lv===this.lodLv)return;this.lodLv=lv;for(const o of this.lodDet||[])o.visible=lv===0;for(const o of this.lodFull||[])o.visible=lv<2};
/* blocs de bâtiments : détaillés près de (px,pz), simplifiés au-delà de far */
Zone.prototype.updChunks=function(px,pz,far){const lx=px-this.ox,lz=pz-this.oz,f2=far*far;for(const c of this.chunks||[]){const ex=Math.max(c.x0-lx,0,lx-c.x0-128),ez=Math.max(c.z0-lz,0,lz-c.z0-128),lo=ex*ex+ez*ez>f2&&!!c.lo;
 if(lo===!!c.lv)continue;c.lv=lo?1:0;if(c.full)c.full.visible=!lo;for(const o of c.mint)o.visible=!lo;if(c.lo)c.lo.visible=lo}};
let HM=null;function hlodMat(){if(HM)return HM;HM=new THREE.MeshLambertMaterial({vertexColors:true});
 // fenêtres allumées la nuit sur les blocs lointains (motif procédural en coordonnées monde)
 HM.onBeforeCompile=sh=>{sh.uniforms.lamp=lampU;sh.vertexShader=sh.vertexShader.replace('#include <common>','#include <common>\nvarying vec3 vWP;varying vec3 vWN;').replace('#include <worldpos_vertex>','#include <worldpos_vertex>\nvWP=(modelMatrix*vec4(transformed,1.)).xyz;vWN=normalize(mat3(modelMatrix)*objectNormal);');
  sh.fragmentShader=sh.fragmentShader.replace('#include <common>','#include <common>\nuniform float lamp;varying vec3 vWP;varying vec3 vWN;').replace('#include <emissivemap_fragment>',`#include <emissivemap_fragment>
  if(abs(vWN.y)<.5){float u=dot(vWP.xz,vec2(-vWN.z,vWN.x));vec2 c=vec2(u/3.2,vWP.y/3.1);vec2 f=fract(c);float win=step(.25,f.x)*step(f.x,.75)*step(.3,f.y)*step(f.y,.8);
   float on=step(.55,fract(sin(dot(floor(c),vec2(12.9898,78.233)))*43758.5453));totalEmissiveRadiance+=vec3(1.,.82,.55)*win*on*lamp*1.3;diffuseColor.rgb*=1.-win*.2;}`)};
 HM.customProgramCacheKey=()=>'hlod1';return HM}
const _c=new THREE.Color(),_r=new THREE.Color();
function hlodGeo(L){const P=[],C=[],I=[];
 for(const [cx,cz,y,w,d,h,ry,wc,rc,cat] of L){if(cat==='lei'&&h<4)continue;const c=Math.cos(ry),s=Math.sin(ry),hw=w/2-.6,hd=d/2-.6,H=Math.max(3,h*.97);_c.setHex(wc).multiplyScalar(.95);_r.setHex(rc).multiplyScalar(.9);
  const pt=(lx,lz)=>[cx+lx*c+lz*s,cz-lx*s+lz*c],Q=[pt(-hw,-hd),pt(hw,-hd),pt(hw,hd),pt(-hw,hd)];
  const quad=(a,b,cc,dd,col)=>{const o=P.length/3;for(const v of [a,b,cc,dd]){P.push(...v);C.push(col.r,col.g,col.b)}const u=[b[0]-a[0],b[1]-a[1],b[2]-a[2]],v=[cc[0]-a[0],cc[1]-a[1],cc[2]-a[2]],n=[u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0]],m=[(a[0]+cc[0])/2-cx,(a[1]+cc[1])/2-(y+H/2),(a[2]+cc[2])/2-cz];if(n[0]*m[0]+n[1]*m[1]+n[2]*m[2]>=0)I.push(o,o+1,o+2,o,o+2,o+3);else I.push(o,o+2,o+1,o,o+3,o+2)};
  for(let k=0;k<4;k++){const A=Q[k],B=Q[(k+1)%4];const sh=k%2?.82:1;const col=_c.clone().multiplyScalar(sh);quad([A[0],y,A[1]],[A[0],y+H,A[1]],[B[0],y+H,B[1]],[B[0],y,B[1]],col)}
  quad([Q[0][0],y+H,Q[0][1]],[Q[3][0],y+H,Q[3][1]],[Q[2][0],y+H,Q[2][1]],[Q[1][0],y+H,Q[1][1]],_r)}
 const g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.Float32BufferAttribute(P,3));g.setAttribute('color',new THREE.Float32BufferAttribute(C,3));g.setIndex(I);g.computeVertexNormals();
 return g}
const cache=new Map();
export function animate(dt){for(const a of animated){a.o.rotation[a.axis]+=a.speed*dt}}

// quelques bâtiments 3D détaillés dans les villes générées (liste courte : peu de téléchargements)
const MT=l=>l.map(x=>'m_'+x.replace(/-/g,'_'));
const MINT_TOWN=MT(['gray-suburban-house','white-suburban-house','suburban-family-house','georgian-brick-house','queen-anne-victorian-house','cape-cod-house','tudor-style-house','semi-detached-house','two-storey-house','modern-house','corner-cafe-building','brick-bakery-shop','english-pub','pizza-restaurant-building','japanese-ramen-shop','pet-shop','victorian-townhouse','dutch-canal-house','brick-apartment-building','italian-apartment-building','residential-building','small-apartment-building']);
const MINT_CAP=MT(['parisian-apartment-building','art-deco-apartment-building','glass-office-building','modern-office-building','corner-cafe-building','neoclassical-bank-building','brownstone-townhouse','victorian-commercial-building','city-block-corner-building','hotel-building','department-store','turkish-apartment-building','italian-apartment-building','brick-apartment-building','realistic-city-building','mid-rise-office-building']);
// vrais gratte-ciel à l'échelle (de 87 à 320 m) : la ligne d'horizon de la capitale et des grandes villes
const MINT_SKY=MT(['art-deco-skyscraper','glass-skyscraper-tower','new-york-city-building','hong-kong-apartment-tower','flatiron-building','cyberpunk-city-building','modern-office-skyscraper','skyscraper-under-construction','futuristic-building']);
const treeName=(r,th)=>{const sp=pick(r,th.trees);return sp+'_'+(1+Math.floor(r()*(sp.includes('Snow')?3:sp==='PalmTree'?2:5)))};
/* ---------- Villes de départ, au tracé organique ---------- */
export function generateTown(z,level=10,seed=1){
 const r=rng(hash(z.id+':'+seed)),n=z.n,L=n*TILE,th=z.T;z.tiles.fill(0);z.b=[];z.d=[];z.roads=[];z.wl.fill(NaN);z.resetHeights();
 const dens=clamp(level/24,0,1),ins=5,P=(x,y)=>[clamp(x,ins,L-ins),clamp(y,ins,L-ins)],f=()=>.3+r()*.4;
 const horiz=r()<.5,a=horiz?P(0,L*f()):P(L*f(),0),b=horiz?P(L,L*f()):P(L*f(),L),c=P(L*f(),L*f());
 const mr={t:dens>.55?'avenue':'rue',a,b,c};z.roads.push(mr);
 const nb=2+Math.floor(r()*2+dens*2);
 for(let k=0;k<nb;k++){const t=.15+.7*(k+.5)/nb,[px,pz]=bez(mr,t),s=k%2?1:-1;
  const end=horiz?P(px+(r()-.5)*L*.4,s>0?L:0):P(s>0?L:0,pz+(r()-.5)*L*.4);
  const ctl=horiz?P(px+(r()-.5)*L*.3,(pz+end[1])/2):P((px+end[0])/2,pz+(r()-.5)*L*.3);
  z.roads.push({t:'rue',a:[px,pz],b:end,c:r()<.7?ctl:null})}
 if(r()<.6){const [px,pz]=bez(mr,.5);z.roads.push({t:'chemin',a:[px,pz],b:P(px+(r()-.5)*L*.6,pz+(r()-.5)*L*.6),c:null})}
 z.rasterRoads();z.refreshB();
 // le centre-ville est un peu aplani, la campagne autour garde son relief
 const [ccx,ccz]=bez(mr,.5),core=L*(.22+dens*.2);let avg=0,cnt=0;for(let j=0;j<=n;j++)for(let i=0;i<=n;i++){if(Math.hypot(i*TILE-ccx,j*TILE-ccz)<core){avg+=z.h[z.hi(i,j)];cnt++}}avg=cnt?avg/cnt:0;
 for(let j=1;j<n;j++)for(let i=1;i<n;i++){const d=Math.hypot(i*TILE-ccx,j*TILE-ccz),e=Math.min(i,j,n-i,n-j)*TILE,w=.75*(1-smooth(core*.7,core*1.25,d))*smooth(0,40,e);const k=z.hi(i,j);z.h[k]=lerp(z.h[k],avg,w)}
 for(let k=0,nk=2+Math.round(dens*4);k<nk;k++){const a=r()*Math.PI,l=60+r()*90,px=ccx+(r()-.5)*core,pz=ccz+(r()-.5)*core,q=P(px-Math.cos(a)*l/2,pz-Math.sin(a)*l/2),e=P(px+Math.cos(a)*l/2,pz+Math.sin(a)*l/2);z.roads.push({t:'rue',a:q,b:e,c:null})}
 z.rasterRoads();z.refreshB();
 const inCore=(x,y,f=1)=>Math.hypot((x+.5)*TILE-ccx,(y+.5)*TILE-ccz)<core*f*(.85+r()*.3);
 const pref=prefOf(z.theme,dens),TALL=new Set(['gratteciel','siege','tourbureaux','tourres']),maxTall=Math.round(1+dens*4);let tall=0;
 const tryPlace=(t,x,y)=>{if(TALL.has(t)&&tall>=maxTall)return false;const ty=typeOf(t);if(!ty||(ty.prem&&!z.prem))return false;const ro=z.bestRot(t,x,y);if(!z.canPlace(t,x,y,ro))return false;
  z.b.push({t,x,z:y,r:ro,v:Math.floor(r()*1e6),p:-1});if(TALL.has(t))tall++;z.refreshB();return true};
 // petite place au bord de la grande rue
 const [mx,mz]=bez(mr,.5),pt={x:Math.floor((mx+12)/TILE),z:Math.floor((mz+12)/TILE)};
 for(let i=0;i<3;i++)for(let j=0;j<3;j++)if(z.inside(pt.x+i,pt.z+j)&&!z.rocc[z.idx(pt.x+i,pt.z+j)])z.tiles[z.idx(pt.x+i,pt.z+j)]=T.PAVE;
 z.tiles[z.idx(clamp(pt.x+1,0,n-1),clamp(pt.z+1,0,n-1))]=0;tryPlace(z.prem&&r()<.6?pick(r,['holo','arche']):pick(r,['kiosque','statue','place']),pt.x+1,pt.z+1);
 if(dens>.5){const want=Math.round((dens-.4)*5);for(let k=0,got=0;k<400&&got<want;k++){const x=Math.floor(r()*n),y=Math.floor(r()*n);if(!inCore(x,y,.8)||!z.nearRoad((x+.5)*TILE,(y+.5)*TILE,TILE*2))continue;if(tryPlace(pick(r,MINT_SKY),x,y))got++}}
 const tries=n*n*(.22+dens*.2);
 for(let i=0;i<tries;i++){const x=Math.floor(r()*n),y=Math.floor(r()*n),k=z.idx(x,y);if(z.tiles[k]!==0||z.occ[k]>=0||z.rocc[k])continue;
  const ic=inCore(x,y);if(!ic&&r()<.9)continue;if(!z.nearRoad((x+.5)*TILE,(y+.5)*TILE,TILE*(ic?2.3:1.3)))continue;(r()<.14&&tryPlace(pick(r,MINT_TOWN),x,y))||tryPlace(pick(r,pref),x,y)||tryPlace(pick(r,['pavillon','boutique','parc','immeuble']),x,y)}
 for(let i=0;i<n*n;i++){const x=i%n,y=Math.floor(i/n);if(z.tiles[i]!==0||z.occ[i]>=0||z.rocc[i])continue;const fo=fbm((z.ox+x*TILE)*.012,(z.oz+y*TILE)*.012,2);if(r()<(fo>.58?.4:inCore(x,y,1.1)?.07:.03)){const k=1+Math.floor(r()*2);for(let j=0;j<k;j++)z.d.push({m:treeName(r,th),x:(x+.2+r()*.6)*TILE,z:(y+.2+r()*.6)*TILE,r:r()*TAU,s:.6+r()*.35})}}
}
/* terrain vierge : prairie, bosquets et rochers, à aménager soi-même */
export function wildZone(z){const r=rng(hash(z.id+'wild')),n=z.n,L=n*TILE;z.tiles.fill(0);z.b=[];z.roads=[];z.d=[];z.wl.fill(NaN);z.resetHeights();
 for(let i=0;i<n*n*.12;i++){const x=r()*L,y=r()*L;if(fbm(x*.015+z.ox,y*.015+z.oz,2)<.5)continue;z.d.push({m:treeName(r,z.T),x,z:y,r:r()*TAU,s:.6+r()*.4})}
 for(let i=0;i<n*2;i++)z.d.push({m:pick(r,['Rock_Moss_1','Bush_1','Bush_2','Flowers','Grass_2','Grass']),x:r()*L,z:r()*L,r:r()*TAU,s:.8+r()*.6})}
function prefOf(theme,d){const base={
 metropole:['haussmann','immeuble','bureaux','boutique','cafe','tourres','maisonsdeville','parc','tourbureaux','residence'],
 foret:['chalet','pavillon','chalet','pavillon','parc','cafe','jardin','bibliotheque','maisonsdeville'],
 lofi:['maisonsdeville','immeuble','cafe','studio','boutique','cinema','parc','jardin','pavillon'],
 givre:['chalet','pavillon','immeuble','cafe','parc','chalet','maisonsdeville'],
 digicore:['studio','arcade','bureaux','tourres','tourbureaux','immeuble','cinema','salleconcert','gratteciel'],
 onirique:['holo','arche','villa','studio','parc','immeuble','dome','iles','tourres']}[theme]||['pavillon','immeuble','parc'];
 return d>.6?base.concat(['gratteciel','siege','tourbureaux']):base}

/* ---------- Capitale : rond-point autour de l'Assemblée, Parlement au nord, Radio à l'est, boulevard vers l'autoroute ---------- */
export const CAPC=SLOT*TILE/2,CAPR=84,CAPR2=200;
export function capitalZone(){const z=new Zone('__capital',{slot:CAP,size:SLOT,theme:'metropole',owner:null});const n=SLOT,r=rng(42),C=CAPC,R=CAPR,R2=CAPR2,L=n*TILE;
 const ring=(rad,t,w)=>{for(let k=0;k<8;k++){const a0=k*Math.PI/4,a1=(k+1)*Math.PI/4,am=(a0+a1)/2,rc=rad/Math.cos(Math.PI/8)*1.03-rad*.03;
  z.roads.push({t,w,a:[C+Math.cos(a0)*rad,C+Math.sin(a0)*rad],b:[C+Math.cos(a1)*rad,C+Math.sin(a1)*rad],c:[C+Math.cos(am)*rc*.985,C+Math.sin(am)*rc*.985]})}};
 ring(R,'boulevard',20);ring(R2,'avenue',14);
 const seg=(t,a,b,w)=>z.roads.push(w?{t,w,a,b,c:null}:{t,a,b,c:null});
 seg('boulevard',[C,C+R],[C,C+R2],20);seg('boulevard',[C,C+R2],[C,L],20);          // sud → autoroute
 seg('avenue',[C-R,C],[C-R2,C]);seg('avenue',[C-R2,C],[0,C]);                       // ouest
 seg('pietonne',[C,C-R],[C,114],12);seg('avenue',[C,C-R2],[C,0]);                    // nord : esplanade du Parlement
 seg('rue',[C+R,C],[396,C]);seg('avenue',[C+R2,C],[L,C]);                             // est : la Radio
 for(const [sx,sz] of [[1,-1],[-1,1],[1,1],[-1,-1]])seg('rue',[C+sx*R*.707,C+sz*R*.707],[C+sx*R2*.707,C+sz*R2*.707]);
 z.rasterRoads();z.refreshB();
 for(let y=0;y<n;y++)for(let x=0;x<n;x++){const d=Math.hypot((x+.5)*TILE-C,(y+.5)*TILE-C);if(d<R-12&&!z.rocc[z.idx(x,y)])z.tiles[z.idx(x,y)]=T.PAVE}
 const put=(t,x,y,ro)=>{if(ro==null)ro=z.bestRot(t,x,y);if(z.canPlace(t,x,y,ro)){z.b.push({t,x,z:y,r:ro,v:Math.floor(r()*1e6),p:pick(r,[0,1,2,-1])});z.refreshB();return true}return false};
 put('parlement',30,12,0);put('radio',50,31,3);
 for(const [t,x,y] of [['mairie',18,18],['musee',42,42],['bibliotheque',42,19],['hopital',18,42],['ecole',24,18],['police',38,17],['pompiers',18,25],['grandparc',41,36],['cinema',25,44],['salleconcert',28,44],['granderoue',18,35],['statue',35,42],['stade',6,22],['piscine',8,44]])put(t,x,y);
 // la Banque centrale (cible des braquages), près de la place
 for(const [x,y] of [[44,24],[20,38],[44,38],[24,24],[46,30],[16,30],[30,46]])if(put('m_neoclassical_bank_building',x,y))break;
 for(let y=14;y<20;y++)for(let x=28;x<36;x++)if(!z.rocc[z.idx(x,y)]&&z.occ[z.idx(x,y)]<0)z.tiles[z.idx(x,y)]=T.PAVE;
 // quartier d'affaires : les tours se dressent au-delà du second anneau, dans les angles de la capitale
 const used=new Set();for(let i=0,got=0;i<4000&&got<6;i++){const x=Math.floor(r()*n),y=Math.floor(r()*n);const d=Math.hypot((x+.5)*TILE-C,(y+.5)*TILE-C);if(d<R+26||!z.nearRoad((x+.5)*TILE,(y+.5)*TILE,TILE*3))continue;const t=pick(r,MINT_SKY.filter(t=>!used.has(t)));if(put(t,x,y)){got++;used.add(t)}}
 for(let i=0;i<1600;i++){const x=Math.floor(r()*n),y=Math.floor(r()*n);if(z.tiles[z.idx(x,y)])continue;if((x>=27&&x<=36&&y<20)||(x>=47&&x<=53&&y>=28&&y<=35))continue;
  const d=Math.hypot((x+.5)*TILE-C,(y+.5)*TILE-C);if(!z.nearRoad((x+.5)*TILE,(y+.5)*TILE,TILE*1.4))continue;
  if(r()<.16&&put(pick(r,MINT_CAP),x,y))continue;
  put(d<R2+20?pick(r,['haussmann','haussmann','immeuble','bureaux','boutique','cafe','haussmann','maisonsdeville','haussmann']):pick(r,['immeuble','residence','maisonsdeville','pavillon','boutique','parc','cafe']),x,y)}
 for(let i=0;i<n*n;i++){const x=i%n,y=Math.floor(i/n);if(z.tiles[i]!==0||z.occ[i]>=0||z.rocc[i])continue;if(r()<.3)z.d.push({m:'CommonTree_'+(1+Math.floor(r()*5)),x:(x+.3+r()*.4)*TILE,z:(y+.3+r()*.4)*TILE,r:r()*TAU,s:.55+r()*.25})}
 return z}
