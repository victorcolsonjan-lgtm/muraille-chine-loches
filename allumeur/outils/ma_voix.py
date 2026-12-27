"""Met une vraie voix sur Sacha (et, plus grave, sur la Nuit, qui lui prend sa voix) : python outils/ma_voix.py DOSSIER_MODELES toutes.json enregistrement.m4a [autre.m4a…]
L'enregistrement contient les phrases dans n'importe quel ordre, séparées par un silence. Une phrase redite remplace la première prise. Whisper retrouve qui est quoi.
N'utiliser que la voix d'une personne qui l'a demandé. L'enregistrement complet et les phrases découpées ne vont jamais dans le dépôt (il est public) : SORTIE=autre dossier, puis mise en ligne directe."""
import sys, json, subprocess, os, difflib
import numpy as np
ici = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(ici, "../../vorakh-godot/tools/voix"))
import faire_voix as f
SORTIE = os.environ.get("SORTIE", os.path.join(ici, "../voix")); R = f.RATE
RADIO = "highpass=f=320,lowpass=f=3600,acrusher=bits=10:mix=0.18,aecho=0.9:0.4:12:0.15"; SALLE = "aecho=0.9:0.5:34|57:0.15|0.09"; DEHORS = "aecho=0.9:0.6:60|110:0.2|0.13"
NUIT = "highpass=f=90,lowpass=f=4600,acrusher=bits=9:mix=0.16,aecho=0.85:0.75:11|23|240:0.45|0.3|0.22"
L = {k: v for k, v in json.load(open(sys.argv[2])).items() if v[0] in ("sacha", "nuit")}
def morceaux(x):  # les bouts de parole, séparés par au moins 0,3 s de silence
    n = int(.02 * R); e = np.sqrt([np.mean(x[i:i + n] ** 2) + 1e-12 for i in range(0, len(x) - n, n)]); s = max(np.percentile(e, 15) * 3, np.percentile(e, 95) * .06); o = []; d = None; z = 0
    for i, v in enumerate(e):
        if v > s: d = i if d is None else d; z = 0
        elif d is not None:
            z += 1
            if z > 15:
                if i - z - d > 6: o.append((d, i - z))
                d = None
    if d is not None: o.append((d, len(e)))
    return [(max(0, a * n - int(.08 * R)), min(len(x), b * n + int(.16 * R))) for a, b in o]
mieux = {}; CHOIX = json.load(open(os.environ["CHOIX"])) if "CHOIX" in os.environ else None  # {"clé": [début, fin] en secondes} : découpe à la main, sans reconnaissance
for chemin in sys.argv[3:]:
    b = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", chemin, "-vn", "-ac", "1", "-ar", str(R), "-af", "highpass=f=70,afftdn=nf=-28", "-f", "f32le", "-"], capture_output=True, check=True).stdout
    x = np.frombuffer(b, "<f4")
    if CHOIX:
        for k, (a, c) in CHOIX.items(): y = x[int(a * R):int(c * R)].copy(); n = int(.02 * R); y[:n] *= np.linspace(0, 1, n); y[-n:] *= np.linspace(1, 0, n); mieux[k] = (1, y, 0)
        continue
    M = morceaux(x); T = ["".join(f.plat(f.relire(x[a:b]))) for a, b in M]; print(f"{chemin} : {len(x) / R:.0f} s, {len(M)} morceaux", flush=True)
    for k, (_, t) in L.items():
        c = "".join(f.plat(t))
        for i in range(len(M)):
            for j in range(i, min(len(M), i + 8)):
                if M[j][1] - M[i][0] > 25 * R: break
                q = difflib.SequenceMatcher(None, c, "".join(T[i:j + 1]), False).ratio()
                if q > .62 and q >= mieux.get(k, (0,))[0] - (.06 if k in mieux and M[i][0] > mieux[k][2] else 0): mieux[k] = (q, x[M[i][0]:M[j][1]], M[i][0])
for k, (q, y, _) in mieux.items():
    nuit = L[k][0] == "nuit"; effet = NUIT if nuit else DEHORS if k[0] in "iz" else RADIO if k[0] in "re" else SALLE
    suite = ["apad=pad_dur=0.35"] + (["rubberband=pitch=0.8409" if f.RB else f"asetrate={int(R * .8409)},aresample={R},atempo=1.189"] if nuit else []) + [effet, "acompressor=threshold=-22dB:ratio=3:attack=8:release=160,loudnorm=I=-16:TP=-1.5:LRA=9,aresample=32000"]
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(R), "-ac", "1", "-i", "-", "-af", ",".join(suite), "-ac", "1", "-b:a", "64k", os.path.join(SORTIE, k + ".mp3")], input=y.astype("<f4").tobytes(), check=True)
    print(f"{q:.2f} {k} : {L[k][1]}")
print("Manquent :", ", ".join(f"{k} « {v[1]} »" for k, v in L.items() if k not in mieux) or "rien")
