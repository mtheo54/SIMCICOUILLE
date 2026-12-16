/* aux.js — second moteur de rendu (petit) pour l'aperçu du créateur de personnage et les vignettes des bâtiments. */
import * as THREE from 'three';
export const auxCanvas=document.createElement('canvas');
export const aux=new THREE.WebGLRenderer({canvas:auxCanvas,antialias:true,alpha:true,preserveDrawingBuffer:true});
aux.outputColorSpace=THREE.SRGBColorSpace;aux.toneMapping=THREE.ACESFilmicToneMapping;aux.toneMappingExposure=1.1;aux.setPixelRatio(1);
export function studio(){const s=new THREE.Scene();s.add(new THREE.HemisphereLight(0xeef4ff,0x8a8070,1.6));const d=new THREE.DirectionalLight(0xfff4e6,2.6);d.position.set(5,9,7);s.add(d);const f=new THREE.DirectionalLight(0xc8dcff,.8);f.position.set(-6,3,-4);s.add(f);return s}
