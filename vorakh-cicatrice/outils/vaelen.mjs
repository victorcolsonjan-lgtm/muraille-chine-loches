import { mailler, ecrire } from './formes.mjs'; import { chevalier, epee, OS } from './chevalier.mjs';
const roi = process.argv[2] === 'roi', nom = roi ? 'roi' : 'vaelen', T = Date.now(), M = new URL('../mod/', import.meta.url).pathname, os = [...OS, ['arme', 'mainD', 0, -.06, .02]];
const c = mailler(chevalier(roi), 1.32), e = mailler(epee(roi), 1.15); ecrire(M + nom + '.js', os, [c, e]); const c2 = mailler(chevalier(roi), 1.8); ecrire(M + nom + '_m.js', os, [c2, mailler(epee(roi), 1.5)]); console.log(Date.now() - T, 'ms');
