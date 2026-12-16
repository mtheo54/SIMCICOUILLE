'use strict';
/* =====================================================================
   game.js — construction du monde, personnages en jeu, déplacements et
   collisions, habitants, prison, ambiance (ciel, sons), musique,
   interface (panneaux, placement, créateur de perso, Onirique), boucle.
   ===================================================================== */

const avatars=new THREE.Group();scene.add(avatars);
let player=null,npcs=[],citizens=[],started=false,zoneId=undefined,walkPath=null;
const prison=new Map();
let arrivalsTrain=true,arrivalsPlane=true,baseKey=null,roadPts=[];
const session=()=>DATA&&DATA.voice.length>0;

/* ===== Monde ===== */
function buildWorld(){
 for(const c of world.children.slice()){world.remove(c);disposeTree(c)}
 worldAnims=[];colliders=[];
 computeLayout();
 const bk=RR+'|'+DATA.members.length;if(bk!==baseKey){computeBase();baseKey=bk}
 computeRoads();computePads();computeFinal();computeOcc();buildTerrainMesh();buildRoads();buildGraph();
 roadPts=roads.map(r=>({r,pts:resample(r.pts,3,r.loop)}));
 buildPlaza();buildRail();buildAirport();
 for(const p of plots)buildPlot(p);
 buildNature();buildCars();
}
const plotSpawn=p=>{const dx=p.ent.x-p.x,dz=p.ent.z-p.z,L=Math.hypot(dx,dz)||1;return{x:p.x+dx/L*Math.min(4,p.R*.25),z:p.z+dz/L*Math.min(4,p.R*.25)}};

/* ===== Collisions ===== */
function blockedAt(x,z,who,fx,fz){
 if(Math.abs(x)>W-12||Math.abs(z)>W-12)return true;
 if(hAt(x,z)<WL+.35)return true;
 for(const c of colliders){
  if(c.ring){const d0=Math.hypot(fx-c.x,fz-c.z),d1=Math.hypot(x-c.x,z-c.z);if((d0<c.r)!==(d1<c.r))return true;if(who==='prisoner'&&d1>c.r-1.2)return true;continue}
  if(c.arc){const lx=x-c.x,lz=z-c.z,d=Math.hypot(lx,lz),a=Math.atan2(lz,lx);if(d>c.r0&&d<c.r1&&a>c.a0&&a<c.a1)return true;continue}
  if((x-c.x)**2+(z-c.z)**2<(c.r+.3)**2)return true}
 for(const p of plots)if(Math.abs(p.x-x)<p.R+6&&Math.abs(p.z-z)<p.R+6)for(const c of p.cols)if((x-c.x)**2+(z-c.z)**2<(c.r+.3)**2)return true;
 return false}
function clearLine(x0,z0,x1,z1,who){let px=x0,pz=z0;for(let i=1;i<=8;i++){const x=lerp(x0,x1,i/8),z=lerp(z0,z1,i/8);if(blockedAt(x,z,who,px,pz))return false;px=x;pz=z}return true}
function randomIn(p,margin=2){const isP=p.id==='__prison';for(let i=0;i<30;i++){const a=Math.random()*TAU,d=Math.sqrt(Math.random())*(p.R-(isP?3.5:margin)),x=p.x+Math.cos(a)*d,z=p.z+Math.sin(a)*d;if(!blockedAt(x,z,isP?'prisoner':null,x,z))return[x,z]}return null}

/* ===== Personnages ===== */
function spawnAll(keepPos){
 for(const c of avatars.children.slice()){avatars.remove(c);if(c!==gris)disposeTree(c)}
 npcs=[];citizens=[];for(const s of seats)s.occ=null;player=null;
 const voice=new Set(DATA.voice);
 const ord=[...DATA.members].sort((a,b)=>(b.gov?1:0)-(a.gov?1:0)||roleOf(a).rank-roleOf(b).rank);
 for(const m of ord){const p=plotOf(m.id),a=makeAvatar(m);avatars.add(a);
  const n={a,m,p,mode:'idle',path:null,wait:Math.random()*3,speed:0};a.userData.npc=n;
  if(m.id===state.me){player=a;n.mode='player';const s=keepPos||plotSpawn(p);a.position.set(s.x,hAt(s.x,s.z),s.z);a.rotation.y=p.ent.a+Math.PI;if(prison.has(m.id))placeInPrison(n);continue}
  if(prison.has(m.id))placeInPrison(n);
  else if(voice.has(m.id)){const s=seats.find(s=>!s.occ&&(m.gov?s.row===0:s.row>0))||seats.find(s=>!s.occ);if(s){s.occ=m.id;a.position.set(s.x,s.y,s.z);a.rotation.y=s.ry;n.mode='sit'}}
  if(n.mode==='idle'){const q=randomIn(p)||[p.x,p.z];a.position.set(q[0],hAt(q[0],q[1]),q[1])}
  npcs.push(n)}
 let k=0;const streets=GN.filter(n=>!n.drive);
 for(const ch of DATA.channels){const c=clamp(Math.round(ch.msgs/30),1,8);for(let i=0;i<c;i++,k++){const a=makeCitizen(ch,i);avatars.add(a);const n={a,citizen:true,path:null,wait:Math.random()*4,speed:0};
  if(k%2===0&&plazaSpots.length){const sp=plazaSpots[(k*7)%plazaSpots.length];n.mode=sp[2]?'spect':'plaza';a.position.set(sp[0],CITY_H+.1,sp[1]);a.rotation.y=Math.atan2(-sp[0],-sp[1])}
  else{const nd=pick(Math.random,streets);n.mode='street';a.position.set(nd.x+3,hAt(nd.x+3,nd.z),nd.z)}
  citizens.push(n)}}
 if(gris)avatars.add(gris);
}
function stepTo(n,dt,speed){
 const a=n.a;if(!n.path||!n.path.length){n.speed=0;return false}
 const[tx,tz]=n.path[0],dx=tx-a.position.x,dz=tz-a.position.z,d=Math.hypot(dx,dz);
 if(d<.4){n.path.shift();if(!n.path.length){n.speed=0;n.path=null;const f=n.onArrive;n.onArrive=null;if(f)f();return false}return true}
 const st=Math.min(d,speed*dt);a.position.x+=dx/d*st;a.position.z+=dz/d*st;n.speed=speed;
 a.position.y=lerp(a.position.y,hAt(a.position.x,a.position.z),Math.min(1,dt*10));
 a.rotation.y+=angDiff(Math.atan2(dx,dz),a.rotation.y)*Math.min(1,dt*8);return true}
function wander(n,dt,t){
 const a=n.a;
 if(n.mode==='sit'){pose(a,dt,0,'sit',t);return}
 if(n.mode==='spect'){pose(a,dt,0,session()&&Math.sin(t*.5+a.userData.phase*3)>.8?'cheer':'stand',t);return}
 if(n.mode==='hold'){pose(a,dt,0,'stand',t);return}
 if(n.mode==='route'){const mv=stepTo(n,dt,n.fast?5.2:3.1);pose(a,dt,n.speed,'walk',t);if(!mv&&n.mode==='route'){n.mode=n.after||'idle';n.path=null}return}
 if(n.wait>0){n.wait-=dt;pose(a,dt,0,'stand',t);return}
 if(!n.path){
  if(n.mode==='street'){const d=pick(Math.random,GN);if(d)n.path=route(a.position.x,a.position.z,d.x,d.z)}
  else if(n.mode==='plaza'){const s=pick(Math.random,plazaSpots);n.path=[[s[0],s[1]]]}
  else{const p=n.mode==='prison'?plotOf('__prison'):n.p,q=randomIn(p);if(q&&clearLine(a.position.x,a.position.z,q[0],q[1],n.mode==='prison'?'prisoner':null))n.path=[q]}
  if(!n.path){n.wait=1+Math.random()*2;return}}
 const mv=stepTo(n,dt,n.citizen?1.35:1.5);pose(a,dt,n.speed,'walk',t);if(!mv&&!n.path)n.wait=1.5+Math.random()*4}

/* ===== Prison ===== */
function npcOf(id){return npcs.find(n=>n.m.id===id)||(player&&player.userData.member.id===id?player.userData.npc:null)}
function placeAt(n,x,z){if(n.a===player)moveTo(x,z);else n.a.position.set(x,hAt(x,z),z)}
function placeInPrison(n){const P=plotOf('__prison'),q=randomIn(P)||[P.x,P.z];placeAt(n,q[0],q[1]);n.mode=n.a===player?'player':'prison';n.path=null}
function prisonGate(){const P=plotOf('__prison'),dx=P.ent.x-P.x,dz=P.ent.z-P.z,L=Math.hypot(dx,dz)||1;return[P.x+dx/L*(P.R+3),P.z+dz/L*(P.R+3)]}
function sendToPrison(id,secs=60){
 const m=memberById(id);if(!m||prison.has(id))return;const n=npcOf(id);if(!n)return;const p=n.p;
 knock(p.ent.x,p.ent.z);toast(`Toc toc toc… ${m.name} se fait expulser de chez lui`);
 prison.set(id,Date.now()+secs*1000+3000);for(const s of seats)if(s.occ===id)s.occ=null;
 n.mode='hold';n.path=null;if(n.a===player)walkPath=null;
 setTimeout(()=>{placeAt(n,p.ent.x,p.ent.z);const[gx,gz]=prisonGate();n.path=route(n.a.position.x,n.a.position.z,gx,gz);n.mode='route';n.fast=true;
  n.onArrive=()=>{placeInPrison(n);renderCity();jailUI()}},1800);
 renderCity();renderMembers()}
function releaseCheck(){
 const now=Date.now();
 for(const[id,until]of prison)if(now>=until){prison.delete(id);const n=npcOf(id);
  if(n){const[gx,gz]=prisonGate();placeAt(n,gx,gz);const s=plotSpawn(n.p);n.path=route(gx,gz,s.x,s.z);n.mode='route';n.fast=false;n.after=n.a===player?'player':'idle'}
  toast(`${memberById(id).name} est libéré de prison`);renderCity();renderMembers()}
 jailUI()}
function jailUI(){const j=$('#jail');if(prison.has(state.me)){const s=Math.max(0,Math.ceil((prison.get(state.me)-Date.now())/1000));j.hidden=false;j.textContent=`Tu es en prison · libération dans ${Math.floor(s/60)}:${String(s%60).padStart(2,'0')}`}else j.hidden=true}

/* ===== Arrivées en train et en avion ===== */
function onTrainStop(){
 if(!arrivalsTrain||!started)return;arrivalsTrain=false;
 const last=DATA.roles[DATA.roles.length-1].rank,news=npcs.filter(n=>roleOf(n.m).rank===last&&n.mode==='idle');if(!news.length)return;
 news.forEach((n,i)=>{const[x,z]=staWorld(-2+i*1.4,-8);n.a.position.set(x,hAt(x,z),z);const s=plotSpawn(n.p);n.path=route(x,z,s.x,s.z);n.mode='route';n.fast=false;n.after='idle'});
 toast(`${news.map(n=>n.m.name).join(', ')} descend${news.length>1?'ent':''} du train Corail`)}
function onPlaneParked(){
 if(!arrivalsPlane||!started)return;arrivalsPlane=false;
 const vip=npcs.filter(n=>isPrem(n.m)&&n.mode==='idle');if(!vip.length)return;
 vip.forEach((n,i)=>{const[x,z]=airWorld(-4+i*1.6,-55);n.a.position.set(x,hAt(x,z),z);const s=plotSpawn(n.p);n.path=route(x,z,s.x,s.z);n.mode='route';n.fast=false;n.after='idle'});
 toast(`✦ ${vip.map(n=>n.m.name).join(', ')} atterri${vip.length>1?'ssent':'t'} en Onirique Air`)}

/* ===== Particules d'ambiance ===== */
const PN=700,pPos=new Float32Array(PN*3),pCol=new Float32Array(PN*3),pSeed=new Float32Array(PN);
for(let i=0;i<PN;i++){pPos.set([(Math.random()-.5)*80,Math.random()*26,(Math.random()-.5)*80],i*3);pSeed[i]=Math.random()*6.28}
const pGeo=new THREE.BufferGeometry();pGeo.setAttribute('position',new THREE.BufferAttribute(pPos,3));pGeo.setAttribute('color',new THREE.BufferAttribute(pCol,3));
const dotT=(()=>{const c=canvas(32),x=c.getContext('2d'),gr=x.createRadialGradient(16,16,0,16,16,16);gr.addColorStop(0,'#fff');gr.addColorStop(1,'rgba(255,255,255,0)');x.fillStyle=gr;x.fillRect(0,0,32,32);return new THREE.CanvasTexture(c)})();
const pMat=new THREE.PointsMaterial({size:.35,vertexColors:true,transparent:true,opacity:0,depthWrite:false});
const parts=new THREE.Points(pGeo,pMat);parts.frustumCulled=false;scene.add(parts);
let pMode='none',pOp=0;
function setParticles(T){pMode=T.part;const cs=(T.part==='leaf'?T.leaf:T.neon).map(c=>lin(c));
 for(let i=0;i<PN;i++){const c=T.part==='snow'?new THREE.Color(1,1,1):T.part==='dust'?lin(0xfff0d0):cs[i%cs.length];pCol.set([c.r,c.g,c.b],i*3)}
 pGeo.attributes.color.needsUpdate=true;pMat.map=T.part==='pixel'?null:dotT;pMat.size={pixel:.22,snow:.4,leaf:.3,dust:.18,spark:.3}[T.part]||.3;pMat.needsUpdate=true;
 pOp=T.part==='none'?0:T.part==='dust'?.5:.95}
function updParticles(dt,t,c){
 pMat.opacity+=(pOp-pMat.opacity)*Math.min(1,dt*2);if(pMat.opacity<.01)return;
 for(let i=0;i<PN;i++){const k=i*3,s=pSeed[i];let x=pPos[k],y=pPos[k+1],z=pPos[k+2];
  if(pMode==='pixel'){y+=dt*(1+s*.2);x+=Math.sin(t*3+s)*dt*.4}
  else if(pMode==='spark'){y+=dt*(.4+s*.08);x+=Math.sin(t*.8+s)*dt*.6;z+=Math.cos(t*.7+s)*dt*.6}
  else if(pMode==='snow'){y-=dt*(1.5+s*.15);x+=Math.sin(t+s)*dt*.8}
  else if(pMode==='leaf'){y-=dt*(.9+s*.1);x+=Math.sin(t*1.5+s)*dt*1.5;z+=Math.cos(t+s)*dt*.6}
  else{y+=Math.sin(t*.5+s)*dt*.2;x+=dt*.3}
  if(y<c.y-2)y+=26;if(y>c.y+24)y-=26;if(x-c.x>40)x-=80;if(x-c.x<-40)x+=80;if(z-c.z>40)z-=80;if(z-c.z<-40)z+=80;
  pPos[k]=x;pPos[k+1]=y;pPos[k+2]=z}
 pGeo.attributes.position.needsUpdate=true}

/* ===== Ciel et lumière par zone ===== */
const ENVK=['top','hor','sun','hs','hg'];
function envOf(T){const s=T.sky,el=s.elev*Math.PI/180,az=s.az*Math.PI/180;
 return{top:lin(s.top),hor:lin(s.hor),sun:lin(s.sun),hs:lin(s.hs),hg:lin(s.hg),fog:new THREE.Color(s.fog),dir:new THREE.Vector3(Math.cos(el)*Math.cos(az),Math.sin(el),Math.cos(el)*Math.sin(az)),int:s.int,night:s.night,cloud:s.cloud,fogN:s.fogN,fogF:s.fogF,exp:s.exp,hi:s.hi,aurora:s.aurora||0}}
const env=envOf(PLAZA);let tgtEnv=envOf(PLAZA),envTimer=0,envAcc=0;
function setEnv(T){tgtEnv=envOf(T);envTimer=3}
function updEnv(dt){const k=Math.min(1,dt*1.3);
 for(const n of ENVK)env[n].lerp(tgtEnv[n],k);env.fog.lerp(tgtEnv.fog,k);env.dir.lerp(tgtEnv.dir,k).normalize();
 for(const n of['int','night','cloud','fogN','fogF','exp','hi','aurora'])env[n]+=(tgtEnv[n]-env[n])*k;
 skyU.top.value.copy(env.top);skyU.hor.value.copy(env.hor);skyU.sunCol.value.copy(env.sun);skyU.sunDir.value.copy(env.dir);skyU.night.value=env.night;skyU.cloud.value=env.cloud;skyU.aurora.value=env.aurora;
 waterU.skyc.value.copy(env.hor).lerp(env.top,.3);waterU.sunDir.value.copy(env.dir);waterU.sunCol.value.copy(env.sun).multiplyScalar(Math.min(1,env.int/2));
 scene.fog.color.copy(env.fog);scene.fog.near=env.fogN;scene.fog.far=env.fogF;
 hemi.color.copy(env.hs);hemi.groundColor.copy(env.hg);hemi.intensity=env.hi;sun.color.copy(env.sun);sun.intensity=env.int;renderer.toneMappingExposure=env.exp;
 const ni=clamp(env.night*1.3+.04,0,1);for(const m of nightMats)m.emissiveIntensity=m.userData.base*ni;
 if(envTimer>0){envTimer-=dt;envAcc+=dt;if(envAcc>.45){envAcc=0;refreshEnv()}}}
function zoneAt(x,z){
 for(const p of plots)if(Math.hypot(x-p.x,z-p.z)<p.R)return p.id;
 const d=Math.hypot(x,z);if(d<PR+4)return'__plaza';
 const al=airLocal(x,z);if(Math.abs(al[0])<150&&al[1]>-62&&al[1]<45)return'__airport';
 if(Math.hypot(x-STA.x,z-STA.z)<30)return'__station';
 return d<RR+12?'__streets':null}
const themeOfZone=id=>{const p=id&&plotOf(id);return p?p.T:id===null?NATURE:PLAZA};
function applyZone(id,quiet){
 zoneId=id;const T=themeOfZone(id);setEnv(T);setParticles(T);audioTheme(T);document.documentElement.style.setProperty('--acc',T.acc);
 if(quiet)return;const p=id&&plotOf(id);
 if(p?.m)banner(`Quartier de ${p.m.name}`,`${roleOf(p.m).name} · ${T.label} · niveau ${p.m.level}${isPrem(p.m)?' · ✦ Onirique':''}`);
 else if(id==='__prison')banner('Prison des expulsés',`${DATA.bot.name} pleure dans la cour`);
 else if(id==='__plaza')banner(`Grande Place · Assemblée de ${DATA.server.name}`,session()?'Séance en cours':'Pas de séance');
 else if(id==='__airport')banner('Aéroport Onirique',planeStatus());
 else if(id==='__station')banner('Gare',train?.state==='stop'?'Le train Corail est à quai':`Prochain train dans ${nextTrainIn()} s`);
 else if(id==='__streets')banner('Les rues',DATA.server.name);
 else banner('La campagne','Collines, lac, rivière, montagnes et éoliennes')}

/* ===== Audio d'ambiance (synthétisé) ===== */
const AU={on:false,tex:'birds'};const el=$('#mus');
function audioInit(){
 if(AU.on)return;
 try{const Ctx=window.AudioContext||window.webkitAudioContext,c=new Ctx();AU.c=c;
  AU.amb=c.createGain();AU.amb.gain.value=+$('#vAmb').value;AU.amb.connect(c.destination);
  AU.mus=c.createGain();AU.mus.gain.value=+$('#vMus').value;AU.mus.connect(c.destination);
  const nb=c.createBuffer(1,c.sampleRate*2,c.sampleRate),d=nb.getChannelData(0);for(let i=0;i<d.length;i++)d[i]=Math.random()*2-1;AU.nb=nb;
  const noise=(type,f,q,gain)=>{const n=c.createBufferSource();n.buffer=nb;n.loop=true;const b=c.createBiquadFilter();b.type=type;b.frequency.value=f;b.Q.value=q;const g=c.createGain();g.gain.value=gain;n.connect(b).connect(g).connect(AU.amb);n.start();return{g,b}};
  const w=noise('bandpass',500,.6,.08);AU.wind=w.g;const lfo=c.createOscillator();lfo.frequency.value=.07;const lg=c.createGain();lg.gain.value=260;lfo.connect(lg).connect(w.b.frequency);lfo.start();
  AU.water=noise('lowpass',900,.5,0).g;AU.jet=noise('lowpass',420,.7,0).g;AU.traffic=noise('lowpass',180,.5,0).g;
  AU.lp=c.createBiquadFilter();AU.lp.type='lowpass';AU.lp.frequency.value=900;const pg=c.createGain();pg.gain.value=.03;AU.lp.connect(pg).connect(AU.amb);
  AU.osc=[0,1,2,3].map(i=>{const o=c.createOscillator();o.frequency.value=196;o.detune.value=(i-1.5)*5;const g=c.createGain();g.gain.value=.25;o.connect(g).connect(AU.lp);o.start();return o});
  AU.src=c.createMediaElementSource(el);AU.an=c.createAnalyser();AU.an.fftSize=256;AU.src.connect(AU.an);AU.an.connect(AU.mus);AU.fd=new Uint8Array(AU.an.frequencyBinCount);
  AU.cry=c.createGain();AU.cry.gain.value=0;AU.cry.connect(AU.amb);
  AU.on=true;setInterval(texture,200);setInterval(sob,2600);audioTheme(themeOfZone(zoneId))}
 catch(e){console.warn('Audio indisponible',e)}}
function audioTheme(T){if(!AU.on)return;const t=AU.c.currentTime,a=T.audio;
 AU.osc.forEach((o,i)=>{o.type=a.wave;o.frequency.setTargetAtTime(a.drone[i%a.drone.length]*(i===0?.5:1),t,.9)});
 AU.lp.frequency.setTargetAtTime(a.filt,t,.9);AU.wind.gain.setTargetAtTime(a.wind,t,1.2);AU.tex=a.tex}
function blip(f,dur,type,vol,to){const c=AU.c,t=c.currentTime,o=c.createOscillator(),g=c.createGain();o.type=type;o.frequency.setValueAtTime(f,t);if(to)o.frequency.exponentialRampToValueAtTime(to,t+dur*.6);
 g.gain.setValueAtTime(0,t);g.gain.linearRampToValueAtTime(vol,t+.01);g.gain.exponentialRampToValueAtTime(.0001,t+dur);o.connect(g).connect(AU.amb);o.start(t);o.stop(t+dur+.05)}
function crackle(){const c=AU.c,s=c.createBufferSource(),g=c.createGain(),h=c.createBiquadFilter();s.buffer=AU.nb;h.type='highpass';h.frequency.value=3000;g.gain.value=.03+Math.random()*.04;s.connect(h).connect(g).connect(AU.amb);s.start(c.currentTime,Math.random()*1.5,.004+Math.random()*.006)}
function texture(){if(!AU.on||AU.c.state!=='running')return;const r=Math.random();
 if(AU.tex==='birds'&&r<.1){const f=2200+Math.random()*1600,n=2+Math.floor(Math.random()*3);for(let i=0;i<n;i++)setTimeout(()=>blip(f,.09,'sine',.04,f*1.35),i*120)}
 else if(AU.tex==='glitch'&&r<.2){blip(pick(Math.random,[880,1046.5,1318.5,1568,1760,2093]),.13,'square',.014)}
 else if(AU.tex==='chimes'&&r<.12){blip(pick(Math.random,[1174.7,1396.9,1760,2093,2349.3]),1.8,'sine',.022)}
 else if(AU.tex==='snow'&&r<.08)blip(1568+Math.random()*1300,1.3,'sine',.02);
 else if(AU.tex==='vinyl'){for(let i=0;i<3;i++)if(Math.random()<.5)crackle()}
 else if(AU.tex==='city'&&r<.025)blip(320,1.6,'sawtooth',.006,280)}
function sob(){if(!AU.on||AU.cry.gain.value<.002)return;const c=AU.c,t=c.currentTime;
 for(let i=0;i<3;i++){const o=c.createOscillator(),f=c.createBiquadFilter(),g=c.createGain(),v=c.createOscillator(),vg=c.createGain(),st=t+i*.62;
  o.type='sawtooth';o.frequency.setValueAtTime(560-i*30,st);o.frequency.linearRampToValueAtTime(380-i*25,st+.5);
  v.frequency.value=7;vg.gain.value=18;v.connect(vg).connect(o.frequency);f.type='bandpass';f.frequency.value=1100;f.Q.value=2.5;
  g.gain.setValueAtTime(0,st);g.gain.linearRampToValueAtTime(.5,st+.06);g.gain.exponentialRampToValueAtTime(.001,st+.55);
  o.connect(f).connect(g).connect(AU.cry);o.start(st);o.stop(st+.6);v.start(st);v.stop(st+.6)}}
function knock(x,z){if(!AU.on)return;const c=AU.c,near=player?Math.hypot(player.position.x-x,player.position.z-z):50,vol=clamp(1-near/120,.25,1)*.5;
 for(let i=0;i<3;i++){const s=c.createBufferSource(),f=c.createBiquadFilter(),g=c.createGain(),st=c.currentTime+i*.22;s.buffer=AU.nb;f.type='lowpass';f.frequency.value=240;g.gain.setValueAtTime(vol,st);g.gain.exponentialRampToValueAtTime(.001,st+.12);s.connect(f).connect(g).connect(c.destination);s.start(st,Math.random(),.15)}}
function hornAt(p){if(!AU.on)return;const d=player?Math.hypot(player.position.x-p.x,player.position.z-p.z):200,v=clamp(1-d/260,0,1)*.08;if(v<.005)return;blip(370,1.1,'sawtooth',v,365);blip(466,1.1,'sawtooth',v,460)}
function audioUpd(){if(!AU.on||!player)return;const p=player.position,t=AU.c.currentTime;
 let wd=1e9;for(let i=0;i<16;i++){const a=i/16*TAU;for(const r of[6,14,26])if(hAt(p.x+Math.cos(a)*r,p.z+Math.sin(a)*r)<WL+.2){wd=Math.min(wd,r);break}}
 const sd=distPoly(streamPts,streamBox,p.x,p.z).d;wd=Math.min(wd,sd);
 AU.water.gain.setTargetAtTime(wd<30?(1-wd/30)*.14:0,t,.5);
 const P=plotOf('__prison'),pd=Math.hypot(p.x-P.x,p.z-P.z);AU.cry.gain.setTargetAtTime(clamp(1-pd/70,0,1)*.07,t,.4);
 const pl=plane?.m.position,jd=pl?pl.distanceTo(p):1e9;AU.jet.gain.setTargetAtTime(clamp(1-jd/420,0,1)*.12*(plane?.park>0?.15:1),t,.4);
 let cd=1e9;for(const c of cars)cd=Math.min(cd,c.g.position.distanceTo(p));AU.traffic.gain.setTargetAtTime(clamp(1-cd/40,0,1)*.05,t,.6)}

/* ===== Musique du serveur ===== */
let cur=-1;
function renderTracks(){
 const L=DATA.tracks;
 $('#trks').innerHTML=L.length?L.map((t,i)=>{const d=/^\d{4}-\d{2}-\d{2}$/.test(t.date)?new Date(+t.date.slice(0,4),+t.date.slice(5,7)-1,+t.date.slice(8,10)).toLocaleDateString('fr-FR',{day:'numeric',month:'short'}):'';
  return`<div class="trk${i===cur?' cur':''}"><div><b>${esc(t.title)}</b><small>${esc(t.artist)}${d?' · '+esc(d):''}${t.url?'':' · fichier à venir'}</small></div><button type="button" data-play="${i}" ${t.url?'':'disabled'} aria-label="Lire ${esc(t.title)}">▶</button></div>`}).join(''):'<p class="sub">Aucune sortie pour l’instant.</p>';
 $('#nowT').textContent=cur>=0?`${DATA.tracks[cur].title} — ${DATA.tracks[cur].artist}`:'Rien en lecture';
 $('#pp').textContent=cur>=0&&!el.paused?'❚❚':'▶'}
function play(i){const t=DATA.tracks[i];if(!t?.url)return;audioInit();if(AU.c?.state==='suspended')AU.c.resume();cur=i;el.src=t.url;el.play().catch(()=>{});renderTracks()}
function next(){const L=DATA.tracks;for(let s=1;s<=L.length;s++){const i=(cur+s+L.length)%L.length;if(L[i].url)return play(i)}}
el.addEventListener('ended',next);el.addEventListener('play',renderTracks);el.addEventListener('pause',renderTracks);
function addFiles(files){let first=-1;
 for(const f of files){if(!f.type.startsWith('audio/'))continue;const name=f.name.replace(/\.[^.]+$/,''),url=URL.createObjectURL(f);
  let i=DATA.tracks.findIndex(t=>!t.url&&name.toLowerCase().includes(t.title.toLowerCase()));
  if(i<0){DATA.tracks.push({title:name,artist:'Fichier ajouté',date:'',url});i=DATA.tracks.length-1}else DATA.tracks[i].url=url;if(first<0)first=i}
 renderTracks();if(first>=0&&(cur<0||el.paused))play(first)}

/* ===== Interface ===== */
function toast(s){const t=$('#toast');t.textContent=s;t.classList.add('on');clearTimeout(toast.h);toast.h=setTimeout(()=>t.classList.remove('on'),3800)}
function banner(a,b){$('#zoneT').textContent=a;$('#zoneS').textContent=b;const z=$('#zone');z.classList.add('on');clearTimeout(banner.h);banner.h=setTimeout(()=>z.classList.remove('on'),3200)}
function renderMe(){
 const m=meM();if(!m)return;const role=roleOf(m),b=buildsOf(m);
 $('#meAv').innerHTML=ppHTML(m,44);$('#meName').textContent=m.name;const rc=$('#meRole');rc.textContent=role.name;rc.style.background=role.color;
 $('#meGov').textContent=m.gov||'';$('#mePrem').hidden=!isPrem(m);
 $('#meLvl').textContent=m.level;$('#meXp').style.width=Math.round(m.xp*100)+'%';
 $('#mePts').textContent=`${totalPts(m)-spent(b)} points · ${countB(b)}/${capOf(m)} bâtiments`}
function renderBuild(){
 const m=meM();if(!m)return;const p=plotOf(m.id),th=themeOf(m),T=TH[th],b=buildsOf(m),left=totalPts(m)-spent(b),cap=capOf(m),prem=isPrem(m),nb=countB(b);
 const cats=[...new Set(CAT.map(c=>c.cat))];
 $('#s-build').innerHTML=`<h3>Quartier de ${esc(m.name)}</h3>
 <p class="sub">${esc(roleOf(m).name)} · rayon ${p.R} m · ${nb}/${cap} bâtiments · améliorations jusqu’au niveau ${maxLv(m)}</p>
 <div class="pts">${left} <span class="sub">points sur ${totalPts(m)}${prem?' (bonus Onirique inclus)':''}</span></div>
 <h4>Emplacement</h4><div class="row2"><button type="button" data-move-plot="1">Déménager mon quartier</button><button type="button" data-go="${esc(m.id)}">Y aller</button></div>
 <p class="sub">Choisis un nouvel endroit sur la carte : en ville ou dans la campagne, sur un terrain sec et pas trop pentu.</p>
 <h4>Ambiance</h4><div class="chips">${Object.values(TH).map(v=>`<button type="button" data-theme-set="${v.id}" aria-pressed="${v.id===th}" ${v.prem&&!prem?'disabled':''}>${v.label}${v.prem?' ✦':''}</button>`).join('')}</div>
 ${cats.map(cn=>{const lockCat=cn==='Onirique'&&!prem;return`<h4>${cn}${cn==='Onirique'?' <span class="badge">✦ exclusif</span>':''}${cn==='Décor'?' <span class="sub">ne compte pas dans la limite</span>':''}</h4><div class="cat">${CAT.filter(c=>c.cat===cn).map(c=>{
  const lock=c.lvl>m.level||lockCat,dis=lock||left<c.cost||(!c.deco&&nb>=cap)||(c.unique&&b.some(x=>x.t===c.id));
  return`<button type="button" data-place="${c.id}" aria-pressed="${placing?.t===c.id&&placing.kind==='new'}" ${dis?'disabled':''}><b>${esc(bName(c.id,T))}</b><small>${c.cost} pt${c.cost>1?'s':''} · ${lockCat?'réservé Onirique':c.lvl>m.level?`niveau ${c.lvl} requis`:c.max>1?`jusqu’au niveau ${c.max}`:'décor'}</small></button>`}).join('')}</div>`}).join('')}
 <h4>Tes constructions</h4>
 <ul class="list">${b.map((x,i)=>{const c=catOf(x.t),top=Math.min(c.max,maxLv(m)),can=x.k<top&&left>=c.cost;
  return`<li><div><b>${esc(bName(x.t,T))}</b><br><span class="sub">niveau ${x.k}</span></div>${c.max>1?`<button type="button" data-up="${i}" ${can?'':'disabled'}>${x.k<top?`Améliorer · ${c.cost}`:'Max'}</button>`:''}<button type="button" data-see="${i}">Voir</button></li>`}).join('')||'<li class="sub">Rien encore. Choisis une construction ci-dessus.</li>'}</ul>`}
function memRow(m,extra){const T=TH[themeOf(m)];return`<button type="button" class="mem" data-go="${esc(m.id)}">${ppHTML(m,34)}<div><b>${esc(m.name)}${isPrem(m)?' <span class="gold">✦</span>':''}${m.id===state.me?' (toi)':''}</b><small>${extra?esc(extra)+' · ':''}niveau ${m.level} · ${T.label}${prison.has(m.id)?' · en prison':''}${DATA.voice.includes(m.id)?' · en séance':''}</small></div><span class="sub">Visiter</span></button>`}
function renderMembers(){
 const box=$('#s-hier');if(!DATA)return;const keep=box.querySelector('textarea')?.value||'',gov=DATA.members.filter(m=>m.gov);
 box.innerHTML=`<h3>${esc(DATA.server.name)}</h3><p class="sub">${DATA.members.length} membres. Les rangs les plus hauts ont les plus grands quartiers, au plus près de la Grande Place.</p>`+
 (gov.length?`<div class="role"><i style="background:var(--acc)"></i>Gouvernement <span>${gov.length}</span></div>`+gov.map(m=>memRow(m,m.gov)).join(''):'')+
 DATA.roles.map(r=>{const ms=DATA.members.filter(m=>m.role===r.id);if(!ms.length)return'';return`<div class="role"><i style="background:${r.color}"></i>${esc(r.name)} <span>${ms.length}</span></div>`+ms.map(m=>memRow(m)).join('')}).join('')+
 `<details><summary>Charger les données du bot (city.json)</summary><p class="sub">Colle ici le fichier généré par le bot Discord, ou choisis-le. Champs reconnus pour chaque membre : avatar (PP en data:image), onirique, look, gov.</p>
 <input id="jsonFile" type="file" accept=".json,application/json"><textarea id="json" spellcheck="false" placeholder='{"server":{"name":"…"},"roles":[…],"members":[…],"channels":[…],"voice":[…],"tracks":[…]}'></textarea>
 <button type="button" id="loadJson" class="pri">Charger</button> <button type="button" id="resetJson">Revenir à l’exemple</button><p class="err" id="jsonErr"></p></details>`;
 box.querySelector('textarea').value=keep}
function renderCity(){
 const box=$('#s-city');if(!DATA)return;const max=Math.max(1,...DATA.channels.map(c=>c.msgs)),kv=$('#kickWho')?.value;
 box.innerHTML=`<h3>La ville</h3><p class="sub">${DATA.members.length} membres, ${citizens.length} habitants, ${cars.length} voitures. Chaque salon du Discord fait vivre des habitants selon son activité de la semaine.</p>
 <h4>Habitants par salon</h4>${DATA.channels.map(c=>`<div class="hb"><span>#${esc(c.name)}</span><i style="width:${Math.max(4,c.msgs/max*100)}%;background:hsl(${hash(c.name)%360} 55% 50%)"></i><b>${clamp(Math.round(c.msgs/30),1,8)}</b></div>`).join('')||'<p class="sub">Aucun salon.</p>'}
 <h4>Assemblée</h4><div class="box">${session()?`Séance en cours : ${DATA.voice.map(id=>esc(memberById(id)?.name||'')).join(', ')} siègent, car ils sont dans le vocal. La foule applaudit sur la Grande Place.`:'Pas de séance : personne dans le vocal.'}<div class="row2"><button type="button" data-go="__plaza">Aller à la Grande Place</button></div></div>
 <h4>Gare</h4><div class="box">Le train Corail fait le tour de la ville et dépose les nouveaux. <b id="tin"></b><div class="row2"><button type="button" data-arrive="1">Faire venir les nouveaux</button><button type="button" data-go="__station">Aller à la gare</button></div></div>
 <h4>Aéroport</h4><div class="box">L’avion Onirique Air amène les membres Onirique. <b id="pin"></b><div class="row2"><button type="button" data-fly="1">Faire atterrir les membres Onirique</button><button type="button" data-go="__airport">Aller à l’aéroport</button></div></div>
 <h4>Prison</h4><div class="box"><span id="prisonTxt"></span> ${esc(DATA.bot.name)} y pleure en boucle.
  <div class="row2"><select id="kickWho" aria-label="Membre à expulser">${DATA.members.map(m=>`<option value="${esc(m.id)}">${esc(m.name)}</option>`).join('')}</select><button type="button" data-kick="1">Simuler un kick</button></div><div class="row2"><button type="button" data-go="__prison">Aller à la prison</button></div></div>
 <h4>Options</h4><label class="sel">Qualité graphique <select id="qPreset">${[['auto','Auto (s’adapte à l’appareil)'],...Object.entries(QP).map(([k,v])=>[k,v.label])].map(([k,l])=>`<option value="${k}"${(state.q.preset||'auto')===k?' selected':''}>${l}</option>`).join('')}</select></label><p class="sub" id="qInfo"></p>`;
 if(kv)$('#kickWho').value=kv;updLive()}
function updLive(){
 const pt=$('#prisonTxt');if(pt)pt.innerHTML=prison.size?[...prison].map(([id,u])=>`${esc(memberById(id)?.name||'')} · encore ${Math.max(0,Math.ceil((u-Date.now())/1000))} s`).join('<br>'):'Personne en prison.';
 const tin=$('#tin');if(tin)tin.textContent=train?.state==='stop'?'À quai maintenant.':`Prochain arrêt dans ${nextTrainIn()} s.`;
 const pin=$('#pin');if(pin)pin.textContent=planeStatus()+'.';
 const qi=$('#qInfo');if(qi)qi.textContent=`≈ ${Math.round(Q.fps)} images/s · résolution ×${Q.dpr.toFixed(2)} · ombres ${renderer.shadowMap.enabled?'oui':'non'}${Q.auto?' · réglage auto':''}`}
function renderOnirique(){
 const m=meM();if(!m)return;const prem=isPrem(m),list=DATA.members.filter(isPrem);
 $('#s-oni').innerHTML=`<div class="oni-hero${prem?' on':''}"><span class="badge big">✦ Onirique</span><h3>${prem?'Tu es membre Onirique':'Deviens membre Onirique'}</h3><p class="sub">L’abonnement du compte Onirique, relié à ton compte Discord, débloque des exclusivités dans la ville.</p></div>
 <label class="tog"><input type="checkbox" id="premToggle" ${prem?'checked':''}> Simuler l’abonnement pour ${esc(m.name)} (démo, en attendant le bot)</label>
 <h4>Ce que ça débloque</h4><ul class="perks">
  <li><b>+25 % de points</b> pour construire et améliorer</li>
  <li><b>+4 bâtiments</b> dans ton quartier</li>
  <li><b>3 bâtiments exclusifs</b> : tour hologramme, dôme sonore, arche des rêves</li>
  <li><b>Ambiance Onirique</b> : ciel d’aurore boréale, sol nacré, carillons</li>
  <li><b>Cosmétiques</b> : veste holo, couronne, auréole, ailes néon, yeux néon</li>
  <li><b>Badge doré ✦</b> autour de ta PP et anneau doré sous ton perso</li>
  <li><b>Arrivée en Onirique Air</b> à l’aéroport</li></ul>
 <h4>Membres Onirique (${list.length})</h4>${list.map(x=>memRow(x)).join('')||'<p class="sub">Personne pour l’instant.</p>'}`}
function renderAll(){renderMe();renderBuild();renderMembers();renderCity();renderOnirique();renderTracks()}

/* ----- Modifier son quartier ----- */
function editMe(fn){const m=meM(),p=plotOf(m.id),o=state.ov[m.id]||(state.ov[m.id]={});if(!o.builds)o.builds=buildsOf(m).map(x=>({...x}));fn(o,m,p);buildPlot(p);save();renderMe();renderBuild()}
let sel=null;
function selectBuild(p,i){
 const card=$('#card');if(!p||i<0){sel=null;card.hidden=true;return}
 const m=p.m,b=buildsOf(m)[i];if(!b){sel=null;card.hidden=true;return}sel={p,i};
 const c=catOf(b.t),mine=m.id===state.me,left=mine?totalPts(m)-spent(buildsOf(m)):0,top=Math.min(c.max,maxLv(m)),can=mine&&b.k<top&&left>=c.cost;
 card.innerHTML=`<h3>${esc(bName(b.t,p.T))}${c.max>1?` · niveau ${b.k}`:''}</h3><p class="sub">Quartier de ${esc(m.name)} · ${p.T.label}</p>${mine?`<div class="row2">${c.max>1?`<button type="button" data-cup="1" ${can?'':'disabled'}>${b.k<top?`Améliorer · ${c.cost} pts`:'Niveau max'}</button>`:''}<button type="button" data-cmove="1">Déplacer</button><button type="button" data-crot="1">Pivoter</button><button type="button" data-cdel="1">Démolir</button></div>`:''}<div class="row2"><button type="button" data-cclose="1">Fermer</button></div>`;
 card.hidden=false}
function cardAction(d){
 if(d.cclose){selectBuild(null,-1);return}if(!sel)return;const{i}=sel;
 if(d.cmove){selectBuild(null,-1);startPlace('move',buildsOf(meM())[i].t,i);return}
 editMe((o,m)=>{const x=o.builds[i];if(!x)return;const c=catOf(x.t);
  if(d.cup&&x.k<Math.min(c.max,maxLv(m))&&totalPts(m)-spent(o.builds)>=c.cost)x.k++;
  if(d.crot)x.rot=((x.rot||0)+Math.PI/4)%TAU;
  if(d.cdel)o.builds.splice(i,1)});
 if(d.cdel)selectBuild(null,-1);else selectBuild(plotOf(state.me),i)}
function showWho(o){const card=$('#card');let h;sel=null;
 if(o.userData.member){const m=o.userData.member;h=`<div class="who">${ppHTML(m,52)}<div><h3>${esc(m.name)}${isPrem(m)?' <span class="gold">✦</span>':''}</h3><p class="sub">${esc(roleOf(m).name)}${m.gov?' · '+esc(m.gov):''} · niveau ${m.level} · ${TH[themeOf(m)].label}${prison.has(m.id)?' · en prison':''}</p></div></div><div class="row2"><button type="button" data-go="${esc(m.id)}">Visiter son quartier</button></div>`}
 else if(o.userData.channel){const c=o.userData.channel;h=`<h3>Habitant de #${esc(c.name)}</h3><p class="sub">${c.msgs} messages cette semaine dans ce salon.</p>`}
 else h=`<h3>${esc(DATA.bot.name)} (bot)</h3><p class="sub">Il ne fait que pleurer, en boucle. Approche-toi pour l’entendre.</p>`;
 card.innerHTML=h+`<div class="row2"><button type="button" data-cclose="1">Fermer</button></div>`;card.hidden=false}

/* ----- Placement (nouvelle construction, déplacement, déménagement) ----- */
let placing=null;
const ghostMat=new THREE.MeshBasicMaterial({color:0x3cff7a,transparent:true,opacity:.42,depthWrite:false});
function startPlace(kind,t,idx=-1){
 cancelPlace(true);const m=meM(),p=plotOf(m.id);if(prison.has(m.id)){toast('Impossible : tu es en prison');return}
 const g=new THREE.Group();
 if(kind==='plot'){const r=mk(new THREE.TorusGeometry(p.R,.5,8,96),ghostMat,g,0,.5,0,false);r.rotation.x=Math.PI/2;const d=mk(new THREE.CircleGeometry(p.R,64),ghostMat,g,0,.3,0,false);d.rotation.x=-Math.PI/2}
 else{const o=build(t,kind==='move'?buildsOf(m)[idx].k:1,p.T,rng(1),[]);o.traverse(x=>{if(x.isMesh){x.material=ghostMat;x.castShadow=false}});g.add(o);
  const f=mk(new THREE.RingGeometry(catOf(t).r-.15,catOf(t).r,40),ghostMat,g,0,.15,0,false);f.rotation.x=-Math.PI/2}
 g.visible=false;scene.add(g);placing={kind,t,idx,rot:kind==='move'?buildsOf(m)[idx].rot||0:0,g,ok:false,x:0,z:0};
 if(kind!=='plot')teleport(m.id,true);
 $('#tool').hidden=false;$('#toolT').textContent=kind==='plot'?'Choisis le nouvel emplacement de ton quartier':kind==='move'?`Déplace : ${bName(t,p.T)}`:`Pose : ${bName(t,p.T)}`;$('#toolRot').hidden=kind==='plot';
 if(kind==='plot'){controls.maxDistance=520;const d=camera.position.distanceTo(controls.target);if(d<160){const v=camera.position.clone().sub(controls.target).setLength(220);v.y=Math.max(v.y,150);camera.position.copy(controls.target).add(v)}}
 renderBuild()}
function cancelPlace(quiet){if(!placing)return;scene.remove(placing.g);placing.g.traverse(x=>{if(x.geometry&&!GC.has(x.geometry))0});placing=null;$('#tool').hidden=true;if(!quiet)renderBuild()}
function validPlotPos(p,x,z){
 const R=p.R,d=Math.hypot(x,z);
 if(d-R<RING+ROADW/2+5||Math.abs(d-RR)<R+8||Math.hypot(x-STA.x,z-STA.z)<R+28)return false;
 const al=airLocal(x,z);if(al[0]>-150-R&&al[0]<150+R&&al[1]>-66-R&&al[1]<48+R)return false;
 for(const q of plots)if(q!==p&&Math.hypot(q.x-x,q.z-z)<q.R+R+10)return false;
 for(const{r,pts}of roadPts){if(r.kind==='drive'&&r.plot===p.id)continue;for(const q of pts)if(Math.abs(q[0]-x)<R+8&&Math.abs(q[1]-z)<R+8&&Math.hypot(q[0]-x,q[1]-z)<R+r.w/2+1)return false}
 let mn=1e9,mx=-1e9;for(let i=0;i<=16;i++){const a=i/16*TAU,rr=i===16?0:R;const h=baseAt(x+Math.cos(a)*rr,z+Math.sin(a)*rr);mn=Math.min(mn,h);mx=Math.max(mx,h)}
 if(mn<WL+1.5||mx-mn>26)return false;
 if(distPoly(streamPts,streamBox,x,z).d<R+8)return false;
 return Math.abs(x)+R<W-40&&Math.abs(z)+R<W-40}
function updGhost(pt){
 if(!placing||!pt)return;const m=meM(),p=plotOf(m.id),P=placing;P.g.visible=true;
 if(P.kind==='plot'){P.x=Math.round(pt.x);P.z=Math.round(pt.z);P.ok=validPlotPos(p,P.x,P.z);P.g.position.set(P.x,Math.max(hAt(P.x,P.z),WL)+.2,P.z)}
 else{const lx=Math.round(pt.x-p.x),lz=Math.round(pt.z-p.z),b=buildsOf(m),c=catOf(P.t);P.x=lx;P.z=lz;
  P.ok=canPlace(p,b,P.t,lx,lz,P.kind==='move'?P.idx:-1)&&(P.kind==='move'||(totalPts(m)-spent(b)>=c.cost&&(c.deco||countB(b)<capOf(m))));
  P.g.position.set(p.x+lx,p.h,p.z+lz);P.g.rotation.y=P.rot}
 ghostMat.color.set(P.ok?0x3cff7a:0xff4a4a)}
function commitPlace(){
 const P=placing;if(!P)return;if(!P.ok){toast(P.kind==='plot'?'Emplacement impossible : trop près d’une route, d’un quartier, de l’eau, ou trop en pente':'Place impossible ici');return}
 const m=meM();
 if(P.kind==='plot'){const o=state.ov[m.id]||(state.ov[m.id]={});if(!o.builds)o.builds=buildsOf(m).map(x=>({...x}));o.pos={x:P.x,z:P.z};save();cancelPlace(true);
  toast('Déménagement en cours…');setTimeout(()=>{buildWorld();const p=plotOf(m.id),s=plotSpawn(p);spawnAll(new THREE.Vector3(s.x,0,s.z));teleport(m.id);renderAll();toast('Ton quartier a déménagé')},30);return}
 if(P.kind==='new'){const t=P.t;editMe(o=>{o.builds.push({t,k:1,x:P.x,z:P.z,rot:P.rot})});const c=catOf(t),b=buildsOf(m);
  if(c.unique||totalPts(m)-spent(b)<c.cost||(!c.deco&&countB(b)>=capOf(m)))cancelPlace();return}
 if(P.kind==='move'){const i=P.idx;editMe(o=>{const x=o.builds[i];if(x){x.x=P.x;x.z=P.z;x.rot=P.rot}});cancelPlace()}}

/* ----- Déplacements du joueur ----- */
function moveBy(v){player.position.add(v);camera.position.add(v);controls.target.add(v)}
function moveTo(x,z){if(!player)return;moveBy(new THREE.Vector3(x-player.position.x,hAt(x,z)-player.position.y,z-player.position.z));walkPath=null}
function camLook(ang,dist,h){controls.target.set(player.position.x,player.position.y+1.4,player.position.z);camera.position.set(controls.target.x-Math.sin(ang)*dist,controls.target.y+h,controls.target.z-Math.cos(ang)*dist);player.rotation.y=ang}
function teleport(id,quiet){
 if(!player)return;if(prison.has(state.me)&&!quiet){toast('Impossible : tu es en prison');return}
 if(id==='__plaza'){moveTo(0,5);camLook(Math.PI,19,12);return}
 if(id==='__station'){const[x,z]=staWorld(0,-12);moveTo(x,z);camLook(Math.atan2(STA.x-x,STA.z-z),22,11);return}
 if(id==='__airport'){const[x,z]=airWorld(-34,-16);moveTo(x,z);const[tx,tz]=airWorld(10,-4);camLook(Math.atan2(tx-x,tz-z),30,15);return}
 if(id==='__prison'){const[x,z]=prisonGate(),P=plotOf('__prison');moveTo(x,z);camLook(Math.atan2(P.x-x,P.z-z),24,14);return}
 const p=plotOf(id);if(!p)return;const s=plotSpawn(p);moveTo(s.x,s.z);camLook(Math.atan2(p.x-p.ent.x,p.z-p.ent.z),13,8)}
const keys={};
addEventListener('keydown',e=>{if(e.target.closest&&e.target.closest('input,textarea,select'))return;keys[e.key.toLowerCase()]=true;
 if(e.key==='Escape'){if(placing)cancelPlace();else selectBuild(null,-1);if(!creEl.hidden&&!CRE.first)closeCreator(false)}
 if((e.key==='r'||e.key==='R')&&placing&&placing.kind!=='plot'){placing.rot=(placing.rot+Math.PI/4)%TAU;if(placing.g)placing.g.rotation.y=placing.rot}});
addEventListener('keyup',e=>{keys[e.key.toLowerCase()]=false});
addEventListener('blur',()=>{for(const k in keys)keys[k]=false});
const fw=new THREE.Vector3(),rt=new THREE.Vector3(),dir=new THREE.Vector3();
function camFollow(){const d=new THREE.Vector3(player.position.x,player.position.y+1.4,player.position.z).sub(controls.target);camera.position.add(d);controls.target.add(d)}
function updPlayer(dt,t){
 const n=player.userData.npc;
 if(n.mode==='route'||n.mode==='hold'){wander(n,dt,t);camFollow();if(n.mode!=='route'&&n.mode!=='hold')n.mode='player';return}
 let f=0,s=0;if(keys.w||keys.z||keys.arrowup)f++;if(keys.s||keys.arrowdown)f--;if(keys.d||keys.arrowright)s++;if(keys.a||keys.q||keys.arrowleft)s--;
 const jm=Math.hypot(joy.x,joy.y);if(jm>.2){f=-joy.y;s=joy.x}
 dir.set(0,0,0);const run=keys.shift||jm>.93;
 if(f||s){walkPath=null;const az=controls.getAzimuthalAngle();fw.set(-Math.sin(az),0,-Math.cos(az));rt.set(Math.cos(az),0,-Math.sin(az));dir.addScaledVector(fw,f).addScaledVector(rt,s).normalize()}
 else if(walkPath&&walkPath.length){const[tx,tz]=walkPath[0];dir.set(tx-player.position.x,0,tz-player.position.z);const d=dir.length();if(d<.6){walkPath.shift();dir.set(0,0,0)}else dir.divideScalar(d)}
 let speed=0;
 if(dir.lengthSq()>0){speed=run||(walkPath&&walkPath.length>3)?8:4.2;const p=player.position,who=prison.has(state.me)?'prisoner':null;
  const tryMove=(vx,vz)=>{const nx=p.x+vx,nz=p.z+vz;if(blockedAt(nx,nz,who,p.x,p.z))return false;if(hAt(nx,nz)-hAt(p.x,p.z)>Math.hypot(vx,vz)*1.9+.02)return false;moveBy(new THREE.Vector3(vx,0,vz));return true};
  const vx=dir.x*speed*dt,vz=dir.z*speed*dt;if(!tryMove(vx,vz)&&!tryMove(vx,0)&&!tryMove(0,vz)){speed=0;if(walkPath)walkPath=null}
  player.rotation.y+=angDiff(Math.atan2(dir.x,dir.z),player.rotation.y)*Math.min(1,dt*12)}
 const gy=hAt(player.position.x,player.position.z),dy=gy-player.position.y;if(Math.abs(dy)>.001){const s2=dy*Math.min(1,dt*12);player.position.y+=s2;camera.position.y+=s2;controls.target.y+=s2}
 pose(player,dt,speed,'walk',t);
 const z=zoneAt(player.position.x,player.position.z);if(z!==zoneId)applyZone(z)}

/* ----- Souris et toucher ----- */
const ray=new THREE.Raycaster(),ptr=new THREE.Vector2();let down=null;
function setRay(e){const r=renderer.domElement.getBoundingClientRect();ptr.set((e.clientX-r.left)/r.width*2-1,-(e.clientY-r.top)/r.height*2+1);ray.setFromCamera(ptr,camera)}
function groundPick(){const o=ray.ray.origin,d=ray.ray.direction;let prev=0;for(let t=1;t<2400;t+=t<200?1.5:4){const x=o.x+d.x*t,y=o.y+d.y*t,z=o.z+d.z*t;if(y<Math.max(hAt(x,z),WL)){let a=prev,b=t;for(let i=0;i<10;i++){const m=(a+b)/2,X=o.x+d.x*m,Y=o.y+d.y*m,Z=o.z+d.z*m;if(Y<Math.max(hAt(X,Z),WL))b=m;else a=m}return new THREE.Vector3(o.x+d.x*b,o.y+d.y*b,o.z+d.z*b)}prev=t}return null}
renderer.domElement.addEventListener('pointerdown',e=>{down=[e.clientX,e.clientY]});
renderer.domElement.addEventListener('pointermove',e=>{if(!placing||!started)return;setRay(e);updGhost(groundPick())});
renderer.domElement.addEventListener('pointerup',e=>{
 if(!down||!player||!started)return;if(Math.hypot(e.clientX-down[0],e.clientY-down[1])>6)return;setRay(e);
 if(placing){const g=groundPick();if(e.pointerType!=='mouse'){const near=g&&placing.tap&&Math.hypot(g.x-placing.tap.x,g.z-placing.tap.z)<2.5;updGhost(g);placing.tap=g;if(near)commitPlace();else toast('Touche encore au même endroit, ou « Poser ici », pour valider');return}updGhost(g);commitPlace();return}
 const ah=ray.intersectObjects(avatars.children,true)[0];
 if(ah){let o=ah.object;while(o&&!o.userData.member&&!o.userData.channel&&!o.userData.bot)o=o.parent;if(o){showWho(o);return}}
 const bh=ray.intersectObjects(plots.filter(p=>p.m).map(p=>p.g),true)[0],pt=groundPick();
 const hitP=bh?bh.point:pt;
 if(hitP){for(const p of plots){if(!p.m||Math.hypot(hitP.x-p.x,hitP.z-p.z)>p.R+2)continue;let bi=-1,bd=1e9;p.cols.forEach(c=>{const d=Math.hypot(c.x-hitP.x,c.z-hitP.z);if(d<c.r+1.2&&d<bd){bd=d;bi=buildsOf(p.m).indexOf(c.b)}});if(bi>=0){selectBuild(p,bi);return}}}
 if(pt){selectBuild(null,-1);const p=player.position,d=Math.hypot(pt.x-p.x,pt.z-p.z);
  walkPath=d>45&&!prison.has(state.me)?route(p.x,p.z,pt.x,pt.z):[[pt.x,pt.z]];mark.position.set(pt.x,pt.y+.1,pt.z);mark.visible=true;mark.userData.t=1}});
const mark=new THREE.Mesh(new THREE.RingGeometry(.4,.6,32),new THREE.MeshBasicMaterial({color:0xffffff,transparent:true,depthWrite:false,toneMapped:false}));mark.rotation.x=-Math.PI/2;mark.visible=false;scene.add(mark);

const creEl=document.getElementById('creator');
/* ----- Joystick tactile (téléphone / tablette) ----- */
const joy={x:0,y:0,id:null},jz=$('#joy'),jk=jz.querySelector('i');let touchSeen=MOBILE;
const narrow=()=>matchMedia('(max-width:780px),(max-height:520px)').matches;
function joyMove(e){const r=jz.getBoundingClientRect(),R=r.width/2;let x=(e.clientX-r.left-R)/R,y=(e.clientY-r.top-R)/R;const l=Math.hypot(x,y);if(l>1){x/=l;y/=l}joy.x=x;joy.y=y;jk.style.transform=`translate(${x*R*.62}px,${y*R*.62}px)`}
function joyEnd(e){if(e.pointerId!==joy.id)return;joy.id=null;joy.x=joy.y=0;jk.style.transform=''}
jz.addEventListener('pointerdown',e=>{e.preventDefault();joy.id=e.pointerId;try{jz.setPointerCapture(e.pointerId)}catch(_){}walkPath=null;joyMove(e)});
jz.addEventListener('pointermove',e=>{if(e.pointerId===joy.id)joyMove(e)});
jz.addEventListener('pointerup',joyEnd);jz.addEventListener('pointercancel',joyEnd);
addEventListener('pointerdown',e=>{if(e.pointerType==='touch'&&!touchSeen){touchSeen=true;if(started)jz.hidden=false}},true);
function setHint(){$('#hint').textContent=touchSeen?'Joystick pour marcher · touche le sol pour y aller · glisse pour tourner · pince pour zoomer · touche un perso ou un bâtiment':'ZQSD / WASD ou clic pour marcher · Maj pour courir · glisser pour tourner · molette pour zoomer · clic sur un perso ou un bâtiment'}

/* ===== Créateur de personnage ===== */
const CRE={L:null,tab:'corps',first:false,m:null,model:null,rot:0,r:null,scene:null,cam:null,camT:new THREE.Vector3(0,1,0),camP:new THREE.Vector3(0,1.2,3.4),drag:null,after:null};
function crInit(){
 if(CRE.r)return;const cv=$('#cprev');CRE.r=new THREE.WebGLRenderer({canvas:cv,antialias:true,alpha:true});CRE.r.setPixelRatio(Math.min(devicePixelRatio,MOBILE?1.5:2));
 CRE.r.outputEncoding=THREE.sRGBEncoding;CRE.r.toneMapping=THREE.ACESFilmicToneMapping;CRE.r.shadowMap.enabled=true;
 CRE.scene=new THREE.Scene();CRE.cam=new THREE.PerspectiveCamera(32,1,.05,50);
 const es=new THREE.Scene();es.add(new THREE.Mesh(new THREE.SphereGeometry(20,32,16),skyMat));const pm=new THREE.PMREMGenerator(CRE.r);CRE.scene.environment=pm.fromScene(es,0,.1,100).texture;
 CRE.scene.add(new THREE.HemisphereLight(0xf2f0ff,0x3a3040,.9));const k=new THREE.DirectionalLight(0xfff2e6,2.2);k.position.set(2,4,3);k.castShadow=true;k.shadow.mapSize.set(1024,1024);CRE.scene.add(k);
 const rim=new THREE.DirectionalLight(0xb8a6ff,1.6);rim.position.set(-3,2.5,-3);CRE.scene.add(rim);
 const ped=new THREE.Mesh(new THREE.CylinderGeometry(.75,.82,.14,48),new THREE.MeshStandardMaterial({color:0x2a2436,roughness:.4,metalness:.3}));ped.position.y=-.07;ped.receiveShadow=true;CRE.scene.add(ped);
 const ring=new THREE.Mesh(new THREE.TorusGeometry(.78,.012,8,64),new THREE.MeshBasicMaterial({color:0xb8a6ff}));ring.rotation.x=Math.PI/2;ring.position.y=.005;CRE.scene.add(ring);
 cv.addEventListener('pointerdown',e=>{CRE.drag=e.clientX;cv.setPointerCapture(e.pointerId)});
 cv.addEventListener('pointermove',e=>{if(CRE.drag!==null){CRE.rot+=(e.clientX-CRE.drag)*.012;CRE.drag=e.clientX}});
 cv.addEventListener('pointerup',()=>{CRE.drag=null});
 cv.addEventListener('wheel',e=>{e.preventDefault();crCam(e.deltaY<0?'face':'body')},{passive:false})}
function crCam(k){CRE.camKind=k;if(k==='face'){CRE.camT.set(0,1.56,0);CRE.camP.set(.15,1.62,1.3)}else{CRE.camT.set(0,.95,0);CRE.camP.set(0,1.25,3.6)}
 document.querySelectorAll('[data-cam]').forEach(b=>b.setAttribute('aria-pressed',b.dataset.cam===k))}
function crModel(){if(CRE.model){CRE.scene.remove(CRE.model);disposeTree(CRE.model)}CRE.model=human(CRE.L);CRE.model.rotation.y=CRE.rot;CRE.scene.add(CRE.model)}
function openCreator(first,after){jz.hidden=true;joy.x=joy.y=0;
 const m=meM();if(!m)return;crInit();CRE.m=m;CRE.first=first;CRE.after=after||null;CRE.L=JSON.parse(JSON.stringify(lookOf(m)));CRE.rot=0;
 $('#crWho').innerHTML=`${ppHTML(m,28)} ${esc(m.name)} · ${esc(roleOf(m).name)}${isPrem(m)?' · <span class="gold">✦ Onirique</span>':''}`;
 $('#crTitle').textContent=first?'Crée ton personnage':'Modifie ton personnage';$('#crCancel').hidden=first;
 creEl.hidden=false;crResize();crTab('corps');CRE.cam.position.copy(CRE.camP);CRE.cam.userData.t=CRE.camT.clone();crModel()}
function closeCreator(ok){setTimeout(()=>{jz.hidden=!(touchSeen&&started)},0);
 if(ok){state.looks[CRE.m.id]=CRE.L;save();if(started&&player){const pos=player.position.clone(),ry=player.rotation.y;spawnAll(pos);player.rotation.y=ry}}
 creEl.hidden=true;if(CRE.model){CRE.scene.remove(CRE.model);disposeTree(CRE.model);CRE.model=null}const f=CRE.after;CRE.after=null;if(ok&&f)f()}
function crResize(){const cv=$('#cprev'),w=cv.clientWidth||400,h=cv.clientHeight||400;CRE.r.setSize(w,h,false);CRE.cam.aspect=w/h;CRE.cam.updateProjectionMatrix()}
function crTab(t){CRE.tab=t;document.querySelectorAll('#crTabs button').forEach(b=>b.setAttribute('aria-selected',b.dataset.ct===t));crCam(t==='visage'||t==='cheveux'?'face':'body');crRender()}
function crRender(){
 const L=CRE.L,prem=isPrem(CRE.m);
 const chips=(k,list,multi)=>`<div class="chips">${list.map(([id,name,pr])=>`<button type="button" data-k="${k}" data-v="${id}" aria-pressed="${multi?L[k].includes(id):L[k]===id}" ${pr&&!prem?'disabled':''}>${esc(name)}${pr?' ✦':''}</button>`).join('')}</div>`;
 const sw=(k,list,pl=[])=>`<div class="sw">${[...list.map(c=>[c,0]),...pl.map(c=>[c,1])].map(([c,p])=>`<button type="button" class="swb" data-k="${k}" data-c="${c}" aria-pressed="${L[k]===c}" ${p&&!prem?'disabled':''} style="background:${hex(c)}" aria-label="Couleur ${hex(c)}${p?' Onirique':''}">${p?'✦':''}</button>`).join('')}</div>`;
 const sl=(k,label,a,b,v)=>`<label class="sl"><span>${label}</span><input type="range" min="0" max="1" step="0.01" data-k="${k}" value="${v??L[k]}"><span class="ends"><small>${a}</small><small>${b}</small></span></label>`;
 const t=CRE.tab;let h='';
 if(t==='corps')h=`<h4>Silhouette</h4>${chips('sil',LOOK.sil)}${sl('height','Taille','Petite','Grande',(L.height-.85)/.27)}${sl('build','Corpulence','Mince','Ronde')}${sl('shoulders','Carrure','Étroite','Large')}${sl('hips','Hanches','Étroites','Larges')}<h4>Peau</h4>${sw('skin',LOOK.skin)}`;
 if(t==='visage')h=`${sl('face','Forme du visage','Ronde','Anguleuse')}${sl('nose','Nez','Petit','Grand')}<h4>Yeux</h4>${sw('eyes',LOOK.eyes,LOOK.eyesPrem)}<h4>Sourcils</h4>${chips('brows',LOOK.brows)}<h4>Barbe</h4>${chips('beard',LOOK.beard)}`;
 if(t==='cheveux')h=`<h4>Coupe</h4>${chips('hairStyle',LOOK.hair)}<h4>Couleur</h4>${sw('hairC',LOOK.hairC)}`;
 if(t==='tenue')h=`<h4>Haut</h4>${chips('top',LOOK.top)}${sw('topC',LOOK.cloth)}<h4>Couleur secondaire</h4><p class="sub">Intérieur de veste, bonnet, casquette.</p>${sw('top2C',LOOK.cloth)}<h4>Bas</h4>${L.top==='robe'?'<p class="sub">La robe remplace le bas.</p>':chips('bottom',LOOK.bottom)+sw('botC',LOOK.cloth)}<h4>Chaussures</h4>${chips('shoes',LOOK.shoes)}${sw('shoeC',LOOK.cloth)}`;
 if(t==='acc')h=`<p class="sub">Un seul couvre-chef à la fois. Les accessoires ✦ sont réservés aux membres Onirique.</p>${chips('acc',LOOK.acc,true)}`;
 $('#crBody').innerHTML=h}
$('#crTabs').addEventListener('click',e=>{const b=e.target.closest('[data-ct]');if(b)crTab(b.dataset.ct)});
$('#crBody').addEventListener('click',e=>{const b=e.target.closest('button');if(!b||b.disabled)return;const k=b.dataset.k,L=CRE.L;
 if(b.dataset.c!==undefined)L[k]=+b.dataset.c;
 else if(k==='acc'){const v=b.dataset.v,s=new Set(L.acc);if(s.has(v))s.delete(v);else{if(HEAD_ACC.has(v))HEAD_ACC.forEach(x=>s.delete(x));if(v==='lunettes')s.delete('soleil');if(v==='soleil')s.delete('lunettes');s.add(v)}L.acc=[...s]}
 else if(k)L[k]=b.dataset.v;
 crModel();crRender()});
$('#crBody').addEventListener('input',e=>{const k=e.target.dataset.k;if(!k)return;const v=+e.target.value;CRE.L[k]=k==='height'?.85+v*.27:v;crModel()});
$('#crRand').addEventListener('click',()=>{const m=CRE.m,base=defaultLook({...m,onirique:isPrem(m)},'r'+Math.random());CRE.L=base;crModel();crRender()});
$('#crOk').addEventListener('click',()=>closeCreator(true));
$('#crCancel').addEventListener('click',()=>closeCreator(false));
document.querySelectorAll('[data-cam]').forEach(b=>b.addEventListener('click',()=>crCam(b.dataset.cam)));
function crFrame(dt,t){if(creEl.hidden||!CRE.model)return;
 CRE.model.rotation.y+=(CRE.rot-CRE.model.rotation.y)*Math.min(1,dt*10);pose(CRE.model,dt,0,'stand',t);
 CRE.cam.position.lerp(CRE.camP,Math.min(1,dt*6));const tg=CRE.cam.userData.t||(CRE.cam.userData.t=CRE.camT.clone());tg.lerp(CRE.camT,Math.min(1,dt*6));CRE.cam.lookAt(tg);
 CRE.r.render(CRE.scene,CRE.cam)}

/* ----- PP ----- */
$('#ppFile').addEventListener('change',e=>{const f=e.target.files[0];if(!f)return;const rd=new FileReader();rd.onload=()=>{const im=new Image();im.onload=()=>{
 const S=160,c=canvas(S),x=c.getContext('2d'),s=Math.min(im.width,im.height);x.drawImage(im,(im.width-s)/2,(im.height-s)/2,s,s,0,0,S,S);
 state.pp[state.me]=c.toDataURL('image/jpeg',.86);save();refreshMe();toast('PP mise à jour')};im.src=rd.result};rd.readAsDataURL(f);e.target.value=''});
function refreshMe(){const m=meM(),p=plotOf(m.id);buildPlot(p);if(player){const pos=player.position.clone(),ry=player.rotation.y;spawnAll(pos);player.rotation.y=ry}renderAll()}

/* ----- Événements des panneaux ----- */
$('#side').addEventListener('click',e=>{
 const b=e.target.closest('button');if(!b)return;const d=b.dataset;
 if(d.tab){const sd=$('#side');if(b.getAttribute('aria-selected')==='true'&&!sd.classList.contains('closed')&&narrow()){sd.classList.add('closed');return}
  document.querySelectorAll('#tabs button').forEach(x=>x.setAttribute('aria-selected',x===b));document.querySelectorAll('#body section').forEach(s=>s.classList.toggle('on',s.id==='s-'+d.tab));sd.classList.remove('closed');if(d.tab==='city')renderCity();return}
 if(d.go){teleport(d.go);if(narrow())$('#side').classList.add('closed');return}
 if(d.play){play(+d.play);return}
 if(d.themeSet){editMe(o=>{o.theme=d.themeSet});rebuildMine();return}
 if(d.place){if(placing?.t===d.place&&placing.kind==='new')cancelPlace();else{startPlace('new',d.place);toast('Vise un endroit libre de ton quartier · R pour pivoter')}return}
 if(d.movePlot){startPlace('plot');toast('Vise un nouvel emplacement sur la carte');if(narrow())$('#side').classList.add('closed');return}
 if(d.up){editMe((o,m)=>{const x=o.builds[+d.up],c=catOf(x.t);if(x&&x.k<Math.min(c.max,maxLv(m))&&totalPts(m)-spent(o.builds)>=c.cost)x.k++});return}
 if(d.see){const m=meM(),p=plotOf(m.id),x=buildsOf(m)[+d.see];if(x){if(!prison.has(state.me)){moveTo(p.x+x.x+Math.sin(x.rot||0)*7,p.z+x.z+Math.cos(x.rot||0)*7);camLook(Math.atan2(-Math.sin(x.rot||0),-Math.cos(x.rot||0)),14,8)}selectBuild(p,+d.see)}return}
 if(d.kick){sendToPrison($('#kickWho').value,60);return}
 if(d.arrive){arrivalsTrain=true;toast('Les nouveaux prendront le prochain train');return}
 if(d.fly){arrivalsPlane=true;toast('Les membres Onirique arrivent au prochain atterrissage');return}
 if(b.id==='loadJson'){try{const d2=normalize(JSON.parse($('#json').value));state.data=d2;loadData(d2);$('#jsonErr').textContent=''}catch(err){$('#jsonErr').textContent='Fichier invalide : '+err.message}}
 if(b.id==='resetJson'){state.data=null;loadData(normalize(SAMPLE))}
 if(b.id==='pp'){if(cur<0)next();else if(el.paused){if(AU.c?.state==='suspended')AU.c.resume();el.play().catch(()=>{})}else el.pause()}
 if(b.id==='nx')next()});
$('#side').addEventListener('change',e=>{
 if(e.target.id==='jsonFile'&&e.target.files[0])e.target.files[0].text().then(t=>{$('#json').value=t});
 if(e.target.id==='files')addFiles(e.target.files);
 if(e.target.id==='qPreset'){state.q.preset=e.target.value;applyQuality();save();updLive()}
 if(e.target.id==='premToggle'){state.prem[state.me]=e.target.checked;save();rebuildMine();toast(e.target.checked?'✦ Abonnement Onirique activé (démo)':'Abonnement Onirique désactivé (démo)')}});
$('#card').addEventListener('click',e=>{const b=e.target.closest('button');if(!b)return;if(b.dataset.go){teleport(b.dataset.go);$('#card').hidden=true;return}cardAction(b.dataset)});
$('#toolRot').addEventListener('click',()=>{if(placing){placing.rot=(placing.rot+Math.PI/4)%TAU;placing.g.rotation.y=placing.rot}});
$('#toolCancel').addEventListener('click',()=>cancelPlace());
$('#toolOk').addEventListener('click',()=>commitPlace());
$('#editLook').addEventListener('click',()=>openCreator(false));
$('#ppBtn').addEventListener('click',()=>$('#ppFile').click());
$('#vMus').addEventListener('input',e=>{if(AU.on)AU.mus.gain.value=+e.target.value});
$('#vAmb').addEventListener('input',e=>{if(AU.on)AU.amb.gain.value=+e.target.value});
addEventListener('dragover',e=>e.preventDefault());
addEventListener('drop',e=>{e.preventDefault();if(e.dataTransfer?.files?.length)addFiles(e.dataTransfer.files)});
function applyQuality(){
 const pr=state.q.preset||'auto',P=QP[pr==='auto'?(MOBILE?'equilibre':'haute'):pr]||QP.haute;
 Q.auto=pr==='auto';Q.P=P;Q.noShadow=false;Q.max=Math.min(devicePixelRatio||1,P.dpr);Q.dpr=Q.auto&&MOBILE?Math.min(Q.max,1):Q.max;Q.good=0;Q.acc=Q.n=0;
 if(skyMat.defines.OCT!==P.oct){skyMat.defines.OCT=P.oct;skyMat.needsUpdate=true}
 setShadows(P.shadow);renderer.setPixelRatio(Q.dpr);resize()}
function setShadows(size){
 const on=size>0,was=renderer.shadowMap.enabled;renderer.shadowMap.enabled=on;sun.castShadow=on;
 if(on&&sun.shadow.mapSize.x!==size){sun.shadow.mapSize.set(size,size);if(sun.shadow.map){sun.shadow.map.dispose();sun.shadow.map=null}}
 renderer.shadowMap.needsUpdate=true;
 if(was!==on)scene.traverse(o=>{if(o.material)(Array.isArray(o.material)?o.material:[o.material]).forEach(m=>m.needsUpdate=true)})}
/* Mode auto : toutes les 2 s, baisse la résolution si ça rame, la remonte doucement si c'est fluide */
function qTick(ms){
 Q.acc+=ms;Q.n++;if(Q.acc<2000)return;Q.fps=Q.n*1000/Q.acc;Q.acc=Q.n=0;
 if(!Q.auto||document.hidden||!creEl.hidden)return;
 if(Q.fps<40){Q.good=0;
  if(Q.dpr>Q.min+.01){Q.max=Math.max(Q.min,Q.dpr-.05);Q.dpr=Math.max(Q.min,+(Q.dpr-(Q.fps<25?.25:.15)).toFixed(2));renderer.setPixelRatio(Q.dpr);resize()}
  else if(renderer.shadowMap.enabled){Q.noShadow=true;setShadows(0)}}
 else if(Q.fps>56&&++Q.good>=3&&Q.dpr<Q.max-.01){Q.good=0;Q.dpr=Math.min(Q.max,+(Q.dpr+.1).toFixed(2));renderer.setPixelRatio(Q.dpr);resize()}}
function rebuildMine(){const m=meM(),p=plotOf(m.id);p.T=TH[themeOf(m)];p.gen=null;buildPlot(p);if(player){const pos=player.position.clone(),ry=player.rotation.y;spawnAll(pos);player.rotation.y=ry}renderAll();if(zoneId===m.id)applyZone(m.id,true)}

/* ===== Boucle ===== */
function resize(){const w=innerWidth,h=innerHeight;renderer.setSize(w,h,false);camera.aspect=w/h;camera.fov=w<h?Math.min(68,50/Math.sqrt(Math.max(w/h,.5))):50;camera.updateProjectionMatrix();if(CRE.r&&!creEl.hidden)crResize()}
addEventListener('resize',resize);
let last=performance.now(),tick=0;
const reduce=matchMedia('(prefers-reduced-motion: reduce)').matches;
let tagT=0;
function loop(now){
 const ms=now-last,dt=Math.min(.05,ms/1000),t=now/1000;last=now;tick+=dt;qTick(ms);
 if(AU.on&&AU.an&&!el.paused){AU.an.getByteFrequencyData(AU.fd);let s=0;for(let i=1;i<10;i++)s+=AU.fd[i];beat+=((s/9/255)**2-beat)*.5}else beat+=(((Math.sin(t*4.2)+1)/2)**4*.4-beat)*.2;
 if(started&&player)updPlayer(dt,t);
 const cp=camera.position;
 const nr=Q.P.npc;
 for(const n of npcs){const d=n.a.position.distanceTo(cp);n.a.visible=d<260*nr;if(d<200*nr||n.mode==='route')wander(n,dt,t)}
 for(const n of citizens){const d=n.a.position.distanceTo(cp);n.a.visible=d<200*nr;if(d<160*nr)wander(n,dt,t)}
 if((tagT+=dt)>.25){tagT=0;const tr=70*nr;for(const a of avatars.children)for(const c of a.children)if(c.userData.tag)c.visible=a.visible!==false&&a.position.distanceTo(cp)<tr}
 updTrain(dt);updPlane(dt,t);updCars(dt);
 const at=reduce?0:t;for(const f of worldAnims)f(at);for(const p of plots)for(const f of p.A)f(at);
 skyU.t.value=t;waterU.t.value=t;
 if(mark.visible){mark.userData.t-=dt*1.5;mark.material.opacity=Math.max(0,mark.userData.t);mark.scale.setScalar(1+(1-mark.userData.t));if(mark.userData.t<=0)mark.visible=false}
 const focus=player&&started?player.position:controls.target;
 updEnv(dt);if(!reduce)updParticles(dt,t,focus);
 skyDome.position.copy(camera.position);
 sun.position.copy(focus).addScaledVector(env.dir,250);sun.target.position.copy(focus);
 if(tick>1){tick=0;releaseCheck();audioUpd();updLive()}
 controls.update();
 if(creEl.hidden){if(renderer.shadowMap.enabled&&++Q.frame%Q.P.shEvery===0)renderer.shadowMap.needsUpdate=true;renderer.render(scene,camera)} // créateur ouvert : la ville n'est pas redessinée
 crFrame(dt,t);
 requestAnimationFrame(loop)}

/* ===== Démarrage ===== */
function loadData(d){
 DATA=d;if(!memberById(state.me))state.me=null;prison.clear();
 for(const m of DATA.members)if(m.prison)prison.set(m.id,Date.now()+600000);
 buildWorld();spawnAll();applyQuality();
 const who=$('#who');who.innerHTML=DATA.members.map(m=>`<option value="${esc(m.id)}">${esc(m.name)} — ${esc(roleOf(m).name)}, niveau ${m.level}${isPrem(m)?' ✦':''}</option>`).join('');
 who.value=state.me||DATA.members[0].id;$('#stSrv').textContent=DATA.server.name;
 save();renderTracks();renderMembers();renderCity();refreshEnv();
 if(started){if(!state.me)state.me=DATA.members[0].id;spawnAll();renderAll();teleport(state.me,true)}}
function enter(){
 state.me=$('#who').value;save();
 audioInit();if(AU.c?.state==='suspended')AU.c.resume();
 const go=()=>{started=true;controls.autoRotate=false;controls.maxDistance=420;spawnAll();teleport(state.me,true);
  $('#start').hidden=true;$('#me').hidden=false;$('#side').hidden=false;$('#hint').hidden=false;
  if(!narrow())$('#side').classList.remove('closed');jz.hidden=!touchSeen;setHint();renderAll();zoneId=undefined;arrivalsTrain=true;arrivalsPlane=true;renderer.domElement.focus()};
 if(!state.looks[state.me]){$('#start').hidden=true;openCreator(true,go)}else go()}
$('#go').addEventListener('click',enter);
$('#swap').addEventListener('click',()=>{started=false;cancelPlace(true);controls.autoRotate=true;$('#start').hidden=false;$('#who').value=state.me;$('#card').hidden=true;$('#side').hidden=true;jz.hidden=true;joy.x=joy.y=0;$('#me').hidden=true;$('#hint').hidden=true;
 controls.target.set(0,CITY_H,0);camera.position.set(RR*.9,RR*.6,RR*.9)});
function start(saved){
 try{const ls=JSON.parse(localStorage.getItem(STORE)||'null');if(ls&&!saved?.ov)saved=ls}catch(e){}
 if(saved&&typeof saved==='object')state={me:saved.me||null,ov:saved.ov||{},looks:saved.looks||{},pp:saved.pp||{},prem:saved.prem||{},data:saved.data||null,q:Object.assign({preset:'auto'},saved.q||{})};
 let d;try{d=state.data?normalize(state.data):normalize(SAMPLE)}catch(e){d=normalize(SAMPLE)}
 resize();loadData(d);setEnv(PLAZA);setParticles(PLAZA);
 controls.target.set(0,CITY_H,0);camera.position.set(RR*.9,RR*.6,RR*.9);
 $('#load').remove();$('#start').hidden=false;
 requestAnimationFrame(loop);
 window.claude?.hot?.snapshot?.(()=>({me:state.me,ov:state.ov,looks:state.looks,pp:state.pp,prem:state.prem,data:state.data,q:state.q}))}
const boot=()=>{try{window.claude?.hot?.ready?window.claude.hot.ready(start):start(window.claude?.hot?.data??{})}catch(e){console.error(e);const l=$('#load');if(l)l.textContent='Erreur au chargement : '+e.message}};
Promise.race([document.fonts?.ready||Promise.resolve(),new Promise(r=>setTimeout(r,1500))]).then(()=>setTimeout(boot,30));
