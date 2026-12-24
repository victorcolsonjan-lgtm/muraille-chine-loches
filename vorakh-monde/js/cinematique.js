// Cinématiques courtes, toutes passables : pilier terrassé, chute de Vaelen, fermeture de la faille.
// Elles ne font qu'emprunter la caméra : `ctx.scene` (la mécanique de récit) la rend, avec les commandes, dès que c'est fini ou passé.
import { THREE, V3, U, matiere, clamp, lerp, lisse, alea, X_, Z_ } from './base.js';
import { TITAN, COLOSSE, GOLEM, HYDRE } from './terrain.js';
import { sol, bouche } from './monde.js';
import { J, secouer } from './combat.js';
import { Son } from './son.js';
import { F } from './rendu.js';
import { MONDES, FIN_FAILLE } from './recit.js';
const _v = new V3(), COEUR = new V3(X_(792), -24, Z_(412)); let ctx, active = null, jeton = 0;
export const brancher = c => { ctx = c; };
export const enCours = () => active;
// Un seul déclenchement par fin de combat ; tout abandon (retour au titre, renaissance) passe par ici.
export function annuler() { jeton++; active = null; F.uGris.value = 0; F.uEclair.value = 0; F.uNoir.value = 0; Son.sourdine = 1; ranger(); ctx?.bandeau(null); }
const dehors = (p, vers) => { let g = 0; while (g++ < 18 && bouche(p[0], p[1], p[2])) for (let i = 0; i < 3; i++) p[i] = lerp(p[i], vers[i], .1); return p; };
// particules propres au pays : givre, braises, embruns, cendres
const BIOME = { 1: P => { J.fx.gerbe(P, 5, 4, [.62, .80, .95]); J.fx.braises(P, 3, 2, [.6, 2.6, 3.8], 1.6); }, 2: P => { J.fx.braises(P, 9, 4, [5, 1.5, .2], 1.6); J.fx.poussiere(P, 2, 2, [.14, .12, .11]); }, 3: P => { J.fx.gerbe(P, 9, 7, [.55, .85, .82]); J.fx.braises(P, 2, 2, [.4, 3, 1.2], 1.6); }, 4: P => { J.fx.braises(P, 6, 3.4, [2.4, .6, 4.2], 1.8); J.fx.braises(P, 5, 3.4, [4.6, 1.5, .25], 1.8); J.fx.poussiere(P, 2, 2.4, [.2, .16, .22]); } };
export function victoire(B, monde, apaise, suite) {
  if (active) return; const j = ++jeton, b = B.pos, h = ctx.heros.pos, a0 = Math.atan2(h.x - b.x, h.z - b.z) + .55, haut = (B.c.G?.haut || 2) * (B.c.ech || 1); active = 'victoire'; let n = 0;
  ctx.scene(null, { T: 5.4, cle: 'victoire', plan: t => { const d = B.rayon + 5.4 + lisse(0, 5, t) * 4.2, a = a0 + t * .045, v = [b.x, b.y + haut * .30, b.z]; return [dehors([b.x + Math.sin(a) * d, b.y + 1.7 + t * .30, b.z + Math.cos(a) * d], [b.x, b.y + haut * .7, b.z]), v, 48]; },
    chaque: (dt, t) => { if (t > .5 && t < 4.4 && (n += dt) > .05) { n = 0; BIOME[monde](_v.set(b.x + alea(-2.2, 2.2), b.y + alea(.3, 2.4), b.z + alea(-2.2, 2.2))); } if (t > 1.4) ctx.bandeau(apaise ? 'GARDIEN APAISÉ' : 'GARDIEN TERRASSÉ', MONDES[monde].fin); }, fin: () => { ctx.bandeau(null); if (j !== jeton) return; active = null; suite(); } });
}
// la chute : l'image se vide, le son s'éloigne ; la caméra est posée par `plan` pendant que Vaelen tombe
export const chute = { t: 0, plan(t, h, cap) { const k = lisse(0, 2.6, t), a = cap + 2.5 + k * .35, d = lerp(3.6, 2.3, k); F.uGris.value = k * .9; Son.sourdine = lerp(1, .22, k); return { p: dehors([h.x + Math.sin(a) * d, h.y + lerp(1.8, .42, k), h.z + Math.cos(a) * d], [h.x, h.y + 1.6, h.z]), v: [h.x, h.y + lerp(1.2, .22, k), h.z], r: k * .22, f: lerp(56, 44, k) }; } };

// ---- la faille : quatre lumières viennent des quatre mondes se rejoindre au-dessus du gouffre
let PIL = null; const TE = [[.45, 1.9, 3], [4, 1.4, .25], [.4, 3, 1.3], [2.2, .6, 4]], DE = [COLOSSE, GOLEM, HYDRE, TITAN];
function dresser() { if (PIL) return; const g = new THREE.CylinderGeometry(1, 1, 1, 14, 1, true).translate(0, .5, 0); PIL = TE.map(c => { const m = new THREE.Mesh(g, matiere('varying vec3 vN,vP;varying float vH;void main(){vH=position.y;vN=normal;vec4 p=modelMatrix*vec4(position,1.);vP=p.xyz;gl_Position=projectionMatrix*viewMatrix*p;}', 'varying vec3 vN,vP;varying float vH;uniform vec3 uCo;uniform float uO;void main(){vec3 V=normalize(uCam-vP);float f=pow(abs(dot(normalize(vec3(vN.x,0.,vN.z)),normalize(vec3(V.x,0.,V.z)))),2.2),n=texture2D(tF,vec2(vN.x*.3,vH*1.6-uT*.35)).b;gl_FragColor=vec4(uCo*f*(.25+1.2*n)*smoothstep(1.,.25,vH)*uO,1.);}', { uCo: { value: new V3(...c) }, uO: { value: 0 } }, { transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide })); m.userData.sansOmbre = 1; m.renderOrder = 12; m.frustumCulled = false; m.scale.set(4, 210, 4); J.scene.add(m); return m; }); PIL.g = g; }
function ranger() { if (!PIL) return; for (const m of PIL) { J.scene.remove(m); m.material.dispose(); } PIL.g.dispose(); PIL = null; }
export function fermerFaille(B, suite) {
  if (active) return; const j = ++jeton, T = B.pos.clone(), h = ctx.heros.pos, a = Math.atan2(h.x - T.x, h.z - T.z) + .5; active = 'faille'; dresser(); let n = 0, son = 0;
  ctx.scene(null, { T: 10.6, cle: 'faille',
    plan: t => { if (t < 3.2) { const d = 11 + t * 1.3; return [dehors([T.x + Math.sin(a) * d, T.y + 1.1, T.z + Math.cos(a) * d], [T.x, T.y + 7, T.z]), [T.x, T.y + 3 + t * 1.5, T.z], 54]; } const k = lisse(3.2, 9.4, t); return [dehors([COEUR.x - 16 + k * 8, lerp(-13, 27, k), COEUR.z - 44 + k * 6], [COEUR.x, 24, COEUR.z]), [COEUR.x, lerp(46, 30, k), COEUR.z], 60]; },
    chaque: (dt, t) => {
      if (t < 3.4) { B.c.u.uDissout.value = clamp(t / 3); if ((n += dt) > .04) { n = 0; BIOME[4](_v.set(T.x + alea(-2.5, 2.5), T.y + alea(.2, 6), T.z + alea(-2.5, 2.5))); } if (t > 2.9) B.c.g.visible = false; }
      const k = lisse(3.4, 7.9, t); PIL.forEach((m, i) => { const an = Math.atan2(DE[i].x - COEUR.x, DE[i].z - COEUR.z), d = lerp(92, 0, k); m.position.set(COEUR.x + Math.sin(an + k * 1.4) * d, COEUR.y - 8, COEUR.z + Math.cos(an + k * 1.4) * d); const w = lerp(3, 7, k); m.scale.set(w, 210, w); m.material.uniforms.uO.value = lisse(3.3, 4.4, t) * (1 - lisse(8.5, 9.4, t)) * lerp(.5, 1.3, k); });
      if (t > 3.6 + son * 1.1 && son < 4) { Son.note([147, 196, 247, 294][son], 4, .07); son++; } if (t > 7.6 && t < 8.6) secouer(.5); if (t > 7.9 && son === 4) { son++; Son.bruit('explosion', null, .8, .45); } F.uEclair.value = t < 7.7 ? 0 : t < 8.1 ? (t - 7.7) / .4 : 1 - lisse(8.3, 9.6, t); if (t > 9) F.uNoir.value = lisse(9, 10.5, t); if (t > 8.6) ctx.bandeau(null, FIN_FAILLE);
    },
    fin: () => { ranger(); F.uEclair.value = 0; F.uNoir.value = 0; B.c.g.visible = false; ctx.bandeau(null); if (j !== jeton) return; active = null; suite(); } });
}
