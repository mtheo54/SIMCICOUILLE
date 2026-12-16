/* util.js — petits outils partagés : aléatoire déterministe, bruit, maths, DOM. */
export const $=s=>document.querySelector(s);
export const $$=s=>[...document.querySelectorAll(s)];
export const esc=s=>String(s).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
export const hash=s=>{let h=2166136261;for(const ch of String(s)){h^=ch.charCodeAt(0);h=Math.imul(h,16777619)}return h>>>0};
export const rng=seed=>{let a=seed>>>0;return()=>{a=a+0x6D2B79F5|0;let t=Math.imul(a^a>>>15,1|a);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296}};
export const clamp=(v,a,b)=>Math.max(a,Math.min(b,v));
export const lerp=(a,b,t)=>a+(b-a)*t;
export const smooth=(a,b,v)=>{const t=clamp((v-a)/(b-a),0,1);return t*t*(3-2*t)};
export const TAU=Math.PI*2;
export const angDiff=(a,b)=>Math.atan2(Math.sin(a-b),Math.cos(a-b));
export const pick=(r,a)=>a[Math.floor(r()*a.length)%a.length];
export const hex=n=>'#'+(n>>>0).toString(16).padStart(6,'0');
export const initials=n=>String(n).replace(/[^\p{L}\p{N} ]/gu,' ').trim().split(/\s+/).map(w=>w[0]).join('').slice(0,2).toUpperCase()||'?';
export const MOBILE=matchMedia('(pointer:coarse)').matches||/Android|iPhone|iPad|Mobile/i.test(navigator.userAgent);

/* Bruit de valeur 2D lissé + fBm, déterministe */
function h2(a,b){let n=Math.imul(a,374761393)+Math.imul(b,668265263)|0;n=Math.imul(n^n>>>13,1274126177);return((n^n>>>16)>>>0)/4294967296}
export function vn(x,y){const xi=Math.floor(x),yi=Math.floor(y),xf=x-xi,yf=y-yi;const u=xf*xf*(3-2*xf),v=yf*yf*(3-2*yf);
 return(h2(xi,yi)*(1-u)+h2(xi+1,yi)*u)*(1-v)+(h2(xi,yi+1)*(1-u)+h2(xi+1,yi+1)*u)*v}
export function fbm(x,y,o=4){let s=0,a=.5,f=1,t=0;for(let i=0;i<o;i++){s+=a*vn(x*f+i*17.3,y*f-i*9.1);t+=a;a*=.5;f*=2.02}return s/t}
export function ridged(x,y,o=5){let s=0,a=.5,f=1,t=0;for(let i=0;i<o;i++){const n=1-Math.abs(vn(x*f+i*31.7,y*f+i*11.3)*2-1);s+=a*n*n;t+=a;a*=.5;f*=2.05}return s/t}

export function canvas(w,h=w){const c=document.createElement('canvas');c.width=w;c.height=h;return c}

/* Distance d'un point à un segment (2D) */
export function segDist(px,pz,ax,az,bx,bz){const dx=bx-ax,dz=bz-az,L=dx*dx+dz*dz||1;const t=clamp(((px-ax)*dx+(pz-az)*dz)/L,0,1);return Math.hypot(px-ax-dx*t,pz-az-dz*t)}

/* anciens navigateurs : roundRect sur canvas */
if(typeof CanvasRenderingContext2D!=='undefined'&&!CanvasRenderingContext2D.prototype.roundRect)CanvasRenderingContext2D.prototype.roundRect=function(x,y,w,h,r){r=Math.min(typeof r==='number'?r:(r&&r[0])||0,w/2,h/2);this.moveTo(x+r,y);this.arcTo(x+w,y,x+w,y+h,r);this.arcTo(x+w,y+h,x,y+h,r);this.arcTo(x,y+h,x,y,r);this.arcTo(x,y,x+w,y,r);this.closePath();return this};
