/* fx.js — particules : gaz d'échappement, fumée de pneus, fumée de moteur abîmé, poussière, étincelles,
   éclair de tir. Deux nuages de points (fumée : mélange normal ; étincelles : additif), 700 particules recyclées. */
import * as THREE from '../vendor/three.module.min.js';
import {scene,camera} from './render.js';

const KIND={
 exhaust:{life:1.1,s0:.18,s1:.9,a:.32,col:[.78,.78,.8],rise:.5,drag:1.5,add:0},
 tire:{life:1.6,s0:.5,s1:2.6,a:.42,col:[.92,.92,.92],rise:.35,drag:2,add:0},
 dark:{life:1.8,s0:.4,s1:2.2,a:.5,col:[.16,.16,.17],rise:1.4,drag:1,add:0},
 dust:{life:1,s0:.3,s1:1.4,a:.35,col:[.55,.48,.38],rise:.3,drag:2.5,add:0},
 fire:{life:.55,s0:.5,s1:.15,a:.9,col:[1,.55,.15],rise:2,drag:1,add:1},
 spark:{life:.45,s0:.09,s1:.03,a:1,col:[1,.75,.3],rise:-9,drag:.5,add:1},
 flash:{life:.06,s0:.7,s1:.3,a:1,col:[1,.85,.5],rise:0,drag:0,add:1},
 blood:{life:.7,s0:.07,s1:.05,a:.95,col:[.45,.02,.02],rise:-9,drag:.6,add:0},
 nitro:{life:.25,s0:.35,s1:.1,a:.9,col:[.35,.6,1],rise:0,drag:3,add:1}};
const N=700;
function cloud(add){const g=new THREE.BufferGeometry(),P=new Float32Array(N*3),S=new Float32Array(N),A=new Float32Array(N),C=new Float32Array(N*3);
 g.setAttribute('position',new THREE.BufferAttribute(P,3));g.setAttribute('sz',new THREE.BufferAttribute(S,1));g.setAttribute('al',new THREE.BufferAttribute(A,1));g.setAttribute('col',new THREE.BufferAttribute(C,3));
 const m=new THREE.ShaderMaterial({transparent:true,depthWrite:false,blending:add?THREE.AdditiveBlending:THREE.NormalBlending,uniforms:{h:{value:500}},
  vertexShader:`attribute float sz;attribute float al;attribute vec3 col;varying float va;varying vec3 vc;uniform float h;void main(){vec4 mv=modelViewMatrix*vec4(position,1.);gl_Position=projectionMatrix*mv;gl_PointSize=sz*h/max(.1,-mv.z);va=al;vc=col;}`,
  fragmentShader:`varying float va;varying vec3 vc;void main(){vec2 d=gl_PointCoord-.5;float r=length(d)*2.;if(r>1.)discard;float a=va*(1.-r*r)*(1.-r*.3);gl_FragColor=vec4(vc,a);}`});
 const p=new THREE.Points(g,m);p.frustumCulled=false;p.renderOrder=8;scene.add(p);return{p,P,S,A,C,g,m,list:[],free:[...Array(N).keys()]}}
let C0=null,C1=null;
function init(){if(C0)return;C0=cloud(0);C1=cloud(1)}
export function emit(kind,x,y,z,vx=0,vy=0,vz=0,scale=1){init();const K=KIND[kind],c=K.add?C1:C0;const i=c.free.pop();if(i==null)return;c.list.push({i,K,x,y,z,vx,vy,vz,t:0,sc:scale,life:K.life*(.8+Math.random()*.4)})}
export function updFx(dt){init();const h=innerHeight/(2*Math.tan(camera.fov*Math.PI/360));for(const c of [C0,C1]){c.m.uniforms.h.value=h;const keep=[];
 for(const q of c.list){q.t+=dt;if(q.t>=q.life){c.free.push(q.i);c.S[q.i]=0;c.A[q.i]=0;continue}const K=q.K,k=q.t/q.life,dr=Math.exp(-K.drag*dt);
  q.vx*=dr;q.vz*=dr;q.vy=q.vy*dr+K.rise*dt;q.x+=q.vx*dt;q.y+=q.vy*dt;q.z+=q.vz*dt;const i=q.i;c.P[i*3]=q.x;c.P[i*3+1]=q.y;c.P[i*3+2]=q.z;
  c.S[i]=(K.s0+(K.s1-K.s0)*k)*q.sc;c.A[i]=K.a*(k<.1?k*10:1-(k-.1)/.9);c.C[i*3]=K.col[0];c.C[i*3+1]=K.col[1];c.C[i*3+2]=K.col[2];keep.push(q)}
 c.list=keep;for(const a of ['position','sz','al','col'])c.g.attributes[a].needsUpdate=true}}
/* trait de balle (tracé lumineux bref) */
const tracers=[];
export function tracer(a,b){const g=new THREE.BufferGeometry().setFromPoints([a,b]);const l=new THREE.Line(g,new THREE.LineBasicMaterial({color:0xffe9a0,transparent:true,opacity:.9}));scene.add(l);tracers.push({l,t:.08})}
export function updTracers(dt){for(let i=tracers.length-1;i>=0;i--){const q=tracers[i];q.t-=dt;q.l.material.opacity=Math.max(0,q.t/.08);if(q.t<=0){scene.remove(q.l);q.l.geometry.dispose();tracers.splice(i,1)}}}
