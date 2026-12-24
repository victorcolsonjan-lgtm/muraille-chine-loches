// Le relief : une grotte marine ouverte sur l'orage, une cicatrice de lave, puis un canyon rouge creusé par une mine.
import { THREE, U, MONDE, faille, clamp, lerp, lisse, bruit, fbm, crete, alea, semer, image, matiere, TACTILE } from './base.js';
export { faille };

// Le puits de la carrière et ses deux corniches.
export const PUITS = { x: 134, z: -2, R: 47 };
const anneau = (r, y, a0, a1, n) => Array.from({ length: n + 1 }, (_, i) => { const a = lerp(a0, a1, i / n) * Math.PI / 180; return [PUITS.x + Math.cos(a) * r, y, PUITS.z + Math.sin(a) * r]; });
// Chemins : [largeur, points]. Le sol s'aplanit sous eux.
export const CHEMINS = [
  [5.5, [[-194, 14, 50], [-203, 12.2, 36], [-203, 9.4, 14], [-198, 9, 1], [-188, 9, 0]]],                    // rive ouest
  [5.5, [[-203, 9.4, 12], [-207, 12, -8], [-206, 15, -24], [-206, 15, -38]]], [9.5, [[-206, 15, -40], [-226, 15, -40]]],                               // montée vers la cathédrale
  [6, [[-70, 14, 50], [-62, 11.6, 34], [-57, 9, 16], [-60, 9, 0], [-72, 9, 0]]],                            // rive est
  [7, [[-60, 9, 0], [-44, 9, 0], [-26, 9, 0]]],                                                              // parvis de la Cicatrice
  [3.6, [[-60, 10.4, 26], [-68, 7, 29], [-77, 1.3, 33], [-84, 1.3, 39], [-84, 1.3, 47]]],                    // escalier des quais
  [4.4, [[-188, 1.3, 50], [-80, 1.3, 50], [-74, 1.2, 57.5], [-62, 0, 58.5], [-50, -2.4, 57], [-42, -4.4, 50], [-34, -8, 39], [-21, -8, 36]]],     // égouts de cristal
  [3.4, [[-186, 1.3, 49], [-186.5, 3.4, 39], [-192, 6.6, 28], [-201, 9.5, 19]]],
  [7, [[26, 10, 0], [44, 10, 1], [62, 10, 3], [76, 10, 3], [87, 10, 9]]],                                    // entrée de la carrière
  [6.5, [[92, 10, 37], [106, 10, 50], [130, 10, 57], [156, 10, 50], [174, 10, 34], [181, 10, 22]]],          // rive sud du puits
  [5, [[78, 10, 3], [79, 10, -10], [80, 10, -19]]], [9.5, [[50, 10, 4], [50, 10, -16]]], [3.4, [[66, 10, 4], [66, 10, 24]]], [5, [[88, 10, -50], [102, 11, -62], [128, 14, -66], [152, 20, -66], [172, 30, -64], [186, 31, -64]]], // montée au château
  [5, [[210, 31, -56], [224, 24, -44], [230, 14, -24], [226, 10, -4], [222, 10, 12]]],                       // descente vers la forteresse
  [9, [[211, 10, 14], [222, 10, 14], [250, 10, 14]]],
  [4, [[23, -8, 34], [40, -8, 33], [62, -7.4, 29], [82, -6.6, 22], [97, -6, 9]]],                            // galerie basse
  [4.2, anneau(37, -6, 235, 525, 40)],                                                                      // première corniche
  [4.2, [[166, 10, 42], ...anneau(48, 7, 42, 30, 2), ...anneau(43, 1, 14, -4, 3), ...anneau(38, -6, -20, -26, 1)]], // rampe
];
const SEG = []; for (const [w, P] of CHEMINS) for (let i = 0; i < P.length - 1; i++) SEG.push([w, P[i], P[i + 1]]);
// distance au bord du chemin le plus proche, hauteur, largeur
export function surChemin(x, z) {
  let m = 1e9, y = 0, wi = 1; for (const [w, a, b] of SEG) { if (Math.abs(x - (a[0] + b[0]) / 2) > 90) continue; const dx = b[0] - a[0], dz = b[2] - a[2], t = clamp(((x - a[0]) * dx + (z - a[2]) * dz) / (dx * dx + dz * dz)), e = Math.hypot(x - a[0] - dx * t, z - a[2] - dz * t) - w; if (e < m) { m = e; y = lerp(a[1], b[1], t); wi = w; } }
  return [m, y, wi];
}
// Tabliers où l'on marche : segment, demi-largeur, hauteur le long du pont.
const T_ = (ax, az, bx, bz, l, y, o) => { const dx = bx - ax, dz = bz - az, L = Math.hypot(dx, dz); return { ax, az, bx, bz, l, ux: dx / L, uz: dz / L, L, y: typeof y === 'function' ? y : () => y, ...o }; };
export const PONTS = {
  cotes: T_(-190, 0, -70, 0, 4.2, 9.03), cicatrice: T_(-29, 0, 29, 0, 4.6, t => 9.03 + t + 2.2 * Math.sin(t * Math.PI)), echine: T_(-23, 36, 25, 34, 1.5, t => -7.95 + 2.6 * Math.sin(t * Math.PI)),
  terrasse: T_(-196, 50, -68, 50, 6.4, 14.03), galerie: T_(88, 8, 91.5, 38, 4.6, 10.03), fleuve: T_(80, -17, 88.5, -51, 2.4, 10.03),
  fonderie: T_(150, 49, 143, 5, 1.7, t => 10.03 + 2 * lisse(.35, .97, t)), chevalet: T_(178, 21, 215, 13.6, 2.6, 10.03), passerelle: T_(88, 2, 128, -6, 1.6, t => 10.03 + 2 * t),
  quai: T_(-84, 37, -106, 27, 1.5, 1.33), quai2: T_(-79, 32, -90, 19, 1.4, 1.2),
  plateau: T_(127, -7, 152, -1, 8.2, 12.03),
};
export const surPont = (P, x, z, m = 0) => { const a = x - P.ax, b = z - P.az, s = a * P.ux + b * P.uz; return s > -m && s < P.L + m && Math.abs(-a * P.uz + b * P.ux) < P.l - m ? clamp(s / P.L) : -1; };

const strates = (h, f, k) => { const u = h / f, i = Math.floor(u), r = u - i; return lerp(h, (i + lisse(.25, .95, r)) * f, k); };
const caverne = (x, z, n) => { // 0 au coeur, 1 à la paroi : la grande salle, la bouche sur la mer, la bouche sur la Cicatrice
  const a = Math.hypot((x + 130) / 104, (z + 8) / 74), b = z < -20 ? Math.max(Math.abs(x + 122) / 44, 0) : 9, c = x > -92 ? Math.max(Math.abs(z - 6) / 47, 0) : 9; return Math.min(a, b, c, Math.hypot((x + 214) / 26, (z + 40) / 22)) + n; };
export const ravin = z => 197 + 5 * Math.sin(z * .05);
const coulee = (x, z) => { let m = 1e9; const P = [[134, -2], [112, -20], [84, -34], [56, -40], [26, -44], [4, -46]]; for (let i = 0; i < P.length - 1; i++) { const [a, b] = P[i], dx = P[i + 1][0] - a, dz = P[i + 1][1] - b, t = clamp(((x - a) * dx + (z - b) * dz) / (dx * dx + dz * dz)); m = Math.min(m, Math.hypot(x - a - dx * t, z - b - dz * t)); } return m; };
export function relief(x, z) {
  const n1 = fbm(x * .022, z * .022, 4), n2 = fbm(x * .06 + 9, z * .06, 3), r = crete(x * .018 + 3, z * .018, 4), f = x - faille(z); let h, g = null;
  // ---- ouest : la grotte
  if (x < 20) {
    const c = caverne(x, z, n1 * .10 + n2 * .05), mur = lisse(.92, 1.16, c); g = 9 + n2 * .5;
    const bas = Math.max(Math.abs(x + 130) / 60, z > -8 ? (z + 8) / 60 : 0) + n2 * .05; g = lerp(-8 + n2 * 2, g, lisse(.97, 1.06, bas)); // le bassin
    const mer = lisse(-62, -96, z) * lisse(-30, -70, x); g = lerp(g, -10 + n2 * 3, mer * lisse(1.25, .95, c)); // vers le large, le fond descend
    g += mur * (44 + r * 26 + n1 * 14); g = strates(g, 6.5, .35 * mur);
    const large = lisse(-104 + n1 * 16, -126 + n1 * 16, z); const p = crete(x * .030 + 5, z * .034, 3), cap = lisse(-62, -40, x); g = lerp(g, -13 + Math.max(0, p - .60) * 190 * lisse(-100, -130, z) * (1 - cap), large * (1 - cap));
    const ca = lisse(7.5, 5, Math.abs(z + 31 + n2 * 2)) * lisse(-84, -76, x); g = lerp(g, Math.min(g, -4), ca); // le canal qui se jette dans la faille
  }
  // ---- est : la carrière
  if (x > -20) {
    const s = z > 0 ? lisse(68 + n1 * 18 + n2 * 5, 92 + n1 * 18, z) : lisse(-82 + n1 * 14 + n2 * 5, -104 + n1 * 14, z); let q = 10 + n2 * .5 + Math.max(0, n1) * 2.5 + s * (42 + r * 30 + lisse(100, 130, Math.abs(z)) * 14); q += lisse(238 + n2 * 4, 254 + n2 * 4, x) * (36 + r * 24);
    const co = lisse(66, 50, x) * lisse(12, 30, Math.abs(z - 2)) ; q += co * (20 + n1 * 26 + r * 16) * lisse(14, 30, x) * lisse(9, 20, coulee(x, z)); // épaulements au bord de la faille
    q += lisse(46, 34, Math.hypot((x - 198) * .9, (z + 72) * 1.15) + n2 * 8) * 21; q = strates(q, 5.6, .72);
    const d = Math.hypot(x - PUITS.x, z - PUITS.z) + n2 * 3.4 + n1 * 3; let p = q; const R = PUITS.R; p = lerp(p, Math.min(p, -6), lisse(R, R - 6, d)); p = lerp(p, -20, lisse(32.5, 29, d)); p = lerp(p, -42, lisse(23.5, 20, d)); q = p;
    const k = coulee(x, z) + n2 * 3; q = lerp(q, Math.min(q, -42), lisse(12.5, 7.5, k)); const v = Math.abs(x - ravin(z)); q = lerp(q, Math.min(q, -30), lisse(15 + n2 * 4, 9 + n2 * 4, v) * lisse(-34, -22, z)); 
    g = x < 20 ? lerp(g, q, lisse(-12, 12, f)) : q;
  }
  const kf = lisse(24 + n2 * 4 + n1 * 4, 15.5 + n2 * 4, Math.abs(f)) * lisse(-96, -84, z); h = lerp(g, Math.min(g, -42), kf);
  // ---- chemins : plats, et bordés net
  const [d, y] = surChemin(x, z); if (d < 5) { const k = lisse(2.6, 0, d + n2 * .8); h = lerp(h, y, k); }
  return h;
}
export const T = {}; // grille des hauteurs, partagée par la marche, la caméra et les lueurs
export function solTerrain(x, z) {
  const u = clamp((x - MONDE.x0) / T.p, 0, T.nx - 1.001), v = clamp((z - MONDE.z0) / T.p, 0, T.nz - 1.001), i = u | 0, j = v | 0, f = u - i, g = v - j, h = T.h, k = j * T.nx + i;
  return lerp(lerp(h[k], h[k + 1], f), lerp(h[k + T.nx], h[k + T.nx + 1], f), g);
}
function flou(src, nx, nz, r) { // flou en deux passes, deux fois, pour une cloche douce
  let a = src.slice(), b = new Float32Array(a.length);
  for (let q = 0; q < 2; q++) {
    for (let j = 0; j < nz; j++) { let s = 0; for (let i = -r; i <= r; i++) s += a[j * nx + clamp(i, 0, nx - 1)]; for (let i = 0; i < nx; i++) { b[j * nx + i] = s / (2 * r + 1); s += a[j * nx + Math.min(nx - 1, i + r + 1)] - a[j * nx + Math.max(0, i - r)]; } }
    for (let i = 0; i < nx; i++) { let s = 0; for (let j = -r; j <= r; j++) s += b[clamp(j, 0, nz - 1) * nx + i]; for (let j = 0; j < nz; j++) { a[j * nx + i] = s / (2 * r + 1); s += b[Math.min(nz - 1, j + r + 1) * nx + i] - b[Math.max(0, j - r) * nx + i]; } }
  }
  return a;
}
// ---- la voûte
export const VOUTE = { x0: -250, x1: -36, z0: -90, z1: 104 };
const TROUS = [[-150, 4, 9, 5], [-96, 20, 7, 4], [-206, -34, 9, 6], [-122, 30, 5, 8]];
export const trou = (x, z) => { let m = 9; for (const [a, b, c, d] of TROUS) m = Math.min(m, Math.hypot((x - a) / c, (z - b) / d)); return m + bruit(x * .25, z * .25) * .22; };
export function plafond(x, z) {
  if (x < VOUTE.x0 || x > VOUTE.x1 || z < VOUTE.z0 || z > VOUTE.z1 || trou(x, z) < 1) return 999;
  const n = fbm(x * .022, z * .022, 4) * .10, m = fbm(x * .07 + 4, z * .07, 3), k = (r, h) => h * Math.sqrt(Math.max(0, 1 - clamp(r) ** 2.4));
  const a = k(Math.hypot((x + 130) / 112, (z + 8) / 82) + n, 47), b = z < -20 ? k(Math.abs(x + 122) / 50 + n, 37) : 0, c = x > -92 ? k(Math.abs(z - 6) / 54 + n, 40) : 0; const e = k(Math.hypot((x + 214) / 32, (z + 40) / 27) + n, 34), d = Math.max(a, b, c, e); if (d <= 0) return -60;
  return 6 + d - Math.max(0, m) * 9 - crete(x * .05, z * .05, 3) * 4 + 3; // pendeloques et bosses
}

export const FS_ROCHE = `
varying vec3 vP,vN;varying vec4 vD;uniform sampler2D tR,tRn,tGr,tGn,tDa,tDn;uniform float uLoin;
void main(){coupe(vP);vec3 N=normalize(vN),V=normalize(uCam-vP);if(uLoin>1.5&&!gl_FrontFacing)N=-N;float b=monde(vP),di=length(uCam-vP);
vec3 w=pow(abs(N),vec3(5.));w/=w.x+w.y+w.z;float lo=step(.5,uLoin)*step(uLoin,1.5);float e=mix(.105,.02,lo);vec3 pX=vP;float hh0=.5;if(uLoin<.5){if(vD.y>.30&&N.y>.7)pX=creuser(tDa,vP,N,V,.21,.085,di,b);else if(b<.5||N.y>.75)pX=creuser(tR,vP,N,V,b<.5?.105:.13,.20,di,b);else pX=creuser(tGr,vP,N,V,.155,.20,di,b);}vec3 p=pX*e;vec2 m=vec2(.51,.498),h=vec2(.5);
float q=texture2D(tF,vP.xz*.021+vP.y*.007).b,q2=texture2D(tF,vP.xz*.11+vP.y*.05).b,q3=texture2D(tF,vec2(vP.x+vP.z,vP.y)*.034).b;vec3 aA=vec3(0.),aB=vec3(0.),gA=vec3(0.),gB=vec3(0.);float lA=.3,lB=.4,rA=.6,rB=.85,mou=0.;float ao=vD.x;
if(b<.99){vec3 co=texture2D(tR,p.zy).rgb*w.x+texture2D(tR,p.xz).rgb*w.y+texture2D(tR,p.xy).rgb*w.z;vec3 p2=vP*e*.23+.37;vec3 c2=texture2D(tR,p2.zy).rgb*w.x+texture2D(tR,p2.xz).rgb*w.y+texture2D(tR,p2.xy).rgb*w.z;
gA=pente(nrm(texture2D(tRn,p.zy),m),nrm(texture2D(tRn,p.xz),m),nrm(texture2D(tRn,p.xy),m),w)+pente(nrm(texture2D(tRn,p2.zy),m),nrm(texture2D(tRn,p2.xz),m),nrm(texture2D(tRn,p2.xy),m),w)*1.2;lA=dot(co,vec3(.34));
aA=mix(vec3(dot(co*co,vec3(.34))),co*co,.35)*(.45+1.5*c2.r)*vec3(.62,.80,.88);float ruis=smoothstep(.42,.72,q3)*(1.-w.y);aA*=mix(1.,.55,ruis);rA=mix(.62,.20,max(ruis,smoothstep(3.5,.3,vP.y)))+.25*(lA-.3);
mou=smoothstep(.40,.66,q+(lA-.3)*.6+N.y*.12-.05)*smoothstep(-.1,.75,N.y+gA.y*.15);aA=mix(aA,vec3(.068,.095,.040)*(.6+1.7*lA),mou*.80*(1.-lo));float al=smoothstep(3.2,.2,vP.y+(q2-.5)*2.5);aA=mix(aA,vec3(.018,.050,.038)*(.6+lA),al*.8);rA=mix(rA,.85,mou*.8*(1.-al));}
if(b>.01){float s=mix(.042,.011,lo);vec3 g=vec3(pX.x,pX.y+sin(vP.x*.05+vP.z*.037)*1.6,pX.z)*s;vec3 cx=texture2D(tGr,g.zy).rgb,cz=texture2D(tGr,g.xy).rgb;vec3 so=texture2D(tR,pX.xz*.13).rgb;vec3 g2=g*3.7+.21;vec3 dx=texture2D(tGr,g2.zy).rgb,dz=texture2D(tGr,g2.xy).rgb;
vec3 mu=(cx*w.x+cz*w.z)/max(w.x+w.z,.001),md=(dx*w.x+dz*w.z)/max(w.x+w.z,.001);mu=mix(mu,vec3(.50,.34,.26),smoothstep(25.,140.,di)*.45);mu=mu*mu*mix(.45+1.25*md.r,1.05,smoothstep(30.,120.,di)*.75);lB=dot(mu,vec3(.5));
gB=pente(nrm(texture2D(tGn,g.zy),h),vec3(0.),nrm(texture2D(tGn,g.xy),h),w)*1.1+pente(nrm(texture2D(tGn,g2.zy),h),nrm(texture2D(tRn,pX.xz*.13),m)*.7,nrm(texture2D(tGn,g2.xy),h),w)*.6;
float hy=vP.y+sin(vP.x*.05+vP.z*.037)*1.6,bn=texture2D(tF,vec2(floor(hy*.55)*.137+.03,floor(hy*.17)*.31)).b*.5+texture2D(tF,vec2(vP.x+vP.z,vP.y*2.)*.006).b*.5;mu=mix(vec3(dot(mu,vec3(.4,.35,.25))),mu,.78);mu*=mix(vec3(.98,.80,.74),vec3(1.62,1.42,1.24),smoothstep(.34,.62,bn));mu*=.72+.62*texture2D(tR,g.zx*.31+g.y*.21).r*2.2;{float va=textureLod(tF,vec2((vP.x+vP.z)*.0065,vP.y*.0022),2.5).b*.6+textureLod(tF,vec2((vP.x-vP.z)*.019,vP.y*.004+.2),2.5).b*.4;mu*=mix(1.12,.52,smoothstep(.47,.60,va+(lB-.2)*.1)*(1.-w.y));float fi=smoothstep(.62,.92,texture2D(tF,vec2(vP.x+vP.z,vP.y*.6)*.017+.1).g);mu*=1.-.55*fi*(1.-w.y);}mu*=mix(.55,1.,smoothstep(.0,.16,abs(fract(hy/5.6+.06)-.5)*2.-.03))*mix(.7,1.15,smoothstep(.32,.62,q3));vec3 sab=mix(vec3(.205,.130,.092),vec3(.33,.235,.170),q2)*(.45+1.5*so.r);
aB=mix(mu,sab,smoothstep(.45,.85,N.y+(so.r-.3)*.3));float su=smoothstep(6.,-9.,vP.y+(q2-.5)*7.);aB=mix(aB,vec3(dot(aB,vec3(.33)))*vec3(.42,.34,.33),su*.85);aB*=mix(1.,.62,smoothstep(.52,.75,q)*(1.-lo));rB=.86-.25*su;}
// dalles anciennes sous les pas
float da=vD.y*(1.-lo);if(da>.01){vec2 u=pX.xz*.21;vec4 dc4=texture2D(tDa,u);vec3 dc=dc4.rgb,dn=nrm(texture2D(tDn,u),h);float us=smoothstep(.30,.62,da+(q2-.5)*.75+(q-.5)*.5)*smoothstep(.5,.8,N.y);float jo=smoothstep(.30,.55,dc4.a);hh0=dc4.a;vec3 d=dc*dc;
aA=mix(aA,d*vec3(.50,.60,.64)*(.35+.65*jo),us*(1.-mou*.55));rA=mix(rA,.30+.3*q2,us);float niv=.30+.62*smoothstep(.36,.62,q*.55+q2*.45),ens=smoothstep(.2,.6,da)*smoothstep(niv-.10,niv+.10,dc4.a)*smoothstep(.5,.8,N.y);aB=mix(aB,d*vec3(1.25,.98,.82)*(.4+.6*jo),ens*.92);gA=mix(gA,vec3(dn.x,0.,-dn.y)*.9,us);gB=mix(gB,vec3(dn.x,0.,-dn.y)*.8,ens);}
// la limite suit les bancs de roche : l'une perce l'autre
float t=smoothstep(.38,.62,b+(lB-lA)*.6*(1.-abs(b*2.-1.))+(q2-.5)*.35*(1.-abs(b*2.-1.)));vec3 al=mix(aA,aB,t),g=mix(gA,gB,t);float ro=mix(rA,rB,t);vec3 n=normalize(N+g*1.0);
float mo=0.;if(uLoin<.5){float fl=flaque(vP,N.y,mix(lA*1.4,hh0,step(.01,vD.y)),b);al*=mix(1.,.58,fl);ro=mix(ro,.06,fl);n=normalize(mix(n,N,fl*.94));mo=fl*.92;}
vec3 c=eclairer(vP,n,V,al,clamp(ro,.05,.95),0.,ao,b,0.);
if(lo<.5){vec3 f=texture2D(tF,vP.xz*.055+N.zx*vP.y*.05).rgb;float ma=smoothstep(.30,.75,b)*smoothstep(-2.,-22.,vP.y+(q-.5)*14.)+vD.w*smoothstep(.35,.6,b)*smoothstep(.5,.7,q);float hh=smoothstep(.42,.95,f.g)*clamp(ma,0.,1.)*(.75+.25*sin(uT*.9+q2*18.));c=mix(c,c*.35,smoothstep(.2,.6,f.g)*clamp(ma,0.,1.));c+=chaud(hh)*.9;
// veines de cristal dans la roche froide, minerai de sang dans la rouge
float vc=smoothstep(.62,.98,f.r)*smoothstep(.60,.74,q3)*(1.-w.y)*(1.-b);c+=mix(vec3(.03,.75,.95),vec3(.50,.16,1.3),smoothstep(.45,.6,q2))*vc*(.55+.25*sin(uT*1.1+vP.x*.1));
float vr=smoothstep(.66,1.,texture2D(tF,vec2(vP.x+vP.z,vP.y)*.07+.4).g)*smoothstep(.60,.72,q3)*(1.-w.y)*smoothstep(.6,.9,b);c+=vec3(1.7,.07,.035)*vr*(.6+.25*sin(uT*.8+vP.z*.1));
// reflets de l'eau qui dansent sur la pierre
float ca=1.-abs(texture2D(tF,vP.xz*.07+vec2(uT*.010,uT*.006)+q2*.03).b-texture2D(tF,vP.xz*.09-vec2(uT*.008,-uT*.011)).b)*5.;c+=al*vec3(.35,1.15,1.25)*pow(max(0.,ca),5.)*smoothstep(8.,.5,vP.y)*step(-9.,vP.y)*(1.-b)*(.25+jour(vP))*1.3;}
gl_FragColor=vec4(brume(c,vP,mix(1.,.72,lo)),1.-mo);}`;
const VS_SOL = `attribute vec4 aD;varying vec3 vP,vN;varying vec4 vD;void main(){vP=position;vN=normal;vD=aD;gl_Position=projectionMatrix*viewMatrix*vec4(position,1.);}`;
export { VS_SOL };
export const texRoche = () => ({ tR: { value: image('roche') }, tRn: { value: image('roche_n') }, tGr: { value: image('gres') }, tGn: { value: image('gres_n') }, tDa: { value: image('dalles') }, tDn: { value: image('dalles_n') } });

export function preparer() {
  const p = T.p = TACTILE ? 1.3 : .9, nx = T.nx = Math.round(MONDE.L / p) + 1, nz = T.nz = Math.round(MONDE.H / p) + 1, h = T.h = new Float32Array(nx * nz);
  for (let j = 0; j < nz; j++) for (let i = 0; i < nx; i++) h[j * nx + i] = relief(MONDE.x0 + i * p, MONDE.z0 + j * p);
}
export function creerTerrain(scene) {
  const { p, nx, nz, h } = T, f1 = flou(h, nx, nz, Math.round(2.4 / p)), f2 = flou(h, nx, nz, Math.round(8 / p)), P = new Float32Array(nx * nz * 3), N = new Float32Array(nx * nz * 3), D = new Uint8Array(nx * nz * 4);
  for (let j = 0; j < nz; j++) for (let i = 0; i < nx; i++) {
    const k = j * nx + i, x = MONDE.x0 + i * p, z = MONDE.z0 + j * p, y = h[k], dx = (h[j * nx + Math.min(nx - 1, i + 1)] - h[j * nx + Math.max(0, i - 1)]) / (2 * p), dz = (h[Math.min(nz - 1, j + 1) * nx + i] - h[Math.max(0, j - 1) * nx + i]) / (2 * p), pe = lisse(.9, 2.2, Math.hypot(dx, dz)), [d] = surChemin(x, z);
    // les parois avancent et reculent selon la hauteur : surplombs, bancs de roche
    const est = lisse(-20, 20, x), am = pe * lerp(1.7, 1.25, est) * lisse(-1, 3, d), o = am * bruit(y * lerp(.30, .62, est) + x * .03, (x + z) * .06 + 3), q = am * bruit(y * lerp(.30, .62, est) + 40, (x - z) * .06);
    P[k * 3] = x + o; P[k * 3 + 1] = y; P[k * 3 + 2] = z + q;
    D[k * 4] = 255 * clamp(1 - (f1[k] - y) * .15 - (f2[k] - y) * .030, .14, 1); D[k * 4 + 1] = 255 * lisse(.2, -2.6, d); D[k * 4 + 2] = 0; D[k * 4 + 3] = 255 * lisse(46, 24, Math.abs(x - faille(z)));
  }
  for (let j = 0; j < nz; j++) for (let i = 0; i < nx; i++) { const k = j * nx + i, a = (j * nx + Math.max(0, i - 1)) * 3, b = (j * nx + Math.min(nx - 1, i + 1)) * 3, c = (Math.max(0, j - 1) * nx + i) * 3, d = (Math.min(nz - 1, j + 1) * nx + i) * 3; const ux = P[b] - P[a], uy = P[b + 1] - P[a + 1], uz = P[b + 2] - P[a + 2], vx = P[d] - P[c], vy = P[d + 1] - P[c + 1], vz = P[d + 2] - P[c + 2]; let x = vy * uz - vz * uy, y = vz * ux - vx * uz, z = vx * uy - vy * ux; if (y < .02) y = .02; const l = Math.hypot(x, y, z) || 1; N[k * 3] = x / l; N[k * 3 + 1] = y / l; N[k * 3 + 2] = z / l; }
  const aP = new THREE.BufferAttribute(P, 3), aN = new THREE.BufferAttribute(N, 3), aD = new THREE.BufferAttribute(D, 4, true), M = matiere(VS_SOL, FS_ROCHE, { ...texRoche(), uLoin: { value: 0 } }), CX = 9, CZ = 5, G = new THREE.Group();
  for (let c = 0; c < CX; c++) for (let l = 0; l < CZ; l++) { // morceaux : seuls ceux que l'on voit sont dessinés
    const i0 = Math.floor(c * (nx - 1) / CX), i1 = Math.floor((c + 1) * (nx - 1) / CX), j0 = Math.floor(l * (nz - 1) / CZ), j1 = Math.floor((l + 1) * (nz - 1) / CZ), I = []; let mi = 1e9, ma = -1e9;
    for (let j = j0; j < j1; j++) for (let i = i0; i < i1; i++) { const a = j * nx + i, b = a + 1, d = a + nx, e = d + 1; mi = Math.min(mi, h[a]); ma = Math.max(ma, h[a]); if (Math.abs(h[a] - h[e]) < Math.abs(h[b] - h[d])) I.push(a, d, e, a, e, b); else I.push(a, d, b, b, d, e); }
    const g = new THREE.BufferGeometry(); g.setAttribute('position', aP); g.setAttribute('normal', aN); g.setAttribute('aD', aD); g.setIndex(I);
    const w = (i1 - i0) * p, z = (j1 - j0) * p; g.boundingSphere = new THREE.Sphere(new THREE.Vector3(MONDE.x0 + i0 * p + w / 2, (mi + ma) / 2, MONDE.z0 + j0 * p + z / 2), Math.hypot(w / 2, (ma - mi) / 2, z / 2) + 2); G.add(new THREE.Mesh(g, M));
  }
  scene.add(G); return G;
}
// La voûte est une coque : dessous taillé, dessus de montagne, tranche épaisse aux bouches de la grotte.
export function creerVoute(scene) {
  const p = TACTILE ? 2 : 1.4, V = VOUTE, nx = Math.round((V.x1 - V.x0) / p) + 1, nz = Math.round((V.z1 - V.z0) / p) + 1, P = [], D = [], I = [], bas = [], haut = [];
  const pt = (x, y, z, ao) => { P.push(x, y, z); D.push(ao, 0, 0, 0); return P.length / 3 - 1; };
  const bord = (x, z) => [x + fbm(z * .07 + 3, x * .01, 3) * 9 * lisse(V.x1 - 26, V.x1, x), z + fbm(x * .07, 5, 3) * 8 * lisse(V.z0 + 24, V.z0, z)];
  const dessous = (x, z) => { let y = plafond(x, z); if (y > 900) { const n = fbm(x * .022, z * .022, 4) * .1; y = 6 + 47 * Math.sqrt(Math.max(0, 1 - clamp(Math.hypot((x + 130) / 112, (z + 8) / 82) + n) ** 2.4)); } return Math.max(y, -20); };
  for (let j = 0; j < nz; j++) for (let i = 0; i < nx; i++) { const x = V.x0 + i * p, z = V.z0 + j * p, [a, b] = bord(x, z), y = dessous(x, z), r = crete(x * .02 + 9, z * .02, 5), t = Math.max(y + 7, 40) + r * 34 + fbm(x * .05, z * .05, 3) * 6 - 6; const o = y > 0 ? 1.3 : 0; bas.push(pt(a + o * bruit(y * .3, z * .2) * 1.2, y, b + o * bruit(y * .3 + 7, x * .2) * 1.2, .75)); haut.push(pt(a, t, b, 1)); }
  const nB = P.length / 3; for (let j = 0; j < nz - 1; j++) for (let i = 0; i < nx - 1; i++) { const x = V.x0 + (i + .5) * p, z = V.z0 + (j + .5) * p, a = j * nx + i, t = trou(x, z) < 1; if (t) continue; const q = [a, a + 1, a + nx, a + nx + 1]; I.push(bas[q[0]], bas[q[1]], bas[q[2]], bas[q[1]], bas[q[3]], bas[q[2]], haut[q[0]], haut[q[2]], haut[q[1]], haut[q[1]], haut[q[2]], haut[q[3]]);
    for (const [di, dj, m, n] of [[1, 0, 1, 3], [-1, 0, 2, 0], [0, 1, 3, 2], [0, -1, 0, 1]]) if (trou(x + di * p, z + dj * p) < 1 || i + di < 0 && 0 || i + di >= nx - 1 || j + dj < 0) { // tranche
      const L = 9, A = bas[q[m]], B = bas[q[n]], C = haut[q[m]], E = haut[q[n]]; let pr = [A, B]; for (let l = 1; l <= L; l++) { const f = l / L, mk = (u, v) => { if (l === L) return v; const x0 = lerp(P[u * 3], P[v * 3], f), y0 = lerp(P[u * 3 + 1], P[v * 3 + 1], f), z0 = lerp(P[u * 3 + 2], P[v * 3 + 2], f), e = 2.6 * Math.sin(f * Math.PI) + 2.2 * bruit(y0 * .22, (x0 + z0) * .12); return pt(x0 + di * e, y0, z0 + dj * e, .9); }; const su = [mk(A, C), mk(B, E)]; I.push(pr[0], su[0], pr[1], pr[1], su[0], su[1]); pr = su; } } }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); g.setAttribute('aD', new THREE.Float32BufferAttribute(D, 4)); g.setIndex(I); g.computeVertexNormals(); const m = new THREE.Mesh(g, matiere(VS_SOL, FS_ROCHE, { ...texRoche(), uLoin: { value: 2 } }, { side: THREE.DoubleSide })); m.frustumCulled = false; scene.add(m);
}

// ---- lueurs : deux petites images qui disent, à chaque endroit, d'où vient la lumière. [x, y, z, force]
export const FEUX = [], CYANS = [], VIOLETS = [], ROUGES = [];
export function creerLueurs() {
  const nx = MONDE.L, nz = MONDE.H, N = nx * nz, F = () => new Float32Array(N), la = F(), ci = F(), cy = F(), vi = F(), fe = F(), ro = F(), hy = F(), po = F();
  for (let j = 0; j < nz; j++) for (let i = 0; i < nx; i++) { const x = MONDE.x0 + i + .5, z = MONDE.z0 + j + .5, k = j * nx + i; if (solTerrain(x, z) < MONDE.LAVE && x < 180) la[k] = 1; const p = plafond(x, z); ci[k] = p > 900 || p < solTerrain(x, z) + 1 && z < -70 ? 1 : p > 900 ? 1 : 0; }
  const mettre = (L, A, ray) => { for (const [x, y, z, f = 1] of L) for (let j = -ray; j <= ray; j++) for (let i = -ray; i <= ray; i++) { const u = Math.round(x - MONDE.x0) + i, v = Math.round(z - MONDE.z0) + j; if (u < 0 || v < 0 || u >= nx || v >= nz) continue; const d2 = i * i + j * j, q = f * Math.max(0, 1 - d2 / (ray * ray)) ** 2 / (1 + d2 * .07), k = v * nx + u; A[k] += q; hy[k] += y * q; po[k] += q; } };
  mettre(FEUX, fe, 14); mettre(CYANS, cy, 13); mettre(VIOLETS, vi, 13); mettre(ROUGES, ro, 13);
  const l1 = flou(la, nx, nz, 3), l2 = flou(la, nx, nz, 9), c1 = flou(ci, nx, nz, 5), c2 = flou(ci, nx, nz, 15), H = THREE.DataUtils.toHalfFloat, A = new Uint16Array(N * 4), B = A.slice(), m = v => H(Math.min(v, 2.2));
  for (let k = 0; k < N; k++) { A[k * 4] = H(l1[k] * .6 + l2[k] * .8); A[k * 4 + 1] = m(cy[k]); A[k * 4 + 2] = m(vi[k]); A[k * 4 + 3] = H(clamp(c1[k] * .5 + c2[k] * .75)); B[k * 4] = m(fe[k]); B[k * 4 + 1] = m(ro[k]); B[k * 4 + 2] = H(po[k] > 0 ? hy[k] / po[k] / 64 : 0); B[k * 4 + 3] = H(1); }
  for (const [n, D] of [['tG1', A], ['tG2', B]]) { const t = new THREE.DataTexture(D, nx, nz, THREE.RGBAFormat, THREE.HalfFloatType); t.minFilter = t.magFilter = THREE.LinearFilter; t.needsUpdate = true; U[n].value = t; }
}

// ---- horizon : mesas rouges à l'est et au sud, pleine mer au nord-ouest
export function creerHorizon(scene) {
  const na = TACTILE ? 220 : 360, nr = TACTILE ? 44 : 66, P = [], D = [], I = [];
  for (let j = 0; j <= nr; j++) for (let i = 0; i <= na; i++) {
    const a = i / na * Math.PI * 2, t = j / nr, r = 1 + t * t * 4.6, x = 10 + Math.cos(a) * 258 * r, z = -15 + Math.sin(a) * 143 * r, c = crete(x * .0065 + 2, z * .0065, 5), n = fbm(x * .012, z * .012, 4);
    let h = 24 + n * 26 + lisse(1.0, 2.2, r) * (c * 150 - 34) * lisse(5.4, 3.4, r); h = strates(Math.min(h, 60 + c * 62), 17, .85) + n * 6; const mer = lisse(-10, -70, x) * lisse(120, 20, z); h = lerp(h, -40, Math.max(mer, lisse(30, -10, x) * lisse(-150, -190, z)));
    P.push(x, j === 0 ? Math.min(h, -16) : h, z); D.push(1, 0, 0, 0);
  }
  for (let j = 0; j < nr; j++) for (let i = 0; i < na; i++) { const a = j * (na + 1) + i, d = a + na + 1; I.push(a, a + 1, d, a + 1, d + 1, d); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); g.setAttribute('aD', new THREE.Float32BufferAttribute(D, 4)); g.setIndex(I); g.computeVertexNormals();
  const m = new THREE.Mesh(g, matiere(VS_SOL, FS_ROCHE, { ...texRoche(), uLoin: { value: 1 } }, { side: THREE.DoubleSide })); m.frustumCulled = false; m.userData.sansOmbre = 1; scene.add(m);
}

// ---- l'eau : noire, profonde, avec le vrai reflet du décor ; au large, la houle
export const uEau = { tRe: { value: null }, uRe: { value: 0 }, uTaille: { value: new THREE.Vector2(1, 1) } };
export function creerEau(scene) {
  const X = [], Z = [], P = [], D = [], I = []; for (let x = -900; x < -250; x += 50) X.push(x); for (let x = -250; x <= -6; x += 2) X.push(x); for (let z = -900; z < -160; z += 37) Z.push(z); for (let z = -160; z <= 60; z += 2) Z.push(z); const nx = X.length;
  for (const z of Z) for (const x of X) { P.push(x, 0, z); const s = x >= -250 && z >= -160 ? solTerrain(x, z) : -30; let mi = s; if (x >= -250 && z >= -160) for (const [a, b] of [[4, 0], [-4, 0], [0, 4], [0, -4]]) mi = Math.max(mi, solTerrain(x + a, z + b)); D.push(-s, lisse(-52, -100, z), lisse(-1.5, 1, mi), lisse(-84, -40, x) * lisse(-12, -24, z) * lisse(-60, -45, z)); }
  for (let j = 0; j < Z.length - 1; j++) for (let i = 0; i < nx - 1; i++) { const a = j * nx + i, d = a + nx; if (X[i] > -17.5 && Z[j] > -92 || Math.max(D[a * 4], D[(a + 1) * 4], D[d * 4], D[(d + 1) * 4]) < -.4) continue; I.push(a, d, a + 1, a + 1, d, d + 1); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(P.map((_, i) => i % 3 === 1 ? 1 : 0), 3)); g.setAttribute('aD', new THREE.Float32BufferAttribute(D, 4)); g.setIndex(I);
  const m = new THREE.Mesh(g, matiere(`attribute vec4 aD;varying vec3 vP;varying vec4 vD;varying float vH;uniform float uT;void main(){vec3 p=position;float a=aD.y,t=uT;float h=sin(p.x*.055+p.z*.10+t*.9)*.9+sin(p.x*-.09+p.z*.16+t*1.25)*.55+sin(p.x*.21+p.z*.13+t*1.8)*.22;h=h*a*1.35;p.y+=h+sin(p.x*.5+t)*.02;vH=h;vP=p;vD=aD;gl_Position=projectionMatrix*viewMatrix*vec4(p,1.);}`, `
varying vec3 vP;varying vec4 vD;varying float vH;uniform sampler2D tE,tRe;uniform float uRe;uniform vec2 uTaille;
void main(){vec3 V=uCam-vP;float di=length(V);V/=di;float co=vD.w;vec2 cr=vec2(uT*.55*co,0.);vec2 a=texture2D(tE,vP.xz*.055+vec2(uT*.011,uT*.007)-cr*.055).xy-.5,b=texture2D(tE,vP.xz*.021-vec2(uT*.005,-uT*.006)-cr*.021).xy-.5,e=texture2D(tE,vP.xz*.19+vec2(-uT*.02,uT*.017)-cr*.19).xy-.5;
vec2 q=(a*.7+b*.9+e*.45)*mix(.55,1.6,max(vD.y,co));vec3 n=normalize(vec3(q.x*.42,1.,-q.y*.42));float nv=max(.02,dot(n,V)),fr=.03+.97*pow(1.-nv,5.);float jo=jour(vP);
vec3 R=reflect(-V,n);R.y=abs(R.y)+.02;vec3 re=cielBas(normalize(R),cote(R))*mix(.18,1.,max(jo,smoothstep(150.,300.,di)));
if(uRe>.5){vec2 s=gl_FragCoord.xy/uTaille;s.x+=0.;vec4 k=texture2D(tRe,vec2(s.x,1.-s.y)*vec2(1.,-1.)+vec2(0.,1.)+q*vec2(.055,.075)*smoothstep(0.,14.,di));re=mix(re,k.rgb,smoothstep(1.4,.3,abs(vH)));}
float pr=max(0.,vD.x);vec3 fond=mix(vec3(.030,.085,.085),vec3(.0045,.017,.022),1.-exp(-pr*.42));vec3 li=lueurs(vec3(vP.x,.6,vP.z),vec3(0.,1.,0.));vec3 c=fond*(.35+jo*1.6)+li*vec3(.045,.085,.085)*1.3;c=mix(c,re,fr*.96+.03);
// éclats de l'orage et des lumières
vec3 H=normalize(uSA+V);c+=vec3(1.1,1.6,1.9)*pow(max(0.,dot(n,H)),260.)*2.2*jo;
// écume : sur les rochers, sur les crêtes, dans le canal
float m1=texture2D(tF,vP.xz*.11+q*.5-cr*.11).b,m2=texture2D(tF,vP.xz*.31-q*.6-cr*.3).b;float ec=vD.z*smoothstep(.34,.62,m1*.6+m2*.4+.12*sin(uT*1.1+vP.x*.2+vP.z*.27))*(.35+.9*vD.y+co)+smoothstep(.9,2.3,vH)*smoothstep(.38,.6,m1)*.9+co*smoothstep(.5,.68,m2)*.7+vD.y*smoothstep(.60,.74,m1)*.35;
c=mix(c,vec3(.52,.68,.74)*(.25+jo*.95)+li*.2,clamp(ec,0.,.92));gl_FragColor=vec4(brume(c,vP,.8),1.);}`, { tE: { value: image('eau_n') }, ...uEau })); m.frustumCulled = false; m.userData.sansOmbre = 1; m.userData.eau = 1; scene.add(m); return m;
}
// ---- la lave
export function creerLave(scene) {
  const p = 2, P = [], D = [], I = [], x0 = -34, x1 = 184, z0 = -100, z1 = 130, nx = (x1 - x0) / p + 1 | 0, nz = (z1 - z0) / p + 1 | 0; for (let j = 0; j < nz; j++) for (let i = 0; i < nx; i++) { const x = x0 + i * p, z = z0 + j * p; P.push(x, MONDE.LAVE, z); D.push(clamp((MONDE.LAVE - solTerrain(x, z)) / 7, -1, 1), Math.hypot(x - PUITS.x, z - PUITS.z) < 26 ? 1 : 0, 0, 0); }
  for (let j = 0; j < nz - 1; j++) for (let i = 0; i < nx - 1; i++) { const a = j * nx + i, d = a + nx; if (Math.max(D[a * 4], D[(a + 1) * 4], D[d * 4], D[(d + 1) * 4]) < 0) continue; I.push(a, d, a + 1, a + 1, d, d + 1); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(P.map((_, i) => i % 3 === 1 ? 1 : 0), 3)); g.setAttribute('aD', new THREE.Float32BufferAttribute(D, 4)); g.setIndex(I);
  const m = new THREE.Mesh(g, matiere(VS_SOL, `varying vec3 vP,vN;varying vec4 vD;uniform sampler2D tR;
vec3 couche(vec2 u,float t){vec2 v=vec2(-.030,.010);float a=fract(t*.045),c=fract(t*.045+.5);vec2 w=(texture2D(tF,u*.35).bb-.5)*vec2(.10,.13);vec3 A=texture2D(tF,u+w-v*a*7.7).rgb,B=texture2D(tF,u+w+.37-v*c*7.7).rgb;return mix(A,B,abs(a*2.-1.));}
void main(){vec3 V=normalize(uCam-vP);float di=length(uCam-vP);vec3 f=couche(vP.xz*.032,uT),h=couche(vP.xz*.105+.2,uT*1.3);float g=texture2D(tF,vP.xz*.0055+uT*.0006).b;
float bord=smoothstep(.55,.02,vD.x),ch=smoothstep(.20,.70,f.g)*.85+smoothstep(.28,.9,h.g)*.42*smoothstep(400.,40.,di)+smoothstep(.46,.70,g)*.60+bord*.45+vD.y*.30*smoothstep(.3,.7,f.b);
// au pied de la cascade du canal, l'eau fige la lave
float fr=smoothstep(17.,5.,length(vP.xz-vec2(-13.,-31.)));ch*=1.-fr*.9;vec3 r=texture2D(tR,vP.xz*.09).rgb;vec3 n=normalize(vec3(h.b-.5,3.,h.r-.3));
vec3 cr=eclairer(vP,n,V,r*r*vec3(.50,.42,.40),.55,0.,1.,1.,0.);vec3 la=mix(cr,vec3(0.),smoothstep(.1,.5,ch)*.8)+chaud(clamp(ch,0.,1.25))*(.92+.08*sin(uT*.8+g*20.));gl_FragColor=vec4(brume(la,vP,.5),1.);}`, { tR: { value: image('roche') } })); m.frustumCulled = false; m.userData.sansOmbre = 1; scene.add(m);
}
// ---- chutes : métal en fusion et eau. o : direction, largeur, hauteurs, portée
export function creerChutes(scene, L) {
  const ruban = (cx, cz, dx, dz, larg, y0, y1, portee, bec = 5) => { const n = 26, m = 8, P = [], D = [], I = [], H = y0 - y1; for (let j = 0; j <= n; j++) for (let i = 0; i <= m; i++) { const t = j / n, u = i / m - .5, s = t < .18 ? (t / .18 - 1) * bec : portee * Math.sqrt((t - .18) / .82), y = t < .18 ? .35 * (1 - t / .18) : -H * ((t - .18) / .82), l = larg * (1 + .22 * t) * u, cr = (1 - 4 * u * u) * larg * .10; P.push(cx + dx * (s + cr) - dz * l, y0 + y, cz + dz * (s + cr) + dx * l); D.push(i / m, t * (H + bec) / larg, t, 1 - Math.abs(u) * 2); }
    for (let j = 0; j < n; j++) for (let i = 0; i < m; i++) { const a = j * (m + 1) + i, d = a + m + 1; I.push(a, d, a + 1, a + 1, d, d + 1); } const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); g.setAttribute('aD', new THREE.Float32BufferAttribute(D, 4)); g.setIndex(I); g.computeVertexNormals(); return g; };
  const F0 = `varying vec3 vP,vN;varying vec4 vD;void main(){coupe(vP);vec2 u=vec2(vD.x*.55,vD.y*.16);`, ML = matiere(VS_SOL, F0 + `float v=uT*.16;float a=texture2D(tF,u*vec2(1.,.6)-vec2(0.,v)).b,b=texture2D(tF,u*vec2(2.3,.8)-vec2(.3,v*1.6)).b,f=texture2D(tF,u*vec2(.8,.35)-vec2(.1,v*.7)).g;
float bo=smoothstep(0.,.35,vD.w+(a-.5)*.6);if(bo<.12)discard;float h=a*.55+b*.55+f*.35;h=mix(.35,h*1.05,bo);vec3 c=chaud(clamp(h+.16,0.,1.3))+vec3(.5,.06,.0);c*=mix(1.,.6,smoothstep(.62,.40,h));gl_FragColor=vec4(brume(c,vP,.6),1.);}`, {}, { side: THREE.DoubleSide });
  const ME = matiere(VS_SOL, F0 + `float v=uT*.42;float a=texture2D(tF,u*vec2(2.2,.30)-vec2(0.,v*.30)).b,b=texture2D(tF,u*vec2(5.,.55)-vec2(.3,v*.52)).b;float bo=smoothstep(0.,.5,vD.w+(a-.5)*.7);float h=a*.55+b*.55;float al=bo*smoothstep(.30,.62,h+.12)*smoothstep(0.,.06,vD.z+.02);if(al<.01)discard;
float jo=jour(vP);vec3 c=mix(vec3(.10,.20,.23),vec3(.62,.80,.86),smoothstep(.42,.72,h))*(.22+jo*.95)+lueurs(vP,vec3(0.,1.,0.))*.35;gl_FragColor=vec4(brume(c,vP,.8),al*.88);}`, {}, { side: THREE.DoubleSide, transparent: true, depthWrite: false });
  for (const [t, ...a] of L) { const m = new THREE.Mesh(ruban(...a), t ? ME : ML); m.frustumCulled = false; m.userData.sansOmbre = 1; if (t) m.renderOrder = 8; scene.add(m); }
}
