"""Voix françaises des personnages : mixage. python outils/voix_fr.py toutes.json choix.json SORTIE
Les phrases sont dites par Kyutai TTS 1.6B (CC BY 4.0) avec les timbres de lecteurs français du jeu CML-TTS (CC BY 4.0).
toutes.json : {clé: [qui, texte]} ; choix.json : {clé: fichier wav retenu}. Ici : silences coupés, radio, salle, niveau, mp3.
TIMBRES : numéro du lecteur dans kyutai/tts-voices, dossier cml-tts/fr."""
import sys, json, subprocess, os
from concurrent.futures import ThreadPoolExecutor
TIMBRES = dict(nour="5476", sol="3267", alma="7400", reine="5207", tarek="928", vesk="7601", regent="4193", decompte="1406", pepin="10179", lise="5830")
TON = dict(pepin=3, decompte=-1.5, regent=-.6, nuit=-3)
RADIO = "highpass=f=260,lowpass=f=5200,aecho=0.9:0.4:12:0.1"; SALLE = "aecho=0.9:0.5:34|57:0.12|0.07"; HOLO = "aecho=0.85:0.7:9|19:0.3|0.18,highpass=f=140,lowpass=f=7000"
EFFET = dict(pepin="highpass=f=180,aecho=0.9:0.6:40|75:0.13|0.08", decompte="aecho=0.9:0.7:41|190:0.28|0.16",
             nuit="highpass=f=90,lowpass=f=5200,aecho=0.85:0.75:11|23|240:0.4|0.25|0.2")


def mixer(k, qui, wav, sortie):
    # les échos et le silence de fin viennent après la coupe ; un peu de radio seulement, pour garder la voix vivante
    d = TON.get(qui, 0); effet = EFFET.get(qui) or ("aecho=0.9:0.6:60|110:0.14|0.08" if k[0] in "iz" else RADIO if k[0] in "reu" else HOLO if k[0] in "vp" and qui in ("vesk", "alma") else SALLE)
    coupe = "silenceremove=start_periods=1:start_threshold=-46dB:start_silence=0.04,areverse,silenceremove=start_periods=1:start_threshold=-46dB:start_silence=0.12,areverse"
    suite = [coupe, "apad=pad_dur=0.35"] + ([f"rubberband=pitch={2 ** (d / 12):.4f}:formant=shifted"] if d else []) + [effet, "acompressor=threshold=-20dB:ratio=2:attack=8:release=160,loudnorm=I=-16:TP=-1.5:LRA=9,aresample=32000"]
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-af", ",".join(suite), "-ac", "1", "-b:a", "64k", os.path.join(sortie, k + ".mp3")], check=True)


if __name__ == "__main__":
    L, C = (json.load(open(a)) for a in sys.argv[1:3]); os.makedirs(sys.argv[3], exist_ok=True)
    with ThreadPoolExecutor(3) as e: list(e.map(lambda k: mixer(k, L[k][0], C[k], sys.argv[3]), C))
    print(len(C), "voix mixées")
