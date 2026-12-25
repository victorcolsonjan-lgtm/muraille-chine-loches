// La forge : tous les vaisseaux sont bâtis ici, plaque par plaque. L'avant est vers -Z.
import * as THREE from '../lib/three.module.min.js';
let graine = 7; export const semer = s => { graine = s; }; const al = (a = 1, b = 0) => { graine = (graine * 16807) % 2147483647; return b + (a - b) * (graine / 2147483647); };

class Coque { // rassemble des centaines de pièces en un seul maillage
  constructor(pas) { this.p = []; this.n = []; this.t = []; this.c = []; this.pas = pas; this.m = new THREE.Matrix4(); }
  tri(a, b, c, teinte) {
    const e = b.clone().sub(a), f = c.clone().sub(a), n = e.cross(f).normalize(); const A = Math.abs(n.x), B = Math.abs(n.y), D = Math.abs(n.z);
    for (const q of [a, b, c]) { this.p.push(q.x, q.y, q.z); this.n.push(n.x, n.y, n.z); this.c.push(teinte, teinte, teinte); const [s, t] = B >= A && B >= D ? [q.x, q.z] : A >= D ? [q.z, q.y] : [q.x, q.y]; this.t.push(s / this.pas, t / this.pas); }
  }
  face(q, teinte) { for (let i = 1; i < q.length - 1; i++) this.tri(q[0], q[i], q[i + 1], teinte); }
  // solide entre deux contours de même nombre de points
  loft(A, B, teinte = 1, bouts = true, miroir = false) {
    const M = v => { const w = new THREE.Vector3(...v); if (miroir) w.x = -w.x; return w.applyMatrix4(this.m); }, a = A.map(M), b = B.map(M), n = a.length;
    const c = new THREE.Vector3(); [...a, ...b].forEach(v => c.add(v)); c.multiplyScalar(1 / (2 * n));
    const sens = q => { const e = q[1].clone().sub(q[0]), f = q[2].clone().sub(q[0]), m = e.cross(f), o = q.reduce((s, v) => s.add(v), new THREE.Vector3()).multiplyScalar(1 / q.length).sub(c); return m.dot(o) < 0 ? q.slice().reverse() : q; };
    for (let i = 0; i < n; i++) { const k = (i + 1) % n; this.face(sens([a[i], a[k], b[k], b[i]]), teinte * (.86 + .28 * ((i * 7 % 5) / 5))); }
    if (bouts) { this.face(sens(a), teinte); this.face(sens(b), teinte); }
  }
  boite(x, y, z, l, h, p, teinte = 1, { fin = 1, finh = fin, biais = 0 } = {}) { // fin : rétrécit vers l'avant ; biais : décale l'avant
    const r = (s, t, q, e) => [[x - l / 2 * s, y - h / 2 * t + e, q], [x + l / 2 * s, y - h / 2 * t + e, q], [x + l / 2 * s, y + h / 2 * t + e, q], [x - l / 2 * s, y + h / 2 * t + e, q]];
    this.loft(r(fin, finh, z - p / 2, biais), r(1, 1, z + p / 2, 0), teinte);
  }
  tube(x, y, z, r0, r1, p, n = 8, teinte = 1, axe = 'z') {
    const c = (r, q) => Array.from({ length: n }, (_, i) => { const a = (i + .5) / n * Math.PI * 2, u = Math.cos(a) * r, v = Math.sin(a) * r; return axe === 'z' ? [x + u, y + v, z + q] : [x + u, y + q, z + v]; });
    this.loft(c(r0, -p / 2), c(r1, p / 2), teinte);
  }
  finir(mat) {
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(this.p, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(this.n, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(this.t, 2)); g.setAttribute('color', new THREE.Float32BufferAttribute(this.c, 3)); g.computeBoundingSphere();
    return new THREE.Mesh(g, mat);
  }
}

// ---- matières peintes : plaques, rivets, rayures ; fenêtres allumées pour les géants
const toile = n => { const c = document.createElement('canvas'); c.width = c.height = n; return [c, c.getContext('2d', { willReadFrequently: true })]; };
const texture = (c, couleur) => { const t = new THREE.CanvasTexture(c); t.wrapS = t.wrapT = THREE.RepeatWrapping; t.anisotropy = 8; if (couleur) t.colorSpace = THREE.SRGBColorSpace; return t; };
function plaques(n, geant) {
  const [ch, h] = toile(n), [cc, c] = toile(n), [cr, r] = toile(n), [ce, e] = toile(n);
  h.fillStyle = '#808080'; h.fillRect(0, 0, n, n); c.fillStyle = '#6d6f75'; c.fillRect(0, 0, n, n); r.fillStyle = '#6a6a6a'; r.fillRect(0, 0, n, n); e.fillStyle = '#000'; e.fillRect(0, 0, n, n);
  const coupe = (x, y, w, l, k) => {
    if (k > 0 && (w > n / 7 || l > n / 7 || al() < .55) && Math.max(w, l) > n / 26) { const q = (.3 + al() * .4), v = w > l * (.7 + al() * .6); if (v) { const m = Math.round(w * q); coupe(x, y, m, l, k - 1); coupe(x + m, y, w - m, l, k - 1); } else { const m = Math.round(l * q); coupe(x, y, w, m, k - 1); coupe(x, y + m, w, l - m, k - 1); } return; }
    const g = Math.round(118 + al() * 30), t = Math.round(66 + al() * 62), b = Math.round(60 + al() * 75), E = Math.max(1, n / 512);
    h.fillStyle = `rgb(${g},${g},${g})`; h.fillRect(x + E, y + E, w - 2 * E, l - 2 * E); h.fillStyle = '#1c1c1c'; h.fillRect(x, y, w, E); h.fillRect(x, y, E, l);
    c.fillStyle = `rgb(${t},${t + 1},${t + 5})`; c.fillRect(x, y, w, l); c.fillStyle = 'rgba(0,0,0,.5)'; c.fillRect(x, y, w, E); c.fillRect(x, y, E, l); c.fillStyle = 'rgba(190,195,205,.16)'; c.fillRect(x + E, y + E, w - E, E);
    r.fillStyle = `rgb(${b},${b},${b})`; r.fillRect(x, y, w, l);
    if (al() < .4) { h.fillStyle = '#3c3c3c'; for (let i = 5 * E; i < w - 5 * E; i += 11 * E) { h.fillRect(x + i, y + 4 * E, E * 2, E * 2); h.fillRect(x + i, y + l - 6 * E, E * 2, E * 2); } }
    if (al() < .22) { h.fillStyle = '#2e2e2e'; for (let i = 6 * E; i < l - 8 * E; i += 6 * E) h.fillRect(x + w * .2, y + i, w * .6, 2 * E); }
    if (geant && al() < .34) { const f = al(), cou = f < .82 ? [255, 190, 120] : f < .92 ? [255, 90, 50] : [190, 220, 255]; for (let j = 7 * E; j < l - 7 * E; j += 9 * E) { if (al() < .45) continue; for (let i = 6 * E; i < w - 6 * E; i += 6 * E) if (al() < .5) { const a = .25 + al() * .75; e.fillStyle = `rgba(${cou},${a})`; e.fillRect(x + i, y + j, 3 * E, 2 * E); } } }
  };
  coupe(0, 0, n, n, 9);
  for (let i = 0; i < 240; i++) { const x = al() * n, y = al() * n, l = al() * n * .1; c.strokeStyle = `rgba(${al() < .5 ? '210,210,220' : '10,10,12'},${al() * .22})`; c.beginPath(); c.moveTo(x, y); c.lineTo(x + l, y + (al() - .5) * 5); c.stroke(); r.strokeStyle = 'rgba(30,30,30,.4)'; r.beginPath(); r.moveTo(x, y); r.lineTo(x + l, y); r.stroke(); }
  for (let i = 0; i < 26; i++) { const x = al() * n, y = al() * n, q = n * (.03 + al() * .09), d = c.createRadialGradient(x, y, 0, x, y, q); d.addColorStop(0, 'rgba(8,8,9,.42)'); d.addColorStop(1, 'rgba(8,8,9,0)'); c.fillStyle = d; c.fillRect(x - q, y - q, 2 * q, 2 * q); }
  const H = h.getImageData(0, 0, n, n).data, [cn, N] = toile(n), I = N.createImageData(n, n), a = (x, y) => H[(((y + n) % n) * n + (x + n) % n) * 4] / 255;
  for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) { const dx = (a(x - 1, y) - a(x + 1, y)) * 2.2, dy = (a(x, y + 1) - a(x, y - 1)) * 2.2, k = 127.5 / Math.hypot(dx, dy, 1), i = (y * n + x) * 4; I.data[i] = 127.5 + dx * k; I.data[i + 1] = 127.5 + dy * k; I.data[i + 2] = 127.5 + k; I.data[i + 3] = 255; }
  N.putImageData(I, 0, 0);
  return { map: texture(cc, true), roughnessMap: texture(cr), normalMap: texture(cn), ...(geant ? { emissiveMap: texture(ce, true), emissive: new THREE.Color(0xffffff), emissiveIntensity: 3.2 } : {}) };
}
let MAT = null;
export function matieres(petit) {
  if (MAT) return MAT; semer(5); const n = petit ? 512 : 1024;
  const base = { vertexColors: true, metalness: .82, roughness: 1, envMapIntensity: 1.15 };
  MAT = { chasse: new THREE.MeshStandardMaterial({ ...base, color: 0x8a8d96, ...plaques(n, false) }), geant: new THREE.MeshStandardMaterial({ ...base, color: 0x74777f, metalness: .6, ...plaques(n, true) }),
    verre: new THREE.MeshStandardMaterial({ color: 0x05070b, metalness: .9, roughness: .08, envMapIntensity: 2 }) };
  MAT.chasse.normalScale.set(.8, .8); // un reflet trop fort ferait un carré blanc dans le halo
  for (const m of Object.values(MAT)) m.onBeforeCompile = s => { s.fragmentShader = s.fragmentShader.replace('#include <opaque_fragment>', '#include <opaque_fragment>\n gl_FragColor.rgb=clamp(gl_FragColor.rgb,vec3(0.),vec3(4.));'); };
  return MAT;
}
export const braise = (c, f = 5) => new THREE.MeshBasicMaterial({ color: new THREE.Color(c).multiplyScalar(f) });

// flamme de réacteur : cône transparent dont la lumière coule vers l'arrière
export function flamme(c, r, l) {
  const g = new THREE.CylinderGeometry(r, r * .12, l, 14, 10, true); g.rotateX(Math.PI / 2); g.translate(0, 0, l / 2); g.scale(1, 1, 1);
  const m = new THREE.Mesh(g, new THREE.ShaderMaterial({ transparent: true, depthWrite: false, side: THREE.DoubleSide, blending: THREE.AdditiveBlending, uniforms: { c: { value: new THREE.Color(c) }, p: { value: 1 }, t: { value: 0 }, L: { value: l } },
    vertexShader: 'uniform float L,p; varying float k; varying vec3 n,v; void main(){ vec3 q=position; k=q.z/L; q.z*=.35+p; q.xy*=1.+.25*(1.-k)*(p-1.); vec4 w=modelViewMatrix*vec4(q,1.); n=normalMatrix*normal; v=-w.xyz; gl_Position=projectionMatrix*w; }',
    fragmentShader: 'uniform vec3 c; uniform float t,p; varying float k; varying vec3 n,v; void main(){ float f=abs(dot(normalize(n),normalize(v))); float a=pow(1.-k,1.7)*(.35+.65*f)*(.86+.14*sin(k*46.-t*40.)); vec3 q=mix(c,vec3(1.),pow(1.-k,7.)*.4); gl_FragColor=vec4(q*a*(.8+p*.6),a); }' }));
  return m;
}

function reacteur(co, g, x, y, z, r, teinte, feux) { // tuyère à huit pans, anneaux et cœur
  co.tube(x, y, z - r * 1.6, r * .72, r * 1.02, r * 2.2, 8, .8); co.tube(x, y, z - r * .35, r * 1.16, r * 1.16, r * .5, 8, 1.15); co.tube(x, y, z + r * .12, r * 1.04, r * .9, r * .5, 8, .55);
  for (let i = 0; i < 4; i++) { const a = i * Math.PI / 2 + Math.PI / 4; co.boite(x + Math.cos(a) * r * 1.12, y + Math.sin(a) * r * 1.12, z - r * .7, r * .34, r * .34, r * 1.7, 1.1, { fin: .5 }); }
  const an = new THREE.Mesh(new THREE.TorusGeometry(r * .74, r * .09, 6, 8), braise(teinte, 3)); an.rotation.z = Math.PI / 8; an.position.set(x, y, z + r * .4);
  const di = new THREE.Mesh(new THREE.CircleGeometry(r * .66, 16), braise(teinte, 2.6)); di.position.set(x, y, z + r * .385);
  const co2 = new THREE.Mesh(new THREE.CircleGeometry(r * .33, 16), braise(new THREE.Color(teinte).lerp(new THREE.Color(1, 1, 1), .45), 3)); co2.position.set(x, y, z + r * .42);
  const fl = flamme(teinte, r * .62, r * 7); fl.position.set(x, y, z + r * .4); g.add(an, di, co2, fl); feux.push(fl);
}
const trait = (g, a, b, e, c) => { const A = new THREE.Vector3(...a), B = new THREE.Vector3(...b), m = new THREE.Mesh(new THREE.BoxGeometry(e, e, A.distanceTo(B)), braise(c, 4.5)); m.position.copy(A).lerp(B, .5); m.lookAt(B); g.add(m); };

export function vaisseau(id, teinte) {
  const g = new THREE.Group(), M = matieres(), co = new Coque(4.2), feux = [], T = teinte; semer(id.length * 31 + 3); let canons;
  const aile = (P, y0, y1, ep0, ep1, teint = 1) => { for (const s of [false, true]) { // P : contour vu de dessus, y monte vers le bout
    const L = Math.max(...P.map(q => q[0])), l = Math.min(...P.map(q => q[0])), k = q => (q[0] - l) / (L - l || 1), h = (q, e) => [q[0], y0 + (y1 - y0) * k(q) + e * (ep0 + (ep1 - ep0) * k(q)) / 2, q[1]]; co.loft(P.map(q => h(q, 1)), P.map(q => h(q, -1)), teint, true, s); } };
  if (id === 'corbeau') {
    // corps : nez en lame, dos à arête, verrière
    co.loft([[-.12, -.1, -9], [.12, -.1, -9], [.12, .06, -9], [-.12, .06, -9]], [[-.95, -.55, -3.4], [.95, -.55, -3.4], [.7, .62, -3.4], [-.7, .62, -3.4]], 1.05); co.loft([[-.95, -.55, -3.4], [.95, -.55, -3.4], [.7, .62, -3.4], [-.7, .62, -3.4]], [[-1.15, -.75, 3.6], [1.15, -.75, 3.6], [.72, 1.2, 3.6], [-.72, 1.2, 3.6]], .95);
    co.boite(0, 1.05, 1.6, .62, .7, 5.2, 1.2, { fin: .35, finh: .3, biais: -.2 }); co.boite(0, 1.5, 3.3, .34, .5, 1.6, .7, { fin: .5 });
    // ailes en plaques qui se chevauchent
    aile([[.8, -4.2], [2.4, -1.4], [2.7, 3.2], [.8, 3.6]], .28, .1, .9, .62, 1); aile([[2.2, -1.9], [5.4, .9], [5.3, 3.3], [2.2, 3.3]], .16, -.24, .5, .3, .85); aile([[4.9, .2], [11.4, 4.9], [10.2, 5.2], [4.9, 3.5]], -.12, -1.0, .32, .05, 1.1);
    for (let i = 0; i < 5; i++) { const x = 1.25 + i * .78, z = -3 + i * .72; aile([[x, z], [x + .62, z + .5], [x + .62, z + 3.7 - i * .25], [x, z + 3.9 - i * .25]], .62 - i * .11, .52 - i * .11, .16, .12, i % 2 ? 1.35 : .75); }
    for (const s of [-1, 1]) { co.boite(s * 1.55, -.55, 1.5, .8, .8, 4.6, .7, { fin: .55 }); co.boite(s * 1.25, -1.0, 3.4, .55, .5, 1.5, 1.2); co.boite(s * 5.2, -.35, .9, .26, .26, 3.6, .8, { fin: .5 }); trait(g, [s * 1.95, .56, -.6], [s * 2.4, .42, 1.5], .07, T); trait(g, [s * 5.4, -.03, 1.4], [s * 8.9, -.52, 3.75], .055, T); trait(g, [s * .78, .98, 1.9], [s * .8, 1.06, 3.4], .05, T); }
    reacteur(co, g, 0, .25, 4.1, .78, T, feux); reacteur(co, g, -3.1, -.55, 3.9, .7, T, feux); reacteur(co, g, 3.1, -.55, 3.9, .7, T, feux); canons = [[-5.2, -.35, -1.4], [5.2, -.35, -1.4]];
    const v = new THREE.Mesh(new THREE.SphereGeometry(1, 12, 8), M.verre); v.scale.set(.42, .36, 1.5); v.position.set(0, .55, -3.6); g.add(v);
  } else if (id === 'faucon') {
    co.loft([[-.08, -.08, -10], [.08, -.08, -10], [.08, .05, -10], [-.08, .05, -10]], [[-.7, -.45, -2.5], [.7, -.45, -2.5], [.5, .5, -2.5], [-.5, .5, -2.5]], 1.05); co.loft([[-.7, -.45, -2.5], [.7, -.45, -2.5], [.5, .5, -2.5], [-.5, .5, -2.5]], [[-.8, -.5, 4.2], [.8, -.5, 4.2], [.5, .7, 4.2], [-.5, .7, 4.2]], .9);
    aile([[.5, 1.6], [7.2, -3.6], [7.6, -3.3], [5.4, 2.0], [.5, 4.2]], .1, .5, .5, .06, 1); aile([[.6, .8], [2.9, .2], [2.9, 3.6], [.6, 4.4]], .32, .4, .5, .3, .8); aile([[1.0, 2.6], [1.5, 2.6], [1.9, 5.4], [1.7, 5.6]], .3, 2.3, .5, .12, 1.2); aile([[1.0, -4.8], [2.3, -3.6], [2.2, -3.2], [.7, -3.4]], .02, .12, .16, .05, 1.2);
    for (const s of [-1, 1]) { trait(g, [s * 1.2, .42, 1.2], [s * 6.6, .62, -2.9], .05, T); co.boite(s * 2.9, .25, .6, .24, .24, 5, .8, { fin: .4 }); }
    reacteur(co, g, -1.7, .15, 4.6, .74, T, feux); reacteur(co, g, 1.7, .15, 4.6, .74, T, feux); canons = [[-2.9, .25, -2], [2.9, .25, -2]]; const v = new THREE.Mesh(new THREE.SphereGeometry(1, 12, 8), M.verre); v.scale.set(.34, .34, 1.8); v.position.set(0, .42, -3.2); g.add(v);
  } else {
    co.loft([[-.9, -.5, -7.4], [.9, -.5, -7.4], [.7, .3, -7.4], [-.7, .3, -7.4]], [[-1.9, -1.1, -2], [1.9, -1.1, -2], [1.4, 1.1, -2], [-1.4, 1.1, -2]], 1.05); co.boite(0, 0, 1.2, 3.7, 2.2, 6.4, .9); co.boite(0, 1.45, 1.7, 1.8, .9, 4.2, 1.15, { fin: .5, finh: .3, biais: -.3 });
    aile([[1.7, -3.2], [5.6, -.6], [5.9, 3.4], [1.7, 4.2]], .3, .1, 1.2, .7, 1); aile([[2.2, -2.2], [5.0, -.2], [5.0, 2.6], [2.2, 3.2]], .95, .55, .3, .25, 1.3);
    for (const s of [-1, 1]) { co.boite(s * 6.4, 0, .4, 1.1, 1.3, 8.4, .8, { fin: .35, finh: .5 }); co.boite(s * 6.4, .8, 2, .6, .5, 3, 1.2, { fin: .4 }); co.tube(s * 3.2, -.95, -2.4, .3, .3, 5, 8, .7); for (let i = 0; i < 4; i++) co.boite(s * (2.6 + i * .7), -1.0, 1.2, .5, .5, 2.4, i % 2 ? .7 : 1.2); trait(g, [s * 6.4, .68, -2.6], [s * 6.4, 1.08, .4], .07, T); trait(g, [s * 1.3, 1.0, -2], [s * 1.75, 1.16, 2.4], .06, T); }
    for (const [x, y, r] of [[-1.05, -.2, .8], [1.05, -.2, .8], [-6.4, 0, .66], [6.4, 0, .66]]) reacteur(co, g, x, y, 4.7, r, T, feux); canons = [[-3.2, -.95, -5], [3.2, -.95, -5]]; const v = new THREE.Mesh(new THREE.SphereGeometry(1, 12, 8), M.verre); v.scale.set(.6, .4, 1.2); v.position.set(0, .82, -3.2); g.add(v);
  }
  g.add(co.finir(M.chasse)); g.userData = { feux, canons }; return g;
}

let chasseurModele = null; // une seule géométrie pour tous les chasseurs noirs
export function chasseur() {
  if (!chasseurModele) {
    const g = new THREE.Group(), co = new Coque(5), feux = []; semer(77);
    co.loft([[-.2, -.15, -5.5], [.2, -.15, -5.5], [.2, .1, -5.5], [-.2, .1, -5.5]], [[-1, -.7, 0], [1, -.7, 0], [.7, .8, 0], [-.7, .8, 0]], 1); co.boite(0, 0, 1.6, 2, 1.5, 3.4, .8);
    for (const s of [false, true]) { co.loft([[.8, .3, -1.4], [5.6, 1.1, -3.6], [5.9, 1.1, -3.2], [4.2, .7, 1.6], [.8, .3, 2.6]], [[.8, -.2, -1.4], [5.6, 1.0, -3.6], [5.9, 1.0, -3.2], [4.2, .5, 1.6], [.8, -.2, 2.6]], 1.1, true, s); co.loft([[.8, 0, -.4], [4.0, -1.9, 1.0], [3.6, -1.9, 2.4], [.8, 0, 2.8]], [[.8, -.5, -.4], [4.0, -2.0, 1.0], [3.6, -2.0, 2.4], [.8, -.5, 2.8]], .8, true, s); }
    for (const s of [-1, 1]) { trait(g, [s * 1.2, .42, -.8], [s * 4.8, 1.05, -2.6], .1, 0xff3a12); reacteur(co, g, s * .95, 0, 3.6, .7, 0xff5a1e, feux); }
    const o = new THREE.Mesh(new THREE.OctahedronGeometry(.42), braise(0xff3010, 6)); o.position.set(0, .62, -1.4); g.add(o); g.add(co.finir(matieres().chasse)); chasseurModele = g;
  }
  const c = chasseurModele.clone(true); c.scale.setScalar(1.25); return c;
}

// ---- les géants : croiseur et station. Rend { groupe, moities, boites, noyaux }
function hérisser(co, x0, x1, y, z0, z1, n, h, sens) { for (let i = 0; i < n; i++) { const w = al(14, 2), p = al(26, 4), t = al(h, 1); co.boite(al(x1, x0), y + sens * t / 2, al(z1, z0), w, t, p, al(1.35, .6)); } }
export function croiseur(taille, noyaux, g0) {
  semer(1000 + g0 * 77); const M = matieres(), g = new THREE.Group(), moities = [], boites = [], pts = [], L = 230 * taille, l = 34 * taille, h = 20 * taille;
  for (const k of [-1, 1]) {
    const co = new Coque(70), m = new THREE.Group();
    if (k < 0) { co.loft([[-2, -2, -L], [2, -2, -L], [2, 2, -L], [-2, 2, -L]], [[-l * .62, -h * .5, -L * .42], [l * .62, -h * .5, -L * .42], [l * .45, h * .5, -L * .42], [-l * .45, h * .5, -L * .42]], .9); co.loft([[-l * .62, -h * .5, -L * .42], [l * .62, -h * .5, -L * .42], [l * .45, h * .5, -L * .42], [-l * .45, h * .5, -L * .42]], [[-l * .9, -h * .62, 0], [l * .9, -h * .62, 0], [l * .6, h * .62, 0], [-l * .6, h * .62, 0]], .85); }
    else { co.loft([[-l * .9, -h * .62, 0], [l * .9, -h * .62, 0], [l * .6, h * .62, 0], [-l * .6, h * .62, 0]], [[-l, -h * .7, L * .72], [l, -h * .7, L * .72], [l * .7, h * .75, L * .72], [-l * .7, h * .75, L * .72]], .85); co.boite(0, h * 1.0, L * .42, l * .8, h * .8, L * .42, 1.05, { fin: .6, finh: .5, biais: -h * .15 }); co.boite(0, h * 1.6, L * .5, l * .42, h * .7, L * .16, 1.2, { fin: .7 }); co.boite(0, h * 2.4, L * .52, 3 * taille, h * 1.5, 8 * taille, .8, { fin: .5 }); for (const s of [-1, 1]) { co.boite(s * l * 1.15, -h * .1, L * .38, l * .5, h * .6, L * .5, .75, { fin: .4, finh: .6 }); co.boite(s * l * .32, h * 2.0, L * .54, 1.6, h, 4, .8); } }
    const a = k < 0 ? -L * .8 : 0, b = k < 0 ? 0 : L * .7, W = k < 0 ? .4 : .62;
    hérisser(co, -l * W, l * W, h * .52, a, b, 90, 7 * taille, 1); hérisser(co, -l * W, l * W, -h * .5, a, b, 70, 9 * taille, -1); for (let i = 0; i < 50; i++) { const z = al(b, a), s = al() < .5 ? -1 : 1, q = l * (k < 0 ? .3 + .5 * (1 + z / L) : .88); co.boite(s * q, al(h * .35, -h * .35), z, al(9, 3), al(7, 2), al(34, 6), al(1.35, .6)); } for (let i = 0; i < 9; i++) co.boite(al(l * .4, -l * .4), h * .7 + 8, al(b, a), .8, al(34, 12) * taille, .8, .7);
    m.add(co.finir(M.geant)); g.add(m); moities.push(m);
    if (k > 0) for (const [x, y, r] of [[-l * .55, 0, 9], [l * .55, 0, 9], [0, h * .1, 12]]) { const d = new THREE.Mesh(new THREE.CircleGeometry(r * taille, 20), braise(0xff5a22, 4)); d.position.set(x, y, L * .725); const f = flamme(0xff4a1a, r * taille * .9, 90 * taille); f.position.copy(d.position); m.add(d, f); }
  }
  boites.push([0, 0, -L * .45, l * .55, h * .75, L * .5], [0, h * .3, L * .36, l * 1.1, h * 1.3, L * .38]);
  for (let i = 0; i < noyaux; i++) { const f = noyaux === 1 ? .5 : i / (noyaux - 1), z = -L * .5 + f * L * 1.05, haut = i % 2 === 0; const av = z < 0, o = noyau(taille); o.position.set(haut ? 0 : (i % 4 === 1 ? 1 : -1) * l * (av ? .75 : 1.1), haut ? h * (av ? 1.0 : z > L * .3 ? 2.4 : z > -L * .06 ? 1.95 : 1.1) : 0, z); moities[av ? 0 : 1].add(o); pts.push(o); }
  g.userData = { moities, boites, noyaux: pts, rayon: L }; return g;
}
function noyau(t) { const g = new THREE.Group(), a = new THREE.Mesh(new THREE.IcosahedronGeometry(6.5 * t, 1), braise(0xff2a12, 3.2)), b = new THREE.Mesh(new THREE.TorusGeometry(9.5 * t, 1.1 * t, 6, 20), matieres().chasse), c = b.clone(); a.name = 'coeur'; b.geometry.setAttribute('color', new THREE.Float32BufferAttribute(new Float32Array(b.geometry.attributes.position.count * 3).fill(1), 3)); c.rotation.x = Math.PI / 2; g.add(a, b, c); g.userData = { vie: 130, max: 130 }; return g; }

export function station() { // deux grands anneaux traversés de tours
  semer(4242); const M = matieres(), co = new Coque(80), g = new THREE.Group();
  const arc = (R, e, y, ep) => { const n = 72; for (let i = 0; i < n; i++) { const a = i / n * Math.PI * 2, b = (i + 1.02) / n * Math.PI * 2, s = (q, r, z) => [Math.cos(q) * r, z, Math.sin(q) * r], c = q => [s(q, R - e, y - ep), s(q, R + e, y - ep), s(q, R + e * .8, y + ep), s(q, R - e * .8, y + ep)]; co.loft(c(a), c(b), al(1.2, .8), false); if (i % 2) { const q = (a + b) / 2, r = R + al(e, -e) * .7; co.boite(Math.cos(q) * r, y + ep + 2, Math.sin(q) * r, al(16, 5), al(9, 3), al(16, 5), al(1.3, .7)); } } };
  arc(230, 22, 0, 9); arc(170, 9, 46, 5); arc(205, 7, -34, 4);
  for (let i = 0; i < 7; i++) { const a = i / 7 * Math.PI * 2, r = i ? 215 : 0, x = Math.cos(a) * r, z = Math.sin(a) * r, H = i ? al(190, 90) : 330; co.boite(x, 0, z, i ? 26 : 54, H, i ? 26 : 54, .9); co.boite(x, H * .5 + 30, z, i ? 12 : 26, 90, i ? 12 : 26, .8); co.boite(x, H * .5 + 100, z, 3, 90, 3, .7); co.boite(x, -H * .62, z, i ? 14 : 30, H * .3, i ? 14 : 30, .8); for (let j = 0; j < 16; j++) co.boite(x + al(18, -18), al(H * .45, -H * .5), z + al(18, -18), al(20, 6), al(24, 6), al(20, 6), al(1.3, .6)); if (i) { const c = 10; for (let j = 1; j < c; j++) co.boite(x * j / c, 0, z * j / c, 15, 7, 15, .8); } }
  g.add(co.finir(M.geant)); g.userData = { rayon: 260, boites: [[0, 60, 0, 32, 230, 32]] }; return g;
}
export function rocher(k) { // astéroïde : boule bosselée à cratères
  const g = new THREE.IcosahedronGeometry(1, 5), p = g.attributes.position, v = new THREE.Vector3(), cr = []; semer(300 + k * 19); for (let i = 0; i < 13; i++) cr.push([new THREE.Vector3(al() - .5, al() - .5, al() - .5).normalize(), al(.55, .16)]);
  const on = (x, y, z) => Math.sin(x * 2.1 + k) * Math.cos(y * 2.7 - k * 2) * .16 + Math.sin(z * 4.3 + y * 3.1 + k) * .08 + Math.sin(x * 9 + z * 7) * Math.cos(y * 8) * .035 + Math.sin(x * 21 + y * 17) * Math.sin(z * 19) * .014, c = [];
  for (let i = 0; i < p.count; i++) { v.fromBufferAttribute(p, i).normalize(); let r = 1 + on(v.x, v.y, v.z), o = 0; for (const [d, s] of cr) { const a = v.angleTo(d) / s; if (a < 1.3) { r += (a < 1 ? -.16 * (1 - a * a) : 0) * s * 1.6 + Math.exp(-((a - 1) ** 2) * 40) * .05 * s; if (a < 1) o += .3 * (1 - a); } } v.multiplyScalar(r); p.setXYZ(i, v.x * 1.15, v.y * .86, v.z); const t = .85 - o + (Math.sin(v.x * 31 + v.y * 27) * Math.sin(v.z * 29)) * .09; c.push(t, t * .95, t * .9); }
  g.setAttribute('color', new THREE.Float32BufferAttribute(c, 3)); g.computeVertexNormals(); return g;
}
