// L'entrée de chaque chapitre : quelques secondes où l'on regarde, presque sans mots.
// 1 : l'épave d'un livreur, et neuf boîtes dont la lumière s'éteint. 2 : un jumeau noir vole à côté de nous. 3 : le trou noir, et les vaisseaux morts qui y tombent.
import * as THREE from '../lib/three.module.min.js';
const V = (x = 0, y = 0, z = 0) => new THREE.Vector3(x, y, z), borne = (v, a, b) => Math.max(a, Math.min(b, v)), doux = t => { t = borne(t, 0, 1); return t * t * (3 - 2 * t); };
const HAUT = V(0, 1, 0), DUREE = [0, 13, 13, 13];
// une copie de notre vaisseau, dans une seule matière sombre ; les flammes des moteurs restent éteintes
function jumeau(g, m) { const c = g.clone(true); c.traverse(o => { if (!o.isMesh) return; if (o.material.uniforms || o.material.transparent) o.visible = false; else o.material = m; }); c.visible = true; return c; }
export class Entree {
  // X : { scene, J, cam, n, depart, av, son, coque }
  constructor(X) {
    this.X = X; this.t = 0; this.fini = false; const { scene, J, n } = X, g = this.g = new THREE.Group(); scene.add(g); this.p = X.depart.clone(); this.av = X.av.clone().normalize(); this.dr = this.av.clone().cross(HAUT).normalize(); this.propres = []; this.lieu = (a, d, h) => this.p0.clone().addScaledVector(this.av, a).addScaledVector(this.dr, d).add(V(0, h, 0)); this.p0 = this.p.clone();
    this.lampe = new THREE.PointLight(0xffb45a, 0, 160, 1.4); g.add(this.lampe);
    if (n === 1) {
      const m = new THREE.MeshStandardMaterial({ color: 0x3a3734, roughness: .85, metalness: .5 }); this.propres.push(m); this.epave = jumeau(J.g, m); this.epave.scale.setScalar(1.25); this.epave.position.copy(this.lieu(120, 27, 9)); this.epave.rotation.set(.5, 1.1, .9); g.add(this.epave);
      const b = new THREE.BoxGeometry(2.3, 1.6, 1.6), f = new THREE.BoxGeometry(2.36, .16, 1.66), mb = new THREE.MeshStandardMaterial({ color: 0x6a5238, roughness: .8, metalness: .2 }); this.propres.push(b, f, mb); this.boites = []; let q = 5; const h = () => (q = q * 16807 % 2147483647) / 2147483647;
      for (let i = 0; i < 9; i++) { const o = new THREE.Group(), l = new THREE.MeshBasicMaterial({ color: new THREE.Color(3.2, 1.7, .5) }); this.propres.push(l); o.add(new THREE.Mesh(b, mb), new THREE.Mesh(f, l)); o.position.copy(this.lieu(52 + i * 11, (i % 2 ? 1 : -1) * (7 + h() * 9), -3 + h() * 13)); o.rotation.set(h() * 6, h() * 6, h() * 6); g.add(o); this.boites.push({ o, l, w: V(h() - .5, h() - .5, h() - .5) }); }
    }
    if (n === 2) { const m = new THREE.MeshStandardMaterial({ color: 0x030306, roughness: .32, metalness: .9, envMapIntensity: .5 }); this.propres.push(m); this.double = jumeau(J.g, m); this.double.scale.copy(J.g.scale); g.add(this.double); this.yeux = []; const s = new THREE.SphereGeometry(.42, 12, 8), r = new THREE.MeshBasicMaterial({ color: new THREE.Color(1.6, .7, 4) }); this.propres.push(s, r); for (const x of [-1.6, 1.6]) { const y = new THREE.Mesh(s, r); y.position.set(x, .3, 5.2); this.double.add(y); } }
    if (n === 3) { this.morts = [['lance', .7, 420, -210, 60, .5], ['enclume', .6, 760, 260, -90, -.7], ['cathedrale', .8, 1150, -330, -40, .3], ['leviathan', .6, 640, 40, 190, 1.1]].map(([f, t, a, d, h, r]) => { const c = X.coque(f, t); c.position.copy(this.lieu(a, d, h)); c.rotation.set(r * .6, r * 3, r); c.traverse(o => { if (o.isMesh && o.material.emissive) { o.material = o.material.clone(); o.material.emissiveIntensity = 0; this.propres.push(o.material); } }); g.add(c); return { c, r }; }); }
  }
  avancer(dt) {
    this.t += dt; const { J, cam, n, son } = this.X, t = this.t, T = DUREE[n], k = doux(t / T), v = n === 1 ? 7.5 : 26; this.p.addScaledVector(this.av, v * dt); const p = this.p, dr = this.dr, av = this.av; this.roule = Math.sin(t * .6) * .05; this.lampe.position.copy(p).addScaledVector(av, 6).add(V(0, 3, 0));
    if (n === 1) { // on glisse entre les boîtes ; elles s'éteignent une à une
      this.epave.rotation.x += dt * .05; this.epave.rotation.z += dt * .03; this.lampe.intensity = 900; this.lampe.distance = 220; this.lampe.position.copy(p).addScaledVector(av, 40);
      this.boites.forEach((b, i) => { b.o.rotation.x += b.w.x * dt * .6; b.o.rotation.y += b.w.y * dt * .6; const e = t - (3.4 + i * .8); if (e > 0 && !b.off) { b.off = true; son.jouer('cran', .5); } b.l.color.setRGB(3.2, 1.7, .5).multiplyScalar(e < 0 ? 1 : e < .25 ? (Math.random() < .5 ? 1 : .1) : .015); });
      cam.position.copy(p).addScaledVector(av, -20 + k * 5).addScaledVector(dr, -8 + k * 5).add(V(0, 5.5, 0)); cam.up.copy(HAUT); cam.lookAt(p.clone().addScaledVector(av, 70).addScaledVector(dr, 4).add(V(0, -7 + k * 2, 0)));
    } else if (n === 2) { // il arrive du noir, vole aile contre aile, refait nos gestes avec un temps de retard, puis n'est plus là
      const e = doux((t - 2.2) / 4), parti = t > 10.4; this.double.visible = !parti; if (parti && !this.fui) { this.fui = true; son.jouer('foudre', .7); this.choc = 1; }
      this.double.position.copy(p).addScaledVector(dr, 60 - 42 * e).addScaledVector(av, -26 + 28 * e).add(V(0, 9 - 8 * e, 0)); this.double.quaternion.copy(J.g.quaternion); this.double.rotateZ(-Math.sin((t - .5) * .6) * .05 - (1 - e) * .8);
      cam.position.copy(p).addScaledVector(av, 24 - k * 7).addScaledVector(dr, -6 + k * 9).add(V(0, 3.5 + k, 0)); cam.up.copy(HAUT); cam.lookAt(p.clone().addScaledVector(dr, 7 * e).add(V(0, 1, 0))); this.lampe.intensity = 260; this.lampe.color.set(0xa890ff); this.lampe.position.copy(p).addScaledVector(dr, 9).add(V(0, 12, 0));
    } else { // tout tombe ; il ne reste qu'une petite lumière : la nôtre
      this.morts.forEach(m => { m.c.rotation.y += dt * .03 * m.r; m.c.rotation.z += dt * .02; m.c.position.addScaledVector(av, dt * 16); }); this.lampe.intensity = 700 + 140 * Math.sin(t * 2.3); this.lampe.position.copy(p).add(V(0, 5, 0));
      cam.position.copy(p).addScaledVector(av, -17 - k * 20).addScaledVector(dr, 5 - k * 5).add(V(0, 3.6 + k * 4, 0)); cam.up.copy(HAUT); cam.lookAt(p.clone().addScaledVector(av, 200).add(V(0, -22, 0)));
    }
    if (t > T) this.fini = true; return this;
  }
  jeter() { this.X.scene.remove(this.g); this.propres.forEach(q => q.dispose()); }
}
