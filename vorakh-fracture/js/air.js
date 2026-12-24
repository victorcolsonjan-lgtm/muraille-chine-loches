// Ciel, fumées, vapeur, flammes, braises et neige.
import { THREE, U, MONDE, alea, semer, lerp, matiere, TACTILE } from './base.js';
import { solTerrain, faille, gouffre, riviere, FEUX, FROIDS } from './terrain.js';

export function creerCiel(scene) {
  const g = new THREE.SphereGeometry(1, 48, 24), m = new THREE.Mesh(g, matiere(`varying vec3 vD;void main(){vD=position;vec4 p=projectionMatrix*mat4(mat3(viewMatrix))*vec4(position*900.,1.);gl_Position=p.xyww;}`, `
varying vec3 vD;
float ha(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}float vn(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(ha(i),ha(i+vec2(1.,0.)),f.x),mix(ha(i+vec2(0.,1.)),ha(i+1.),f.x),f.y);}float fb(vec2 p){float s=0.,a=.52;for(int i=0;i<5;i++){s+=a*vn(p);p=mat2(1.6,1.2,-1.2,1.6)*p;a*=.5;}return s;}
void main(){vec3 d=normalize(vD);float y=max(d.y,0.);float n0=fb(d.xy*2.4+d.zz*1.3);float b=smoothstep(-75.,75.,uCam.x+d.x*120.+(n0-.5)*60.);vec3 c=cielBas(d,b);
vec2 u=d.xz/(y+.20);float t=uT*.012;vec2 w=vec2(fb(u*1.1+t),fb(u*1.1+7.3-t));float a=fb(u*1.25+w*.9+vec2(t,0.)),e=fb(u*3.1+w*1.6-vec2(t*2.,t));float nu=a*.68+e*.32;
float s=max(0.,dot(d,uSun)),h=smoothstep(.02,.22,d.y);
// fumée rougeoyante par-dessous, ou nuages froids ourlés de lumière
float k=smoothstep(.40,.62,nu);vec3 c1=mix(vec3(.30,.085,.032),vec3(.035,.024,.025),k);c1+=vec3(.75,.21,.045)*smoothstep(.56,.40,nu)*exp(-y*3.2)*.55+vec3(1.1,.45,.15)*pow(s,10.)*smoothstep(.62,.42,nu);
vec3 c2=mix(vec3(.20,.33,.52),vec3(.56,.65,.75),smoothstep(.38,.60,nu));c2=mix(c2,vec3(.33,.41,.52),smoothstep(.58,.74,nu)*.8);c2+=vec3(.9,.9,.85)*(pow(s,40.)*1.4*smoothstep(.70,.45,nu)+pow(s,6.)*.18*smoothstep(.3,.6,nu));
c=mix(c,mix(c1,c2,b),h*.88);
// la couture du ciel : les deux masses se heurtent et s'éclairent
float co=exp(-pow((b-.5)*5.,2.))*smoothstep(.0,.5,y);c+=vec3(.42,.20,.30)*co*smoothstep(.45,.62,e)*.35;gl_FragColor=vec4(c,1.);}`, {}, { side: THREE.BackSide, depthWrite: false })); m.frustumCulled = false; m.renderOrder = 5; scene.add(m);
}

const carre = (n, attrs) => { const g = new THREE.InstancedBufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute([-1, -1, 0, 1, -1, 0, 1, 1, 0, -1, 1, 0], 3)); g.setIndex([0, 1, 2, 0, 2, 3]); g.instanceCount = n; for (const k in attrs) g.setAttribute(k, new THREE.InstancedBufferAttribute(new Float32Array(attrs[k]), 4)); return g; };

// Fumées : a = lieu et taille, c = (genre, graine, durée, montée). Genres : 0 suie, 1 vapeur, 2 brume bleue, 3 panache du volcan
export function creerFumees(scene) {
  semer(31); const A = [], C = [], f = (x, y, z, t, g, d, m) => { A.push(x, y, z, t); C.push(g, alea(0, 99), d, m); }, q = TACTILE ? .55 : 1;
  const pan = (x, y, z, n, e) => { for (let i = 0; i < n; i++) f(x, y, z, 42 * e, 3, 60, 230 * e); }; pan(-120, 205, -455, 22, 1.1); pan(-395, 108, -330, 12, .6); pan(-330, 125, 250, 10, .6);
  for (let i = 0; i < 40 * q; i++) { const z = alea(-60, 45); f(faille(z) + alea(-3, 5), MONDE.LAVE + .5, z, alea(3.5, 7), 1, alea(9, 15), alea(9, 17)); }
  for (let i = 0; i < 10 * q; i++) f(faille(-31) - 8 + alea(-1, 1), MONDE.LAVE + 1, -31 + alea(-3, 3), 3.5, 1, 7, 10);
  for (let i = 0; i < 20 * q; i++) { const x = alea(-190, -20), z = alea(-130, -34); f(x, MONDE.LAVE + 1, z, alea(6, 13), 0, alea(16, 26), alea(14, 30)); }
  for (let i = 0; i < 8 * q; i++) { const z = alea(-30, 24); f(riviere(z), MONDE.LAVE, z, alea(3, 6), 0, alea(10, 15), alea(9, 14)); }
  for (let i = 0; i < 34 * q; i++) { const z = alea(-90, 70); f(gouffre(z) + alea(-7, 7), alea(-26, -2), z, alea(9, 17), 2, alea(30, 50), 4); }
  for (let i = 0; i < 16 * q; i++) f(alea(30, 175), alea(4, 26), alea(30, 60) * (alea() < .5 ? 1 : -1), alea(14, 24), 2, alea(40, 60), 3);
  const g = carre(A.length / 4, { aA: A, aC: C }), m = new THREE.Mesh(g, matiere(`
attribute vec4 aA,aC;uniform float uT;varying vec2 vU;varying vec3 vP;varying vec4 vC;varying float vA;
void main(){float t=fract(uT/aC.z+aC.y*.137);float s=aA.w*(aC.x>1.5&&aC.x<2.5?1.:.45+1.35*t);vec3 p=aA.xyz;float w=aC.x>2.5?1.:.35;p+=vec3((t*.75+t*t*.5)*aC.w*w+sin(aC.y+t*4.)*s*.25,aC.w*(aC.x>2.5?pow(t,.8):t),(sin(aC.y*3.)*.35+.15)*aC.w*t*w);
vec4 v=viewMatrix*vec4(p,1.);float a=aC.y+t*(fract(aC.y)-.5)*1.6;vec2 r=mat2(cos(a),sin(a),-sin(a),cos(a))*position.xy;v.xy+=r*s;vU=position.xy;vP=(p);vC=vec4(aC.x,aC.y,t,0.);vA=smoothstep(0.,.14,t)*smoothstep(1.,.5,t)*smoothstep(s*.6,s*2.2,-v.z);gl_Position=projectionMatrix*v;}`, `
varying vec2 vU;varying vec3 vP;varying vec4 vC;varying float vA;
void main(){float r=length(vU);if(r>1.)discard;float n=texture2D(tF,vU*.16+vC.y*.31+vec2(0.,-vC.z*.12)).b*.6+texture2D(tF,vU*.42+vC.y*.7-vC.z*.2).b*.4;float a=smoothstep(1.,.15,r+(.5-n)*1.5)*vA;vec3 c;float g=vC.x;
if(g<.5){c=mix(vec3(.050,.036,.034),vec3(.75,.17,.03),smoothstep(.45,.0,vC.z)*.55);a*=.34;}
else if(g<1.5){float b=smoothstep(-8.,8.,vP.x-cou(vP.z));c=mix(vec3(.62,.30,.17),vec3(.62,.74,.84),b)*(.45+.6*n)+vec3(1.1,.24,.03)*smoothstep(.35,0.,vC.z)*(1.-b*.7);a*=.36;}
else if(g<2.5){c=mix(vec3(.30,.44,.58),vec3(.62,.72,.82),n);a*=.30;}
else{c=mix(vec3(.034,.026,.028),vec3(.20,.10,.075),smoothstep(-.2,1.,vU.y+n-.5));c+=vec3(1.9,.40,.06)*pow(max(0.,1.-vC.z*2.6),2.)*smoothstep(.65,.40,n);a=smoothstep(1.,.35,r+(.5-n)*1.3)*vA*.80;}
if(a<.004)discard;gl_FragColor=vec4(brume(c,vP,g>2.5?.35:.6),a);}`, {}, { transparent: true, depthWrite: false })); m.frustumCulled = false; m.renderOrder = 10; m.userData.sansOmbre = 1; scene.add(m);
}

export function creerFlammes(scene) {
  const A = [], C = []; for (const [L, k] of [[FEUX, 0], [FROIDS, 1]]) for (const q of L) { if (k && q[3] !== 1) continue; for (let i = 0; i < 2; i++) { A.push(q[0], q[1] - .42, q[2], i ? .62 : .80); C.push(k, alea(0, 50), i, 0); } }
  const m = new THREE.Mesh(carre(A.length / 4, { aA: A, aC: C }), matiere(`
attribute vec4 aA,aC;varying vec2 vU;varying vec4 vC;varying vec3 vP;uniform vec3 uCam;void main(){vec3 d=normalize(vec3(uCam.x-aA.x,0.,uCam.z-aA.z)),s=vec3(d.z,0.,-d.x);vec3 p=aA.xyz+s*position.x*aA.w+vec3(0.,1.,0.)*(position.y+.72)*aA.w*1.55+d*aC.z*.12;vU=position.xy*vec2(1.,.5)+vec2(0.,.5);vC=aC;vP=p;gl_Position=projectionMatrix*viewMatrix*vec4(p,1.);}`, `
varying vec2 vU;varying vec4 vC;varying vec3 vP;void main(){float t=uT*.85+vC.y;float n=texture2D(tF,vec2(vU.x*.22+vC.y,vU.y*.20-t*.42)).b,n2=texture2D(tF,vec2(vU.x*.5+vC.y*2.,vU.y*.34-t*.75)).b;float w=(n-.5)*1.5*vU.y+(n2-.5)*.7*vU.y;float x=abs(vU.x+w);float e=max(.02,1.-vU.y)*(.35+.95*smoothstep(0.,.22,vU.y))*.72;float f=smoothstep(e,e*.15,x+(.55-n2)*.35*vU.y)*smoothstep(0.,.06,vU.y)*smoothstep(.98,.85,vU.y);if(f<.01)discard;
vec3 c=mix(mix(vec3(3.2,.42,.04),vec3(6.,2.6,.65),f*smoothstep(.95,.1,vU.y)),mix(vec3(.02,.55,1.7),vec3(.9,3.2,4.),f*smoothstep(.95,.1,vU.y)),vC.x);gl_FragColor=vec4(brume(c,vP,.5)*f*.75,1.);}`, {}, { transparent: true, depthWrite: false, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneFactor })); m.frustumCulled = false; m.renderOrder = 12; m.userData.sansOmbre = 1; scene.add(m);
}

// Braises et flocons : un seul nuage de points qui suit la caméra et change de nature à la frontière.
export function creerPoussieres(scene) {
  const n = TACTILE ? 2600 : 5200, P = new Float32Array(n * 3), S = new Float32Array(n); semer(3); for (let i = 0; i < n; i++) { P[i * 3] = alea(0, 48); P[i * 3 + 1] = alea(0, 26); P[i * 3 + 2] = alea(0, 48); S[i] = alea(); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(P, 3)); g.setAttribute('aS', new THREE.BufferAttribute(S, 1)); const u = { uH: { value: 900 } };
  const m = new THREE.Points(g, matiere(`
attribute float aS;uniform float uT,uH;uniform vec3 uCam;varying float vB,vS,vA;void main(){vec3 T=vec3(48.,26.,48.);vec3 o=position;float b0=smoothstep(-10.,10.,uCam.x+(o.x-24.));
vec3 a=o+vec3(uT*(.5+aS*.8)+sin(uT*.9+aS*40.)*.8,uT*(.5+aS*1.6),uT*.3+cos(uT*.7+aS*60.)*.8),b=o+vec3(uT*(2.6+aS)+sin(uT*.8+aS*50.)*.6,-uT*(1.3+aS*1.1),uT*(1.0+aS*.6)+cos(uT*.6+aS*70.)*.5);
vec3 c=uCam-T*.5;vec3 pa=c+mod(a-c,T),pb=c+mod(b-c,T);float w=step(.5,fract(aS*7.31));vec3 p=w>.5?pa:pb;float x=p.x+sin(p.z*.3)*3.;vB=1.-w;float ici=w>.5?smoothstep(6.,-14.,x):smoothstep(-5.,16.,x);if(w>.5)ici*=step(fract(aS*13.7),.42);
vec4 v=viewMatrix*vec4(p,1.);vS=aS;vA=ici*smoothstep(24.,15.,length(p-uCam))*smoothstep(.4,1.6,-v.z);if(w>.5)vA*=.45+.55*sin(uT*(2.+aS*4.)+aS*90.);gl_Position=projectionMatrix*v;gl_PointSize=vA<=0.?0.:clamp((w>.5?.022+.03*aS*aS:.026+.03*aS)*uH/-v.z,1.2,16.);}`, `
varying float vB,vS,vA;void main(){float r=length(gl_PointCoord-.5)*2.;float a=smoothstep(1.,.2,r)*vA;if(a<.01)discard;vec3 c=mix(vec3(5.,1.25,.18),vec3(.95,1.02,1.1),vB);gl_FragColor=vec4(c*a*mix(1.,.75,vB),a*vB*.75);}`, u, { transparent: true, depthWrite: false, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor })); m.frustumCulled = false; m.renderOrder = 14; m.userData.sansOmbre = 1; scene.add(m); return u;
}
