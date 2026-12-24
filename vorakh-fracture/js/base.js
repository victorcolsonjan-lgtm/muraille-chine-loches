// Outils communs, images, et toute la lumière partagée par les matières.
import * as THREE from '../lib/three.module.min.js';
export { THREE };
export const V3 = THREE.Vector3, Q4 = THREE.Quaternion;
export const $ = i => document.getElementById(i);
export const clamp = (x, a = 0, b = 1) => x < a ? a : x > b ? b : x;
export const lerp = (a, b, t) => a + (b - a) * t;
export const lisse = (a, b, x) => { x = clamp((x - a) / (b - a)); return x * x * (3 - 2 * x); };
export const amorti = (a, b, k, dt) => b + (a - b) * Math.exp(-k * dt);
export const ecart = (a, b) => { let d = (b - a) % (2 * Math.PI); if (d > Math.PI) d -= 2 * Math.PI; if (d < -Math.PI) d += 2 * Math.PI; return d; };
export const tourner = (a, b, max) => a + clamp(ecart(a, b), -max, max);

// Hasard reproductible : le monde est le même à chaque visite.
let graine = 7;
export const semer = n => { graine = n; };
export const alea = (a = 0, b = 1) => { graine = (graine + 0x6D2B79F5) | 0; let t = Math.imul(graine ^ graine >>> 15, 1 | graine); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return a + ((t ^ t >>> 14) >>> 0) / 4294967296 * (b - a); };

// Bruit de gradient en 2D, entre -1 et 1 environ.
const PERM = new Uint8Array(512), GX = new Float32Array(256), GY = new Float32Array(256);
{ const p = [...Array(256).keys()]; semer(41); for (let i = 255; i > 0; i--) { const j = alea(0, i + 1) | 0; [p[i], p[j]] = [p[j], p[i]]; } for (let i = 0; i < 512; i++) PERM[i] = p[i & 255]; for (let i = 0; i < 256; i++) { const a = i / 256 * Math.PI * 2; GX[i] = Math.cos(a); GY[i] = Math.sin(a); } }
export function bruit(x, y) {
  const xi = Math.floor(x), yi = Math.floor(y), u = x - xi, v = y - yi, X = xi & 255, Y = yi & 255;
  const f = u * u * u * (u * (u * 6 - 15) + 10), g = v * v * v * (v * (v * 6 - 15) + 10);
  const a = PERM[X + PERM[Y]], b = PERM[X + 1 + PERM[Y]], c = PERM[X + PERM[Y + 1]], d = PERM[X + 1 + PERM[Y + 1]];
  return 1.5 * lerp(lerp(GX[a] * u + GY[a] * v, GX[b] * (u - 1) + GY[b] * v, f), lerp(GX[c] * u + GY[c] * (v - 1), GX[d] * (u - 1) + GY[d] * (v - 1), f), g);
}
export function fbm(x, y, o) { let s = 0, a = .5; for (let i = 0; i < o; i++) { s += a * bruit(x, y); const t = x * 1.6 + y * 1.2; y = y * 1.6 - x * 1.2; x = t; a *= .5; } return s; }
export function crete(x, y, o) { let s = 0, a = .5; for (let i = 0; i < o; i++) { const n = 1 - Math.abs(bruit(x, y)); s += a * n * n; const t = x * 1.6 + y * 1.2; y = y * 1.6 - x * 1.2; x = t; a *= .5; } return s; }

export const TACTILE = matchMedia('(pointer:coarse)').matches;

// ---- chargement
export const avance = { lus: 0, suivi: null };
export async function lire(n) {
  const r = await fetch(n); if (!r.ok) throw new Error(n + ' : ' + r.status);
  let b = await r.arrayBuffer(); avance.lus += b.byteLength; avance.suivi?.();
  const u = new Uint8Array(b);
  if (u[0] === 0x1f && u[1] === 0x8b) b = await new Response(new Blob([b]).stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer();
  return b;
}
const IMG = {}; export const attentes = [];
export function image(n, bord) {
  if (IMG[n]) return IMG[n];
  const t = IMG[n] = new THREE.Texture(); t.wrapS = t.wrapT = bord ? THREE.ClampToEdgeWrapping : THREE.RepeatWrapping; t.anisotropy = TACTILE ? 4 : 8;
  attentes.push(new Promise((ok, non) => { const i = new Image(); i.onload = () => { t.image = i; t.needsUpdate = true; avance.lus += 150000; avance.suivi?.(); ok(); }; i.onerror = () => non(new Error('image ' + n)); i.src = 'img/' + n + '.webp'; }));
  return t;
}

// ---- valeurs partagées par toutes les matières
export const MONDE = { x0: -210, x1: 210, z0: -140, z1: 140, LAVE: -12 };
export const SOLEIL = new V3(-.42, .60, -.62).normalize();
export const U = {
  uT: { value: 0 }, uCam: { value: new V3() }, uSun: { value: SOLEIL },
  tF: { value: image('fissures') }, tG1: { value: null }, tG2: { value: null },
  tSh: { value: null }, uSM: { value: new THREE.Matrix4() }, uSP: { value: 1 / 2048 },
  tSH: { value: null }, uSH: { value: new THREE.Matrix4() },
};

export const COMMUN = `
uniform float uT,uSP;uniform vec3 uCam,uSun;uniform sampler2D tF,tG1,tG2;uniform highp sampler2D tSh,tSH;uniform mat4 uSM,uSH;
float cou(float z){return 6.*sin(z*.03)+3.*sin(z*.071+1.);}
// 0 : la Caldeira, 1 : l'Abîme. La frontière suit la faille et s'effiloche.
float monde(vec3 p){float n=texture2D(tF,p.xz*.013).b*.65+texture2D(tF,p.xz*.05+p.y*.02).b*.35;return smoothstep(-9.,9.,p.x-cou(p.z)+(n-.5)*26.);}
vec3 cielBas(vec3 d,float b){float y=max(d.y,0.);
vec3 c=mix(vec3(.42,.135,.052),vec3(.095,.046,.040),smoothstep(0.,.26,y));c=mix(c,vec3(.040,.027,.028),smoothstep(.2,.85,y));
vec3 f=mix(vec3(.50,.61,.73),vec3(.23,.35,.52),smoothstep(0.,.35,y));f=mix(f,vec3(.10,.18,.32),smoothstep(.3,1.,y));
float s=max(0.,dot(d,uSun));c+=vec3(.55,.20,.06)*pow(s,7.)*.5;f+=vec3(.75,.80,.80)*(pow(s,6.)*.30+pow(s,60.)*.35);
return mix(c,f,b);}
float cote(vec3 d){return smoothstep(-75.,75.,uCam.x+d.x*120.);}
vec3 brume(vec3 c,vec3 p,float k){vec3 v=p-uCam;float d=length(v);vec3 r=v/d;vec3 m=uCam+v*.6;float b=smoothstep(-60.,60.,m.x);b=mix(b,cote(r),smoothstep(60.,260.,d));
float de=mix(.0024,.0050,b)*k,lo=exp(-max(0.,min(p.y,60.)+14.)*.075);
float f=1.-exp(-d*de*(1.+lo*mix(.5,2.6,b))-max(0.,-p.y-16.)*.034*step(20.,p.x));
vec3 q=cielBas(normalize(vec3(r.x,abs(r.y)*.4+.03,r.z)),b)*mix(.80,.92,b);q+=mix(vec3(.55,.13,.025)*lo*.42,vec3(-.10,-.05,.0)*lo,b);
return mix(c,max(q,vec3(0.)),f);}
float lireO(sampler2D t,vec2 u,float z){return step(z,texture2D(t,u).r);}
float ombre(vec3 p,vec3 n){float r=1.;p+=n*.12;
float a=fract(52.9829189*fract(dot(gl_FragCoord.xy,vec2(.06711056,.00583715))))*6.2831;mat2 M=mat2(cos(a),sin(a),-sin(a),cos(a));
vec3 s=(uSM*vec4(p,1.)).xyz*.5+.5;if(all(greaterThan(s.xy,vec2(.002)))&&all(lessThan(s.xy,vec2(.998)))&&s.z<1.){float z=s.z-.0009,t=uSP*1.7;r=(lireO(tSh,s.xy+M*vec2(.35,.1)*t,z)+lireO(tSh,s.xy+M*vec2(-.42,.5)*t,z)+lireO(tSh,s.xy+M*vec2(.1,-.8)*t,z)+lireO(tSh,s.xy+M*vec2(.75,.7)*t,z)+lireO(tSh,s.xy+M*vec2(-.95,-.3)*t,z)+lireO(tSh,s.xy+M*vec2(.8,-.7)*t,z))/6.;}
s=(uSH*vec4(p,1.)).xyz*.5+.5;if(all(greaterThan(s,vec3(.01)))&&all(lessThan(s,vec3(.99)))){float z=s.z-.0025,t=1./1024.*1.8;r=min(r,(lireO(tSH,s.xy+M*vec2(.4,.2)*t,z)+lireO(tSH,s.xy+M*vec2(-.6,.5)*t,z)+lireO(tSH,s.xy+M*vec2(.2,-.9)*t,z)+lireO(tSH,s.xy+M*vec2(-.8,-.6)*t,z))*.25);}
return r;}
vec2 uvG(vec2 p){return (p-vec2(-210.,-140.))/vec2(420.,280.);}
// Lueurs du sol : lave, abîme, feux, cristaux. Calculées au chargement, orientées par leur pente.
vec3 lueurs(vec3 P,vec3 N){vec2 u=uvG(P.xz);if(any(lessThan(u,vec2(0.)))||any(greaterThan(u,vec2(1.))))return vec3(0.);
vec2 e=vec2(3./420.,3./280.);vec4 a=texture2D(tG1,u),b=texture2D(tG2,u);vec4 ax=texture2D(tG1,u+vec2(e.x,0.))-texture2D(tG1,u-vec2(e.x,0.)),az=texture2D(tG1,u+vec2(0.,e.y))-texture2D(tG1,u-vec2(0.,e.y));
vec4 bx=texture2D(tG2,u+vec2(e.x,0.))-texture2D(tG2,u-vec2(e.x,0.)),bz=texture2D(tG2,u+vec2(0.,e.y))-texture2D(tG2,u-vec2(0.,e.y));
float hl=max(0.,P.y+12.),pu=.9+.1*sin(uT*1.1+P.x*.07+P.z*.05);
vec3 L=normalize(vec3(ax.x,-.10-.02*hl*a.x,az.x)+1e-4);float k=a.x*exp(-hl*.085)*(.18+.82*max(0.,dot(N,L)*.65+.35));
vec3 c=vec3(3.4,.80,.13)*k*pu;
L=normalize(vec3(ax.y,-.14,az.y)+1e-4);c+=vec3(.05,.62,.85)*a.y*exp(-max(0.,P.y+16.)*.055)*(.25+.75*max(0.,dot(N,L)*.6+.4));
float dy=P.y-b.z*64.,h=exp(-dy*dy*.045),fl=.86+.14*sin(uT*9.+P.x*.3)*sin(uT*5.3+P.z*.2);
L=normalize(vec3(bx.x,-dy*.10*b.x,bz.x)+1e-4);c+=vec3(2.3,.80,.20)*b.x*h*fl*(.15+.85*max(0.,dot(N,L)*.7+.3));
L=normalize(vec3(bx.y,-dy*.10*b.y,bz.y)+1e-4);c+=vec3(.12,1.1,1.45)*b.y*h*(.25+.75*max(0.,dot(N,L)*.7+.3));return c;}
vec3 eclairer(vec3 P,vec3 N,vec3 V,vec3 al,float ro,float me,float ao,float b,float so){
vec3 sc=mix(vec3(1.55,.84,.54),vec3(2.15,2.45,2.85),b);float nl=dot(N,uSun),nd=max(nl,0.),om=nl>-.3?ombre(P,N):0.,nv=max(.03,dot(N,V));
vec3 hi=mix(vec3(.128,.100,.112),vec3(.36,.52,.78),b),lo=mix(vec3(.12,.045,.026),vec3(.15,.24,.36),b);
vec3 amb=mix(lo,hi,N.y*.5+.5)*ao,lu=lueurs(P,N)*mix(.55,1.,ao);
vec3 F0=mix(vec3(.04),al,me),df=al*(1.-me);vec3 H=normalize(uSun+V);float a2=ro*ro;a2=max(a2*a2,.0008);float nh=max(0.,dot(N,H)),q=nh*nh*(a2-1.)+1.,D=a2/(3.1416*q*q),k=(ro+1.)*(ro+1.)*.125,G=1./((nd*(1.-k)+k)*(nv*(1.-k)+k)*4.);
vec3 F=F0+(1.-F0)*pow(1.-max(0.,dot(V,H)),5.);
float we=mix(nd,max(0.,(nl+so)/(1.+so)),step(.001,so));
vec3 c=df*(amb+lu+sc*om*we)+sc*om*nd*min(D*G,24.)*F;
vec3 R=reflect(-V,N),Fe=F0+(max(vec3(1.-ro),F0)-F0)*pow(1.-nv,5.);vec3 en=cielBas(normalize(vec3(R.x,max(R.y,.02),R.z)),mix(b,cote(R),.5));en=mix(en,mix(lo,hi,.5)*.7+lu*.5,max(smoothstep(.25,-.25,R.y),ro*.45));
return (c+en*Fe*ao+lu*F0*(1.-ro)*1.2)*mix(1.,mix(.40,1.,smoothstep(-95.,5.,uCam.x)),b);}
vec3 chaud(float t){return vec3(4.2,.95,.10)*smoothstep(.0,.55,t)*t+vec3(2.4,1.9,.55)*pow(max(0.,t),4.);}
vec3 nrm(vec4 t,vec2 m){return vec3((t.xy-m)*2.,1.);}
`;
export const matiere = (vs, fs, u = {}, o = {}) => new THREE.ShaderMaterial({ uniforms: { ...U, ...u }, vertexShader: vs, fragmentShader: COMMUN + fs, ...o });
// Sommet d'un décor, en instances ou non.
export const VS_DECOR = `
attribute vec4 aD;varying vec3 vP,vN,vL;varying vec4 vD;
void main(){vec4 p=vec4(position,1.);vec3 n=normal;vL=position;
#ifdef USE_INSTANCING
p=instanceMatrix*p;mat3 m=mat3(instanceMatrix);n=m*(n/vec3(dot(m[0],m[0]),dot(m[1],m[1]),dot(m[2],m[2])));
#endif
vP=p.xyz;vN=n;vD=aD;gl_Position=projectionMatrix*viewMatrix*p;}`;
