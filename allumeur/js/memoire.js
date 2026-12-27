// Un programme de carte graphique coûte cher à fabriquer : Three le jette avec la dernière matière qui s'en sert, puis le refait à l'identique.
// Ici, la première matière de chaque sorte n'est jamais jetée : son programme reste prêt pour les suivantes.
import * as THREE from '../lib/three.module.min.js';
const gardes = new Map(), jeter = THREE.ShaderMaterial.prototype.dispose ?? THREE.Material.prototype.dispose;
THREE.ShaderMaterial.prototype.dispose = function () {
  const k = this.vertexShader + '|' + this.fragmentShader + JSON.stringify(this.defines || 0) + [this.side, this.blending, this.transparent]; const m = gardes.get(k);
  if (m === this) return; if (!m && gardes.size < 160) { gardes.set(k, this); return; } jeter.call(this); };
// les matières ordinaires : on compte un usage de plus, le nôtre
export function retenir(rendu) { for (const p of rendu.info.programs) if (!p.retenu) { p.retenu = true; p.usedTimes++; } }
export const retenus = () => gardes.size;
