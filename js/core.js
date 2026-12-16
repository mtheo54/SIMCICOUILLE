'use strict';
/* =====================================================================
   Ville du serveur — core.js
   Utilitaires, constantes du monde, thèmes de quartier, catalogue des
   bâtiments, garde-robe du créateur de perso, données d'exemple, état.
   Tous les fichiers js/ partagent la même portée globale (scripts classiques).
   ===================================================================== */

const $=s=>document.querySelector(s);
const esc=s=>String(s).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const hash=s=>{let h=2166136261;for(const ch of String(s)){h^=ch.charCodeAt(0);h=Math.imul(h,16777619)}return h>>>0};
const rng=seed=>{let a=seed>>>0;return()=>{a=a+0x6D2B79F5|0;let t=Math.imul(a^a>>>15,1|a);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296}};
const hex=n=>'#'+(n>>>0).toString(16).padStart(6,'0');
const lin=h=>new THREE.Color(h).convertSRGBToLinear();
const clamp=(v,a,b)=>Math.max(a,Math.min(b,v));
const smooth=(a,b,v)=>{const t=clamp((v-a)/(b-a),0,1);return t*t*(3-2*t)};
const lerp=(a,b,t)=>a+(b-a)*t;
const TAU=Math.PI*2;
const angDiff=(a,b)=>Math.atan2(Math.sin(a-b),Math.cos(a-b));
const pick=(r,a)=>a[Math.floor(r()*a.length)];
const polar=(a,d)=>[Math.cos(a)*d,Math.sin(a)*d];
function vn(x,y){const xi=Math.floor(x),yi=Math.floor(y),xf=x-xi,yf=y-yi;const h=(a,b)=>{let n=Math.imul(a,374761393)+Math.imul(b,668265263)|0;n=Math.imul(n^n>>>13,1274126177);return((n^n>>>16)>>>0)/4294967296};const u=xf*xf*(3-2*xf),v=yf*yf*(3-2*yf);return(h(xi,yi)*(1-u)+h(xi+1,yi)*u)*(1-v)+(h(xi,yi+1)*(1-u)+h(xi+1,yi+1)*u)*v}
function fbm(x,y,o=4){let s=0,a=.5,f=1,t=0;for(let i=0;i<o;i++){s+=a*vn(x*f+i*17.3,y*f-i*9.1);t+=a;a*=.5;f*=2.02}return s/t}
const initials=n=>String(n).replace(/[^\p{L}\p{N} ]/gu,' ').trim().split(/\s+/).map(w=>w[0]).join('').slice(0,2).toUpperCase()||'?';

/* ===== Monde ===== */
const WL=0;            // niveau de la mer, du lac et de la rivière
const CITY_H=6;        // altitude du plateau de la ville
const PR=38;           // rayon de la Grande Place
const RING=PR+10;      // rayon de la rocade autour de la place
const ROADW=8;         // largeur des routes
const W=760;           // demi-taille du terrain
const MOBILE=matchMedia("(pointer:coarse)").matches||/Android|iPhone|iPad|Mobile/i.test(navigator.userAgent); // téléphone ou tablette
const SEG=MOBILE?210:300; // finesse du maillage du terrain (allégée sur mobile)
const A_LAKE=-2.3,A_MNT=-1.15,A_ST=.85,A_AIR=A_ST+TAU/6; // angles : lac, montagnes, gare, aéroport
const AVN=6;           // nombre d'avenues
const avA=i=>A_ST+i*TAU/AVN;
const PLOT_R=[14,19,24];   // rayon d'un quartier selon role.radius (1..3)
const PRISON_R=20;

/* ===== Thèmes de quartier ===== */
const TH={
 digicore:{id:'digicore',label:'Digicore',acc:'#e0218a',gtex:'neon',line:0xff3fa4,
  sky:{top:0x060218,hor:0x7a1d63,sun:0xff8fd0,elev:10,az:210,int:.6,night:1,cloud:.35,fog:0x3a1850,fogN:90,fogF:900,exp:1.25,hs:0x8a4dbf,hg:0x1a0d24,hi:.7,aurora:0},
  wall:0x2b2236,roof:0x17121f,trim:0x3a3046,glass:0x2a2140,lit:'#ff6ac1',neon:[0xff3fa4,0x38f2ff,0xb6ff3b,0x9d5cff],leaf:[0x38f2ff,0xff3fa4,0x9d5cff],part:'pixel',mon:'Enceinte géante',
  audio:{drone:[220,277.18,329.63,415.3],wave:'triangle',filt:900,wind:.04,tex:'glitch'}},
 foret:{id:'foret',label:'Forêt',acc:'#2f7d32',gtex:'moss',line:0xe8f0c8,
  sky:{top:0x2a69c0,hor:0xc4dfee,sun:0xfff0d0,elev:45,az:135,int:2.8,night:0,cloud:.5,fog:0xb7d0dc,fogN:220,fogF:1600,exp:1,hs:0xcde4ff,hg:0x3c4a2a,hi:.75,aurora:0},
  wall:0x8a5a3b,roof:0x3e4a35,trim:0xe8dcc0,glass:0x445a66,lit:'#ffd38a',neon:[0xffd27a],leaf:[0x3f7d3a,0x4f8a3a,0x2f6a30],part:'leaf',mon:'Arbre ancien',
  audio:{drone:[196,246.94,293.66,392],wave:'sine',filt:1300,wind:.11,tex:'birds'}},
 metropole:{id:'metropole',label:'Métropole',acc:'#cf5a26',gtex:'pavers',line:0xffffff,
  sky:{top:0x15254a,hor:0xf08a4b,sun:0xff9a52,elev:5,az:250,int:1.6,night:.45,cloud:.4,fog:0x8a6e78,fogN:150,fogF:1200,exp:1.1,hs:0xffc09a,hg:0x2a2a33,hi:.6,aurora:0},
  wall:0xc9c4bc,roof:0x3a3d44,trim:0x9aa0a8,glass:0x6d8fb0,lit:'#ffd9a0',neon:[0xffb15a],leaf:[0x4f7a3a,0x6a8a40],part:'none',mon:'Flèche',
  audio:{drone:[174.61,220,261.63,329.63],wave:'triangle',filt:650,wind:.07,tex:'city'}},
 lofi:{id:'lofi',label:'Lo-fi',acc:'#c4532c',gtex:'brick',line:0xffe2c0,
  sky:{top:0x5a6fae,hor:0xffb878,sun:0xffb36b,elev:12,az:240,int:2,night:.2,cloud:.55,fog:0xe9b48f,fogN:160,fogF:1200,exp:1.05,hs:0xffd2a6,hg:0x4a3628,hi:.7,aurora:0},
  wall:0xa04a35,roof:0x5a2e25,trim:0xe2c8a0,glass:0x4a5a66,lit:'#ffc27a',neon:[0xffc27a],leaf:[0xd9772e,0xe0a43a,0xb5523b],part:'dust',mon:'Château d’eau',
  audio:{drone:[146.83,185,220,277.18],wave:'sine',filt:700,wind:.05,tex:'vinyl'}},
 givre:{id:'givre',label:'Givre',acc:'#2f78b8',gtex:'snow',line:0x7fb6e0,
  sky:{top:0x86a7c8,hor:0xe9eff4,sun:0xf2f6ff,elev:22,az:160,int:1.9,night:0,cloud:.85,fog:0xdbe5ee,fogN:120,fogF:900,exp:1.05,hs:0xe9f2ff,hg:0x8aa0b4,hi:.9,aurora:0},
  wall:0xe2e6ea,roof:0xf4f7fa,trim:0x7f99b0,glass:0x8fb8d8,lit:'#ffe7b0',neon:[0x9fe8e0],leaf:[0x2f5a46,0x3a6650],part:'snow',mon:'Grand cristal',
  audio:{drone:[261.63,329.63,392,493.88],wave:'sine',filt:1800,wind:.12,tex:'snow'}},
 onirique:{id:'onirique',label:'Onirique',prem:true,acc:'#8b5cf6',gtex:'dream',line:0xc4b5fd,
  sky:{top:0x0b0630,hor:0x3a8fb0,sun:0xffc6f0,elev:9,az:200,int:.9,night:.8,cloud:.25,fog:0x2a2560,fogN:110,fogF:1000,exp:1.2,hs:0x9f8bff,hg:0x1a1440,hi:.85,aurora:1},
  wall:0xeae6ff,roof:0x2b2455,trim:0xbfb3ff,glass:0x6a5acd,lit:'#c4b5fd',neon:[0x8b5cf6,0x3fd0c9,0xff7ad9],leaf:[0xb8a6ff,0x7ef2e0,0xff9ad9],part:'spark',mon:'Portail des rêves',
  audio:{drone:[233.08,293.66,349.23,440],wave:'sine',filt:1600,wind:.05,tex:'chimes'}}
};
const PLAZA={id:'plaza',label:'Grande Place',acc:'#3a6fb0',gtex:'stone',line:0xffffff,
 sky:{top:0x3b78c8,hor:0xcfe2ee,sun:0xfff3dc,elev:48,az:150,int:2.8,night:0,cloud:.45,fog:0xbcd2df,fogN:240,fogF:1800,exp:1,hs:0xd4e8ff,hg:0x4a5038,hi:.75,aurora:0},
 wall:0xe8e2d6,roof:0x6b4a3a,trim:0xffffff,glass:0x6d8fb0,lit:'#ffe3b0',neon:[0xffe3b0],leaf:[0x3f7d3a,0x5a8f3c],part:'none',mon:'',
 audio:{drone:[196,261.63,329.63,392],wave:'sine',filt:1000,wind:.08,tex:'birds'}};
const NATURE={...PLAZA,id:'nature',label:'Campagne',audio:{...PLAZA.audio,wind:.13}};
const PRISON_T={...PLAZA,id:'prison',label:'Prison',gtex:'pavers'};

/* ===== Catalogue des constructions =====
   r = rayon d'emprise au sol · cost = points par niveau · lvl = niveau Discord requis
   prem = réservé aux membres Onirique · deco = ne compte pas dans la limite de bâtiments */
const CAT=[
 {id:'maison',name:'Maison',cat:'Habitat',cost:2,max:3,lvl:1,r:3.6},
 {id:'immeuble',name:'Immeuble',cat:'Habitat',cost:3,max:4,lvl:3,r:3.5},
 {id:'tour',name:'Tour',cat:'Habitat',cost:5,max:4,lvl:8,r:3.5},
 {id:'studio',name:'Studio son',cat:'Culture',cost:3,max:3,lvl:1,r:3.4},
 {id:'cafe',name:'Café',cat:'Culture',cost:2,max:3,lvl:2,r:3.4},
 {id:'scene',name:'Scène de concert',cat:'Culture',cost:6,max:3,lvl:10,r:4.6},
 {id:'eolienne',name:'Éolienne',cat:'Énergie',cost:2,max:3,lvl:2,r:2.2},
 {id:'solaire',name:'Panneaux solaires',cat:'Énergie',cost:1,max:3,lvl:1,r:3.2},
 {id:'arbres',name:'Bosquet',cat:'Nature',cost:1,max:3,lvl:1,r:3},
 {id:'jardin',name:'Jardin',cat:'Nature',cost:1,max:3,lvl:1,r:3.4},
 {id:'bassin',name:'Bassin',cat:'Nature',cost:2,max:2,lvl:4,r:3.3},
 {id:'fontaine',name:'Fontaine',cat:'Nature',cost:2,max:2,lvl:5,r:2.8},
 {id:'banc',name:'Banc',cat:'Décor',cost:1,max:1,lvl:1,r:1.1,deco:true},
 {id:'lampe',name:'Lampadaire',cat:'Décor',cost:1,max:1,lvl:1,r:.5,deco:true},
 {id:'arbre',name:'Arbre',cat:'Décor',cost:1,max:1,lvl:1,r:1.4,deco:true},
 {id:'statue',name:'Statue',cat:'Décor',cost:2,max:1,lvl:3,r:1.3,deco:true},
 {id:'monu',name:'Monument',cat:'Thème',cost:8,max:3,lvl:15,r:4.2,unique:true},
 {id:'holo',name:'Tour hologramme',cat:'Onirique',cost:5,max:3,lvl:1,r:3.5,prem:true},
 {id:'dome',name:'Dôme sonore',cat:'Onirique',cost:5,max:3,lvl:1,r:4.6,prem:true},
 {id:'arche',name:'Arche des rêves',cat:'Onirique',cost:3,max:2,lvl:1,r:2.8,prem:true}
];
const catOf=t=>CAT.find(c=>c.id===t);
const bName=(t,T)=>t==='monu'?(T.mon||'Monument'):catOf(t).name;

/* ===== Garde-robe du créateur de perso ===== */
const LOOK={
 sil:[['f','Féminine'],['m','Masculine'],['n','Neutre']],
 skin:[0xf6d7c3,0xeec1a2,0xe0ac8a,0xd09a74,0xb97f5a,0xa06a46,0x8a5637,0x6e432a,0x56331f,0x3f2617],
 hairC:[0x1b1512,0x3a2418,0x6a4426,0x8a3a1e,0xd9b46a,0xeee6d2,0x9a9a9a,0xff6fb5,0x4a7dff,0x8b5cf6,0x34c38f,0xd63031],
 eyes:[0x4a2e1a,0x8a6a2a,0x4a8a4a,0x3a7ac8,0x8a96a0],
 eyesPrem:[0xb15cff,0x38f2ff],
 cloth:[0xf4f4f2,0x1d1d22,0x3a3f4a,0x6b7a8c,0x2f4a7a,0x3a6fb0,0x7fb6e0,0x2f7d32,0x6b8e23,0xc9b48a,0x8a5a3b,0xb5523b,0xe2661c,0xf2c14e,0xe0218a,0x8b5cf6,0xff9ad9,0x9f1d2c],
 hair:[['rase','Rasé'],['court','Court'],['boucles','Bouclé'],['bob','Carré'],['long','Long'],['queue','Queue-de-cheval'],['chignon','Chignon'],['afro','Afro'],['crete','Crête']],
 top:[['tshirt','T-shirt'],['debardeur','Débardeur'],['sweat','Sweat à capuche'],['chemise','Chemise'],['veste','Veste'],['robe','Robe'],['holo','Veste holo',true]],
 bottom:[['jean','Jean'],['jogging','Jogging'],['short','Short'],['jupe','Jupe']],
 shoes:[['baskets','Baskets'],['bottes','Bottes'],['ville','De ville']],
 beard:[['non','Aucune'],['moustache','Moustache'],['courte','Courte'],['fournie','Fournie']],
 brows:[['fins','Fins'],['normaux','Normaux'],['epais','Épais']],
 acc:[['lunettes','Lunettes'],['soleil','Lunettes de soleil'],['casque','Casque audio'],['bonnet','Bonnet'],['casquette','Casquette'],['chaine','Chaîne'],['couronne','Couronne',true],['aureole','Auréole',true],['ailes','Ailes néon',true]]
};
const PREM_ITEMS=new Set(['holo','couronne','aureole','ailes']);
const HEAD_ACC=new Set(['bonnet','casquette','couronne']); // un seul couvre-chef à la fois
const THEME_LOOK={
 digicore:{tops:['sweat','veste','tshirt'],cols:[0x1d1d22,0xe0218a,0x8b5cf6,0x3a3f4a],acc:['casque'],hairC:[0xff6fb5,0x8b5cf6,0x1b1512]},
 foret:{tops:['chemise','tshirt','sweat'],cols:[0x2f7d32,0x6b8e23,0x8a5a3b,0xc9b48a],acc:[],hairC:[0x3a2418,0x6a4426,0x8a3a1e]},
 metropole:{tops:['veste','chemise','tshirt'],cols:[0x1d1d22,0x3a3f4a,0xf4f4f2,0x2f4a7a],acc:['lunettes','soleil'],hairC:[0x1b1512,0x3a2418,0x9a9a9a]},
 lofi:{tops:['sweat','tshirt','chemise'],cols:[0xb5523b,0xf2c14e,0x7fb6e0,0xc9b48a],acc:['casquette','casque'],hairC:[0x3a2418,0x8a3a1e,0x1b1512]},
 givre:{tops:['sweat','veste'],cols:[0x7fb6e0,0xf4f4f2,0x3a6fb0,0x6b7a8c],acc:['bonnet'],hairC:[0xeee6d2,0xd9b46a,0x3a2418]},
 onirique:{tops:['holo','veste','sweat'],cols:[0x8b5cf6,0xff9ad9,0x7fb6e0,0xf4f4f2],acc:['aureole'],hairC:[0x8b5cf6,0xff6fb5,0xeee6d2]}
};

/* ===== Données d'exemple (remplacées par le city.json du bot) ===== */
const SAMPLE={
 server:{name:'FC Onirique'},
 roles:[
  {id:'fond',name:'Fondateur',color:'#f5b82e',rank:0},
  {id:'admin',name:'Admin',color:'#ff5470',rank:1},
  {id:'modo',name:'Modérateur',color:'#3fb6ff',rank:2},
  {id:'hab',name:'Habitant',color:'#4cc47f',rank:3},
  {id:'new',name:'Nouveau',color:'#a59fb8',rank:4}],
 members:[
  {id:'1',name:'nyx.wav',role:'fond',level:24,xp:.62,theme:'digicore',gov:'Président',onirique:true},
  {id:'2',name:'Bati',role:'admin',level:19,xp:.3,theme:'metropole'},
  {id:'3',name:'Keno',role:'admin',level:16,xp:.8,theme:'givre',gov:'Ministre de l’Éducation'},
  {id:'4',name:'Bismouth',role:'modo',level:13,xp:.45,theme:'lofi',gov:'Ministre de l’Économie',onirique:true},
  {id:'5',name:'pixelmoth',role:'modo',level:11,xp:.1,theme:'digicore',onirique:true},
  {id:'6',name:'Orion',role:'hab',level:9,xp:.7,theme:'foret'},
  {id:'7',name:'juno.mp3',role:'hab',level:8,xp:.25,theme:'lofi',onirique:true},
  {id:'8',name:'Tetra',role:'hab',level:7,xp:.5,theme:'metropole'},
  {id:'9',name:'bloom',role:'hab',level:6,xp:.9,theme:'foret'},
  {id:'10',name:'Vex',role:'hab',level:5,xp:.35,theme:'givre'},
  {id:'11',name:'kaze',role:'new',level:2,xp:.4,theme:'foret'},
  {id:'12',name:'mirø',role:'new',level:1,xp:.15,theme:'digicore'}],
 channels:[
  {name:'général',msgs:320},{name:'partage-de-sons',msgs:150},{name:'partage-de-prods',msgs:110},{name:'collaborations',msgs:60},
  {name:'suggestions-onirique',msgs:45},{name:'annonces',msgs:40},{name:'promotion',msgs:35},{name:'bugs-onirique',msgs:25},{name:'patch-notes-onirique',msgs:15}],
 voice:['1','3','4','6','7'],
 bot:{name:'Gris'},
 tracks:[
  {title:'glass heart.exe',artist:'nyx.wav',date:'2026-12-12'},
  {title:'neige sur le serveur',artist:'Keno',date:'2026-12-09'},
  {title:'3am café',artist:'Bismouth',date:'2026-12-05'},
  {title:'overclocked crush',artist:'pixelmoth',date:'2026-11-28'},
  {title:'rooftop static',artist:'Bati',date:'2026-11-20'},
  {title:'mousse et racines',artist:'Orion',date:'2026-11-14'}]
};

/* Valide le city.json du bot. Champs membres reconnus :
   id, name, role, level, xp, theme, gov, onirique, prison,
   avatar (URL data:image/... conseillée), look (objet du créateur). */
function normalize(d){
 if(!d||!Array.isArray(d.roles)||!Array.isArray(d.members))throw new Error('Il faut un objet avec "roles" et "members".');
 const roles=d.roles.filter(r=>r&&r.id!=null).map((r,i)=>{const rank=Number.isFinite(+r.rank)?+r.rank:i;const k=Math.min(rank,4);
  return{id:String(r.id),name:String(r.name||r.id).slice(0,32),color:/^#[0-9a-f]{6}$/i.test(r.color)?r.color:'#a59fb8',rank,radius:clamp(+r.radius||[3,3,2,2,1][k],1,3)}}).sort((a,b)=>a.rank-b.rank);
 if(!roles.length)throw new Error('Aucun rôle valide.');
 const ids=new Set(roles.map(r=>r.id));
 const members=d.members.filter(m=>m&&m.id!=null&&m.name).slice(0,40).map(m=>({id:String(m.id),name:String(m.name).slice(0,32),
  role:ids.has(String(m.role))?String(m.role):roles[roles.length-1].id,level:clamp(Math.round(+m.level)||1,1,99),xp:clamp(+m.xp||0,0,1),
  theme:TH[m.theme]?m.theme:'metropole',gov:m.gov?String(m.gov).slice(0,40):'',prison:!!m.prison,onirique:!!m.onirique,
  avatar:typeof m.avatar==='string'&&/^(data:image\/|https:\/\/)/.test(m.avatar)?m.avatar:'',look:m.look&&typeof m.look==='object'?m.look:null}));
 if(!members.length)throw new Error('Aucun membre valide.');
 const rk=Object.fromEntries(roles.map(r=>[r.id,r.rank]));
 members.sort((a,b)=>rk[a.role]-rk[b.role]||b.level-a.level);
 const channels=(Array.isArray(d.channels)?d.channels:[]).filter(c=>c&&c.name).slice(0,20).map(c=>({name:String(c.name).slice(0,40),msgs:Math.max(0,+c.msgs||0)}));
 const mids=new Set(members.map(m=>m.id));
 const voice=(Array.isArray(d.voice)?d.voice:[]).map(String).filter(v=>mids.has(v));
 const tracks=(Array.isArray(d.tracks)?d.tracks:[]).filter(t=>t&&t.title).map(t=>({title:String(t.title).slice(0,80),artist:String(t.artist||'').slice(0,40),date:String(t.date||''),url:null}));
 return{server:{name:String(d.server?.name||'Mon serveur').slice(0,40)},roles,members,channels,voice,bot:{name:String(d.bot?.name||'Gris').slice(0,24)},tracks};
}

/* ===== État (sauvegardé dans le navigateur) ===== */
const STORE='ville-serveur-v3';
let state={me:null,ov:{},looks:{},pp:{},prem:{},data:null,q:{preset:'auto'}};
let DATA=null;
function save(){try{localStorage.setItem(STORE,JSON.stringify(state))}catch(e){}}
const roleOf=m=>DATA.roles.find(r=>r.id===m.role);
const memberById=id=>DATA.members.find(m=>m.id===id);
const meM=()=>memberById(state.me);
const themeOf=m=>{let t=state.ov[m.id]?.theme||m.theme;if(!TH[t])t='metropole';if(TH[t].prem&&!isPrem(m))t=TH[m.theme]&&!TH[m.theme].prem?m.theme:'digicore';return t};
const isPrem=m=>state.prem[m.id]!==undefined?!!state.prem[m.id]:!!m.onirique;
const plotRadius=m=>PLOT_R[roleOf(m).radius-1];
const maxLv=m=>Math.min(4,1+Math.floor(m.level/8));
const totalPts=m=>Math.round((6+m.level*3)*(isPrem(m)?1.25:1));
const capOf=m=>4+Math.floor(m.level*.8)+(isPrem(m)?4:0);
const spent=b=>b.reduce((s,x)=>s+catOf(x.t).cost*x.k,0);
const countB=b=>b.filter(x=>!catOf(x.t).deco).length;
