"""Fabrique les voix : python outils/voix.py DOSSIER_MODELES lignes.json part/parts
Timbres de synthèse Supertonic 3 (pas de vraie personne), relus par Whisper pour vérifier que chaque mot est bien dit."""
import sys, json, subprocess, os
ici = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(ici, "../../vorakh-godot/tools/voix"))
import faire_voix as f
RADIO = "highpass=f=320,lowpass=f=3600,acrusher=bits=10:mix=0.18,aecho=0.9:0.4:12:0.15"; SALLE = "aecho=0.9:0.5:34|57:0.15|0.09"; HOLO = "aecho=0.85:0.7:9|19:0.4|0.25,highpass=f=170,lowpass=f=5200"
f.VOIX.update(nour=(4, .98, 0), sol=(2, 1.04, 1), vesk=(7, .88, -2), regent=(8, .84, -4), reine=(0, .92, -1), sacha=(5, .98, 0), alma=(1, .9, 0), maman=(1, .84, -1), bord=(1, .95, 0), pepin=(1, 1.06, 5), nuit=(5, .84, -3), tarek=(8, 1.1, 0), decompte=(7, .78, -5))
L = json.load(open(sys.argv[2])); a, n = map(int, sys.argv[3].split("/"))
for i, (qui, texte) in list(L.items())[a::n]:
    note, x, lu = f.phrase(texte, qui); d = f.VOIX[qui][2]; effet = RADIO if i[0] in "irez" else HOLO if i[0] in "vp" and qui in ("vesk", "alma") else SALLE
    if i[0] in "iz": effet = "aecho=0.9:0.6:60|110:0.2|0.13"
    if qui == "bord": effet = "highpass=f=380,lowpass=f=3400,acrusher=bits=8:mix=0.25,aecho=0.9:0.6:18|130:0.3|0.25"
    if qui == "nuit": effet = "highpass=f=90,lowpass=f=4600,acrusher=bits=9:mix=0.16,aecho=0.85:0.75:11|23|240:0.45|0.3|0.22"  # la voix de Sacha, plus basse et creuse
    if qui == "pepin": effet = "highpass=f=180,aecho=0.9:0.6:40|75:0.16|0.1"  # un petit soleil, tout près
    if qui == "decompte": effet = "highpass=f=55,lowpass=f=4600,acrusher=bits=9:mix=0.2,aecho=0.9:0.7:14|41|190:0.42|0.25|0.2"  # une voix de machine, dans une grande salle
    suite = ["apad=pad_dur=0.35"] + ([f"rubberband=pitch={2 ** (d / 12):.4f}"] if d and f.RB else []) + [effet, "acompressor=threshold=-20dB:ratio=2.5:attack=8:release=160,loudnorm=I=-16:TP=-1.5:LRA=9,aresample=32000"]
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(f.RATE), "-ac", "1", "-i", "-", "-af", ",".join(suite), "-ac", "1", "-b:a", "56k", os.path.join(ici, f"../voix/{i}.mp3")], input=x.astype("<f4").tobytes(), check=True)
    print(f"{note:.2f} {i} : {texte}" + ("" if note > .9 else f"\n     entendu : {lu}"), flush=True)
