"""Version téléphone : export Godot, retouches du moteur JS, découpe des gros fichiers.
python3 tools/web/construire.py <godot> <dossier de sortie>"""
import json, os, shutil, subprocess, sys
from pathlib import Path
godot, out = sys.argv[1], Path(sys.argv[2])
here = Path(__file__).parent
raw = out / 'brut'
site = out / 'site'
for d in (raw, site):
    shutil.rmtree(d, ignore_errors=True); d.mkdir(parents=True)
subprocess.run([godot, '--headless', '--path', str(here.parent.parent), '--export-release', 'Web mobile', str(raw / 'index.html')], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
js = (raw / 'index.js').read_text()
def swap(a, b):
    global js
    assert js.count(a) == 1, (js.count(a), a)
    js = js.replace(a, b)
swap('width=Math.floor(window.innerWidth*scale);height=Math.floor(window.innerHeight*scale)', 'const vs=window.vorakhSize();width=Math.floor(vs[0]*scale);height=Math.floor(vs[1]*scale)')
swap('computePosition:function(evt,rect){', 'computePosition:function(evt,rect){return window.vorakhPoint(evt,GodotConfig.canvas);')
swap('hidpi?window.devicePixelRatio||1:1', 'hidpi?Math.min(2,window.devicePixelRatio||1):1')  # un écran x3 coûterait plus du double
(site / 'index.js').write_text(js)
for f in raw.glob('*.worklet.js'):
    shutil.copy(f, site)
parts, sizes, PIECE = {}, {}, 24 * 1024 * 1024
for name in ('index.pck', 'index.wasm'):
    data = (raw / name).read_bytes()
    sizes[name] = len(data)
    parts[name] = []
    for i in range(0, len(data), PIECE):
        piece = f"{name.split('.')[1]}{i // PIECE}.bin"
        (site / piece).write_bytes(data[i:i + PIECE])
        parts[name].append(piece)
page = (here / 'page.html').read_text()
for a, b in (('__PARTS__', json.dumps(parts)), ('__SIZES__', json.dumps(sizes)), ('__MO__', str(round(sum(sizes.values()) / 1e6)))):
    page = page.replace(a, b)
(site / 'index.html').write_text(page)
print(sizes, sorted(os.listdir(site)))
