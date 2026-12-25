// Le passage : un tunnel qui se replie sur lui-même, traversé de cubes à quatre dimensions.
import * as THREE from '../lib/three.module.min.js';
import { BRUIT } from './cuisson.js';
const S16 = Array.from({ length: 16 }, (_, i) => [i & 1 ? 1 : -1, i & 2 ? 1 : -1, i & 4 ? 1 : -1, i & 8 ? 1 : -1]), ARETES = []; for (let i = 0; i < 16; i++) for (let b = 0; b < 4; b++) if (!(i & 1 << b)) ARETES.push([i, i | 1 << b]);
export class Tunnel {
  constructor() {
    this.scene = new THREE.Scene(); this.duree = 26; const un = this.un = { t: { value: 0 }, z: { value: 0 }, a: { value: new THREE.Color() }, b: { value: new THREE.Color() }, c: { value: new THREE.Color() }, f: { value: 0 } };
    this.tube = new THREE.Mesh(new THREE.CylinderGeometry(70, 70, 1500, 48, 60, true).rotateX(Math.PI / 2).translate(0, 0, -650), new THREE.ShaderMaterial({ side: THREE.BackSide, uniforms: un,
      vertexShader: 'uniform float z,t; varying vec3 p; void main(){ p=position; vec3 q=position; float k=max(0.,-q.z)/700.; q.x+=sin(q.z*.004+z*.002+t*.3)*70.*k*k; q.y+=cos(q.z*.005+z*.0016)*52.*k*k; gl_Position=projectionMatrix*modelViewMatrix*vec4(q,1.); }',
      fragmentShader: `precision highp float; varying vec3 p; uniform float t,z,f; uniform vec3 a,b,c; ${BRUIT}
      void main(){ float an=atan(p.y,p.x), l=(p.z-z)*.010; float tours=an+l*.35+t*.12; float n=8.; float s=abs(fract(tours/6.28318*n)-.5)*2.; vec3 q=vec3(s*1.7,l*1.6,sin(l*.21+t*.1)*2.); vec3 w=vec3(fbm(q,4),fbm(q+4.,4),fbm(q+8.,4)); float r=crete(q+w*1.7,5), g=fbm(q*2.+w*2.5+t*.1,5)+.5;
        float anneau=pow(.5+.5*sin(l*6.28318*.5),24.), fil=smoothstep(.06,.0,abs(s-.5-.32*sin(l*1.7+w.x*3.)));
        vec3 col=mix(a,b,smoothstep(.2,.8,g))*(.10+.65*r*r)+c*pow(r,5.)*2.6+mix(b,vec3(1.),.4)*fil*1.5+c*anneau*.8; float loin=smoothstep(200.,1350.,-p.z); col=mix(col,mix(c,vec3(1.),.75)*3.2,loin*loin); gl_FragColor=vec4(col*f,1.); }` }));
    this.tube.frustumCulled = false; this.scene.add(this.tube); this.scene.add(new THREE.HemisphereLight(0xffffff, 0x8060ff, 1.6)); this.dos = new THREE.DirectionalLight(0xffffff, 3); this.dos.position.set(0, .4, -1); this.scene.add(this.dos);
    this.cubes = Array.from({ length: 8 }, () => ({ p: new THREE.Vector3(), r: 0, v: 0, ph: 0 })); const m = this.mat = new THREE.MeshBasicMaterial(); this.arete = new THREE.InstancedMesh(new THREE.BoxGeometry(1, 1, 1), m, 32 * 8); this.arete.frustumCulled = false; this.scene.add(this.arete);
    this.eclats = new THREE.InstancedMesh(new THREE.OctahedronGeometry(1.5), new THREE.MeshBasicMaterial({ color: new THREE.Color(1, .75, .3).multiplyScalar(4) }), 40); this.eclats.frustumCulled = false; this.scene.add(this.eclats); this.E = []; this.M = new THREE.Matrix4(); this.camera = null;
  }
  partir(ciel, but, vaisseau) { this.t = 0; this.z = 0; this.x = this.y = this.vx = this.vy = 0; this.choc = 0; this.pris = 0; this.un.a.value.set(ciel.a); this.un.b.value.set(ciel.b); this.un.c.value.set(ciel.c); this.but = but; this.mat.color.set(but.c).lerp(new THREE.Color(1, 1, 1), .35).multiplyScalar(2.6); this.v = vaisseau; this.scene.add(vaisseau); vaisseau.position.set(0, 0, 0); vaisseau.quaternion.identity();
    this.cubes.forEach((c, i) => this.replacer(c, -500 - i * 190)); this.E = Array.from({ length: 40 }, (_, i) => { const k = Math.floor(i / 5), a = k * 2.4; return { x: Math.cos(a + i % 5 * .25) * 20, y: Math.sin(a + i % 5 * .25) * 15, z: -330 - k * 290 - i % 5 * 16, ok: true }; }); }
  replacer(c, z) { const a = Math.random() * 6.28, r = Math.random() * 24; c.p.set(Math.cos(a) * r, Math.sin(a) * r * .8, z); c.r = 7 + Math.random() * 6; c.v = .5 + Math.random(); c.ph = Math.random() * 9; c.touche = false; }
  avancer(dt, x, y, turbo, cam) { // -> 'choc' | 'eclat' | ''
    this.t += dt; const k = this.t / this.duree, v = (150 + 170 * k) * (turbo ? 1.35 : 1), d = v * dt; this.z -= d; let evt = ''; this.un.t.value = this.t; this.un.z.value = this.z; this.un.f.value = Math.min(1, this.t * .8) * (1 + Math.max(0, k - .9) * 14);
    this.un.a.value.lerp(new THREE.Color(this.but.a), dt * .1); this.un.b.value.lerp(new THREE.Color(this.but.b), dt * .1); this.un.c.value.lerp(new THREE.Color(this.but.c), dt * .1);
    this.vx += (x * 62 - this.vx) * Math.min(1, dt * 5); this.vy += (y * 50 - this.vy) * Math.min(1, dt * 5); this.x += this.vx * dt; this.y += this.vy * dt; const r = Math.hypot(this.x, this.y * 1.15); if (r > 36) { this.x *= 36 / r; this.y *= 36 / r; }
    const s = this.v; s.position.set(this.x, this.y, 0); s.rotation.set(this.vy * .008, -this.vx * .006, -this.vx * .015 + Math.sin(this.t * 40) * this.choc * .1); this.choc = Math.max(0, this.choc - dt * 1.6);
    let n = 0; const P = [], q = new THREE.Vector3(), h = new THREE.Vector3(), Q = new THREE.Quaternion(), e = new THREE.Vector3(), Z = new THREE.Vector3(0, 0, 1);
    for (const c of this.cubes) { c.p.z += d; if (c.p.z > 40) this.replacer(c, c.p.z - 1500); const a = this.t * c.v + c.ph, ca = Math.cos(a), sa = Math.sin(a), cb = Math.cos(a * .7), sb = Math.sin(a * .7);
      S16.forEach((o, i) => { const X = o[0] * ca - o[3] * sa, W = o[0] * sa + o[3] * ca, Y = o[1] * cb - o[2] * sb, z = o[1] * sb + o[2] * cb, g = c.r * 1.9 / (2.6 - W); P[i] = [c.p.x + X * g, c.p.y + Y * g, c.p.z + z * g]; });
      for (const [i, j] of ARETES) { q.set(...P[i]); h.set(...P[j]); e.copy(h).sub(q); const l = e.length() || .01; Q.setFromUnitVectors(Z, e.divideScalar(l)); this.M.compose(q.lerp(h, .5), Q, e.set(.32, .32, l)); this.arete.setMatrixAt(n++, this.M); }
      if (!c.touche && Math.abs(c.p.z) < 7 && Math.hypot(c.p.x - this.x, c.p.y - this.y) < c.r * .95) { c.touche = true; this.choc = 1; this.pris = Math.max(0, this.pris - 3); evt = 'choc'; } }
    this.arete.instanceMatrix.needsUpdate = true;
    this.E.forEach((o, i) => { o.z += d; if (o.z > 30) { o.z -= 2320; o.ok = true; } if (o.ok && Math.abs(o.z) < 9 && Math.hypot(o.x - this.x, o.y - this.y) < 10) { o.ok = false; this.pris++; evt = evt || 'eclat'; } const g = o.ok ? 1 : .0001; this.M.makeRotationY(this.t * 3 + i); this.M.scale(e.set(g, g, g)); this.M.setPosition(o.x, o.y, o.z); this.eclats.setMatrixAt(i, this.M); }); this.eclats.instanceMatrix.needsUpdate = true;
    cam.position.set(this.x * .72 + Math.sin(this.t * 53) * this.choc, this.y * .72 + 5.4, 23); cam.lookAt(this.x * .85, this.y * .85 + 1.5, -60); cam.rotateZ(-this.vx * .003 + Math.sin(this.t * .35) * .12); return evt; }
  get fini() { return this.t >= this.duree; }
}
