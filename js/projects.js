/* projects.js — le Gouvernement : chaque ministre lance (ou arrête) les grands projets de son ministère.
   Les projets transforment le paysage : voie ferrée et gares, aéroport, routes de campagne, parc éolien,
   barrage, université, festival, hôpital, zone d'activités, parc naturel. */
import * as THREE from '../vendor/three.module.min.js';
import {scene} from './render.js';
import {generate,autoPalette} from './buildings.js';
import {buildingMaterial} from './textures.js';
import {Mesher,V} from './mesher.js';
import {setProps} from './assets.js';
import {SITES,RAIL,HW,RIVERS,LAKE,AIRPORT,gap,groundAt,solidMat,glowMat,railMat,ribbon,rebuildRelief,setNatureHoles,WATER_Y,PITCH} from './world.js';
import {buildRoadMeshes} from './roads.js';
import {TH,projectOn,setProject} from './data.js';
import {rng,pick,TAU,canvas,clamp} from './util.js';

export const MINISTRIES={
 transports:{n:'Transports',ico:'🚆',kw:/transport/i},
 energie:{n:'Énergie',ico:'⚡',kw:/[ée]nergie/i},
 culture:{n:'Culture',ico:'🎵',kw:/culture/i},
 environnement:{n:'Environnement',ico:'🌳',kw:/environnement|[ée]cologie/i},
 education:{n:'Éducation',ico:'🎓',kw:/[ée]ducation|enseignement/i},
 economie:{n:'Économie',ico:'🏭',kw:/[ée]conomie|finance|industrie/i},
 interieur:{n:'Intérieur',ico:'🛣️',kw:/int[ée]rieur|territoire/i},
 sante:{n:'Santé',ico:'🏥',kw:/sant[ée]/i}};
export const PROJECTS=[
 {id:'train',min:'transports',n:'Ligne de train',d:'Voie ferrée d’ouest en est, ponts sur les rivières, trois gares (Ouest, Capitale, Aéroport).'},
 {id:'aeroport',min:'transports',n:'Aéroport',d:'Piste, terminal, tour de contrôle et un avion de ligne qui décolle et atterrit.'},
 {id:'routes',min:'interieur',n:'Routes de campagne',d:'Deux routes nord-sud et deux est-ouest entre les terrains, reliées à l’autoroute.'},
 {id:'eolien',min:'energie',n:'Parc éolien',d:'Douze éoliennes sur les collines au nord-est.'},
 {id:'barrage',min:'energie',n:'Barrage hydroélectrique',d:'Un barrage en béton sur la rivière, en amont, avec sa centrale.'},
 {id:'universite',min:'education',n:'Université',d:'Un campus au sud-ouest : bibliothèque, amphithéâtres, pelouses.'},
 {id:'festival',min:'culture',n:'Site du festival',d:'Grande scène, grande roue et kiosques au sud.'},
 {id:'hopital',min:'sante',n:'Centre hospitalier',d:'Deux hôpitaux et un héliport à l’ouest.'},
 {id:'activites',min:'economie',n:'Zone d’activités',d:'Usines, entrepôts, centre commercial à l’est.'},
 {id:'parcnat',min:'environnement',n:'Parc naturel du lac',d:'Forêt protégée, sentiers et pontons autour du lac.'}];
const BOSS=/pr[ée]sident|fondat|premier ministre|chef/i;
export function ministriesOf(m){if(!m?.gov)return[];if(BOSS.test(m.gov))return Object.keys(MINISTRIES);return Object.keys(MINISTRIES).filter(k=>MINISTRIES[k].kw.test(m.gov))}
export const canRun=(m,p)=>ministriesOf(m).includes(p.min);
export function ministerOf(min,members){return members.find(m=>m.gov&&!BOSS.test(m.gov)&&MINISTRIES[min].kw.test(m.gov))}

const groups=new Map(),spin=[],holes=new Map();export const projColliders=[];
function clear(id){const g=groups.get(id);if(g){scene.remove(g);g.traverse(o=>o.geometry?.dispose());groups.delete(id)}setProps('proj:'+id,null);
 for(let i=spin.length-1;i>=0;i--)if(spin[i].id===id)spin.splice(i,1);for(let i=projColliders.length-1;i>=0;i--)if(projColliders[i].id===id)projColliders.splice(i,1);holes.delete(id)}
export function animateProjects(dt){for(const s of spin)s.o.rotation[s.axis]+=s.speed*dt}

/* place un bâtiment généré dans un Mesher */
function placer(id,M,N,g,props,th=TH.metropole){return(t,x,y,z,rot=0,col=true)=>{const gen=generate(t,Math.floor(Math.random()*1e5),autoPalette(th,(x*7+z*13)|0),th);if(!gen)return;
 const m=new THREE.Matrix4().compose(V(x,y,z),new THREE.Quaternion().setFromAxisAngle(V(0,1,0),rot),V(1,1,1));M.append(gen.m,m);N.append(gen.n,m);const c=Math.cos(rot),s=Math.sin(rot);
 for(const p of gen.props)props.push({m:p.m,x:x+p.x*c+p.z*s,z:z-p.x*s+p.z*c,y:y+(p.y||0),r:(p.r||0)+rot,s:p.s||1});
 for(const a of gen.anim.concat(gen.animN)){const piv=new THREE.Group();piv.position.set(x+a.x*c+a.z*s,y+a.y,z-a.x*s+a.z*c);piv.rotation.y=rot;const sp=new THREE.Group();piv.add(sp);const mm=new THREE.Mesh(a.geo.geometry(),buildingMaterial());mm.castShadow=true;sp.add(mm);g.add(piv);spin.push({id,o:sp,axis:a.axis,speed:a.speed})}
 if(col){const W=(rot%Math.PI?gen.D:gen.W)/2-.8,D=(rot%Math.PI?gen.W:gen.D)/2-.8;if(gen.h>3)projColliders.push({id,x0:x-W,x1:x+W,z0:z-D,z1:z+D})}}}
function finish(id,g,M,N,props,F){if(F&&F.count){const f=new THREE.Mesh(F.geometry(),solidMat);f.receiveShadow=true;g.add(f)}if(M.count){const m=new THREE.Mesh(M.geometry(),buildingMaterial());m.castShadow=m.receiveShadow=true;g.add(m)}if(N.count)g.add(new THREE.Mesh(N.geometry(),glowMat));scene.add(g);groups.set(id,g);setProps('proj:'+id,props)}
function siteBase(M,s,col=0xc9c2b6){M.box(s.x,s.y-1.5,s.z,s.hw*2,1.56,s.hd*2,{col:0x8a857a,top:col===0x8fae6a?0x6f9048:col})}

const B={
 train(){const id='train',g=new THREE.Group(),M=new Mesher(),N=new Mesher(),props=[];
  g.add(ribbon(RAIL.P,4.6,p=>p.y+.35,12,railMat));
  const P=RAIL.P;for(let i=0;i<P.length-1;i++){const a=P[i],b=P[i+1],nx=-a.tz,nz=a.tx;
   M.quad(V(b.x-b.tz*3.4,b.y-.3,b.z+b.tx*3.4),V(a.x+nx*3.4,a.y-.3,a.z+nz*3.4),V(a.x+nx*2.4,a.y+.34,a.z+nz*2.4),V(b.x-b.tz*2.4,b.y+.34,b.z+b.tx*2.4),0,0x8a8278,[0,0],[1,0],[1,1],[0,1]);
   M.quad(V(a.x-nx*3.4,a.y-.3,a.z-nz*3.4),V(b.x+b.tz*3.4,b.y-.3,b.z-b.tx*3.4),V(b.x+b.tz*2.4,b.y+.34,b.z-b.tx*2.4),V(a.x-nx*2.4,a.y+.34,a.z-nz*2.4),0,0x8a8278,[0,0],[1,0],[1,1],[0,1]);
   if(a.bridge){M.box((a.x+b.x)/2,a.y-1.4,(a.z+b.z)/2,5.6,1.4,9,{c:14,col:0xd0c8ba});if(i%3===0){const gy=Math.min(groundAt(a.x,a.z),a.y-2);M.box(a.x,gy-2,a.z,2.4,a.y-1.4-gy+2,2.4,{c:14,col:0xd0c8ba})}
    M.box(a.x+nx*2.6,a.y+.35,a.z+nz*2.6,.12,1,.12,{col:0x6a6e72});M.box(a.x-nx*2.6,a.y+.35,a.z-nz*2.6,.12,1,.12,{col:0x6a6e72})}
   if(i%5===0&&!a.bridge){M.box(a.x+nx*3.2,a.y,a.z+nz*3.2,.14,6,.14,{col:0x6a6e72});M.beam(a.x+nx*3.2,a.y+6,a.z+nz*3.2,a.x,a.y+6.2,a.z,.06,0x6a6e72)}}
  for(const st of RAIL.stations){const p=P[st.i],nx=-p.tz,nz=p.tx,ang=Math.atan2(p.tx,p.tz);
   M.at(p.x+nx*6.5,p.y,p.z+nz*6.5,ang,m=>{m.box(0,0,0,6,1,90,{col:0xb8b2a6,top:0xd8d2c6});for(let k=-3;k<=3;k++){m.box(1.5,1,k*12,.3,4.4,.3,{col:0x3a3f4a})}m.box(.5,5.4,0,8,.3,86,{col:0x5a6470});
    m.box(9,0,0,12,7,24,{c:3,col:0xe8dcc8,t:11,top:0x8a4a32});m.box(9,7,0,12.6,.5,24.6,{col:0x5a6470})});
   N.at(p.x+nx*9,p.y+5,p.z+nz*9,ang,m=>m.box(-1.2,0,0,.1,.8,8,{col:0x3fd0c9}));
   projColliders.push({id,x0:p.x+nx*15.5-7,x1:p.x+nx*15.5+7,z0:p.z+nz*15.5-7,z1:p.z+nz*15.5+7})}
  finish(id,g,M,N,props);holes.set(id,[])},
 aeroport(){const id='aeroport',s=SITES.aeroport,g=new THREE.Group(),M=new Mesher(),N=new Mesher(),F=new Mesher(),props=[],put=placer(id,M,N,g,props);
  siteBase(F,s,0x8fae6a);F.box(s.x,s.y+.06,s.z+60,520,.05,46,{col:0x3a3d42,top:0x3a3d42});for(let x=-240;x<=240;x+=20)F.box(s.x+x,s.y+.12,s.z+60,10,.02,.6,{col:0xffffff,top:0xffffff});
  F.box(s.x,s.y+.06,s.z+5,380,.05,22,{col:0x4a4d52,top:0x4a4d52});
  M.box(s.x-40,s.y+.06,s.z-90,120,9,40,{c:5,col:0xdfe6ee,t:11,top:0xb0b0b0});M.box(s.x-40,s.y+9,s.z-90,124,.8,44,{col:0x2f6fb0});N.box(s.x-40,s.y+6,s.z-69.9,30,1.6,.1,{col:0xffffff});
  M.cyl(s.x+120,s.y,s.z-80,2.6,28,{seg:12,c:14,col:0xe8e4dc});M.cyl(s.x+120,s.y+28,s.z-80,5,4,{seg:12,c:5,col:0x8fb4cc});M.cyl(s.x+120,s.y+32,s.z-80,5.4,.5,{seg:12,col:0x3a3f4a});N.box(s.x+120,s.y+33,s.z-80,.6,.6,.6,{col:0xff3030});
  for(const k of [0,1])put('entrepot',s.x+60+k*30,s.y,s.z-100,0);for(let k=0;k<6;k++)put('parking',s.x-130+k*9,s.y,s.z-104,0,false);
  colliderBox(id,s.x-40,s.z-90,62,22);finish(id,g,M,N,props,F);holes.set(id,[rect(s)])},
 routes(){const id='routes',list=[],L=4*PITCH-176+40;for(const x of [gap(2),gap(6)])list.push({t:'avenue',w:14,a:[x,-L],b:[x,L],c:null});for(const z of [gap(2),gap(6)])list.push({t:'avenue',w:14,a:[-L,z],b:[gap(7)-30,z],c:null});
  const g=new THREE.Group();for(const r of list)for(const m of buildRoadMeshes([r],(x,z)=>groundAt(x,z)+.1,{caps:true}))g.add(m);scene.add(g);groups.set(id,g);
  holes.set(id,list.map(r=>({x0:Math.min(r.a[0],r.b[0])-9,x1:Math.max(r.a[0],r.b[0])+9,z0:Math.min(r.a[1],r.b[1])-9,z1:Math.max(r.a[1],r.b[1])+9})))},
 eolien(){const id='eolien',g=new THREE.Group(),M=new Mesher(),N=new Mesher(),props=[],put=placer(id,M,N,g,props),r=rng(77);let n=0;
  for(let k=0;k<200&&n<12;k++){const x=1500+r()*1500,z=-2200+r()*900,h=groundAt(x,z);if(h<20||h>200)continue;put('eolienne',x,h-.2,z,Math.PI/2+.3);n++}
  finish(id,g,M,N,props)},
 barrage(){const id='barrage',R=RIVERS[1],p=R.P.find(q=>q.z>-2450)||R.P[20],g=new THREE.Group(),M=new Mesher(),N=new Mesher(),props=[];
  const ang=Math.atan2(p.tx,p.tz),H=26,W=110,top=p.lv+H;
  M.at(p.x,0,p.z,ang,m=>{m.box(0,p.lv-6,0,W,H+6,12,{c:14,col:0xd2ccc0,top:0xbab4a8});m.box(0,top,0,W+4,1.2,14,{col:0xc0bab0});for(let k=-4;k<=4;k++)m.box(k*11,top+1.2,6.6,.3,1,.3,{col:0x6a6e72});
   m.box(0,p.lv,10,24,8,10,{c:5,col:0xe0e4e8,t:11,top:0x9aa0a6});m.box(0,p.lv-.6,-4-70,W*.9,.1,140,{col:0x2b5f72});
   for(let k=-1;k<=1;k++)m.box(k*7,p.lv+1,6.4,3,H-2,.4,{col:0xeaf4f8})});
  N.at(p.x,0,p.z,ang,m=>{for(let k=-4;k<=4;k++)m.box(k*11,top+2.4,6.6,.4,.3,.4,{col:0xfff0c8})});
  const w=new THREE.Mesh(new THREE.PlaneGeometry(W*1.3,240),new THREE.MeshStandardMaterial({color:0x2b5f72,roughness:.1,transparent:true,opacity:.88}));w.rotation.x=-Math.PI/2;
  const wg=new THREE.Group();wg.position.set(p.x,0,p.z);wg.rotation.y=ang;w.position.set(0,top-2,-126);wg.add(w);g.add(wg);
  finish(id,g,M,N,props)},
 universite(){site('universite',(put,s)=>{put('musee',s.x,s.y,s.z-50,0);put('bibliotheque',s.x-50,s.y,s.z-50,0);put('bibliotheque',s.x+50,s.y,s.z-50,0);
  for(let k=0;k<4;k++)put('ecole',s.x-75+k*50,s.y,s.z+45,Math.PI);put('residence',s.x-90,s.y,s.z,Math.PI/2);put('residence',s.x+90,s.y,s.z,-Math.PI/2);put('foot',s.x,s.y,s.z+2,0,false)},0x8fae6a)},
 festival(){site('festival',(put,s)=>{put('salleconcert',s.x,s.y,s.z-40,0);put('granderoue',s.x+60,s.y,s.z+10,0);put('kiosque',s.x-50,s.y,s.z+20,0);put('kiosque',s.x-30,s.y,s.z+40,0);
  put('arcade',s.x+20,s.y,s.z+50,Math.PI);put('cafe',s.x-70,s.y,s.z-30,0);put('cafe',s.x+70,s.y,s.z-40,0)},0x9ab86a)},
 hopital(){site('hopital',(put,s)=>{put('hopital',s.x-30,s.y,s.z-10,0);put('hopital',s.x+30,s.y,s.z-10,0);put('parking',s.x-10,s.y,s.z+40,0,false);put('parking',s.x+10,s.y,s.z+40,0,false);put('pompiers',s.x+60,s.y,s.z+38,Math.PI)})},
 activites(){site('activites',(put,s)=>{put('centrecommercial',s.x-60,s.y,s.z-30,0);put('usine',s.x+40,s.y,s.z-50,0);put('usine',s.x+80,s.y,s.z-50,0);put('entrepot',s.x+40,s.y,s.z+30,Math.PI);put('entrepot',s.x+80,s.y,s.z+30,Math.PI);put('supermarche',s.x-70,s.y,s.z+50,Math.PI);put('bureaux',s.x,s.y,s.z+50,Math.PI);put('tourbureaux',s.x,s.y,s.z-50,0)})},
 parcnat(){const id='parcnat',r=rng(9),props=[];for(let i=0;i<900;i++){const a=r()*TAU,d=1.15+r()*.9,x=LAKE.x+Math.cos(a)*LAKE.rx*d,z=LAKE.z+Math.sin(a)*LAKE.rz*d,h=groundAt(x,z);if(h<WATER_Y+.5)continue;props.push({m:pick(r,['PineTree_1','PineTree_3','CommonTree_2','BirchTree_1','Willow_2','CommonTree_4','Bush_1']),x,z,y:h-.1,s:.8+r()*.5,r:r()*TAU})}
  const g=new THREE.Group(),M=new Mesher();const path=[];for(let k=0;k<=72;k++){const a=k/72*TAU,x=LAKE.x+Math.cos(a)*LAKE.rx*1.08,z=LAKE.z+Math.sin(a)*LAKE.rz*1.08;path.push([x,z])}
  const list=[];for(let k=0;k<72;k++)list.push({t:'chemin',w:3.5,a:path[k],b:path[k+1],c:null});for(const m of buildRoadMeshes(list,(x,z)=>Math.max(groundAt(x,z),WATER_Y+.2)+.05))g.add(m);
  for(let k=0;k<4;k++){const a=k*1.6+.4,x=LAKE.x+Math.cos(a)*LAKE.rx*.98,z=LAKE.z+Math.sin(a)*LAKE.rz*.98;M.at(x,WATER_Y+.3,z,-a+Math.PI/2,m=>{m.box(0,0,-8,3,.3,20,{c:7,col:0x8a6a48});for(let j=0;j<4;j++)m.box(1.4,-2,-16+j*5,.25,2.3,.25,{col:0x5a4636})})}
  g.add(new THREE.Mesh(M.geometry(),solidMat));scene.add(g);groups.set(id,g);setProps('proj:'+id,props)}};
function rect(s){return{x0:s.x-s.hw,x1:s.x+s.hw,z0:s.z-s.hd,z1:s.z+s.hd}}
function colliderBox(id,x,z,hw,hd){projColliders.push({id,x0:x-hw,x1:x+hw,z0:z-hd,z1:z+hd})}
function site(id,fill,col){const s=SITES[id],g=new THREE.Group(),M=new Mesher(),N=new Mesher(),F=new Mesher(),props=[],put=placer(id,M,N,g,props);siteBase(F,s,col);fill(put,s);finish(id,g,M,N,props,F);holes.set(id,[rect(s)])}

/* panneau « terrain réservé » quand le projet n'est pas lancé */
function sign(id){const p=PROJECTS.find(q=>q.id===id),s=SITES[id];if(!s)return;const c=canvas(512,256),x=c.getContext('2d');x.fillStyle='#f6f1e4';x.fillRect(0,0,512,256);x.fillStyle='#2f6fb0';x.fillRect(0,0,512,56);
 x.fillStyle='#fff';x.font='bold 30px system-ui,sans-serif';x.fillText('TERRAIN RÉSERVÉ',20,38);x.fillStyle='#222';x.font='bold 34px system-ui,sans-serif';x.fillText(p.n,20,110);x.font='24px system-ui,sans-serif';x.fillStyle='#555';
 x.fillText('Projet du ministère : '+MINISTRIES[p.min].n,20,160);x.fillText('À lancer depuis le Gouvernement',20,200);
 const t=new THREE.CanvasTexture(c);t.colorSpace=THREE.SRGBColorSpace;const g=new THREE.Group(),y=groundAt(s.x,s.z+s.hd);
 const b=new THREE.Mesh(new THREE.PlaneGeometry(8,4),new THREE.MeshBasicMaterial({map:t}));b.position.set(0,4.6,.08);g.add(b);const bk=new THREE.Mesh(new THREE.BoxGeometry(8.3,4.3,.15),solidMat);bk.position.set(0,4.6,0);g.add(bk);
 for(const sx of [-3,3]){const pole=new THREE.Mesh(new THREE.BoxGeometry(.2,3,.2),solidMat);pole.position.set(sx,1.5,0);g.add(pole)}
 g.position.set(s.x,y,s.z+s.hd-6);scene.add(g);groups.set(id,g)}

export function applyProjects(first){const all=[];for(const p of PROJECTS){const on=projectOn(p.id),has=groups.has(p.id)&&!groups.get(p.id).userData.sign;
  if(on&&has)continue;
  if(p.id==='train'&&(on!==RAIL.on)&&!first)rebuildRelief(on);
  clear(p.id);if(on){RAIL.on=p.id==='train'?true:RAIL.on;B[p.id]()}else{sign(p.id);const g=groups.get(p.id);if(g)g.userData.sign=true}}
 for(const h of holes.values())all.push(...h);setNatureHoles(window.__zoneRects?window.__zoneRects.concat(all):all)}
export function toggleProject(id,on){setProject(id,on);applyProjects(false)}
export const projectHoles=()=>[...holes.values()].flat();
