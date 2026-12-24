// Ciels, fumées, vapeur, brume, flammes, rais de lumière, spores et cendres.
import { THREE, U, MONDE, X_, Z_, alea, semer, lerp, matiere, TACTILE } from './base.js';
import { solTerrain, FAILLE, PUITS, PUITS2, FEUX, CYANS, CITADELLE, LAGUNE, CAP, HYDRE } from './terrain.js';
import { FUMEES } from './batir.js';

export function creerCiel(scene) {
  const g = new THREE.SphereGeometry(1, 48, 24), m = new THREE.Mesh(g, matiere(`varying vec3 vD;void main(){vD=position;vec4 p=projectionMatrix*mat4(mat3(viewMatrix))*vec4(position*900.,1.);gl_Position=p.xyww;}`, `
varying vec3 vD;
float ha(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}float vn(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(ha(i),ha(i+vec2(1.,0.)),f.x),mix(ha(i+vec2(0.,1.)),ha(i+1.),f.x),f.y);}float fb(vec2 p){float s=0.,a=.52;for(int i=0;i<5;i++){s+=a*vn(p);p=mat2(1.6,1.2,-1.2,1.6)*p;a*=.5;}return s;}
void main(){vec3 d=normalize(vD);float y=max(d.y,0.);float n0=fb(d.xy*2.4+d.zz*1.3);float b=uBi.z;vec3 c=cielBas(d,b);
vec2 u=d.xz/(y+.20);float t=uT*.012;vec2 w=vec2(fb(u*1.1+t),fb(u*1.1+7.3-t));float a=fb(u*1.25+w*.9+vec2(t,0.)),e=fb(u*3.1+w*1.6-vec2(t*2.,t));float nu=a*.68+e*.32,h=smoothstep(.01,.20,d.y);
// nuages bas : dessous d'ardoise, ourlets clairs du côté du soleil, trouées
float q=max(0.,dot(d,uSB));vec3 c1=mix(vec3(.215,.265,.31),vec3(.60,.65,.69),smoothstep(.38,.66,nu));c1=mix(c1,vec3(.30,.35,.40),smoothstep(.62,.80,nu)*.6);c1+=vec3(.95,.86,.70)*(pow(q,20.)*1.2*smoothstep(.70,.42,nu)+pow(q,4.)*.22*nu);
vec3 c2=mix(vec3(.42,.33,.27),vec3(.155,.135,.14),smoothstep(.40,.66,nu));c2+=vec3(1.4,.72,.32)*(pow(q,20.)*1.1*smoothstep(.72,.42,nu)+pow(q,4.)*.18);
c=mix(c,mix(c1,c2,b),h*.92);gl_FragColor=vec4(c,1.);}`, {}, { side: THREE.BackSide, depthWrite: false })); m.frustumCulled = false; m.renderOrder = 5; scene.add(m);
}

const carre = (n, attrs) => { const g = new THREE.InstancedBufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute([-1, -1, 0, 1, -1, 0, 1, 1, 0, -1, 1, 0], 3)); g.setIndex([0, 1, 2, 0, 2, 3]); g.instanceCount = n; for (const k in attrs) g.setAttribute(k, new THREE.InstancedBufferAttribute(new Float32Array(attrs[k]), 4)); return g; };

// Fumées : a = lieu et taille, c = (genre, graine, durée, montée). Genres : 0 suie, 1 vapeur, 2 brume froide, 3 cheminée
export function creerFumees(scene) {
  semer(31); const A = [], C = [], f = (x, y, z, t, g, d, m) => { A.push(x, y, z, t); C.push(g, alea(0, 99), d, m); }, q = TACTILE ? .5 : 1;
  for (let i = 0; i < 90 * q; i++) { const k = alea(1.5, FAILLE.length - 2.2), j = k | 0, t = k - j, a = FAILLE[j], b = FAILLE[j + 1], w = lerp(a[2], b[2], t); f(lerp(a[0], b[0], t) + alea(-w, w) * .7, MONDE.LAVE + 1, lerp(a[1], b[1], t) + alea(-6, 6), alea(7, 13), 0, alea(14, 24), alea(26, 42)); }
  for (const [x, y, z, t = 7, h = 34] of FUMEES) for (let i = 0; i < 8; i++) f(x, y, z, t, 3, 16, h);
  for (const [P, n, y] of [[PUITS, 16, -10], [PUITS2, 6, 3], [LAGUNE, 20, 1.2], [{ ...HYDRE, a: 40, b: 40 }, 20, 1]]) for (let i = 0; i < n * q; i++) { const a = alea(0, 6.28), r = alea(0, .8); f(P.x + Math.cos(a) * P.a * r, y + alea(0, 2), P.z + Math.sin(a) * P.b * r, alea(7, 13), 2, alea(30, 50), 2.4); }
  for (let i = 0; i < 44 * q; i++) { const a = alea(0, 6.28), r = alea(96, 116); f(CITADELLE.x + Math.cos(a) * r, alea(0, 3), CITADELLE.z + Math.sin(a) * r, alea(9, 17), 1, alea(12, 20), 15); } // embruns au pied de l'île
  for (let i = 0; i < 34 * q; i++) { const a = alea(0, 6.28), r = alea(54, 70); f(CAP.x + Math.cos(a) * r, alea(0, 3), CAP.z + Math.sin(a) * r, alea(8, 15), 1, alea(12, 20), 13); }
  for (let i = 0; i < 26 * q; i++) { const x = alea(-760, -500), z = alea(-230, 0); f(x, solTerrain(x, z) + 2, z, alea(12, 22), 2, alea(40, 60), 3); }
  for (let i = 0; i < 40 * q; i++) { const x = alea(X_(60), X_(520)), z = alea(Z_(90), Z_(330)); f(x, solTerrain(x, z) + 2, z, alea(12, 22), 2, alea(40, 60), 3); }
  const g = carre(A.length / 4, { aA: A, aC: C }), m = new THREE.Mesh(g, matiere(`
attribute vec4 aA,aC;uniform float uT;varying vec2 vU;varying vec3 vP;varying vec4 vC;varying float vA,vS;
void main(){float t=fract(uT/aC.z+aC.y*.137);float s=aA.w*(aC.x>1.5&&aC.x<2.5?1.:.45+1.35*t);vec3 p=aA.xyz;float w=aC.x>2.5?1.:.35;p+=vec3((t*.75+t*t*.5)*aC.w*w+sin(aC.y+t*4.)*s*.25,aC.w*(aC.x>2.5?pow(t,.8):t),(sin(aC.y*3.)*.35+.15)*aC.w*t*w);
vec4 v=viewMatrix*vec4(p,1.);float a=aC.y+t*(fract(aC.y)-.5)*1.6;vec2 r=mat2(cos(a),sin(a),-sin(a),cos(a))*position.xy;v.xy+=r*s;vU=position.xy;vS=p.y+(viewMatrix[1][0]*r.x*0.+r.y)*s;vP=(p);vC=vec4(aC.x,aC.y,t,0.);vA=smoothstep(0.,.14,t)*smoothstep(1.,.5,t)*smoothstep(s*.6,s*2.2,-v.z);gl_Position=projectionMatrix*v;}`, `
varying vec2 vU;varying vec3 vP;varying vec4 vC;varying float vA,vS;
void main(){float r=length(vU);if(r>1.)discard;float n=texture2D(tF,vU*.16+vC.y*.31+vec2(0.,-vC.z*.12)).b*.6+texture2D(tF,vU*.42+vC.y*.7-vC.z*.2).b*.4;float a=smoothstep(1.,.15,r+(.5-n)*1.5)*vA;vec3 c;float g=vC.x;
if(g<.5){c=mix(vec3(.050,.036,.034),mix(vec3(.75,.24,.05),vec3(.30,.10,.62),violet(vP.z)),smoothstep(.55,.0,vC.z)*.7);a*=.34;}
else if(g<1.5){c=vec3(.50,.57,.62)*(.55+.6*n);a*=.26;}
else if(g<2.5){c=mix(vec3(.22,.27,.31),vec3(.50,.56,.60),n)+lueurs(vP,vec3(0.,1.,0.))*.09;a*=.20;}
else{c=mix(vec3(.17,.165,.165),vec3(.50,.49,.48),smoothstep(-.4,1.,vU.y*.7+n-.4));a=smoothstep(1.,.25,r+(.5-n)*1.0)*vA*.42;}
c*=mix(vec3(1.),vec3(.42,.33,.27),grotte(vP));if(g>.5&&g<2.5)a*=smoothstep(0.,5.,vS-.1);if(a<.004)discard;gl_FragColor=vec4(brume(c,vP,g>2.5?.35:.6),a);}`, {}, { transparent: true, depthWrite: false })); m.frustumCulled = false; m.renderOrder = 10; m.userData.sansOmbre = 1; scene.add(m);
}

export function creerFlammes(scene) {
  const A = [], C = []; for (const [L, k] of [[FEUX, 0], [CYANS, 1]]) for (const q of L) { if (q.length !== 4 || q[3] !== 1) continue; for (let i = 0; i < 2; i++) { A.push(q[0], q[1] - .42, q[2], i ? .62 : .80); C.push(k, alea(0, 50), i, 0); } }
  const m = new THREE.Mesh(carre(A.length / 4, { aA: A, aC: C }), matiere(`
attribute vec4 aA,aC;varying vec2 vU;varying vec4 vC;varying vec3 vP;uniform vec3 uCam;void main(){vec3 d=normalize(vec3(uCam.x-aA.x,0.,uCam.z-aA.z)),s=vec3(d.z,0.,-d.x);vec3 p=aA.xyz+s*position.x*aA.w+vec3(0.,1.,0.)*(position.y+.72)*aA.w*1.55+d*aC.z*.12;vU=position.xy*vec2(1.,.5)+vec2(0.,.5);vC=aC;vP=p;gl_Position=projectionMatrix*viewMatrix*vec4(p,1.);}`, `
varying vec2 vU;varying vec4 vC;varying vec3 vP;void main(){float t=uT*.85+vC.y;float n=texture2D(tF,vec2(vU.x*.22+vC.y,vU.y*.20-t*.42)).b,n2=texture2D(tF,vec2(vU.x*.5+vC.y*2.,vU.y*.34-t*.75)).b;float w=(n-.5)*1.5*vU.y+(n2-.5)*.7*vU.y;float x=abs(vU.x+w);float e=max(.02,1.-vU.y)*(.35+.95*smoothstep(0.,.22,vU.y))*.72;float f=smoothstep(e,e*.15,x+(.55-n2)*.35*vU.y)*smoothstep(0.,.06,vU.y)*smoothstep(.98,.85,vU.y);if(f<.01)discard;
vec3 c=mix(mix(vec3(3.2,.42,.04),vec3(6.,2.6,.65),f*smoothstep(.95,.1,vU.y)),mix(vec3(.02,.55,1.7),vec3(.9,3.2,4.),f*smoothstep(.95,.1,vU.y)),vC.x);gl_FragColor=vec4(brume(c,vP,.5)*f*.75,1.);}`, {}, { transparent: true, depthWrite: false, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneFactor })); m.frustumCulled = false; m.renderOrder = 12; m.userData.sansOmbre = 1; scene.add(m);
}

// Un seul nuage de points qui suit la caméra : neige sur Nivharden, pollen et brume sur l'herbe, cendres et braises sur les mines et la Cicatrice.
export function creerPoussieres(scene) {
  const n = TACTILE ? 2200 : 4600, P = new Float32Array(n * 3), S = new Float32Array(n); semer(3); for (let i = 0; i < n; i++) { P[i * 3] = alea(0, 44); P[i * 3 + 1] = alea(0, 24); P[i * 3 + 2] = alea(0, 44); S[i] = alea(); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(P, 3)); g.setAttribute('aS', new THREE.BufferAttribute(S, 1)); const u = { uH: { value: 900 } };
  const m = new THREE.Points(g, matiere(`
attribute float aS;uniform float uT,uH;uniform vec3 uCam;varying float vK,vS,vA;uniform sampler2D tG1,tG2;vec3 bio(vec3 p){vec2 u=clamp((p.xz-vec2(${MONDE.x0}.,${MONDE.z0}.))/vec2(${MONDE.L}.,${MONDE.H}.),vec2(.002),vec2(.998));vec4 b=texture2D(tG2,u);return vec3(texture2D(tG1,u).a,b.a,b.g);}float morte(vec3 b){return clamp(1.-b.x-b.y-b.z,0.,1.);}void main(){vec3 T=vec3(44.,24.,44.);vec3 o=position;float s2=fract(aS*7.31),s3=fract(aS*13.7);
vec3 br=o+vec3(uT*(.5+aS*.8)+sin(uT*.9+aS*40.)*.8,uT*(.5+aS*1.6),uT*.3+cos(uT*.7+aS*60.)*.8),ce=o+vec3(uT*(.9+aS*.7)+sin(uT*.6+aS*50.)*.9,-uT*(.35+aS*.5),uT*.4+cos(uT*.5+aS*70.)*.7),sp=o+vec3(sin(uT*.21+aS*50.)*2.,uT*(.05+aS*.12)+sin(uT*.4+aS*20.)*.4,cos(uT*.17+aS*70.)*2.),nei=o+vec3(uT*(1.5+aS*.9)+sin(uT*.8+aS*50.)*.7,-uT*(1.1+aS*1.1),uT*.6+cos(uT*.7+aS*70.)*.6);
vec3 c=uCam-T*.5;vec3 q=c+mod(nei-c,T);vec3 B=bio(q);float mo=morte(B);float so=fract(aS*3.77);vec3 p=q;float ici=B.x;vK=3.;if(so>B.x+.02){p=c+mod((s2>.5?ce:s2>.25?br:sp)-c,T);vK=s2>.5?1.:s2>.25?0.:2.;ici=s2>.5?(B.z+mo)*.9:s2>.25?mo*.8+B.z*.35:B.y*.8;}
vec4 v=viewMatrix*vec4(p,1.);vS=aS;vA=ici*smoothstep(22.,13.,length(p-uCam))*smoothstep(.5,1.8,-v.z);if(vK<.5||vK>1.5&&vK<2.5)vA*=.4+.6*sin(uT*(1.+aS*3.)+aS*90.);gl_Position=projectionMatrix*v;gl_PointSize=vA<=0.?0.:clamp((vK<.5?.020+.03*aS*aS:vK<1.5?.022+.03*aS:vK<2.5?.014+.02*aS*aS:.026+.03*aS)*uH/-v.z,1.2,14.);}`, `
varying float vK,vS,vA;void main(){float r=length(gl_PointCoord-.5)*2.;float a=smoothstep(1.,.2,r)*max(vA,0.);if(a<.01)discard;vec3 c=vK<.5?vec3(5.,1.25,.18):vK<1.5?vec3(.13,.095,.08):vK<2.5?vec3(.42,.42,.22):vec3(.86,.92,1.);float o=vK>.5&&vK<1.5?.6:vK>2.5?.75:0.;gl_FragColor=vec4(c*a*(o>0.?o:.8),a*o);}`, u, { transparent: true, depthWrite: false, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor })); m.frustumCulled = false; m.renderOrder = 14; m.userData.sansOmbre = 1; scene.add(m); return u;
}
// Pluie couchée par le vent et embruns, seulement là où la pierre est trempée : la Citadelle, sa chaussée, son cap.
export function creerPluie(scene) {
  const n = TACTILE ? 700 : 2600, P = new Float32Array(n * 6), S = new Float32Array(n * 4); semer(8); for (let i = 0; i < n; i++) { const a = [alea(0, 30), alea(0, 18), alea(0, 30)], s = alea(); P.set([...a, ...a], i * 6); S.set([s, 0, s, 1], i * 4); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(P, 3)); g.setAttribute('aS', new THREE.BufferAttribute(S, 2)); const m = new THREE.LineSegments(g, matiere(`attribute vec2 aS;uniform float uT;uniform vec3 uCam;varying float vA;varying vec3 vP;
float tr(vec3 P){vec2 d=P.xz-vec2(257.4,-121.3);float t=clamp(dot(d,vec2(.985,-.174))/290.,0.,1.);return max(smoothstep(135.,95.,length(d)),max(smoothstep(90.,55.,length(P.xz-vec2(543.,-171.7))),smoothstep(40.,16.,length(d-vec2(.985,-.174)*290.*t))*step(.2,t)));}
void main(){vec3 T=vec3(30.,18.,30.),v=vec3(-6.5,-19.-5.*aS.x,3.),c=uCam-T*.5,q=c+mod(position+v*uT*(.9+.2*aS.x)-c,T);vA=tr(q)*(.35+.65*aS.x)*smoothstep(15.,8.,length(q-uCam))*smoothstep(1.,3.,length(q-uCam));q-=normalize(v)*aS.y*(.32+.3*aS.x);vP=q;gl_Position=projectionMatrix*viewMatrix*vec4(q,1.);}`, 'varying float vA;varying vec3 vP;void main(){if(vA<.02)discard;gl_FragColor=vec4((vec3(.42,.52,.60)+lueurs(vP,vec3(0.,1.,0.))*.6)*vA*.34,1.);}', {}, { transparent: true, depthWrite: false, blending: THREE.AdditiveBlending })); m.frustumCulled = false; m.renderOrder = 14; m.userData.sansOmbre = 1; scene.add(m);
}
