/* aux.js — second moteur de rendu (petit), créé seulement quand on en a besoin :
   aperçu du créateur de personnage et vignettes des bâtiments. */
import * as THREE from '../vendor/three.module.min.js';
export const auxCanvas=document.createElement('canvas');
let R=null;
export function getAux(){if(!R){R=new THREE.WebGLRenderer({canvas:auxCanvas,antialias:true,alpha:true,preserveDrawingBuffer:true});
 R.outputColorSpace=THREE.SRGBColorSpace;R.toneMapping=THREE.ACESFilmicToneMapping;R.toneMappingExposure=1.1;R.setPixelRatio(1)}return R}
export function studio(){const s=new THREE.Scene();s.add(new THREE.HemisphereLight(0xeef4ff,0x8a8070,1.6));const d=new THREE.DirectionalLight(0xfff4e6,2.6);d.position.set(5,9,7);s.add(d);const f=new THREE.DirectionalLight(0xc8dcff,.8);f.position.set(-6,3,-4);s.add(f);return s}
