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
  if (n.endsWith('.js')) { const t = (await import('../' + n)).default, s = atob(t), u = new Uint8Array(s.length); for (let i = 0; i < u.length; i++) u[i] = s.charCodeAt(i); avance.lus += u.length; avance.suivi?.(); return new Response(new Blob([u]).stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer(); }
  const r = await fetch(n); if (!r.ok) throw new Error(n + ' : ' + r.status);
  let b = await r.arrayBuffer(); avance.lus += b.byteLength; avance.suivi?.();
  const u = new Uint8Array(b);
  if (u[0] === 0x1f && u[1] === 0x8b) b = await new Response(new Blob([b]).stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer();
  return b;
}
import { texture, attentes, quandLu, uMat, suivre } from './materiaux.js';
export { attentes }; export const image = texture; quandLu(() => { avance.lus += 150000; avance.suivi?.(); });

// ---- valeurs partagées par toutes les matières
// Un pixel de la carte peinte (1344 x 756) vaut 0,744 m.
export const MONDE = { x0: -800, x1: 800, z0: -460, z1: 460, EAU: 0, LAVE: -34, L: 1600, H: 920 }, ECH = .744;
export const X_ = px => (px - 672) * ECH, Z_ = py => (py - 378) * ECH;
// La grande caverne des mines : centre, demi-axes, voûte percée d'un puits de jour
export const VOUTE = { x: -83.3, z: 364.6, a: 88, b: 52, y0: 31, dy: 17, tx: -96, tz: 352, tr: 11 }, voute = (x, z) => { const u = (x - VOUTE.x) / VOUTE.a, v = (z - VOUTE.z) / VOUTE.b; return VOUTE.y0 + VOUTE.dy * Math.sqrt(Math.max(0, 1 - (u * u + v * v) / 1.75)); };
// Deux lumières du ciel : l'orage qui entre par la mer, et le couchant poussiéreux de la carrière.
export const SOLEIL = new V3(-.62, .56, .55).normalize();
export const U = {
  ...uMat,
  uT: { value: 0 }, uCam: { value: new V3() }, uSA: { value: SOLEIL }, uSB: { value: SOLEIL }, uBi: { value: new V3(1, 0, 0) }, uCoupe: { value: -999 },
  tF: { value: image('fissures') }, tG1: { value: null }, tG2: { value: null },
  tS0: { value: null }, tS1: { value: null }, uM0: { value: new THREE.Matrix4() }, uM1: { value: new THREE.Matrix4() }, uSP: { value: 1 / 2048 }, uSQ: { value: 1 / 2048 },
  uLP: { value: Array.from({ length: 4 }, () => new THREE.Vector4(0, -999, 0, 1)) }, uLC: { value: Array.from({ length: 4 }, () => new V3()) },
  tEnv: { value: null }, uEnv: { value: 0 }, uDet: { value: 1 }, tSH: { value: null }, uSH: { value: new THREE.Matrix4() },
};

export const COMMUN = `
uniform float uT,uSP,uSQ,uCoupe;uniform vec3 uCam,uSA,uSB,uBi;uniform sampler2D tF,tG1,tG2;uniform highp sampler2D tS0,tS1,tSH;uniform mat4 uM0,uM1,uSH;uniform vec4 uLP[4];uniform vec3 uLC[4];uniform float uDet,uRug,uRel,uEmi;float gOmb=1.;
#ifdef ENVI
uniform samplerCube tEnv;uniform float uEnv;
#endif
${TACTILE ? '' : '#define PARA'}
vec2 uvG(vec2 p){return (p-vec2(${MONDE.x0}.,${MONDE.z0}.))/vec2(${MONDE.L}.,${MONDE.H}.);}
// Climats : x neige, y herbe, z mine ; ce qui reste est la terre morte de la Cicatrice.
vec3 bio(vec3 p){vec2 u=clamp(uvG(p.xz),vec2(.002),vec2(.998));vec4 b=texture2D(tG2,u);return vec3(texture2D(tG1,u).a,b.a,b.g);}
vec3 bioN(vec3 p){vec2 n=vec2(texture2D(tF,p.xz*.013+p.y*.004).b,texture2D(tF,p.zx*.017+.4).b)-.5;return bio(p+vec3(n.x,0.,n.y)*26.);}
float morte(vec3 b){return clamp(1.-b.x-b.y-b.z,0.,1.);}
float monde(vec3 p){vec3 b=bio(p);return clamp(b.z*.95+b.y*.30+morte(b)*.62,0.,1.);}
float violet(float z){return smoothstep(-62.,-120.,z)+smoothstep(168.,222.,z)*(1.-.92*smoothstep(316.,350.,z));}
float grotte(vec3 p){vec2 q=(p.xz-vec2(${VOUTE.x},${VOUTE.z}))/vec2(${VOUTE.a}.,${VOUTE.b}.);float d=dot(q,q);if(d>1.75)return 0.;return smoothstep(1.62,1.08,d)*step(p.y,${VOUTE.y0}.+${VOUTE.dy}.*sqrt(max(0.,1.-d/1.75))+2.);}
float rai(vec3 p){vec2 q=p.xz+uSB.xz*((44.-p.y)/uSB.y)-vec2(${VOUTE.tx}.,${VOUTE.tz}.);return smoothstep(${VOUTE.tr}.,${VOUTE.tr - 4}.,length(q)+(texture2D(tF,p.xz*.05).b-.5)*5.);}
float jour(vec3 p){return 1.-.86*grotte(p);}
vec3 cielBas(vec3 d,float b){float y=max(d.y,0.);
vec3 c=mix(vec3(.46,.53,.58),vec3(.24,.32,.39),smoothstep(0.,.35,y));c=mix(c,vec3(.10,.155,.215),smoothstep(.25,1.,y));
vec3 f=mix(vec3(.50,.40,.32),vec3(.30,.26,.24),smoothstep(0.,.32,y));f=mix(f,vec3(.14,.135,.15),smoothstep(.3,1.,y));
c+=vec3(.75,.72,.62)*pow(max(0.,dot(d,uSB)),6.)*.35;f+=vec3(1.1,.66,.32)*pow(max(0.,dot(d,uSB)),5.)*.42;return mix(c,f,b);}
float cote(vec3 d){return uBi.z;}
vec3 brume(vec3 c,vec3 p,float k){vec3 v=p-uCam;float d=length(v);vec3 r=v/max(d,1e-3);float b=uBi.z;
float de=mix(.00092,.00082,b)*k,ba=exp(-max(0.,p.y+1.)*.10)*(1.-b*.6),pr=0.,vi=0.;if(p.y<3.){pr=morte(bio(p))*smoothstep(3.,-32.,p.y);vi=violet(p.z);}
float f=1.-exp(-d*de*(1.+ba*1.0+pr*5.));
vec3 q=cielBas(normalize(vec3(r.x,abs(r.y)*.4+.03,r.z)),b)*.86;{float g=grotte(p);q=mix(q,vec3(.088,.066,.052)+vec3(.24,.25,.25)*rai(p),g);f=max(f,(1.-exp(-d*.0050))*g);}q=mix(q,mix(vec3(.72,.26,.055),vec3(.34,.10,.62),vi),pr*.8);
return mix(c,q,f);}
float lireO(sampler2D t,vec2 u,float z){return step(z,texture2D(t,u).r);}
float alea2(){return fract(52.9829189*fract(dot(gl_FragCoord.xy,vec2(.06711056,.00583715))));}
float carte(sampler2D t,mat4 K,vec3 p,mat2 M,float sp,float k0){vec3 s=(K*vec4(p,1.)).xyz*.5+.5;if(any(lessThan(s.xy,vec2(.002)))||any(greaterThan(s.xy,vec2(.998)))||s.z>1.)return 1.;float z=s.z-k0,e=sp*1.8;
return (lireO(t,s.xy+M*vec2(.35,.1)*e,z)+lireO(t,s.xy+M*vec2(-.42,.5)*e,z)+lireO(t,s.xy+M*vec2(.1,-.8)*e,z)+lireO(t,s.xy+M*vec2(.75,.7)*e,z)+lireO(t,s.xy+M*vec2(-.95,-.3)*e,z)+lireO(t,s.xy+M*vec2(.8,-.7)*e,z))/6.;}
float ombreD(vec3 p,mat2 M){vec3 s=(uM1*vec4(p,1.)).xyz;vec2 q=abs(s.xy);float a=max(q.x,q.y),f=smoothstep(.86,.98,a);float o=1.;if(a<.98)o=carte(tS1,uM1,p,M,uSQ,.0009);if(f>0.)o=mix(o,carte(tS0,uM0,p,M,uSP,.0016),f);return o;}
float ombreH(vec3 p,mat2 M){vec3 s=(uSH*vec4(p,1.)).xyz*.5+.5;if(any(lessThan(s,vec3(.01)))||any(greaterThan(s,vec3(.99))))return 1.;float z=s.z-.0016,t=1./1024.*1.8;return (lireO(tSH,s.xy+M*vec2(.4,.2)*t,z)+lireO(tSH,s.xy+M*vec2(-.6,.5)*t,z)+lireO(tSH,s.xy+M*vec2(.2,-.9)*t,z)+lireO(tSH,s.xy+M*vec2(-.8,-.6)*t,z))*.25;}
// Lueurs de la lave, des cristaux et des feux : calculées au chargement, orientées par leur pente.
vec3 lueurs(vec3 P,vec3 N){vec2 u=uvG(P.xz);if(any(lessThan(u,vec2(0.)))||any(greaterThan(u,vec2(1.))))return vec3(0.);
vec2 e=vec2(3./${MONDE.L}.,3./${MONDE.H}.);float vl=violet(P.z);vec4 a=texture2D(tG1,u),b=texture2D(tG2,u);vec4 ax=texture2D(tG1,u+vec2(e.x,0.))-texture2D(tG1,u-vec2(e.x,0.)),az=texture2D(tG1,u+vec2(0.,e.y))-texture2D(tG1,u-vec2(0.,e.y));
vec4 bx=texture2D(tG2,u+vec2(e.x,0.))-texture2D(tG2,u-vec2(e.x,0.)),bz=texture2D(tG2,u+vec2(0.,e.y))-texture2D(tG2,u-vec2(0.,e.y));
float hl=max(0.,P.y+34.),pu=.9+.1*sin(uT*1.1+P.x*.07+P.z*.05),dy=P.y-b.z*64.,h=exp(-dy*dy*.012),ba=.86+.14*sin(uT*1.15+P.x*.11+P.z*.07);
#define DI(g,gx,gz,w) max(0.,dot(N,normalize(vec3(gx,w*g,gz)+1e-4))*.68+.32)
vec3 c=mix(vec3(3.6,.98,.16),vec3(1.7,.42,3.4),vl)*a.x*exp(-hl*.040)*pu*(.12+.88*DI(a.x,ax.x,az.x,(-.10-.02*hl)));
c+=vec3(.07,1.25,1.5)*a.y*h*ba*(.22+.78*DI(a.y,ax.y,az.y,-dy*.08));c+=vec3(.75,.26,1.9)*a.z*h*ba*(.22+.78*DI(a.z,ax.z,az.z,-dy*.08));
c+=vec3(2.5,.95,.27)*b.x*h*(.88+.12*sin(uT*9.+P.x*.3)*sin(uT*5.3+P.z*.2))*(.15+.85*DI(b.x,bx.x,bz.x,-dy*.10));return c;}
vec3 eclat(vec3 L,vec3 sc,vec3 N,vec3 V,vec3 df,vec3 F0,float ro,float nv,float so){float nl=dot(N,L),nd=max(nl,0.);vec3 H=normalize(L+V);float a2=ro*ro;a2=max(a2*a2,.0008);float nh=max(0.,dot(N,H)),q=nh*nh*(a2-1.)+1.,D=a2/(3.1416*q*q),k=(ro+1.)*(ro+1.)*.125,G=1./((nd*(1.-k)+k)*(nv*(1.-k)+k)*4.);
vec3 F=F0+(1.-F0)*pow(1.-clamp(dot(V,H),0.,1.),5.);float we=mix(nd,max(0.,(nl+so)/(1.+so)),step(.001,so));return sc*(df*we+nd*min(D*G,24.)*F);}
vec3 eclairer(vec3 P,vec3 N,vec3 V,vec3 al,float ro,float me,float ao,float b,float so){ro=clamp(ro*uRug,.04,1.);
float an=alea2()*6.2831,nv=clamp(dot(N,V),.03,1.),jo=jour(P);mat2 M=mat2(cos(an),sin(an),-sin(an),cos(an));vec3 F0=mix(vec3(.04),al,me),df=al*(1.-me),pd=P;vec3 Ng=normalize(cross(dFdx(P),dFdy(P)));if(dot(Ng,V)<0.)Ng=-Ng;pd+=Ng*(.09+.34*(1.-abs(dot(Ng,uSB))));float oh=ombreH(pd,M);vec3 c=eclat(uSB,mix(vec3(3.0,3.15,3.35),vec3(3.6,2.75,2.0),uBi.z),N,V,df,F0,ro,nv,so)*ombreD(pd,M);
c*=oh*gOmb;float gr=grotte(P);if(gr>0.)c*=mix(1.,rai(P)*1.3,gr);float vi=mix(mix(.88,1.12,jo),mix(.60,1.,jo),b);
vec3 hi=mix(vec3(.46,.56,.66),vec3(.44,.39,.37),uBi.z),lo=mix(vec3(.22,.26,.30),vec3(.24,.18,.15),uBi.z);
vec3 amb=mix(lo,hi,N.y*.5+.5)*ao*mix(vec3(1.),vec3(1.55,1.34,1.20)+.6*rai(P),gr),lu=lueurs(P,N)*mix(.55,1.,ao)*(1.+1.1*gr);c+=df*(amb+lu);for(int i=0;i<4;i++){vec3 l=uLP[i].xyz-P;float d2=dot(l,l),w=max(0.,1.-d2/(uLP[i].w*uLP[i].w));if(w>0.){l*=inversesqrt(d2+1e-4);float at=w*w/(1.+d2*.30);c+=uLC[i]*at*(df*(max(0.,dot(N,l))*.8+.2)+F0*pow(max(0.,dot(N,normalize(l+V))),mix(60.,8.,ro))*(1.-ro)*1.5);}}
vec3 R=reflect(-V,N),Fe=F0+(max(vec3(1.-ro),F0)-F0)*pow(1.-nv,5.);vec3 en=cielBas(normalize(vec3(R.x,max(R.y,.02),R.z)),mix(b,cote(R),.5))*mix(.22,1.,jo);en*=1.-.6*gr;en=mix(en,mix(lo,hi,.5)*.7*(1.-.75*gr)+lu*.5,max(smoothstep(.25,-.25,R.y),ro*.45));

#ifdef ENVI
vec3 ev=textureLod(tEnv,R,ro*6.2).rgb;ev=min(ev,vec3(9.));en=mix(en,ev*1.25+.02*hi,uEnv);float so2=clamp(pow(nv+ao,exp2(-12.*ro-1.))-1.+ao,0.,1.);
vec2 ab=vec2(-1.04,1.04)*(min((1.-ro)*(1.-ro),exp2(-9.28*nv))*(1.-ro)+(ro*-.0275+.0425))+vec2(ro*-.572+1.04,ro*.022-.04);en*=(F0*ab.x+max(ab.y,0.))*so2/max(Fe*ao,vec3(1e-3));
#endif
return c+en*Fe*ao+lu*F0*(1.-ro)*mix(1.6,.55,me);}
vec3 chaud(float t){return uEmi*(vec3(4.2,.95,.10)*smoothstep(.0,.55,t)*t+vec3(2.4,1.9,.55)*pow(max(0.,t),4.));}
vec3 nrm(vec4 t,vec2 m){return vec3((t.xy-m)*2.*uRel,1.);}
// Tempête sur la Citadelle, sa chaussée et son cap : la pierre y est trempée.
float trempe(vec3 P){vec2 d=P.xz-vec2(257.4,-121.3);float t=clamp(dot(d,vec2(.985,-.174))/290.,0.,1.);return max(smoothstep(118.,86.,length(d)),max(smoothstep(72.,50.,length(P.xz-vec2(543.,-171.7))),smoothstep(26.,12.,length(d-vec2(.985,-.174)*290.*t))*step(.2,t)));}
// Relief creusé : le regard descend dans la hauteur de la matière (alpha), puis le soleil y porte son ombre.
vec3 creuser(sampler2D t,vec3 P,vec3 N,vec3 V,float e,float pr,float di,float b){
#ifdef PARA
float f=smoothstep(26.,9.,di);if(f<.01||uDet<.5)return P;pr*=f;vec3 a=abs(N);int x=a.y>a.x&&a.y>a.z?1:(a.x>a.z?0:2);float lo=log2(max(1.,di*e*1.3));
#define LH(p) clamp((textureLod(t,(x==0?(p).zy:x==1?(p).xz:(p).xy)*e,lo).a-.18)*1.22,0.,1.)
float nv=dot(N,V);vec3 T=(N*nv-V)/max(nv,.24)*pr;float s=0.,h=1.-LH(P),ps=0.,ph=h;for(int i=0;i<14;i++){if(s>=h)break;ps=s;ph=h;s+=1./14.;h=1.-LH(P+T*s);}
float u=(ph-ps)/max(1e-4,(ph-ps)+(s-h));s=mix(ps,s,clamp(u,0.,1.));P+=T*s;vec3 L=uSB;float nl=dot(N,L);if(nl>.02){vec3 Q=(L-N*nl)/max(nl,.22)*pr;float o=0.;for(int i=1;i<=5;i++){float k=float(i)/5.*s;o=max(o,(s-k)-(1.-LH(P+Q*k)));}gOmb=1.-smoothstep(.02,.16,o)*.85*f;}
#endif
return P;}
// Pellicule d'eau : flaques dans les creux des sols de l'Ossuaire. L'alpha de l'image dit au reflet où passer.
float flaque(vec3 P,float ny,float h,float b){float q=texture2D(tF,P.xz*.017+.3).b*.65+texture2D(tF,P.xz*.061).b*.35;return smoothstep(.47,.60,q+(.5-h)*.22+trempe(P)*.13)*smoothstep(.90,.985,ny)*(1.-smoothstep(.25,.7,b))*step(.9,1.-bio(P).x);}
vec3 pente(vec3 a,vec3 d,vec3 f,vec3 w){return vec3(0.,a.y,a.x)*w.x+vec3(d.x,0.,-d.y)*w.y+vec3(f.x,f.y,0.)*w.z;}
void coupe(vec3 p){if(p.y<uCoupe)discard;}
`;
// lumière ajoutée : elle ne touche pas à l'alpha de l'image, où le sol range son humidité
const AJOUT = { blending: THREE.CustomBlending, blendEquation: THREE.AddEquation, blendSrc: THREE.SrcAlphaFactor, blendDst: THREE.OneFactor, blendSrcAlpha: THREE.ZeroFactor, blendDstAlpha: THREE.OneFactor };
export const matiere = (vs, fs, u = {}, o = {}) => suivre(new THREE.ShaderMaterial({ uniforms: { ...U, ...u }, vertexShader: vs, fragmentShader: COMMUN + fs, ...o, ...(o.blending === THREE.AdditiveBlending ? AJOUT : {}) }));
// Sommet d'un décor, en instances ou non. aD.w : amplitude du balancement (chaînes, cordes, lanternes).
export const VS_DECOR = `
attribute vec4 aD;varying vec3 vP,vN,vL;varying vec4 vD;uniform float uT;
void main(){vec4 p=vec4(position,1.);vec3 n=normal;vL=position;
#ifdef USE_INSTANCING
p=instanceMatrix*p;mat3 m=mat3(instanceMatrix);n=m*(n/vec3(dot(m[0],m[0]),dot(m[1],m[1]),dot(m[2],m[2])));
#endif
p=modelMatrix*p;n=mat3(modelMatrix)*n;p.x+=sin(uT*.75+p.z*.12+p.x*.05)*aD.w;p.z+=cos(uT*.61+p.x*.10)*aD.w*.7;
vP=p.xyz;vN=n;vD=aD;gl_Position=projectionMatrix*viewMatrix*p;}`;
