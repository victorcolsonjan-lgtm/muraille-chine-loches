// Déballe le modèle de Vaelen du jeu Three.js vers un dossier lisible par make_vaelen.py
import fs from 'fs'; import z from 'zlib'; import path from 'path';
const src = path.resolve(import.meta.dirname, '../../vorakh-monde/mod'), out = process.argv[2];
for (const n of ['vaelen_m', 'gestes']) { const b = z.gunzipSync(Buffer.from((await import(path.join(src, n + '.js'))).default, 'base64')); fs.writeFileSync(path.join(out, n + '.bin'), b); const L = b.readUInt32LE(0); console.log(n, b.length, JSON.stringify(JSON.parse(b.subarray(4, 4 + L))).slice(0, 1500)); }
