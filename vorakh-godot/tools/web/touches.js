// Médaillons tactiles de Vorakh : fer forgé, anneau gravé, icône dorée. node tools/web/touches.js <dossier> [planche.png]
const { chromium } = require('playwright');
const I = {
  Lame: '<path d="M71 21 L76 24 L74 31 L43 63 L37 57 Z" class="f"/><path d="M69 28 L42 57" class="d"/><path d="M31 53 L47 69" class="s w"/><path d="M36 64 L25 75" class="s w"/><circle cx="23" cy="77" r="4" class="f"/>',
  Lourd: '<path d="M30 78 L62 32" class="s w"/><path d="M52 20 C66 14 82 24 83 41 C74 39 67 42 62 47 L50 38 Z" class="f"/><path d="M50 27 L38 22 L45 35 Z" class="f"/><path d="M22 34 l8 3 M20 46 l8 -1 M66 60 l8 6 M60 68 l4 8" class="s t"/>',
  Garde: '<path d="M50 18 L76 27 C77 52 68 70 50 82 C32 70 23 52 24 27 Z" class="f"/><path d="M50 26 V73 M31 42 H69" class="d w"/><circle cx="50" cy="42" r="6" class="f o"/>',
  Esquive: '<path d="M60 22 a7 7 0 1 1 .1 0 Z" class="f"/><path d="M58 38 L46 52 L58 62 L52 80 M46 52 L33 60 M56 42 L70 50 L78 44" class="s w"/><path d="M18 36 H40 M14 48 H32 M18 72 H36" class="s t"/>',
  Saut: '<path d="M36 80 V58 L30 44 L38 28 L52 30 L54 50 C62 54 72 54 74 62 V68 H48 L46 80 Z" transform="translate(4 -6)" class="f"/><path d="M34 34 C24 32 17 25 15 15 C26 17 34 21 39 28 M31 45 C22 44 15 39 12 31" class="s t"/><path d="M30 84 H70" class="s t"/>',
  Cible: '<circle cx="50" cy="50" r="22" class="s w n"/><path d="M50 14 V34 M50 66 V86 M14 50 H34 M66 50 H86" class="s w"/><path d="M50 42 L58 50 L50 58 L42 50 Z" class="f"/>',
  Agir: '<path d="M33 52 V32 a4.5 4.5 0 0 1 9 0 V24 a4.5 4.5 0 0 1 9 0 V22 a4.5 4.5 0 0 1 9 0 V29 a4.5 4.5 0 0 1 9 0 V56 C69 72 62 80 50 80 C40 80 35 74 29 64 L21 52 a4.8 4.8 0 0 1 8 -5 Z" class="f"/><path d="M42 32 V48 M51 26 V47 M60 29 V48" class="d"/>',
  'Épée': '<path d="M24 22 L30 20 L70 66 L64 72 Z M76 22 L70 20 L30 66 L36 72 Z" class="f"/><path d="M58 76 L76 60 M42 76 L24 60" class="s w"/><path d="M70 70 L79 80 M30 70 L21 80" class="s w"/>',
  Plus: '<path d="M50 18 L58 42 L82 50 L58 58 L50 82 L42 58 L18 50 L42 42 Z" class="f"/><circle cx="50" cy="50" r="5" class="h"/><path d="M27 27 l6 6 M73 27 l-6 6 M27 73 l6 -6 M73 73 l-6 -6" class="s t"/>',
  Fiole: '<path d="M42 18 H58 V24 H55 V40 C66 45 72 54 72 63 C72 75 62 82 50 82 C38 82 28 75 28 63 C28 54 34 45 45 40 V24 H42 Z" class="s n w"/><path d="M33 60 C40 55 46 65 53 60 C58 57 63 58 67 61 C67 72 60 77 50 77 C40 77 33 71 33 60 Z" class="r"/>',
  Bas: '<path d="M50 16 C67 20 75 36 74 54 C74 66 70 76 62 82 H38 C30 76 26 66 26 54 C25 36 33 20 50 16 Z" class="f"/><path d="M50 30 C60 34 64 44 63 54 C62 64 57 70 50 73 C43 70 38 64 37 54 C36 44 40 34 50 30 Z" class="h"/><path d="M42 52 l6 3 M58 52 l-6 3" class="s t"/>',
  'Réglages': '<path d="M50 16 L55 27 L66 22 L67 34 L79 36 L73 46 L83 53 L72 59 L75 71 L63 70 L58 81 L50 73 L42 81 L37 70 L25 71 L28 59 L17 53 L27 46 L21 36 L33 34 L34 22 L45 27 Z" class="f"/><circle cx="50" cy="49" r="11" class="h"/>',
  Aigle: '<path d="M14 50 C28 30 40 26 50 26 C60 26 72 30 86 50 C72 68 60 73 50 73 C40 73 28 68 14 50 Z" class="s n w"/><circle cx="50" cy="50" r="13" class="f"/><path d="M50 40 V60" class="d w"/><path d="M26 28 L20 18 M50 20 V10 M74 28 L80 18" class="s t"/>',
  'Appât': '<path d="M36 74 L24 62 L30 46 L46 40 L62 48 L64 64 L54 76 Z" class="f"/><path d="M30 46 L44 56 L64 64 M44 56 L36 74 M44 56 L46 40" class="d"/><path d="M64 34 C70 36 74 41 75 47 M67 22 C78 25 86 34 87 45" class="s w"/>',
  Dos: '<path d="M26 82 L62 28" class="s w"/><path d="M53 16 C67 12 81 22 82 38 C73 36 67 39 62 43 L50 33 Z" class="f"/><path d="M28 24 A28 28 0 0 0 24 52 M24 52 l-7 -7 M24 52 l7 -7 M72 76 A28 28 0 0 0 78 58" class="s t"/>',
  Place: '<path d="M28 80 V40 H34 V34 H28 V24 H36 V30 H44 V24 H56 V30 H64 V24 H72 V34 H66 V40 H72 V80 H58 V66 a8 8 0 0 0 -16 0 V80 Z" class="f"/><path d="M45 44 h10" class="d w"/>',
};
const css = `.f{fill:url(#or);stroke:#2a1608;stroke-width:1.6;stroke-linejoin:round}.o{stroke-width:2.5}.s{fill:none;stroke:url(#or2);stroke-linecap:round;stroke-linejoin:round}.w{stroke-width:5}.t{stroke-width:3.4;opacity:.85}.n{fill:none}.d{fill:none;stroke:#4a2a10;stroke-width:2;stroke-linecap:round}.d.w{stroke-width:3.4}.h{fill:#120c0c;stroke:#4a2a10;stroke-width:1.5}.r{fill:#c2261c;stroke:#ff8a5a;stroke-width:1.2}`;
const defs = `<defs><linearGradient id="or" x1="0" y1="0" x2=".7" y2="1"><stop offset="0" stop-color="#fff0c4"/><stop offset=".45" stop-color="#e0ab5b"/><stop offset="1" stop-color="#96591f"/></linearGradient>
<linearGradient id="or2" gradientUnits="userSpaceOnUse" x1="15" y1="10" x2="80" y2="90"><stop offset="0" stop-color="#fff0c4"/><stop offset=".5" stop-color="#e0ab5b"/><stop offset="1" stop-color="#a8682a"/></linearGradient>
<radialGradient id="fond" cx=".5" cy=".32" r=".75"><stop offset="0" stop-color="#4a2220"/><stop offset=".5" stop-color="#1f1214"/><stop offset="1" stop-color="#0a0809"/></radialGradient>
<linearGradient id="fer" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#a9a6a4"/><stop offset=".35" stop-color="#5c5858"/><stop offset=".7" stop-color="#2b292b"/><stop offset="1" stop-color="#4b4647"/></linearGradient>
<linearGradient id="fer2" x1="0" y1="1" x2="0" y2="0"><stop offset="0" stop-color="#8b8683"/><stop offset="1" stop-color="#1b191b"/></linearGradient>
<filter id="usure" x="-5%" y="-5%" width="110%" height="110%"><feTurbulence type="fractalNoise" baseFrequency=".09" numOctaves="4" seed="7" result="n"/><feColorMatrix in="n" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 0 0 -2.2 1.35"/><feComposite in2="SourceGraphic" operator="in" result="t"/><feMerge><feMergeNode in="SourceGraphic"/><feMergeNode in="t"/></feMerge></filter>
<filter id="ombre" x="-30%" y="-30%" width="160%" height="160%"><feDropShadow dx="0" dy="2" stdDeviation="1.6" flood-color="#000" flood-opacity=".9"/></filter></defs>`;
const ring = (n, f) => Array.from({ length: n }, (_, i) => f(i * 360 / n, i)).join('');
const medal = big => `<g filter="url(#usure)">
${ring(big ? 8 : 4, (a, i) => `<path d="M100 3 L${big && i % 2 ? 106 : 109} 19 H${big && i % 2 ? 94 : 91} Z" transform="rotate(${a + (big ? 0 : 45)} 100 100)" fill="url(#fer)" stroke="#0c0a0b" stroke-width="1"/>`)}
<circle cx="100" cy="100" r="84" fill="url(#fer)" stroke="#0b090a" stroke-width="2"/><circle cx="100" cy="100" r="70" fill="url(#fer2)"/></g>
${ring(24, (a, i) => `<path d="${['M100 24 v8 M97 26 l6 4', 'M98 24 v8 M98 26 l5 3', 'M100 24 v8 M97 31 l6 -4'][i % 3]}" transform="rotate(${a} 100 100)" stroke="#e8a24e" stroke-opacity=".75" stroke-width="1.7" fill="none"/>`)}
<circle cx="100" cy="100" r="66" fill="url(#fond)" stroke="#d79a4c" stroke-width="2.2"/><circle cx="100" cy="100" r="61" fill="none" stroke="#d79a4c" stroke-opacity=".3"/>
${ring(4, a => `<circle cx="100" cy="23.5" r="4.6" transform="rotate(${a + (big ? 22.5 : 0)} 100 100)" fill="#c9c3bc" stroke="#141112" stroke-width="1.6"/>`)}`;
const page = (body, v = 200) => `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${v} ${v}" width="256" height="256"><style>${css}</style>${defs}${body}</svg>`;
const all = {};
for (const [k, g] of Object.entries(I)) all[k] = page(medal(['Lame', 'Lourd', 'Garde', 'Esquive'].includes(k)) + `<g transform="translate(34 34) scale(1.32)" filter="url(#ombre)">${g}</g>`);
all.socle = page(`<g filter="url(#usure)"><path fill-rule="evenodd" d="M100 10 a90 90 0 1 0 .01 0 Z M100 23 a77 77 0 1 1 -.01 0 Z" fill="url(#fer)" stroke="#0b090a" stroke-width="1.5"/></g><circle cx="100" cy="100" r="77" fill="#0a0809" fill-opacity=".45" stroke="#d79a4c" stroke-width="1.6"/>
${ring(32, (a, i) => `<path d="M100 13 v7" transform="rotate(${a} 100 100)" stroke="#e8a24e" stroke-opacity="${i % 4 ? .45 : 1}" stroke-width="${i % 4 ? 1.3 : 2.4}"/>`)}
${ring(4, a => `<path d="M100 34 l8 10 h-16 Z" transform="rotate(${a} 100 100)" fill="#d79a4c" fill-opacity=".55"/>`)}`);
all.pommeau = page(`<g filter="url(#usure)"><circle cx="100" cy="100" r="92" fill="url(#fer)" stroke="#0b090a" stroke-width="3"/><circle cx="100" cy="100" r="74" fill="url(#fer2)"/></g><circle cx="100" cy="100" r="66" fill="url(#fond)" stroke="#d79a4c" stroke-width="4"/>
<g filter="url(#ombre)" transform="translate(100 100)"><path d="M0 -44 L12 -12 L44 0 L12 12 L0 44 L-12 12 L-44 0 L-12 -12 Z" fill="#d79a4c" stroke="#2a1608" stroke-width="2"/><circle r="9" fill="#c2261c" stroke="#ffb27a" stroke-width="2"/></g>`);
all.braise = page(`<defs><radialGradient id="b"><stop offset=".62" stop-color="#ff7a2a" stop-opacity="0"/><stop offset=".8" stop-color="#ff8a35" stop-opacity=".95"/><stop offset="1" stop-color="#ff5a14" stop-opacity="0"/></radialGradient></defs><circle cx="100" cy="100" r="100" fill="url(#b)"/>`);
(async () => {
  const [dir, sheet] = process.argv.slice(2), b = await chromium.launch(), p = await b.newPage({ viewport: { width: 256, height: 256 } });
  const file = k => k.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase();
  for (const [k, s] of Object.entries(all)) { await p.setContent('<body style="margin:0;background:transparent">' + s); await p.screenshot({ path: `${dir}/${file(k)}.png`, omitBackground: true }); }
  if (sheet) { await p.setViewportSize({ width: 1330, height: 570 }); await p.setContent('<body style="margin:0;background:linear-gradient(#9fb4cc,#55606e);display:flex;flex-wrap:wrap;gap:8px">' + Object.values(all).map(s => s.replace(/id="(\w+)"/g, 'id="$1"').replace('width="256" height="256"', 'width="180" height="180"')).join('')); await p.screenshot({ path: sheet }); }
  await b.close();
})();
