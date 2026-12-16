'use strict';
/* =====================================================================
   terrain.js — plan de la ville (quartiers, routes, gare, aéroport),
   relief lisse (collines, montagnes, lac, rivière, ruisseau), maillage
   du terrain, routes, réseau de chemins, forêts, rochers, éoliennes.
   ===================================================================== */

let plots=[],PM=new Map(),roads=[],RR=230,RB=196,CR=254,pads=[];
let HB=null,HF=null;const N1=SEG+1,CELL=2*W/SEG;
let LAKE=[0,0];const LAKE_R=58;
let riverPts=[],streamPts=[],streamProf=[],streamW=[];
const AIR={a:A_AIR,cx:0,cz:0,ex:[0,0],ez:[0,0]};
const STA={x:0,z:0};
const world=new THREE.Group();scene.add(world);
let terrainMesh=null,worldAnims=[],colliders=[];
const plotOf=id=>PM.get(id);

/* ----- Repère local de l'aéroport (x le long de la piste, z vers l'extérieur) ----- */
const airLocal=(x,z)=>{const dx=x-AIR.cx,dz=z-AIR.cz;return[dx*AIR.ex[0]+dz*AIR.ex[1],dx*AIR.ez[0]+dz*AIR.ez[1]]};
const airWorld=(lx,lz)=>[AIR.cx+AIR.ex[0]*lx+AIR.ez[0]*lz,AIR.cz+AIR.ex[1]*lx+AIR.ez[1]*lz];

/* ----- Plan : position des quartiers et anneaux ----- */
function computeLayout(){
 const placed=[];
 const fits=(x,z,R)=>{const d=Math.hypot(x,z),a=Math.atan2(z,x);
  if(d-R<RING+ROADW/2+5)return false;
  for(let i=0;i<AVN;i++){const da=angDiff(a,avA(i));if(Math.abs(da)<Math.PI/2&&Math.abs(Math.sin(da))*d<R+ROADW/2+4)return false}
  for(const p of placed)if(Math.hypot(p.x-x,p.z-z)<p.R+R+12)return false;
  return true};
 const place=(R,seed,dmin=0)=>{for(let d=Math.max(dmin,RING+R+ROADW/2+6);d<900;d+=5){const n=Math.max(12,Math.ceil(TAU*d/5)),off=seed%997/997*TAU;
  for(let k=0;k<n;k++){const a=off+k/n*TAU,x=Math.cos(a)*d,z=Math.sin(a)*d;if(fits(x,z,R)){const p={x,z,R};placed.push(p);return p}}}return{x:0,z:600,R}};
 const def={};
 for(const m of DATA.members)def[m.id]=place(plotRadius(m),hash(m.id));
 let ext=0;for(const p of placed)ext=Math.max(ext,Math.hypot(p.x,p.z)+p.R);
 def.__prison=place(PRISON_R,hash('prison'),ext-PRISON_R);
 ext=Math.max(ext,Math.hypot(def.__prison.x,def.__prison.z)+PRISON_R);
 RB=Math.max(ext+12,RING+70);RR=RB+34;CR=RR+24;
 [AIR.cx,AIR.cz]=polar(A_AIR,RR+150);AIR.ex=[Math.sin(A_AIR),-Math.cos(A_AIR)];AIR.ez=[Math.cos(A_AIR),Math.sin(A_AIR)];
 [STA.x,STA.z]=polar(A_ST,RR-17);
 LAKE=polar(A_LAKE,RR+250);
 const cat=(pts,n)=>new THREE.CatmullRomCurve3(pts.map(p=>new THREE.Vector3(p[0],0,p[1]))).getSpacedPoints(n).map(v=>[v.x,v.z]);
 riverPts=cat([polar(A_LAKE+.02,RR+250),polar(A_LAKE-.12,RR+330),polar(A_LAKE-.3,RR+420),polar(A_LAKE-.38,W*1.25)],90);
 streamPts=cat([polar(A_MNT+.12,RR+340),polar(A_MNT-.38,RR+300),polar(A_LAKE+.5,RR+285),polar(A_LAKE+.15,RR+252)],80);
 plots=[];PM.clear();
 for(const m of DATA.members){const o=state.ov[m.id]?.pos,d=def[m.id];const p={id:m.id,m,x:o?o.x:d.x,z:o?o.z:d.z,R:plotRadius(m),T:TH[themeOf(m)],h:CITY_H,A:[],cols:[]};plots.push(p);PM.set(m.id,p)}
 const pp={id:'__prison',m:null,x:def.__prison.x,z:def.__prison.z,R:PRISON_R,T:PRISON_T,h:CITY_H,A:[],cols:[]};plots.push(pp);PM.set('__prison',pp);
}

/* ----- Distance à une polyligne (avec boîte englobante) ----- */
function polyBox(pts,pad){let a=1e9,b=-1e9,c=1e9,d=-1e9;for(const p of pts){a=Math.min(a,p[0]);b=Math.max(b,p[0]);c=Math.min(c,p[1]);d=Math.max(d,p[1])}return[a-pad,b+pad,c-pad,d+pad]}
let riverBox=null,streamBox=null;
function distPoly(pts,box,x,z){
 if(box&&(x<box[0]||x>box[1]||z<box[2]||z>box[3]))return{d:1e9,k:0,t:0};
 let best=1e9,bk=0,bt=0;
 for(let k=0;k<pts.length-1;k++){const a=pts[k],b=pts[k+1],dx=b[0]-a[0],dz=b[1]-a[1],L=dx*dx+dz*dz||1;let u=((x-a[0])*dx+(z-a[1])*dz)/L;u=clamp(u,0,1);const px=a[0]+dx*u-x,pz=a[1]+dz*u-z,d=px*px+pz*pz;if(d<best){best=d;bk=k;bt=u}}
 return{d:Math.sqrt(best),k:bk,t:(bk+bt)/(pts.length-1)}}

/* ----- Relief ----- */
function baseHeight(x,z){
 const d=Math.hypot(x,z),a=Math.atan2(z,x);
 let h=CITY_H+2+(fbm(x*.0032+3,z*.0032-7,5)-.47)*52+(fbm(x*.017,z*.017,3)-.5)*5;
 const mm=clamp(1-Math.abs(angDiff(a,A_MNT))/1.35+(fbm(Math.cos(a)*2+9,Math.sin(a)*2+1,3)-.5)*.9,0,1)*smooth(CR+40,CR+260,d);
 if(mm>0){const rid=1-Math.abs(2*fbm(x*.0052+11,z*.0052+5,5)-1);h+=mm*(Math.pow(rid,1.7)*210+25)}
 const Rc=W*.86+(fbm(Math.cos(a)*1.3+20,Math.sin(a)*1.3,3)-.5)*170;
 h=lerp(h,-24,smooth(Rc-120,Rc+30,d));
 const ld=Math.hypot(x-LAKE[0],z-LAKE[1])/(LAKE_R*(.85+.3*fbm(x*.02,z*.02,2)));
 if(ld<1.9){const tb=ld<1?-7+6.2*ld*ld:.8+(ld-1)*9;h=lerp(Math.min(h,tb),h,smooth(1,1.9,ld))}
 const rd=distPoly(riverPts,riverBox,x,z);
 if(rd.d<60){const w=9+rd.t*12,tb=rd.d<w?-3.5+2.8*(rd.d/w)**2:.6+(rd.d-w)*.8;h=lerp(Math.min(h,tb),h,smooth(w,w+30,rd.d))}
 return h}
function finalHeight(x,z,hb){
 const d=Math.hypot(x,z);
 let h=lerp(CITY_H+(fbm(x*.012+40,z*.012,3)-.5)*2.4,hb,smooth(CR-10,CR+150,d));
 const dr=Math.abs(d-RR);if(dr<26)h=lerp(CITY_H,h,smooth(6,26,dr));
 const al=airLocal(x,z),dx=Math.max(0,Math.abs(al[0])-140),dz=Math.max(0,al[1]>0?al[1]-42:-al[1]-60),da=Math.hypot(dx,dz);
 if(da<55)h=lerp(CITY_H,h,smooth(0,55,da));
 for(const p of pads){const dd=Math.hypot(x-p.x,z-p.z);if(dd<p.R+p.b)h=lerp(p.h,h,smooth(p.R,p.R+p.b,dd))}
 return h}
function computeBase(){
 riverBox=polyBox(riverPts,70);streamBox=polyBox(streamPts,40);
 HB=new Float32Array(N1*N1);
 for(let j=0;j<N1;j++)for(let i=0;i<N1;i++)HB[j*N1+i]=baseHeight(-W+i*CELL,-W+j*CELL);
 // ruisseau de montagne : profil toujours descendant jusqu'au lac
 streamProf=[];streamW=[];let mn=1e9;
 for(let k=0;k<streamPts.length;k++){const p=streamPts[k];mn=Math.min(mn,sampleGrid(HB,p[0],p[1])-.5);streamProf.push(mn);streamW.push(3+k/streamPts.length*4)}
 const n=streamProf.length;for(let k=0;k<n;k++)streamProf[k]=Math.max(lerp(streamProf[k],.6,smooth(n*.8,n-1,k)),.6);
 for(let pass=0;pass<3;pass++)for(let k=1;k<n-1;k++)streamProf[k]=Math.min(streamProf[k-1],(streamProf[k-1]+streamProf[k]+streamProf[k+1])/3);
 for(let j=0;j<N1;j++)for(let i=0;i<N1;i++){const x=-W+i*CELL,z=-W+j*CELL,r=distPoly(streamPts,streamBox,x,z);if(r.d>40)continue;
  const w=streamW[r.k],ph=streamProf[r.k],idx=j*N1+i;let h=HB[idx];
  const tb=r.d<w?ph-1.6*(1-(r.d/w)**2):ph+(r.d-w)*.7;HB[idx]=lerp(Math.min(h,tb),h,smooth(w,w+22,r.d))}
}
function sampleGrid(A,x,z){const fx=clamp((x+W)/CELL,0,SEG-.001),fz=clamp((z+W)/CELL,0,SEG-.001),i=Math.floor(fx),j=Math.floor(fz),u=fx-i,v=fz-j,k=j*N1+i;
 const h00=A[k],h10=A[k+1],h01=A[k+N1],h11=A[k+N1+1];return u+v<=1?h00+(h10-h00)*u+(h01-h00)*v:h11+(h01-h11)*(1-u)+(h10-h11)*(1-v)}
const hAt=(x,z)=>Math.abs(x)>=W||Math.abs(z)>=W?-24:sampleGrid(HF,x,z);
const baseAt=(x,z)=>Math.abs(x)>=W||Math.abs(z)>=W?-24:sampleGrid(HB,x,z);
function slopeAt(x,z){const e=2;return Math.hypot(hAt(x+e,z)-hAt(x-e,z),hAt(x,z+e)-hAt(x,z-e))/(2*e)}

function computePads(){
 pads=[{x:0,z:0,R:PR+3,b:18,h:CITY_H},{x:STA.x,z:STA.z,R:24,b:16,h:CITY_H}];
 for(const p of plots){const d=Math.hypot(p.x,p.z);
  if(d>CR-20){let s=0,n=0;for(let i=0;i<8;i++){const a=i/8*TAU;s+=baseAt(p.x+Math.cos(a)*p.R*.6,p.z+Math.sin(a)*p.R*.6);n++}s+=baseAt(p.x,p.z)*2;p.h=Math.max(WL+2.5,Math.round(s/(n+2)*2)/2)}
  else p.h=CITY_H;
  pads.push({x:p.x,z:p.z,R:p.R+1.5,b:16,h:p.h})}
}
function computeFinal(){HF=new Float32Array(N1*N1);for(let j=0;j<N1;j++)for(let i=0;i<N1;i++){const k=j*N1+i;HF[k]=finalHeight(-W+i*CELL,-W+j*CELL,HB[k])}}

/* ----- Maillage du terrain (couleurs selon altitude et pente) ----- */
let terrainGeo=null;
function buildTerrainMesh(){
 if(!terrainGeo){terrainGeo=new THREE.BufferGeometry();
  const pos=new Float32Array(N1*N1*3),uv=new Float32Array(N1*N1*2),idx=new Uint32Array(SEG*SEG*6);
  for(let j=0;j<N1;j++)for(let i=0;i<N1;i++){const k=j*N1+i;pos[k*3]=-W+i*CELL;pos[k*3+2]=-W+j*CELL;uv[k*2]=i/SEG;uv[k*2+1]=j/SEG}
  let q=0;for(let j=0;j<SEG;j++)for(let i=0;i<SEG;i++){const a=j*N1+i,b=a+N1,c=a+1,d=b+1;idx[q++]=a;idx[q++]=b;idx[q++]=c;idx[q++]=b;idx[q++]=d;idx[q++]=c}
  terrainGeo.setAttribute('position',new THREE.BufferAttribute(pos,3));terrainGeo.setAttribute('uv',new THREE.BufferAttribute(uv,2));
  terrainGeo.setAttribute('color',new THREE.BufferAttribute(new Float32Array(N1*N1*3),3));terrainGeo.setIndex(new THREE.BufferAttribute(idx,1))}
 const pos=terrainGeo.attributes.position.array;for(let k=0;k<N1*N1;k++)pos[k*3+1]=HF[k];
 terrainGeo.attributes.position.needsUpdate=true;terrainGeo.computeVertexNormals();terrainGeo.computeBoundingSphere();
 const nrm=terrainGeo.attributes.normal.array,col=terrainGeo.attributes.color.array,c=new THREE.Color(),t=new THREE.Color();
 const C=o=>new THREE.Color(o).convertSRGBToLinear();
 const sand=C(0xd6c393),wet=C(0x8f8160),g1=C(0x5b8a36),g2=C(0x86a04a),dry=C(0x9a9a5e),forest=C(0x3e6a2c),rock=C(0x7b766e),rock2=C(0x958f85),snow=C(0xf4f7fa),city=C(0x6d9440);
 for(let j=0;j<N1;j++)for(let i=0;i<N1;i++){const k=j*N1+i,x=-W+i*CELL,z=-W+j*CELL,h=HF[k],ny=nrm[k*3+1],sl=1-ny,n=fbm(x*.02,z*.02,3),n2=vn(x*.15,z*.15);
  if(h<WL+1.5){c.copy(wet).lerp(sand,smooth(WL-2,WL+1,h))}
  else{c.copy(g1).lerp(g2,smooth(.35,.7,n));
   const d=Math.hypot(x,z);if(d<CR)c.lerp(city,.35);
   c.lerp(forest,smooth(.45,.62,fbm(x*.008+100,z*.008,4))*.55);
   c.lerp(dry,smooth(30,90,h-CITY_H)*.6);
   c.lerp(t.copy(rock).lerp(rock2,n2),Math.max(smooth(.3,.5,sl),smooth(120,170,h)));
   if(h>150+n*40&&sl<.6)c.lerp(snow,smooth(150+n*40,175+n*40,h))}
  c.multiplyScalar(.95+n2*.1);col[k*3]=c.r;col[k*3+1]=c.g;col[k*3+2]=c.b}
 terrainGeo.attributes.color.needsUpdate=true;
 if(!terrainMesh){const dt=detailTex();dt.repeat.set(270,270);
  terrainMesh=new THREE.Mesh(terrainGeo,new THREE.MeshStandardMaterial({vertexColors:true,map:dt,roughness:.96}));terrainMesh.receiveShadow=true;terrainMesh.castShadow=false;scene.add(terrainMesh)}
}

/* ----- Routes ----- */
function resample(pts,step,loop){const out=[];const P=loop?[...pts,pts[0]]:pts;for(let k=0;k<P.length-1;k++){const a=P[k],b=P[k+1],L=Math.hypot(b[0]-a[0],b[1]-a[1]),n=Math.max(1,Math.ceil(L/step));for(let i=0;i<n;i++)out.push([lerp(a[0],b[0],i/n),lerp(a[1],b[1],i/n)])}if(!loop)out.push(P[P.length-1]);return out}
const circlePts=(r,n)=>{const p=[];for(let i=0;i<n;i++){const a=i/n*TAU;p.push([Math.cos(a)*r,Math.sin(a)*r])}return p};
function computeRoads(){
 roads=[{pts:circlePts(RING,140),w:ROADW,kind:'main',loop:true,name:'Rocade'},{pts:circlePts(RB,Math.ceil(TAU*RB/6)),w:ROADW,kind:'main',loop:true,name:'Boulevard'}];
 for(let i=0;i<AVN;i++){const a=avA(i),end=i===0?RR-30:i===1?RR+96:RB;roads.push({pts:[polar(a,PR-2),polar(a,end)],w:ROADW,kind:'main',name:'Avenue'})}
 const main=roads.flatMap(r=>resample(r.pts,4,r.loop));
 for(const p of plots){let best=null,bd=1e9;for(const q of main){const d=Math.hypot(q[0]-p.x,q[1]-p.z);if(d<bd){bd=d;best=q}}
  const dx=best[0]-p.x,dz=best[1]-p.z,L=Math.hypot(dx,dz)||1,ux=dx/L,uz=dz/L;
  p.ent={x:p.x+ux*(p.R-2),z:p.z+uz*(p.R-2),a:Math.atan2(ux,uz)};
  const e2=[p.x+ux*(p.R-3),p.z+uz*(p.R-3)],end=[best[0]-ux*ROADW*.3,best[1]-uz*ROADW*.3];
  if(Math.hypot(end[0]-e2[0],end[1]-e2[1])>2)roads.push({pts:[e2,end],w:5,kind:'drive',plot:p.id})}
}
function ribbon(pts,w,off,loop,vScale=16){
 const P=resample(pts,3,loop);if(loop)P.push(P[0]);const n=P.length,pos=new Float32Array(n*6),uv=new Float32Array(n*4),idx=[];let cum=0;
 for(let i=0;i<n;i++){const a=P[Math.max(0,i-1)],b=P[Math.min(n-1,i+1)];let tx=b[0]-a[0],tz=b[1]-a[1];const L=Math.hypot(tx,tz)||1;tx/=L;tz/=L;const px=-tz*w/2,pz=tx*w/2;
  if(i)cum+=Math.hypot(P[i][0]-P[i-1][0],P[i][1]-P[i-1][1]);
  const l=[P[i][0]+px,P[i][1]+pz],r=[P[i][0]-px,P[i][1]-pz];
  pos.set([l[0],hAt(l[0],l[1])+off,l[1],r[0],hAt(r[0],r[1])+off,r[1]],i*6);uv.set([0,cum/vScale,1,cum/vScale],i*4);
  if(i<n-1){const q=i*2;idx.push(q,q+2,q+1,q+1,q+2,q+3)}}
 const g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.BufferAttribute(pos,3));g.setAttribute('uv',new THREE.BufferAttribute(uv,2));g.setIndex(idx);g.computeVertexNormals();
 // les normales doivent pointer vers le haut
 const nr=g.attributes.normal;if(nr.count&&nr.getY(0)<0){for(let i=0;i<idx.length;i+=3){const t=idx[i+1];idx[i+1]=idx[i+2];idx[i+2]=t}g.setIndex(idx);g.computeVertexNormals()}
 return g}
function buildRoads(){
 const grp=new THREE.Group();world.add(grp);
 for(const r of roads){
  if(r.kind==='main'){const s=new THREE.Mesh(ribbon(r.pts,r.w+5,.14,r.loop),roadMat('side'));s.receiveShadow=true;grp.add(s)}
  const m=new THREE.Mesh(ribbon(r.pts,r.w,.22,r.loop),roadMat(r.kind==='drive'?'drive':'main'));m.receiveShadow=true;grp.add(m)}
 // lampadaires le long des grands axes
 const lp=[];for(const r of roads){if(r.kind!=='main')continue;const P=resample(r.pts,26,r.loop);P.forEach((p,i)=>{const a=P[(i+1)%P.length],tx=a[0]-p[0],tz=a[1]-p[1],L=Math.hypot(tx,tz)||1,s=i%2?1:-1,o=r.w/2+1.8;
  const x=p[0]-tz/L*o*s,z=p[1]+tx/L*o*s;if(Math.hypot(x,z)<PR+1)return;lp.push([x,hAt(x,z),z])})}
 const pole=new THREE.InstancedMesh(cy(.08,.12,5,8),M(0x2a2c32,{metalness:.6,roughness:.4}),lp.length),head=new THREE.InstancedMesh(sp(.28,10,8),NM(0xffe2b0,4),lp.length),m4=new THREE.Matrix4();
 lp.forEach((p,i)=>{pole.setMatrixAt(i,m4.makeTranslation(p[0],p[1]+2.5,p[2]));head.setMatrixAt(i,m4.makeTranslation(p[0],p[1]+5.1,p[2]))});
 pole.castShadow=true;pole.frustumCulled=head.frustumCulled=false;grp.add(pole,head);
}

/* ----- Réseau de chemins (piétons et voitures) ----- */
let GN=[];
function buildGraph(){
 GN=[];const link=(a,b)=>{if(a===b||a.nb.includes(b))return;a.nb.push(b);b.nb.push(a)};
 roads.forEach((r,ri)=>{const P=resample(r.pts,7,r.loop);let prev=null,first=null;for(const p of P){const n={x:p[0],z:p[1],nb:[],i:GN.length,road:ri,drive:r.kind==='drive'};GN.push(n);if(prev)link(prev,n);else first=n;prev=n}if(r.loop)link(prev,first)});
 const cell=new Map(),ck=(x,z)=>Math.floor(x/8)+','+Math.floor(z/8);
 for(const n of GN){const k=ck(n.x,n.z);(cell.get(k)||cell.set(k,[]).get(k)).push(n)}
 for(const n of GN){const cx=Math.floor(n.x/8),cz=Math.floor(n.z/8);for(let a=-1;a<=1;a++)for(let b=-1;b<=1;b++)for(const o of cell.get((cx+a)+','+(cz+b))||[])if(o.road!==n.road&&Math.hypot(o.x-n.x,o.z-n.z)<6.5)link(n,o)}
}
function nearestNode(x,z,filter){let b=null,bd=1e9;for(const n of GN){if(filter&&!filter(n))continue;const d=(n.x-x)**2+(n.z-z)**2;if(d<bd){bd=d;b=n}}return b}
function graphPath(a,b){
 if(!a||!b)return null;if(a===b)return[a];
 const g=new Map([[a,0]]),f=new Map([[a,0]]),from=new Map(),open=[a],closed=new Set();let it=0;
 while(open.length&&it++<6000){let bi=0;for(let i=1;i<open.length;i++)if(f.get(open[i])<f.get(open[bi]))bi=i;const c=open.splice(bi,1)[0];
  if(c===b){const p=[c];let x=c;while(from.has(x)){x=from.get(x);p.unshift(x)}return p}
  closed.add(c);for(const n of c.nb){if(closed.has(n))continue;const ng=g.get(c)+Math.hypot(n.x-c.x,n.z-c.z);if(ng<(g.get(n)??1e9)){from.set(n,c);g.set(n,ng);f.set(n,ng+Math.hypot(n.x-b.x,n.z-b.z));if(!open.includes(n))open.push(n)}}}
 return null}
/* Itinéraire à pied : rejoindre la route, la suivre (sur le trottoir de droite), puis la destination */
function route(x0,z0,x1,z1,side=3.6){
 const p=graphPath(nearestNode(x0,z0),nearestNode(x1,z1));if(!p)return[[x1,z1]];
 const out=[];for(let i=0;i<p.length;i++){const a=p[Math.max(0,i-1)],b=p[Math.min(p.length-1,i+1)];let tx=b.x-a.x,tz=b.z-a.z;const L=Math.hypot(tx,tz)||1;out.push([p[i].x-tz/L*side,p[i].z+tx/L*side])}
 out.push([x1,z1]);return out}

/* ----- Grille d'occupation (pour ne pas planter d'arbres sur les routes, etc.) ----- */
const OC=4,ON=Math.ceil(2*W/OC);let occ=new Uint8Array(ON*ON);
const occIdx=(x,z)=>{const i=Math.floor((x+W)/OC),j=Math.floor((z+W)/OC);return i<0||j<0||i>=ON||j>=ON?-1:j*ON+i};
const occAt=(x,z)=>{const k=occIdx(x,z);return k<0?1:occ[k]};
function occDisc(x,z,r){for(let zz=z-r;zz<=z+r;zz+=OC/2)for(let xx=x-r;xx<=x+r;xx+=OC/2)if((xx-x)**2+(zz-z)**2<=r*r){const k=occIdx(xx,zz);if(k>=0)occ[k]=1}}
function computeOcc(){occ.fill(0);occDisc(0,0,PR+6);occDisc(STA.x,STA.z,30);
 for(const p of plots)occDisc(p.x,p.z,p.R+3);
 for(const r of roads)for(const q of resample(r.pts,2,r.loop))occDisc(q[0],q[1],r.w/2+2.5);
 for(let a=0;a<TAU;a+=1/RR)occDisc(Math.cos(a)*RR,Math.sin(a)*RR,7);
 for(let lx=-150;lx<=150;lx+=2)for(let lz=-66;lz<=48;lz+=2){const[x,z]=airWorld(lx,lz);const k=occIdx(x,z);if(k>=0)occ[k]=1}}

/* ----- Nature : forêts, rochers, ruisseau, éoliennes ----- */
function buildNature(){
 const r=rng(99),near={leaf:[],pine:[]},far={leaf:[],pine:[]},rocks=[];
 for(let z=-W+4;z<W-4;z+=6.5)for(let x=-W+4;x<W-4;x+=6.5){const X=x+(r()-.5)*5.5,Z=z+(r()-.5)*5.5,h=hAt(X,Z);
  if(h<WL+1.6||occAt(X,Z))continue;const sl=slopeAt(X,Z),d=Math.hypot(X,Z);
  if(sl>.85){if(r()<.05)rocks.push([X,h,Z,1+r()*2.5]);continue}
  if(h>CITY_H+150){if(r()<.01)rocks.push([X,h,Z,1+r()*2]);continue}
  const f=fbm(X*.008+100,Z*.008,4);let p=d<CR?.03:smooth(.42,.62,f)*.92+.02;if(h>CITY_H+90)p*=.5;
  const sm=distPoly(streamPts,streamBox,X,Z);if(sm.d<streamW[sm.k]+2)continue;
  if(r()<p){const s=.75+r()*.75,pine=h>CITY_H+45||r()<.28;const rr=r();if(!MOBILE||d<CR+80||rr<.62)(d<CR+80?near:far)[pine?'pine':'leaf'].push([X,h,Z,s,r()*TAU,rr])}
  else if(h>CITY_H+30&&r()<.012)rocks.push([X,h,Z,.8+r()*1.8])}
 const trunkG=new THREE.CylinderGeometry(.16,.27,1,6);trunkG.translate(0,.5,0);
 const leafOf=det=>{const g=new THREE.IcosahedronGeometry(1,det),p=g.attributes.position;for(let i=0;i<p.count;i++){const f=1+(vn(p.getX(i)*3+5,p.getY(i)*3+p.getZ(i)*2)-.5)*.45;p.setXYZ(i,p.getX(i)*f,p.getY(i)*f*1.05,p.getZ(i)*f)}g.computeVertexNormals();return g};
 const leafG=leafOf(1),leafFar=MOBILE?leafOf(0):leafG;
 const pineG=THREE.BufferGeometryUtils.mergeBufferGeometries([[1.5,2.6,0],[1.15,2.2,1.5],[.75,1.8,2.8]].map(([rr,hh,y])=>{const g=new THREE.ConeGeometry(rr,hh,8);g.translate(0,y+hh/2,0);return g.toNonIndexed()}));
 const m4=new THREE.Matrix4(),q=new THREE.Quaternion(),s3=new THREE.Vector3(),p3=new THREE.Vector3(),c=new THREE.Color(),e=new THREE.Euler();
 const set=(im,i,x,y,z,sx,sy,sz,ry)=>{q.setFromEuler(e.set(0,ry,0));m4.compose(p3.set(x,y,z),q,s3.set(sx,sy,sz));im.setMatrixAt(i,m4)};
 // Les arbres sont découpés en secteurs : chaque secteur a sa propre sphère englobante, donc
 // three.js ne dessine que les secteurs visibles (en r128, un InstancedMesh n'a pas de bornes par instance).
 const CH=380,inst=(geo,mat,arr,cs,f)=>{const by=new Map();for(const a of arr){const k=Math.floor((a[0]+W)/CH)+':'+Math.floor((a[2]+W)/CH);(by.get(k)||by.set(k,[]).get(k)).push(a)}
  for(const ch of by.values()){const g=new THREE.BufferGeometry();if(geo.index)g.setIndex(geo.index);for(const k in geo.attributes)g.setAttribute(k,geo.attributes[k]);
   let cx=0,cy=0,cz=0;for(const a of ch){cx+=a[0];cy+=a[1];cz+=a[2]}cx/=ch.length;cy/=ch.length;cz/=ch.length;let rad=0;for(const a of ch)rad=Math.max(rad,Math.hypot(a[0]-cx,a[1]-cy,a[2]-cz));
   g.boundingSphere=new THREE.Sphere(new THREE.Vector3(cx,cy,cz),rad+14);
   const im=new THREE.InstancedMesh(g,mat,ch.length);im.frustumCulled=true;ch.forEach((a,i)=>f(a,i,im));im.instanceMatrix.needsUpdate=true;if(im.instanceColor)im.instanceColor.needsUpdate=true;im.castShadow=cs;im.receiveShadow=true;world.add(im)}};
 const leafCols=[0x3f7d3a,0x4f8a3a,0x5a8f3c,0x2f6a30,0x6b8f3a,0x7a9a3a],pineCols=[0x2c5a36,0x2f5f3a,0x264f30];
 for(const[grp,cs]of[[near,true],[far,false]]){
  inst(trunkG,M(0x5b4030),[...grp.leaf,...grp.pine],cs,(a,i,im)=>set(im,i,a[0],a[1]-.2,a[2],a[3],a[3]*3,a[3],a[4]));
  inst(cs?leafG:leafFar,new THREE.MeshStandardMaterial({roughness:.9}),grp.leaf,cs,(a,i,im)=>{set(im,i,a[0],a[1]+a[3]*3.9,a[2],a[3]*2.1,a[3]*1.8,a[3]*2.1,a[4]);im.setColorAt(i,c.set(leafCols[Math.floor(a[5]*leafCols.length)]).offsetHSL(0,0,(vn(a[0]*.05,a[2]*.05)-.5)*.08).convertSRGBToLinear())});
  inst(pineG,new THREE.MeshStandardMaterial({roughness:.9}),grp.pine,cs,(a,i,im)=>{set(im,i,a[0],a[1]+a[3]*1.1,a[2],a[3]*1.1,a[3]*1.25,a[3]*1.1,a[4]);im.setColorAt(i,c.set(a[1]>CITY_H+110?0xdfe8ee:pineCols[Math.floor(a[5]*3)]).convertSRGBToLinear())})}
 inst(G('dod',()=>new THREE.DodecahedronGeometry(1,0)),M(0x857f77,{roughness:.95}),rocks,true,(a,i,im)=>set(im,i,a[0],a[1]+a[3]*.2,a[2],a[3],a[3]*.7,a[3]*1.2,i));
 // ruisseau : un ruban d'eau qui descend de la montagne jusqu'au lac
 const sp2=resample(streamPts,4,false),n=sp2.length,pos=new Float32Array(n*6),idx=[];
 for(let i=0;i<n;i++){const k=Math.min(streamPts.length-1,Math.round(i/(n-1)*(streamPts.length-1))),a=sp2[Math.max(0,i-1)],b=sp2[Math.min(n-1,i+1)];let tx=b[0]-a[0],tz=b[1]-a[1];const L=Math.hypot(tx,tz)||1,w=streamW[k]*1.05,y=streamProf[k]-.3;
  pos.set([sp2[i][0]-tz/L*w,y,sp2[i][1]+tx/L*w,sp2[i][0]+tz/L*w,y,sp2[i][1]-tx/L*w],i*6);if(i<n-1){const q2=i*2;idx.push(q2,q2+2,q2+1,q2+1,q2+2,q2+3)}}
 const sg=new THREE.BufferGeometry();sg.setAttribute('position',new THREE.BufferAttribute(pos,3));sg.setIndex(idx);
 const st=new THREE.Mesh(sg,waterMat);st.renderOrder=1;world.add(st);
 // parc éolien sur les collines
 const tb=[],r2=rng(7);
 for(let i=0;i<4000&&tb.length<9;i++){const a=r2()*TAU,d=CR+60+r2()*220,x=Math.cos(a)*d,z=Math.sin(a)*d,h=hAt(x,z);
  if(Math.abs(angDiff(a,A_MNT))<1.1||Math.abs(angDiff(a,A_AIR))<.5||h<CITY_H+10||h>CITY_H+60||slopeAt(x,z)>.25||occAt(x,z))continue;
  if(tb.some(p=>Math.hypot(p[0]-x,p[1]-z)<55))continue;tb.push([x,z,h])}
 for(const[x,z,h]of tb){const g=build('eolienne',3,PLAZA,rng(x|0),worldAnims);g.scale.setScalar(2.2);g.position.set(x,h-.5,z);g.rotation.y=A_LAKE+1.2;world.add(g);bake(g)}
}
