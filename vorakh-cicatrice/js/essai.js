// Studio de contrôle des corps (non publié).
import { THREE, V3, U, attentes, lire, image } from './base.js';
import { Corps, lireModele, lireGestes } from './corps.js';
import { CLIPS, POSES, lireClip } from './pose.js';
import { rendu, scene, cam, taille, dessiner, F, ombreHeros, Q } from './rendu.js';
(async () => {
  const [g, m] = await Promise.all([lire('mod/gestes.js'), lire('mod/' + (new URLSearchParams(location.search).get('m') || 'vaelen') + '.js')]); lireGestes(g);
  const un = new THREE.DataTexture(new Uint8Array([0, 0, 0, 255]), 1, 1); un.needsUpdate = true; U.tG1.value = U.tG2.value = un; const plein = new THREE.DataTexture(new Uint8Array([255, 255, 255, 255]), 1, 1); plein.needsUpdate = true; U.tS0.value = U.tS1.value = plein; U.uM0.value.makeScale(0, 0, 0); U.uM1.value.makeScale(0, 0, 0); const PX = +(new URLSearchParams(location.search).get('x') || -9);
  const pal = new URLSearchParams(location.search).get('p') || 'vaelen', H = lireModele(m), h = new Corps(scene, H, pal, { cape: pal === 'vaelen' || pal === 'roi' }); h.pos.set(PX, 0, 0); h.solY = () => 0; await Promise.all(attentes); taille(); Q.detail = true;
  const sol = new THREE.Mesh(new THREE.PlaneGeometry(30, 30).rotateX(-Math.PI / 2), new THREE.MeshBasicMaterial({ color: 0x1a1a1c })); sol.position.set(PX, -.01, 0); scene.add(sol); scene.add(new THREE.Mesh(new THREE.SphereGeometry(40, 20, 10).translate(PX, 0, 0), new THREE.MeshBasicMaterial({ color: 0x18181a, side: 1 })));
  window.VUE = { h, POSES, CLIPS, voir(clip, tc, az, dist = 3.6, y = 1.05, v = 0, x = PX) { h.pos.x = x; h.cap = 0; h.clip = null; h.v = v; h.wp = v ? 0 : 1; h.fond = POSES[clip] && !CLIPS[clip] ? POSES[clip] : clip === 'parade' ? POSES.parade : null; if (clip === 'loco') h.fond = null; for (let i = 0; i < 50; i++) { U.uT.value += .02; if (clip !== 'loco' && !h.fond && CLIPS[clip]) { h.clip = null; h.fond = lireClip(CLIPS[clip], tc); } h.maj(.02); } cam.fov = 34; cam.position.set(x + Math.sin(az) * dist, y + .15, Math.cos(az) * dist); cam.lookAt(x, y, 0); cam.updateProjectionMatrix(); cam.updateMatrixWorld(); U.uCam.value.copy(cam.position); F.uB.value = 1; F.uExp.value = 1.5; ombreHeros(h.pos); dessiner(); return [rendu.info.render.triangles]; } };
})().catch(e => { console.error(e.stack); window.RATE = 1; });
