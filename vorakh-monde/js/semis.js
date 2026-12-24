// Semis : gravats, éclats de pierre et herbes sèches posés au sol autour du héros, toujours aux mêmes endroits.
import { THREE, matiere, TACTILE } from './base.js';
import { sol, tablier, autour } from './monde.js';
import { solTerrain, climats } from './terrain.js';
import { K } from './macon.js';
import { matBati } from './batir.js';
const PAS = 1.5, R = TACTILE ? 10 : 18, NC = TACTILE ? 900 : 2600, NH = TACTILE ? 260 : 900;
const hac = (a, b, c) => { let h = Math.imul(a, 374761393) ^ Math.imul(b, 668265263) ^ Math.imul(c, 2147483647 - 58391); h = Math.imul(h ^ (h >>> 13), 1274126177); return ((h ^ (h >>> 16)) >>> 0) / 4294967296; };
const bruit = (x, z) => { const i = Math.floor(x), j = Math.floor(z), u = x - i, v = z - j, s = t => t * t * (3 - 2 * t), a = hac(i, j, 9), b = hac(i + 1, j, 9), c = hac(i, j + 1, 9), d = hac(i + 1, j + 1, 9); return a + (b - a) * s(u) + (c - a) * s(v) + (a - b - c + d) * s(u) * s(v); };
let mc, mh, vieux = '', cases = new Map();
export function creerSemis(scene) {
  let g = new THREE.IcosahedronGeometry(1, 1); const p = g.attributes.position, vu = {}; for (let i = 0; i < p.count; i++) { const k = [p.getX(i), p.getY(i), p.getZ(i)].map(v => v.toFixed(3)).join(), f = vu[k] ??= .72 + .45 * hac(i, 3, 1); p.setXYZ(i, p.getX(i) * f, p.getY(i) * f, p.getZ(i) * f); }
  if (g.index) g = g.toNonIndexed(); g.computeVertexNormals(); const d = new Float32Array(p.count * 4); for (let i = 0; i < p.count; i++) d.set([.55 + .45 * Math.min(1, Math.max(0, p.getY(i) + .6)), K.TAILLE, .45, 0], i * 4); g.setAttribute('aD', new THREE.BufferAttribute(d, 4));
  mc = new THREE.InstancedMesh(g, matBati(), NC);
  const P = [], T = [], I = []; for (let b = 0; b < 11; b++) { const a = b * 2.4 + hac(b, 1, 1), l = .55 + .5 * hac(b, 2, 1), pe = .15 + .5 * hac(b, 3, 1), r = .05 * Math.sqrt(b / 11), n = 4, o = P.length / 3; for (let i = 0; i <= n; i++) { const t = i / n, w = .0085 * (1 - t * .92), q = r + pe * t * t * l; for (const s of [1, -1]) { P.push(Math.cos(a) * q - Math.sin(a) * w * s, l * t * (1 - .35 * pe * t), Math.sin(a) * q + Math.cos(a) * w * s); T.push(t, hac(b, 4, 1)); } if (i < n) { const k = o + i * 2; I.push(k, k + 1, k + 2, k + 1, k + 3, k + 2); } } }
  const h = new THREE.BufferGeometry(); h.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); h.setAttribute('aT', new THREE.Float32BufferAttribute(T, 2)); h.setIndex(I);
  mh = new THREE.InstancedMesh(h, matiere(`attribute vec2 aT;varying vec3 vP;varying vec2 vT;uniform float uT;void main(){vec4 p=modelMatrix*instanceMatrix*vec4(position,1.);float a=aT.x*aT.x;p.x+=(sin(uT*1.7+p.x*.9+p.z*.6)+.4*sin(uT*4.3+p.z*3.))*.045*a;p.z+=cos(uT*1.3+p.x*.7)*.035*a;vP=p.xyz;vT=aT;gl_Position=projectionMatrix*viewMatrix*p;}`,
    `varying vec3 vP;varying vec2 vT;void main(){coupe(vP);float b=monde(vP);vec3 V=normalize(uCam-vP),N=normalize(vec3(V.x*.35,1.,V.z*.35));vec3 a=mix(vec3(.030,.052,.024),vec3(.105,.120,.055),vT.x),c=mix(vec3(.10,.060,.034),vec3(.36,.245,.130),vT.x);vec3 al=mix(a,c,b)*(.65+.7*vT.y);vec3 l=eclairer(vP,N,V,al,.8,0.,.30+.70*vT.x,b,.6);gl_FragColor=vec4(brume(l,vP,.9),1.);}`, {}, { side: THREE.DoubleSide }), NH);
  for (const m of [mc, mh]) { m.frustumCulled = false; m.count = 0; m.userData.sansOmbre = 1; m.userData.loin = 1; scene.add(m); }
}
const O = new THREE.Object3D(), dans = (x, z, y) => autour(x, z).some(o => y < o.y1 - .1 && y + .5 > o.y0 && (o.r !== undefined ? (x - o.x) ** 2 + (z - o.z) ** 2 < o.r * o.r : x > o.x0 && x < o.x1 && z > o.z0 && z < o.z1));
const bord = (x, z, y) => autour(x, z).some(o => y < o.y1 - .1 && y + .5 > o.y0 && (o.r !== undefined ? Math.hypot(x - o.x, z - o.z) < o.r + 1.1 : x > o.x0 - 1.1 && x < o.x1 + 1.1 && z > o.z0 - 1.1 && z < o.z1 + 1.1));
function semer(i, j, y) {
  const L = [], den = bruit(i * .23 + 40, j * .23), her = bruit(i * .17, j * .17 + 70);
  for (let n = 0; n < 16; n++) {
    const x = (i + hac(i, j, n * 5)) * PAS, z = (j + hac(i, j, n * 5 + 1)) * PAS, h = sol(x, z, y + 1), herbe = n > 9; if (Math.abs(h - y) > 5 || h < .25) continue; if (herbe && (h > solTerrain(x, z) + .12 || climats(x, z)[2] > .6)) continue; if (dans(x, z, h)) continue; const pr = bord(x, z, h), t = hac(i, j, n * 5 + 2);
    const a = sol(x + .25, z, h + .5) - h, b = sol(x, z + .25, h + .5) - h; if (Math.hypot(a, b) > .28) continue; const pont = tablier(x, z, h);
    if (t > (herbe ? (pont ? .12 : Math.max(0, her * 1.9 - .75) + (pr ? .35 : 0)) : .10 + den * den * .75 + (pr ? .5 : 0))) continue;
    const s = hac(i, j, n * 5 + 3), e = herbe ? .28 + .34 * s : .012 + .030 * s + .11 * Math.pow(s, 9) * (pr ? 1.6 : 1); O.position.set(x, h + (herbe ? -.01 : e * .22), z); O.rotation.set(herbe ? 0 : s * 6, t * 40, herbe ? 0 : s * 3); O.scale.set(e, e * (herbe ? 1 : .62), e * (herbe ? 1 : .8 + .4 * s)); O.updateMatrix(); L.push([herbe, O.matrix.clone()]);
  } return L;
}
export function majSemis(p) {
  const ci = Math.floor(p.x / PAS / 2), cj = Math.floor(p.z / PAS / 2), k = ci + ',' + cj + ',' + Math.round(p.y / 2); if (k === vieux && !majSemis.reste) return; vieux = k; let nc = 0, nh = 0, neuf = 0; const N = Math.ceil(R / PAS), i0 = Math.floor(p.x / PAS), j0 = Math.floor(p.z / PAS), ny = Math.round(p.y / 6); if (cases.size > 6000) cases.clear(); majSemis.reste = 0;
  for (let q = 0; q <= N; q++) for (let i = -q; i <= q; i++) for (let j = -q; j <= q; j += Math.abs(i) === q ? 1 : q * 2 || 1) { if (i * i + j * j > N * N) continue; const c = (i0 + i) + ',' + (j0 + j) + ',' + ny; let L = cases.get(c); if (!L) { if (++neuf > 60) { majSemis.reste = 1; continue; } L = semer(i0 + i, j0 + j, p.y); cases.set(c, L); } for (const [h, m] of L) { if (h) { if (nh < NH) mh.setMatrixAt(nh++, m); } else if (nc < NC) mc.setMatrixAt(nc++, m); } }
  mc.count = nc; mh.count = nh; mc.instanceMatrix.needsUpdate = mh.instanceMatrix.needsUpdate = true;
}
