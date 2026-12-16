/* city.js — les quartiers : grille de tuiles (herbe, route, chemin, eau, pavé), bâtiments, décor.
   Construction des maillages (sol, routes auto-raccordées, bâtiments fusionnés, néons, parties animées),
   collisions, villes de départ générées selon l'ambiance, sauvegarde compacte. */
import * as THREE from 'three';
import {scene} from './render.js';
import {roadTex,pathTex,paveTex,grassTex,buildingMaterial,neonMat} from './textures.js';
import {generate,typeOf,TYPES,TILE,PALETTES,autoPalette,STATS} from './buildings.js';
import {Mesher,V} from './mesher.js';
import {setProps,MODELS} from './assets.js';
import {waterMat,solidMat,glowMat,slotOrigin,SLOT,XL,ZL,CAP,NS} from './world.js';
import {TH} from './data.js';
import {rng,pick,clamp,TAU,hash,fbm} from './util.js';

export const T={GRASS:0,ROAD:1,PATH:2,WATER:3,PAVE:4};
const DIRS=[[0,-1],[1,0],[0,1],[-1,0]]; // N E S W (z négatif = nord)

const roadMat=new THREE.MeshStandardMaterial({map:roadTex,roughness:.85,polygonOffset:true,polygonOffsetFactor:-2,polygonOffsetUnits:-2});
const pathMat=new THREE.MeshStandardMaterial({map:pathTex,roughness:.9,transparent:true,alphaTest:.5,polygonOffset:true,polygonOffsetFactor:-3,polygonOffsetUnits:-3});
const paveMat=new THREE.MeshStandardMaterial({map:paveTex,roughness:.9,polygonOffset:true,polygonOffsetFactor:-1,polygonOffsetUnits:-1});
const zoneGround=new THREE.MeshStandardMaterial({map:grassTex,vertexColors:true,roughness:.95});
const bankMat=new THREE.MeshStandardMaterial({map:paveTex,color:0xc8c0b0,roughness:.9});

export const zones=new Map();   // id -> Zone
const animated=[];              // parties qui tournent

export class Zone{
 constructor(id,o){this.id=id;Object.assign(this,o);this.n=this.size;if(!this.tiles)this.tiles=new Uint8Array(this.n*this.n);if(!this.b)this.b=[];if(!this.d)this.d=[];
  const so=slotOrigin(this.slot[0],this.slot[1]),off=(SLOT-this.n)/2*TILE;this.ox=so.x+off;this.oz=so.z+off;this.group=new THREE.Group();scene.add(this.group);this.occ=new Int16Array(this.n*this.n)}
 get T(){return TH[this.theme]||TH.metropole}
 idx(x,z){return z*this.n+x}
 inside(x,z){return x>=0&&z>=0&&x<this.n&&z<this.n}
 tile(x,z){return this.inside(x,z)?this.tiles[this.idx(x,z)]:-1}
 world(x,z){return{x:this.ox+(x+.5)*TILE,z:this.oz+(z+.5)*TILE}}
 toTile(wx,wz){return{x:Math.floor((wx-this.ox)/TILE),z:Math.floor((wz-this.oz)/TILE)}}
 contains(wx,wz){return wx>=this.ox&&wz>=this.oz&&wx<this.ox+this.n*TILE&&wz<this.oz+this.n*TILE}
 dims(b){const t=typeOf(b.t);return b.r%2?[t.d,t.w]:[t.w,t.d]}
 refreshOcc(){this.occ.fill(-1);this.b.forEach((b,i)=>{const [w,d]=this.dims(b);for(let z=b.z;z<b.z+d;z++)for(let x=b.x;x<b.x+w;x++)if(this.inside(x,z))this.occ[this.idx(x,z)]=i})}
 canPlace(t,x,z,r,ignore=-1){const ty=typeOf(t);const [w,d]=r%2?[ty.d,ty.w]:[ty.w,ty.d];
  for(let k=z;k<z+d;k++)for(let j=x;j<x+w;j++){if(!this.inside(j,k))return false;const o=this.occ[this.idx(j,k)];if(o>=0&&o!==ignore)return false;const tt=this.tiles[this.idx(j,k)];if(tt===T.ROAD||tt===T.WATER)return false}
  return true}
 roadMask(x,z){let m=0;DIRS.forEach(([dx,dz],k)=>{const t=this.tile(x+dx,z+dz);if(t===T.ROAD||(t===-1&&this.edgeLink(x+dx,z+dz)))m|=1<<k});return m}
 edgeLink(x,z){return true}
 pathMask(x,z){let m=0;DIRS.forEach(([dx,dz],k)=>{const t=this.tile(x+dx,z+dz);if(t===T.PATH||t===T.ROAD||t===T.PAVE)m|=1<<k});return m}
 /* orientation conseillée : façade vers la route la plus proche */
 bestRot(t,x,z){const ty=typeOf(t);let best=0,bs=-1;for(let r=0;r<4;r++){const [w,d]=r%2?[ty.d,ty.w]:[ty.w,ty.d];let s=0;
  const side=[[0,d,w,1],[w,0,1,d],[0,-1,w,1],[-1,0,1,d]][r]; // côté de la façade (r=0 sud, 1 est, 2 nord, 3 ouest)
  const [sx,sz,sw,sd]=side;for(let k=0;k<sd;k++)for(let j=0;j<sw;j++){const tt=this.tile(x+sx+j,z+sz+k);if(tt===T.ROAD)s+=2;else if(tt===T.PATH||tt===T.PAVE)s+=1}
  if(s>bs){bs=s;best=r}}return best}
 stats(){let pop=0,jobs=0,green=0,energy=0,cult=0;for(const b of this.b){const s=STATS[b.t]||[0,0];pop+=s[0];jobs+=s[1];const c=typeOf(b.t).cat;if(c==='lei')green++;if(c==='cul')cult++;if(c==='nrj')energy+=b.t==='eolienne'?3:b.t==='solaire'?2:1}
  const trees=this.d.filter(d=>/Tree|Willow/.test(d.m)).length;const roads=this.tiles.reduce((s,t)=>s+(t===T.ROAD),0);
  const need=Math.ceil((pop+jobs)/300);const happy=clamp(Math.round(50+green*4+trees*.25+cult*3+Math.min(0,energy-need)*5-(jobs>pop*1.5?5:0)),0,100);
  return{pop,jobs,green,trees,energy,need,happy,roads,count:this.b.length}}
 serialize(){return{slot:this.slot,size:this.n,theme:this.theme,tiles:btoa(String.fromCharCode(...this.tiles)),b:this.b,d:this.d}}
 static load(id,o){const z=new Zone(id,{slot:o.slot,size:o.size,theme:o.theme,owner:id});try{const s=atob(o.tiles);for(let i=0;i<s.length&&i<z.tiles.length;i++)z.tiles[i]=s.charCodeAt(i)}catch(e){}
  z.b=(o.b||[]).filter(b=>typeOf(b.t));z.d=o.d||[];return z}

 /* ---------- Maillages ---------- */
 build(){
  this.refreshOcc();const g=this.group;while(g.children.length){const c=g.children.pop();c.geometry?.dispose()}
  for(let i=animated.length-1;i>=0;i--)if(animated[i].zone===this)animated.splice(i,1);
  const n=this.n,th=this.T,gc=new THREE.Color(th.ground);
  // sol
  const ground=new Mesher(),roads=[],paths=[],paves=[],water=new Mesher(),banks=new Mesher();
  for(let z=0;z<n;z++)for(let x=0;x<n;x++){const t=this.tiles[this.idx(x,z)],x0=x*TILE,z0=z*TILE;
   if(t===T.WATER){water.flat(x0,z0,x0+TILE,z0+TILE,-.45,0,0xffffff);banks.flat(x0,z0,x0+TILE,z0+TILE,-1.6,0,0x5a6a50);
    DIRS.forEach(([dx,dz],k)=>{const nt=this.tile(x+dx,z+dz);if(nt===T.WATER)return;const a=[[x0,z0,x0+TILE,z0],[x0+TILE,z0,x0+TILE,z0+TILE],[x0+TILE,z0+TILE,x0,z0+TILE],[x0,z0+TILE,x0,z0]][k];
     banks.quad(V(a[2],-1.6,a[3]),V(a[0],-1.6,a[1]),V(a[0],.05,a[1]),V(a[2],.05,a[3]),0,0xb8b0a0,[0,0],[1,0],[1,.3],[0,.3])});continue}
   ground.flat(x0,z0,x0+TILE,z0+TILE,0,0,0xffffff);
   if(t===T.ROAD)roads.push([x,z,this.roadMask(x,z)]);else if(t===T.PATH)paths.push([x,z,this.pathMask(x,z)]);else if(t===T.PAVE)paves.push([x,z])}
  const gm=ground.geometry();const uv=gm.attributes.uv,p=gm.attributes.position,cl=gm.attributes.color,dry=new THREE.Color(th.snow?0xdfe6ee:0x9a9a5c),cc=new THREE.Color();
  for(let i=0;i<uv.count;i++){const wx=p.getX(i)+this.ox,wz=p.getZ(i)+this.oz;uv.setXY(i,wx/9,wz/9);cc.copy(gc).lerp(dry,fbm(wx*.02,wz*.02,3)*.55).multiplyScalar(.9+fbm(wx*.07+5,wz*.07,2)*.2);cl.setXYZ(i,cc.r,cc.g,cc.b)}
  const add=(geo,mat,cast=false,recv=true)=>{const m=new THREE.Mesh(geo,mat);m.position.set(this.ox,0,this.oz);m.castShadow=cast;m.receiveShadow=recv;g.add(m);return m};
  add(gm,zoneGround);
  if(water.count){add(water.geometry(),waterMat,false,false).renderOrder=1;add(banks.geometry(),bankMat)}
  const tq=(list,y,atlas)=>{const pos=[],uvs=[];for(const [x,z,m] of list){const x0=x*TILE,z0=z*TILE,cu=atlas?(m%4)/4:0,cv=atlas?1-Math.floor(m/4)/4:1,s=atlas?.25:1;
    const U=(a,b)=>atlas?[cu+(.003+a*.994)*s,cv-(.003+b*.994)*s]:[(x0+a*TILE+this.ox)/6,(z0+b*TILE+this.oz)/6];
    const P=[[x0,z0,0,0],[x0+TILE,z0,1,0],[x0+TILE,z0+TILE,1,1],[x0,z0+TILE,0,1]];
    for(const k of [0,3,2,0,2,1]){pos.push(P[k][0],y,P[k][1]);uvs.push(...U(P[k][2],P[k][3]))}}
   const geo=new THREE.BufferGeometry();geo.setAttribute('position',new THREE.Float32BufferAttribute(pos,3));geo.setAttribute('uv',new THREE.Float32BufferAttribute(uvs,2));geo.computeVertexNormals();return geo};
  if(roads.length)add(tq(roads,.02,true),roadMat);if(paths.length)add(tq(paths,.03,true),pathMat);if(paves.length)add(tq(paves.map(([x,z])=>[x,z,0]),.025,false),paveMat);
  // raccords vers les avenues
  const links=new Mesher();
  for(let k=0;k<n;k++)for(const [x,z,dir] of [[k,0,0],[n-1,k,1],[k,n-1,2],[0,k,3]]){if(this.tiles[this.idx(x,z)]!==T.ROAD)continue;const L=this.linkLen(dir);if(L<=0)continue;
   const x0=x*TILE,z0=z*TILE;const r=[[x0+.96,z0-L,x0+TILE-.96,z0],[x0+TILE,z0+.96,x0+TILE+L,z0+TILE-.96],[x0+.96,z0+TILE,x0+TILE-.96,z0+TILE+L],[x0-L,z0+.96,x0,z0+TILE-.96]][dir];
   links.box((r[0]+r[2])/2,0,(r[1]+r[3])/2,r[2]-r[0],.04,r[3]-r[1],{col:0x4a4d52,top:0x4a4d52})}
  if(links.count)add(links.geometry(),solidMat);
  // bâtiments
  const M=new Mesher(),N=new Mesher(),props=[];
  this.b.forEach((b,i)=>{const ty=typeOf(b.t),pal=b.p>=0&&PALETTES[b.p]?PALETTES[b.p]:autoPalette(th,b.v),key=b.t+'|'+b.v+'|'+(b.p??-1)+'|'+this.theme;
   let gen=cache.get(key);if(!gen){gen=generate(b.t,b.v,{w:pal.w,r:pal.r,a:pal.a},th);cache.set(key,gen);if(cache.size>600)cache.delete(cache.keys().next().value)}
   const [w,d]=this.dims(b),cx=(b.x+w/2)*TILE,cz=(b.z+d/2)*TILE,ry=b.r*Math.PI/2;
   const mat=new THREE.Matrix4().compose(V(cx,0,cz),new THREE.Quaternion().setFromAxisAngle(V(0,1,0),ry),V(1,1,1));
   M.append(gen.m,mat);N.append(gen.n,mat);
   const c=Math.cos(ry),s=Math.sin(ry);
   for(const p of gen.props)props.push({m:p.m,x:this.ox+cx+p.x*c+p.z*s,z:this.oz+cz-p.x*s+p.z*c,y:p.y||0,r:(p.r||0)+ry+(p.car?0:0),s:p.s||1,b:i});
   for(const a of gen.anim.concat(gen.animN)){const geo=a.geo.geometry(),mesh=new THREE.Mesh(geo,gen.animN.includes(a)?neonMat:buildingMaterial());const piv=new THREE.Group();
    piv.position.set(this.ox+cx+a.x*c+a.z*s,a.y,this.oz+cz-a.x*s+a.z*c);piv.rotation.y=ry;const spin=new THREE.Group();piv.add(spin);spin.add(mesh);mesh.castShadow=true;g.add(piv);animated.push({zone:this,o:spin,axis:a.axis,speed:a.speed})}
   b._h=gen.h});
  // lampadaires automatiques le long des routes
  for(const [x,z,m] of roads){if((x+z)%2)continue;const st=m===5||m===10;if(!st&&m!==0)continue;const x0=x*TILE,z0=z*TILE;
   const [lx,lz,ox,oz]=m===5?[x0+.55,z0+TILE/2,1,0]:[x0+TILE/2,z0+.55,0,1];M.cyl(lx,0,lz,.08,5.5,{seg:6,col:0x2e3238});M.beam(lx,5.5,lz,lx+ox*1.3,5.8,lz+oz*1.3,.09,0x2e3238);N.box(lx+ox*1.4,5.65,lz+oz*1.4,.55,.1,.3,{col:0xfff0c8})}
  if(M.count){const bm=add(M.geometry(),buildingMaterial(),true,true);bm.userData.zone=this.id}
  if(N.count)add(N.geometry(),glowMat);
  // décor libre (arbres, rochers…) + marges plantées
  for(const d of this.d)props.push({m:d.m,x:this.ox+d.x,z:this.oz+d.z,r:d.r,s:d.s});
  this.props=props;setProps('zone:'+this.id,props);
  this.colBoxes=this.b.map((b,i)=>{const ty=typeOf(b.t);if(['lei'].includes(ty.cat)&&!['stade','piscine','granderoue','kiosque','parking'].includes(b.t))return null;const [w,d]=this.dims(b);const ins=ty.id==='pavillon'||ty.id==='chalet'?1.2:.6;
   return{x0:this.ox+b.x*TILE+ins,z0:this.oz+b.z*TILE+ins,x1:this.ox+(b.x+w)*TILE-ins,z1:this.oz+(b.z+d)*TILE-ins}}).filter(Boolean);
  this.circles=props.filter(p=>/Tree|Willow|Rock_|Stump|Cop|Car|SUV|Taxi/.test(p.m)).map(p=>({x:p.x,z:p.z,r:/Rock/.test(p.m)?.5*p.s:/Tree|Willow|Stump/.test(p.m)?.35*p.s:1.2}));
  buildMargin(this);
 }
 linkLen(dir){/* distance du bord du quartier au trottoir de l'avenue */const so=slotOrigin(this.slot[0],this.slot[1]);
  if(dir===0){const z=ZL[this.slot[1]];return this.oz-(z+10)}if(dir===2){const z=ZL[this.slot[1]+1];return(z-10)-(this.oz+this.n*TILE)}
  if(dir===3){const x=XL[this.slot[0]];return this.ox-(x+10)}const x=XL[this.slot[0]+1];return(x-10)-(this.ox+this.n*TILE)}
 /* hauteur maximale autour d'un point (pour la caméra) */
 blocked(wx,wz,r=.35){for(const c of this.colBoxes||[])if(wx>c.x0-r&&wx<c.x1+r&&wz>c.z0-r&&wz<c.z1+r)return c;return null}
 waterAt(wx,wz){const t=this.toTile(wx,wz);return this.tile(t.x,t.z)===T.WATER}
}
const cache=new Map();
/* marges entre le quartier et le bord de l'emplacement : pelouse et arbres */
function buildMargin(z){const r=rng(hash(z.id+'m')),list=[],so=slotOrigin(z.slot[0],z.slot[1]),S=SLOT*TILE,m=z.ox-so.x;if(m<4){setProps('margin:'+z.id,null);return}
 for(let i=0;i<z.n*4;i++){const side=Math.floor(r()*4),t=r();let x,y;const k=4+r()*(m-8);
  if(side===0){x=so.x+t*S;y=so.z+k}else if(side===1){x=so.x+S-k;y=so.z+t*S}else if(side===2){x=so.x+t*S;y=so.z+S-k}else{x=so.x+k;y=so.z+t*S}
  // ne pas boucher les raccords de routes
  const lt=z.toTile(x,y);let bad=false;for(let d=-1;d<=1;d++){const tx=clamp(lt.x+d,0,z.n-1),tz=clamp(lt.z+d,0,z.n-1);if(z.tile(tx,0)===T.ROAD&&Math.abs(x-z.world(tx,0).x)<7)bad=true;if(z.tile(tx,z.n-1)===T.ROAD&&Math.abs(x-z.world(tx,0).x)<7)bad=true;if(z.tile(0,tz)===T.ROAD&&Math.abs(y-z.world(0,tz).z)<7)bad=true;if(z.tile(z.n-1,tz)===T.ROAD&&Math.abs(y-z.world(0,tz).z)<7)bad=true}
  if(bad)continue;const sp=pick(r,z.T.trees);list.push({m:sp+'_'+(1+Math.floor(r()*(sp.includes('Snow')?3:5))),x,z:y,s:.7+r()*.4,r:r()*TAU})}
 setProps('margin:'+z.id,list);z.circles.push(...list.map(p=>({x:p.x,z:p.z,r:.35*p.s})))}

export function animate(dt){for(const a of animated){a.o.rotation[a.axis]+=a.speed*dt}}

/* ---------- Villes de départ ---------- */
export function generateTown(z,level=10,seed=1){
 const r=rng(hash(z.id+':'+seed)),n=z.n,th=z.T;z.tiles.fill(0);z.b=[];z.d=[];z.refreshOcc();
 // trame de rues : blocs de 4 à 6 tuiles
 const step=pick(r,[5,6,6,7]),lines=[];for(let k=2+Math.floor(r()*2);k<n-1;k+=step)lines.push(k);
 for(const k of lines)for(let i=0;i<n;i++){z.tiles[z.idx(k,i)]=T.ROAD;z.tiles[z.idx(i,k)]=T.ROAD}
 // une place pavée et un parc
 const cx=lines[Math.floor(lines.length/2)]+1,cz=lines[Math.floor(lines.length/2)-1]+1;
 for(let a=0;a<step-1;a++)for(let b=0;b<step-1;b++)if(z.inside(cx+a,cz+b)&&z.tiles[z.idx(cx+a,cz+b)]===0)z.tiles[z.idx(cx+a,cz+b)]=T.PAVE;
 z.refreshOcc();
 const dens=clamp(level/24,0,1),pref=prefOf(z.theme,dens);
 const TALL=new Set(['gratteciel','siege','tourbureaux','tourres']),maxTall=Math.round(1+dens*4);let tall=0;
 const tryPlace=(t,x,zz)=>{if(TALL.has(t)&&tall>=maxTall)return false;const ro=z.bestRot(t,x,zz);if(!z.canPlace(t,x,zz,ro))return false;const ty=typeOf(t);if(ty.prem&&!z.prem)return false;z.b.push({t,x,z:zz,r:ro,v:Math.floor(r()*1e6),p:-1});if(TALL.has(t))tall++;z.refreshOcc();return true};
 // centre : monument ou place
 tryPlace(z.prem&&r()<.6?pick(r,['holo','arche']):pick(r,['place','kiosque','statue']),cx+1,cz+1);
 const fill=.55+dens*.35;
 for(let i=0;i<n*n*fill*.6;i++){const x=Math.floor(r()*n),zz=Math.floor(r()*n);if(z.tiles[z.idx(x,zz)]!==0||z.occ[z.idx(x,zz)]>=0)continue;
  // près d'une route
  let near=false;for(const [dx,dz] of DIRS)if(z.tile(x+dx,zz+dz)===T.ROAD)near=true;if(!near&&r()<.8)continue;
  const t=pick(r,pref);tryPlace(t,x,zz)||tryPlace(pick(r,['pavillon','boutique','parc','immeuble']),x,zz)}
 // arbres sur les tuiles libres
 for(let i=0;i<n*n;i++){const x=i%n,zz=Math.floor(i/n);if(z.tiles[i]!==0||z.occ[i]>=0)continue;if(r()<.55){const k=1+Math.floor(r()*3);for(let j=0;j<k;j++){const sp=pick(r,th.trees);z.d.push({m:sp+'_'+(1+Math.floor(r()*(sp.includes('Snow')?3:5))),x:(x+.2+r()*.6)*TILE,z:(zz+.2+r()*.6)*TILE,r:r()*TAU,s:.6+r()*.35})}}}
}
function prefOf(theme,d){const base={
 metropole:['haussmann','immeuble','bureaux','boutique','cafe','tourres','maisonsdeville','parc','tourbureaux','residence'],
 foret:['chalet','pavillon','chalet','pavillon','parc','cafe','jardin','bibliotheque','maisonsdeville'],
 lofi:['maisonsdeville','immeuble','cafe','studio','boutique','cinema','parc','jardin','pavillon'],
 givre:['chalet','pavillon','immeuble','cafe','parc','chalet','maisonsdeville'],
 digicore:['studio','arcade','bureaux','tourres','tourbureaux','immeuble','cinema','salleconcert','gratteciel'],
 onirique:['holo','arche','villa','studio','parc','immeuble','dome','iles','tourres']}[theme]||['pavillon','immeuble','parc'];
 return d>.6?base.concat(['gratteciel','siege','tourbureaux']):base}

/* ---------- Capitale ---------- */
export function capitalZone(){const z=new Zone('__capital',{slot:CAP,size:SLOT,theme:'metropole',owner:null});const n=SLOT,r=rng(42);
 const set=(x0,z0,x1,z1,t)=>{for(let x=x0;x<=x1;x++)for(let k=z0;k<=z1;k++)if(z.inside(x,k))z.tiles[z.idx(x,k)]=t};
 // avenues de la capitale
 for(const k of [3,10,21,28]){set(k,0,k,n-1,T.ROAD);set(0,k,n-1,k,T.ROAD)}
 set(11,11,20,20,T.PAVE);   // Grande Place (l'Assemblée s'y trouve)
 set(15,0,16,10,T.PAVE);set(15,21,16,n-1,T.PAVE);set(0,15,10,16,T.PAVE);set(21,15,n-1,16,T.PAVE);
 z.refreshOcc();
 const put=(t,x,y,ro=0)=>{if(z.canPlace(t,x,y,ro)){z.b.push({t,x,z:y,r:ro,v:Math.floor(r()*1e6),p:pick(r,[0,1,2,-1])});z.refreshOcc()}};
 put('mairie',4,4,0);put('musee',22,22,2);put('bibliotheque',22,4,0);put('hopital',4,22,0);put('ecole',29,4,3);put('police',8,8,0);put('pompiers',4,8,0);
 put('grandparc',22,7,0);put('parc',12,4,0);put('parc',19,4,0);put('place',12,22,2);put('place',19,22,2);put('kiosque',12,7,0);put('statue',19,7,0);
 put('granderoue',24,12,1);put('stade',4,12,1);put('cinema',8,22,2);put('studio',8,25,2);put('salleconcert',11,25,2);put('cafe',17,8,0);put('cafe',13,8,0);
 for(let i=0;i<220;i++){const x=Math.floor(r()*n),y=Math.floor(r()*n);if(z.tiles[z.idx(x,y)])continue;put(pick(r,['haussmann','haussmann','immeuble','bureaux','boutique','cafe','haussmann','maisonsdeville']),x,y,z.bestRot('immeuble',x,y))}
 return z}
