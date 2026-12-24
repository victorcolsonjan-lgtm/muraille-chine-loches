// Corps sculptés : lecture, squelette, matières, démarche captée, poses résolues, cape simulée.
import { appliquer, lireClip, melePose, POSES, CLIPS } from './pose.js';
import { THREE, V3, Q4, U, clamp, lerp, lisse, amorti, ecart, tourner, image, matiere } from './base.js';
const AX = new V3(1, 0, 0), AY = new V3(0, 1, 0), AZ = new V3(0, 0, 1), _a = new Q4(), _b = new Q4(), _c = new Q4(), _d = new Q4(), _v = new V3(), _w = new V3();
const OS = ['bassin', 'torse', 'haut', 'tete', 'brasD', 'avantD', 'brasG', 'avantG', 'jambeD', 'tibiaD', 'piedD', 'jambeG', 'tibiaG', 'piedG'];
const entete = b => { const L = new DataView(b).getUint32(0, true); return [JSON.parse(new TextDecoder().decode(new Uint8Array(b, 4, L))), 4 + L]; };
export function lireModele(b) {
  const [H, O] = entete(b); H.geo = H.G.map(p => { const g = new THREE.BufferGeometry(), P = new Uint16Array(b, O + p.p, p.n * 3), a = new Float32Array(p.n * 3); for (let i = 0; i < p.n * 3; i++) { const k = i % 3; a[i] = p.lo[k] + P[i] / 65535 * (p.hi[k] - p.lo[k]); } g.setAttribute('position', new THREE.BufferAttribute(a, 3));
    for (const [n, C, o, nr] of [['normal', Int8Array, p.nr, true], ['co', Uint8Array, p.d, false], ['skinIndex', Uint8Array, p.si, false], ['skinWeight', Uint8Array, p.sw, true]]) g.setAttribute(n, new THREE.BufferAttribute(new C(b, O + o, p.n * 4), 4, nr)); g.setIndex(new THREE.BufferAttribute(p.n < 65536 ? new Uint16Array(b, O + p.i, p.f) : new Uint32Array(b, O + p.i, p.f), 1)); return g; }); return H;
}
export const GES = {}; export function lireGestes(b) { const [H, O] = entete(b); for (const n in H.g) { const g = H.g[n]; GES[n] = { ...g, q: Float32Array.from(new Int16Array(b, O + g.q, g.n * 56), v => v / 32767), p: Float32Array.from(new Int16Array(b, O + g.p, g.n * 3), v => v / 16000) }; } }
const indices = (g, f, boucle) => { const n = g.n; let i = Math.floor(f), w = f - i, j; if (boucle) { i = ((i % n) + n) % n; j = (i + 1) % n; } else { i = clamp(i, 0, n - 1); j = Math.min(n - 1, i + 1); } return [i, j, w]; };
function lireQ(g, os, f, q, bo) { const [i, j, w] = indices(g, f, bo); q.fromArray(g.q, (i * 14 + os) * 4); return q.slerp(_d.fromArray(g.q, (j * 14 + os) * 4), w); }
function lireP(g, f, k, bo) { const [i, j, w] = indices(g, f, bo); return g.p[i * 3 + k] * (1 - w) + g.p[j * 3 + k] * w; }
const ALLURES = [['lent', 1.0], ['marche', 1.24], ['marcheB', 2.03], ['trot', 3.08], ['course', 3.9]];
function allure(v) { const L = ALLURES; let i = 0; while (i < L.length - 1 && v > L[i + 1][1]) i++; return i === L.length - 1 || v <= L[0][1] ? [GES[L[i][0]], null, 0] : [GES[L[i][0]], GES[L[i + 1][0]], clamp((v - L[i][1]) / (L[i + 1][1] - L[i][1]))]; }
function pasPar(v) { if (v < .02) return 0; const [a, b, k] = allure(v); let l = b ? a.pas * (1 - k) + b.pas * k : a.pas; if (v > 3.9) l *= (v / 3.9) ** .62; else if (v < 1) l *= .55 + .45 * v; return v / l; }

const VS = `
#include <common>
#include <skinning_pars_vertex>
attribute vec4 co;varying vec3 vP,vN,vRp,vRn,vAx,vAy,vAz;varying vec2 vV;varying vec3 vC;
void main(){vec3 transformed=position,objectNormal=normal;vRp=position;vRn=normal;
#ifdef CAPE
vV=uv;vC=vec3(1.);
#else
vV=vec2(0.);vC=vec3(co.xy/255.,co.z);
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
// Matières : a = couleur et rugosité ; b = métal, relief, genre, échelle. Genres : 0 lisse, 1 acier battu, 2 mailles, 3 cuir ou toile, 4 corne et os,
// 5 braise vive, 6 peau noyée, 7 roche fendue de lave, 8 lueur abyssale, 9 peau de braise, 10 or ciselé
const FS = `
varying vec3 vP,vN,vRp,vRn,vAx,vAy,vAz;varying vec2 vV;varying vec3 vC;uniform sampler2D tM,tA,tN,tR;uniform vec4 uPa[16],uPb[16];uniform vec3 uLueur;uniform float uFlash,uRage,uDissout,uSang;
float seg(vec2 p,vec2 a,vec2 b){vec2 d=b-a;p-=a;return length(p-d*clamp(dot(p,d)/dot(d,d),0.,1.));}
float hac(float n){return fract(sin(n*91.7)*4375.5);}
float rune(vec2 p,float n){float d=9.;p.x=abs(p.x)*sign(hac(n)-.2)*sign(p.x+.0001)*0.+p.x;float a=hac(n+1.),b=hac(n+2.),c=hac(n+3.);d=min(d,seg(p,vec2(0.,-1.),vec2(0.,1.)));d=min(d,seg(p,vec2(0.,a*1.6-.8),vec2(b>.5?.62:-.62,a*1.6-.8+(c-.5)*1.4)));d=min(d,seg(p,vec2(b>.35?-.55:.0,c*1.4-.9),vec2(.5,b*1.4-.5)));if(c>.55)d=min(d,seg(p,vec2(-.55,.8),vec2(.5,.35)));return d;}
void main(){vec3 N=normalize(vN),V=normalize(uCam-vP);float b=monde(vP);if(uDissout>0.){float q=texture2D(tF,vRp.xy*1.4+vRp.z*.9).b*.7+texture2D(tF,vRp.zy*4.).b*.3;if(q<uDissout*1.1-.05)discard;}
vec3 al,n=N,em=vec3(0.);float ro=.8,me=0.,ao=1.,so_=0.;
#ifdef CAPE
if(!gl_FrontFacing)N=-N;vec4 T=texture2D(tA,vV);if(T.a<.5)discard;float bo=1.-smoothstep(.5,.66,T.a);al=T.rgb*T.rgb*vec3(.62,.70,.72);vec3 h=texture2D(tN,vV).xyz;float pul=.55+.45*sin(uT*1.7+vV.x*9.+vV.y*13.);em=uLueur*(bo*.5*smoothstep(.45,.05,vV.y)*(.4+.6*pul)+smoothstep(.25,.8,h.z)*(.5+.6*pul));
vec3 p1=dFdx(vP),p2=dFdy(vP);vec2 u1=dFdx(vV),u2_=dFdy(vV);vec3 ta=cross(p2,N),tb=cross(N,p1),tx=ta*u1.x+tb*u2_.x,ty=ta*u1.y+tb*u2_.y;float iv=inversesqrt(max(max(dot(tx,tx),dot(ty,ty)),1e-12));h=(h*2.-1.)*1.2;n=normalize(N+tx*(h.x*iv)+ty*(h.y*iv));ro=.88;ao=.65+.35*smoothstep(1.,.75,vV.y);
#else
int k=int(vC.z+.5);vec4 A=uPa[k],B=uPb[k];int ge=int(B.z+.5);float cr=vC.y-.5;ao=vC.x;al=A.rgb;ro=A.a;me=B.x;float es=B.w;
vec3 w=pow(abs(normalize(vRn)),vec3(5.));w/=w.x+w.y+w.z;vec4 ma=texture2D(tM,vRp.zy*es),mb=texture2D(tM,vRp.xz*es),mc=texture2D(tM,vRp.xy*es);float g=ma.b*w.x+mb.b*w.y+mc.b*w.z;ma.xy=ma.xy*2.-1.;mb.xy=mb.xy*2.-1.;mc.xy=mc.xy*2.-1.;vec3 t=vec3(0.,ma.y,ma.x)*w.x+vec3(mb.x,0.,mb.y)*w.y+vec3(mc.x,mc.y,0.)*w.z;
float sa=texture2D(tF,vRp.xy*1.7+vRp.z*.8).b*.55+texture2D(tF,vRp.zy*5.3+vRp.x*2.).b*.45,creux=smoothstep(.62,.30,ao)+smoothstep(-.02,-.30,cr)*.7,ar=smoothstep(.06,.34,cr);
if(ge==1||ge==10){float ra=texture2D(tF,vec2(vRp.x*3.1+vRp.y*7.,vRp.y*2.3-vRp.z*4.)).r;al*=(.55+.95*g*g)*mix(.72,1.18,sa);al=mix(al,ge==10?vec3(.10,.045,.018):vec3(.040,.027,.020),clamp(creux*.75+smoothstep(.64,.80,sa)*.32,0.,.92));al=mix(al,min(al*2.3+.10,ge==10?vec3(1.,.80,.42):vec3(.82,.80,.77)),ar*.85);float ray=texture2D(tF,vec2(vRp.x*2.1+vRp.y*.35,vRp.y*17.+vRp.z*3.)).b*.5+texture2D(tF,vec2(vRp.x*13.-vRp.y*4.,vRp.z*2.+vRp.y*1.6)).b*.5;ro=clamp(ro-.10*g+.32*creux-.10*ar+.42*(sa-.5)+.34*(ray-.5),.13,.95);al*=mix(.72,1.18,ray);me*=1.-clamp(creux*.55,0.,.7);n=normalize(N+(vAx*t.x+vAy*t.y+vAz*t.z)*B.y+vN*0.);}
else if(ge==2){vec2 q=w.y>.7?vRp.xz:vec2(atan(vRp.x-sign(vRp.x)*(vRp.y<1.01?0.:abs(vRp.x)>.15?.2295:0.),vRp.z)*.16,vRp.y);q*=vec2(74.,62.);q.x+=mod(floor(q.y),2.)*.5;vec2 f=fract(q)-.5;f.y*=.9;float an=abs(length(f)-.36);float fo=length(fwidth(q));float r1=mix(smoothstep(.17,.05,an),.55,smoothstep(.35,1.1,fo));al*=mix(.16,1.35,r1);ro=mix(.75,.38,r1);me*=r1;vec2 m2=normalize(f+1e-4)*(length(f)-.36)*4.5*smoothstep(.9,.3,fo);n=normalize(N+(vAx*m2.x+vAy*m2.y)*.55);al*=mix(.8,1.2,sa);}
else if(ge==3){al*=mix(.5,1.35,g*.6+sa*.6)*(1.-.45*creux);al=mix(al,al*2.1+.02,ar*.55);n=normalize(N+(vAx*t.x+vAy*t.y+vAz*t.z)*B.y);ro=clamp(ro+(sa-.5)*.3,.3,1.);}
else if(ge==11){vec2 q=vec2(vRp.x*w.z+vRp.z*(w.x+w.y),vRp.y*(1.-w.y)+vRp.x*w.y);float f1=texture2D(tF,q*vec2(9.,1.6)+vRp.z*.3).b,f2=texture2D(tF,q*vec2(23.,3.7)+.3).b,fr=f1*.6+f2*.4;al*=mix(.30,1.85,smoothstep(.28,.72,fr))*(1.-.55*creux);al=mix(al,al*1.8+.05,ar*.7);n=normalize(N+(vAx*(f2-.5)+vAz*(f1-.5))*B.y*1.6);ro=.88;so_=.35;}
else if(ge==4){al*=mix(.45,1.35,sa)*(1.-.62*creux);al=mix(al,al*1.7+.05,ar*.6);n=normalize(N+(vAx*t.x+vAy*t.y+vAz*t.z)*B.y);}
else if(ge==12){float h=texture2D(tF,vRp.zy*1.3+vRp.x).r;al*=mix(.50,1.55,sa*.5+h*.5)*(1.-.72*creux);al=mix(al,al*2.6+vec3(.02,.035,.03)*(1.-b)+vec3(.03,.02,.028)*b,ar*.8);float iri=pow(1.-max(0.,dot(N,V)),2.);al=mix(al,al.gbr*1.3,iri*.2);n=normalize(N+(vAx*t.x+vAy*t.y+vAz*t.z)*B.y);ro=clamp(ro+(sa-.5)*.3-.08*ar,.18,1.);em=uLueur*uRage*.05*smoothstep(.0,-.3,cr);}
else if(ge==13){float h=texture2D(tF,vRp.zy*.9+vRp.x*.7).r,s2=texture2D(tF,vRp.xy*9.+vRp.z*5.).b;al*=mix(.55,1.6,sa*.45+h*.35+s2*.3)*(1.-.35*creux);al=mix(al,vec3(.125,.108,.102),ar*.55);n=normalize(N+(vAx*t.x+vAy*t.y+vAz*t.z)*B.y);ro=clamp(ro+(s2-.5)*.5,.3,1.);em=uLueur*(smoothstep(.50,.10,ao)*.30+creux*.05)*(.8+.2*sin(uT*1.6+vRp.y*4.))*(1.+uRage*1.5);}
else if(ge==5){float p=.82+.18*sin(uT*2.3+vRp.y*7.);em=uLueur*A.rgb*(1.6+1.3*pow(max(0.,dot(N,V)),2.))*p;al=vec3(.02);}
else if(ge==6){al*=mix(.55,1.25,sa);al=mix(al,A.rgb*vec3(.32,.42,.42),creux*.8);float ve=smoothstep(.60,.72,texture2D(tF,vRp.xy*2.3+vRp.z).r);al=mix(al,al*vec3(.45,.62,.70),ve*.6);n=normalize(N+(vAx*t.x+vAy*t.y+vAz*t.z)*B.y);ro=clamp(ro-.18*sa,.16,1.);em=uLueur*pow(1.-max(0.,dot(N,V)),4.)*.018;}
else if(ge==7){vec3 f1=texture2D(tF,vRp.zy*es*.21).rgb*w.x+texture2D(tF,vRp.xz*es*.21).rgb*w.y+texture2D(tF,vRp.xy*es*.21).rgb*w.z;float lv=smoothstep(.46,.82,f1.r)*(.25+.75*smoothstep(.05,-.25,cr)),p=.75+.25*sin(uT*1.4+vRp.y*3.+vRp.x*2.);al*=mix(.45,1.5,g*.6+sa*.5)*(1.-.6*creux);al=mix(al,vec3(.16,.13,.12),ar*.5);em=uLueur*(lv*1.1+f1.g*.05+smoothstep(.45,.15,ao)*.16)*p*(1.+uRage*1.4);n=normalize(N+(vAx*t.x+vAy*t.y+vAz*t.z)*B.y*(1.-lv));}
else if(ge==8){em=uLueur*A.rgb*(1.1+.5*sin(uT*1.9+vRp.x*5.+vRp.z*4.))*(1.+uRage);al=vec3(.03);}
else if(ge==9){vec3 f1=texture2D(tF,vRp.zy*es*.3).rgb*w.x+texture2D(tF,vRp.xy*es*.3).rgb*(w.z+w.y);float po=smoothstep(.55,.0,abs(vRp.x)*3.)*smoothstep(.0,.3,vRp.z*4.+.3),lv=smoothstep(.52,.85,f1.r)*(.25+po);al*=mix(.5,1.3,sa)*(1.-.5*creux);em=uLueur*lv*(.8+.2*sin(uT*3.+vRp.y*9.));n=normalize(N+(vAx*t.x+vAy*t.y+vAz*t.z)*B.y);}
#ifdef LAME
if(vRp.z>.30&&vRp.z<1.16&&abs(vRp.x)<.03&&k==0){float c=(vRp.z-.30)/.066,i=floor(c);vec2 q=vec2(vRp.x/.0100*sign(vRp.y),(fract(c)-.5)*3.7);float d=rune(q,i);float fo=fwidth(q.x)*.7;float r=smoothstep(.24+fo,.10,d)*step(abs(q.x),1.3);em+=uLueur*r*(.95+.35*sin(uT*2.1+i*1.3)+uRage*3.);em+=uLueur*exp(-abs(vRp.x)*95.)*(.035+uRage*.35);}
if(k==0){float v2=smoothstep(.66,.75,texture2D(tF,vRp.zx*vec2(1.7,5.)).r)*smoothstep(.02,.034,abs(vRp.x));em+=uLueur*v2*.25*step(.82,fract(floor(vRp.z*9.)*.37));}
#endif
#endif
#ifndef CAPE
{float s=smoothstep(.62-uSang*.3,.72,sa)*uSang;al=mix(al,vec3(.10,.008,.006),s*.8);ro=mix(ro,.35,s*.6);}
#endif
// suie et poussière montent du sol
float su=smoothstep(.55,.0,vRp.y)*smoothstep(.3,.7,texture2D(tF,vRp.xz*2.+vRp.y).b);al=mix(al,mix(vec3(.030,.042,.040),vec3(.12,.075,.055),b),su*.18);
vec3 c=eclairer(vP,n,V,al,ro,me,ao,b,so_);float ri=pow(1.-max(0.,dot(n,V)),3.);c+=(1.-me*.75)*ri*mix(vec3(.25,.42,.52),vec3(.62,.30,.13),b)*(.22+.6*me)*ao*.8;c+=(1.-me*.92)*al*mix(vec3(.16,.21,.25),vec3(.13,.10,.085),b)*ao*(.4+.6*max(0.,dot(n,V)));c+=uFlash*vec3(1.3,.5,.25)*(.05+ri*.8);
gl_FragColor=vec4(brume(c+em,vP,1.),1.);}`;
const AC = [1, .55, 1, 3.1];
export const PAL = { // [couleur, rugosité], [métal, relief, genre, échelle]
  vaelen: { l: [3.9, .98, .11], 0: [.400, .395, .390, .36, .97, .42, 1, 3.1], 1: [.23, .22, .215, .5, .85, 0, 2, 3], 2: [.066, .036, .022, .64, 0, .5, 3, 5], 3: [.040, .034, .030, .92, 0, .6, 3, 9], 4: [.050, .038, .030, .44, .08, .45, 4, 4], 5: [1, 1, 1, .3, 0, 0, 5, 1], 6: [.50, .47, .43, .28, .97, .2, 1, 6], 7: [.085, .012, .010, .90, 0, .8, 3, 6], 8: [.55, .50, .43, .30, .97, .1, 1, 8] },
  souverain: { l: [2, 1, .3], 0: [.10, .085, .065, .92, 0, .8, 3, 6], 1: [.13, .105, .08, .90, 0, .7, 3, 5], 2: [.075, .055, .045, .93, 0, .7, 3, 6], 3: [.050, .040, .036, .95, 0, .8, 3, 8], 4: [.20, .16, .10, .66, .6, .3, 1, 4], 5: [.42, .30, .23, .62, 0, .2, 5, 1], 6: [.34, .24, .10, .5, .9, .3, 10, 5], 7: [.30, .29, .27, .85, 0, .5, 3, 6], 8: [.22, .18, .12, .6, .7, .2, 10, 5] },
  roi: { l: [5.0, 2.3, .42], 0: [.80, .50, .17, .36, 1, .34, 10, 3.4], 1: [.62, .40, .15, .45, .9, 0, 2, 3], 2: [.10, .045, .028, .62, 0, .5, 3, 5], 3: [.040, .026, .024, .92, 0, .6, 3, 9], 4: [.70, .44, .15, .4, 1, .3, 10, 4], 5: [1, 1, 1, .3, 0, 0, 5, 1], 6: [.90, .60, .23, .28, 1, .2, 10, 6], 7: [.16, .014, .016, .90, 0, .8, 3, 6], 8: [.9, .62, .26, .3, 1, .1, 10, 8] },
  noye: { l: [.14, 1.5, 1.9], 0: [.17, .12, .09, .74, .7, .6, 1, 4], 1: [.2, .2, .2, .6, .6, 0, 2, 3], 2: [.060, .048, .038, .75, 0, .6, 3, 5], 3: [.036, .040, .032, .66, 0, .9, 3, 7], 4: [.50, .46, .36, .6, 0, .4, 4, 5], 6: [.150, .180, .178, .44, 0, .5, 6, 5], 8: [1, 1, 1, .3, 0, 0, 8, 1], 9: [.10, .16, .15, .5, 0, .6, 6, 5] },
  braise: { l: [3.3, .78, .07], 0: [.15, .12, .11, .66, .8, .6, 1, 4], 2: [.075, .040, .026, .7, 0, .6, 3, 5], 3: [.034, .022, .018, .94, 0, .9, 3, 7], 4: [.10, .070, .058, .5, 0, .4, 4, 5], 5: [1, 1, 1, .3, 0, 0, 5, 1], 6: [.13, .070, .052, .6, 0, .5, 9, 5], 7: [.075, .054, .048, .72, .1, .7, 7, 3], 9: [.050, .032, .028, .58, 0, .6, 9, 5] },
  chasseur: { l: [.25, 2.3, 3.2], 0: [.092, .074, .066, .62, 0, .9, 3, 2.6], 1: [.115, .27, .46, .85, 0, .4, 11, 1.8], 2: [.060, .044, .036, .74, 0, .9, 3, 2.2], 3: [.29, .225, .165, .46, .70, .7, 1, 2.4], 4: [.44, .395, .30, .50, 0, .5, 4, 2.6], 5: [.27, .54, .74, .12, 0, .5, 0, 3], 6: [.155, .125, .105, .55, 0, .5, 4, 3], 8: [1, 1, 1, .3, 0, 0, 8, 1] },
  broyeur: { l: [4.2, 1.15, .12], 0: [.235, .205, .180, .42, .92, .7, 1, 2.2], 1: [.42, .20, .095, .38, .95, .5, 1, 2.6], 2: [.040, .037, .036, .55, .7, .5, 1, 3], 3: [.34, .31, .28, .30, .95, .4, 1, 3], 5: [1, 1, 1, .3, 0, 0, 5, 1] },
  gardien: { l: [2.7, .62, .06], 0: [.058, .056, .055, .55, 0, 1.0, 3, 2.4], 1: [1.0, .56, .15, .30, .75, .3, 10, 3], 2: [.070, .058, .048, .80, 0, .9, 3, 2], 3: [.21, .205, .20, .40, .85, .6, 1, 2.6], 4: [.105, .100, .096, .46, 0, .5, 4, 2.4], 5: [1, 1, 1, .3, 0, 0, 5, 1], 7: [.036, .031, .029, .62, 0, 1.0, 3, 1.6] },
  extracteur: { l: [.80, .15, 2.1], 0: [.105, .078, .062, .60, 0, .7, 4, 2.6], 3: [.21, .20, .22, .34, .85, .6, 1, 2.6], 4: [.265, .195, .118, .50, 0, .6, 4, 2.4], 6: [.115, .085, .080, .50, 0, .5, 4, 3], 8: [1, 1, 1, .3, 0, 0, 8, 1] },
  colosse: { l: [.28, 2.1, 3.3], 0: [.115, .116, .130, .58, 0, .9, 3, 2.2], 1: [.20, .285, .385, .85, 0, .5, 11, 1.5], 2: [.115, .075, .045, .85, 0, .5, 11, 1.8], 3: [.16, .03, .035, .35, 0, .4, 6, 2], 4: [.46, .345, .185, .42, 0, .4, 4, 2], 5: [.15, .36, .53, .14, 0, .5, 0, 2.4], 6: [.15, .115, .085, .55, 0, .6, 4, 2.4], 7: [.060, .055, .058, .40, 0, .4, 4, 2.4], 8: [1, 1, 1, .3, 0, 0, 8, 1], 9: [.095, .10, .118, .85, 0, .5, 11, 1.5] },
  golem: { l: [4.6, 1.10, .10], 0: [.050, .046, .046, .56, .05, .8, 13, 1.8], 1: [.19, .115, .075, .50, .80, .6, 1, 3], 2: [.115, .070, .040, .80, 0, .7, 3, 3], 3: [.36, .30, .235, .42, .60, .5, 1, 2.6], 5: [1, 1, 1, .3, 0, 0, 5, 1] },
  hydre: { l: [.30, 2.7, .95], 0: [.014, .062, .046, .40, 0, .7, 12, 2], 1: [.205, .150, .055, .42, 0, .5, 4, 1.8], 2: [.26, .045, .060, .30, 0, .4, 6, 2], 3: [.42, .075, .15, .28, 0, .3, 6, 2], 4: [.20, .14, .085, .50, 0, .5, 4, 2.6], 5: [.15, .090, .055, .55, 0, .5, 4, 2], 6: [.22, .22, .22, .3, 0, 0, 8, 1], 7: [.055, .050, .040, .38, 0, .4, 4, 2.4], 8: [5.0, .32, .03, .3, 0, 0, 8, 1], 9: [.70, .60, .40, .32, 0, .3, 4, 2.4] },
  titan: { l: [1.7, .42, 2.9], 0: [.27, .205, .145, .55, 0, .7, 4, 1.8], 1: [.235, .160, .098, .48, 0, .5, 4, 1.8], 2: [.24, .045, .10, .30, 0, .4, 6, 2], 3: [.32, .07, .22, .28, 0, .3, 6, 2], 4: [.24, .175, .125, .52, 0, .5, 4, 2.4], 5: [.155, .085, .078, .55, 0, .5, 4, 2], 6: [.044, .032, .054, .42, 0, .7, 12, 2], 8: [1, 1, 1, .3, 0, 0, 8, 1], 9: [.72, .60, .42, .32, 0, .3, 4, 2.4] },
  nymeria: { l: [.12, 1.6, 2.1], 4: [.62, .60, .50, .34, 0, .2, 4, 1.2], 6: [.036, .062, .074, .32, 0, .85, 6, 1.1], 8: [1, 1, 1, .3, 0, 0, 8, 1], 9: [.050, .085, .098, .34, 0, .5, 6, 1.6], 7: [.12, .030, .042, .3, 0, .5, 6, 1.4] },
  morvanna: { l: [3.6, .80, .07], 4: [.055, .042, .040, .42, .1, .4, 4, 1.4], 5: [1, 1, 1, .3, 0, 0, 5, 1], 7: [.046, .034, .031, .60, .1, .85, 7, .95], 9: [.060, .044, .042, .5, .15, .6, 7, 1.5] },
};
export function matCorps(pal, o = {}) {
  const p = PAL[pal], a = [], b = []; for (let i = 0; i < 16; i++) { const q = p[i] || [.2, .2, .2, .7, 0, 0, 0, 1]; a.push(new THREE.Vector4(q[0], q[1], q[2], q[3])); b.push(new THREE.Vector4(q[4], q[5], q[6], q[7])); }
  const u = { tM: { value: image('metal') }, tA: { value: o.cape ? image('cape_vaelen') : null }, tN: { value: o.cape ? image('cape_vaelen_n') : null }, uPa: { value: a }, uPb: { value: b }, uLueur: { value: new V3(...p.l) }, uFlash: { value: 0 }, uRage: { value: 0 }, uDissout: { value: 0 }, uSang: { value: 0 }, ...(o.u || {}) };
  return matiere(VS, FS, u, { defines: { ENVI: 1, ...(o.cape ? { CAPE: 1 } : {}), ...(o.lame ? { LAME: 1 } : {}) }, side: THREE.DoubleSide });
}

// Un corps : os, maillage, démarche captée, puis gestes et poses.
export class Corps {
  constructor(scene, H, pal, o = {}) {
    const g = this.g = new THREE.Group(), J = this.J = {}, ech = o.ech || 1; this.ech = ech; this.H = H; this.u = { uFlash: { value: 0 }, uRage: { value: 0 }, uDissout: { value: 0 }, uSang: { value: 0 } };
    for (const [n, p, x, y, z] of H.os) { const j = new THREE.Bone(); j.position.set(x, y, z); j.userData.ech = ech; (p ? J[p] : g).add(j); J[n] = j; } g.scale.setScalar(ech); g.updateMatrixWorld(true); const sk = this.sk = new THREE.Skeleton(H.os.map(q => J[q[0]]));
    H.geo.forEach((ge, i) => { const e = new THREE.SkinnedMesh(ge, matCorps(pal, { u: this.u, lame: i > 0 && !o.sansRunes })); e.frustumCulled = false; e.layers.enable(1); e.bind(sk, g.matrixWorld.clone()); if (i) { this.arme = e; const q = H.os.find(z => z[0] === 'arme'); if (q) { const m = new THREE.Matrix4(); const os = J.arme; os.updateWorldMatrix(true, false); sk.boneInverses[H.os.indexOf(q)] = new THREE.Matrix4(); e.bindMatrix.identity(); e.bindMatrixInverse.identity(); } } g.add(e); (this.me ||= []).push(e); });
    g.rotation.order = 'YXZ'; scene.add(g); this.pos = g.position; this.cap = 0; this.v = 0; this.ph = Math.random(); this.sol = 0; this.haut = 0; this.pen = 0; this.saut = -1; this.reg = 0; this.regV = 0; this.pas = 0; this.dir = 0; this.solY = () => this.sol; this.w = 0; this.wj = 0; this.clip = null; this.tc = 0; this.pose = null; this.fond = null; this.wV = 0; this.lent = 1; this.rep = o.rep || POSES.course; this.gardeP = o.garde || POSES.garde; this.gestes = o.gestes || CLIPS; this.att = o.att || 'attente'; this.wp = 0; if (o.cape) this.cape = new Cape(scene, this, o.cape);
  }
  jouer(n, f = 1) { const q = this.gestes[n]; if (!q) return null; this.prec = this.pose; this.tr = 0; this.clip = q; this.nom = n; this.tc = 0; this.vit = f; return q; }
  arreter() { this.clip = null; this.nom = null; }
  maj(dt) {
    const { J } = this, v = this.v, w = lisse(.05, .75, v), [a, b, k] = allure(Math.abs(v) / this.ech), t = U.uT.value, at = GES[this.att], ta = (t + this.ech * 7) / at.T * at.n, av = this.ph; if (this.saut < 0) this.ph += pasPar(Math.abs(v) / this.ech) * dt * (this.recule ? -1 : 1); if (v < .05) this.ph = amorti(this.ph, Math.round(this.ph * 2) / 2, 4, dt); this.pas = Math.floor(this.ph * 2) !== Math.floor(av * 2) && v > .3 ? 1 : 0;
    for (let i = 0; i < 14; i++) { const q = J[OS[i]].quaternion; lireQ(at, i, ta, _b, 1); if (w > .001) { lireQ(a, i, this.ph * a.n, _a, 1); if (b) _a.slerp(lireQ(b, i, this.ph * b.n, _c, 1), k); _b.slerp(_a, w); } q.copy(_b); } J.mainD?.quaternion.identity(); J.mainG?.quaternion.identity();
    let y = lireP(at, ta, 1, 1), x = 0; if (w > 0) { const f = i => b ? lireP(a, this.ph * a.n, i, 1) * (1 - k) + lireP(b, this.ph * b.n, i, 1) * k : lireP(a, this.ph * a.n, i, 1); y = lerp(y, f(1), w); x = f(0) * w; } J.bassin.position.set(x, y, 0);
    if (this.saut >= 0 && GES.saut) { const g = GES.saut, f = lerp(.62, 1.15, clamp(this.saut)) / g.dt, e = this.e = amorti(this.e || 0, 1, 14, dt); for (let i = 0; i < 14; i++) J[OS[i]].quaternion.slerp(lireQ(g, i, f, _a, 0), e * .85); } else if (this.e > .01) { this.e = amorti(this.e, 0, 9, dt); const g = GES.saut; for (let i = 0; i < 14; i++) J[OS[i]].quaternion.slerp(lireQ(g, i, 1.25 / g.dt, _a, 0), this.e * .7); J.bassin.position.y -= .10 * this.e; }
    // hanches tournées vers le déplacement quand on se bat de côté
    if (Math.abs(this.dir) > .01) { J.bassin.quaternion.premultiply(_a.setFromAxisAngle(AY, this.dir)); J.torse.quaternion.premultiply(_a.setFromAxisAngle(AY, -this.dir * .5)); J.haut.quaternion.premultiply(_a.setFromAxisAngle(AY, -this.dir * .5)); }
    this.reg = amorti(this.reg, this.regV, 4, dt); J.haut.quaternion.premultiply(_a.setFromAxisAngle(AY, this.reg * .3)); J.tete.quaternion.premultiply(_a.setFromAxisAngle(AY, this.reg * .55)); J.bassin.quaternion.premultiply(_a.setFromAxisAngle(AZ, this.pen));
    this.pos.y = this.sol + this.haut; this.g.rotation.set(0, this.cap, 0); this.g.updateMatrixWorld(true); if (this.saut < 0 && this.haut < .05) this.pieds();
    // pose voulue : geste en cours, sinon garde, sinon port de l'arme
    let P, W, WJ; if (this.clip) { this.tc += dt * this.vit * this.lent; P = lireClip(this.clip, this.tc); W = 1; WJ = this.clip.mobile ? 1 - lisse(.2, 1.2, v) : 1; if (this.tc >= this.clip.T) { if (this.nom === 'mort') this.tc = this.clip.T - .001; else this.arreter(); } } else if (this.fond) { P = this.fond; W = 1; WJ = this.fond.lib ? 0 : 1; } else { const c = lisse(2.2, 4, v); P = this.wp > .5 ? this.gardeP : this.rep; W = 1; WJ = this.wp > .5 ? 1 - lisse(.05, .5, v) : 0; }
    this.tr = Math.min(1, (this.tr ?? 1) + dt / .16); const amo = this.clip ? 26 : 9; this.pose = this.pose ? melePose(this.pose, P, 1 - Math.exp(-amo * dt)) : P; if (this.clip && this.tc > .09) this.pose = P; this.w = amorti(this.w, W, 14, dt); this.wj = amorti(this.wj, WJ, this.clip ? 22 : 9, dt);
    const s0 = this.sol; appliquer(J, this.g, this.pose, this.w, this.wj * (this.saut < 0 ? 1 : 0), this.saut < 0 && this.haut < .05 ? (X, Z) => this.solY(X, Z) - s0 : null, this.ech); this.apres?.(dt); this.g.updateMatrixWorld(true); this.cape?.maj(dt); this.u.uFlash.value = amorti(this.u.uFlash.value, 0, 10, dt);
  }
  pieds() { const J = this.J, h = {}, e_ = this.ech; for (const n of ['D', 'G']) { _v.setFromMatrixPosition(J['pied' + n].matrixWorld); const e = clamp(this.solY(_v.x, _v.z) - this.sol, -.32, .32); this['p' + n] = amorti(this['p' + n] ?? e, e, 18, .016); h[n] = (_v.y - this.sol - .098 * e_ - this['p' + n]) / e_; } const m = Math.min(h.D, h.G), bas = Math.abs(this.v) < .3 || m < 0 ? -clamp(m, -.35, .30) : 0; J.bassin.position.y += bas; for (const n of ['D', 'G']) { const q = h[n] + bas; if (q < -.004) { const a = Math.acos(clamp(1 + q / .84, .3, 1)); J['jambe' + n].quaternion.premultiply(_a.setFromAxisAngle(AX, -a)); J['tibia' + n].quaternion.multiply(_a.setFromAxisAngle(AX, a * 2)); J['pied' + n].quaternion.premultiply(_a.setFromAxisAngle(AX, -a)); } } this.g.updateMatrixWorld(true); }
  // points de la lame dans le monde : k = 0 à la garde, 1 à la pointe
  lame(k, out) { return this.J.arme.localToWorld(out.set(0, 0, lerp(.16, this.L || 1.5, k))); }
}
// ---- cape : tissu simulé, accroché aux épaules, poussé par le vent
class Cape {
  constructor(scene, m, opt) {
    this.m = m; const o = this.o = { nx: 15, ny: 12, L: 1.36, r: .235, y: .335, dos: .235, arc: 1.02, dec: .16, ev: .46, ...(opt === true ? {} : opt) }, X = this.nx = o.nx, Y = this.ny = o.ny, n = X * Y; this.p = new Float32Array(n * 3); this.q = new Float32Array(n * 3); const g = this.g = new THREE.BufferGeometry(), I = [], W = new Float32Array(n * 2); for (let k = 0; k < n; k++) { W[k * 2] = k % X / (X - 1); W[k * 2 + 1] = 1 - (k / X | 0) / (Y - 1); } g.setAttribute('position', new THREE.BufferAttribute(this.p, 3)); g.setAttribute('normal', new THREE.BufferAttribute(new Float32Array(n * 3), 3)); g.setAttribute('uv', new THREE.BufferAttribute(W, 2)); for (let j = 0; j < Y - 1; j++) for (let i = 0; i < X - 1; i++) { const a = j * X + i; I.push(a, a + X, a + 1, a + 1, a + X, a + X + 1); } g.setIndex(I);
    this.me = new THREE.Mesh(g, matCorps(o.pal || 'vaelen', { cape: 1 })); this.me.frustumCulled = false; this.me.layers.enable(1); scene.add(this.me); this.v = new V3(); this.w = new V3(); this.acc = 0; this.poser(true);
  }
  ancre(i, v) { const t = (i / (this.nx - 1) - .5) * 2, o = this.o, a = t * o.arc + o.dec; return this.m.J.haut.localToWorld(v.set(Math.sin(a) * o.r * 1.12, o.y - Math.abs(t) * .035, -Math.cos(a) * o.r * .72 - .035 + (i % 2 ? .02 : -.02))); }
  poser(init) { const { nx: X, ny: Y, p, q, v, w } = this, h = this.o.L / (Y - 1); this.m.g.updateMatrixWorld(true); for (let j = 0; j < (init ? Y : 1); j++) for (let i = 0; i < X; i++) { const k = (j * X + i) * 3; this.ancre(i, v); if (j) { const t = (i / (X - 1) - .5) * 2; w.set(Math.sin(t * 1.25) * j * .03, 0, -Math.cos(t) * j * .024).applyAxisAngle(AY, this.m.cap); v.add(w); v.y -= j * h * .97; } p[k] = v.x; p[k + 1] = v.y; p[k + 2] = v.z; if (init) { q[k] = v.x; q[k + 1] = v.y; q[k + 2] = v.z; } } }
  maj(dt) { this.acc = Math.min(.05, this.acc + dt); this.ancre(4, this.v); const k = 12; if ((this.v.x - this.p[k]) ** 2 + (this.v.z - this.p[k + 2]) ** 2 > 4) this.poser(true); let n = 0; while (this.acc > .0082 && n++ < 3) { const h = Math.min(.0167, this.acc); this.acc -= h; this.avancer(h); } this.g.attributes.position.needsUpdate = true; this.g.computeVertexNormals(); }
  avancer(dt) {
    const { nx: X, ny: Y, p, q, v } = this, m = this.m, ha = this.o.L / (Y - 1), T = U.uT.value, f = Math.exp(-2.4 * dt), ve = lerp(1, 1.9, lisse(-10, 60, m.pos.x)), v0 = (1.1 + Math.sin(T * .7) * .7) * ve, N = X * Y, lim = .085;
    for (let k = X; k < N; k++) { const i = k * 3, x = p[i], y = p[i + 1], z = p[i + 2], n = (Math.sin(T * 2.7 + k * .4 + x) + Math.sin(T * 4.3 + k * .9)) * ve, a = clamp((x - q[i]) * f, -lim, lim), b = clamp((y - q[i + 1]) * f, -lim, lim), c = clamp((z - q[i + 2]) * f, -lim, lim); q[i] = x; q[i + 1] = y; q[i + 2] = z; p[i] = x + a + (v0 * .5 + n * .5) * dt * dt; p[i + 1] = y + b - 9.8 * dt * dt; p[i + 2] = z + c + (v0 * .3 + n * .45) * dt * dt; }
    this.poser(false); m.J.haut.getWorldPosition(v); const hx = v.x, hy = v.y, hz = v.z; m.J.bassin.getWorldPosition(v); const bx = v.x, by = v.y, bz = v.z, sol = m.sol + .03, co = Math.cos(m.cap), si = Math.sin(m.cap), rx = .25, rz = this.o.dos, dh = Math.max(.2, hy - by);
    const lie = (a, b, L, fixe) => { const dx = p[b] - p[a], dy = p[b + 1] - p[a + 1], dz = p[b + 2] - p[a + 2], l = Math.sqrt(dx * dx + dy * dy + dz * dz) || 1e-6, d = (l - L) / l; if (fixe) { p[b] -= dx * d; p[b + 1] -= dy * d; p[b + 2] -= dz * d; } else { const e = d * .5; p[a] += dx * e; p[a + 1] += dy * e; p[a + 2] += dz * e; p[b] -= dx * e; p[b + 1] -= dy * e; p[b + 2] -= dz * e; } };
    for (let it = 0; it < 3; it++) { for (let j = 0; j < Y; j++) { const la = (this.o.r * 2.35 + j / (Y - 1) * this.o.ev) / (X - 1); for (let i = 0; i < X; i++) { const k = (j * X + i) * 3; if (j) lie(k - X * 3, k, ha, j === 1); if (i && j) lie(k - 3, k, la); } }
      for (let i = X * 3; i < N * 3; i += 3) { const t = clamp((hy - p[i + 1]) / dh, 0, 1), cx = lerp(hx, bx, t), cz = lerp(hz, bz, t), dx = p[i] - cx, dz = p[i + 2] - cz; let lx = dx * co - dz * si, lz = dx * si + dz * co; if (lz > .03) { lz = lerp(lz, .03, .5); p[i] = cx + lx * co + lz * si; p[i + 2] = cz - lx * si + lz * co; } const ev = p[i + 1] < by ? 1 + (by - p[i + 1]) * .25 : 1, e = Math.hypot(lx / (rx * ev), lz / (rz * ev)); if (e < 1 && e > 1e-4) { lx /= e; lz /= e; p[i] = cx + lx * co + lz * si; p[i + 2] = cz - lx * si + lz * co; } if (p[i + 1] < sol) p[i + 1] = sol; const ht = hy + this.o.y - (i / 3 / X | 0) * .03; if (p[i + 1] > ht) p[i + 1] = ht; } }
  }
}
