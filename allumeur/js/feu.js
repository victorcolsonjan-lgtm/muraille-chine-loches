// Lasers, étincelles, boules de feu, poussière de vitesse.
import * as THREE from '../lib/three.module.min.js';
import { BRUIT, LISSE } from './cuisson.js';
const Z = new THREE.Vector3(0, 0, 1), Q = new THREE.Quaternion(), M = new THREE.Matrix4(), E = new THREE.Vector3(), D = new THREE.Vector3();
const hasard = () => new THREE.Vector3(Math.random() * 2 - 1, Math.random() * 2 - 1, Math.random() * 2 - 1).normalize();
export class Lasers {
  constructor(scene, n = 160) { this.t = []; this.n = n; this.m = new THREE.InstancedMesh(new THREE.BoxGeometry(1, 1, 1), new THREE.MeshBasicMaterial(), n); this.m.frustumCulled = false; this.c = new THREE.Color(); for (let i = 0; i < n; i++) this.m.setColorAt(i, this.c); this.m.count = 0; scene.add(this.m); }
  tirer(p, v, couleur, ami, degats, vie = 1.5, gros = 1) { if (this.t.length >= this.n) this.t.shift(); this.t.push({ p: p.clone(), o: p.clone(), v: v.clone(), c: couleur, ami, degats, vie, gros }); }
  agrandir(n) { if (n <= this.n) return; const m = this.m, s = m.parent; this.m = new THREE.InstancedMesh(m.geometry, m.material, n); this.m.frustumCulled = false; for (let i = 0; i < n; i++) this.m.setColorAt(i, this.c); this.m.count = 0; this.n = n; s.add(this.m); m.removeFromParent(); m.dispose(); }
  avancer(dt, toucher, oeil) {
    for (const l of this.t) { l.o.copy(l.p); l.p.addScaledVector(l.v, dt); l.vie -= dt; if (toucher(l)) l.vie = 0; }
    this.t = this.t.filter(l => l.vie > 0); let i = 0;
    for (const l of this.t) { D.copy(l.v).normalize(); Q.setFromUnitVectors(Z, D); const pres = Math.max(.12, Math.min(1, l.p.distanceTo(oeil) / 130)); M.compose(l.p, Q, E.set(.24 * l.gros * pres, .24 * l.gros * pres, 24 * l.gros)); this.m.setMatrixAt(i, M); this.m.setColorAt(i, this.c.set(l.c).multiplyScalar(l.gros > 1 ? 2 : 2.6)); i++; }
    this.m.count = i; this.m.instanceMatrix.needsUpdate = true; this.m.instanceColor.needsUpdate = true;
  }
  vider() { this.t = []; this.m.count = 0; }
}
export class Feux { // genre 0 : étincelle, 1 : boule de feu qui devient fumée
  constructor(scene, n = 1100) {
    this.n = n; this.i = 0; this.v = new Float32Array(n * 3); this.vie = new Float32Array(n); this.dur = new Float32Array(n).fill(1); const g = this.g = new THREE.BufferGeometry(), a = (k, s) => { const b = new THREE.BufferAttribute(new Float32Array(n * s), s); b.setUsage(THREE.DynamicDrawUsage); g.setAttribute(k, b); return b.array; };
    this.p = a('position', 3); this.c = a('c', 3); this.s = a('s', 4); // taille, âge, genre, graine
    this.m = new THREE.Points(g, new THREE.ShaderMaterial({ transparent: true, depthWrite: false, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor, uniforms: { h: { value: 500 } },
      vertexShader: 'attribute vec3 c; attribute vec4 s; uniform float h; varying vec3 k; varying vec4 q; void main(){ k=c; q=s; vec4 w=modelViewMatrix*vec4(position,1.); gl_Position=projectionMatrix*w; gl_PointSize=s.y>=1.?0.:clamp(s.x*h/max(1.,-w.z)*(s.z>.5?.45+1.1*sqrt(s.y):1.-s.y*.7),1.,700.); if(s.y>=1.) gl_Position=vec4(2.,2.,2.,1.); }',
      fragmentShader: `precision highp float; varying vec3 k; varying vec4 q; ${BRUIT}
      void main(){ vec2 u=gl_PointCoord*2.-1.; float r=length(u); if(r>1.)discard; float a=q.y; if(q.z<.5){ float f=pow(1.-r,2.)*(1.-a); gl_FragColor=vec4(k*f*6.,0.); return; }
        float n=fbm(vec3(u*1.5+q.w*17.,a*1.6+q.w*9.),4); float d=lisse(1.,.25,r-n*.75)*(1.-lisse(.55,1.,a)); float ch=clamp(1.25-a*2.3-r*.45+n*.9,0.,1.); vec3 f=mix(vec3(.02,.016,.015),mix(k*2.2,vec3(5.,3.6,2.1),ch*ch),ch); gl_FragColor=vec4(f*d,d*mix(.75,.35,ch)); }` })); this.m.frustumCulled = false; scene.add(this.m);
  }
  une(p, v, c, taille, dur, genre) { const i = this.i = (this.i + 1) % this.n; this.p.set([p.x, p.y, p.z], i * 3); this.v.set([v.x, v.y, v.z], i * 3); this.c.set([c.r, c.g, c.b], i * 3); this.s.set([taille, 0, genre, Math.random()], i * 4); this.vie[i] = 0; this.dur[i] = dur; }
  impact(p, c, n = 8, f = 1) { const k = new THREE.Color(c); for (let i = 0; i < n; i++) this.une(p, hasard().multiplyScalar(30 * f + Math.random() * 60 * f), k, .7 * f, .25 + Math.random() * .35, 0); }
  boum(p, t = 1, v0) { const k = new THREE.Color(1, .42, .12), s = new THREE.Color(1, .7, .35), b = v0 || new THREE.Vector3(); this.une(p, b, new THREE.Color(2, 1.5, 1), 42 * t, .22, 0); for (let i = 0; i < 13; i++) this.une(p.clone().addScaledVector(hasard(), 3 * t), hasard().multiplyScalar(17 * t * Math.random()).add(b), k, (9 + Math.random() * 12) * t, .8 + Math.random() * 1.1, 1); for (let i = 0; i < 34; i++) this.une(p, hasard().multiplyScalar((40 + Math.random() * 130) * Math.sqrt(t)).add(b), s, 1.5 * Math.sqrt(t), .5 + Math.random() * 1.1, 0); }
  avancer(dt, h) { this.m.material.uniforms.h.value = h; for (let i = 0; i < this.n; i++) { const a = this.vie[i] += dt; const k = Math.min(1, a / this.dur[i]); this.s[i * 4 + 1] = k; if (k < 1) { const f = 1 - dt * .8; for (let j = 0; j < 3; j++) { this.p[i * 3 + j] += this.v[i * 3 + j] * dt; this.v[i * 3 + j] *= f; } } } for (const k of ['position', 'c', 's']) this.g.attributes[k].needsUpdate = true; }
}
export function poussiere(scene, n = 420) { // des grains qui s'étirent quand on va vite
  const g = new THREE.BufferGeometry(), p = new Float32Array(n * 6), b = new Float32Array(n * 2); for (let i = 0; i < n; i++) { const q = [Math.random(), Math.random(), Math.random()]; p.set(q, i * 6); p.set(q, i * 6 + 3); b[i * 2 + 1] = 1; } g.setAttribute('position', new THREE.BufferAttribute(p, 3)); g.setAttribute('b', new THREE.BufferAttribute(b, 1));
  const un = { o: { value: new THREE.Vector3() }, v: { value: new THREE.Vector3() }, f: { value: 1 } }, m = new THREE.LineSegments(g, new THREE.ShaderMaterial({ transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, uniforms: un,
    vertexShader: LISSE + 'attribute float b; uniform vec3 o,v; varying float a; void main(){ float L=320.; vec3 q=(fract(position-o/L)-.5)*L; a=lisse(.5,.25,length(q)/L)*lisse(8.,30.,length(q)); q+=o-v*b; a*=1.-b*.9; gl_Position=projectionMatrix*viewMatrix*vec4(q,1.); }',
    fragmentShader: 'varying float a; uniform float f; void main(){ gl_FragColor=vec4(vec3(.75,.88,1.)*a*f,1.); }' })); m.frustumCulled = false; scene.add(m); return un;
}
export function portail(ciel) {
  const g = new THREE.Group(), t = { value: 0 }, C = h => ({ value: new THREE.Color(h) });
  g.add(new THREE.Mesh(new THREE.CircleGeometry(110, 72), new THREE.ShaderMaterial({ side: THREE.DoubleSide, transparent: true, depthWrite: false, uniforms: { t, a: C(ciel.a), b: C(ciel.b), c: C(ciel.c) }, vertexShader: 'varying vec2 u; void main(){ u=position.xy/110.; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }',
    fragmentShader: `precision highp float; varying vec2 u; uniform float t; uniform vec3 a,b,c; ${BRUIT} void main(){ float r=length(u),an=atan(u.y,u.x)+2.2*log(r+.05)-t*.9; vec3 q=vec3(cos(an)*2.,sin(an)*2.,log(r+.03)*2.+t*.9); float n=crete(q,5),m=fbm(q*1.6,5)+.5; vec3 k=mix(a,b,m)*(.4+n*1.4)+c*pow(n,4.)*3.+vec3(1.)*pow(max(0.,1.-r*2.4),2.)*4.+b*lisse(.86,1.,r)*3.; gl_FragColor=vec4(k,lisse(1.,.95,r)); }` })));
  for (let i = 0; i < 3; i++) { const a = new THREE.Mesh(new THREE.TorusGeometry(116 + i * 13, 1.6, 6, 96), new THREE.MeshBasicMaterial({ color: new THREE.Color(ciel.c).lerp(new THREE.Color(1, 1, 1), .5).multiplyScalar(3) })); a.userData.v = (i + 1) * .35; g.add(a); } g.userData.t = t; return g;
}
