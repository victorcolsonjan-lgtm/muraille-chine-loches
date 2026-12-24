// Image : ombres calculées une fois pour le décor, ombre fine du héros, halo, contact des volumes et étalonnage.
import { uEau } from './terrain.js';
import { THREE, U, V3, SOLEILS, $, TACTILE, clamp, lerp } from './base.js';
export const rendu = new THREE.WebGLRenderer({ canvas: $('jeu'), antialias: false, powerPreference: 'high-performance', stencil: false, depth: false, alpha: false });
rendu.outputColorSpace = THREE.LinearSRGBColorSpace; rendu.toneMapping = THREE.NoToneMapping; rendu.autoClear = false; rendu.info.autoReset = false; rendu.setClearColor(0x000000, 1);
export const scene = new THREE.Scene(), cam = new THREE.PerspectiveCamera(56, 1, .12, 1500);
export const Q = { echelle: 1, detail: !TACTILE };

const VSO = '#include <common>\n#include <skinning_pars_vertex>\nvoid main(){vec3 transformed=position;\n#include <skinbase_vertex>\n#include <skinning_vertex>\nvec4 p=vec4(transformed,1.);\n#ifdef USE_INSTANCING\np=instanceMatrix*p;\n#endif\ngl_Position=projectionMatrix*modelViewMatrix*p;}';
const matO = new THREE.ShaderMaterial({ side: THREE.DoubleSide, polygonOffset: true, polygonOffsetFactor: 1.6, polygonOffsetUnits: 4, vertexShader: VSO, fragmentShader: 'void main(){gl_FragColor=vec4(1.);}' });
const cible = n => { const r = new THREE.WebGLRenderTarget(n, n, { minFilter: THREE.NearestFilter, magFilter: THREE.NearestFilter }); r.depthTexture = new THREE.DepthTexture(n, n, THREE.UnsignedIntType); return r; };
const poserCam = (c, centre, d, i) => { c.position.copy(centre).addScaledVector(SOLEILS[i], d); c.up.set(0, 1, 0); c.lookAt(centre); c.updateMatrixWorld(); c.updateProjectionMatrix(); };
export function ombreDecor() { // une carte par ciel : l'orage de l'Ossuaire, le couchant de la Carrière
  const n = Math.min(TACTILE ? 2048 : 4096, rendu.capabilities.maxTextureSize), caches = []; scene.traverse(o => { if ((o.userData.sansOmbre || o.isPoints || o.renderOrder === 5) && o.visible) caches.push(o); }); caches.forEach(o => { o.visible = false; }); const h = []; scene.traverse(o => { if (o.layers.isEnabled(1)) { o.layers.disable(0); h.push(o); } }); scene.overrideMaterial = matO;
  for (const [i, x, z, l, m] of [[0, -132, -8, 122, 92], [1, 116, -4, 156, 108]]) { const r = cible(n), c = new THREE.OrthographicCamera(-l, l, m, -m, 10, 700); poserCam(c, new V3(x, 8, z), 340, i); rendu.setRenderTarget(r); rendu.clear(); rendu.render(scene, c); U['tS' + i].value = r.depthTexture; U['uM' + i].value.multiplyMatrices(c.projectionMatrix, c.matrixWorldInverse); }
  U.uSP.value = 1 / n; scene.overrideMaterial = null; h.forEach(o => o.layers.enable(0)); caches.forEach(o => { o.visible = true; });
}
// Reflet dans l'eau noire : le décor vu depuis sous la surface, à demi-finesse.
const gl = rendu.getContext(), ff = gl.frontFace.bind(gl); let sens = gl.CCW, inv = false; gl.frontFace = m => { sens = m; ff(inv ? (m === gl.CW ? gl.CCW : gl.CW) : m); }; const basculer = v => { inv = v; gl.frontFace(sens); };
const cR = new THREE.PerspectiveCamera(), miroir = new THREE.Matrix4().makeScale(1, -1, 1); cR.matrixAutoUpdate = false; let RR; export const caches = [];
function refleter() {
  const oui = Q.detail && !TACTILE && cam.position.x < 6 && cam.position.y > .1 && cam.position.y < 60; uEau.uRe.value = oui ? 1 : 0; uEau.uTaille.value.set(L, H); if (!oui) return; cR.matrix.multiplyMatrices(miroir, cam.matrixWorld); cR.projectionMatrix.copy(cam.projectionMatrix); cR.projectionMatrixInverse.copy(cam.projectionMatrixInverse);
  const c = []; scene.traverse(o => { if (o.visible && (o.userData.eau || o.userData.loin || o.renderOrder >= 10)) c.push(o); }); c.forEach(o => { o.visible = false; }); U.uCam.value.set(cam.position.x, -cam.position.y, cam.position.z); U.uCoupe.value = -.12; basculer(true); rendu.setRenderTarget(RR); rendu.clear(); rendu.render(scene, cR); basculer(false); U.uCoupe.value = -999; U.uCam.value.copy(cam.position); c.forEach(o => { o.visible = true; }); uEau.tRe.value = RR.texture;
}
const rH = cible(1024), cH = new THREE.OrthographicCamera(-3.1, 3.1, 3.1, -3.1, 1, 40); cH.layers.set(1); U.tSH.value = rH.depthTexture; const _c = new V3();
export function ombreHeros(p) { poserCam(cH, _c.set(p.x + .4, p.y + .9, p.z + .6), 18, p.x < -14 ? 0 : 1); U.uSH.value.multiplyMatrices(cH.projectionMatrix, cH.matrixWorldInverse); scene.overrideMaterial = matO; rendu.setRenderTarget(rH); rendu.clear(); rendu.render(scene, cH); scene.overrideMaterial = null; }

// ---- passes
const tri = new THREE.Mesh(new THREE.BufferGeometry().setAttribute('position', new THREE.BufferAttribute(new Float32Array([-1, -1, 0, 3, -1, 0, -1, 3, 0]), 3))); tri.frustumCulled = false; const sP = new THREE.Scene(), cP = new THREE.Camera(); sP.add(tri);
const passe = (f, u) => new THREE.ShaderMaterial({ vertexShader: 'varying vec2 vU;void main(){vU=position.xy*.5+.5;gl_Position=vec4(position.xy,0.,1.);}', fragmentShader: 'varying vec2 vU;' + f, uniforms: u, depthTest: false, depthWrite: false }), jouer = (m, r) => { tri.material = m; rendu.setRenderTarget(r); rendu.render(sP, cP); }, v = x => ({ value: x }), V2 = () => new THREE.Vector2();
const pBas = passe('uniform sampler2D t;uniform vec2 p;uniform float s;void main(){vec3 c=vec3(0.);float w=0.;for(int i=0;i<4;i++){vec2 o=vec2(i<2?-1.:1.,(i==0||i==2)?-1.:1.);vec3 q=min(texture2D(t,vU+o*p).rgb,vec3(14.));float k=1./(1.+max(q.r,max(q.g,q.b))*s);c+=q*k;w+=k;}c/=w;if(s>0.){float l=max(c.r,max(c.g,c.b));c*=smoothstep(.75,2.2,l);}gl_FragColor=vec4(c,1.);}', { t: v(null), p: v(V2()), s: v(0) });
const pHaut = passe('uniform sampler2D t,a;uniform vec2 p;uniform float k;void main(){vec3 c=texture2D(t,vU).rgb*4.;c+=(texture2D(t,vU+vec2(p.x,0.)).rgb+texture2D(t,vU-vec2(p.x,0.)).rgb+texture2D(t,vU+vec2(0.,p.y)).rgb+texture2D(t,vU-vec2(0.,p.y)).rgb)*2.;c+=texture2D(t,vU+p).rgb+texture2D(t,vU-p).rgb+texture2D(t,vU+p*vec2(1.,-1.)).rgb+texture2D(t,vU-p*vec2(1.,-1.)).rgb;gl_FragColor=vec4(texture2D(a,vU).rgb+c/16.*k,1.);}', { t: v(null), a: v(null), p: v(V2()), k: v(1) });
// Contact : assombrit les creux à partir de la profondeur.
const pAO = passe(`uniform highp sampler2D tD;uniform vec2 p,uNF,uTan;float z_(vec2 u){float d=texture2D(tD,u).r;return uNF.x*uNF.y/(uNF.y-d*(uNF.y-uNF.x));}
void main(){float z=z_(vU);if(z>170.){gl_FragColor=vec4(1.);return;}vec3 P=vec3((vU*2.-1.)*uTan,1.)*z;vec2 e=p;float zr=z_(vU+vec2(e.x,0.)),zl=z_(vU-vec2(e.x,0.)),zu=z_(vU+vec2(0.,e.y)),zd=z_(vU-vec2(0.,e.y));
vec3 dx=abs(zr-z)<abs(z-zl)?vec3(((vU+vec2(e.x,0.))*2.-1.)*uTan,1.)*zr-P:P-vec3(((vU-vec2(e.x,0.))*2.-1.)*uTan,1.)*zl,dy=abs(zu-z)<abs(z-zd)?vec3(((vU+vec2(0.,e.y))*2.-1.)*uTan,1.)*zu-P:P-vec3(((vU-vec2(0.,e.y))*2.-1.)*uTan,1.)*zd;vec3 N=normalize(cross(dy,dx));if(N.z>0.)N=-N;
float R=mix(.55,2.6,smoothstep(3.,45.,z)),a=fract(52.9829189*fract(dot(gl_FragCoord.xy,vec2(.06711056,.00583715))))*6.2831,o=0.;for(int i=0;i<10;i++){float f=(float(i)+.5)/10.,t=a+float(i)*2.4;vec2 u=vU+vec2(cos(t),sin(t))*sqrt(f)*R/(z*uTan)*.5;float q=z_(u);vec3 D=vec3((u*2.-1.)*uTan,1.)*q-P;float l=length(D);o+=max(0.,dot(D/l,N)-.10)*smoothstep(R*1.7,R*.4,l);}
gl_FragColor=vec4(clamp(1.-o*.20,0.,1.));}`, { tD: v(null), p: v(V2()), uNF: v(new THREE.Vector2(.12, 1500)), uTan: v(V2()) });
const pFin = passe(`uniform sampler2D t,tB,tO;uniform vec2 p;uniform float uExp,uT,uAO,uB,uVoile;
vec3 aces(vec3 x){x*=mat3(.59719,.07600,.02840,.35458,.90834,.13383,.04823,.01566,.83777);vec3 a=x*(x+.0245786)-.000090537,b=x*(.983729*x+.4329510)+.238081;x=a/b;return clamp(x*1.,0.,1.);}
void main(){vec2 q=vU-.5;vec3 c=texture2D(t,vU).rgb;if(uAO>.5){float o=(texture2D(tO,vU+p*vec2(1.,1.)).r+texture2D(tO,vU+p*vec2(-1.,1.)).r+texture2D(tO,vU+p*vec2(1.,-1.)).r+texture2D(tO,vU+p*vec2(-1.,-1.)).r)*.25;float l=dot(c,vec3(.3,.5,.2));c*=mix(o,1.,smoothstep(.8,2.2,l));}
c+=texture2D(tB,vU).rgb*mix(.105,.07,uB);c*=uExp;
const mat3 O=mat3(1.60475,-.10208,-.00327,-.53108,1.10813,-.07276,-.07367,-.00605,1.07602);const mat3 I=mat3(.59719,.07600,.02840,.35458,.90834,.13383,.04823,.01566,.83777);c=I*c;c=(c*(c+.0245786)-.000090537)/(c*(.983729*c+.4329510)+.238081);c=clamp(O*c,0.,1.);
float g=dot(c,vec3(.3,.55,.15));c=mix(vec3(g),c,mix(1.08,1.0,uB));c=mix(c,c*c*(3.-2.*c),mix(.18,.26,uB));c*=1.-dot(q,q)*.62;c=pow(max(c,0.),vec3(1./2.2));c+=(fract(sin(dot(gl_FragCoord.xy+fract(uT)*91.,vec2(12.9898,78.233)))*43758.5)-.5)*.018;gl_FragColor=vec4(c*(1.-uVoile),1.);}`, { t: v(null), tB: v(null), tO: v(null), p: v(V2()), uExp: v(1), uT: U.uT, uAO: v(1), uB: v(0), uVoile: v(0) });
let RT, MB = [], MH = [], RO, L = 0, H = 0;
export function taille() {
  const dpr = Math.min(devicePixelRatio || 1, TACTILE ? 1.5 : 1.5) * Q.echelle, w = innerWidth, h = innerHeight; rendu.setPixelRatio(1); rendu.setSize(Math.max(2, Math.round(w * dpr)), Math.max(2, Math.round(h * dpr)), false); L = rendu.domElement.width; H = rendu.domElement.height; cam.aspect = w / h; cam.fov = w < h ? 72 : 56; cam.updateProjectionMatrix();
  RT?.depthTexture?.dispose(); RT?.dispose(); RR?.dispose(); RR = new THREE.WebGLRenderTarget(L >> 1, H >> 1, { type: THREE.HalfFloatType }); RO?.dispose(); [...MB, ...MH].forEach(r => r.dispose()); const o = { type: THREE.HalfFloatType, depthBuffer: false };
  RT = new THREE.WebGLRenderTarget(L, H, { type: THREE.HalfFloatType, samples: Q.echelle < .7 ? 0 : TACTILE ? 2 : 4 }); RT.depthTexture = new THREE.DepthTexture(L, H, THREE.UnsignedIntType); RO = new THREE.WebGLRenderTarget(L >> 1, H >> 1, { depthBuffer: false }); MB = []; MH = []; for (let i = 1; i <= 6; i++) { const a = Math.max(2, L >> i), b = Math.max(2, H >> i); MB.push(new THREE.WebGLRenderTarget(a, b, o)); MH.push(new THREE.WebGLRenderTarget(a, b, o)); } return H;
}
export const F = pFin.uniforms;
export function dessiner() {
  rendu.info.reset(); refleter(); rendu.setRenderTarget(RT); rendu.clear(); rendu.render(scene, cam);
  let s = RT; for (let i = 0; i < 6; i++) { pBas.uniforms.t.value = s.texture; pBas.uniforms.p.value.set(1 / s.width, 1 / s.height); pBas.uniforms.s.value = i ? 0 : 1; jouer(pBas, MB[i]); s = MB[i]; }
  for (let i = 4; i >= 0; i--) { pHaut.uniforms.t.value = s.texture; pHaut.uniforms.a.value = MB[i].texture; pHaut.uniforms.p.value.set(1 / s.width, 1 / s.height); pHaut.uniforms.k.value = 1; jouer(pHaut, MH[i]); s = MH[i]; }
  F.uAO.value = Q.detail ? 1 : 0; if (Q.detail) { pAO.uniforms.tD.value = RT.depthTexture; pAO.uniforms.p.value.set(1 / L, 1 / H); const t = Math.tan(cam.fov * Math.PI / 360); pAO.uniforms.uTan.value.set(t * cam.aspect, t); jouer(pAO, RO); F.tO.value = RO.texture; }
  F.t.value = RT.texture; F.tB.value = MH[0].texture; F.p.value.set(1 / L, 1 / H); jouer(pFin, null);
}
