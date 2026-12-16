/* buildings.js — catalogue des bâtiments et leurs générateurs procéduraux.
   Chaque type produit une infinité de variantes (graine) et accepte une palette de couleurs.
   Repère local : centre de l'emprise, façade principale vers +z (côté rue). Tuile = 8 m. */
import * as THREE from '../vendor/three.module.min.js';
import {Mesher,V} from './mesher.js';
import {CELL as C} from './textures.js';
import {rng,pick,clamp,TAU} from './util.js';

export const TILE=8;

/* Palettes proposées dans l'interface (mur, toit, accent) */
export const PALETTES=[
 {n:'Crème',w:0xece3d2,r:0x8a4a32,a:0x3a5a7a},{n:'Blanc',w:0xf4f4f0,r:0x4a4f57,a:0x2f6fb0},{n:'Pierre',w:0xd9ccb4,r:0x5a6470,a:0x2b3a2e},
 {n:'Brique',w:0xb5583c,r:0x3a3030,a:0xf0e6d6},{n:'Sable',w:0xe2c28e,r:0xa0522d,a:0x2f7d6a},{n:'Gris',w:0xa9b0b8,r:0x30343a,a:0xe0a030},
 {n:'Ardoise',w:0x56606c,r:0x22262c,a:0xff8a3a},{n:'Sauge',w:0xa8c0a0,r:0x4a5a44,a:0xf4f0e0},{n:'Ciel',w:0xa9cbe6,r:0x3a4a5a,a:0xffffff},
 {n:'Rose',w:0xf0c4c8,r:0x8a4a5a,a:0xffffff},{n:'Bois',w:0xa77a52,r:0x3e3a34,a:0xe8dcc0},{n:'Nuit',w:0x2b2236,r:0x17121f,a:0xff3fa4},
 {n:'Lavande',w:0xd9c8ff,r:0x8b5cf6,a:0x3fd0c9},{n:'Terracotta',w:0xd08a5e,r:0x7a3a28,a:0x2a5a6a}];

const GRASS=0x5f8f3e,HEDGE=0x3f6a2c,PAVE=0xc9c2b6,ASPH=0x4a4d52,DARK=0x2a2d33,WHITE=0xf2f0ea,GLASS=0x8fb4cc;
function shade(h,k){const c=new THREE.Color(h);c.multiplyScalar(k);return c.getHex()}
function mix(a,b,t){return new THREE.Color(a).lerp(new THREE.Color(b),t).getHex()}

/* ---------- petits éléments réutilisables ---------- */
function lot(M,W,D,col=GRASS,cell=0,y=.06){M.box(0,0,0,W,y,D,{c:0,col:shade(col,.85),top:col,t:cell})}
function door(M,x,z,w=1.1,h=2.2,col=0x5a3a28,dir=1){M.box(x,0,z,w+.3,h+.25,.12,{col:WHITE});M.box(x,0,z+.04*dir,w,h,.12,{col})}
function hedge(M,x0,z0,x1,z1,h=.9){const w=Math.abs(x1-x0)||.6,d=Math.abs(z1-z0)||.6;M.box((x0+x1)/2,0,(z0+z1)/2,w,h,d,{col:HEDGE,top:shade(HEDGE,1.15)})}
function fence(M,x0,z0,x1,z1,col=WHITE){const L=Math.hypot(x1-x0,z1-z0),n=Math.max(2,Math.round(L/1.2));for(let i=0;i<=n;i++){const t=i/n;M.box(x0+(x1-x0)*t,0,z0+(z1-z0)*t,.1,.9,.1,{col})}
 const ang=Math.atan2(x1-x0,z1-z0);M.at((x0+x1)/2,.7,(z0+z1)/2,ang,m=>m.box(0,0,0,.06,.08,L,{col}));M.at((x0+x1)/2,.35,(z0+z1)/2,ang,m=>m.box(0,0,0,.06,.08,L,{col}))}
function chimney(M,x,y,z,h=1.6){M.box(x,y,z,.7,h,.7,{c:C.BRICKP,col:0xa05a44,top:DARK});M.box(x,y+h,z,.85,.15,.85,{col:0x8a8a8a})}
function ac(M,x,y,z){M.box(x,y,z,1.2,.8,.8,{col:0xcfd2d4,top:0xb8bcbf});M.cyl(x,y+.8,z,.28,.04,{seg:10,col:0x555555})}
function tank(M,x,y,z){M.cyl(x,y+1.2,z,1,1.6,{seg:12,c:C.WOOD,col:0x8a6a48,top:0x5a4a3a});M.cone(x,y+2.8,z,1.05,.6,{seg:12,col:0x4a3a2e});for(const [a,b] of [[-.6,-.6],[.6,-.6],[.6,.6],[-.6,.6]])M.box(x+a,y,z+b,.12,1.2,.12,{col:DARK})}
function antenna(M,x,y,z,h=5){M.box(x,y,z,.15,h,.15,{col:0x9a9a9a});M.box(x,y+h*.6,z,1.2,.08,.08,{col:0x9a9a9a})}
function bench(M,x,z,r=0){M.at(x,0,z,r,m=>{m.box(0,.42,0,1.6,.08,.45,{col:0x8a5a3a});m.box(0,.5,-.2,1.6,.4,.06,{col:0x8a5a3a});m.box(-.65,0,0,.08,.45,.4,{col:DARK});m.box(.65,0,0,.08,.45,.4,{col:DARK})})}
function lamp(M,N,x,z,h=4.2){M.cyl(x,0,z,.09,h,{seg:6,col:0x2e3238});M.box(x,h,z,.5,.12,.5,{col:0x2e3238});N.box(x,h-.08,z,.36,.08,.36,{col:0xfff0c0,top:0xfff0c0})}
function parasol(M,x,z,col){M.cyl(x,0,z,.05,2.3,{seg:6,col:DARK});M.cone(x,2.0,z,1.3,.5,{seg:8,col});M.cyl(x,0,z,.45,.75,{seg:10,col:WHITE});M.box(x+.7,0,z,.4,.45,.4,{col:0x8a5a3a});M.box(x-.7,0,z,.4,.45,.4,{col:0x8a5a3a})}
function parkingLines(M,x0,z0,x1,z1,dir='x',sp=2.6){M.box((x0+x1)/2,0,(z0+z1)/2,x1-x0,.07,z1-z0,{col:ASPH,top:ASPH});if(dir==='x'){for(let x=x0+sp;x<x1-.1;x+=sp)M.box(x,.071,(z0+z1)/2,.12,.005,z1-z0-1,{col:WHITE})}else{for(let z=z0+sp;z<z1-.1;z+=sp)M.box((x0+x1)/2,.071,z,x1-x0-1,.005,.12,{col:WHITE})}}
function tree(ctx,x,z,s=1,kind){const sp=kind||pick(ctx.R,ctx.trees||['CommonTree']);ctx.props.push({m:sp+'_'+(1+Math.floor(ctx.R()*(sp==='PalmTree'?2:sp.includes('Snow')?3:5))),x,z,s:s*(.6+ctx.R()*.25),r:ctx.R()*TAU})}
function bush(ctx,x,z,s=1){ctx.props.push({m:ctx.snow?'Bush_Snow_1':pick(ctx.R,['Bush_1','Bush_2','BushBerries_1','BushBerries_2']),x,z,s:s*(.7+ctx.R()*.4),r:ctx.R()*TAU})}
function flowers(ctx,x,z,s=1){ctx.props.push({m:pick(ctx.R,['Flowers','Plant_1','Plant_4','Plant_5']),x,z,s,r:ctx.R()*TAU})}
function car(ctx,x,z,r){ctx.props.push({m:pick(ctx.R,['NormalCar1','NormalCar2','SUV','SportsCar','Taxi','SportsCar2']),x,z,s:1,r,car:true})}
/* balcon : dalle + garde-corps vitré */
function balcony(M,x,y,z,w,d=1.1,glass=true){M.box(x,y,z,w,.18,d,{col:0xdedbd4});if(glass){M.box(x,y+.18,z+d/2-.04,w,1,.06,{col:0xbcd8e6,top:0x9aa});}else{for(let i=0;i<=Math.round(w/.25);i++)M.box(x-w/2+i*w/Math.round(w/.25),y+.18,z+d/2-.04,.04,1,.04,{col:DARK});M.box(x,y+1.16,z+d/2-.04,w,.05,.08,{col:DARK})}}
/* étages en façade : corniche à chaque niveau */
function cornice(M,w,d,y,col=0xe8e4dc,t=.22,o=.18){M.box(0,y,0,w+o*2,t,d+o*2,{col,top:shade(col,.95)})}

/* ---------- Générateurs ---------- */
const G={};

G.pavillon=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,GRASS);
 const w=5.5+R()*1.5,d=5+R()*1.2,fl=R()<.45?2:1,h=fl*2.9,wc=pick(R,[C.PLASTER,C.BRICK,C.PLASTER,C.WOOD]);
 const z=-.6;M.box(0,.06,z,w,.35,d,{col:0xbdb5a8});M.box(0,.41,z,w,h,d,{c:wc,col:wc===C.BRICK?mix(pal.w,0xb5583c,.6):pal.w});
 const rt=R();if(rt<.5)M.gable(0,.41+h,z,w,d,2.2+R(),{cell:pick(R,[C.TILE,C.SLATE]),col:pal.r,wall:wc,wcol:pal.w,axis:R()<.5?'x':'z'});else M.hip(0,.41+h,z,w,d,1.8+R()*.6,{cell:C.TILE,col:pal.r});
 door(M,-w*.22,z+d/2+.03,1,2.1,pal.a);M.box(-w*.22,.06,z+d/2+.6,1.8,.25,1.2,{col:0xcfc8bb});
 if(R()<.7)chimney(M,w*.3,.41+h,z-d*.15,2.2);
 if(R()<.5){M.box(w/2+1.6,.06,z+d/2-2.2,3.2,2.6,4.4,{c:C.PLAIN,col:pal.w,top:0x6a6a6a});M.box(w/2+1.6,.06,z+d/2-.05,2.6,2.2,.1,{col:0xd8d8d8})}
 M.box(-w*.22,.061,(D/2+z+d/2)/2+.3,1.2,.02,D/2-(z+d/2)-.6,{col:PAVE,top:PAVE});
 fence(M,-W/2+.3,D/2-.3,-w*.22-1,D/2-.3);fence(M,-w*.22+1,D/2-.3,W/2-.3,D/2-.3);
 hedge(M,-W/2+.5,-D/2+.4,W/2-.5,-D/2+.9,1.3);
 if(R()<.8)tree(ctx,W/2-1.6,-D/2+2,.9);if(R()<.6)tree(ctx,-W/2+1.6,-D/2+2.2,.8);bush(ctx,-W/2+1.2,D/2-1.2);flowers(ctx,w*.1,z+d/2+.8,.8);
};
G.chalet=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,ctx.snow?0xe8eef4:GRASS);
 const w=6+R(),d=5.5+R(),z=-.4;M.box(0,.06,z,w,1.2,d,{c:C.STONE,col:0xb8b0a4});M.box(0,1.26,z,w,2.8,d,{c:C.WOOD,col:mix(pal.w,0xa77a52,.7)});
 M.gable(0,4.06,z,w,d,3.4,{cell:C.SLATE,col:ctx.snow?0xf4f8fb:pal.r,wall:C.WOOD,wcol:mix(pal.w,0xa77a52,.7),axis:'z',ov:1});
 balcony(M,0,3.9,z+d/2+.6,w*.8,1.2,false);door(M,w*.25,z+d/2+.03,1,2.1,0x4a3020);
 chimney(M,-w*.25,5,z,2);for(let i=0;i<3;i++)M.box(w/2+.8,.06,-d/2+1+i*.5,1.2,.4,.4,{c:C.WOOD,col:0x8a5a3a});
 tree(ctx,-W/2+1.5,-D/2+1.5,1.1,ctx.snow?'PineTree_Snow':'PineTree');tree(ctx,W/2-1.4,-D/2+2,1,ctx.snow?'PineTree_Snow':'PineTree');
};
G.villa=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,GRASS);
 const w1=9+R()*3,d1=7+R()*2,h1=3.4,off=R()*3-1.5;
 M.box(-2,.06,-2,w1,h1,d1,{c:C.MODERN,col:pal.w,t:C.FLAT,top:0xbdbdbd});M.box(-2,h1+.06,-2,w1+.4,.3,d1+.4,{col:WHITE});
 M.box(-2+off+2,h1+.36,-3,w1*.7,h1,d1*.8,{c:C.MODERN,col:mix(pal.w,0xffffff,.3),sides:[C.OFFICE,C.MODERN,C.MODERN,C.MODERN],t:C.FLAT,top:0xbdbdbd});
 M.box(-2+off+2,h1*2+.36,-3,w1*.7+.6,.25,d1*.8+.6,{col:WHITE});
 M.box(5,.06,3,5,.25,7,{col:0xd8cbb0,top:0xe2d6be});const pz=6;M.box(5,.06,pz-2,4,.32,5,{col:0xdedede,top:0x3fb3d0});N.box(5,.4,pz-2,3.6,.005,4.6,{col:0x2aa0d0,top:0x2aa0d0});
 for(const x of [3.5,6.5])M.box(x,.3,1.5,.7,.35,1.8,{col:WHITE});parasol(M,2.8,4.6,pal.a);
 door(M,-2-w1*.2,-2+d1/2+.03,1.4,2.4,DARK);hedge(M,-W/2+.4,D/2-.6,W/2-.4,D/2-.2,1.1);
 for(let i=0;i<4;i++)tree(ctx,-W/2+2+R()*(W-4),-D/2+1.5+R()*2,1,pick(R,['PalmTree','BirchTree','CommonTree']));bush(ctx,-W/2+1.5,D/2-2);bush(ctx,W/2-1.5,D/2-2);
};
G.maisonsdeville=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,PAVE);
 const n=3+(W>10?1:0)+(R()<.5?0:1),uw=(W-.6)/n,fl=2+(R()<.5?1:0);
 for(let i=0;i<n;i++){const x=-W/2+.3+uw*(i+.5),col=i%2?pal.w:mix(pal.w,pick(R,[0xb5583c,0xe2c28e,0xa9cbe6,0xf4f4f0]),.5),wc=pick(R,[C.BRICK,C.PLASTER,C.BRICK]),h=fl*3,d=D*.62;
  M.box(x,.06,-D*.12,uw,h,d,{c:wc,col,sides:[wc,C.BRICKP,C.BRICKP,C.BRICKP]});M.gable(x,h+.06,-D*.12,uw,d,2.2,{cell:C.SLATE,col:pal.r,wall:C.BRICKP,wcol:col,axis:'z',ov:.15});
  door(M,x,-D*.12+d/2+.03,1,2.2,pick(R,[0x2a4a6a,0x6a2a2a,0x2a5a3a,DARK]));M.box(x,.06,-D*.12+d/2+.5,1.6,.3,.9,{col:0xbdb5a8})}
 for(let i=0;i<n;i++)if(R()<.5)flowers(ctx,-W/2+.3+uw*(i+.3),D/2-1.2,.7);
};
G.immeuble=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,PAVE);
 const fl=3+Math.floor(R()*3),w=W-1.4,d=D-2.4,wc=pick(R,[C.PLASTER,C.BRICK,C.BALC,C.MODERN]),h=fl*3.1;
 M.box(0,.06,-.4,w,3.6,d,{c:C.SHOP,col:pal.w,sides:[C.SHOP,C.SHOP,C.PLAIN,C.SHOP]});
 M.box(0,3.66,-.4,w,h-3,d,{c:wc,col:pal.w});cornice(M,w,d,3.5,shade(pal.w,.92));M.box(0,3.66+h-3,-.4,w+.4,.35,d+.4,{col:shade(pal.w,.9)});
 if(R()<.5)M.hip(0,4.01+h-3,-.4,w,d,2.2,{cell:C.TILE,col:pal.r,ov:.2});else{M.flat(-w/2,-.4-d/2,w/2,-.4+d/2,4.02+h-3,C.FLAT,0xbcbcbc);ac(M,-1,4.02+h-3,-1);tank(M,1.5,4.02+h-3,-1.5)}
 N.box(0,3,-.4+d/2+.05,w*.5,.5,.04,{col:pal.a});
 for(let i=0;i<2;i++)tree(ctx,-W/2+1+i*(W-2),D/2-.9,.7,'BirchTree');
};
G.haussmann=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,PAVE);
 const w=W-.6,d=D-2.2,z=-.6,stone=mix(0xefe6d6,pal.w,.25),fl=5+Math.floor(R()*2),h=3.4*fl;
 M.box(0,.06,z,w,4.2,d,{c:C.SHOP,col:stone,sides:[C.SHOP,C.STONE,C.STONE,C.STONE]});cornice(M,w,d,4.1,shade(stone,.96));
 M.box(0,4.26,z,w,h-4.2,d,{c:C.HAUSS,col:stone,sides:[C.HAUSS,C.HAUSS,C.STONE,C.HAUSS]});
 for(const k of [2,fl-1])balcony(M,0,4.26+(k-1)*3.4,z+d/2+.5,w,1,false);
 cornice(M,w,d,4.26+h-4.2,shade(stone,.95),.4,.4);M.mansard(0,4.66+h-4.2,z,w,d,3.2,{col:pal.r==0x8a4a32?0x5a6470:shade(pal.r,1)});
 for(let i=0;i<Math.max(2,Math.round(w/4));i++)chimney(M,-w/2+1.5+i*(w-3)/Math.max(1,Math.round(w/4)-1),7.86+h-4.2,z,1.3);
 N.box(-w/4,3.2,z+d/2+.06,w*.3,.45,.04,{col:pal.a});N.box(w/4,3.2,z+d/2+.06,w*.3,.45,.04,{col:0xf6e2b0});
 for(let x=-w/2+2;x<w/2;x+=5)tree(ctx,x,D/2-.6,.75,'CommonTree');
};
G.residence=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,GRASS);
 const fl=5+Math.floor(R()*4),h=fl*3,sh=R()<.5?'L':'U',t=7;
 const wing=(x,z,w,d,f)=>{M.box(x,.06,z,w,f*3,d,{c:C.BALC,col:pal.w,t:C.FLAT,top:0xc0c0c0});M.box(x,f*3+.06,z,w+.3,.3,d+.3,{col:shade(pal.w,.9)});
  for(let i=1;i<f;i++)if(w>d)balcony(M,x,i*3+.06,z+d/2+.55,w-1,1.1);else balcony(M,x+w/2+.55-.55,i*3+.06,z+d/2+.55,0,0)};
 wing(0,-D/2+t/2+1,W-2,t,fl);wing(-W/2+t/2+1,2,t,D-t-4,fl-1);if(sh==='U')wing(W/2-t/2-1,2,t,D-t-4,fl-2);
 ac(M,-3,h+.36,-D/2+4);ac(M,3,h+.36,-D/2+4);antenna(M,0,h+.36,-D/2+3,4);
 door(M,0,-D/2+t+1.03,2,2.4,DARK);M.box(0,2.6,-D/2+t+2,3,.2,2,{col:WHITE});
 for(let i=0;i<5;i++)tree(ctx,-3+R()*8,4+R()*(D/2-6),.9);for(let i=0;i<3;i++)bench(M,-2+i*2.5,D/2-2,0);
};
G.tourres=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,PAVE);
 const fl=12+Math.floor(R()*10),w=W-1.6,d=D-1.6,h=fl*3;
 M.box(0,.06,0,w,4,d,{c:C.SHOP,col:pal.w});M.box(0,4.06,0,w-.6,h-4,d-.6,{c:pick(R,[C.BALC,C.MODERN,C.PLASTER]),col:pal.w});
 for(let i=2;i<fl;i+=1)if(R()<.85){balcony(M,-w/4,i*3+.06,(d-.6)/2+.5,w*.4,1);balcony(M,w/4,i*3+.06,-(d-.6)/2-.5,0,0)}
 M.box(0,h+.06,0,w-.2,.6,d-.2,{col:shade(pal.w,.85)});M.box(0,h+.66,0,w*.5,2.4,d*.5,{c:C.METAL,col:0xbfc4c8});antenna(M,w*.2,h+3,d*.1,5);
 N.box(0,h+.66+2.2,d*.25+.01,w*.4,.4,.02,{col:pal.a});
};
G.gratteciel=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,PAVE);
 const fl=28+Math.floor(R()*22),h=fl*3.6,w=W-3,d=D-3,glassCol=mix(0x9fc4dc,pal.w,.25),style=Math.floor(R()*3);
 M.box(0,.06,0,w+1.4,6,d+1.4,{c:C.OFFICE,col:mix(glassCol,0xffffff,.2)});M.box(0,6.06,0,w+1.6,.5,d+1.6,{col:0xd0d4d8});
 let y=6.56,cw=w,cd=d;const segs=style===0?3:style===1?1:4;
 for(let s=0;s<segs;s++){const sh=(h-6)/segs;M.box(0,y,0,cw,sh,cd,{c:C.OFFICE,col:glassCol});y+=sh;M.box(0,y,0,cw+.4,.4,cd+.4,{col:0xd8dcdf});y+=.4;cw*=.82;cd*=.82}
 if(style===2){M.cyl(0,y,0,cw*.35,3,{seg:12,c:C.OFFICE,col:glassCol});M.cone(0,y+3,0,cw*.36,cw*1.2,{seg:12,col:0xc8d0d8})}
 M.box(0,y,0,.3,14+R()*10,.3,{col:0xcccccc});N.sphere(0,y+14,0,.35,{col:0xff3030});
 for(const [x,z] of [[-W/2+1.2,D/2-1.2],[W/2-1.2,D/2-1.2]])tree(ctx,x,z,.8,'BirchTree');
 N.box(0,4.8,(d+1.4)/2+.03,w*.4,.7,.04,{col:pal.a});
};
G.boutique=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,PAVE);
 const fl=1+Math.floor(R()*2),w=W-1,d=D-3,z=-1,h=4.2;
 M.box(0,.06,z,w,h,d,{c:C.SHOP,col:pal.w,sides:[C.SHOP,C.PLAIN,C.PLAIN,C.PLAIN]});
 if(fl>1)M.box(0,h+.06,z,w,3.1*(fl-1),d,{c:pick(R,[C.PLASTER,C.BRICK]),col:pal.w});const top=h+.06+3.1*(fl-1);
 if(R()<.5)M.gable(0,top,z,w,d,2.2,{cell:C.TILE,col:pal.r,wall:C.PLASTER,wcol:pal.w,axis:'x'});else{M.box(0,top,z,w+.3,.6,d+.3,{col:shade(pal.w,.85)})}
 // store banne rayé
 const ac2=pal.a;for(let i=0;i<8;i++)M.at(-w/2+w*(i+.5)/8,3.5,z+d/2+.9,0,m=>m.box(0,0,0,w/8,.08,1.8,{col:i%2?WHITE:ac2}));
 N.box(0,4.4,z+d/2+.05,w*.55,.6,.05,{col:ctx.neon||0xffd27a});
 for(let i=0;i<2;i++)M.box(-w/2+1+i*1.5,.06,D/2-.8,1,.9,.5,{col:0x6a8a3a,top:0x4a7a2a});flowers(ctx,w/2-1,D/2-.8,.6);
};
G.cafe=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,PAVE);
 const w=W-1.2,d=D*.5,z=-D/2+d/2+.4;M.box(0,.06,z,w,4,d,{c:C.SHOP,col:pal.w,sides:[C.SHOP,C.PLAIN,C.PLAIN,C.PLAIN]});
 M.box(0,4.06,z,w,3,d,{c:C.PLASTER,col:pal.w});M.gable(0,7.06,z,w,d,2,{cell:C.TILE,col:pal.r,wall:C.PLASTER,wcol:pal.w,axis:'x'});
 for(let i=0;i<8;i++)M.at(-w/2+w*(i+.5)/8,3.4,z+d/2+1.2,0,m=>m.box(0,0,0,w/8,.08,2.4,{col:i%2?WHITE:pal.a}));
 for(let i=0;i<3;i++)parasol(M,-w/3+i*w/3,D/2-1.8,i%2?pal.a:WHITE);N.box(0,4.3,z+d/2+.05,w*.4,.6,.05,{col:0xffb060});
 hedge(M,-W/2+.4,D/2-.3,W/2-.4,D/2-.1,.7);
};
G.supermarche=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,PAVE);
 const w=W-2,d=D*.48,z=-D/2+d/2+1;M.box(0,.06,z,w,6,d,{c:C.METAL,col:pal.w,sides:[C.SHOP,C.METAL,C.METAL,C.METAL],t:C.FLAT,top:0xc8c8c8});
 M.box(0,6.06,z,w+.4,.8,d+.4,{col:pal.a});M.box(0,.06,z+d/2+2,w*.6,.2,4,{col:0xcccccc});M.box(0,3.5,z+d/2+2,w*.6,.3,4,{col:WHITE});
 for(const x of [-w*.28,w*.28])M.box(x,.06,z+d/2+3.8,.25,3.5,.25,{col:0x9a9a9a});
 N.box(0,4.6,z+d/2+.06,w*.4,1.2,.06,{col:ctx.neon||0xff6040});for(let i=0;i<4;i++)for(let j=0;j<3;j++)ac(M,-w/3+i*w/4.5,6.86,z-d/4+j*2.5);
 parkingLines(M,-W/2+1,z+d/2+5,W/2-1,D/2-1,'x');for(let i=0;i<6;i++)if(R()<.7)car(ctx,-W/2+2.5+i*2.6*1.4,D/2-3.5,R()<.5?0:Math.PI);
};
G.centrecommercial=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,PAVE);
 const w=W*.8,d=D*.5,z=-D/2+d/2+2;M.box(0,.06,z,w,9,d,{c:C.METAL,col:pal.w,sides:[C.SHOP,C.METAL,C.METAL,C.METAL],t:C.FLAT,top:0xc0c0c0});
 M.box(0,.06,z+d/2+.5,w*.3,12,4,{c:C.OFFICE,col:GLASS});M.box(0,12.06,z+d/2+.5,w*.32,.6,4.4,{col:WHITE});M.dome(0,9.06,z,8,4,{col:0x9fc8e0});
 for(let i=0;i<6;i++)ac(M,-w/2+4+i*(w-8)/5,9.06,z-d/3);N.box(0,10,z+d/2+2.55,w*.25,1.4,.06,{col:pal.a});
 parkingLines(M,-W/2+2,z+d/2+4,W/2-2,D/2-2,'x');for(let i=0;i<14;i++)if(R()<.65)car(ctx,-W/2+3.5+i*3.6,D/2-5,R()<.5?0:Math.PI);
 for(let i=0;i<6;i++)tree(ctx,-W/2+2+i*(W-4)/5,D/2-1.2,.8,'BirchTree');
};
G.bureaux=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,PAVE);
 const fl=5+Math.floor(R()*5),w=W-1.4,d=D-2,h=fl*3.4;M.box(0,.06,-.3,w,4.4,d,{c:C.OFFICE,col:mix(0xb8d0e0,pal.w,.3)});
 M.box(0,4.46,-.3,w,h-4.4,d,{c:pick(R,[C.MODERN,C.OFFICE,C.MODERN]),col:pal.w});M.box(0,h+.06,-.3,w+.3,.5,d+.3,{col:shade(pal.w,.85)});
 M.box(-w*.2,h+.56,-.8,w*.4,2.6,d*.4,{c:C.METAL,col:0xbcc0c4});ac(M,w*.25,h+.56,1);
 M.box(0,3.3,-.3+d/2+1,4,.2,2,{col:WHITE});N.box(0,3.65,-.3+d/2+.05,3.2,.5,.04,{col:pal.a});
};
G.tourbureaux=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,PAVE);
 const fl=16+Math.floor(R()*16),h=fl*3.6,w=W-5,d=D-5,glassCol=mix(0x7fa8c8,pal.w,.2),round=R()<.35;
 M.box(0,.06,0,w+2,5,d+2,{c:C.OFFICE,col:0xcfe0ea});M.box(0,5.06,0,w+2.4,.5,d+2.4,{col:0xd8dcdf});
 if(round){M.cyl(0,5.56,0,w/2,h-5,{seg:24,c:C.OFFICE,col:glassCol,t:C.FLAT,top:0xb0b0b0});M.cyl(0,h+.56,0,w/2+.3,.6,{seg:24,col:0xd0d0d0})}
 else{M.box(0,5.56,0,w,h-5,d,{c:C.OFFICE,col:glassCol,t:C.FLAT,top:0xb0b0b0});for(let k=1;k<4;k++)M.box(0,5.56+k*(h-5)/4,0,w+.3,.35,d+.3,{col:0xdfe3e6});M.box(0,h+.56,0,w+.4,1.2,d+.4,{col:0xd0d4d8})}
 M.box(w*.15,h+1.7,0,w*.4,3,d*.4,{c:C.METAL,col:0xbfc4c8});antenna(M,-w*.2,h+1.7,0,8);N.box(0,h+.9,(round?w/2:d/2)+.25,w*.5,.8,.04,{col:pal.a});
 for(const x of [-W/2+1.5,W/2-1.5])for(const z of [-D/2+1.5,D/2-1.5])tree(ctx,x,z,.8,'BirchTree');
};
G.siege=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,PAVE);
 const fl=24+Math.floor(R()*20),fh=3.6,glassCol=mix(0x6a8ab0,pal.w,.25),tw=R()*.03+.012,w=W-6;
 M.box(0,.06,0,W-2,6,D-2,{c:C.OFFICE,col:0xd0e0ea});for(let i=0;i<fl;i++)M.at(0,6.06+i*fh,0,i*tw,m=>{m.box(0,0,0,w,fh,w,{c:C.OFFICE,col:glassCol,top:0xd0d4d8});m.box(0,fh-.2,0,w+.25,.2,w+.25,{col:0xe0e4e6})});
 const top=6.06+fl*fh;M.at(0,top,0,fl*tw,m=>{m.cone(0,0,0,w*.6,8,{seg:4,col:0xd8dde2})});M.box(0,top+7,0,.3,12,.3,{col:0xdddddd});N.sphere(0,top+19,0,.4,{col:0xff3030});
 N.box(0,5,(D-2)/2+.03,(W-2)*.4,.8,.04,{col:pal.a});
};
G.usine=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,0xa8a49c);
 const w=W-2,d=D*.6,z=-D/2+d/2+1,n=Math.max(2,Math.round(w/5));
 M.box(0,.06,z,w,5,d,{c:C.METAL,col:pal.w==0xf4f4f0?0xd0d4d8:mix(pal.w,0xc0c4c8,.5),top:false});M.flat(-w/2,z-d/2,w/2,z+d/2,5.05,C.FLAT,0x9a9a9a);
 for(let i=0;i<n;i++)M.shed(-w/2+(i+.5)*w/n,5.06,z,w/n,d,2.4,{col:0x9aa0a6,back:C.OFFICE,bcol:0xcfe0ea});
 for(let i=0;i<1+Math.floor(R()*2);i++){const x=w/2-2-i*3;M.cyl(x,.06,z-d/2-1.4,.9,16+R()*6,{seg:12,c:C.BRICKP,col:0xa05a44,top:DARK});M.cyl(x,14,z-d/2-1.4,1,.5,{seg:12,col:0xeeeeee});ctx.smoke=(ctx.smoke||[]).concat([[x,22,z-d/2-1.4]])}
 for(let i=0;i<3;i++)M.box(-w/3+i*w/3,.06,z+d/2+.04,3.6,3.8,.12,{c:C.METAL,col:0x8a9096});
 M.cyl(-w/2+2.5,.06,D/2-3.5,2,6,{seg:14,c:C.METAL,col:0xe0e2e4,top:0xcccccc});M.cyl(-w/2+7,.06,D/2-3.5,2,6,{seg:14,c:C.METAL,col:0xe0e2e4,top:0xcccccc});
 fence(M,-W/2+.3,D/2-.3,W/2-.3,D/2-.3,0x8a9096);
};
G.entrepot=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,ASPH);
 const w=W-2,d=D*.65,z=-D/2+d/2+.8;M.box(0,.06,z,w,8,d,{c:C.METAL,col:mix(pal.w,0xd0d4d8,.5),t:C.FLAT,top:0xc0c0c0});
 M.box(0,8.06,z,w+.3,.4,d+.3,{col:pal.a});for(let i=0;i<5;i++){M.box(-w/2+2.5+i*(w-5)/4,.06,z+d/2+.06,3.2,4,.1,{c:C.METAL,col:0x8a9096});M.box(-w/2+2.5+i*(w-5)/4,4.2,z+d/2+.6,3.6,.12,1.2,{col:0x707070})}
 parkingLines(M,-W/2+1,z+d/2+2,W/2-1,D/2-1,'x',4);
 for(let i=0;i<3;i++)M.at(-w/3+i*w/3,0,D/2-4,0,m=>{m.box(0,.5,0,2.4,2.6,6,{c:C.METAL,col:pick(R,[0xd04030,0x3060a0,0xe0e0e0,0x3a8a4a])});m.box(0,.5,3.8,2.3,2.2,1.8,{col:0xe8e8e8,top:0xcccccc})});
};
G.ferme=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,0x7a9a4a);
 const bx=-W/4,bz=-D/4;M.box(bx,.06,bz,8,5,10,{c:C.WOOD,col:0xa8402e});M.gable(bx,5.06,bz,8,10,3.6,{cell:C.METAL,col:0x6a6a6a,wall:C.WOOD,wcol:0xa8402e,axis:'z'});
 M.box(bx,.06,bz+5.03,3.2,3.6,.12,{col:WHITE});M.cyl(bx+6.5,.06,bz-2,1.8,9,{seg:14,c:C.METAL,col:0xc8ccd0});M.dome(bx+6.5,9.06,bz-2,1.8,1.4,{col:0xb0b4b8});
 M.box(W/4,.06,-D/3,6,3,5,{c:C.PLASTER,col:pal.w});M.gable(W/4,3.06,-D/3,6,5,2,{cell:C.TILE,col:pal.r,wall:C.PLASTER,wcol:pal.w});
 const crop=pick(R,['Wheat','Corn_1','Corn_2']);for(let x=-W/2+1.5;x<W/2-1;x+=1.4)for(let z=2;z<D/2-1;z+=1.2)ctx.props.push({m:crop,x:x+(R()-.5)*.3,z,s:.85+R()*.3,r:R()*TAU});
 fence(M,-W/2+.3,1,W/2-.3,1,0x8a6a48);for(let i=0;i<4;i++)M.box(-W/2+2+i*1.5,.06,-D/2+1.2,1.2,1,1.2,{col:0xe8d070,top:0xf0dc80});
 tree(ctx,W/2-2,-D/2+2,1.1);tree(ctx,W/2-4,-D/2+1.5,1);
};
G.mairie=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,PAVE);
 const w=W-4,d=D*.5,z=-D/2+d/2+1.2,stone=mix(0xefe6d6,pal.w,.2);
 M.box(0,.06,z,w,1.2,d,{c:C.STONE,col:shade(stone,.9)});M.box(0,1.26,z,w,8,d,{c:C.HAUSS,col:stone,sides:[C.HAUSS,C.HAUSS,C.STONE,C.HAUSS]});cornice(M,w,d,9.2,stone,.5,.4);
 M.hip(0,9.7,z,w,d,3,{cell:C.SLATE,col:0x5a6470});
 M.box(0,1.26,z+d/2+1.6,w*.4,.4,3.2,{col:stone});for(let i=0;i<6;i++)M.cyl(-w*.18+i*w*.36/5,1.66,z+d/2+2.8,.35,6.4,{seg:10,col:WHITE});
 M.box(0,8.06,z+d/2+1.6,w*.42,.8,3.4,{col:stone});M.gable(0,8.86,z+d/2+1.6,w*.42,3.4,2.2,{cell:C.STONE,col:stone,wall:C.STONE,wcol:stone,axis:'z',ov:.1});
 M.box(0,12.7,z,3.4,7,3.4,{c:C.STONE,col:stone});N.box(0,15.5,z+1.72,1.9,1.9,.05,{col:0xfff6d8});M.box(0,16.4,z+1.76,.1,.8,.03,{col:DARK});M.cone(0,19.7,z,2.6,3,{seg:4,col:0x5a6470});
 M.box(-w/2-1,.06,D/2-2,.12,10,.12,{col:0xdddddd});M.box(-w/2-.4,8.5,D/2-2,1.2,.8,.04,{col:0x3050a0});M.box(w/2+1,.06,D/2-2,.12,10,.12,{col:0xdddddd});M.box(w/2+1.6,8.5,D/2-2,1.2,.8,.04,{col:pal.a});
 for(let i=0;i<4;i++)tree(ctx,-W/2+2+i*(W-4)/3,D/2-1.4,.75,'CommonTree');lamp(M,N,-4,D/2-4);lamp(M,N,4,D/2-4);
};
G.ecole=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,GRASS);
 M.box(-W/2+6,.06,0,10,7,D-4,{c:C.MODERN,col:pal.w});M.box(2,.06,-D/2+5,W-12,7,8,{c:C.MODERN,col:pal.w});M.box(-W/2+6,7.06,0,10.4,.4,D-3.6,{col:pal.a});M.box(2,7.06,-D/2+5,W-11.6,.4,8.4,{col:pal.a});
 M.box(5,.06,6,W*.45,.07,D*.35,{col:0xc86a4a,top:0xc8704e});for(const x of [5-W*.15,5+W*.15])M.box(x,.06,6,.15,3,.15,{col:WHITE});
 M.box(2,.06,-D/2+9.5,3,3,.15,{col:0x4a6a8a});N.box(2,5.5,-D/2+9.1,6,.8,.04,{col:0xffe08a});for(let i=0;i<4;i++)tree(ctx,W/2-2,-D/2+3+i*4,.9);
};
G.hopital=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,PAVE);
 const fl=4+Math.floor(R()*3);M.box(0,.06,-D/2+7,W-3,fl*3.4,10,{c:C.MODERN,col:WHITE});M.box(-W/4,.06,2,10,fl*3.4-3.4,D*.4,{c:C.MODERN,col:WHITE});
 const h=fl*3.4+.06;M.box(0,h,-D/2+7,W-2.6,.4,10.4,{col:0x3a7ab0});M.cyl(W/4,h+.4,-D/2+7,3.4,.2,{seg:20,col:0x666666,top:0x555555});M.box(W/4,h+.62,-D/2+7,4,.02,.8,{col:WHITE});M.box(W/4,h+.62,-D/2+7,.8,.02,4,{col:WHITE});
 N.box(0,h-2,-D/2+12.06,1.4,.5,.04,{col:0xff3030});N.box(0,h-2,-D/2+12.06,.5,1.4,.04,{col:0xff3030});
 M.box(4,3.2,-D/2+13,6,.25,3,{col:WHITE});parkingLines(M,1,0,W/2-1,D/2-1,'x');for(let i=0;i<4;i++)if(R()<.7)car(ctx,2.5+i*3.6,D/2-3,0);
};
G.pompiers=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,ASPH);
 M.box(0,.06,-1,W-1.5,6,D*.6,{c:C.BRICKP,col:0xb04a36,t:C.FLAT,top:0x9a9a9a});for(let i=0;i<3;i++)M.box(-W/3+i*W/3,.06,-1+D*.3+.06,3.4,4.4,.1,{c:C.METAL,col:0xd03020});
 M.box(W/2-2.5,.06,-D/2+3,3,13,3,{c:C.BRICKP,col:0xb04a36,top:0x555555});N.box(0,5,-1+D*.3+.08,5,.6,.04,{col:0xffd040});
};
G.police=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,PAVE);M.box(0,.06,-1,W-2,7,D-4,{c:C.MODERN,col:0xe8ecf0,t:C.FLAT,top:0xb0b0b0});M.box(0,4,-1,W-1.8,.8,D-3.8,{col:0x2a4a9a});
 N.box(0,5.2,-1+(D-4)/2+.42,3,.5,.04,{col:0x4080ff});door(M,0,-1+(D-4)/2+.03,2,2.4,DARK);ctx.props.push({m:'Cop',x:-W/2+2.5,z:D/2-1.5,s:1,r:Math.PI/2,car:true});
};
G.bibliotheque=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,PAVE);const stone=mix(0xece2cc,pal.w,.3);
 M.box(0,.06,-1,W-2,1,D-4,{c:C.STONE,col:shade(stone,.9)});M.box(0,1.06,-1,W-2.6,6,D-5,{c:C.STONE,col:stone});
 for(let i=0;i<4;i++)M.cyl(-W/2+2.5+i*(W-5)/3,1.06,-1+(D-5)/2+1,.35,6,{seg:10,col:WHITE});M.box(0,7.06,-1+.5,W-2,.6,D-3.5,{col:stone});
 M.gable(0,7.66,-1+.5,W-2,D-3.5,2.2,{cell:C.STONE,col:shade(stone,.9),wall:C.STONE,wcol:stone,axis:'x',ov:.1});
};
G.musee=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,PAVE);const stone=mix(0xf2ece0,pal.w,.2);
 M.box(0,.06,-2,W-4,1.4,D-8,{c:C.STONE,col:shade(stone,.92)});M.box(0,1.46,-2,W-6,9,D-10,{c:C.STONE,col:stone});cornice(M,W-6,D-10,10.4,stone,.6,.4);
 for(let i=0;i<8;i++)M.cyl(-W/2+4+i*(W-8)/7,1.46,-2+(D-10)/2+2,.5,9,{seg:12,col:WHITE});M.box(0,10.46,-2+(D-10)/2+1.2,W-6,1,3,{col:stone});
 M.dome(0,11,-2,7,6,{col:0x7aa0a8});M.cyl(0,16.6,-2,1,2,{seg:12,col:WHITE});
 for(let i=0;i<5;i++)M.box(0,.06+i*.28,-2+(D-10)/2+4.5-i*.4,W*.5,.28,1,{col:shade(stone,.95)});
 for(const x of [-W/2+2,W/2-2])tree(ctx,x,D/2-2,1,'CommonTree');
};
G.stade=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,PAVE);
 const pw=W*.5,pd=D*.36;M.box(0,.06,0,pw+6,.1,pd+6,{col:0x3a8a3a,top:0x4a9a40});for(let i=0;i<8;i++)M.box(-pw/2+pw*(i+.5)/8,.17,0,pw/8,.01,pd,{col:i%2?0x4c9c42:0x58a84c,top:i%2?0x4c9c42:0x58a84c});
 M.box(0,.18,0,.15,.01,pd,{col:WHITE,top:WHITE});M.box(0,.18,-pd/2,pw,.01,.15,{col:WHITE,top:WHITE});M.box(0,.18,pd/2,pw,.01,.15,{col:WHITE,top:WHITE});M.box(-pw/2,.18,0,.15,.01,pd,{col:WHITE,top:WHITE});M.box(pw/2,.18,0,.15,.01,pd,{col:WHITE,top:WHITE});
 // gradins en escalier (sièges colorés) vus de l'intérieur
 const rows=7;for(let k=0;k<rows;k++){const o=4+k*1.5,y=.06+k*1.05,c=k%2?pal.a:shade(pal.a,.82);
  M.box(0,y,-pd/2-o,pw+o*2,1.05,1.5,{col:0xbdbdbd,sides:[0,0,0,0],scol:[c,0xbdbdbd,0xbdbdbd,0xbdbdbd],top:c});M.box(0,y,pd/2+o,pw+o*2,1.05,1.5,{col:0xbdbdbd,scol:[0xbdbdbd,0xbdbdbd,c,0xbdbdbd],top:c});
  M.box(-pw/2-o,y,0,1.5,1.05,pd+o*2,{col:0xbdbdbd,scol:[0xbdbdbd,c,0xbdbdbd,0xbdbdbd],top:c});M.box(pw/2+o,y,0,1.5,1.05,pd+o*2,{col:0xbdbdbd,scol:[0xbdbdbd,0xbdbdbd,0xbdbdbd,c],top:c})}
 // façade extérieure en béton et métal
 const ow=pw+2*(4+rows*1.5)+1,od=pd+2*(4+rows*1.5)+1,hh=rows*1.05+1.2;
 M.box(0,.06,-od/2,ow,hh,.6,{c:C.METAL,col:0xe2e4e6,top:0xcfcfcf});M.box(0,.06,od/2,ow,hh,.6,{c:C.METAL,col:0xe2e4e6,top:0xcfcfcf});M.box(-ow/2,.06,0,.6,hh,od,{c:C.METAL,col:0xe2e4e6,top:0xcfcfcf});M.box(ow/2,.06,0,.6,hh,od,{c:C.METAL,col:0xe2e4e6,top:0xcfcfcf});
 M.box(0,hh+.06,-od/2+3,ow,.4,7,{col:0xf0f0f0});M.box(0,hh+.06,od/2-3,ow,.4,7,{col:0xf0f0f0});
 for(const [x,z] of [[-1,-1],[1,-1],[-1,1],[1,1]]){const X=x*(ow/2-1),Z=z*(od/2-1);M.box(X,.06,Z,.6,24,.6,{col:0xb0b0b0});M.box(X,24,Z,3,1.6,.6,{col:0x707070});N.box(X,24.4,Z-z*.31,2.6,1,.02,{col:0xfffff0})}
 N.box(0,hh-1.4,od/2+.32,ow*.3,1.2,.04,{col:pal.a});
};
G.piscine=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,0xe2ddd2);
 M.box(0,.06,2,W-6,.3,D*.5,{col:0xffffff,top:0xf6f6f6});N.box(0,.37,2,W-7,.005,D*.5-1,{col:0x3ab0e0,top:0x3ab0e0});for(let i=1;i<6;i++)N.box(-W/2+3.5+i*(W-7)/6,.38,2,.08,.005,D*.5-1.2,{col:0x2080c0,top:0x2080c0});
 M.box(0,.06,-D/2+3,W-4,4,4,{c:C.MODERN,col:pal.w});for(let i=0;i<4;i++)parasol(M,-W/2+3+i*3,D/2-1.6,i%2?pal.a:WHITE);for(let i=0;i<3;i++)tree(ctx,W/2-1.6,-2+i*4,.9,'PalmTree');
};
G.studio=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,PAVE);const w=W-1.4,d=D-3;
 M.box(0,.06,-.8,w,7,d,{c:pick(R,[C.BRICK,C.CYBER,C.METAL]),col:pal.w,sides:[C.SHOP,C.BRICKP,C.BRICKP,C.BRICKP],t:C.FLAT,top:0x8a8a8a});
 M.box(0,7.06,-.8,w+.3,.4,d+.3,{col:DARK});N.box(0,5.6,-.8+d/2+.06,w*.6,.9,.05,{col:ctx.neon||0xff3fa4});N.box(-w/2+.8,1,-.8+d/2+.06,.1,5,.05,{col:ctx.neons?ctx.neons[1]:0x38f2ff});
 ac(M,-1.5,7.46,-1.5);M.box(1.6,7.46,-1.5,.6,1.6,.6,{col:DARK});M.cyl(1.6,9.06,-1.5,.9,.1,{seg:14,col:0xd0d0d0});
};
G.salleconcert=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,PAVE);
 M.box(0,.06,-D/2+7,W-4,10,12,{c:C.CYBER,col:mix(pal.w,0x2b2236,.4),t:C.FLAT,top:0x555555});M.dome(0,10.06,-D/2+7,7,4,{col:0x4a4a5a});
 M.box(0,.06,6,12,1.2,6,{col:DARK});M.box(0,1.26,4,12,6,.4,{col:0x1a1a1a});M.box(0,7.2,6,13,.5,7,{col:0x2a2a2a});for(const x of [-6,6])M.box(x,1.26,6,.3,6,.3,{col:0x444444});
 for(let i=0;i<6;i++)N.box(-5+i*2,6.8,7.5,.6,.3,.6,{col:(ctx.neons||[0xff3fa4,0x38f2ff,0xb6ff3b])[i%3]});N.box(0,8.6,-D/2+13.06,W*.5,1.2,.05,{col:pal.a});
 for(let i=0;i<5;i++)lamp(M,N,-W/2+2+i*(W-4)/4,D/2-1.2);
};
G.cinema=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,PAVE);M.box(0,.06,-1.2,W-1.4,9,D-3,{c:C.PLAIN,col:pal.w,sides:[C.SHOP,C.PLAIN,C.PLAIN,C.PLAIN],t:C.FLAT,top:0x909090});
 M.box(0,5,-1.2+(D-3)/2+1.2,W-2,.3,2.4,{col:DARK});for(let i=0;i<14;i++)N.sphere(-W/2+1.4+i*(W-2.8)/13,5,-1.2+(D-3)/2+2.38,.12,{col:0xfff0b0});
 N.box(0,6.6,-1.2+(D-3)/2+.06,W*.6,1.6,.05,{col:pal.a});M.box(0,9.06,-1.2,W-1,.5,D-2.6,{col:shade(pal.w,.8)});
};
G.arcade=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,0x2a2a32);M.box(0,.06,-1,W-1.4,6,D-3,{c:C.CYBER,col:0x2b2236,sides:[C.SHOP,C.CYBER,C.CYBER,C.CYBER],t:C.FLAT,top:0x222222});
 const ns=ctx.neons||[0xff3fa4,0x38f2ff,0xb6ff3b,0x9d5cff];for(let i=0;i<4;i++)N.box(0,1.5+i*1.2,-1+(D-3)/2+.07,W-2-i*.8,.12,.04,{col:ns[i%ns.length]});N.box(0,6.6,-1,W*.5,1.4,.3,{col:ns[0]});
};
G.parc=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,GRASS);
 const big=W>9;M.box(0,.06,0,1.8,.03,D,{col:0xd8cbb0,top:0xd8cbb0});M.box(0,.06,0,W,.03,1.8,{col:0xd8cbb0,top:0xd8cbb0});
 if(big){M.cyl(0,.06,0,4.5,.08,{seg:24,col:0xd8cbb0,top:0xd8cbb0});M.cyl(W/4,.04,-D/4,W/6,.1,{seg:24,col:0x8a7a5a,top:0x8a7a5a});N.cyl(W/4,.15,-D/4,W/6-.4,.01,{seg:24,col:0x3a8ab0,top:0x3a8ab0});ctx.props.push({m:'Lilypad',x:W/4+1,z:-D/4,s:1,r:0},{m:'Lilypad',x:W/4-1.5,z:-D/4+1,s:.8,r:1})}
 const fx=0,fz=0;M.cyl(fx,.06,fz,big?2.4:1.6,.5,{seg:20,c:C.STONE,col:0xe0dcd2,top:0x7ab0d0});M.cyl(fx,.56,fz,.3,1.2,{seg:10,col:0xe0dcd2});N.cyl(fx,1.7,fz,.5,.3,{seg:12,col:0xbfe6ff,top:0xdff4ff});
 for(const [x,z,r] of [[2.2,2.2,0],[-2.2,-2.2,Math.PI],[2.2,-2.2,Math.PI/2],[-2.2,2.2,-Math.PI/2]])bench(M,x*(big?2:1),z*(big?2:1),r);
 lamp(M,N,1.4,D/2-1.2,3.6);lamp(M,N,-1.4,-D/2+1.2,3.6);
 const n=big?14:5;for(let i=0;i<n;i++){let x,z;do{x=(R()-.5)*(W-2);z=(R()-.5)*(D-2)}while(Math.abs(x)<2||Math.abs(z)<2||(big&&Math.hypot(x-W/4,z+D/4)<W/6+1));tree(ctx,x,z,.9+R()*.4)}
 for(let i=0;i<n;i++){const x=(R()-.5)*(W-2),z=(R()-.5)*(D-2);if(Math.abs(x)>1.5&&Math.abs(z)>1.5)R()<.5?bush(ctx,x,z):flowers(ctx,x,z)}
};
G.place=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,0xd8d0c2,0);
 M.cyl(0,.06,0,2.6,.6,{seg:24,c:C.STONE,col:0xd8d2c6,top:0x6aa8c8});M.cyl(0,.66,0,.5,1.8,{seg:12,col:0xd8d2c6});M.cyl(0,2.4,0,1.2,.2,{seg:16,col:0xd8d2c6,top:0x6aa8c8});N.cyl(0,2.6,0,.25,.6,{seg:8,col:0xdff4ff});
 for(let i=0;i<4;i++){const a=i*Math.PI/2+Math.PI/4;bench(M,Math.cos(a)*5,Math.sin(a)*5,-a+Math.PI/2);tree(ctx,Math.cos(a)*(W/2-1.2),Math.sin(a)*(D/2-1.2),.8,'CommonTree')}
 lamp(M,N,W/2-1,0);lamp(M,N,-W/2+1,0);
};
G.foot=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,0x5a9a40);const pw=W-4,pd=D-6;
 for(let i=0;i<8;i++)M.box(-pw/2+pw*(i+.5)/8,.06,0,pw/8,.02,pd,{col:i%2?0x4c9c42:0x58a84c,top:i%2?0x4c9c42:0x58a84c});
 for(const [x0,z0,w,d] of [[0,-pd/2,pw,.12],[0,pd/2,pw,.12],[-pw/2,0,.12,pd],[pw/2,0,.12,pd],[0,0,.12,pd]])M.box(x0,.085,z0,w,.01,d,{col:WHITE,top:WHITE});
 M.cyl(0,.08,0,3,.012,{seg:24,col:WHITE,top:0x58a84c});for(const s of [-1,1]){M.box(s*pw/2,.06,0,.15,2.4,.15,{col:WHITE});M.box(s*pw/2,.06,-3.6,.12,2.4,.12,{col:WHITE});M.box(s*pw/2,.06,3.6,.12,2.4,.12,{col:WHITE});M.box(s*pw/2,2.4,0,.12,.12,7.3,{col:WHITE})}
 for(let i=0;i<4;i++)M.box(-pw/3+i*pw/4.5,.06,D/2-1.6,pw/5,.9,1.4,{col:pal.a});
};
G.basket=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,GRASS);M.box(0,.06,0,W-1.4,.06,D-1.4,{col:0xc0583a,top:0xc8603e});M.box(0,.06,0,W-3,.08,D-3,{col:0x3a6ab0,top:0x3a70b8});
 for(const s of [-1,1]){M.box(0,.06,s*(D/2-1.4),.15,3,.15,{col:0x666666});M.box(0,3,s*(D/2-1.5),1.6,1,.06,{col:WHITE});M.cyl(0,2.9,s*(D/2-1.9),.25,.05,{seg:10,col:0xff6020})}
 fence(M,-W/2+.3,-D/2+.3,W/2-.3,-D/2+.3,0x6a7a6a);
};
G.jeux=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,GRASS);M.cyl(0,.06,0,W/2-.6,.05,{seg:24,col:0xd8b880,top:0xe0c088});
 M.box(-1.5,.06,-1,2,2,2,{col:pal.a});M.cone(-1.5,2.06,-1,1.6,1.2,{seg:4,col:0xff8040});M.at(.5,1.5,-1,0,m=>m.box(0,0,0,1,.1,3,{col:0x40a0ff}));
 for(const x of [1.8,3])M.box(x,.06,2,.1,2.4,.1,{col:0x555555});M.box(2.4,2.4,2,1.6,.1,.1,{col:0x555555});M.box(2.1,.7,2,.4,.05,.3,{col:0xff4060});M.box(2.7,.7,2,.4,.05,.3,{col:0x40c060});
 bench(M,-W/2+1.5,D/2-1.2,0);tree(ctx,W/2-1.4,-D/2+1.4,.9);
};
G.jardin=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,GRASS);for(let i=0;i<3;i++)for(let j=0;j<2;j++){const x=-W/4+j*W/2,z=-D/3+i*D/3;M.box(x,.06,z,W/2-1.4,.4,D/3-1.4,{c:C.WOOD,col:0x8a6a48,top:0x5a3e28});
 for(let k=0;k<6;k++)ctx.props.push({m:pick(R,['Plant_1','Plant_2','Plant_3','Flowers','Corn_1']),x:x+(R()-.5)*(W/2-2.5),z:z+(R()-.5)*(D/3-2.5),s:1,r:R()*TAU})}
 M.box(W/2-1.2,.06,D/2-1.2,1.6,2,1.2,{c:C.WOOD,col:0x7a5a3a});};
G.eolienne=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,GRASS);M.cyl(0,.06,0,.9,26,{r2:.45,seg:14,col:0xf4f4f4});M.box(0,26,0,1.2,1.2,2.8,{col:0xf0f0f0});
 const rot=new Mesher();rot.sphere(0,0,0,.6,{col:0xf4f4f4});for(let i=0;i<3;i++){rot.setMatrix(new THREE.Matrix4().makeRotationZ(i*TAU/3));rot.box(0,0,0,.6,12,.15,{col:0xf8f8f8});rot.setMatrix(null)}
 ctx.anim.push({geo:rot,x:0,y:26.6,z:1.6,axis:'z',speed:1.2+R()*.6})};
G.solaire=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,0x8a9a5a);for(let i=0;i<4;i++)for(let j=0;j<2;j++)M.at(-W/2+1.2+j*(W/2),.06,-D/2+1.6+i*(D/4),0,m=>{m.box(1.6,0,0,.1,1,.1,{col:0x888888});m.at(1.6,1.2,0,0,mm=>{mm.setMatrix(mm.m.clone().multiply(new THREE.Matrix4().makeRotationX(-.5)));mm.box(0,0,0,W/2-1.6,.06,1.6,{c:C.OFFICE,col:0x2a4a8a,top:0x1c3a78});mm.setMatrix(null)})})};
G.chateaudeau=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,GRASS);M.cyl(0,.06,0,1.4,16,{seg:14,col:0xd8d4cc});M.cyl(0,16,0,1.4,2,{r2:4.5,seg:20,col:pal.w==0xf4f4f0?0xe0e6ea:pal.w});M.cyl(0,18,0,4.5,4,{seg:20,c:C.PLAIN,col:pal.w==0xf4f4f0?0xe0e6ea:pal.w});M.dome(0,22,0,4.5,1.6,{col:shade(pal.r,1)});N.box(0,20,4.52,3,.8,.04,{col:pal.a})};
G.parking=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,ASPH);parkingLines(M,-W/2+.5,-D/2+.5,W/2-.5,-1,'x');parkingLines(M,-W/2+.5,1,W/2-.5,D/2-.5,'x');
 for(let i=0;i<Math.floor((W-1)/2.6);i++){if(R()<.6)car(ctx,-W/2+1.8+i*2.6,-D/2+2.6,0);if(R()<.6)car(ctx,-W/2+1.8+i*2.6,D/2-2.6,Math.PI)}};
G.arretbus=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,PAVE);M.box(0,.06,D/2-2,4,.1,1.6,{col:0x8a8a8a});M.box(0,2.6,D/2-2,4.4,.1,2,{col:pal.a});M.box(0,.06,D/2-2.8,4,2.5,.06,{col:0xbcd8e6});
 for(const x of [-2,2])M.box(x,.06,D/2-2.8,.08,2.6,.08,{col:0x555555});bench(M,0,D/2-2.4,0);N.box(2.4,1.2,D/2-1.4,.6,1.6,.06,{col:0xfff0c0});tree(ctx,-W/2+1.5,-D/2+1.5,.9);tree(ctx,W/2-1.5,-D/2+1.5,.9);bush(ctx,0,-D/2+1.4)};
G.kiosque=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,GRASS);M.cyl(0,.06,0,3.4,.6,{seg:8,c:C.STONE,col:0xe0dad0});for(let i=0;i<8;i++){const a=i/8*TAU;M.cyl(Math.sin(a)*3,.66,Math.cos(a)*3,.12,3,{seg:6,col:WHITE})}
 M.cyl(0,3.66,0,3.6,.3,{seg:8,col:WHITE});M.cone(0,3.96,0,3.8,2.4,{seg:8,col:pal.r});M.sphere(0,6.4,0,.25,{col:0xd4af37});for(let i=0;i<4;i++)bench(M,Math.sin(i*1.57)*5.5,Math.cos(i*1.57)*5.5,i*1.57);};
G.granderoue=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,PAVE);const r=W*.36,h=r+3;
 for(const s of [-1,1]){M.beam(-r*.55,.06,s*1.2,0,h,s*1.2,.5,0xe8e8e8);M.beam(r*.55,.06,s*1.2,0,h,s*1.2,.5,0xe8e8e8)}
 const wh=new Mesher();const n=16;for(let i=0;i<n;i++){const a=i/n*TAU,b=(i+1)/n*TAU;for(const s of [-.9,.9]){wh.beam(Math.cos(a)*r,Math.sin(a)*r,s,Math.cos(b)*r,Math.sin(b)*r,s,.25,0xf0f0f0);wh.beam(0,0,s,Math.cos(a)*r,Math.sin(a)*r,s,.12,0xdddddd)}
  wh.box(Math.cos(a)*r,Math.sin(a)*r-2.2,0,1.8,1.8,1.6,{col:[0xff5470,0x3fb6ff,0xf5b82e,0x4cc47f][i%4]})}
 wh.cyl(0,0,-1.2,.6,2.4,{seg:10,col:0x999999});ctx.anim.push({geo:wh,x:0,y:h,z:0,axis:'z',speed:.12});
 M.box(0,.06,D/2-2,6,2.6,2.4,{c:C.SHOP,col:pal.w});N.box(0,2.2,D/2-.78,4,.4,.04,{col:pal.a})};
G.statue=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,0xd8d0c2);M.box(0,.06,0,3,2,3,{c:C.STONE,col:0xd8d2c6});M.box(0,2.06,0,3.4,.3,3.4,{col:0xe2ddd2});
 const g=0x6a8a7a;M.cyl(-.35,2.36,0,.32,2.2,{seg:8,col:g});M.cyl(.35,2.36,0,.32,2.2,{seg:8,col:g});M.cyl(0,4.5,0,.7,2.4,{seg:10,col:g,r2:.8});M.sphere(0,7.5,0,.6,{col:g});M.beam(.8,6.5,0,1.8,8.4,0,.3,g);
 for(let i=0;i<4;i++)tree(ctx,(i%2?1:-1)*(W/2-1.4),(i<2?1:-1)*(D/2-1.4),.75,'CommonTree')};
G.obelisque=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,0xd8d0c2);M.box(0,.06,0,4,1,4,{c:C.STONE,col:0xd0c8b8});M.cyl(0,1.06,0,1.3,18,{seg:4,r2:.8,rot:Math.PI/4,col:0xe0d4bc});M.cone(0,19.06,0,1.15,2,{seg:4,col:0xd4af37});
 for(let i=0;i<4;i++)lamp(M,N,(i%2?1:-1)*(W/2-1),(i<2?1:-1)*(D/2-1),3.6)};
/* ----- Onirique ----- */
G.holo=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,0x2a2440);const ns=[0x8b5cf6,0x3fd0c9,0xff9ad9];
 M.cyl(0,.06,0,W*.32,4,{seg:6,c:C.CYBER,col:0x2b2236});const h=30+R()*16;M.cyl(0,4.06,0,W*.22,h,{seg:6,r2:W*.12,c:C.CYBER,col:0x3a3058});
 for(let i=0;i<6;i++)N.cyl(0,6+i*h/6.5,0,W*(.24-i*.016),.35,{seg:6,col:ns[i%3],top:false});N.sphere(0,h+6,0,1.4,{col:0xffffff});
 const ring=new Mesher();for(let i=0;i<24;i++){const a=i/24*TAU;ring.box(Math.cos(a)*W*.42,0,Math.sin(a)*W*.42,.8,.25,.3,{col:ns[i%3]})}ctx.animN=(ctx.animN||[]).concat([{geo:ring,x:0,y:h*.6,z:0,axis:'y',speed:.5}])};
G.dome=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,0x4a4060);M.cyl(0,.06,0,W*.42,1.2,{seg:28,c:C.STONE,col:0xe8e0f8});M.dome(0,1.26,0,W*.4,W*.32,{seg:28,rings:10,c:C.OFFICE,col:0xc8b0ff});
 for(let i=0;i<10;i++){const a=i/10*TAU;N.box(Math.cos(a)*W*.44,.3,Math.sin(a)*W*.44,.5,.5,.5,{col:[0x8b5cf6,0x3fd0c9,0xff9ad9][i%3]})}N.sphere(0,1.3+W*.32,0,.8,{col:0xffe8ff})};
G.arche=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,0x9ab89a);const r=W*.34;for(let i=0;i<14;i++){const a=i/14*Math.PI,b=(i+1)/14*Math.PI;M.beam(Math.cos(a)*r,Math.sin(a)*r*1.3,0,Math.cos(b)*r,Math.sin(b)*r*1.3,0,1,i%2?0xf3e8ff:0xd9c8ff)}
 for(let i=0;i<7;i++)N.sphere(Math.cos(i/6*Math.PI)*r,Math.sin(i/6*Math.PI)*r*1.3+.8,0,.3,{col:[0x8b5cf6,0x3fd0c9,0xff9ad9][i%3]});for(let i=0;i<6;i++)flowers(ctx,(R()-.5)*W*.8,(R()-.5)*D*.8,1)};
G.iles=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,0x7fb58a);for(let i=0;i<4;i++){const x=(R()-.5)*W*.5,z=(R()-.5)*D*.5,y=5+i*3.5+R()*2,r=2+R()*1.6;
 M.cone(x,y-3,z,r,3,{seg:9,col:0x8a6a5a});M.cyl(x,y-3+2.98,z,r,.4,{seg:9,col:0x6fb070,top:0x7fc080});N.sphere(x,y-3.4,z,.35,{col:0xc4a2ff});ctx.props.push({m:pick(R,['Willow_1','BirchTree_2','CommonTree_3']),x,z,y:y-2.6,s:.35,r:R()*TAU})}};

/* ---------- Catalogue ---------- */
export const CATS=[
 {id:'res',name:'Résidentiel',icon:'🏠'},{id:'com',name:'Commerces',icon:'🛍️'},{id:'off',name:'Bureaux',icon:'🏢'},{id:'sky',name:'Gratte-ciel',icon:'🏙️'},{id:'ind',name:'Industrie',icon:'🏭'},
 {id:'pub',name:'Services',icon:'🏛️'},{id:'cul',name:'Culture',icon:'🎵'},{id:'lei',name:'Loisirs',icon:'🌳'},{id:'nrj',name:'Énergie',icon:'⚡'},{id:'mon',name:'Monuments',icon:'🗿'},{id:'oni',name:'Onirique',icon:'✦',prem:true}];
export const TYPES=[
 ['pavillon','Pavillon','res',1,1,'Maison individuelle avec jardin, toit à deux pans ou en croupe.'],
 ['chalet','Chalet','res',1,1,'Bois, pierre et grand avant-toit.'],
 ['maisonsdeville','Maisons de ville','res',1,2,'Rangée de maisons mitoyennes colorées.'],
 ['villa','Villa moderne','res',2,2,'Volumes décalés, baies vitrées et piscine.'],
 ['immeuble','Petit immeuble','res',1,1,'3 à 5 étages, commerces au rez-de-chaussée.'],
 ['haussmann','Haussmannien','res',2,1,'Pierre de taille, balcons filants, toit mansardé.'],
 ['residence','Résidence','res',2,2,'Grand ensemble en L ou en U avec balcons.'],
 ['tourres','Tour d’habitation','res',1,1,'12 à 22 étages.'],
 ['gratteciel','Gratte-ciel','res',2,2,'Jusqu’à 50 étages, retraits successifs.'],
 ['boutique','Boutique','com',1,1,'Commerce avec store banne et enseigne.'],
 ['cafe','Café terrasse','com',1,1,'Parasols et terrasse.'],
 ['supermarche','Supermarché','com',2,2,'Grande surface et parking.'],
 ['centrecommercial','Centre commercial','com',3,3,'Galerie vitrée, dôme et grand parking.'],
 ['bureaux','Bureaux','off',1,1,'5 à 10 étages.'],
 ['tourbureaux','Tour de bureaux','off',2,2,'Mur-rideau, carrée ou ronde.'],
 ['siege','Tour signature','off',2,2,'Tour vrillée et flèche.'],
 ['usine','Usine','ind',2,2,'Toits en dents de scie, cheminées.'],
 ['entrepot','Entrepôt','ind',2,2,'Quais de chargement et camions.'],
 ['ferme','Ferme','ind',2,2,'Grange, silo et cultures.'],
 ['parlement','Parlement','pub',4,2,'Palais à coupole, portique et drapeaux.'],
 ['mairie','Mairie','pub',2,2,'Colonnade, fronton et beffroi.'],
 ['ecole','École','pub',2,2,'Cour et préau.'],
 ['hopital','Hôpital','pub',2,2,'Héliport sur le toit.'],
 ['pompiers','Caserne de pompiers','pub',2,1,'Tour d’entraînement.'],
 ['police','Commissariat','pub',1,1,''],
 ['bibliotheque','Bibliothèque','pub',1,1,'Colonnes et fronton.'],
 ['musee','Musée','cul',2,2,'Coupole et grand escalier.'],
 ['studio','Studio son','cul',1,1,'Enseigne néon, cabine sur le toit.'],
 ['salleconcert','Salle de concert','cul',2,2,'Scène extérieure et projecteurs.'],
 ['cinema','Cinéma','cul',1,1,'Marquise à ampoules.'],
 ['radio','Radio','cul',2,2,'Studio et pylône d’antenne : la musique de la ville.'],
 ['arcade','Salle d’arcade','cul',1,1,'Néons partout.'],
 ['parc','Square','lei',1,1,'Fontaine, bancs, arbres.'],
 ['grandparc','Grand parc','lei',2,2,'Étang, allées et bosquets.'],
 ['place','Place pavée','lei',1,1,'Fontaine et terrasses.'],
 ['jeux','Aire de jeux','lei',1,1,''],
 ['jardin','Jardins partagés','lei',1,1,''],
 ['basket','Terrain de basket','lei',1,1,''],
 ['foot','Terrain de foot','lei',2,1,''],
 ['piscine','Piscine','lei',2,2,''],
 ['stade','Stade','lei',3,3,'Tribunes et pylônes d’éclairage.'],
 ['kiosque','Kiosque à musique','lei',1,1,''],
 ['granderoue','Grande roue','lei',2,2,'Elle tourne.'],
 ['parking','Parking','lei',1,1,''],
 ['arretbus','Arrêt de bus','lei',1,1,''],
 ['eolienne','Éolienne','nrj',1,1,'Les pales tournent.'],
 ['solaire','Centrale solaire','nrj',1,1,''],
 ['chateaudeau','Château d’eau','nrj',1,1,''],
 ['statue','Statue','mon',1,1,''],
 ['obelisque','Obélisque','mon',1,1,''],
 ['holo','Tour hologramme','oni',1,1,'Anneaux de lumière tournants.',true],
 ['dome','Dôme sonore','oni',2,2,'',true],
 ['arche','Arche des rêves','oni',1,1,'',true],
 ['iles','Îles flottantes','oni',2,2,'',true]
].map(([id,name,cat,w,d,desc,prem])=>({id,name,cat,w,d,desc,prem:!!prem}));

/* Parlement : long palais néoclassique, coupole centrale, colonnade et grand escalier */
G.parlement=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,PAVE);const stone=mix(0xf0e8da,pal.w,.12),w=W-6,d=D-8,z=-1.5;
 M.box(0,.06,z,w+2,1.6,d+2,{c:C.STONE,col:shade(stone,.88)});
 M.box(0,1.66,z,w,10,d,{c:C.HAUSS,col:stone,sides:[C.HAUSS,C.HAUSS,C.STONE,C.HAUSS]});cornice(M,w,d+1.5*0,11.66,stone,.6,.5);M.box(0,12.26,z,w-1,1.2,d-1,{c:C.STONE,col:stone});
 for(const sx of [-1,1]){M.box(sx*(w/2-5),1.66,z+d/2+.5,10,11.5,1.4,{c:C.STONE,col:shade(stone,1.03)});M.hip(sx*(w/2-5),13.16,z,10,d,2.4,{cell:C.SLATE,col:0x4a5560})}
 // portique
 const pw=16;M.box(0,.06,z+d/2+4.6,pw+4,1.6,9.2,{c:C.STONE,col:shade(stone,.9)});for(let i=0;i<7;i++)M.box(0,.06+i*.22,z+d/2+9-i*.5,pw+4,.22,1,{col:shade(stone,.95)});
 for(let i=0;i<8;i++)M.cyl(-pw/2+i*pw/7,1.66,z+d/2+4.2,.55,9.4,{seg:12,col:WHITE});
 M.box(0,11.06,z+d/2+3,pw+1,1,5.4,{col:stone});M.gable(0,12.06,z+d/2+3,pw+1,5.4,3.4,{cell:C.STONE,col:stone,wall:C.STONE,wcol:stone,axis:'z',ov:.15});
 // coupole
 M.cyl(0,13.46,z,6.2,4,{seg:24,c:C.STONE,col:stone});for(let i=0;i<16;i++){const a=i/16*TAU;M.cyl(Math.cos(a)*6.5,13.46,z+Math.sin(a)*6.5,.25,4,{seg:6,col:WHITE})}
 M.dome(0,17.46,z,6.6,6,{seg:24,col:0x5f8a80});M.cyl(0,23.3,z,.9,2.2,{seg:10,col:stone});M.cone(0,25.5,z,1,1.2,{seg:10,col:0x5f8a80});
 M.box(0,26.6,z,.08,4,.08,{col:0xdddddd});M.box(.75,29.4,z,1.5,1,.04,{col:0x3050a0});
 N.box(0,1.7,z+d/2+.06,pw-2,.1,.05,{col:0xfff0c8});
 for(const sx of [-1,1]){M.box(sx*12,.06,D/2-3,.14,12,.14,{col:0xdddddd});M.box(sx*12+.7,10.4,D/2-3,1.4,1,.04,{col:sx<0?0x3050a0:pal.a})}
 for(let i=0;i<8;i++)tree(ctx,-W/2+3+i*(W-6)/7,D/2-1.2,.7,'CommonTree');lamp(M,N,-6,D/2-6);lamp(M,N,6,D/2-6);
 for(let i=0;i<4;i++){bench(M,-W/2+8+i*4,D/2-5,0);bench(M,W/2-8-i*4,D/2-5,0)}};
/* Radio : studio vitré et pylône d'antenne à feux rouges, enseigne ON AIR */
G.radio=(M,N,ctx)=>{const {R,W,D,pal}=ctx;lot(M,W,D,PAVE);
 M.box(-2,.06,2,W-8,7,D-8,{c:C.OFFICE,col:mix(0xe6e8ea,pal.w,.25),t:C.FLAT,top:0xb0b0b0});M.box(-2,7.06,2,W-7.6,.5,D-7.6,{col:pal.a});
 M.box(-2,.06,2+(D-8)/2+.6,6,3.2,1.2,{col:GLASS});N.box(-2,4.6,2+(D-8)/2+.08,5,1.2,.06,{col:0xff2a3a});
 for(let i=0;i<3;i++)M.cyl(-6+i*3,7.56,-1,.9,.3,{seg:12,col:0xdedede});M.box(-2,7.56,4,2,1.2,1.2,{col:0xcfd2d4});
 const tx=W/2-4,tz=-D/2+4,H=46;for(const [a,b] of [[-1.2,-1.2],[1.2,-1.2],[1.2,1.2],[-1.2,1.2]])M.beam(tx+a,.06,tz+b,tx+a*.15,H,tz+b*.15,.12,0xd04030);
 for(let y=3;y<H-2;y+=3){const k=1-y/H*.85,s=1.2*k;M.box(tx,y,tz,s*2,.1,s*2,{col:y%6?0xf2f2f2:0xd04030});M.beam(tx-s,y,tz-s,tx+s,y+3,tz+s,.05,0xcccccc)}
 M.box(tx,H,tz,.12,4,.12,{col:0xcccccc});for(const y of [14,28,H+4])N.box(tx,y,tz,.5,.5,.5,{col:0xff2020});
 for(const [a,b] of [[-1,0],[1,0],[0,-1]]){M.beam(tx,H*.66,tz,tx+a*(W/2-1),.1,tz+b*(D/2-1)+(b?0:2),.03,0x888888)}
 tree(ctx,-W/2+2,D/2-2,.7);tree(ctx,W/2-2,D/2-2,.7);lamp(M,N,2,D/2-2)};
G.grandparc=G.parc;
export const typeOf=id=>TYPES.find(t=>t.id===id);
/* Données d'habitants / emplois par type (pour les statistiques de la ville) */
export const STATS={pavillon:[4,0],chalet:[4,0],maisonsdeville:[12,0],villa:[5,0],immeuble:[30,6],haussmann:[60,10],residence:[160,0],tourres:[180,4],gratteciel:[500,60],
 boutique:[4,6],cafe:[0,8],supermarche:[0,40],centrecommercial:[0,180],bureaux:[0,120],tourbureaux:[0,600],siege:[0,900],usine:[0,150],entrepot:[0,60],ferme:[4,10],
 mairie:[0,60],parlement:[0,250],radio:[0,25],ecole:[0,40],hopital:[0,200],pompiers:[0,30],police:[0,30],bibliotheque:[0,12],musee:[0,30],studio:[0,10],salleconcert:[0,30],cinema:[0,15],arcade:[0,8]};

/* Construit un bâtiment : renvoie {m: Mesher (façades), n: Mesher (néons), props, anim, animN, smoke, h} */
export function generate(id,variant,pal,theme){
 const t=typeOf(id);if(!t)return null;const W=t.w*TILE,D=t.d*TILE;
 if(t.mint)return{m:new Mesher(),n:new Mesher(),props:[],anim:[],animN:[],smoke:[],h:t.h,W,D,mint:t.mint};
 const R=rng((variant*2654435761+id.length*97+id.charCodeAt(0)*13)>>>0);
 const ctx={R,W,D,pal,props:[],anim:[],trees:theme?.trees,snow:theme?.snow,neon:theme?.neon,neons:theme?.neons};
 const M=new Mesher(),N=new Mesher();
 try{G[id](M,N,ctx)}catch(e){console.error('Génération',id,e)}
 let h=0;for(let i=1;i<M.p.length;i+=3)if(M.p[i]>h)h=M.p[i];
 return{m:M,n:N,props:ctx.props,anim:ctx.anim,animN:ctx.animN||[],smoke:ctx.smoke||[],h,W,D};
}
/* Palette par défaut selon l'ambiance et la variante */
export function autoPalette(theme,variant){const r=rng(variant*7919+3);return{w:pick(r,theme.walls),r:pick(r,theme.roofs),a:theme.neons?pick(r,theme.neons):pick(r,[0x3a5a7a,0x2f7d6a,0xb5523b,0x2f6fb0,0xe0a030])}}
