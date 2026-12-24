// Ciels, fumées, vapeur, brume, flammes, rais de lumière, spores et cendres.
import { THREE, U, MONDE, SOLEILS, alea, semer, lerp, matiere, TACTILE } from './base.js';
import { solTerrain, faille, PUITS, FEUX, CYANS } from './terrain.js';
import { FUMEES } from './batir.js';

export function creerCiel(scene) {
  const g = new THREE.SphereGeometry(1, 48, 24), m = new THREE.Mesh(g, matiere(`varying vec3 vD;void main(){vD=position;vec4 p=projectionMatrix*mat4(mat3(viewMatrix))*vec4(position*900.,1.);gl_Position=p.xyww;}`, `
varying vec3 vD;
float ha(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}float vn(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(ha(i),ha(i+vec2(1.,0.)),f.x),mix(ha(i+vec2(0.,1.)),ha(i+1.),f.x),f.y);}float fb(vec2 p){float s=0.,a=.52;for(int i=0;i<5;i++){s+=a*vn(p);p=mat2(1.6,1.2,-1.2,1.6)*p;a*=.5;}return s;}
void main(){vec3 d=normalize(vD);float y=max(d.y,0.);float n0=fb(d.xy*2.4+d.zz*1.3);float b=smoothstep(-80.,80.,uCam.x+d.x*120.+(n0-.5)*70.);vec3 c=cielBas(d,b);
vec2 u=d.xz/(y+.20);float t=uT*.012;vec2 w=vec2(fb(u*1.1+t),fb(u*1.1+7.3-t));float a=fb(u*1.25+w*.9+vec2(t,0.)),e=fb(u*3.1+w*1.6-vec2(t*2.,t));float nu=a*.68+e*.32,h=smoothstep(.01,.20,d.y);
// orage : masses d'encre ourlées de gris bleu, déchirure claire au-dessus de la mer
float s=max(0.,dot(d,uSA));vec3 c1=mix(vec3(.030,.055,.082),vec3(.22,.32,.39),smoothstep(.40,.66,nu));c1=mix(c1,vec3(.045,.075,.105),smoothstep(.62,.78,nu)*.8);c1+=vec3(.55,.75,.85)*(pow(s,18.)*.9*smoothstep(.68,.44,nu)+pow(s,4.)*.10*nu);float ec=pow(max(0.,sin(uT*.37)*sin(uT*.113+1.)),60.)*step(.3,fract(sin(floor(uT*14.))*91.7));c1+=vec3(.7,.85,1.1)*ec*smoothstep(.3,.7,nu)*.9;
// couchant : poussière dorée, fumées brunes d'usine
float q=max(0.,dot(d,uSB));vec3 c2=mix(vec3(.52,.30,.185),vec3(.17,.105,.085),smoothstep(.42,.66,nu));c2+=vec3(1.5,.80,.34)*(pow(q,22.)*1.3*smoothstep(.72,.42,nu)+pow(q,4.)*.22);c2=mix(c2,vec3(.70,.38,.22),exp(-y*7.)*.6);
c=mix(c,mix(c1,c2,b),h*.92);gl_FragColor=vec4(c,1.);}`, {}, { side: THREE.BackSide, depthWrite: false })); m.frustumCulled = false; m.renderOrder = 5; scene.add(m);
  // rais de lumière sous les trous de la voûte et à la bouche de la mer
  const P = [], D = [], I = []; semer(4); for (const [x, z, r, n] of [[-150, 4, 7, 6], [-96, 20, 5, 5], [-206, -34, 7, 5], [-122, 30, 6, 5], [-124, -62, 30, 9]]) for (let i = 0; i < n; i++) { const a = alea(0, 3.14), dx = Math.cos(a) * r * .5, dz = Math.sin(a) * r * .5, ox = alea(-r, r) * .5, oz = alea(-r, r) * .5, y0 = 52, y1 = -1, k = (y0 - y1) / SOLEILS[0].y, b = P.length / 3; for (const [u, v] of [[-1, 0], [1, 0], [1, 1], [-1, 1]]) { const e = 1 + v * .5, h = 48; P.push(x + ox + dx * u * e - SOLEILS[0].x * k * (v - .15), y0 - (y0 - y1) * v, z + oz + dz * u * e - SOLEILS[0].z * k * (v - .15)); D.push(u, v, alea(0, 9), 0); } I.push(b, b + 1, b + 2, b, b + 2, b + 3); }
  const f = new THREE.BufferGeometry(); f.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); f.setAttribute('aD', new THREE.Float32BufferAttribute(D, 4)); f.setIndex(I); const r = new THREE.Mesh(f, matiere(`attribute vec4 aD;varying vec3 vP;varying vec4 vD;void main(){vP=position;vD=aD;gl_Position=projectionMatrix*viewMatrix*vec4(position,1.);}`, `varying vec3 vP;varying vec4 vD;void main(){float n=.5+.3*sin(vD.x*4.+vD.z*7.+uT*.05)+.2*sin(vD.x*9.3+vD.z*3.-uT*.08),n2=.6;float a=smoothstep(1.,.0,abs(vD.x))*smoothstep(.15,1.,n)*(.4+n2)*smoothstep(1.,.55,vD.y)*smoothstep(0.,.1,vD.y)*smoothstep(4.,22.,length(vP-uCam));gl_FragColor=vec4(vec3(.24,.42,.50)*a*.13,1.);}`, {}, { transparent: true, depthWrite: false, side: THREE.DoubleSide, blending: THREE.AdditiveBlending })); r.frustumCulled = false; r.renderOrder = 11; r.userData.sansOmbre = 1; scene.add(r);
}

const carre = (n, attrs) => { const g = new THREE.InstancedBufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute([-1, -1, 0, 1, -1, 0, 1, 1, 0, -1, 1, 0], 3)); g.setIndex([0, 1, 2, 0, 2, 3]); g.instanceCount = n; for (const k in attrs) g.setAttribute(k, new THREE.InstancedBufferAttribute(new Float32Array(attrs[k]), 4)); return g; };

// Fumées : a = lieu et taille, c = (genre, graine, durée, montée). Genres : 0 suie, 1 vapeur, 2 brume froide, 3 cheminée
export function creerFumees(scene) {
  semer(31); const A = [], C = [], f = (x, y, z, t, g, d, m) => { A.push(x, y, z, t); C.push(g, alea(0, 99), d, m); }, q = TACTILE ? .55 : 1;
  for (let i = 0; i < 26 * q; i++) { const z = alea(-80, 80); f(faille(z) + alea(-9, 9), MONDE.LAVE + 1, z, alea(6, 11), 0, alea(12, 20), alea(22, 36)); }
  for (let i = 0; i < 34 * q; i++) f(faille(-31) + alea(-13, -5), MONDE.LAVE + alea(0, 3), -31 + alea(-6, 6), alea(5, 10), 1, alea(9, 15), alea(26, 48)); // l'eau rencontre la lave
  for (let i = 0; i < 26 * q; i++) { const a = alea(0, 6.28), r = alea(4, 30); f(PUITS.x + Math.cos(a) * r, MONDE.LAVE + 1, PUITS.z + Math.sin(a) * r, alea(7, 13), 0, alea(14, 22), alea(24, 44)); }
  for (const [x, y, z] of FUMEES) for (let i = 0; i < 9; i++) f(x, y, z, 7, 3, 16, 34);
  for (let i = 0; i < 60 * q; i++) f(alea(-186, -74), alea(.4, 2.4), alea(-80, 42), alea(8, 17), 2, alea(30, 50), 2.2); for (let i = 0; i < 16 * q; i++) f(alea(-188, -72), alea(1.6, 3.4), alea(47, 54), alea(3, 6), 2, alea(24, 40), 1.4); for (let i = 0; i < 26 * q; i++) f(alea(-200, -50), alea(8, 26), alea(-70, 60), alea(14, 26), 2, alea(40, 60), 3); for (let i = 0; i < 12; i++) f(alea(-148, -98), alea(1, 5), alea(-104, -88), alea(5, 9), 1, alea(5, 8), 7); // embruns
  const g = carre(A.length / 4, { aA: A, aC: C }), m = new THREE.Mesh(g, matiere(`
attribute vec4 aA,aC;uniform float uT;varying vec2 vU;varying vec3 vP;varying vec4 vC;varying float vA,vS;
void main(){float t=fract(uT/aC.z+aC.y*.137);float s=aA.w*(aC.x>1.5&&aC.x<2.5?1.:.45+1.35*t);vec3 p=aA.xyz;float w=aC.x>2.5?1.:.35;p+=vec3((t*.75+t*t*.5)*aC.w*w+sin(aC.y+t*4.)*s*.25,aC.w*(aC.x>2.5?pow(t,.8):t),(sin(aC.y*3.)*.35+.15)*aC.w*t*w);
vec4 v=viewMatrix*vec4(p,1.);float a=aC.y+t*(fract(aC.y)-.5)*1.6;vec2 r=mat2(cos(a),sin(a),-sin(a),cos(a))*position.xy;v.xy+=r*s;vU=position.xy;vS=p.y+(viewMatrix[1][0]*r.x*0.+r.y)*s;vP=(p);vC=vec4(aC.x,aC.y,t,0.);vA=smoothstep(0.,.14,t)*smoothstep(1.,.5,t)*smoothstep(s*.6,s*2.2,-v.z);gl_Position=projectionMatrix*v;}`, `
varying vec2 vU;varying vec3 vP;varying vec4 vC;varying float vA,vS;
void main(){float r=length(vU);if(r>1.)discard;float n=texture2D(tF,vU*.16+vC.y*.31+vec2(0.,-vC.z*.12)).b*.6+texture2D(tF,vU*.42+vC.y*.7-vC.z*.2).b*.4;float a=smoothstep(1.,.15,r+(.5-n)*1.5)*vA;vec3 c;float g=vC.x;
if(g<.5){c=mix(vec3(.050,.036,.034),vec3(.75,.17,.03),smoothstep(.45,.0,vC.z)*.55);a*=.34;}
else if(g<1.5){float b=smoothstep(-60.,-20.,vP.x);c=mix(vec3(.24,.34,.40),vec3(.60,.50,.45),b)*(.45+.6*n)+vec3(1.3,.30,.04)*smoothstep(4.,-30.,vP.y)*b;a*=.40;}
else if(g<2.5){c=mix(vec3(.040,.095,.12),vec3(.16,.27,.32),n)*(.35+.9*jour(vP))+lueurs(vP,vec3(0.,1.,0.))*.09;a*=.26;}
else{c=mix(vec3(.050,.034,.030),vec3(.30,.18,.12),smoothstep(-.2,1.,vU.y+n-.5));a=smoothstep(1.,.35,r+(.5-n)*1.3)*vA*.55;}
a*=smoothstep(0.,5.,vS+(vP.x>-17.?34.:-.1));if(a<.004)discard;gl_FragColor=vec4(brume(c,vP,g>2.5?.35:.6),a);}`, {}, { transparent: true, depthWrite: false })); m.frustumCulled = false; m.renderOrder = 10; m.userData.sansOmbre = 1; scene.add(m);
}

export function creerFlammes(scene) {
  const A = [], C = []; for (const [L, k] of [[FEUX, 0], [CYANS, 1]]) for (const q of L) { if (q.length !== 4 || q[3] !== 1) continue; for (let i = 0; i < 2; i++) { A.push(q[0], q[1] - .42, q[2], i ? .62 : .80); C.push(k, alea(0, 50), i, 0); } }
  const m = new THREE.Mesh(carre(A.length / 4, { aA: A, aC: C }), matiere(`
attribute vec4 aA,aC;varying vec2 vU;varying vec4 vC;varying vec3 vP;uniform vec3 uCam;void main(){vec3 d=normalize(vec3(uCam.x-aA.x,0.,uCam.z-aA.z)),s=vec3(d.z,0.,-d.x);vec3 p=aA.xyz+s*position.x*aA.w+vec3(0.,1.,0.)*(position.y+.72)*aA.w*1.55+d*aC.z*.12;vU=position.xy*vec2(1.,.5)+vec2(0.,.5);vC=aC;vP=p;gl_Position=projectionMatrix*viewMatrix*vec4(p,1.);}`, `
varying vec2 vU;varying vec4 vC;varying vec3 vP;void main(){float t=uT*.85+vC.y;float n=texture2D(tF,vec2(vU.x*.22+vC.y,vU.y*.20-t*.42)).b,n2=texture2D(tF,vec2(vU.x*.5+vC.y*2.,vU.y*.34-t*.75)).b;float w=(n-.5)*1.5*vU.y+(n2-.5)*.7*vU.y;float x=abs(vU.x+w);float e=max(.02,1.-vU.y)*(.35+.95*smoothstep(0.,.22,vU.y))*.72;float f=smoothstep(e,e*.15,x+(.55-n2)*.35*vU.y)*smoothstep(0.,.06,vU.y)*smoothstep(.98,.85,vU.y);if(f<.01)discard;
vec3 c=mix(mix(vec3(3.2,.42,.04),vec3(6.,2.6,.65),f*smoothstep(.95,.1,vU.y)),mix(vec3(.02,.55,1.7),vec3(.9,3.2,4.),f*smoothstep(.95,.1,vU.y)),vC.x);gl_FragColor=vec4(brume(c,vP,.5)*f*.75,1.);}`, {}, { transparent: true, depthWrite: false, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneFactor })); m.frustumCulled = false; m.renderOrder = 12; m.userData.sansOmbre = 1; scene.add(m);
}

// Un seul nuage de points qui suit la caméra : spores bleues et gouttes dans l'Ossuaire, cendres et braises dans la Carrière.
export function creerPoussieres(scene) {
  const n = TACTILE ? 2200 : 4600, P = new Float32Array(n * 3), S = new Float32Array(n); semer(3); for (let i = 0; i < n; i++) { P[i * 3] = alea(0, 44); P[i * 3 + 1] = alea(0, 24); P[i * 3 + 2] = alea(0, 44); S[i] = alea(); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(P, 3)); g.setAttribute('aS', new THREE.BufferAttribute(S, 1)); const u = { uH: { value: 900 } };
  const m = new THREE.Points(g, matiere(`
attribute float aS;uniform float uT,uH;uniform vec3 uCam;varying float vK,vS,vA;void main(){vec3 T=vec3(44.,24.,44.);vec3 o=position;float s2=fract(aS*7.31),s3=fract(aS*13.7);
vec3 br=o+vec3(uT*(.5+aS*.8)+sin(uT*.9+aS*40.)*.8,uT*(.5+aS*1.6),uT*.3+cos(uT*.7+aS*60.)*.8),ce=o+vec3(uT*(.9+aS*.7)+sin(uT*.6+aS*50.)*.9,-uT*(.35+aS*.5),uT*.4+cos(uT*.5+aS*70.)*.7),sp=o+vec3(sin(uT*.21+aS*50.)*2.,uT*(.05+aS*.12)+sin(uT*.4+aS*20.)*.4,cos(uT*.17+aS*70.)*2.),go=o+vec3(0.,-uT*(7.+aS*2.),0.);
vec3 c=uCam-T*.5;float w=step(.5,s2);vec3 a=c+mod(mix(w>.5?ce:br,vec3(0.),0.)-c,T);float est=smoothstep(-16.,14.,a.x);vec3 f=c+mod((s3<.10?go:sp)-c,T);float es2=smoothstep(8.,-24.,f.x);bool E=fract(aS*3.77)<.5;vec3 p=E?a:f;float ici=E?est*(w>.5?1.:step(s3,.5)):es2*step(s2,.62);vK=E?(w>.5?1.:0.):(s3<.10?3.:2.);
vec4 v=viewMatrix*vec4(p,1.);vS=aS;vA=ici*smoothstep(22.,13.,length(p-uCam))*smoothstep(.5,1.8,-v.z);if(vK<.5||vK>1.5&&vK<2.5)vA*=.4+.6*sin(uT*(1.+aS*3.)+aS*90.);gl_Position=projectionMatrix*v;gl_PointSize=vA<=0.?0.:clamp((vK<.5?.020+.03*aS*aS:vK<1.5?.022+.03*aS:.016+.026*aS*aS)*uH/-v.z,1.2,14.);}`, `
varying float vK,vS,vA;void main(){float r=length(gl_PointCoord-.5)*2.;float a=smoothstep(1.,.2,r)*max(vA,0.);if(a<.01)discard;vec3 c=vK<.5?vec3(5.,1.25,.18):vK<1.5?vec3(.13,.095,.08):vK<2.5?mix(vec3(.05,1.5,1.8),vec3(.9,.35,2.2),step(.6,vS)):vec3(.35,.5,.55);float o=vK>.5&&vK<1.5?.6:0.;gl_FragColor=vec4(c*a*(o>0.?o:.8),a*o);}`, u, { transparent: true, depthWrite: false, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor })); m.frustumCulled = false; m.renderOrder = 14; m.userData.sansOmbre = 1; scene.add(m); return u;
}
