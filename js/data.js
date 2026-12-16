/* data.js — données du serveur (exemple ou city.json du bot), ambiances de quartier, état sauvegardé. */
import {clamp} from './util.js';

/* ===== Ambiances de quartier : sol, arbres, palette de façades, lumières ===== */
export const TH={
 metropole:{id:'metropole',label:'Métropole',acc:'#cf5a26',ground:0x76924e,trees:['CommonTree','BirchTree'],walls:[0xd8d2c8,0xc9b8a0,0xe8e2d6,0xb7c0c8,0x9aa3ab],roofs:[0x4a4f57,0x5b4636,0x3a3d44],styles:['haussmann','moderne','bureaux','beton'],neon:0xffb15a},
 foret:{id:'foret',label:'Forêt',acc:'#2f7d32',ground:0x678a44,trees:['PineTree','CommonTree','BirchTree'],walls:[0x9a6a45,0xc9a77c,0xe9dcc0,0x7a5236],roofs:[0x3e4a35,0x5a3b2a,0x6b2f2a],styles:['chalet','bois','pierre'],neon:0xffd27a},
 lofi:{id:'lofi',label:'Lo-fi',acc:'#c4532c',ground:0x8a9450,trees:['CommonTree_Autumn','BirchTree','Willow'],walls:[0xa04a35,0xb8643f,0xe2c8a0,0xd9a066,0x8a3a2a],roofs:[0x5a2e25,0x3a3030,0x7a3a28],styles:['brique','atelier','pierre'],neon:0xffc27a},
 givre:{id:'givre',label:'Givre',acc:'#2f78b8',ground:0xe8eef4,snow:true,trees:['PineTree_Snow','CommonTree_Snow'],walls:[0xe9eef2,0x9ab4c8,0xc85a4a,0xf2e6d0],roofs:[0xf4f8fb,0x52606e],styles:['chalet','moderne','bois'],neon:0x9fd8ff},
 digicore:{id:'digicore',label:'Digicore',acc:'#e0218a',ground:0x4e6a50,trees:['CommonTree','PineTree'],walls:[0x5a4c70,0x6a5c80,0x463e5c,0x7d7898],roofs:[0x2e2640,0x3c3352],styles:['cyber','bureaux','moderne'],neon:0xff3fa4,neons:[0xff3fa4,0x38f2ff,0xb6ff3b,0x9d5cff]},
 onirique:{id:'onirique',label:'Onirique',acc:'#8b5cf6',prem:true,ground:0x7fa886,trees:['Willow','BirchTree','CommonTree'],walls:[0xf3e8ff,0xd9c8ff,0xffd6ec,0xc9f2ee],roofs:[0x8b5cf6,0xff9ad9,0x3fd0c9],styles:['reve','moderne','verre'],neon:0xc4a2ff,neons:[0x8b5cf6,0x3fd0c9,0xff9ad9]}
};

/* Taille du terrain (en tuiles de 8 m) selon le rang */
export const ZONE_SIZE=[64,64,64];

/* ===== Données d'exemple (remplacées par le city.json du bot) ===== */
export const SAMPLE={
 server:{name:'FC Onirique'},
 roles:[
  {id:'fond',name:'Fondateur',color:'#f5b82e',rank:0},
  {id:'admin',name:'Admin',color:'#ff5470',rank:1},
  {id:'modo',name:'Modérateur',color:'#3fb6ff',rank:2},
  {id:'hab',name:'Habitant',color:'#4cc47f',rank:3},
  {id:'new',name:'Nouveau',color:'#a59fb8',rank:4}],
 members:[
  {id:'1',name:'nyx.wav',role:'fond',level:24,xp:.62,theme:'digicore',gov:'Président',onirique:true},
  {id:'2',name:'Bati',role:'admin',level:19,xp:.3,theme:'metropole',gov:'Ministre de l’Intérieur'},
  {id:'3',name:'Keno',role:'admin',level:16,xp:.8,theme:'givre',gov:'Ministre de l’Éducation'},
  {id:'4',name:'Bismouth',role:'modo',level:13,xp:.45,theme:'lofi',gov:'Ministre de l’Économie',onirique:true},
  {id:'5',name:'pixelmoth',role:'modo',level:11,xp:.1,theme:'digicore',onirique:true},
  {id:'6',name:'Orion',role:'hab',level:9,xp:.7,theme:'foret',gov:'Ministre des Transports'},
  {id:'7',name:'juno.mp3',role:'hab',level:8,xp:.25,theme:'lofi',onirique:true,gov:'Ministre de la Culture'},
  {id:'8',name:'Tetra',role:'hab',level:7,xp:.5,theme:'metropole',gov:'Ministre de l’Énergie'},
  {id:'9',name:'bloom',role:'hab',level:6,xp:.9,theme:'foret',gov:'Ministre de l’Environnement'},
  {id:'10',name:'Vex',role:'hab',level:5,xp:.35,theme:'givre',gov:'Ministre de la Santé'},
  {id:'11',name:'kaze',role:'new',level:2,xp:.4,theme:'foret'},
  {id:'12',name:'mirø',role:'new',level:1,xp:.15,theme:'digicore'}],
 channels:[
  {name:'général',msgs:320},{name:'partage-de-sons',msgs:150},{name:'partage-de-prods',msgs:110},{name:'collaborations',msgs:60},
  {name:'suggestions-onirique',msgs:45},{name:'annonces',msgs:40},{name:'promotion',msgs:35}],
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

/* Valide le city.json du bot. Champs membres : id, name, role, level, xp, theme, gov, onirique, prison, avatar, look. */
export function normalize(d){
 if(!d||!Array.isArray(d.roles)||!Array.isArray(d.members))throw new Error('Il faut un objet avec "roles" et "members".');
 const roles=d.roles.filter(r=>r&&r.id!=null).map((r,i)=>{const rank=Number.isFinite(+r.rank)?+r.rank:i;const k=Math.min(rank,4);
  return{id:String(r.id),name:String(r.name||r.id).slice(0,32),color:/^#[0-9a-f]{6}$/i.test(r.color)?r.color:'#a59fb8',rank,size:clamp(+r.radius||[3,3,2,2,1][k],1,3)}}).sort((a,b)=>a.rank-b.rank);
 if(!roles.length)throw new Error('Aucun rôle valide.');
 const ids=new Set(roles.map(r=>r.id));
 const members=d.members.filter(m=>m&&m.id!=null&&m.name).slice(0,44).map(m=>({id:String(m.id),name:String(m.name).slice(0,32),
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
 const projects=(Array.isArray(d.projects)?d.projects:[]).map(String).slice(0,40);
 return{server:{name:String(d.server?.name||'Mon serveur').slice(0,40)},roles,members,channels,voice,bot:{name:String(d.bot?.name||'Gris').slice(0,24)},tracks,projects};
}

/* ===== État (sauvegardé dans le navigateur) ===== */
const STORE='ville-serveur-v6';
export const S={me:null,cities:{},slots:{},looks:{},pp:{},prem:{},themes:{},projects:null,links:[],data:null,opt:{quality:'auto',hour:15,cycle:true}};
export let DATA=null;
export function load(){
 try{const o=JSON.parse(localStorage.getItem(STORE)||'null');if(o)Object.assign(S,o,{opt:{...S.opt,...(o.opt||{})}})}catch(e){}
 try{DATA=normalize(S.data||SAMPLE)}catch(e){DATA=normalize(SAMPLE);S.data=null}
 return DATA;
}
let saveT=0;
export function save(now){clearTimeout(saveT);const f=()=>{try{localStorage.setItem(STORE,JSON.stringify(S))}catch(e){console.warn('Sauvegarde impossible',e)}};if(now)f();else saveT=setTimeout(f,400)}
export function setData(d){DATA=normalize(d);S.data=d;save(true)}

export const roleOf=m=>DATA.roles.find(r=>r.id===m.role)||DATA.roles[DATA.roles.length-1];
export const memberById=id=>DATA.members.find(m=>m.id===id);
export const meM=()=>memberById(S.me);
export const isPrem=m=>S.prem[m.id]!==undefined?!!S.prem[m.id]:!!m.onirique;
export const themeOf=m=>{let t=S.themes[m.id]||m.theme;if(!TH[t])t='metropole';if(TH[t].prem&&!isPrem(m))t='metropole';return t};
export const zoneSizeOf=m=>ZONE_SIZE[roleOf(m).size-1];

/* Projets de l'État (lancés par les ministres) : ceux du city.json, sinon ceux choisis ici */
export const projectOn=id=>(S.projects||DATA.projects||[]).includes(id);
export function setProject(id,on){const l=new Set(S.projects||DATA.projects||[]);on?l.add(id):l.delete(id);S.projects=[...l];save()}
