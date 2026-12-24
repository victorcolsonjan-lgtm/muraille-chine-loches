// Le relief : une vallée qui part de la Caldeira, franchit la faille et finit dans l'Abîme gelé.
import { THREE, U, MONDE, clamp, lerp, lisse, bruit, fbm, crete, alea, semer, image, matiere, TACTILE } from './base.js';

// Le chemin : x, hauteur, z. Les trois ponts sont posés sur ses parties droites.
export const CHEMIN = [[-170, 1, 6], [-158, 1, 6], [-140, 1, 8], [-118, 1.5, 2], [-98, 3, -4], [-60, 3, -4], [-42, 4, 4], [-24, 5, 0], [24, 5, 0], [44, 7, -6], [58, 9, -10], [70, 10, -8], [106, 10, -8], [124, 12, -2], [142, 14, 0], [178, 14, 0]];
export const PONTS = [
  { x0: -95, x1: -62.5, z: -4, l: 3.6, y: () => 3.02 },
  { x0: -21, x1: 24, z: 0, l: 4.6, y: () => 5.02 },
  { x0: 68, x1: 104, z: -8, l: 1.55, y: x => 10.02 - 2.1 * (1 - ((x - 86) / 18) ** 2) },
];
export const riviere = z => -79 + 9 * Math.sin(z * .03);
export const faille = z => 6 * Math.sin(z * .03) + 3 * Math.sin(z * .071 + 1);
export const gouffre = z => 88 + 9 * Math.sin(z * .035);
export function surChemin(x, z) {
  let d = 1e9, y = 0, zc = 0;
  for (let i = 0; i < CHEMIN.length - 1; i++) {
    const a = CHEMIN[i], b = CHEMIN[i + 1], dx = b[0] - a[0], dz = b[2] - a[2], t = clamp(((x - a[0]) * dx + (z - a[2]) * dz) / (dx * dx + dz * dz)), e = Math.hypot(x - a[0] - dx * t, z - a[2] - dz * t);
    if (e < d) { d = e; y = lerp(a[1], b[1], t); }
    if (x >= a[0] && x <= b[0]) zc = lerp(a[2], b[2], (x - a[0]) / dx);
  }
  if (x < CHEMIN[0][0]) zc = 6;
  return [d, y, zc];
}
const strates = (h, f, k) => { const u = h / f, i = Math.floor(u), r = u - i; return lerp(h, (i + lisse(.25, .95, r)) * f, k); };
export function relief(x, z) {
  const [d, y, zc] = surChemin(x, z), b = lisse(-10, 10, x - faille(z)), s = z - zc;
  const n1 = fbm(x * .022, z * .022, 4), n2 = fbm(x * .06 + 9, z * .06, 3), r = crete(x * .018 + 3, z * .018, 4);
  const w = lerp(9.5, 8.5, b); let h = y + lisse(w, w + 18, d) * (n2 * 4 + Math.max(0, n1) * 9) + n2 * .3;
  // falaise sud, plus déchiquetée côté glace
  const a = 27 + n1 * 16 + n2 * 5, k = lisse(a, a + lerp(11, 17, b), s); h += k * (lerp(24, 20, b) + r * lerp(15, 30, b) + lisse(60, 110, s) * 18);
  // nord : lac de lave d'un côté, parois glacées de l'autre
  const a2 = 19 + n1 * 14, k2 = lisse(a2, a2 + 9, -s) * (1 - b); if (k2 > 0) { const i = crete(x * .035 + 7, z * .035, 3); h = lerp(h, -19 + Math.max(0, i - .50) * 62 + lisse(.62, .8, i) * 9, k2); }
  const a3 = 27 + n1 * 15 + n2 * 4, k3 = lisse(a3, a3 + 16, -s) * b * lisse(16, 34, x); h += k3 * (15 + r * 34);
  // bouts de la vallée
  h += lisse(-168, -184, x) * (22 + r * 20) * (1 - k2); h += lisse(186, 204, x) * (16 + r * 44);
  h = strates(h, 5.2, .55 * Math.max(k, k3, lisse(-168, -180, x)));
  // failles creusées à travers tout
  const e = n2 * 3 * lisse(6, 14, d);
  const kr = lisse(15 + e, 10 + e, Math.abs(x - riviere(z))) * lisse(37, 30, s); h = lerp(h, Math.min(h, -19), kr);
  const kf = lisse(18 + e, 11.5 + e, Math.abs(x - faille(z))); h = lerp(h, Math.min(h, -21), kf);
  const kg = lisse(18 + e, 11.5 + e, Math.abs(x - gouffre(z))); h = lerp(h, Math.min(h, -64), kg);
  return h;
}

export const T = {}; // grille des hauteurs, partagée par la marche, la caméra et les lueurs
export function solTerrain(x, z) {
  const u = clamp((x - MONDE.x0) / T.p, 0, T.nx - 1.001), v = clamp((z - MONDE.z0) / T.p, 0, T.nz - 1.001), i = u | 0, j = v | 0, f = u - i, g = v - j, h = T.h, k = j * T.nx + i;
  return lerp(lerp(h[k], h[k + 1], f), lerp(h[k + T.nx], h[k + T.nx + 1], f), g);
}
function flou(src, nx, nz, r) { // flou en deux passes, trois fois pour une cloche douce
  let a = src.slice(), b = new Float32Array(a.length);
  for (let q = 0; q < 2; q++) {
    for (let j = 0; j < nz; j++) { let s = 0; const o = j * nx; for (let i = -r; i <= r; i++) s += a[o + clamp(i, 0, nx - 1)]; for (let i = 0; i < nx; i++) { b[o + i] = s / (2 * r + 1); s += a[o + Math.min(nx - 1, i + r + 1)] - a[o + Math.max(0, i - r)]; } }
    for (let i = 0; i < nx; i++) { let s = 0; for (let j = -r; j <= r; j++) s += b[clamp(j, 0, nz - 1) * nx + i]; for (let j = 0; j < nz; j++) { a[j * nx + i] = s / (2 * r + 1); s += b[Math.min(nz - 1, j + r + 1) * nx + i] - b[Math.max(0, j - r) * nx + i]; } }
  }
  return a;
}

export const FS_ROCHE = `
varying vec3 vP,vN;varying vec4 vD;uniform sampler2D tR,tRn,tNe,tNn,tDa,tDn;uniform float uLoin;
void main(){vec3 N=normalize(vN),V=normalize(uCam-vP);float b=monde(vP),di=length(uCam-vP);
vec3 w=pow(abs(N),vec3(5.));w/=w.x+w.y+w.z;float e=uLoin>.5?.018:.105;vec3 p=vP*e;
vec3 cx=texture2D(tR,p.zy).rgb,cy=texture2D(tR,p.xz).rgb,cz=texture2D(tR,p.xy).rgb,co=cx*w.x+cy*w.y+cz*w.z;
vec3 p2=vP*e*.23+.37;vec3 c2=texture2D(tR,p2.zy).rgb*w.x+texture2D(tR,p2.xz).rgb*w.y+texture2D(tR,p2.xy).rgb*w.z;
vec2 m=vec2(.51,.498);vec3 nx=nrm(texture2D(tRn,p.zy),m),ny=nrm(texture2D(tRn,p.xz),m),nz=nrm(texture2D(tRn,p.xy),m),n2=nrm(texture2D(tRn,p2.xz)*w.y+texture2D(tRn,p2.zy)*w.x+texture2D(tRn,p2.xy)*w.z,m);
vec3 g=vec3(0.,nx.y,nx.x)*w.x+vec3(ny.x,0.,-ny.y)*w.y+vec3(nz.x,nz.y,0.)*w.z;g+=(vec3(0.,n2.y,n2.x)*w.x+vec3(n2.x,0.,-n2.y)*w.y+vec3(n2.x,n2.y,0.)*w.z)*1.1;
float q=texture2D(tF,vP.xz*.021).b,q2=texture2D(tF,vP.xz*.11+vP.y*.05).b,lu=dot(co,vec3(.34));
vec3 n=normalize(N+g*1.05);float ao=vD.x;
// basalte : noir, cendre sur les plats, soufre par taches, braise dans les fissures
vec3 ba=mix(vec3(dot(co*co,vec3(.34))),co*co,.30)*(.42+1.5*c2.r)*vec3(.90,.86,.88);float pl=smoothstep(.72,.95,N.y);ba=mix(ba,vec3(.085,.074,.070)*(.6+lu),pl*smoothstep(.42,.65,q)*.7);ba=mix(ba,vec3(.20,.13,.045)*lu*2.,smoothstep(.70,.80,q)*smoothstep(.45,.6,q2)*.35);
// glace : roche bleue, neige sur tout ce qui regarde le ciel, glace vive sur les parois
vec3 ro=co*co*(.8+1.5*c2.r)*vec3(.95,1.12,1.32);float sn=smoothstep(.56,.74,N.y+(lu-.36)*.55+(q2-.5)*.22+g.y*.10);
float gl=smoothstep(.50,.66,q+.12*(q2-.5)+vD.z*.25)*smoothstep(.86,.55,N.y)*step(uLoin,.5);
vec3 ne=texture2D(tNe,vP.xz*.16).rgb;ne=vec3(.62,.71,.83)*(.55+.45*ne.r*ne.r*1.6);vec3 nn=nrm(texture2D(tNn,vP.xz*.16),vec2(.576));
vec3 ic=mix(vec3(.10,.34,.44),vec3(.50,.74,.84),lu*1.3);
vec3 ag=mix(ro,ic,gl);ag=mix(ag,ne,sn);
float ror=mix(.82,.62,1.-lu),roa=mix(mix(.80,.16+.3*lu,gl),.72,sn);
// dalles anciennes sous les pas
float da=vD.y*step(uLoin,.5);if(da>.01){vec2 u=vP.xz*.21;vec3 dc=texture2D(tDa,u).rgb;vec3 dn=nrm(texture2D(tDn,u),vec2(.5));float us=smoothstep(.30,.62,da+(q2-.5)*.75+(q-.5)*.5);float joint=smoothstep(.20,.36,dc.g);
vec3 d1=mix(vec3(dot(dc*dc,vec3(.34))),dc*dc,.35)*vec3(.50,.46,.46),d2=dc*dc*vec3(.95,1.05,1.18);ba=mix(ba,d1*(.35+.65*joint),us);float ds=us*smoothstep(-.12,.16,dc.g-(.44+(q-.5)*1.1+(ne.r-.80)*.9));ag=mix(ag,d2,ds*.9);sn*=1.-ds*.9;n=mix(n,normalize(N+vec3(dn.x,0.,-dn.y)*.9),us*mix(1.,.6,b));roa=mix(roa,.45,ds);ror=mix(ror,.50,us);}
n=normalize(mix(n,normalize(N+vec3(nn.x,0.,-nn.y)*1.1+g*.12),sn*b));
vec3 al=mix(ba,ag,b);float r=mix(ror,roa,b),so=b*max(sn*.35,gl*.6);
vec3 c=eclairer(vP,n,V,al,r,0.,ao,b,so);
if(uLoin<.5){// fissures de braise
vec3 f=texture2D(tF,vP.xz*.055+N.zx*vP.y*.05).rgb,f2=texture2D(tF,vP.xz*.17+.3).rgb;float ma=(1.-b)*smoothstep(.46,.66,q+vD.w*.45)*(1.-vD.y*.75);float h=(smoothstep(.45,.95,f.g)*.75+smoothstep(.35,.9,f2.r)*.35)*ma*(.75+.25*sin(uT*.9+q2*18.));
c=mix(c,c*.35,smoothstep(.2,.6,f.g)*ma);c+=chaud(h)*.85;
// coeur de la glace
c+=vec3(.02,.20,.27)*gl*b*(1.-sn)*(.25+pow(1.-max(0.,dot(n,V)),2.)*.8)*ao;float ec=texture2D(tF,vP.xz*2.7).b*texture2D(tF,vP.zx*3.9+V.xz*.6).b;c+=vec3(.9,1.,1.1)*sn*b*smoothstep(.47,.60,ec)*smoothstep(22.,3.,di)*max(0.,dot(N,uSun))*1.4;}
gl_FragColor=vec4(brume(c,vP,uLoin>.5?.62:1.),1.);}`;
const VS_SOL = `attribute vec4 aD;varying vec3 vP,vN;varying vec4 vD;void main(){vP=position;vN=normal;vD=aD;gl_Position=projectionMatrix*viewMatrix*vec4(position,1.);}`;
export const texRoche = () => ({ tR: { value: image('roche') }, tRn: { value: image('roche_n') }, tNe: { value: image('neige') }, tNn: { value: image('neige_n') }, tDa: { value: image('dalles') }, tDn: { value: image('dalles_n') } });

export function creerTerrain(scene) {
  const p = T.p = TACTILE ? 1.2 : .8, nx = T.nx = Math.round(420 / p) + 1, nz = T.nz = Math.round(280 / p) + 1, h = T.h = new Float32Array(nx * nz);
  for (let j = 0; j < nz; j++) for (let i = 0; i < nx; i++) h[j * nx + i] = relief(MONDE.x0 + i * p, MONDE.z0 + j * p);
  const f1 = flou(h, nx, nz, Math.round(2.4 / p)), f2 = flou(h, nx, nz, Math.round(8 / p));
  const P = new Float32Array(nx * nz * 3), N = new Float32Array(nx * nz * 3), D = new Uint8Array(nx * nz * 4);
  for (let j = 0; j < nz; j++) for (let i = 0; i < nx; i++) {
    const k = j * nx + i, x = MONDE.x0 + i * p, z = MONDE.z0 + j * p, y = h[k], dx = (h[j * nx + Math.min(nx - 1, i + 1)] - h[j * nx + Math.max(0, i - 1)]) / (2 * p), dz = (h[Math.min(nz - 1, j + 1) * nx + i] - h[Math.max(0, j - 1) * nx + i]) / (2 * p), pe = lisse(.9, 2.2, Math.hypot(dx, dz));
    // les parois avancent et reculent selon la hauteur : surplombs, bancs de roche
    const o = pe * 1.5 * bruit(y * .42 + x * .05, (x + z) * .07 + 3), q = pe * 1.5 * bruit(y * .42 + 40, (x - z) * .07);
    P[k * 3] = x + o; P[k * 3 + 1] = y; P[k * 3 + 2] = z + q;
    const [d] = surChemin(x, z), bo = Math.min(Math.abs(x - riviere(z)), z < 0 ? 99 : 99);
    D[k * 4] = 255 * clamp(1 - (f1[k] - y) * .16 - (f2[k] - y) * .040, .16, 1); D[k * 4 + 1] = 255 * lisse(5.6, 2.2, d); D[k * 4 + 2] = 255 * lisse(34, 14, Math.abs(x - gouffre(z))); D[k * 4 + 3] = 255 * lisse(24, 11, Math.min(bo, Math.abs(x - faille(z) + 4)));
  }
  for (let j = 0; j < nz; j++) for (let i = 0; i < nx; i++) { const k = j * nx + i, a = (j * nx + Math.max(0, i - 1)) * 3, b = (j * nx + Math.min(nx - 1, i + 1)) * 3, c = (Math.max(0, j - 1) * nx + i) * 3, d = (Math.min(nz - 1, j + 1) * nx + i) * 3; const ux = P[b] - P[a], uy = P[b + 1] - P[a + 1], uz = P[b + 2] - P[a + 2], vx = P[d] - P[c], vy = P[d + 1] - P[c + 1], vz = P[d + 2] - P[c + 2]; let x = vy * uz - vz * uy, y = vz * ux - vx * uz, z = vx * uy - vy * ux; if (y < .02) y = .02; const l = Math.hypot(x, y, z) || 1; N[k * 3] = x / l; N[k * 3 + 1] = y / l; N[k * 3 + 2] = z / l; }
  const aP = new THREE.BufferAttribute(P, 3), aN = new THREE.BufferAttribute(N, 3), aD = new THREE.BufferAttribute(D, 4, true), M = matiere(VS_SOL, FS_ROCHE, { ...texRoche(), uLoin: { value: 0 } }), CX = 7, CZ = 5, G = new THREE.Group();
  for (let c = 0; c < CX; c++) for (let l = 0; l < CZ; l++) { // morceaux : seuls ceux que l'on voit sont dessinés
    const i0 = Math.floor(c * (nx - 1) / CX), i1 = Math.floor((c + 1) * (nx - 1) / CX), j0 = Math.floor(l * (nz - 1) / CZ), j1 = Math.floor((l + 1) * (nz - 1) / CZ), I = []; let mi = 1e9, ma = -1e9;
    for (let j = j0; j < j1; j++) for (let i = i0; i < i1; i++) { const a = j * nx + i, b = a + 1, d = a + nx, e = d + 1; mi = Math.min(mi, h[a]); ma = Math.max(ma, h[a]); if (Math.abs(h[a] - h[e]) < Math.abs(h[b] - h[d])) I.push(a, d, e, a, e, b); else I.push(a, d, b, b, d, e); }
    const g = new THREE.BufferGeometry(); g.setAttribute('position', aP); g.setAttribute('normal', aN); g.setAttribute('aD', aD); g.setIndex(I);
    const w = (i1 - i0) * p, z = (j1 - j0) * p; g.boundingSphere = new THREE.Sphere(new THREE.Vector3(MONDE.x0 + i0 * p + w / 2, (mi + ma) / 2, MONDE.z0 + j0 * p + z / 2), Math.hypot(w / 2, (ma - mi) / 2, z / 2) + 2); G.add(new THREE.Mesh(g, M));
  }
  scene.add(G); return G;
}

// ---- lueurs : deux petites images qui disent, à chaque endroit, d'où vient la lumière chaude ou bleue
export const FEUX = [], FROIDS = [];
export function creerLueurs() {
  const nx = 420, nz = 280, la = new Float32Array(nx * nz), ab = la.slice(), fe = la.slice(), fr = la.slice(), hy = la.slice(), po = la.slice();
  for (let j = 0; j < nz; j++) for (let i = 0; i < nx; i++) { const x = MONDE.x0 + i + .5, z = MONDE.z0 + j + .5, y = solTerrain(x, z), k = j * nx + i, b = lisse(-6, 6, x - faille(z)); if (y < MONDE.LAVE) la[k] = 1 - b; if (y < -22 && x > 40) ab[k] = 1; if (y < MONDE.LAVE && x < 40) ab[k] = b * .35; }
  const mettre = (L, A, ray) => { for (const [x, y, z, f = 1] of L) for (let j = -ray; j <= ray; j++) for (let i = -ray; i <= ray; i++) { const u = Math.round(x - MONDE.x0) + i, v = Math.round(z - MONDE.z0) + j; if (u < 0 || v < 0 || u >= nx || v >= nz) continue; const d2 = i * i + j * j, q = f * Math.max(0, 1 - d2 / (ray * ray)) ** 2 / (1 + d2 * .10), k = v * nx + u; A[k] += q; hy[k] += y * q; po[k] += q; } };
  mettre(FEUX, fe, 12); mettre(FROIDS, fr, 10);
  const l1 = flou(la, nx, nz, 3), l2 = flou(la, nx, nz, 10), a1 = flou(ab, nx, nz, 3), a2 = flou(ab, nx, nz, 9), H = THREE.DataUtils.toHalfFloat, A = new Uint16Array(nx * nz * 4), B = A.slice();
  for (let k = 0; k < nx * nz; k++) { A[k * 4] = H(l1[k] * .7 + l2[k] * .75); A[k * 4 + 1] = H(a1[k] * .7 + a2[k] * .8); B[k * 4] = H(fe[k]); B[k * 4 + 1] = H(fr[k]); B[k * 4 + 2] = H(po[k] > 0 ? hy[k] / po[k] / 64 : 0); A[k * 4 + 3] = B[k * 4 + 3] = H(1); }
  for (const [n, D] of [['tG1', A], ['tG2', B]]) { const t = new THREE.DataTexture(D, nx, nz, THREE.RGBAFormat, THREE.HalfFloatType); t.minFilter = t.magFilter = THREE.LinearFilter; t.needsUpdate = true; U[n].value = t; }
}

// ---- horizon : montagnes noires d'un côté, pics gelés de l'autre, et le volcan
export function creerHorizon(scene) {
  const na = TACTILE ? 200 : 320, nr = TACTILE ? 44 : 64, P = [], D = [], I = [];
  for (let j = 0; j <= nr; j++) for (let i = 0; i <= na; i++) {
    const a = i / na * Math.PI * 2, t = j / nr, r = 1 + t * t * 5.2, x = Math.cos(a) * 205 * r, z = Math.sin(a) * 138 * r, b = lisse(-60, 90, x), c = crete(x * .0052 + 2, z * .0052, 5), n = fbm(x * .012, z * .012, 3);
    let h = lerp(-4, 14, lisse(1, 1.5, r)) + lisse(1.05, 2.6, r) * (c * lerp(150, 235, b) - lerp(38, 48, b)) * lisse(6.2, 3.8, r) * 1.05 + n * 14;
    const lac = lisse(60, -40, x) * lisse(-60, -150, z) * lisse(-640, -470, z); h = lerp(h, -30, lac); const ouest = lisse(-150, -210, x) * lisse(-170, -110, z); h += ouest * 14 * lisse(1.6, 1.1, r);
    P.push(x, j === 0 ? Math.min(h, -14) : h, z); D.push(1, 0, 0, 0);
  }
  for (let j = 0; j < nr; j++) for (let i = 0; i < na; i++) { const a = j * (na + 1) + i, d = a + na + 1; I.push(a, a + 1, d, a + 1, d + 1, d); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); g.setAttribute('aD', new THREE.Float32BufferAttribute(D, 4)); g.setIndex(I); g.computeVertexNormals();
  const m = new THREE.Mesh(g, matiere(VS_SOL, FS_ROCHE, { ...texRoche(), uLoin: { value: 1 } }, { side: THREE.DoubleSide })); m.frustumCulled = false; scene.add(m);

  // le volcan, ses coulées et son cratère ouvert
  const cone = (cx, cz, H, R, fente) => {
    const nA = 160, nR = 60, P = [], I = [], C = []; for (let j = 0; j <= nR; j++) for (let i = 0; i <= nA; i++) { const a = i / nA * Math.PI * 2, t = j / nR, r = R * (.085 + .915 * t), co = Math.cos(a), si = Math.sin(a), ar = crete(co * 2.6 + 5, si * 2.6 + t * 1.1, 4); let h = H * (1 - t) ** 1.75 + (ar - .5) * H * .26 * lisse(0, .25, t) * lisse(1.1, .5, t); if (j === 0) h -= H * .10; h -= H * .05 * lisse(.12, 0, t) * (Math.sin(a * 3 + 1) * .5 + .5); P.push(cx + co * r, h - 16, cz + si * r); C.push(a * R * .16, t * R * .9, t, 0); }
    for (let j = 0; j < nR; j++) for (let i = 0; i < nA; i++) { const a = j * (nA + 1) + i, d = a + nA + 1; I.push(a, a + 1, d, a + 1, d + 1, d); }
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); g.setAttribute('aD', new THREE.Float32BufferAttribute(C, 4)); g.setIndex(I); g.computeVertexNormals();
    const m = new THREE.Mesh(g, matiere(VS_SOL, `varying vec3 vP,vN;varying vec4 vD;uniform sampler2D tR;uniform float uFe;
void main(){vec3 N=normalize(vN),V=normalize(uCam-vP);float t=vD.z;vec3 r=texture2D(tR,vD.xy*.035).rgb*.6+texture2D(tR,vD.xy*.011).rgb*.6;
float l=length(uCam-vP);vec3 al=r*r*vec3(.8,.62,.56);float nl=max(0.,dot(N,uSun));vec3 c=al*(vec3(.16,.09,.075)+vec3(1.6,.62,.28)*nl);
float w=texture2D(tF,vD.xy*.006+vec2(0.,.2)).b;vec2 q=vec2(vD.x*.0105+(w-.5)*.16,vD.y*.0034-uT*.0012);vec3 f=texture2D(tF,q).rgb;
float co=smoothstep(.30,.72,f.g)*smoothstep(uFe,.0,t+(w-.5)*.5);c+=vec3(3.6,.70,.08)*co*(.7+.5*sin(uT*.6+vD.y*.05))+vec3(2.,1.1,.2)*pow(co,3.);
c+=vec3(2.6,.55,.08)*pow(smoothstep(.16,0.,t),2.)*(1.+.25*sin(uT*1.7));
gl_FragColor=vec4(brume(c,vP,.40),1.);}`, { tR: { value: image('roche') }, uFe: { value: fente } }, { side: THREE.DoubleSide })); m.frustumCulled = false; scene.add(m);
  };
  cone(-120, -455, 235, 260, .75); cone(-395, -330, 130, 170, .45); cone(-330, 250, 150, 190, .3);
}

// ---- la surface de lave, qui refroidit et gèle en passant la frontière
export function creerFluide(scene) {
  const X = [], Z = [], P = [], D = [], I = []; for (let x = -700; x < -210; x += 35) X.push(x); for (let x = -210; x <= 40; x += 2.5) X.push(x); for (let x = 75; x <= 420; x += 35) X.push(x); for (let z = -640; z < -140; z += 25) Z.push(z); for (let z = -140; z <= 140; z += 2.5) Z.push(z);
  const nx = X.length; for (const z of Z) for (const x of X) { P.push(x, MONDE.LAVE, z); const de = x > MONDE.x0 && x < MONDE.x1 && z > MONDE.z0 ? clamp((MONDE.LAVE - solTerrain(x, z)) / 7, -1, 1) : 1; const r = lisse(26, 12, Math.abs(x - riviere(z))) * lisse(-60, -20, z); D.push(de, r, 0, 0); }
  for (let j = 0; j < Z.length - 1; j++) for (let i = 0; i < nx - 1; i++) { const a = j * nx + i, d = a + nx; if (X[i] > 45 && Z[j] >= -140) continue; if (D[a * 4] < 0 && D[(a + 1) * 4] < 0 && D[d * 4] < 0 && D[(d + 1) * 4] < 0) continue; I.push(a, d, a + 1, a + 1, d, d + 1); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(P.map((_, i) => i % 3 === 1 ? 1 : 0), 3)); g.setAttribute('aD', new THREE.Float32BufferAttribute(D, 4)); g.setIndex(I);
  const m = new THREE.Mesh(g, matiere(VS_SOL, `varying vec3 vP,vN;varying vec4 vD;uniform sampler2D tR,tRn;
vec3 couche(vec2 u,float t){vec2 v=mix(vec2(.012,.020),vec2(.004,-.055),vD.y);float a=fract(t*.045),c=fract(t*.045+.5);vec2 w=(texture2D(tF,u*.35).bb-.5)*vec2(.10,.13);vec3 A=texture2D(tF,u+w-v*a*22.*.35).rgb,B=texture2D(tF,u+w+.37-v*c*22.*.35).rgb;return mix(A,B,abs(a*2.-1.));}
void main(){vec3 V=normalize(uCam-vP);float b=monde(vP+vec3(4.,0.,0.)),di=length(uCam-vP);
vec3 f=couche(vP.xz*.032,uT),h=couche(vP.xz*.105+.2,uT*1.3);float g=texture2D(tF,vP.xz*.0055+uT*.0006).b;
float bord=smoothstep(.55,.02,vD.x),ch=smoothstep(.20,.70,f.g)*.80+smoothstep(.28,.9,h.g)*.42*smoothstep(400.,40.,di)+smoothstep(.50,.72,g)*.55+bord*.45+vD.y*.24*smoothstep(.35,.7,f.b);
ch*=smoothstep(.98,.40,b);vec3 r=texture2D(tR,vP.xz*.09).rgb;vec3 n=normalize(vec3(0.,1.,0.)+vec3(h.b-.5,0.,h.r-.3)*.35);
vec3 cr=eclairer(vP,n,V,r*r*vec3(.55,.45,.42),.55,0.,1.,0.,0.);vec3 la=mix(cr,vec3(.0),smoothstep(.1,.5,ch)*.8)+chaud(clamp(ch,0.,1.25))*(.92+.08*sin(uT*.8+g*20.));
// glace
vec3 fi=texture2D(tF,vP.xz*.045+V.xz*.012).rgb,f2=texture2D(tF,vP.xz*.16).rgb;float ne=smoothstep(.50,.68,texture2D(tF,vP.xz*.03+.5).b);
vec3 al=mix(vec3(.035,.17,.23),vec3(.12,.40,.48),g);al=mix(al,vec3(.72,.86,.94),smoothstep(.55,1.,fi.g)*.75+smoothstep(.5,1.,f2.r)*.3);al=mix(al,vec3(.74,.81,.90),ne*.85);
vec3 gl=eclairer(vP,normalize(vec3((f2.b-.5)*.10,1.,(fi.b-.5)*.10)),V,al,mix(.12,.7,ne),0.,1.,1.,.4)+vec3(.0,.10,.14)*(1.-ne);
vec3 c=mix(la,gl,smoothstep(.45,.62,b));gl_FragColor=vec4(brume(c,vP,.62),1.);}`, { tR: { value: image('roche') }, tRn: { value: image('roche_n') } })); m.frustumCulled = false; scene.add(m);
}

// ---- chutes : lave côté Caldeira, glace côté Abîme
export function creerChutes(scene) {
  const ruban = (cx, cz, dx, dz, larg, y0, portee) => { // tombe depuis (cx, cz) dans la direction (dx, dz)
    const n = 26, m = 8, P = [], D = [], I = [], H = y0 - MONDE.LAVE + 1; for (let j = 0; j <= n; j++) for (let i = 0; i <= m; i++) { const t = j / n, u = i / m - .5, s = t < .18 ? (t / .18 - 1) * 5 : portee * Math.sqrt((t - .18) / .82), y = t < .18 ? .35 * (1 - t / .18) : -H * ((t - .18) / .82), l = larg * (1 + .22 * t) * u, cr = (1 - 4 * u * u) * .7; P.push(cx + dx * (s + cr) - dz * l, y0 + y, cz + dz * (s + cr) + dx * l); D.push(i / m, t * (H + 5) / larg, t, 1 - Math.abs(u) * 2); }
    for (let j = 0; j < n; j++) for (let i = 0; i < m; i++) { const a = j * (m + 1) + i, d = a + m + 1; I.push(a, d, a + 1, a + 1, d, d + 1); }
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); g.setAttribute('aD', new THREE.Float32BufferAttribute(D, 4)); g.setIndex(I); g.computeVertexNormals(); return g;
  };
  const M = matiere(VS_SOL, `varying vec3 vP,vN;varying vec4 vD;void main(){vec2 u=vec2(vD.x*.55,vD.y*.16);float v=uT*.16;float a=texture2D(tF,u*vec2(1.,.6)-vec2(0.,v)).b,b=texture2D(tF,u*vec2(2.3,.8)-vec2(.3,v*1.6)).b,f=texture2D(tF,u*vec2(.8,.35)-vec2(.1,v*.7)).g;
float bo=smoothstep(0.,.35,vD.w+(a-.5)*.6);if(bo<.12)discard;float h=a*.55+b*.55+f*.35;h=mix(.35,h*1.05,bo);vec3 c=chaud(clamp(h+.10,0.,1.3))+vec3(.5,.06,.0);c*=mix(1.,.55,smoothstep(.62,.40,h));gl_FragColor=vec4(brume(c,vP,.8),1.);}`, {}, { side: THREE.DoubleSide });
  const zr = 26.5; for (const [a] of [[ruban(riviere(zr), zr, 0, -1, 9, 21, 5)], [ruban(faille(-31) - 13.5, -31, .97, .24, 5.5, 3.5, 3.5)], [ruban(faille(27) - 13, 27, .98, -.2, 3.6, 5, 3)]]) { const m = new THREE.Mesh(a, M); m.frustumCulled = false; scene.add(m); }
}
