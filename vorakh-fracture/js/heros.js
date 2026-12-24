// Vorakh, repris du jeu : son armure sculptée, sa démarche captée, sa cape simulée et l'épée royale.
import { THREE, V3, Q4, U, clamp, lerp, lisse, amorti, ecart, tourner, image, matiere, SOLEIL } from './base.js';
const AX = new V3(1, 0, 0), AY = new V3(0, 1, 0), AZ = new V3(0, 0, 1), _a = new Q4(), _b = new Q4(), _c = new Q4(), _d = new Q4(), _v = new V3(), _w = new V3();
const OS = ['bassin', 'torse', 'haut', 'tete', 'brasD', 'avantD', 'brasG', 'avantG', 'jambeD', 'tibiaD', 'piedD', 'jambeG', 'tibiaG', 'piedG'];
const entete = b => { const L = new DataView(b).getUint32(0, true); return [JSON.parse(new TextDecoder().decode(new Uint8Array(b, 4, L))), 4 + L]; };
function lireModele(b) {
  const [H, O] = entete(b); H.geo = H.parts.map(p => {
    const g = new THREE.BufferGeometry(), P = new Uint16Array(b, O + p.p, p.n * 3), W = new Uint16Array(b, O + p.uv, p.n * 2), q = p.q, a = new Float32Array(p.n * 3), u = new Float32Array(p.n * 2);
    for (let i = 0; i < p.n; i++) { for (let k = 0; k < 3; k++) a[i * 3 + k] = q[k] + P[i * 3 + k] / 65535 * q[3 + k]; for (let k = 0; k < 2; k++) u[i * 2 + k] = q[6 + k] + W[i * 2 + k] / 65535 * q[8 + k]; }
    g.setAttribute('position', new THREE.BufferAttribute(a, 3)); g.setAttribute('uv', new THREE.BufferAttribute(u, 2));
    for (const [n, C, o, nr] of [['normal', Int8Array, p.no, true], ['co', Uint8Array, p.c, true], ['skinIndex', Uint8Array, p.si, false], ['skinWeight', Uint8Array, p.sw, true]]) g.setAttribute(n, new THREE.BufferAttribute(new C(b, O + o, p.n * 4), 4, nr));
    if (p.u2 !== undefined) g.setAttribute('u2', new THREE.BufferAttribute(new Uint16Array(b, O + p.u2, p.n * 2), 2, true));
    g.setIndex(new THREE.BufferAttribute(p.n < 65536 ? new Uint16Array(b, O + p.i, p.f) : new Uint32Array(b, O + p.i, p.f), 1)); return [g, p.m, p.sk];
  }); return H;
}
const GES = {}; function lireGestes(b) { const [H, O] = entete(b); for (const n in H.g) { const g = H.g[n]; GES[n] = { ...g, q: Float32Array.from(new Int16Array(b, O + g.q, g.n * 56), v => v / 32767), p: Float32Array.from(new Int16Array(b, O + g.p, g.n * 3), v => v / 16000) }; } }
const indices = (g, f, boucle) => { const n = g.n; let i = Math.floor(f), w = f - i, j; if (boucle) { i = ((i % n) + n) % n; j = (i + 1) % n; } else { i = clamp(i, 0, n - 1); j = Math.min(n - 1, i + 1); } return [i, j, w]; };
function lireQ(g, os, f, q, bo) { const [i, j, w] = indices(g, f, bo); q.fromArray(g.q, (i * 14 + os) * 4); return q.slerp(_d.fromArray(g.q, (j * 14 + os) * 4), w); }
function lireP(g, f, k, bo) { const [i, j, w] = indices(g, f, bo); return g.p[i * 3 + k] * (1 - w) + g.p[j * 3 + k] * w; }
const ALLURES = [['lent', 1.0], ['marche', 1.24], ['marcheB', 2.03], ['trot', 3.08], ['course', 3.9]];
function allure(v) { const L = ALLURES; let i = 0; while (i < L.length - 1 && v > L[i + 1][1]) i++; return i === L.length - 1 || v <= L[0][1] ? [GES[L[i][0]], null, 0] : [GES[L[i][0]], GES[L[i + 1][0]], clamp((v - L[i][1]) / (L[i + 1][1] - L[i][1]))]; }
function pasPar(v) { if (v < .02) return 0; const [a, b, k] = allure(v); let l = b ? a.pas * (1 - k) + b.pas * k : a.pas; if (v > 3.9) l *= (v / 3.9) ** .62; else if (v < 1) l *= .55 + .45 * v; return v / l; }
const PORTE = { torse: [.03, .02, 0], haut: [.02, -.06, 0], brasD: [.30, .05, -.30], avantD: [-.36, -.25, .06], brasG: [.02, 0, .20], avantG: [-.32, .2, 0] }; const PQ = {}; for (const o in PORTE) PQ[o] = new Q4().setFromEuler(new THREE.Euler(...PORTE[o]));

const VS = `
#include <common>
#include <skinning_pars_vertex>
attribute vec4 co;varying vec3 vP,vN,vRp,vRn,vAx,vAy,vAz;varying vec2 vV;varying vec4 vC;
#ifdef SCULPTE
attribute vec2 u2;varying vec2 vU2;
#endif
void main(){vec3 transformed=position,objectNormal=normal;vRp=position;vRn=normal;vV=uv;
#ifdef SCULPTE
vU2=u2;
#endif
#ifdef CAPE
vC=vec4(1.);
#else
vC=co;
#endif
#include <skinbase_vertex>
#include <skinnormal_vertex>
#include <skinning_vertex>
vec4 w=modelMatrix*vec4(transformed,1.);vP=w.xyz;mat3 m=mat3(modelMatrix);vN=m*objectNormal;
#ifdef USE_SKINNING
mat3 k=m*mat3(skinMatrix);vAx=k[0];vAy=k[1];vAz=k[2];
#else
vAx=m[0];vAy=m[1];vAz=m[2];
#endif
gl_Position=projectionMatrix*viewMatrix*w;}`;
const FS = `
varying vec3 vP,vN,vRp,vRn,vAx,vAy,vAz;varying vec2 vV;varying vec4 vC;uniform sampler2D tM,tA,tN;uniform float uNeige;
#ifdef SCULPTE
varying vec2 vU2;uniform sampler2D tSn,tSc;
#endif
void main(){vec3 N=normalize(vN),V=normalize(uCam-vP);float b=monde(vP);
#ifdef TISSU
if(!gl_FrontFacing)N=-N;
#endif
vec3 sC=vec3(.5,1.,.5);
#ifdef SCULPTE
sC=texture2D(tSc,vU2).rgb;vec3 o=texture2D(tSn,vU2).xyz*2.-1.;N=normalize(vAx*o.x+vAy*o.y+vAz*o.z+N*.05);
#endif
vec3 al=vC.rgb*vC.rgb*1.594,n=N,em=vec3(0.);float ro=.8,me=0.,ao=1.;
#ifdef ACIER
vec3 w=pow(abs(normalize(vRn)),vec3(5.));w/=w.x+w.y+w.z;vec4 ma=texture2D(tM,vRp.zy*3.1),mb=texture2D(tM,vRp.xz*3.1),mc=texture2D(tM,vRp.xy*3.1);float g=ma.b*w.x+mb.b*w.y+mc.b*w.z;ma.xy=ma.xy*2.-1.;mb.xy=mb.xy*2.-1.;mc.xy=mc.xy*2.-1.;vec3 t=vec3(0.,ma.y,ma.x)*w.x+vec3(mb.x,0.,mb.y)*w.y+vec3(mc.x,mc.y,0.)*w.z;
vec3 f1=texture2D(tF,vRp.zy*LAVE).rgb*w.x+texture2D(tF,vRp.xz*LAVE).rgb*w.y+texture2D(tF,vRp.xy*LAVE).rgb*w.z;float lv=vC.a*smoothstep(.35,.85,f1.r),ls=vC.a*f1.g;
n=normalize(N+(vAx*t.x+vAy*t.y+vAz*t.z)*(1.-.5*ls)*.36);al*=(.62+.85*g*g)*(1.-.75*ls);float cl=smoothstep(.10,.34,vC.r);ro=clamp(.48-.16*g+.2*ls-.14*cl,.18,.95);me=.88;
#ifdef SCULPTE
float cr=smoothstep(.06,.52,sC.r),ha=smoothstep(.66,.95,sC.r);al*=mix(.22,1.,cr)*mix(.42,1.,sC.g)*(.80+.40*sC.b);al=mix(al,al*1.7+.05,ha);ro=clamp(ro+.24*(1.-cr)-.09*ha,.15,.95);me*=mix(.55,1.,cr);ao=sC.g;
#endif
em=(vec3(3.2,.42,.05)*lv+vec3(1.1,.09,.02)*ls*ls*.35+vec3(2.,.9,.25)*pow(min(lv,1.),3.))*(.75+.25*sin(uT*1.6+vRp.y*5.));
{vec3 d=vec3(abs(vRp.x),vRp.yz)-vec3(.040,1.802,.098);float e=dot(d*vec3(1.,1.25,1.),d*vec3(1.,1.25,1.));em+=vec3(6.,.75,.10)*exp(-e*3600.);}
#endif
#ifdef TISSU
vec4 T=texture2D(tA,vV);
#ifdef CAPE
if(T.a<.5)discard;float bo=1.-smoothstep(.5,.72,T.a);al=T.rgb*T.rgb*vec3(.80,.72,.76);em=vec3(1.6,.16,.03)*bo*.5*smoothstep(.45,.05,vV.y)*(1.-b);
#else
al*=T.rgb*T.rgb;
#endif
vec2 h=(texture2D(tN,vV).xy*2.-1.)*1.3;vec3 p1=dFdx(vP),p2=dFdy(vP);vec2 u1=dFdx(vV),u2_=dFdy(vV);vec3 ta=cross(p2,N),tb=cross(N,p1),tx=ta*u1.x+tb*u2_.x,ty=ta*u1.y+tb*u2_.y;float iv=inversesqrt(max(max(dot(tx,tx),dot(ty,ty)),1e-12));n=normalize(N+tx*(h.x*iv)+ty*(h.y*iv));ro=.86;
#ifdef MAILLE
me=.75;ro=.46;al=al*.7+.02;
#endif
#endif
// la neige se dépose peu à peu sur les épaules, et fond près de la lave
float q=texture2D(tF,vRp.xz*1.3+vRp.y*.4).b;float sn=uNeige*smoothstep(.45,.85,N.y+(q-.5)*.8);al=mix(al,vec3(.72,.79,.88),sn*.85);me*=1.-sn*.9;ro=mix(ro,.7,sn);
vec3 c=eclairer(vP,n,V,al,ro,me,ao,b,0.);float ri=pow(1.-max(0.,dot(n,V)),3.);c+=ri*mix(vec3(.55,.20,.08),vec3(.30,.42,.55),b)*(.25+.75*me)*ao*.9;c+=al*mix(vec3(.10,.075,.07),vec3(.16,.20,.26),b)*ao*(.4+.6*max(0.,dot(n,V)));
gl_FragColor=vec4(brume(c+em,vP,1.),1.);}`;
function matPerso(nom, sk) {
  const k = nom.split(':')[0], d = {}, u = { tM: { value: image('metal') }, tA: { value: null }, tN: { value: null }, uNeige: Heros.neige };
  if (k === 'roi') { d.ACIER = 1; d.LAVE = nom.includes('lame') ? '1.7' : '1.35'; } else { d.TISSU = 1; if (k === 'maille') d.MAILLE = 1; if (k === 'cape') d.CAPE = 1; u.tA.value = image(k === 'cape' ? 'cape_roi' : k); u.tN.value = image(k === 'cape' ? 'cape_roi_n' : k + '_n'); }
  if (sk) { d.SCULPTE = 1; u.tSn = { value: image('s_' + sk + '_n') }; u.tSc = { value: image('s_' + sk + '_c') }; }
  return matiere(VS, FS, u, { defines: d, side: k === 'roi' ? THREE.FrontSide : THREE.DoubleSide });
}

export class Heros {
  static neige = { value: 0 };
  constructor(scene, corps, epee, gestes) {
    lireGestes(gestes); const H = lireModele(corps), E = lireModele(epee), g = this.g = new THREE.Group(), J = this.J = {}, ep = H.ep, L = [['bassin', 0, 0, 1, 0], ['torse', 'bassin', 0, .08, 0], ['haut', 'torse', 0, .25, 0], ['tete', 'haut', 0, .362, .008]];
    for (const [s, n] of [[-1, 'D'], [1, 'G']]) L.push(['bras' + n, 'haut', s * ep, .285, -.005], ['avant' + n, 'bras' + n, 0, -.3, 0], ['jambe' + n, 'bassin', s * .1, -.06, 0], ['tibia' + n, 'jambe' + n, 0, -.44, 0], ['pied' + n, 'tibia' + n, 0, -.4, 0]); L.push(['arme', 'avantD', 0, -.325, .02], ['panache', 'tete', 0, .3, -.06], ['meche1', 'panache', 0, -.14, -.05], ['meche2', 'meche1', 0, -.2, -.03]);
    for (const [n, p, x, y, z] of L) { const j = new THREE.Bone(); j.position.set(x, y, z); (p ? J[p] : g).add(j); J[n] = j; } const S = { brasD: -.75, brasG: .75, jambeD: -.1, jambeG: .1 }; for (const n in S) J[n].rotation.z = S[n]; g.updateMatrixWorld(true); const sk = new THREE.Skeleton(H.os.map(n => J[n]));
    for (const [ge, m, s] of H.geo) { const e = new THREE.SkinnedMesh(ge, matPerso(m, s)); e.frustumCulled = false; e.layers.enable(1); g.add(e); e.bind(sk, new THREE.Matrix4()); } for (const n in S) J[n].rotation.z = 0;
    for (const [ge, m] of E.geo) { const e = new THREE.Mesh(ge, matPerso(m)); e.frustumCulled = false; e.layers.enable(1); J.arme.add(e); }
    g.rotation.order = 'YXZ'; scene.add(g); this.pos = g.position; this.cap = Math.PI / 2; this.v = 0; this.ph = 0; this.sol = 0; this.haut = 0; this.pen = 0; this.saut = -1; this.reg = 0; this.regV = 0; this.pas = 0; this.solY = () => 0; this.cape = new Cape(scene, this);
  }
  maj(dt) {
    const { J } = this, v = this.v, w = lisse(.05, .75, v), [a, b, k] = allure(v), t = U.uT.value, at = GES.attente, ta = t / at.T * at.n, av = this.ph; if (this.saut < 0) this.ph += pasPar(v) * dt; if (v < .05) this.ph = amorti(this.ph, Math.round(this.ph * 2) / 2, 4, dt); this.pas = Math.floor(this.ph * 2) !== Math.floor(av * 2) && v > .3 ? 1 : 0;
    for (let i = 0; i < 14; i++) { const q = J[OS[i]].quaternion; lireQ(at, i, ta, _b, 1); if (w > .001) { lireQ(a, i, this.ph * a.n, _a, 1); if (b) _a.slerp(lireQ(b, i, this.ph * b.n, _c, 1), k); _b.slerp(_a, w); } q.copy(_b); }
    let y = lireP(at, ta, 1, 1), x = 0; if (w > 0) { const f = i => b ? lireP(a, this.ph * a.n, i, 1) * (1 - k) + lireP(b, this.ph * b.n, i, 1) * k : lireP(a, this.ph * a.n, i, 1); y = lerp(y, f(1), w); x = f(0) * w; } J.bassin.position.set(x, y, 0);
    const c = lisse(2.6, 4.2, v); for (const o in PQ) J[o].quaternion.slerp(PQ[o], o[0] === 'b' || o[0] === 'a' ? (o.endsWith('D') ? .80 : .22 * (1 - c)) : .45);
    if (this.saut >= 0) { const g = GES.saut, s = this.saut, f = lerp(.62, 1.15, clamp(s)) / g.dt, e = this.e = amorti(this.e || 0, 1, 14, dt); for (let i = 0; i < 14; i++) if (OS[i] !== 'brasD' && OS[i] !== 'avantD') J[OS[i]].quaternion.slerp(lireQ(g, i, f, _a, 0), e * .85); } else if (this.e > .01) { this.e = amorti(this.e, 0, 9, dt); const g = GES.saut; for (let i = 0; i < 14; i++) if (OS[i] !== 'brasD' && OS[i] !== 'avantD') J[OS[i]].quaternion.slerp(lireQ(g, i, 1.25 / g.dt, _a, 0), this.e * .7); J.bassin.position.y -= .10 * this.e; }
    this.reg = amorti(this.reg, this.regV, 4, dt); J.haut.quaternion.premultiply(_a.setFromAxisAngle(AY, this.reg * .3)); J.tete.quaternion.premultiply(_a.setFromAxisAngle(AY, this.reg * .55)); J.bassin.quaternion.premultiply(_a.setFromAxisAngle(AZ, this.pen));
    J.arme.rotation.set(2.62 - c * .10, 0, 0); J.meche1.rotation.x = Math.sin(t * 1.7) * .06 - Math.min(.6, v * .1); J.meche2.rotation.x = Math.sin(t * 1.9 + 1) * .08;
    this.pos.y = this.sol + this.haut; this.g.rotation.set(0, this.cap, 0); this.g.updateMatrixWorld(true); if (this.saut < 0) this.pieds(); this.lame(); this.g.updateMatrixWorld(true); this.cape.maj(dt);
  }
  // Pieds posés sur la pente ; la lame ne traverse jamais le sol.
  pieds() { const J = this.J, h = {}; for (const n of ['D', 'G']) { _v.setFromMatrixPosition(J['pied' + n].matrixWorld); const e = clamp(this.solY(_v.x, _v.z) - this.sol, -.32, .32); this['p' + n] = amorti(this['p' + n] ?? e, e, 18, .016); h[n] = _v.y - this.sol - .088 - this['p' + n]; } const m = Math.min(h.D, h.G), bas = this.v < .3 || m < 0 ? -clamp(m, -.35, .30) : 0; J.bassin.position.y += bas; for (const n of ['D', 'G']) { const q = h[n] + bas; if (q < -.004) { const a = Math.acos(clamp(1 + q / .84, .3, 1)); J['jambe' + n].quaternion.premultiply(_a.setFromAxisAngle(AX, -a)); J['tibia' + n].quaternion.multiply(_a.setFromAxisAngle(AX, a * 2)); J['pied' + n].quaternion.premultiply(_a.setFromAxisAngle(AX, -a)); } } this.g.updateMatrixWorld(true); }
  lame() { const J = this.J, L = 1.62; J.arme.getWorldDirection(_v); J.arme.getWorldPosition(_w); const s = this.solY(_w.x + _v.x * L, _w.z + _v.z * L), m = (Math.max(s, this.sol) + .05 - _w.y) / L; if (_v.y < m && m > -.98) { const h = Math.hypot(_v.x, _v.z) || 1e-3, n = Math.sqrt(Math.max(0, 1 - m * m)) / h; _w.set(_v.x * n, m, _v.z * n); _a.setFromUnitVectors(_v, _w); J.arme.parent.getWorldQuaternion(_b); _c.copy(_b).invert().multiply(_a).multiply(_b); J.arme.quaternion.premultiply(_c); } }
}
// ---- cape : tissu simulé, accroché aux épaules, poussé par le vent
class Cape {
  constructor(scene, m) {
    this.m = m; const o = this.o = { nx: 15, ny: 12, L: 1.42, r: .235, y: .29, dos: .27, arc: 1.38, ev: .42 }, X = this.nx = o.nx, Y = this.ny = o.ny, n = X * Y; this.p = new Float32Array(n * 3); this.q = new Float32Array(n * 3); const g = this.g = new THREE.BufferGeometry(), I = [], W = new Float32Array(n * 2); for (let k = 0; k < n; k++) { W[k * 2] = k % X / (X - 1); W[k * 2 + 1] = 1 - (k / X | 0) / (Y - 1); } g.setAttribute('position', new THREE.BufferAttribute(this.p, 3)); g.setAttribute('normal', new THREE.BufferAttribute(new Float32Array(n * 3), 3)); g.setAttribute('uv', new THREE.BufferAttribute(W, 2)); for (let j = 0; j < Y - 1; j++) for (let i = 0; i < X - 1; i++) { const a = j * X + i; I.push(a, a + X, a + 1, a + 1, a + X, a + X + 1); } g.setIndex(I);
    this.me = new THREE.Mesh(g, matPerso('cape')); this.me.frustumCulled = false; this.me.layers.enable(1); scene.add(this.me); this.v = new V3(); this.w = new V3(); this.acc = 0; this.poser(true);
  }
  ancre(i, v) { const t = (i / (this.nx - 1) - .5) * 2, o = this.o, a = t * o.arc; return this.m.J.haut.localToWorld(v.set(Math.sin(a) * o.r * 1.12, o.y - Math.abs(t) * .035, -Math.cos(a) * o.r * .72 - .035 + (i % 2 ? .02 : -.02))); }
  poser(init) { const { nx: X, ny: Y, p, q, v, w } = this, h = this.o.L / (Y - 1); this.m.g.updateMatrixWorld(true); for (let j = 0; j < (init ? Y : 1); j++) for (let i = 0; i < X; i++) { const k = (j * X + i) * 3; this.ancre(i, v); if (j) { const t = (i / (X - 1) - .5) * 2; w.set(Math.sin(t * 1.25) * j * .03, 0, -Math.cos(t) * j * .024).applyAxisAngle(AY, this.m.cap); v.add(w); v.y -= j * h * .97; } p[k] = v.x; p[k + 1] = v.y; p[k + 2] = v.z; if (init) { q[k] = v.x; q[k + 1] = v.y; q[k + 2] = v.z; } } }
  maj(dt) { this.acc = Math.min(.05, this.acc + dt); this.ancre(4, this.v); const k = 12; if ((this.v.x - this.p[k]) ** 2 + (this.v.z - this.p[k + 2]) ** 2 > 4) this.poser(true); let n = 0; while (this.acc > .0082 && n++ < 3) { const h = Math.min(.0167, this.acc); this.acc -= h; this.avancer(h); } this.g.attributes.position.needsUpdate = true; this.g.computeVertexNormals(); }
  avancer(dt) {
    const { nx: X, ny: Y, p, q, v } = this, m = this.m, ha = this.o.L / (Y - 1), T = U.uT.value, f = Math.exp(-2.4 * dt), ve = lerp(1, 1.9, lisse(-10, 60, m.pos.x)), v0 = (1.1 + Math.sin(T * .7) * .7) * ve, N = X * Y, lim = .30;
    for (let k = X; k < N; k++) { const i = k * 3, x = p[i], y = p[i + 1], z = p[i + 2], n = (Math.sin(T * 2.7 + k * .4 + x) + Math.sin(T * 4.3 + k * .9)) * ve, a = clamp((x - q[i]) * f, -lim, lim), b = clamp((y - q[i + 1]) * f, -lim, lim), c = clamp((z - q[i + 2]) * f, -lim, lim); q[i] = x; q[i + 1] = y; q[i + 2] = z; p[i] = x + a + (v0 * .5 + n * .5) * dt * dt; p[i + 1] = y + b - 9.8 * dt * dt; p[i + 2] = z + c + (v0 * .3 + n * .45) * dt * dt; }
    this.poser(false); m.J.haut.getWorldPosition(v); const hx = v.x, hy = v.y, hz = v.z; m.J.bassin.getWorldPosition(v); const bx = v.x, by = v.y, bz = v.z, sol = m.sol + .03, co = Math.cos(m.cap), si = Math.sin(m.cap), rx = .25, rz = this.o.dos, dh = Math.max(.2, hy - by);
    const lie = (a, b, L, fixe) => { const dx = p[b] - p[a], dy = p[b + 1] - p[a + 1], dz = p[b + 2] - p[a + 2], l = Math.sqrt(dx * dx + dy * dy + dz * dz) || 1e-6, d = (l - L) / l; if (fixe) { p[b] -= dx * d; p[b + 1] -= dy * d; p[b + 2] -= dz * d; } else { const e = d * .5; p[a] += dx * e; p[a + 1] += dy * e; p[a + 2] += dz * e; p[b] -= dx * e; p[b + 1] -= dy * e; p[b + 2] -= dz * e; } };
    for (let it = 0; it < 3; it++) { for (let j = 0; j < Y; j++) { const la = (this.o.r * 2.35 + j / (Y - 1) * this.o.ev) / (X - 1); for (let i = 0; i < X; i++) { const k = (j * X + i) * 3; if (j) lie(k - X * 3, k, ha, j === 1); if (i && j) lie(k - 3, k, la); } }
      for (let i = X * 3; i < N * 3; i += 3) { const t = clamp((hy - p[i + 1]) / dh, 0, 1), cx = lerp(hx, bx, t), cz = lerp(hz, bz, t), dx = p[i] - cx, dz = p[i + 2] - cz; let lx = dx * co - dz * si, lz = dx * si + dz * co; if (lz > .03) { lz = lerp(lz, .03, .5); p[i] = cx + lx * co + lz * si; p[i + 2] = cz - lx * si + lz * co; } const ev = p[i + 1] < by ? 1 + (by - p[i + 1]) * .25 : 1, e = Math.hypot(lx / (rx * ev), lz / (rz * ev)); if (e < 1 && e > 1e-4) { lx /= e; lz /= e; p[i] = cx + lx * co + lz * si; p[i + 2] = cz - lx * si + lz * co; } if (p[i + 1] < sol) p[i + 1] = sol; } }
  }
}
