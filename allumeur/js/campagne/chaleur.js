// Le blaster n'a pas de munitions, il chauffe. En surchauffe, un curseur balaie la jauge :
// tirer (ou purger) dans la zone dorée refroidit d'un coup, dans la zone bleue on gagne en plus quelques secondes de tir gratuit.
export const OR = [.34, .52], BLEU = [.66, .74];
export class Chaleur {
  constructor(o = {}) { Object.assign(this, { coup: .055, froid: .62, delai: .45, duree: 2.3 }, o); this.v = 0; this.att = 0; this.surch = 0; this.rate = false; this.bonus = 0; this.presse = false; this.effet = 0; }
  get curseur() { return this.surch > 0 ? 1 - this.surch / (this.d0 || this.duree) : 0; }
  peut() { return this.surch <= 0; }
  tirer(k = 1) { if (this.bonus > 0) return null; this.v += this.coup * k; this.att = this.delai; if (this.v >= 1) { this.v = 1; this.surch = this.d0 = this.duree; this.rate = false; this.presse = true; return 'surchauffe'; } return null; }
  // recharger soi-même, avant la panne : plus court
  recharger() { if (this.surch > 0 || this.v < .04 || this.bonus > 0) return false; this.v = Math.max(this.v, .5); this.surch = this.d0 = this.duree * .58; this.rate = false; return true; }
  get reste() { return this.surch > 0 ? 0 : Math.max(0, Math.round((1 - this.v) / this.coup)); }
  avancer(dt, appuie, purge) { // -> 'or', 'bleu', 'rate', 'fin' quand il se passe quelque chose
    const neuf = appuie && !this.presse || purge; this.presse = appuie; this.bonus = Math.max(0, this.bonus - dt); this.effet = Math.max(0, this.effet - dt);
    if (this.surch > 0) { const c = this.curseur; if (neuf && !this.rate) { const d = z => c >= z[0] && c <= z[1]; if (d(BLEU)) { this.libre(); this.bonus = 3.2; this.effet = .5; return 'bleu'; } if (d(OR)) { this.libre(); this.effet = .5; return 'or'; } this.rate = true; return 'rate'; } this.surch -= dt; if (this.surch <= 0) { this.libre(); return 'fin'; } return null; }
    if (purge && this.recharger()) return 'recharge'; this.att -= dt; if (this.att <= 0) this.v = Math.max(0, this.v - this.froid * dt); return null;
  }
  libre() { this.v = 0; this.surch = 0; this.att = 0; this.rate = false; }
}
