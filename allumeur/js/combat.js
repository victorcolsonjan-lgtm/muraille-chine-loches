// Le combat vu de près : traits de plasma, éclairs de bouche, fumée, étincelles, sol mouillé, et l'arme tenue à la première personne.
import * as THREE from '../lib/three.module.min.js';
import { Feux } from './feu.js';
import { modeleArme, bouche } from './campagne/armes.js';
const V = (x = 0, y = 0, z = 0) => new THREE.Vector3(x, y, z), Z = V(0, 0, 1), Q = new THREE.Quaternion(), M = new THREE.Matrix4(), E = V(), D = V(), P = V(), C = new THREE.Color(), BL = new THREE.Color(1, 1, 1);
const hasard = () => V(Math.random() * 2 - 1, Math.random() * 2 - 1, Math.random() * 2 - 1).normalize();

export class Effets {
  constructor(scene, n = 200) {
    const g = new THREE.CapsuleGeometry(.5, 1, 5, 10).rotateX(Math.PI / 2).scale(1, 1, .5); this.n = n; this.i = 0; this.j = 0; this.c = new THREE.InstancedMesh(g, new THREE.MeshBasicMaterial(), n);
    this.h = new THREE.InstancedMesh(g, new THREE.ShaderMaterial({ transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, vertexShader: 'varying vec3 c,m,v; void main(){ c=instanceColor; vec4 w=modelViewMatrix*instanceMatrix*vec4(position,1.); m=normalize(normalMatrix*(mat3(instanceMatrix)*(normal/vec3(dot(instanceMatrix[0].xyz,instanceMatrix[0].xyz),dot(instanceMatrix[1].xyz,instanceMatrix[1].xyz),dot(instanceMatrix[2].xyz,instanceMatrix[2].xyz))))); v=-w.xyz; gl_Position=projectionMatrix*w; }', fragmentShader: 'varying vec3 c,m,v; void main(){ float f=abs(dot(normalize(m),normalize(v))); gl_FragColor=vec4(c*f*f*f,1.); }' }), n);
    for (const m of [this.c, this.h]) { m.frustumCulled = false; for (let i = 0; i < n; i++) m.setColorAt(i, C); m.count = 0; m.renderOrder = m === this.h ? 6 : 5; m.userData.garde = false; scene.add(m); }
    this.fumee = new Feux(scene, 340); this.fumee.m.renderOrder = 7; this.fumee.m.material.uniforms.sol.value = 0; this.fl = []; this.ray = []; this.bou = []; this.lum = new THREE.PointLight(0xffffff, 0, 12, 1.5); scene.add(this.lum); this.hPix = 700;
  }
  noyau(p, q, x, y, z, c, k = 1) { if (this.i >= this.n) return; M.compose(p, q, E.set(x, y, z)); this.c.setMatrixAt(this.i, M); this.c.setColorAt(this.i++, C.copy(c).lerp(BL, .04).multiplyScalar(1.35 * k)); }
  halo(p, q, x, y, z, c, k = 1) { if (this.j >= this.n) return; M.compose(p, q, E.set(x, y, z)); this.h.setMatrixAt(this.j, M); this.h.setColorAt(this.j++, C.copy(c).multiplyScalar(k)); }
  trait(a, b, w, c, k = 1) { D.copy(b).sub(a); const l = D.length(); if (l < .001) return; Q.setFromUnitVectors(Z, D.divideScalar(l)); P.copy(a).lerp(b, .5); this.noyau(P, Q, w, w, l, c, k); this.halo(P, Q, w * 5, w * 5, l + w * 4, c, .9 * k); }
  eclair(p, d, c, k = 1) { this.fl.push({ p: p.clone(), d: d.clone().normalize(), c: new THREE.Color(c), t: .075, k, r: Math.random() * 6 }); if (this.lum.intensity < 9 * k) { this.lum.position.copy(p).addScaledVector(d, .2); this.lum.color.set(c); this.lum.intensity = 9 * k; } if (this.fl.length > 14) this.fl.shift(); }
  bouffee(p, v, t = .5, d = .9, g = .5) { this.fumee.une(p, v, C.setRGB(g * .55, g * .6, g * .68), t, d, 2); }
  rayon(a, b, c, w = .02, d = .12, zig = 0) { this.ray.push({ a: a.clone(), b: b.clone(), c: new THREE.Color(c), w, t: d, d, zig }); }
  boule(p, r, c) { const k = new THREE.Color(c); if (k.r > k.b * 1.3 && k.r > k.g) { const F = new THREE.Color(1, .45, .14), q = p.clone(), t = r * 1.5; q.y += t * .3; this.fumee.une(q, V(0, .5, 0), new THREE.Color(1, .66, .36), r * 2.4, .1, 3); this.fumee.une(q, V(0, .5, 0), F, t, .95, 1); for (let i = 0; i < 3; i++) { const h = hasard(); h.y = Math.abs(h.y) * .6; this.fumee.une(q.clone().addScaledVector(h, r * .4), h.multiplyScalar(r * .5), F, t * (.45 + Math.random() * .3), .6 + Math.random() * .5, 1); } for (let i = 0; i < 12; i++) this.fumee.une(q, hasard().multiplyScalar(r * (1.5 + Math.random() * 3)), new THREE.Color(1, .66, .3), .05 + Math.random() * .05, .3 + Math.random() * .5, 0); this.lum.position.copy(q); this.lum.color.copy(F); this.lum.intensity = 60; r *= .5; } this.bou.push({ p: p.clone(), r, c: new THREE.Color(c), t: 0 }); }
  impact(p, v, c, f = 1) { const n = v.clone().normalize().negate(); this.fl.push({ p: p.clone(), d: n, c: new THREE.Color(c), t: .06, k: .55 * f, r: 0 }); this.bouffee(p, n.multiplyScalar(.7).add(V(0, .35, 0)), .55 * f, 1); }
  dessiner(dt, tirs, etinc) {
    const id = new THREE.Quaternion(); // les lueurs demandées depuis la dernière image sont déjà rangées
    for (const t of tirs) { D.copy(t.v).normalize(); Q.setFromUnitVectors(Z, D); const f = t.f || [1.05, 1.05, 1.15], g = .034 * (t.gros || 1) ** .7, x = g * f[0], y = g * f[1], z = .82 * f[2] * Math.sqrt(t.gros || 1); const pr = this.oeil ? Math.min(1, .25 + t.p.distanceTo(this.oeil) / 5) : 1; this.noyau(t.p, Q, x * .62 * pr, y * .62 * pr, z * .92, CT.copy(t.c).lerp(BL, .72), 1.5); this.halo(t.p, Q, x * 2.6 * pr, y * 2.6 * pr, z * 1.12, t.c, 1.7); this.halo(t.p, Q, x * 6 * pr, Math.max(y * 6, .05) * pr, z * 1.35, t.c, .55); P.copy(t.p).addScaledVector(D, -z * 1.15); this.halo(P, Q, x * 1.9, y * 1.9, z * 2.4, t.c, .45); if (t.p.y < 2.4) { P.copy(t.p).setY(.03); this.halo(P, Q.setFromAxisAngle(V(0, 1, 0), Math.atan2(D.x, D.z)), .7, .03, z * 1.5 + .5, t.c, .3 * (1 - t.p.y / 2.6)); } }
    this.fl = this.fl.filter(f => { f.t -= dt; if (f.t <= 0) return false; const k = Math.min(1, f.t / .05) * f.k; this.halo(f.p, id, .3 * k, .3 * k, .3 * k, f.c, 1.1); this.noyau(f.p, id, .07 * k, .07 * k, .07 * k, f.c, 1.4); for (let i = 0; i < 4; i++) { const a = f.r + i * 1.57, u = V(Math.cos(a), Math.sin(a), 0).applyQuaternion(Q.setFromUnitVectors(Z, f.d)).multiplyScalar(.55).add(f.d).normalize(); this.halo(P.copy(f.p).addScaledVector(u, .11 * k), new THREE.Quaternion().setFromUnitVectors(Z, u), .055 * k, .055 * k, .3 * k, f.c, 1.6); } this.halo(P.copy(f.p).addScaledVector(f.d, .16 * k), new THREE.Quaternion().setFromUnitVectors(Z, f.d), .12 * k, .12 * k, .46 * k, f.c, 1.6); return true; });
    this.ray = this.ray.filter(r => { r.t -= dt; if (r.t <= 0) return false; const k = r.t / r.d; if (!r.zig) this.trait(r.a, r.b, r.w * (.4 + .6 * k), r.c, k); else { const n = Math.max(3, Math.min(7, Math.round(r.a.distanceTo(r.b) / 1.1))); let u = r.a.clone(); for (let i = 1; i <= n; i++) { const w = r.a.clone().lerp(r.b, i / n); if (i < n) w.addScaledVector(hasard(), r.zig); this.trait(u, w, r.w, r.c, .5 + k * .7); u = w; } } return true; });
    this.bou = this.bou.filter(b => { b.t += dt; const k = b.t / .32; if (k >= 1) return false; const s = 2 * b.r * (.25 + .75 * Math.sqrt(k)); this.halo(b.p, id, s, s, s, b.c, 1.6 * (1 - k)); return true; });
    for (const e of etinc) { D.copy(e.v); const l = D.length(); if (l > .01) Q.setFromUnitVectors(Z, D.divideScalar(l)); const q = this.oeil ? Math.min(1, Math.max(0, (e.p.distanceTo(this.oeil) - .5) / 3)) : 1; if (q > .02) this.noyau(e.p, Q, (.007 * e.s + .004) * q, (.007 * e.s + .004) * q, (.03 + l * .022) * q, e.c || CH, Math.min(1, e.t * 4)); }
    for (const [m, k] of [[this.c, this.i], [this.h, this.j]]) { m.count = k; m.visible = k > 0; if (k) { m.instanceMatrix.needsUpdate = true; m.instanceColor.needsUpdate = true; } } this.i = this.j = 0; this.lum.intensity *= Math.exp(-dt * 15); this.fumee.avancer(dt, this.hPix);
  }
}
const CH = new THREE.Color(1, .55, .2), CT = new THREE.Color();

// l'arme en main : elle respire, se balance, recule, bascule quand elle recharge ou qu'on en change
const OBJ = 1.12, TA = .84;
export class Main {
  constructor(scene) { this.scene = scene; this.g = new THREE.Group(); this.g.visible = false; /* l'arme est vue comme à travers un objectif plus long que le décor : elle garde ses vraies proportions au bord de l'écran */ this.o = new THREE.Group(); this.o.add(this.g); scene.add(this.o); this.rec = 0; this.b = 0; this.sx = this.sy = 0; this.ech = 0; this.z = 0; this.leve = 0; this.coup = 0; this.e = new THREE.Euler(0, 0, 0, 'YXZ'); }
  prendre(id, design) { this.prochain = [id, design]; if (!this.id) { this.poser(); this.ech = 0; } else this.ech = 1; }
  poser() { const [id, d] = this.prochain; if (this.m) this.m.removeFromParent(); this.m = modeleArme(id, true, d); this.id = id; this.g.add(this.m); this.prochain = null; }
  bout(o = V()) { this.o.updateMatrixWorld(true); return this.g.localToWorld(o.set(0, .062, -bouche(this.id))); }
  suivre(dt, cam, e) { // e : { vu, vit, rx, ry, zoom, surch, mur, roule }
    this.g.visible = !!e.vu; if (!e.vu) return; const k = Math.min(1, dt * 12); if (this.ech > 0) { this.ech -= dt * 3.6; if (this.ech < .5 && this.prochain) this.poser(); } this.z += ((e.zoom ? 1 : 0) - this.z) * Math.min(1, dt * 14); this.leve += (Math.max(e.mur || 0, e.roule ? 1 : 0) - this.leve) * k; this.rec *= Math.exp(-dt * 11); this.coup = Math.max(0, this.coup - dt * 3.4); this.b += dt * (1.6 + e.vit * 1.75); this.sx += (Math.max(-.09, Math.min(.09, -e.rx * 1.4)) - this.sx) * k; this.sy += (Math.max(-.07, Math.min(.07, e.ry * 1.4)) - this.sy) * k;
    const z = this.z, m = Math.min(1, e.vit / 5) * (1 - z * .8), chg = this.ech > 0 ? Math.sin(Math.min(1, this.ech) * Math.PI) : 0, r = this.rec, s = e.surch > 0 ? Math.min(1, e.surch * 5) : 0, c = this.coup > 0 ? Math.sin(this.coup * Math.PI) : 0; this.g.position.set(.142 * (1 - z) + Math.cos(this.b) * .011 * m + this.sx * .35 - c * .2 - s * .02, -.166 + z * .042 + Math.abs(Math.sin(this.b)) * -.013 * m + Math.sin(this.b * .32) * .0025 + this.sy * .3 - chg * .3 - this.leve * .05 - s * .05, -.385 + z * .02 + r * .05 - c * .26 + this.leve * .13); this.o.position.copy(cam.position); this.o.quaternion.copy(cam.quaternion); this.o.scale.set(OBJ, OBJ, 1); this.g.scale.setScalar(TA);
    this.e.set(r * .075 + this.sy + this.leve * .9 - chg * .9 + s * .3 + c * .25, (1 - z) * .03 + this.sx * 1.2 + c * 1.1 + this.leve * .35, -(1 - z) * .02 + this.sx * 1.6 + Math.cos(this.b) * .012 * m + s * .5 + c * .9); this.g.quaternion.setFromEuler(this.e); this.o.updateMatrixWorld(true); }
}

// le sol mouillé : flaques lisses où se reflètent les néons des murs et les dalles du plafond
export function solMouille(base, z, coul) {
  const m = base.clone(), b = new THREE.Color(coul); m.onBeforeCompile = null; m.userData = { un: { boite: { value: new THREE.Vector4(z.x0, z.x1, z.z0, z.z1) }, haut: { value: z.h }, neon: { value: b.clone().multiplyScalar(1.5) } } }; m.envMapIntensity = 1.2;
  m.onBeforeCompile = s => { Object.assign(s.uniforms, m.userData.un); s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec3 vMonde;').replace('#include <worldpos_vertex>', '#include <worldpos_vertex>\nvMonde=(modelMatrix*vec4(transformed,1.)).xyz;');
    s.fragmentShader = s.fragmentShader.replace('#include <common>', `#include <common>
varying vec3 vMonde; uniform vec4 boite; uniform float haut; uniform vec3 neon;
float hs(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); } float br(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(hs(i),hs(i+vec2(1,0)),f.x),mix(hs(i+vec2(0,1)),hs(i+vec2(1,1)),f.x),f.y); }
float flaque(){ vec2 q=vMonde.xz; float n=br(q*.42)*.6+br(q*1.15+7.)*.28+br(q*3.1)*.12; return smoothstep(.6,.76,n); }`)
      .replace('#include <roughnessmap_fragment>', '#include <roughnessmap_fragment>\nfloat eau=flaque(); roughnessFactor=mix(max(.62,roughnessFactor),.34,eau); diffuseColor.rgb*=mix(1.,.6,eau);')
      .replace('#include <normal_fragment_maps>', '#include <normal_fragment_maps>\nnormal=normalize(mix(normal,normalize(vNormal),eau*.85));')
      .replace('#include <opaque_fragment>', `{ vec3 W=normalize(vMonde-cameraPosition),R=reflect(W,vec3(0.,1.,0.)); vec2 on=(vec2(br(vMonde.xz*5.),br(vMonde.zx*5.+3.))-.5)*mix(.3,.035,eau); R.xz+=on; float tx=((R.x>0.?boite.y:boite.x)-vMonde.x)/(abs(R.x)<1e-4?(R.x>0.?1e-4:-1e-4):R.x),tz=((R.z>0.?boite.w:boite.z)-vMonde.z)/(abs(R.z)<1e-4?(R.z>0.?1e-4:-1e-4):R.z),t=clamp(min(tx,tz),0.,200.),y=vMonde.y+R.y*t,f=mix(.16,1.,eau)*(.12+.88*pow(1.-max(0.,-W.y),3.)),l=mix(1.2,5.5,eau)/(1.+t*.05);
 float mur=step(y,haut)*(exp(-abs(y-1.15)*l)+.35*exp(-y*l)); float tc=haut/max(R.y,.02); vec3 c=vMonde+R*tc; vec2 mi=vec2(boite.x+boite.y,boite.z+boite.w)*.5; bool lg=(boite.w-boite.z)>=(boite.y-boite.x); float u=lg?c.z-boite.z:c.x-boite.x,w=lg?abs(c.x-mi.x):abs(c.z-mi.y),L=lg?boite.w-boite.z:boite.y-boite.x,pa=L/max(2.,floor(L/4.+.5)); float da=step(haut,y)*exp(-abs(fract(u/pa)-1.*floor(fract(u/pa)+.5))*pa*2.2)*smoothstep(2.3,1.1,w);
 outgoingLight+=min(mix(neon,vec3(dot(neon,vec3(.33))),.45)*mur*f*.42+vec3(.75,.86,1.)*da*f*.5,vec3(.9)); }
#include <opaque_fragment>`); };
  m.customProgramCacheKey = () => 'mouille'; return m;
}
