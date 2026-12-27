"""Voix des personnages : mise au net et mixage. python outils/voix_fr.py toutes.json choix.json SORTIE
Les répliques des compagnons sont jouées par Chatterbox multilingue (licence MIT), émotion par émotion, avec les timbres
de lecteurs français du jeu CML-TTS (CC BY 4.0, dépôt kyutai/tts-voices). TIMBRES : numéro du lecteur.
toutes.json : {clé: [qui, texte]} ; choix.json : {clé: fichier wav retenu}. emo.py, à côté du json, donne l'émotion de chaque clé.
Net : le spectre de chaque réplique est ramené vers celui d'une voix bien enregistrée. Ni écho ni radio étouffée : on doit comprendre et ressentir."""
import sys, json, subprocess, os
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from scipy.signal import firwin2, fftconvolve
TIMBRES = dict(nour="5476", sol="3267", alma="7400", reine="5207", tarek="928", vesk="7601", regent="4193", decompte="1406", pepin="10179", lise="5830")
TON = dict(pepin=3, decompte=-1.5, regent=-.6, nuit=-3); SR = 32000
FQ = np.array([0, 90, 200, 550, 1150, 2000, 3250, 5000, 7000, 9500, 12000, 16000]); CIBLE = np.array([-30, -2, 3, 0, -11, -15, -16, -19, -22, -27, -34, -46.])
FORCE = dict(cri=-14.5, colere=-15, triste=-17.5, tendre=-17, menace=-15.5, peur=-16.5)  # un cri est plus fort qu'une confidence
RADIO = "highpass=f=190,lowpass=f=8500,aecho=1:0.18:9:0.1"  # la radio de bord : à peine marquée
EFFET = dict(decompte="aecho=1:0.4:41|170:0.22|0.1", nuit="aecho=1:0.5:11|230:0.3|0.16", regent="aecho=1:0.25:53:0.12")


def lire(f): return np.frombuffer(subprocess.run(["ffmpeg", "-loglevel", "error", "-i", f, "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout, "<f4").astype(float)


def bandes(x):
    n = 1024; F = np.array([np.abs(np.fft.rfft(x[i:i + n] * np.hanning(n))) ** 2 for i in range(0, max(1, len(x) - n), 512)]); e = F.sum(1); v = F[e >= np.percentile(e, 55)].mean(0) + 1e-14; fr = np.fft.rfftfreq(n, 1 / SR)
    o = np.array([10 * np.log10(v[(fr >= f * .78) & (fr <= max(f * 1.28, 60))].mean()) for f in FQ]); return o - o[3]


def net(x, force=.85, haut=20):
    g = np.clip((CIBLE - bandes(x)) * force, -6, haut); g[0] = -40; g[1] = min(g[1], 2); g[-1] = min(g[-1], g[-2])
    g = np.concatenate([g[:4], np.convolve(np.r_[g[3], g[4:], g[-1]], [.2, .6, .2], "valid")]); return fftconvolve(x, firwin2(769, FQ / (SR / 2), 10 ** (g / 20)), "same")


def mixer(k, qui, wav, sortie, emotion="simple"):
    x = net(lire(wav)); x = (x * .7 / max(1e-6, np.abs(x).max())).astype("<f4"); d = TON.get(qui, 0); effet = EFFET.get(qui) or (RADIO if k[0] in "reu" and qui != "sacha" else None)
    coupe = "silenceremove=start_periods=1:start_threshold=-44dB:start_silence=0.05,areverse,silenceremove=start_periods=1:start_threshold=-44dB:start_silence=0.12,areverse"
    suite = ["afftdn=nr=12:nf=-50", "deesser=i=.3", coupe, "apad=pad_dur=0.3"] + ([f"rubberband=pitch={2 ** (d / 12):.4f}:formant=shifted"] if d else []) + ([effet] if effet else []) + [f"acompressor=threshold=-18dB:ratio=2:attack=12:release=180,loudnorm=I={FORCE.get(emotion, -16)}:TP=-1.5:LRA=14,aresample={SR}"]
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-af", ",".join(suite), "-ac", "1", "-b:a", "72k", os.path.join(sortie, k + ".mp3")], input=x.tobytes(), check=True)


if __name__ == "__main__":
    L, C = (json.load(open(a)) for a in sys.argv[1:3]); os.makedirs(sys.argv[3], exist_ok=True)
    try: sys.path.insert(0, os.path.dirname(os.path.abspath(sys.argv[1]))); from emo import emo
    except ImportError: emo = lambda k: "simple"
    with ThreadPoolExecutor(3) as e: list(e.map(lambda k: mixer(k, L[k][0], C[k], sys.argv[3], emo(k)), C))
    print(len(C), "voix mixées")
