'use strict';
/* =====================================================================
   transport.js — voie ferrée, gare et train Corail (arrivée des
   nouveaux), aéroport et avion Onirique Air (arrivée des membres
   Onirique), voitures qui circulent sur le réseau routier.
   ===================================================================== */

let train=null,plane=null,cars=[];
const STATION_RY=Math.PI/2-A_ST;
function staWorld(lx,lz){const ry=STATION_RY;return[STA.x+Math.cos(ry)*lx+Math.sin(ry)*lz,STA.z-Math.sin(ry)*lx+Math.cos(ry)*lz]}

/* ----- Voie ferrée, gare, train ----- */
function buildRail(){
 const y=CITY_H+.02,grp=new THREE.Group();world.add(grp);
 const bal=new THREE.Mesh(G('ballast'+RR,()=>{const g=new THREE.RingGeometry(RR-2.1,RR+2.1,600,1);g.rotateX(-Math.PI/2);return g}),M(0x7a7266,{roughness:1,polygonOffset:true,polygonOffsetFactor:-3,polygonOffsetUnits:-3}));bal.position.y=y+.06;bal.receiveShadow=true;grp.add(bal);
 const n=Math.round(TAU*RR/.75),sl=new THREE.InstancedMesh(bx(2.6,.14,.26),M(0x5a4a3a),n),m4=new THREE.Matrix4(),q=new THREE.Quaternion(),up=new THREE.Vector3(0,1,0),one=new THREE.Vector3(1,1,1);
 for(let i=0;i<n;i++){const a=i/n*TAU;q.setFromAxisAngle(up,-a);m4.compose(new THREE.Vector3(Math.cos(a)*RR,y+.15,Math.sin(a)*RR),q,one);sl.setMatrixAt(i,m4)}
 sl.receiveShadow=true;sl.frustumCulled=false;grp.add(sl);
 for(const o of[-.72,.72]){const tr=new THREE.Mesh(new THREE.TorusGeometry(RR+o,.07,4,900),M(0xb8bcc2,{metalness:.9,roughness:.3}));tr.rotation.x=Math.PI/2;tr.position.y=y+.3;grp.add(tr)}
 // gare (repère local : x le long des voies, +z vers les voies)
 const st=new THREE.Group();st.position.set(STA.x,CITY_H,STA.z);st.rotation.y=STATION_RY;world.add(st);
 mk(bx(46,.35,4.2),M(0xb8b2a6),st,0,.18,12.5);mk(bx(46,.04,.3),M(0xe8d24a),st,0,.37,14.3,false);
 for(let i=-20;i<=20;i+=5)mk(cy(.12,.12,4.4,8),M(0x3a4a5a,{metalness:.6}),st,i,2.4,11.6);
 mk(bx(44,.25,3.8),M(0x3a4a5a,{metalness:.5,roughness:.4}),st,0,4.7,12.4);
 const fm=facade('plaster',PLAZA,8,2);mk(bx(26,7,8),boxF(fm,M(0xe8e2d6)),st,0,3.5,0);mk(gable(26,8,2.8,.5),M(0x6b4a3a),st,0,7,0);
 mk(bx(8,1.4,.1),signMat('GARE','#1d3557','#ffffff'),st,0,5.5,-4.06);
 mk(cy(.9,.9,.12,28),M(0xffffff),st,0,8.4,-3.9).rotation.x=Math.PI/2;mk(bx(.06,.65,.04),M(0x111111),st,0,8.6,-3.98,false);mk(bx(.45,.06,.04),M(0x111111),st,.17,8.4,-3.98,false);
 for(const s of[-1,1])mk(bx(3,3.4,.1),M(0x2a2a30),st,s*6,1.7,-4.03);
 const lab=label('Gare · arrivée des nouveaux',null,true);lab.position.set(0,13,0);st.add(lab);
 for(const lx of[-9,0,9]){const[x,z]=staWorld(lx,0);colliders.push({x,z,r:4.6})}
 bake(st);
 // le train Corail (gris, bandeau sombre, liseré orange)
 const tg=new THREE.Group();world.add(tg);const cs=[];
 const grey=M(0xd6d8da,{roughness:.45,metalness:.2}),band=M(0x2b3038,{roughness:.2,metalness:.5}),orange=M(0xe2661c,{roughness:.5}),under=M(0x2a2a2e),wheel=M(0x3a3a3a,{metalness:.7});
 const car=(len,loco)=>{const g=new THREE.Group();
  mk(bx(2.9,2.9,len),grey,g,0,2.25,0);mk(bx(2.95,.75,len-1),band,g,0,2.75,0);mk(bx(2.96,.22,len-.4),orange,g,0,2.05,0);
  mk(G('roof'+len,()=>{const r2=new THREE.CylinderGeometry(1.45,1.45,len,16);r2.rotateX(Math.PI/2);return r2}),grey,g,0,3.7,0).scale.y=.28;
  mk(bx(2.4,.6,len-2),under,g,0,.55,0);
  for(const z of[-len/2+2.2,len/2-2.2]){mk(bx(2.2,.5,2.6),under,g,0,.6,z);for(const x of[-1,1])for(const dz of[-.8,.8])mk(cy(.42,.42,.18,14),wheel,g,x*.95,.45,z+dz).rotation.z=Math.PI/2}
  for(const s of[-1,1])mk(bx(.05,2,1),orange,g,s*1.47,2.1,len/2-1.2);
  if(loco){mk(bx(2.95,1.2,.06),band,g,0,3.1,len/2+.02);mk(bx(2.9,.5,.08),orange,g,0,1.6,len/2+.03);for(const s of[-1,1])mk(sp(.13,8,6),NM(0xfff2c0,4),g,s*.9,1.3,len/2+.05,false);
   mk(bx(1.2,.08,.08),METAL(),g,0,4.5,1);mk(bx(.06,1,.06),METAL(),g,0,4.1,1).rotation.x=.6}
  bake(g);return g};
 let off=0;for(const[len,lo]of[[14,true],[13,false],[13,false],[13,false],[13,false],[13,false]]){const c=car(len,lo);tg.add(c);cs.push({g:c,off,len});off+=len+.9}
 const lab2=label('Train Corail',null);lab2.position.y=6.5;cs[0].g.add(lab2);
 const C=TAU*RR,stopS=A_ST*RR+off/2;
 const old=train;train={tg,cars:cs,s:old?old.s%C:stopS-300,v:old?old.v:0,C,stopS:((stopS%C)+C)%C,wait:old?old.wait:0,state:old?old.state:'run'};
}
function updTrain(dt){
 if(!train)return;const T=train,max=16;
 const dist=((T.stopS-T.s)%T.C+T.C)%T.C;
 if(T.state==='stop'){T.wait-=dt;if(T.wait<=0){T.state='run';T.s+=.6;hornAt(T.cars[0].g.position)}}
 else{const vb=Math.sqrt(2*1.4*Math.max(dist-.3,0));if(dist<150&&vb<T.v+1.1*dt)T.v=Math.max(Math.min(T.v,vb),.5);else T.v=Math.min(max,T.v+1.1*dt);
  if(dist<.5){T.v=0;T.s=T.stopS;T.state='stop';T.wait=10;onTrainStop()}}
 T.s=(T.s+T.v*dt)%T.C;
 for(const c of T.cars){const a=(T.s-c.off-c.len/2)/RR;c.g.position.set(Math.cos(a)*RR,CITY_H+.35,Math.sin(a)*RR);c.g.rotation.y=-a}
}
const nextTrainIn=()=>{const T=train;if(!T||T.state==='stop')return 0;const d=((T.stopS-T.s)%T.C+T.C)%T.C;return Math.round(d/Math.max(9,T.v||9))};

/* ----- Aéroport ----- */
function runwayMat(){const k='runway';let m=MC.get(k);if(m)return m;
 const c=canvas(2048,160),x=c.getContext('2d'),r=rng(77);x.fillStyle='#333438';x.fillRect(0,0,2048,160);
 for(let i=0;i<14000;i++){const v=r()<.5?0:255;x.fillStyle=`rgba(${v},${v},${v},${r()*.06})`;x.fillRect(r()*2048,r()*160,2,2)}
 x.fillStyle='#f2f2ee';x.fillRect(0,6,2048,3);x.fillRect(0,151,2048,3);for(let X=160;X<1890;X+=60)x.fillRect(X,77,34,6);
 for(const X0 of[20,1960])for(let i=0;i<8;i++)x.fillRect(X0,18+i*16,60,9);
 x.font='700 60px Inter, sans-serif';x.textBaseline='middle';x.save();x.translate(120,80);x.rotate(Math.PI/2);x.textAlign='center';x.fillText('09',0,0);x.restore();x.save();x.translate(1928,80);x.rotate(-Math.PI/2);x.textAlign='center';x.fillText('27',0,0);x.restore();
 m=new THREE.MeshStandardMaterial({map:ctex(c),roughness:.8,polygonOffset:true,polygonOffsetFactor:-4,polygonOffsetUnits:-4});MC.set(k,m);return m}
function flat(w,d,mat,p,x,z,y=.14){const g=new THREE.PlaneGeometry(w,d);g.rotateX(-Math.PI/2);const m=new THREE.Mesh(g,mat);m.position.set(x,y,z);m.receiveShadow=true;p.add(m);return m}
function buildAirport(){
 const g=new THREE.Group();g.position.set(AIR.cx,CITY_H,AIR.cz);g.rotation.y=Math.PI/2-A_AIR;world.add(g);AIR.g=g;
 const asph=M(0x45464b,{roughness:.85,polygonOffset:true,polygonOffsetFactor:-3,polygonOffsetUnits:-3}),apron=M(0x8d8d8a,{roughness:.9,polygonOffset:true,polygonOffsetFactor:-2,polygonOffsetUnits:-2});
 flat(256,20,runwayMat(),g,0,20,.16);flat(240,10,asph,g,0,0);for(const x of[-112,112,0])flat(10,20,asph,g,x,10);flat(120,28,apron,g,0,-22,.12);flat(60,18,apron,g,0,-46,.1);
 const fm=facade('glass',TH.metropole,10,2);mk(bx(72,8,14),boxF(fm,M(0xd9dde2)),g,0,4,-43);mk(bx(76,.6,18),M(0xeef0f2,{metalness:.3,roughness:.4}),g,0,8.3,-43);
 mk(bx(26,2.2,.2),signMat('AÉROPORT ONIRIQUE','#1a1630','#ffffff','#c4b5fd',1024,96,'700 64px Unbounded, Inter, sans-serif'),g,0,10.2,-51.1);
 for(const x of[-24,0,24]){mk(bx(3,3,10),M(0xd9dde2),g,x,4.4,-31);mk(bx(2.6,2.6,.2),GLASS(0x30404a),g,x,4.4,-26)}
 mk(cy(1.6,2.2,22,16),M(0xe6e6e2),g,62,11,-44);mk(cy(3.4,3,3.4,16),GLASS(0x3a5a6a),g,62,23.7,-44);mk(cy(3.8,3.8,.5,16),M(0x2a2a30),g,62,25.6,-44);
 const hg=mk(G('hangar',()=>{const h=new THREE.CylinderGeometry(11,11,28,24,1,false,-Math.PI/2,Math.PI);h.rotateX(Math.PI/2);return h}),M(0xa9b0b8,{metalness:.6,roughness:.4}),g,-80,0,-38);hg.material.side=THREE.DoubleSide;
 mk(bx(26,.4,.4),M(0x2a2a30),g,-80,11,-24);
 mk(cy(.1,.1,8,6),M(0xdddddd),g,126,4,36);const sock=K(mk(co(.6,3,10),M(0xff6a00),g,127.4,7.6,36,false));sock.rotation.z=Math.PI/2;
 const lights=[];for(let x=-126;x<=126;x+=12)for(const z of[9.5,30.5])lights.push([x,z]);
 const li=new THREE.InstancedMesh(sp(.2,6,4),NM(0xfff0c0,5),lights.length),m4=new THREE.Matrix4();lights.forEach((p,i)=>li.setMatrixAt(i,m4.makeTranslation(p[0],.3,p[1])));li.frustumCulled=false;g.add(li);
 const lab=label('Aéroport Onirique · arrivée des membres Onirique',null,true);lab.position.set(0,18,-43);g.add(lab);
 g.updateMatrixWorld(true);
 for(const[lx,lz,r]of[[-26,-43,9],[0,-43,9],[26,-43,9],[62,-44,3],[-80,-38,12]]){const[x,z]=airWorld(lx,lz);colliders.push({x,z,r})}
 bake(g);
 buildPlane();
}

/* ----- Avion : un circuit complet (porte → piste → vol → atterrissage → porte) ----- */
function planeModel(){
 const p=new THREE.Group(),white=M(0xf4f5f7,{roughness:.35,metalness:.15}),vio=M(0x8b5cf6,{roughness:.4}),dark=M(0x1a1c22,{roughness:.2,metalness:.5}),grey=M(0xa9b0b8,{metalness:.6,roughness:.35});
 mk(G('fus',()=>{const g=new THREE.LatheGeometry([[.05,-14.4],[.9,-12.6],[1.7,-9],[1.9,-5],[1.9,8],[1.62,11],[1.05,13],[.35,14.3],[.02,14.5]].map(a=>new THREE.Vector2(a[0],a[1])),24);g.rotateX(Math.PI/2);return g}),white,p);
 for(const s of[-1,1]){mk(bx(.02,.32,17),dark,p,s*1.9,.55,1,false);mk(G('plTxt',()=>new THREE.PlaneGeometry(4.4,.55)),signMat('ONIRIQUE AIR','#f4f5f7','#8b5cf6',null,512,64,'800 44px Unbounded, Inter, sans-serif'),p,s*1.93,1.05,-2,false).rotation.y=s*Math.PI/2}
 mk(bx(2.6,.5,1),dark,p,0,.75,12.4,false);mk(bx(3.9,.35,22),vio,p,0,-1.65,0,false);
 for(const s of[-1,1]){const w=mk(bx(13,.35,3.6),white,p,s*7.6,-.7,-.5);w.rotation.y=-s*.28;w.rotation.z=s*.06;
  const e=mk(cy(.75,.65,3.2,16),grey,p,s*5,-1.6,1.2);e.rotation.x=Math.PI/2;mk(cy(.6,.6,.1,16),dark,p,s*5,-1.6,2.85,false).rotation.x=Math.PI/2;
  const st=mk(bx(4.2,.22,2.1),white,p,s*2.3,.8,-12.3);st.rotation.y=-s*.3;
  const tip=K(mk(sp(.16,6,4),E(s<0?0xff2020:0x20ff40,3),p,s*13.9,-.4,-2.4,false));p.userData['nav'+s]=tip}
 const fin=mk(bx(.3,5.2,3.6),vio,p,0,3.6,-11.8);fin.rotation.x=-.4;
 for(const[x,z]of[[0,9],[-1.6,-1],[1.6,-1]]){mk(cy(.1,.1,1.2,6),grey,p,x,-2.2,z,false);mk(cy(.35,.35,.3,12),dark,p,x,-2.75,z).rotation.z=Math.PI/2}
 const strobe=K(mk(sp(.14,6,4),E(0xffffff,4),p,0,2,-6,false));p.userData.strobe=strobe;
 return p}
const PATH=[[0,0,-20,0],[-30,0,-20,5],[-62,0,-6,6],[-100,0,0,8],[-114,0,10,6],[-120,0,20,5],[-60,0,20,28],[40,0,20,52],[112,7,20,60],[250,40,28,66],[420,92,130,72],[380,120,420,76],[0,140,560,76],[-380,120,420,76],[-530,92,140,72],[-470,58,20,66],[-300,28,20,60],[-150,5,20,54],[-100,0,20,45],[20,0,20,18],[84,0,20,8],[108,0,10,6],[98,0,0,6],[40,0,-12,6],[18,0,-20,4]];
function buildPlane(){
 if(plane&&plane.m.parent)plane.m.parent.remove(plane.m);
 const curve=new THREE.CatmullRomCurve3(PATH.map(p=>new THREE.Vector3(p[0],p[1],p[2])),true,'centripetal');
 const N=PATH.length,div=N*40,L=curve.getLengths(div),tot=L[div],uK=PATH.map((_,i)=>L[Math.round(i/N*div)]/tot);
 const m=planeModel();scene.add(m);
 const old=plane;plane={m,curve,tot,uK,s:old?old.s:tot*uK[2],park:old?old.park:0,lap:old?old.lap:0,roll:0,yaw:0,v:0};
}
function planeSpeed(u){const P=plane,K2=P.uK,N=K2.length;for(let i=0;i<N;i++){const a=K2[i],b=i+1<N?K2[i+1]:1;if(u>=a&&u<b){const t=(u-a)/(b-a||1);return lerp(PATH[i][3],PATH[(i+1)%N][3],t)}}return 6}
const _pv=new THREE.Vector3(),_pt=new THREE.Vector3();
function updPlane(dt,t){
 const P=plane;if(!P||!AIR.g)return;
 if(P.park>0){P.park-=dt}else{P.v=Math.max(3,planeSpeed((P.s/P.tot)%1));const lap=Math.floor(P.s/P.tot);P.s+=P.v*dt;if(Math.floor(P.s/P.tot)>lap){P.s=Math.ceil(P.s/P.tot)*P.tot;P.park=22;onPlaneParked()}}
 const u=(P.s/P.tot)%1;P.curve.getPointAt(u,_pv);P.curve.getTangentAt(u,_pt);
 _pv.y+=3.05;AIR.g.localToWorld(_pv);_pt.applyQuaternion(AIR.g.quaternion);
 P.m.position.copy(_pv);const yaw=Math.atan2(_pt.x,_pt.z),dy=P.park>0?0:angDiff(yaw,P.yaw)/Math.max(dt,1e-3);P.yaw=yaw;
 const air=_pv.y>CITY_H+4.5;P.roll+=((air?clamp(-dy*1.1,-.55,.55):0)-P.roll)*Math.min(1,dt*2);
 P.m.lookAt(_pv.x+_pt.x,_pv.y+_pt.y,_pv.z+_pt.z);P.m.rotateZ(P.roll);
 P.m.userData.strobe.visible=Math.sin(t*9)>.7;
}
function planeStatus(){const P=plane;if(!P)return'';if(P.park>0)return`À la porte, départ dans ${Math.ceil(P.park)} s`;const u=(P.s/P.tot)%1,k=P.uK;
 return u<k[5]?'Roulage vers la piste':u<k[9]?'Décollage':u<k[16]?'En vol':u<k[19]?'Atterrissage':'Roulage vers la porte'}

/* ----- Voitures ----- */
const CAR_COLS=[0xf4f4f2,0x1d1d22,0x9aa0a8,0x2f4a7a,0xb3261e,0x3a6fb0,0x2f7d32,0xe2661c,0xf2c14e,0x6b7a8c];
function carModel(r){
 const g=new THREE.Group(),body=M(pick(r,CAR_COLS),{metalness:.6,roughness:.3}),glass=M(0x1b2530,{metalness:.8,roughness:.1}),tire=M(0x161616,{roughness:.8});
 mk(bx(1.9,.65,4.3),body,g,0,.72,0);mk(bx(1.75,.62,2.3),glass,g,0,1.32,-.25);mk(bx(1.78,.08,2.1),body,g,0,1.66,-.25);
 for(const x of[-.88,.88])for(const z of[-1.35,1.35])mk(cy(.36,.36,.26,12),tire,g,x,.38,z).rotation.z=Math.PI/2;
 for(const s of[-1,1]){mk(bx(.36,.14,.05),NM(0xfff2c0,3),g,s*.65,.8,2.16,false);mk(bx(.36,.12,.05),E(0xb01010,1.2),g,s*.65,.82,-2.16,false)}
 bake(g);return g}
function buildCars(){
 for(const c of cars)scene.remove(c.g);cars=[];
 const nodes=GN.filter(n=>!n.drive);if(!nodes.length)return;const r=rng(42);
 for(let i=0;i<24;i++){const g=carModel(r),n=pick(r,nodes);g.position.set(n.x,hAt(n.x,n.z)+.25,n.z);scene.add(g);cars.push({g,path:null,i:0,v:8+r()*4,yaw:0})}
}
function updCars(dt){
 const nodes=GN.filter(n=>!n.drive);
 for(const c of cars){const g=c.g;
  if(!c.path||c.i>=c.path.length-1){const cur=nearestNode(g.position.x,g.position.z,n=>!n.drive),dst=nodes[Math.floor(Math.random()*nodes.length)];c.path=graphPath(cur,dst);c.i=0;if(!c.path||c.path.length<2){c.path=null;continue}}
  const a=c.path[c.i],b=c.path[c.i+1];let tx=b.x-a.x,tz=b.z-a.z;const L=Math.hypot(tx,tz)||1;tx/=L;tz/=L;
  const gx=b.x-tz*2.1,gz=b.z+tx*2.1,dx=gx-g.position.x,dz=gz-g.position.z,d=Math.hypot(dx,dz);
  if(d<1.2){c.i++;continue}
  const st=Math.min(d,c.v*dt);g.position.x+=dx/d*st;g.position.z+=dz/d*st;g.position.y=hAt(g.position.x,g.position.z)+.25;
  const yaw=Math.atan2(dx,dz);c.yaw+=angDiff(yaw,c.yaw)*Math.min(1,dt*6);g.rotation.y=c.yaw}
}
