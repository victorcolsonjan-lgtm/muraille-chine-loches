// Douze coffres, trois par monde : couvercle à charnière, halo discret, gerbe de lumière, et un papier qui raconte.
import { THREE, V3, U, matiere, amorti, clamp } from './base.js';
import { Maille, K, OBST } from './macon.js';
import { matBati } from './batir.js';
import { placer, sol } from './monde.js';
import { COFFRES } from './recit.js';
import { Son } from './son.js';
const TEINTE = [null, [.35, 1.5, 2.4], [3.2, 1.2, .25], [.4, 1.6, 1.3], [1.7, .55, 3.2]], _v = new V3();
let gC, gL, gH; const geos = () => { if (gC) return;
  const M = new Maille(); M.t = .55; const L = 1.25, P = .72, H = .56, e = .07; // caisse creuse : quatre parois de planches, un fond, des ferrures
  M.bloc(0, .05, 0, L, .10, P, K.BOIS); for (const s of [1, -1]) { for (let i = 0; i < 3; i++) M.bloc(0, .15 + i * .165, s * (P / 2 - e / 2), L - .04, .155, e, K.BOIS, { c: .012 }); for (let i = 0; i < 3; i++) M.bloc(s * (L / 2 - e / 2), .15 + i * .165, 0, e, .155, P - .02, K.BOIS, { c: .012 }); }
  for (const x of [-.5, 0, .5]) for (const s of [1, -1]) { M.bloc(x * L * .86, H / 2 + .02, s * (P / 2 + .012), .085, H, .025, K.FER); for (const y of [.10, .30, .48]) M.bloc(x * L * .86, y, s * (P / 2 + .032), .032, .032, .02, K.NOIR); } for (const x of [1, -1]) for (const z of [1, -1]) M.bloc(x * (L / 2 - .02), H / 2, z * (P / 2 - .02), .10, H + .04, .10, K.FER, { c: .01 }); for (const s of [1, -1]) { M.poutre([s * (L / 2 + .06), .30, -.14], [s * (L / 2 + .06), .30, .14], .035, K.NOIR); }
  gC = M.geo(); const N = new Maille(); N.t = .5; // couvercle bombé, charnière au fond
  const n = 6; for (let i = 0; i < n; i++) { const a = (i + .5) / n * Math.PI, y = Math.sin(a) * .20 + .02, z = P / 2 - Math.cos(a) * P / 2; N.bloc(0, y, z, L, .055, P / n * 1.35, K.BOIS, { rx: a - Math.PI / 2, c: .01 }); } for (const x of [-.43, 0, .43]) for (let i = 0; i < 7; i++) { const f = t => [x * L, Math.sin(t) * .245 + .02, P / 2 - Math.cos(t) * (P / 2 + .03)]; if (i < 6) N.poutre(f(i / 6 * Math.PI), f((i + 1) / 6 * Math.PI), .07, K.FER, .03); }
  for (const s of [1, -1]) N.bloc(s * (L / 2 - .03), .08, P / 2, .05, .20, P * .8, K.BOIS); N.bloc(0, -.05, P + .035, .17, .22, .05, K.FER, { c: .015 }); N.bloc(0, -.07, P + .065, .05, .08, .02, K.NOIR); gL = N.geo(); gH = new THREE.PlaneGeometry(1, 1).translate(0, .5, 0); };
export const COFFRE = [];
export function poserCoffres(scene) {
  geos(); for (const d of COFFRES) { const p = placer(d.p[0], d.p[1], .8, d.y), o = new THREE.Group(), a = new THREE.Mesh(gC, matBati()), b = new THREE.Mesh(gL, matBati()), co = new V3(...TEINTE[d.monde]); o.position.set(p.x, p.y, p.z); o.rotation.y = d.a || 0; b.position.set(0, .56, -.36); o.add(a, b); o.userData.chestId = d.id;
    const h = new THREE.Mesh(gH, matiere('varying vec2 vV;void main(){vV=uv;vec4 c=modelMatrix*vec4(0.,0.,0.,1.);vec3 r=normalize(vec3(viewMatrix[0][0],0.,viewMatrix[2][0]));gl_Position=projectionMatrix*viewMatrix*vec4(c.xyz+r*position.x*1.9+vec3(0.,position.y*2.6+.35,0.),1.);}', 'varying vec2 vV;uniform vec3 uCo;uniform float uO;void main(){float x=abs(vV.x-.5)*2.,n=texture2D(tF,vec2(vV.x*.5,vV.y*.35-uT*.04)).b;float a=smoothstep(1.,0.,x)*smoothstep(1.,.05,vV.y)*(.25+n)*uO;gl_FragColor=vec4(uCo*a*.16,1.);}', { uCo: { value: co }, uO: { value: 1 } }, { transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide })); h.userData.sansOmbre = 1; h.renderOrder = 12; h.frustumCulled = false; o.add(h); scene.add(o); a.userData.chestId = b.userData.chestId = d.id;
    OBST.push({ x: p.x, z: p.z, r: .62, y0: p.y - 1, y1: p.y + .9 }); COFFRE.push({ ...d, ...p, o, b, h, co, ouvert: 0, t: 0 }); }
}
export const relireCoffres = L => { for (const c of COFFRE) { c.ouvert = L.includes(c.id) ? 1 : 0; c.t = c.ouvert; c.b.rotation.x = -c.t * 1.95; } };
export function ouvrirCoffre(c, fx) { c.ouvert = 1; Son.bruit('bloc', c.o.position, .6, .8); Son.note(330, 1, .06); Son.note(494, 1.4, .05); Son.note(659, 1.8, .035); _v.set(c.x, c.y + .7, c.z); const k = c.co.toArray().map(v => v * 1.5); fx.braises(_v, 46, 2.2, k, .4); fx.lumiere(_v, 7, k, 1.4); fx.onde(_v.setY(c.y + .06), 1.8, .8, k); }
export function majCoffres(dt, h, fx) { for (const c of COFFRE) { const d = Math.hypot(h.x - c.x, h.z - c.z); c.o.visible = d < 90; if (d > 90) continue; c.t = amorti(c.t, c.ouvert, 3.2, dt); c.b.rotation.x = -c.t * 1.95; const v = 1 - clamp(c.t * 1.2); c.h.material.uniforms.uO.value = v; c.h.visible = v > .02; if (!c.ouvert && d < 26 && Math.random() < dt * 3) fx.braises(_v.set(c.x, c.y + .7, c.z), 1, .4, c.co.toArray(), .5); } }
