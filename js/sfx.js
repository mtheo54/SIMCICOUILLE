/* sfx.js — tous les sons du jeu, synthétisés (aucun fichier audio) :
   moteur (train d'impulsions d'allumage joué en boucle, vitesse de lecture = régime), turbo, pneus, vent,
   chocs, klaxon, sirène, coups de feu, coups de couteau / batte, alarme de banque, caisse enregistreuse.
   Le contexte audio s'ouvre au premier clic ou à la première touche (règle des navigateurs). */
export const SFX={vol:.7,ctx:null};
let AC=null,master=null,noiseBuf=null;
export function audioCtx(){if(AC)return AC;try{AC=new (window.AudioContext||window.webkitAudioContext)()}catch(e){return null}
 master=AC.createGain();master.gain.value=SFX.vol;const comp=AC.createDynamicsCompressor();comp.threshold.value=-14;comp.ratio.value=4;master.connect(comp).connect(AC.destination);
 noiseBuf=AC.createBuffer(1,AC.sampleRate*2,AC.sampleRate);const d=noiseBuf.getChannelData(0);for(let i=0;i<d.length;i++)d[i]=Math.random()*2-1;SFX.ctx=AC;return AC}
export function unlockAudio(){const a=audioCtx();if(a&&a.state==='suspended')a.resume()}
for(const ev of ['pointerdown','keydown','touchstart'])addEventListener(ev,unlockAudio,{passive:true});
export function setVolume(v){SFX.vol=v;if(master)master.gain.value=v}
const ok=()=>AC&&AC.state==='running';

/* ----- moteur ----- */
// un cycle « d'allumage » : impulsion amortie + bruit, 24 cycles légèrement différents (grondement irrégulier) ; f0 = 50 Hz
function engineBuffer(kind){const sr=AC.sampleRate,f0=50,N=24,len=Math.round(sr/f0)*N,b=AC.createBuffer(1,len,sr),d=b.getChannelData(0);let seed=kind.length*99;const rnd=()=>{seed=(seed*16807)%2147483647;return seed/2147483647};
 const per=Math.round(sr/f0);for(let k=0;k<N;k++){const amp=.75+rnd()*.5,tau=kind==='d'?.0045:kind==='big'?.0035:.0025,h2=kind==='d'?.6:.35;
  for(let i=0;i<per;i++){const t=i/sr,e=Math.exp(-t/tau);d[k*per+i]=amp*e*(Math.sin(2*Math.PI*f0*3*t)+h2*Math.sin(2*Math.PI*f0*7.1*t))+(rnd()*2-1)*e*(kind==='d'?.7:.35)+.15*Math.sin(2*Math.PI*f0*t)}}
 let m=0;for(const v of d)m=Math.max(m,Math.abs(v));for(let i=0;i<d.length;i++)d[i]/=m;return b}
const bufs={};
export class EngineSound{
 constructor(info){this.info=info;this.on=false}
 start(){if(!audioCtx()||this.on)return;const I=this.info,k=I.ev?'ev':I.diesel?'d':I.cyl>=8?'big':'n';this.on=true;
  const g=this.out=AC.createGain();g.gain.value=0;g.connect(master);
  if(I.ev){const o1=AC.createOscillator(),o2=AC.createOscillator(),g2=AC.createGain();o1.type='sine';o2.type='triangle';g2.gain.value=.25;o1.connect(g);o2.connect(g2).connect(g);o1.start();o2.start();this.o1=o1;this.o2=o2}
  else{const src=AC.createBufferSource();src.buffer=bufs[k]||(bufs[k]=engineBuffer(k));src.loop=true;const lp=AC.createBiquadFilter();lp.type='lowpass';lp.Q.value=1.2;
   const sh=AC.createWaveShaper(),cv=new Float32Array(256);for(let i=0;i<256;i++){const x=i/128-1;cv[i]=Math.tanh(x*2.2)}sh.curve=cv;src.connect(sh).connect(lp).connect(g);src.start();this.src=src;this.lp=lp;
   // sifflement de turbo
   if(I.turbo){const t=AC.createOscillator(),tg=AC.createGain();t.type='sine';tg.gain.value=0;t.connect(tg).connect(g);t.start();this.tb=t;this.tg=tg}}
  // pneus (crissement) et vent
  const ns=AC.createBufferSource();ns.buffer=noiseBuf;ns.loop=true;const bp=AC.createBiquadFilter();bp.type='bandpass';bp.frequency.value=2100;bp.Q.value=4;const ng=AC.createGain();ng.gain.value=0;ns.connect(bp).connect(ng).connect(master);ns.start();
  const wn=AC.createBufferSource();wn.buffer=noiseBuf;wn.loop=true;wn.playbackRate.value=.7;const wf=AC.createBiquadFilter();wf.type='lowpass';wf.frequency.value=600;const wg=AC.createGain();wg.gain.value=0;wn.connect(wf).connect(wg).connect(master);wn.start();
  this.ng=ng;this.wg=wg;this.nodes=[ns,wn,this.src,this.o1,this.o2,this.tb].filter(Boolean)}
 update(st){if(!ok())return;if(!this.on)this.start();if(!this.on)return;const t=AC.currentTime,I=this.info,spd=Math.hypot(st.vx,st.vz),thr=st.thr,dead=st.dead;
  if(I.ev){const f=70+spd*16;this.o1.frequency.setTargetAtTime(f*2,t,.05);this.o2.frequency.setTargetAtTime(f*3.02,t,.05);this.out.gain.setTargetAtTime(dead?0:.05+thr*.12+Math.min(.08,spd*.003),t,.06)}
  else{const fire=st.rpm/60*I.cyl/2;this.src.playbackRate.setTargetAtTime(Math.max(.3,fire/50),t,.025);this.lp.frequency.setTargetAtTime(500+thr*2600+st.rpm*.25,t,.04);
   this.out.gain.setTargetAtTime(dead?0:(.18+thr*.32)*(I.mass>5000?1.15:1)*(st.idleOnly?.6:1),t,.05);if(this.tb){this.tb.frequency.setTargetAtTime(1800+st.rpm*.5,t,.05);this.tg.gain.setTargetAtTime(thr*.025*Math.min(1,st.rpm/4000),t,.08)}}
  this.ng.gain.setTargetAtTime(st.air?0:Math.min(.35,Math.max(0,st.slip-2.5)*.06),t,.05);this.wg.gain.setTargetAtTime(Math.min(.25,spd*spd*.00012),t,.15)}
 stop(){if(!this.on)return;this.on=false;const t=AC.currentTime;this.out.gain.setTargetAtTime(0,t,.05);this.ng.gain.setTargetAtTime(0,t,.05);this.wg.gain.setTargetAtTime(0,t,.05);const n=this.nodes;setTimeout(()=>n.forEach(x=>{try{x.stop()}catch(e){}}),400)}}

/* ----- pack de sons réels (optionnel) -----
   Si assets/sfx/index.json existe ({"gunshot_pistol":["pistol1.mp3","pistol2.mp3"], "crash":"crash.ogg", …}),
   les fichiers listés remplacent les sons synthétisés correspondants (variante tirée au hasard). Voir assets/sfx/LISEZMOI.md. */
const PACK={map:{},raw:{},buf:{},on:false};
export async function loadSoundPack(){try{const r=await fetch('assets/sfx/index.json');if(!r.ok)return;const j=await r.json();PACK.map=j;PACK.on=true;
 for(const v of Object.values(j))for(const f of [].concat(v))fetch('assets/sfx/'+f).then(r=>r.ok?r.arrayBuffer():null).then(a=>{if(a)PACK.raw[f]=a}).catch(()=>{})}catch(e){}}
function decode(f){if(PACK.buf[f]||!PACK.raw[f]||!AC)return;const a=PACK.raw[f];PACK.raw[f]=null;PACK.buf[f]='…';AC.decodeAudioData(a).then(d=>PACK.buf[f]=d).catch(()=>{PACK.buf[f]=null})}
function sample(name,vol=1,rate=1){if(!PACK.on||!ok())return false;const L=PACK.map[name];if(!L)return false;const arr=[].concat(L);arr.forEach(decode);const f=arr[Math.floor(Math.random()*arr.length)],b=PACK.buf[f];if(!b||b==='…')return false;
 const s=AC.createBufferSource();s.buffer=b;s.playbackRate.value=rate*(.94+Math.random()*.12);const g=AC.createGain();g.gain.value=vol;s.connect(g).connect(master);s.start();return true}
export const hasSample=n=>PACK.on&&!!PACK.map[n];

/* ----- sons ponctuels ----- */
function burst(dur,f,q,gain,type='bandpass',rate=1,att=.002){if(!ok())return;const t=AC.currentTime,s=AC.createBufferSource();s.buffer=noiseBuf;s.playbackRate.value=rate;const fl=AC.createBiquadFilter();fl.type=type;fl.frequency.value=f;fl.Q.value=q;
 const g=AC.createGain();g.gain.setValueAtTime(0,t);g.gain.linearRampToValueAtTime(gain,t+att);g.gain.exponentialRampToValueAtTime(.001,t+dur);s.connect(fl).connect(g).connect(master);s.start(t,Math.random());s.stop(t+dur+.05)}
function tone(f,dur,gain,type='square',f2=null,del=0){if(!ok())return;const t=AC.currentTime+del,o=AC.createOscillator(),g=AC.createGain();o.type=type;o.frequency.setValueAtTime(f,t);if(f2)o.frequency.exponentialRampToValueAtTime(f2,t+dur);
 g.gain.setValueAtTime(gain,t);g.gain.exponentialRampToValueAtTime(.001,t+dur);o.connect(g).connect(master);o.start(t);o.stop(t+dur+.02)}
export function crash(v){if(sample(v>12?'crash_big':'crash',Math.min(1,.4+v/20))||sample('crash',Math.min(1,.4+v/20)))return;const k=Math.min(1,v/20);burst(.35+k*.5,700,.7,.5+k*.6,'lowpass');burst(.25,2500,2,.2*k);for(let i=0;i<3;i++)tone(180+Math.random()*500,.2+k*.4,.06*k,'square',90+Math.random()*120)}
export function thud(){if(sample('thud'))return;burst(.25,300,.8,.6,'lowpass')}
export function gunshot(k=1,dist=0){const a=1/(1+dist/25);if(sample(k>=1.5?'gunshot_shotgun':k<1?'gunshot_smg':'gunshot_pistol',a))return;if(k>=1.5){burst(.5,1200,.5,1.4*a,'lowpass',.8,.001);burst(1.1,260,.5,.8*a,'lowpass',.5);tone(90,.2,.4*a,'triangle',40)}
 else if(k<1){burst(.12,2600,.7,.7*a,'lowpass',1.3,.001);burst(.3,500,.5,.3*a,'lowpass',.7);tone(170,.06,.18*a,'triangle',70)}
 else{burst(.28,1800,.6,1.1*a,'lowpass',1,.001);burst(.6,400,.5,.5*a,'lowpass',.6);tone(140,.12,.3*a,'triangle',50)}}
export function gunClick(){if(sample('gun_empty'))return;tone(2400,.03,.12,'square');burst(.05,3000,4,.2,'bandpass',1,.001)}
export function reloadSnd(d=1.2){if(sample('reload'))return;burst(.06,2200,3,.35,'bandpass',1,.001);tone(900,.05,.08,'square',600,.05);setTimeout(()=>{burst(.07,1800,3,.4,'bandpass',1,.001);tone(1300,.05,.1,'square',800)},d*700)}
export function hitMark(){if(sample('hitmarker',.6))return;tone(1900,.05,.08,'square');tone(2500,.04,.06,'square',null,.03)}
export function ricochet(){if(sample('ricochet',.5))return;tone(2600+Math.random()*1500,.25,.05,'sine',900)}
export function bodyFall(){if(sample('bodyfall'))return;burst(.3,220,.7,.55,'lowpass');burst(.15,600,1,.2,'lowpass',.8)}
export function doorSnd(){if(sample('door'))return;burst(.35,500,1.5,.35,'bandpass',.6,.02);tone(120,.2,.12,'sine',80,.18);burst(.12,300,.8,.5,'lowpass',1,.001)}
export function stepSnd(k=1){if(sample('footstep',.35*k))return;burst(.07,k>1?900:600,1,.08*k,'lowpass',1.4,.002)}
export function ding(){if(sample('ding'))return;tone(1318,.5,.15,'sine');tone(1760,.7,.12,'sine',null,.12)}
export function swing(){if(sample('swing'))return;burst(.18,1400,1.5,.25,'bandpass',1.6,.06)}
export function hitFlesh(){if(sample('punch'))return;burst(.12,500,1,.5,'lowpass');tone(110,.08,.2,'sine',70)}
export function cashSound(){if(sample('cash'))return;tone(1568,.12,.12,'square');tone(2093,.25,.12,'square',null,.09);burst(.12,4000,3,.15,'bandpass',1,.001)}
export function pickup(v=1){if(sample('pickup',v))return;tone(880,.08,.1*v,'triangle');tone(1320,.12,.1*v,'triangle',null,.07)}
export function horn(on){if(!audioCtx())return;if(on&&!horn.o){const g=AC.createGain();g.gain.value=.16;const a=AC.createOscillator(),b=AC.createOscillator();a.type=b.type='square';a.frequency.value=420;b.frequency.value=528;
  const lp=AC.createBiquadFilter();lp.frequency.value=1800;a.connect(lp);b.connect(lp);lp.connect(g).connect(master);a.start();b.start();horn.o=[a,b,g]}
 else if(!on&&horn.o){const [a,b,g]=horn.o;g.gain.setTargetAtTime(0,AC.currentTime,.02);setTimeout(()=>{a.stop();b.stop()},100);horn.o=null}}
let sir=null;export function siren(on){if(!audioCtx())return;if(on&&!sir){const o=AC.createOscillator(),l=AC.createOscillator(),lg=AC.createGain(),g=AC.createGain();o.type='sawtooth';o.frequency.value=900;l.frequency.value=.6;lg.gain.value=300;
  l.connect(lg).connect(o.frequency);const f=AC.createBiquadFilter();f.frequency.value=2000;g.gain.value=.05;o.connect(f).connect(g).connect(master);o.start();l.start();sir={o,l,g}}
 else if(!on&&sir){sir.g.gain.setTargetAtTime(0,AC.currentTime,.05);const s=sir;setTimeout(()=>{s.o.stop();s.l.stop()},200);sir=null}}
export function sirenLevel(v){if(sir)sir.g.gain.setTargetAtTime(.012+.06*v,AC.currentTime,.1)}
let alarmN=null;export function alarm(on){if(!audioCtx())return;if(on&&!alarmN){const o=AC.createOscillator(),g=AC.createGain(),l=AC.createOscillator(),lg=AC.createGain();o.type='square';o.frequency.value=1200;l.type='square';l.frequency.value=3;lg.gain.value=.04;g.gain.value=.04;
  l.connect(lg).connect(g.gain);o.connect(g).connect(master);o.start();l.start();alarmN={o,l,g}}else if(!on&&alarmN){alarmN.o.stop();alarmN.l.stop();alarmN=null}}
export function beep(){if(sample('beep',.6))return;tone(1000,.08,.08,'sine')}

/* ----- météo : pluie continue (bruit filtré) et tonnerre ----- */
let rainN=null;
export function rainSnd(v){if(!audioCtx()||!ok())return;if(!rainN){if(v<.01)return;const s=AC.createBufferSource();s.buffer=noiseBuf;s.loop=true;const hp=AC.createBiquadFilter();hp.type='highpass';hp.frequency.value=700;const lp=AC.createBiquadFilter();lp.type='lowpass';lp.frequency.value=5200;
  const g=AC.createGain();g.gain.value=0;s.connect(hp).connect(lp).connect(g).connect(master);s.start();rainN={s,g,lp,hp}}
 if(!rainN.real&&PACK.on&&PACK.map.rain_loop){const f=[].concat(PACK.map.rain_loop)[0];decode(f);const b=PACK.buf[f];if(b&&b!=='…'){rainN.real=true;try{rainN.s.stop()}catch(e){}const s2=AC.createBufferSource();s2.buffer=b;s2.loop=true;s2.connect(rainN.lp);s2.start();rainN.s=s2}}
 rainN.g.gain.setTargetAtTime(v*.16,AC.currentTime,.4)}
export function rainMuffle(on){if(rainN)rainN.lp.frequency.setTargetAtTime(on?900:5200,AC.currentTime,.2)}
export function thunder(d=.5){if(sample('thunder',1-d*.6))return;const del=d*2.5;setTimeout(()=>{burst(3.2,90+Math.random()*60,.7,.9*(1-d*.6),'lowpass',.6,.05);burst(1.2,400,.8,.35*(1-d*.7),'lowpass',.9,.01)},del*1000)}
