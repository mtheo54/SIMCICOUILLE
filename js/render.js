/* render.js — moteur de rendu : scène, caméra, ciel dynamique (jour/nuit), soleil et ombres,
   reflets d'environnement, brouillard, eau animée, réglages de qualité automatiques. */
import * as THREE from 'three';
import {$,MOBILE,clamp,lerp,smooth} from './util.js';

export const renderer=new THREE.WebGLRenderer({canvas:$('#c'),antialias:true,powerPreference:'high-performance',stencil:false});
renderer.outputColorSpace=THREE.SRGBColorSpace;
renderer.toneMapping=THREE.ACESFilmicToneMapping;renderer.toneMappingExposure=1.05;
renderer.shadowMap.enabled=true;renderer.shadowMap.type=THREE.PCFSoftShadowMap;
export const scene=new THREE.Scene();
export const camera=new THREE.PerspectiveCamera(50,1,.25,9000);
camera.position.set(0,80,120);

/* ----- Qualité ----- */
export const QP={
 haute:{label:'Haute',dpr:2,shadow:4096,ext:260,trees:1,people:1},
 equilibre:{label:'Équilibrée',dpr:1.4,shadow:2048,ext:200,trees:.8,people:.8},
 eco:{label:'Économie',dpr:1,shadow:1024,ext:150,trees:.55,people:.55}};
export const Q={preset:'auto',P:MOBILE?QP.equilibre:QP.haute,dpr:1,acc:0,n:0,fps:60};
export function setQuality(k){Q.preset=k;Q.P=k==='auto'?(MOBILE?QP.equilibre:QP.haute):QP[k];applyQ()}
function applyQ(){Q.dpr=Math.min(devicePixelRatio,Q.P.dpr);renderer.setPixelRatio(Q.dpr);resize();
 sun.shadow.mapSize.set(Q.P.shadow,Q.P.shadow);if(sun.shadow.map){sun.shadow.map.dispose();sun.shadow.map=null}
 const e=Q.P.ext;Object.assign(sun.shadow.camera,{left:-e,right:e,top:e,bottom:-e});sun.shadow.camera.updateProjectionMatrix()}
export function resize(){const w=innerWidth,h=innerHeight;renderer.setSize(w,h,false);camera.aspect=w/h;camera.updateProjectionMatrix()}
addEventListener('resize',resize);

/* ----- Ciel : dégradé physique simplifié, soleil, lune, nuages, étoiles ----- */
export const skyU={top:{value:new THREE.Color()},hor:{value:new THREE.Color()},low:{value:new THREE.Color()},sunDir:{value:new THREE.Vector3(0,1,0)},sunCol:{value:new THREE.Color()},night:{value:0},cloud:{value:.45},t:{value:0}};
const skyMat=new THREE.ShaderMaterial({uniforms:skyU,side:THREE.BackSide,depthWrite:false,fog:false,
 vertexShader:'varying vec3 vD;void main(){vD=position;vec4 p=projectionMatrix*modelViewMatrix*vec4(position,1.);gl_Position=p.xyww;}',
 fragmentShader:`uniform vec3 top,hor,low,sunDir,sunCol;uniform float night,cloud,t;varying vec3 vD;
 float hs(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
 float ns(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hs(i),hs(i+vec2(1,0)),f.x),mix(hs(i+vec2(0,1)),hs(i+vec2(1,1)),f.x),f.y);}
 float fb(vec2 p){float s=0.,a=.5;for(int i=0;i<5;i++){s+=a*ns(p);p*=2.03;a*=.5;}return s;}
 void main(){vec3 d=normalize(vD);float y=d.y;
  vec3 c=mix(hor,top,pow(clamp(y,0.,1.),.45));c=mix(c,low,smoothstep(0.,-.2,y));
  float sd=max(dot(d,sunDir),0.);
  c+=sunCol*(pow(sd,1400.)*40.*(1.-night)+pow(sd,12.)*.28+pow(sd,3.)*.08)*(1.-night*.7);
  vec3 md=-sunDir;float m=max(dot(d,md),0.);c+=vec3(.75,.8,.95)*(pow(m,2500.)*6.+pow(m,30.)*.05)*night;
  if(y>0.){vec2 uv=d.xz/(y+.12)*1.6;float cl=fb(uv*1.2+vec2(t*.006,t*.002));cl=smoothstep(.62-cloud*.32,.95,cl)*smoothstep(0.,.18,y);
   vec3 cc=mix(vec3(1.),sunCol*1.1+.25,.35)*(1.-night*.85)+vec3(.04,.05,.08)*night;c=mix(c,cc,cl*.82);
   float st=step(.9975,hs(floor(d.xz/(y+.2)*420.)))*night*smoothstep(.05,.4,y)*(1.-cl);c+=st*1.4;}
  gl_FragColor=vec4(c,1.);
  #include <colorspace_fragment>
 }`});
const sky=new THREE.Mesh(new THREE.SphereGeometry(4000,32,16),skyMat);sky.frustumCulled=false;sky.renderOrder=-1;scene.add(sky);

/* ----- Lumières ----- */
export const hemi=new THREE.HemisphereLight(0xcfe3ff,0x5a6a3a,.9);scene.add(hemi);
export const sun=new THREE.DirectionalLight(0xffffff,3);sun.castShadow=true;
sun.shadow.bias=-.0004;sun.shadow.normalBias=.6;sun.shadow.camera.near=10;sun.shadow.camera.far=1400;
scene.add(sun,sun.target);
scene.fog=new THREE.Fog(0xbcd3e6,400,2600);

/* ----- Reflets : environnement calculé depuis le ciel ----- */
const pmrem=new THREE.PMREMGenerator(renderer);
const envScene=new THREE.Scene();const envSky=new THREE.Mesh(new THREE.SphereGeometry(100,32,16),skyMat);envScene.add(envSky);
let envRT=null;
function bakeEnv(){const old=envRT;envRT=pmrem.fromScene(envScene,0,.1,500);scene.environment=envRT.texture;if(old)old.dispose()}

/* ----- Heure du jour : 0..24 ----- */
const C=(h)=>new THREE.Color(h);
const KEYS=[ // heure, haut, horizon, soleil, intensité soleil, hémisphère, exposition
 [0,  0x050914,0x0f1a30,0x6070a0,0,   .16,1.25],
 [5,  0x0b1530,0x2a3050,0x8a7aa0,0,   .2, 1.2],
 [6.3,0x2a4c8a,0xf0a070,0xff9a5a,1.2, .45,1.1],
 [8,  0x3f78c8,0xcfe0f0,0xffe2b8,2.6, .8, 1.05],
 [12, 0x2f6fd0,0xcfe6f6,0xfff6ea,3.4, .95,1],
 [16, 0x3a72c4,0xd4e4f0,0xfff0d8,3.0, .9, 1.02],
 [18.6,0x3a5a9a,0xf6a868,0xff9a52,1.6,.55,1.08],
 [19.6,0x1e2a5a,0xa05a5a,0xff7a4a,.25,.3, 1.15],
 [21, 0x070d20,0x1a2140,0x6070a0,0,   .18,1.25],
 [24, 0x050914,0x0f1a30,0x6070a0,0,   .16,1.25]];
export const sky_={hour:15,night:0,lamp:0};
let lastEnvH=-99;
export function setHour(h,theme){
 h=((h%24)+24)%24;sky_.hour=h;let i=0;while(i<KEYS.length-2&&KEYS[i+1][0]<=h)i++;
 const a=KEYS[i],b=KEYS[i+1],t=smooth(0,1,(h-a[0])/(b[0]-a[0]));
 const top=C(a[1]).lerp(C(b[1]),t),hor=C(a[2]).lerp(C(b[2]),t),sc=C(a[3]).lerp(C(b[3]),t);
 const si=lerp(a[4],b[4],t),hi=lerp(a[5],b[5],t),ex=lerp(a[6],b[6],t);
 // Course du soleil : lever 6h, coucher 19h30
 const day=(h-6.2)/(19.6-6.2),el=Math.sin(clamp(day,0,1)*Math.PI)*1.05-.08,az=lerp(-1.9,1.9,clamp(day,0,1));
 const sd=new THREE.Vector3(Math.sin(az)*Math.cos(el),Math.sin(el),Math.cos(az)*Math.cos(el)*.55-.45).normalize();
 if(sd.y<.02){sd.y=.02;sd.normalize()}
 const night=1-smooth(5.6,7.2,h)*(1-smooth(19.3,20.8,h));sky_.night=night;sky_.lamp=1-smooth(6.6,7.6,h)*(1-smooth(18.6,19.6,h));
 skyU.top.value.copy(top);skyU.hor.value.copy(hor);skyU.low.value.copy(hor).multiplyScalar(.55);skyU.sunDir.value.copy(night>.6?sd.clone().set(-sd.x,Math.max(.25,-sd.y+.6),-sd.z).normalize().negate():sd);skyU.sunCol.value.copy(sc);skyU.night.value=night;
 sun.color.copy(sc);sun.intensity=si+(night>.5?.35:0);if(night>.5){sun.color.set(0x8090c0)}
 sun.userData.dir=night>.5?new THREE.Vector3(-sd.x,.8,-sd.z).normalize():sd;
 hemi.intensity=hi;hemi.color.copy(top).lerp(C(0xffffff),.45);hemi.groundColor.set(night>.5?0x1a1c24:0x5a6040);
 renderer.toneMappingExposure=ex;
 scene.fog.color.copy(hor).lerp(top,.25);
 if(Math.abs(h-lastEnvH)>.4||Math.abs(h-lastEnvH)>23){lastEnvH=h;bakeEnv()}
}

/* Le soleil suit la zone regardée pour garder des ombres nettes */
export function updSun(target){const d=sun.userData.dir||new THREE.Vector3(.4,.8,.3);
 const s=Q.P.ext*2/Q.P.shadow,tx=Math.round(target.x/s)*s,tz=Math.round(target.z/s)*s;
 sun.target.position.set(tx,0,tz);sun.position.set(tx+d.x*600,d.y*600,tz+d.z*600)}

export function frameSky(t,camPos){skyU.t.value=t;sky.position.copy(camPos)}

/* Ajuste la résolution selon les images/seconde (mode auto) */
export function autoQ(dt){if(Q.preset!=='auto')return;Q.acc+=dt;Q.n++;if(Q.acc<2)return;const fps=Q.n/Q.acc;Q.fps=fps;Q.acc=0;Q.n=0;
 const max=Math.min(devicePixelRatio,Q.P.dpr);
 if(fps<40&&Q.dpr>.7){Q.dpr=Math.max(.7,Q.dpr-.15);renderer.setPixelRatio(Q.dpr);resize()}
 else if(fps>56&&Q.dpr<max){Q.dpr=Math.min(max,Q.dpr+.1);renderer.setPixelRatio(Q.dpr);resize()}}

applyQ();
