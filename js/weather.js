/* weather.js — météo : ciel clair, pluie ou orage (auto ou choisi au téléphone).
   Pluie en traits autour de la caméra, ciel et brouillard assombris, soleil voilé, éclairs + tonnerre,
   son de pluie (étouffé à l'intérieur et en voiture), routes glissantes pour les voitures. */
import * as THREE from '../vendor/three.module.min.js';
import {scene,camera,skyU,sun,hemi,renderer,Q} from './render.js';
import {G} from './game.js';
import {drive} from './traffic.js';
import {S,save} from './data.js';
import {rainSnd,rainMuffle,thunder} from './sfx.js';
import {MOBILE} from './util.js';

export const W={mode:'auto',r:0,target:0,storm:0,next:60,flash:0,bolt:0};
const MODES={auto:'🔄 Auto',clear:'☀️ Beau temps',rain:'🌧️ Pluie',storm:'⛈️ Orage'};
export const WEATHER_MODES=MODES;
export function setWeather(m){W.mode=m;if(S.opt){S.opt.weather=m;save()}pick(true);G.ui.toast?.('Météo : '+MODES[m])}
function pick(now){if(W.mode==='clear'){W.target=0;W.storm=0}else if(W.mode==='rain'){W.target=.75;W.storm=0}else if(W.mode==='storm'){W.target=1;W.storm=1}
 else{const u=Math.random();if(u<.6){W.target=0;W.storm=0}else if(u<.9){W.target=.45+Math.random()*.35;W.storm=0}else{W.target=1;W.storm=1}W.next=180+Math.random()*240}
 if(now&&W.mode!=='auto')W.next=1e9}

/* gouttes : segments qui tombent dans une boîte qui suit la caméra */
const N=MOBILE?900:2400,BX=36,BY=26;let rain=null,P=null,V=null;
function makeRain(){const g=new THREE.BufferGeometry();P=new Float32Array(N*6);V=new Float32Array(N*3);
 for(let i=0;i<N;i++){V[i*3]=(Math.random()*2-1)*BX;V[i*3+1]=Math.random()*BY*2-BY*.6;V[i*3+2]=(Math.random()*2-1)*BX}
 g.setAttribute('position',new THREE.BufferAttribute(P,3));const m=new THREE.LineBasicMaterial({color:0xb8c6d8,transparent:true,opacity:0,depthWrite:false,fog:false});
 rain=new THREE.LineSegments(g,m);rain.frustumCulled=false;rain.renderOrder=5;scene.add(rain)}
const GRAY=new THREE.Color(0x7d8794),GRAYN=new THREE.Color(0x1d2128),tmp=new THREE.Color();
let fl=null;
export function updWeather(dt){if(!G.started)return;if(!rain){makeRain();W.mode=S.opt?.weather||'auto';pick(true);if(W.mode==='auto'){W.target=0;W.next=120+Math.random()*120}}
 if((W.next-=dt)<0)pick();W.r+=(W.target-W.r)*Math.min(1,dt*.12);if(Math.abs(W.target-W.r)<.002)W.r=W.target;const r=W.r,night=skyU.night.value;
 // ciel couvert
 if(r>.01&&!G.inside){const k=Math.min(1,r*1.25);tmp.copy(night>.5?GRAYN:GRAY);skyU.top.value.lerp(tmp,k*.85);skyU.hor.value.lerp(tmp,k*.7);skyU.low.value.lerp(tmp,k*.6);skyU.sunCol.value.multiplyScalar(1-k*.8);
  sun.intensity*=1-k*.75;hemi.intensity*=1-k*.3;renderer.toneMappingExposure*=1-k*(W.storm?.38:.27);scene.fog.color.lerp(tmp,k*.8);scene.fog.near=Q.P.far*.18*(1-k*.85);scene.fog.far=Q.P.far*(1-k*.62)}
 else{scene.fog.near=Q.P.far*.18;scene.fog.far=Q.P.far}
 // éclairs
 if(W.storm&&r>.6&&!G.inside){W.bolt-=dt;if(W.bolt<0){W.bolt=6+Math.random()*16;W.flash=.35;thunder(Math.random())}}
 if(W.flash>0){W.flash-=dt;const f=W.flash>.25||(W.flash>.1&&W.flash<.17)?1:0;if(f){hemi.intensity+=2.4;renderer.toneMappingExposure*=1.5;skyU.hor.value.lerp(tmp.set(0xdfe6ff),.6)}}
 // gouttes
 const show=r>.03&&!G.inside;rain.visible=show;if(show){const c=camera.position,fall=(W.storm?30:24)*dt,wx=W.storm?.28:.1,L=.55+r*.4,mv=drive.on?drive.st:null;
  const sx=mv?-mv.vx*dt:0,sz=mv?-mv.vz*dt:0,n=Math.floor(N*Math.min(1,.25+r*.85));
  for(let i=0;i<N;i++){const j=i*3;if(i>=n){P[i*6+1]=P[i*6+4]=-1e5;continue}V[j+1]-=fall;V[j]+=sx+wx*fall;V[j+2]+=sz;if(V[j+1]<-BY*.6){V[j+1]+=BY*2;V[j]=(Math.random()*2-1)*BX;V[j+2]=(Math.random()*2-1)*BX}
   if(V[j]>BX)V[j]-=BX*2;else if(V[j]<-BX)V[j]+=BX*2;if(V[j+2]>BX)V[j+2]-=BX*2;else if(V[j+2]<-BX)V[j+2]+=BX*2;
   const x=c.x+V[j],y=c.y+V[j+1],z=c.z+V[j+2],o=i*6;P[o]=x;P[o+1]=y;P[o+2]=z;P[o+3]=x-wx*L*1.4;P[o+4]=y+L;P[o+5]=z}
  rain.geometry.attributes.position.needsUpdate=true;rain.material.opacity=(.18+r*.3)*(night>.5?.6:1)}
 // son, adhérence
 rainSnd(r*(G.inside?.35:1));rainMuffle(!!G.inside||(drive.on&&(drive.st.cam?.mode==='driver'||drive.st.cam?.mode==='hood')));
 G.wet=r;if(drive.on)drive.st.surf=1-.2*r}
