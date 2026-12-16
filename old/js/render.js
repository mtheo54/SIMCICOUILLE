'use strict';
/* =====================================================================
   render.js — moteur de rendu : scène, ciel, eau, lumière, matériaux,
   textures générées (façades, sols, routes), étiquettes avec PP, fusion
   des maillages statiques (bake) pour garder un bon framerate.
   ===================================================================== */

let renderer;
try{renderer=new THREE.WebGLRenderer({canvas:$('#c'),antialias:!MOBILE,powerPreference:'high-performance'})}
catch(e){$('#load').textContent=window.THREE?'WebGL est indisponible sur cet appareil.':'La bibliothèque 3D n’a pas pu se charger. Vérifie ta connexion.';throw e}
renderer.setPixelRatio(Math.min(devicePixelRatio,MOBILE?1.25:1.75));
renderer.outputEncoding=THREE.sRGBEncoding;renderer.toneMapping=THREE.ACESFilmicToneMapping;renderer.toneMappingExposure=1;
renderer.shadowMap.enabled=true;renderer.shadowMap.type=THREE.PCFSoftShadowMap;
renderer.shadowMap.autoUpdate=false; // les ombres sont recalculées au rythme choisi par la qualité (voir Q)

/* ----- Qualité : préréglages + mode auto qui ajuste la résolution selon les images/seconde -----
   dpr : résolution max (multiplie la taille de l'écran) · shadow : taille de la carte d'ombres (0 = sans)
   shEvery : ombres recalculées toutes les N images · npc : portée d'animation des persos · oct : détail des nuages */
const QP={
 haute:{label:'Haute',dpr:2,shadow:2048,shEvery:1,npc:1,oct:5},
 equilibre:{label:'Équilibrée',dpr:1.3,shadow:1024,shEvery:2,npc:.8,oct:4},
 eco:{label:'Économie',dpr:.85,shadow:0,shEvery:3,npc:.6,oct:3}};
const Q={auto:true,P:QP.haute,dpr:1,max:2,min:.6,frame:0,acc:0,n:0,good:0,fps:60,noShadow:false};
const scene=new THREE.Scene();
const camera=new THREE.PerspectiveCamera(50,1,.3,6000);
const controls=new THREE.OrbitControls(camera,renderer.domElement);
controls.enableDamping=true;controls.dampingFactor=.08;controls.maxPolarAngle=1.45;controls.minDistance=3.5;controls.maxDistance=520;controls.enablePan=false;
controls.autoRotate=true;controls.autoRotateSpeed=.3;

/* ----- Ciel (dégradé, soleil, nuages, étoiles, aurore) ----- */
const skyU={top:{value:new THREE.Color()},hor:{value:new THREE.Color()},sunDir:{value:new THREE.Vector3(0,1,0)},sunCol:{value:new THREE.Color()},night:{value:0},cloud:{value:.5},aurora:{value:0},t:{value:0}};
const skyMat=new THREE.ShaderMaterial({uniforms:skyU,defines:{OCT:5},side:THREE.BackSide,depthWrite:false,fog:false,
 vertexShader:'varying vec3 vD;void main(){vD=position;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
 fragmentShader:`uniform vec3 top;uniform vec3 hor;uniform vec3 sunDir;uniform vec3 sunCol;uniform float night;uniform float cloud;uniform float aurora;uniform float t;varying vec3 vD;
 float hs(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
 float ns(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hs(i),hs(i+vec2(1,0)),f.x),mix(hs(i+vec2(0,1)),hs(i+vec2(1,1)),f.x),f.y);}
 float fb(vec2 p){float s=0.,a=.5;for(int i=0;i<OCT;i++){s+=a*ns(p);p*=2.03;a*=.5;}return s;}
 void main(){vec3 d=normalize(vD);float y=max(d.y,0.);
  vec3 c=mix(hor,top,pow(y,.5));c=mix(c,hor*.55,smoothstep(0.,-.25,d.y));
  float sd=max(dot(d,sunDir),0.);c+=sunCol*(pow(sd,900.)*30.*(1.-night*.6)+pow(sd,10.)*.35+pow(sd,2.)*.08);
  if(night>.01&&d.y>0.){vec2 sp=d.xz/(d.y+.25)*120.;float s=step(.9965,hs(floor(sp)))*smoothstep(0.,.25,d.y);c+=vec3(s*1.5)*night;}
  if(aurora>.01&&d.y>0.){float b=fb(vec2(d.x*2.5+t*.015,d.z*2.5));float band=smoothstep(.16,0.,abs(d.y-.32-.1*sin(d.x*3.+t*.08)-(b-.5)*.25));
   vec3 ac=mix(vec3(.15,1.,.7),vec3(.75,.3,1.),.5+.5*sin(d.z*4.+t*.05));c+=ac*band*aurora*.7*(.4+b);}
  if(d.y>0.){vec2 uv=d.xz/(d.y+.1)*1.1+vec2(t*.006,t*.002);float n=fb(uv*1.6);float cl=smoothstep(.62-cloud*.3,.95-cloud*.2,n);
   vec3 cc=mix(hor,vec3(1.),.55)*(1.-night*.75)+sunCol*.25*(1.-night);c=mix(c,cc,cl*smoothstep(0.,.12,d.y)*.9);}
  gl_FragColor=vec4(c,1.);
  #include <tonemapping_fragment>
  #include <encodings_fragment>
 }`});
const skyDome=new THREE.Mesh(new THREE.SphereGeometry(3000,40,20),skyMat);skyDome.frustumCulled=false;scene.add(skyDome);
const envScene=new THREE.Scene();envScene.add(new THREE.Mesh(new THREE.SphereGeometry(50,32,16),skyMat));
const pmrem=new THREE.PMREMGenerator(renderer);let envRT=null;
function refreshEnv(){const old=envRT;envRT=pmrem.fromScene(envScene,0,.1,100);scene.environment=envRT.texture;if(old)old.dispose()}

scene.fog=new THREE.Fog(0xbcd2df,240,1800);
const hemi=new THREE.HemisphereLight(0xffffff,0x444444,.7);scene.add(hemi);
const sun=new THREE.DirectionalLight(0xffffff,2.5);sun.castShadow=true;sun.shadow.mapSize.set(MOBILE?1024:2048,MOBILE?1024:2048);
Object.assign(sun.shadow.camera,{left:-75,right:75,top:75,bottom:-75,near:1,far:500});sun.shadow.bias=-.0004;sun.shadow.normalBias=.04;
scene.add(sun,sun.target);

/* ----- Eau (mer, lac, rivière, bassins) ----- */
const waterU=THREE.UniformsUtils.merge([THREE.UniformsLib.fog,{t:{value:0},deep:{value:lin(0x0d3448)},shallow:{value:lin(0x2a8a96)},skyc:{value:new THREE.Color()},sunDir:{value:new THREE.Vector3(0,1,0)},sunCol:{value:new THREE.Color()}}]);
const waterMat=new THREE.ShaderMaterial({uniforms:waterU,transparent:true,fog:true,depthWrite:false,
 vertexShader:`varying vec3 vW;
 #include <fog_pars_vertex>
 void main(){vec4 w=modelMatrix*vec4(position,1.);vW=w.xyz;vec4 mvPosition=viewMatrix*w;gl_Position=projectionMatrix*mvPosition;
 #include <fog_vertex>
 }`,
 fragmentShader:`uniform float t;uniform vec3 deep;uniform vec3 shallow;uniform vec3 skyc;uniform vec3 sunDir;uniform vec3 sunCol;varying vec3 vW;
 #include <common>
 #include <fog_pars_fragment>
 float wv(vec2 p){return sin(p.x*.32+t*1.1)*.5+sin(p.y*.27-t*.8)*.5+sin((p.x+p.y)*.71+t*1.9)*.22+sin((p.x-p.y)*1.37-t*2.4)*.12+sin(p.x*2.3+p.y*1.7+t*3.1)*.05;}
 void main(){vec2 p=vW.xz;float e=.35;vec3 n=normalize(vec3(wv(p-vec2(e,0.))-wv(p+vec2(e,0.)),3.2,wv(p-vec2(0.,e))-wv(p+vec2(0.,e))));
  vec3 v=normalize(cameraPosition-vW);float fr=.04+.96*pow(1.-max(dot(n,v),0.),5.);
  vec3 r=reflect(-v,n);float sp=pow(max(dot(r,sunDir),0.),260.)*6.+pow(max(dot(r,sunDir),0.),20.)*.15;
  vec3 col=mix(shallow,deep,.55+.2*n.x);col=mix(col,skyc,clamp(fr*1.2,0.,.85))+sunCol*sp;
  gl_FragColor=vec4(col,mix(.8,.96,fr));
  #include <tonemapping_fragment>
  #include <encodings_fragment>
  #include <fog_fragment>
 }`});
const sea=new THREE.Mesh(new THREE.PlaneGeometry(14000,14000),waterMat);sea.rotation.x=-Math.PI/2;sea.position.y=WL;sea.renderOrder=1;scene.add(sea);

/* ----- Fabrique de formes et de matériaux (mis en cache) ----- */
const GC=new Map(),G=(k,f)=>{let g=GC.get(k);if(!g){g=f();GC.set(k,g)}return g};
const bx=(w,h,d)=>G(`b${w},${h},${d}`,()=>new THREE.BoxGeometry(w,h,d));
const cy=(a,b,h,s=14)=>G(`c${a},${b},${h},${s}`,()=>new THREE.CylinderGeometry(a,b,h,s));
const sp=(r,w=16,h=12)=>G(`s${r},${w},${h}`,()=>new THREE.SphereGeometry(r,w,h));
const co=(r,h,s=12)=>G(`k${r},${h},${s}`,()=>new THREE.ConeGeometry(r,h,s));
const lathe=(pts,seg=16)=>G('l'+seg+pts.map(p=>p[0].toFixed(3)+':'+p[1].toFixed(3)).join(','),()=>new THREE.LatheGeometry(pts.map(p=>new THREE.Vector2(Math.max(p[0],.0005),p[1])),seg));
function gable(w,d,h,o){return G(`g${w},${d},${h},${o}`,()=>{const s=new THREE.Shape();s.moveTo(-d/2-o,0);s.lineTo(0,h);s.lineTo(d/2+o,0);s.lineTo(-d/2-o,0);
 const g=new THREE.ExtrudeGeometry(s,{depth:w+o*2,bevelEnabled:false});g.translate(0,0,-(w+o*2)/2);g.rotateY(Math.PI/2);g.computeVertexNormals();return g})}
const MC=new Map();
function M(c,o={}){const k=c+'|'+JSON.stringify(o);let m=MC.get(k);if(!m){const p=Object.assign({roughness:.85,metalness:0},o);p.color=lin(c);if(p.emissive!==undefined)p.emissive=lin(p.emissive);m=new THREE.MeshStandardMaterial(p);MC.set(k,m)}return m}
const E=(c,i=2)=>M(c,{emissive:c,emissiveIntensity:i,roughness:.4});
const nightMats=[];
function NM(c,base=2){const k='n'+c+'|'+base;let m=MC.get(k);if(!m){m=new THREE.MeshStandardMaterial({color:lin(c),emissive:lin(c),emissiveIntensity:0,roughness:.3});m.userData.base=base;nightMats.push(m);MC.set(k,m)}return m}
const GLASS=c=>M(c,{metalness:.9,roughness:.08});
const METAL=()=>M(0x9aa0a8,{metalness:.7,roughness:.35});
function mk(geo,mat,p,x=0,y=0,z=0,cs=true){const m=new THREE.Mesh(geo,mat);m.position.set(x,y,z);m.castShadow=cs;m.receiveShadow=true;if(p)p.add(m);return m}
const K=o=>{o.userData.keep=true;return o}; // garde un objet animé hors de la fusion (bake)
const canvas=(w,h=w)=>{const c=document.createElement('canvas');c.width=w;c.height=h;return c};
function ctex(c,rep){const t=new THREE.CanvasTexture(c);t.encoding=THREE.sRGBEncoding;t.anisotropy=renderer.capabilities.getMaxAnisotropy?Math.min(8,renderer.capabilities.getMaxAnisotropy()):4;if(rep){t.wrapS=t.wrapT=THREE.RepeatWrapping;t.repeat.set(rep[0],rep[1])}return t}

/* ----- Façades générées ----- */
const FT=new Map();
function facadeBase(kind,T){
 const k=kind+T.id;if(FT.has(k))return FT.get(k);
 const S=256,cell=S/4,c=canvas(S),e=canvas(S),x=c.getContext('2d'),y=e.getContext('2d'),r=rng(hash(k));
 const wall=kind==='glass'?T.glass:kind==='brick'?0xa04a35:kind==='wood'?0x7a4e33:kind==='concrete'?0xb9b5ad:T.wall;
 x.fillStyle=hex(wall);x.fillRect(0,0,S,S);y.fillStyle='#000';y.fillRect(0,0,S,S);
 for(let i=0;i<2200;i++){const v=r()<.5?0:255;x.fillStyle=`rgba(${v},${v},${v},.05)`;x.fillRect(r()*S,r()*S,2+r()*3,2)}
 if(kind==='brick'){x.fillStyle='rgba(230,210,190,.35)';for(let j=0;j<S;j+=8){x.fillRect(0,j,S,1.5);for(let i=(j/8%2)*8;i<S;i+=16)x.fillRect(i,j,1.5,8)}}
 if(kind==='wood'){for(let j=0;j<S;j+=10){x.fillStyle='rgba(0,0,0,.25)';x.fillRect(0,j,S,2);x.fillStyle='rgba(255,220,170,.08)';x.fillRect(0,j+2,S,3)}}
 const frame=kind==='glass'?'#1c2128':T.id==='digicore'?'#ff3fa4':T.id==='onirique'?'#c4b5fd':kind==='brick'?'#e8dcc8':kind==='wood'?'#e8dcc0':'#f2efe8';
 for(let j=0;j<4;j++)for(let i=0;i<4;i++){const X=i*cell,Y=j*cell;
  if(kind==='glass'){const g=x.createLinearGradient(X,Y,X+cell,Y+cell);g.addColorStop(0,'rgba(255,255,255,.18)');g.addColorStop(.5,'rgba(255,255,255,0)');g.addColorStop(1,'rgba(0,0,0,.15)');x.fillStyle=g;x.fillRect(X,Y,cell,cell);
   x.fillStyle=frame;x.fillRect(X,Y,cell,3);x.fillRect(X,Y,3,cell);x.fillRect(X,Y+cell*.75,cell,2);
   if(r()<.4){y.fillStyle=T.lit;y.globalAlpha=.6+r()*.4;y.fillRect(X+4,Y+4,cell-6,cell*.7);y.globalAlpha=1}}
  else{const wx=X+cell*.24,wy=Y+cell*.18,ww=cell*.52,wh=cell*.58;
   x.fillStyle='rgba(0,0,0,.28)';x.fillRect(wx-2,wy+wh+3,ww+8,5);
   x.fillStyle=frame;x.fillRect(wx-4,wy-4,ww+8,wh+8);
   const g=x.createLinearGradient(wx,wy,wx+ww*.6,wy+wh);g.addColorStop(0,'#8ea3b6');g.addColorStop(.45,'#33475a');g.addColorStop(1,'#1a2430');x.fillStyle=g;x.fillRect(wx,wy,ww,wh);
   x.fillStyle=frame;x.fillRect(wx+ww/2-1.5,wy,3,wh);x.fillRect(wx,wy+wh*.42,ww,3);
   if(r()<.45){y.fillStyle=T.lit;y.globalAlpha=.55+r()*.45;y.fillRect(wx,wy,ww,wh);y.globalAlpha=1}}
  x.fillStyle='rgba(0,0,0,.14)';x.fillRect(X,Y+cell-3,cell,3)}
 const v={map:ctex(c,[1,1]),em:ctex(e,[1,1])};FT.set(k,v);return v}
function facade(kind,T,cols,rows){
 const k=`f${kind}${T.id}${cols}x${rows}`;let m=MC.get(k);if(m)return m;
 const b=facadeBase(kind,T),map=b.map.clone(),em=b.em.clone();
 for(const t of[map,em]){t.needsUpdate=true;t.repeat.set(cols/4,rows/4)}
 m=new THREE.MeshStandardMaterial({map,emissiveMap:em,emissive:0xffffff,emissiveIntensity:0,roughness:kind==='glass'?.12:.85,metalness:kind==='glass'?.75:0});
 m.userData.base=kind==='glass'?1.4:1.8;nightMats.push(m);MC.set(k,m);return m}
const boxF=(fm,roofM)=>[fm,fm,roofM,roofM,fm,fm];

function signTex(text,bg,fg,w=512,h=128,font='700 70px Inter, sans-serif'){
 const c=canvas(w,h),x=c.getContext('2d');x.fillStyle=bg;x.fillRect(0,0,w,h);x.fillStyle=fg;x.font=font;x.textAlign='center';x.textBaseline='middle';x.fillText(text,w/2,h/2+4);return ctex(c)}
function signMat(text,bg,fg,glow,w,h,font){const k='sg'+text+bg+fg+glow+w;let m=MC.get(k);if(m)return m;
 m=new THREE.MeshStandardMaterial({map:signTex(text,bg,fg,w,h,font),roughness:.6});if(glow){m.emissive=new THREE.Color(0xffffff);m.emissiveMap=signTex(text,'#000',glow,w,h,font);m.emissiveIntensity=1.4}MC.set(k,m);return m}

/* ----- Sols générés (quartiers, place, routes, terrain) ----- */
function groundTex(kind){
 const S=512,c=canvas(S),x=c.getContext('2d'),r=rng(hash(kind)+7);let e=null;
 const speck=(n,a,sz=3,cols=['0,0,0','255,255,255'])=>{for(let i=0;i<n;i++){x.fillStyle=`rgba(${pick(r,cols)},${a*(.5+r())})`;const s=1+r()*sz;x.fillRect(r()*S,r()*S,s,s)}};
 const tiles=(rowH,wMin,wMax,col,gap,mortar,stagger)=>{x.fillStyle=mortar;x.fillRect(0,0,S,S);
  for(let y=0,row=0;y<S;y+=rowH,row++){let X=stagger?(row%2)*wMin/2:-(r()*wMin|0);while(X<S){const w=wMin+Math.round(r()*(wMax-wMin)/8)*8;x.fillStyle=col();for(const o of[0,-S,S])x.fillRect(X+o+gap,y+gap,w-gap*2,rowH-gap*2);X+=w}}};
 if(kind==='stone'){tiles(64,64,128,()=>`hsl(${34+r()*8},${10+r()*10}%,${66+r()*12}%)`,3,'#9c937f');speck(5000,.05)}
 else if(kind==='pavers'){tiles(64,128,128,()=>`hsl(220,${3+r()*4}%,${56+r()*10}%)`,2,'#6f7176',true);speck(5000,.06);for(let i=0;i<14;i++){x.fillStyle='rgba(0,0,0,.05)';x.beginPath();x.ellipse(r()*S,r()*S,20+r()*40,10+r()*20,r()*3,0,TAU);x.fill()}}
 else if(kind==='brick'){tiles(32,64,64,()=>`hsl(${10+r()*10},${42+r()*12}%,${38+r()*12}%)`,3,'#c9b8a0',true);speck(3000,.06)}
 else if(kind==='moss'){x.fillStyle='#4f7a35';x.fillRect(0,0,S,S);for(let i=0;i<2600;i++){x.fillStyle=`hsla(${80+r()*35},${35+r()*20}%,${22+r()*20}%,.55)`;x.beginPath();x.arc(r()*S,r()*S,2+r()*7,0,TAU);x.fill()}
  for(let i=0;i<160;i++){x.fillStyle=pick(r,['#f4f1e6','#f2d35b','#c9a8ff']);x.beginPath();x.arc(r()*S,r()*S,1.6,0,TAU);x.fill()}}
 else if(kind==='snow'){x.fillStyle='#eef3f7';x.fillRect(0,0,S,S);for(let i=0;i<900;i++){x.fillStyle=`rgba(150,180,210,${.04+r()*.06})`;x.beginPath();x.arc(r()*S,r()*S,4+r()*20,0,TAU);x.fill()}speck(1500,.25,1.5,['255,255,255'])}
 else if(kind==='neon'){x.fillStyle='#1c1424';x.fillRect(0,0,S,S);speck(9000,.08);e=canvas(S);const y=e.getContext('2d');y.fillStyle='#000';y.fillRect(0,0,S,S);
  for(const ctx of[x,y]){ctx.fillStyle='#ff3fa4';for(let i=0;i<S;i+=64){ctx.fillRect(i,0,2,S);ctx.fillRect(0,i,S,2)}}
  for(let i=0;i<10;i++){const X=(r()*8|0)*64+4,Y=(r()*8|0)*64+4;y.fillStyle=x.fillStyle=pick(r,['rgba(56,242,255,.35)','rgba(157,92,255,.35)']);x.fillRect(X,Y,56,56);y.fillRect(X,Y,56,56)}}
 else if(kind==='dream'){const g=x.createLinearGradient(0,0,S,S);g.addColorStop(0,'#d9d2ff');g.addColorStop(.5,'#c7f2ee');g.addColorStop(1,'#ffd6f0');x.fillStyle=g;x.fillRect(0,0,S,S);
  e=canvas(S);const y=e.getContext('2d');y.fillStyle='#000';y.fillRect(0,0,S,S);
  for(let i=0;i<26;i++){const c1=pick(r,['139,92,246','63,208,201','255,122,217']),y0=r()*S,a=10+r()*40,f=.01+r()*.02,ph=r()*6;for(const ctx of[x,y]){ctx.strokeStyle=`rgba(${c1},${ctx===x?.25:.5})`;ctx.lineWidth=1+r()*2;ctx.beginPath();for(let X=0;X<=S;X+=8){const Y=y0+Math.sin(X*f+ph)*a;X?ctx.lineTo(X,Y):ctx.moveTo(X,Y)}ctx.stroke()}}}
 return{c,e}}
function groundMat(kind,rep){
 const k='gm'+kind+rep;let m=MC.get(k);if(m)return m;
 const{c,e}=groundTex(kind);
 m=new THREE.MeshStandardMaterial({map:ctex(c,[rep,rep]),roughness:{snow:.95,neon:.45,dream:.35,stone:.9,pavers:.85,brick:.9,moss:1}[kind]??.9});
 if(e){m.emissive=new THREE.Color(0xffffff);m.emissiveMap=ctex(e,[rep,rep]);m.emissiveIntensity=kind==='neon'?1:.35}
 m.polygonOffset=true;m.polygonOffsetFactor=-2;m.polygonOffsetUnits=-2;MC.set(k,m);return m}
function roadMat(kind){
 const k='road'+kind;let m=MC.get(k);if(m)return m;
 const c=canvas(128,512),x=c.getContext('2d'),r=rng(31);
 if(kind==='side'){x.fillStyle='#a9a7a2';x.fillRect(0,0,128,512);x.fillStyle='rgba(0,0,0,.18)';for(let y=0;y<512;y+=32)x.fillRect(0,y,128,1.5);for(let i=0;i<1500;i++){x.fillStyle=`rgba(0,0,0,${r()*.06})`;x.fillRect(r()*128,r()*512,2,2)}}
 else{x.fillStyle='#3b3c40';x.fillRect(0,0,128,512);for(let i=0;i<5000;i++){const v=r()<.5?0:255;x.fillStyle=`rgba(${v},${v},${v},${r()*.07})`;x.fillRect(r()*128,r()*512,2,2)}
  x.fillStyle='rgba(240,240,235,.9)';x.fillRect(5,0,4,512);x.fillRect(119,0,4,512);if(kind!=='drive')for(let y=0;y<512;y+=128)x.fillRect(62,y,4,70)}
 m=new THREE.MeshStandardMaterial({map:ctex(c,[1,1]),roughness:kind==='side'?.9:.75,polygonOffset:true,polygonOffsetFactor:kind==='side'?-3:kind==='drive'?-4:-5,polygonOffsetUnits:kind==='side'?-3:-5});
 MC.set(k,m);return m}
function detailTex(){const S=256,c=canvas(S),x=c.getContext('2d'),r=rng(5);x.fillStyle='#e4e4e4';x.fillRect(0,0,S,S);
 for(let i=0;i<7000;i++){const v=r()<.5?90:255;x.fillStyle=`rgba(${v},${v},${v},${r()*.12})`;x.fillRect(r()*S,r()*S,1+r()*2,1+r()*4)}return ctex(c,[1,1])}

/* ----- PP (photo de profil) et étiquettes ----- */
const PPI=new Map();
const ppSrc=m=>state.pp[m.id]||m.avatar||'';
function ppLoad(src,cb){
 if(!src)return cb(null);let e=PPI.get(src);
 if(!e){const im=new Image();e={im,ok:false,fail:false,cbs:[]};PPI.set(src,e);if(!src.startsWith('data:'))im.crossOrigin='anonymous';
  im.onload=()=>{e.ok=true;e.cbs.splice(0).forEach(f=>f(im))};im.onerror=()=>{e.fail=true;e.cbs.splice(0).forEach(f=>f(null))};im.src=src}
 if(e.ok)return cb(e.im);if(e.fail)return cb(null);e.cbs.push(cb)}
function drawPP(x,m,cx,cy,r,img){
 x.save();x.beginPath();x.arc(cx,cy,r,0,TAU);x.closePath();x.clip();
 if(img)x.drawImage(img,cx-r,cy-r,r*2,r*2);
 else{const g=x.createLinearGradient(cx-r,cy-r,cx+r,cy+r);g.addColorStop(0,TH[themeOf(m)].acc);g.addColorStop(1,'#1a1626');x.fillStyle=g;x.fillRect(cx-r,cy-r,r*2,r*2);
  x.fillStyle='#fff';x.font=`700 ${Math.round(r*.85)}px Inter, sans-serif`;x.textAlign='center';x.textBaseline='middle';x.fillText(initials(m.name),cx,cy+r*.06)}
 x.restore()}
function ppHTML(m,size=36){const s=ppSrc(m),acc=TH[themeOf(m)].acc;
 return`<span class="pp${isPrem(m)?' prem':''}" style="width:${size}px;height:${size}px;background:linear-gradient(135deg,${acc},#1a1626)">${s?`<img src="${esc(s)}" alt="">`:`<b style="font-size:${Math.round(size*.4)}px">${esc(initials(m.name))}</b>`}</span>`}
function rrect(x,X,Y,w,h,r){x.beginPath();x.moveTo(X+r,Y);x.arcTo(X+w,Y,X+w,Y+h,r);x.arcTo(X+w,Y+h,X,Y+h,r);x.arcTo(X,Y+h,X,Y,r);x.arcTo(X,Y,X+w,Y,r);x.closePath()}
/* Étiquette au-dessus d'un membre : PP + pseudo + rôle ou fonction + badge Onirique */
function makeTag(m){
 const role=roleOf(m),prem=isPrem(m),sub=m.gov||role.name,H=150,P=150;
 const c=canvas(8,8),x=c.getContext('2d');x.font='700 52px Inter, sans-serif';const w1=x.measureText(m.name+(prem?'  ✦':'')).width;x.font='500 34px Inter, sans-serif';const w2=x.measureText(sub).width;
 const w=Math.ceil(P+Math.max(w1,w2)+40);c.width=w;c.height=H;
 const tex=ctex(c);tex.minFilter=THREE.LinearFilter;
 const draw=img=>{x.clearRect(0,0,w,H);x.fillStyle='rgba(16,13,24,.8)';rrect(x,0,10,w,H-20,(H-20)/2);x.fill();
  if(prem){const g=x.createLinearGradient(0,0,w,0);g.addColorStop(0,'#f5d36b');g.addColorStop(.5,'#c4b5fd');g.addColorStop(1,'#f5d36b');x.strokeStyle=g;x.lineWidth=5;rrect(x,2.5,12.5,w-5,H-25,(H-25)/2);x.stroke()}
  x.fillStyle=prem?'#f5d36b':role.color;x.beginPath();x.arc(75,75,61,0,TAU);x.fill();drawPP(x,m,75,75,55,img);
  x.textBaseline='middle';x.font='700 52px Inter, sans-serif';x.fillStyle='#fff';x.fillText(m.name,P,56);
  if(prem){const nw=x.measureText(m.name).width;x.fillStyle='#f5d36b';x.fillText('✦',P+nw+14,56)}
  x.font='500 34px Inter, sans-serif';x.fillStyle=m.gov?'#ffd98a':role.color;x.fillText(sub,P,104);tex.needsUpdate=true};
 draw(null);ppLoad(ppSrc(m),img=>{if(img)draw(img)});
 const s=new THREE.Sprite(new THREE.SpriteMaterial({map:tex,transparent:true,depthWrite:false,fog:false}));s.scale.set(w/H*.95,.95,1);s.renderOrder=5;s.userData.tag=true;return s}
function label(text,color,big){
 const f=`600 ${big?60:44}px Inter, system-ui, sans-serif`,c=canvas(8,8),x=c.getContext('2d');x.font=f;
 const H=big?92:72,w=Math.ceil(x.measureText(text).width)+(color?74:52);c.width=w;c.height=H;x.font=f;
 x.fillStyle='rgba(16,13,24,.78)';rrect(x,0,0,w,H,H/2);x.fill();
 if(color){x.fillStyle=color;x.beginPath();x.arc(32,H/2,11,0,TAU);x.fill()}
 x.fillStyle='#fff';x.textBaseline='middle';x.fillText(text,color?52:26,H/2+2);
 const t=ctex(c);t.minFilter=THREE.LinearFilter;
 const s=new THREE.Sprite(new THREE.SpriteMaterial({map:t,transparent:true,depthWrite:false,fog:false}));const sc=big?2.8:.7;s.scale.set(w/H*sc,sc,1);s.renderOrder=5;s.userData.tag=!big;return s}

/* ----- Fusion des maillages statiques : un maillage par matériau ----- */
function bake(root){
 root.updateMatrixWorld(true);
 const inv=new THREE.Matrix4().copy(root.matrixWorld).invert(),buckets=new Map(),rm=[],m4=new THREE.Matrix4();
 const walk=o=>{if(o.userData.keep)return;
  if(o.isMesh&&!o.isInstancedMesh&&!Array.isArray(o.material)&&!o.material.transparent&&o.geometry.attributes.position){
   let g=o.geometry.index?o.geometry.toNonIndexed():o.geometry.clone();
   for(const k of Object.keys(g.attributes))if(k!=='position'&&k!=='normal'&&k!=='uv')g.deleteAttribute(k);
   if(!g.attributes.uv)g.setAttribute('uv',new THREE.BufferAttribute(new Float32Array(g.attributes.position.count*2),2));
   if(!g.attributes.normal)g.computeVertexNormals();
   g.applyMatrix4(m4.multiplyMatrices(inv,o.matrixWorld));
   const key=o.material.uuid+(o.castShadow?'s':'n');let b=buckets.get(key);if(!b){b={mat:o.material,cs:o.castShadow,gs:[]};buckets.set(key,b)}b.gs.push(g);rm.push(o)}
  for(const c of[...o.children])walk(c)};
 walk(root);
 for(const o of rm)if(o.parent)o.parent.remove(o);
 for(const b of buckets.values()){const geo=THREE.BufferGeometryUtils.mergeBufferGeometries(b.gs,false);b.gs.forEach(g=>g.dispose());if(!geo)continue;
  const mesh=new THREE.Mesh(geo,b.mat);mesh.castShadow=b.cs;mesh.receiveShadow=true;mesh.userData.baked=true;root.add(mesh)}
 return root}
/* Variante pour les objets animés : ne fusionne que les enfants directs d'un groupe */
function bakeShallow(grp){
 const buckets=new Map();
 for(const o of grp.children){if(!o.isMesh||o.userData.keep||Array.isArray(o.material)||o.material.transparent||o.children.length)continue;
  const key=o.material.uuid+(o.castShadow?1:0);let b=buckets.get(key);if(!b){b={mat:o.material,cs:o.castShadow,objs:[]};buckets.set(key,b)}b.objs.push(o)}
 for(const b of buckets.values()){if(b.objs.length<2)continue;
  const gs=b.objs.map(o=>{o.updateMatrix();let g=o.geometry.index?o.geometry.toNonIndexed():o.geometry.clone();for(const k of Object.keys(g.attributes))if(k!=='position'&&k!=='normal'&&k!=='uv')g.deleteAttribute(k);
   if(!g.attributes.uv)g.setAttribute('uv',new THREE.BufferAttribute(new Float32Array(g.attributes.position.count*2),2));g.applyMatrix4(o.matrix);return g});
  const geo=THREE.BufferGeometryUtils.mergeBufferGeometries(gs,false);gs.forEach(g=>g.dispose());if(!geo)continue;
  b.objs.forEach(o=>grp.remove(o));const m=new THREE.Mesh(geo,b.mat);m.castShadow=b.cs;m.receiveShadow=true;m.userData.baked=true;grp.add(m)}}
function disposeTree(o){o.traverse(c=>{if(c.userData.baked&&c.geometry)c.geometry.dispose()})}
