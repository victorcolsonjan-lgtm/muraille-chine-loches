// Ce qui flotte dans l'air : neige, braises, sable, spores, poussière. Un nuage de points qui suit le regard, calculé par la carte graphique.
import * as THREE from '../lib/three.module.min.js';
const SORTES = { // couleur, taille, chute, vent, éclat, opacité, frétillement
  neige: [0xffffff, 1, -1.5, 1.3, 1, .85, .7], braise: [0xff7a22, .8, 1.1, .7, 3.4, .9, 1], sable: [0xffdca0, .7, -.12, 5.5, 1, .42, .4], spore: [0xd8ff9a, .9, .16, .4, 1.7, .7, 1.2], cendre: [0xb8a8a4, 1, -.45, .9, .8, .6, .8], poussiere: [0xcfe0ff, .5, -.03, .12, .8, .34, .3] };
export function meteo(sorte, n, cube = 26, haut = 12) {
  const [c, t, chute, vent, eclat, op, fr] = SORTES[sorte], P = new Float32Array(n * 3), S = new Float32Array(n); for (let i = 0; i < n; i++) { for (let k = 0; k < 3; k++) P[i * 3 + k] = Math.random(); S[i] = Math.random(); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(P, 3)); g.setAttribute('s', new THREE.BufferAttribute(S, 1)); const un = { t: { value: 0 }, o: { value: new THREE.Vector3() }, h: { value: 400 }, c: { value: new THREE.Color(c).multiplyScalar(eclat) } };
  const m = new THREE.Points(g, new THREE.ShaderMaterial({ uniforms: un, transparent: true, depthWrite: false, blending: eclat > 1.5 ? THREE.AdditiveBlending : THREE.NormalBlending,
    vertexShader: `attribute float s; uniform float t,h; uniform vec3 o; varying float a; void main(){ vec3 B=vec3(${cube.toFixed(1)},${haut.toFixed(1)},${cube.toFixed(1)}); float v=.6+.8*s; vec3 p=position*B+vec3(${vent.toFixed(2)}*t*v+sin(t*.9+s*40.)*${fr.toFixed(2)},${chute.toFixed(2)}*t*v+sin(t*1.7+s*70.)*${(fr * .3).toFixed(2)},cos(t*.7+s*55.)*${fr.toFixed(2)}+t*${(vent * .3).toFixed(2)}); p=mod(p-o+B*.5,B)-B*.5+o; vec4 w=viewMatrix*vec4(p,1.); float d=-w.z; a=smoothstep(.35,1.6,d)*smoothstep(B.x*.5,B.x*.3,d)*(.45+.55*s); gl_Position=projectionMatrix*w; gl_PointSize=clamp(h*${(t * .034).toFixed(4)}*(.5+s)/max(d,.2),1.,h*.022); }`,
    fragmentShader: `uniform vec3 c; varying float a; void main(){ float r=length(gl_PointCoord-.5)*2.; if(r>1.)discard; gl_FragColor=vec4(c,a*${op.toFixed(2)}*(1.-r)*(1.-r*.3)); }` }));
  m.frustumCulled = false; m.renderOrder = 6; m.userData.avancer = (T, cam, H) => { un.t.value = T; un.o.value.copy(cam.position); un.h.value = H; }; return m;
}
