"""Fabrique les voix du jeu à partir de data/narration.json : audio/voix/*.ogg et la bande de l'ouverture (voix, vent, coups, cloche).
Moteur : Supertonic 3 (code MIT, modèle OpenRAIL-M) par sherpa-onnx ; relecture : Whisper base. Rien de tout cela n'entre dans le jeu, seuls les sons.
  pip install sherpa-onnx numpy ; archives sherpa-onnx-supertonic-3-tts-int8-2026-05-11 et sherpa-onnx-whisper-base (versions de k2-fsa/sherpa-onnx)
  python3 tools/voix/faire_voix.py DOSSIER_MODELES lignes [part/parts] | ouverture"""
import sherpa_onnx, numpy as np, json, os, re, subprocess, sys, unicodedata, difflib, wave
M = sys.argv[1] + "/"; S = M + "sherpa-onnx-supertonic-3-tts-int8-2026-05-11/"; W = M + "sherpa-onnx-whisper-base/base-"
RATE = 44100
# voix : timbre du moteur, débit, hauteur (demi-tons), effet ffmpeg
SALLE = "aecho=0.9:0.55:38|61:0.16|0.10"
VOIX = {
 "recit": (6, .84, 0, SALLE), "beatrice": (4, .86, 0, "aecho=0.85:0.7:29|47|83:0.35|0.28|0.2"), "eldrin": (9, .86, -1, SALLE),
 "alaric": (7, .9, -2, "aecho=0.85:0.6:14|23:0.4|0.25,highpass=f=140"), "grum": (8, .96, -3, SALLE), "voyant": (5, .8, -1, "aecho=0.85:0.65:70|130:0.3|0.2"),
 "erudit": (5, 1.05, 2, SALLE), "ignis": (9, .84, -4, SALLE + ",bass=g=4"), "aria": (2, .92, 0, "aecho=0.88:0.6:22|180:0.3|0.16"),
 "penitent": (8, .8, -2, "aecho=0.85:0.7:90|210:0.3|0.22"), "observateur": (6, .8, -4, "aecho=0.8:0.8:17|31|53|230:0.5|0.45|0.4|0.25,bass=g=5"),
 "automate": (0, .84, 1, "aecho=0.85:0.75:7|11:0.55|0.4,highpass=f=220"),
 "femme_grave": (4, .84, -2, SALLE), "femme_dure": (0, .9, -2, SALLE), "homme_use": (5, .84, -2, SALLE), "homme_dur": (7, .88, -1, SALLE), "colosse": (8, .86, -5, SALLE + ",bass=g=3"), "creux": (9, .84, 1, "aecho=0.85:0.7:26|44|160:0.4|0.3|0.2,highpass=f=170"),
}
_tts = _asr = None
def tts():
    global _tts
    if _tts is None:
        _tts = sherpa_onnx.OfflineTts(sherpa_onnx.OfflineTtsConfig(model=sherpa_onnx.OfflineTtsModelConfig(num_threads=1, supertonic=sherpa_onnx.OfflineTtsSupertonicModelConfig(
            duration_predictor=S + "duration_predictor.int8.onnx", text_encoder=S + "text_encoder.int8.onnx", vector_estimator=S + "vector_estimator.int8.onnx", vocoder=S + "vocoder.int8.onnx",
            tts_json=S + "tts.json", unicode_indexer=S + "unicode_indexer.bin", voice_style=S + "voice.bin"))))
    return _tts
def relire(x):
    global _asr
    if _asr is None:
        _asr = sherpa_onnx.OfflineRecognizer.from_whisper(encoder=W + "encoder.int8.onnx", decoder=W + "decoder.int8.onnx", tokens=W + "tokens.txt", language="fr", task="transcribe", num_threads=1)
    s = _asr.create_stream(); s.accept_waveform(RATE, np.pad(x, (int(.3 * RATE), int(3.5 * RATE))).astype(np.float32)); _asr.decode_stream(s); return s.result.text
CHIFFRES = {"40": "quarante", "11": "onze", "10": "dix", "6": "six", "5": "cinq", "3": "trois", "2": "deux", "1": "un"}
def plat(t): return [CHIFFRES.get(m, m) for m in re.sub(r"[^a-z0-9 ]", " ", unicodedata.normalize("NFD", t.lower()).encode("ascii", "ignore").decode()).split()]
def net(x, seuil=.012):
    k = np.where(np.abs(x) > seuil)[0]
    return x[max(0, k[0] - 900):k[-1] + 3500] if len(k) else x
def phrase(t, voix):
    sid, debit, *_ = VOIX[voix]; mieux = (-1, None, "")
    for essai in range(6):
        g = sherpa_onnx.GenerationConfig(); g.sid = sid; g.speed = debit * (1, .95, 1.06, 1.0, .9, 1.1)[essai]; g.num_steps = (18, 24, 18, 32, 24, 32)[essai]; g.extra["lang"] = "fr"
        x = net(np.array(tts().generate(t, g).samples)); lu = relire(x)
        note = difflib.SequenceMatcher(None, "".join(plat(t)), "".join(plat(lu))).ratio()
        if note > mieux[0]: mieux = (note, x, lu)
        if note > .93: break
    return mieux
def ecrire(x, chemin, demi=0, effet="", debit="64k", queue=.5):
    f = "%.4f" % 2 ** (demi / 12); suite = [f"apad=pad_dur={queue}"]
    if demi: suite.append(f"rubberband=pitch={f}" if RB else f"asetrate={int(RATE * float(f))},aresample={RATE},atempo={1 / float(f):.4f}")
    if effet: suite.append(effet)
    suite.append("acompressor=threshold=-20dB:ratio=2.5:attack=8:release=160,loudnorm=I=-17:TP=-1.5:LRA=9,aresample=44100")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-af", ",".join(suite), "-ac", "1", "-c:a", "libvorbis", "-b:a", debit, chemin], input=x.astype("<f4").tobytes(), check=True)
RB = " rubberband " in subprocess.run(["ffmpeg", "-hide_banner", "-filters"], capture_output=True, text=True).stdout
def nom(i): return i.replace("/", "_")

def lignes(part):
    a, n = map(int, part.split("/")); os.makedirs("audio/voix", exist_ok=True)
    L = json.load(open("data/narration.json"))["lignes"]
    for i, l in [q for q in L.items() if len(sys.argv) < 5 or q[0] in sys.argv[4:]][a::n]:
        pire, x, lu = phrase(l["texte"], l["voix"])
        ecrire(x, f"audio/voix/{nom(i)}.ogg", *VOIX[l["voix"]][2:])
        print(f"{pire:.2f} {i} : {l['texte']}" + ("" if pire > .9 else f"\n        entendu : {lu}"), flush=True)

# ---- bruitages
rng = np.random.default_rng(11)
def bruit(s, bas, haut):
    n = int(s * RATE); f = np.fft.rfft(rng.standard_normal(n)); w = np.fft.rfftfreq(n, 1 / RATE)
    f *= 1 / (1 + (bas / np.maximum(w, 1)) ** 4) / (1 + (w / haut) ** 4); x = np.fft.irfft(f, n); return x / np.abs(x).max()
def lent(s, pas):
    k = rng.random(int(s / pas) + 3); return np.interp(np.arange(int(s * RATE)) / RATE / pas, np.arange(len(k)), k)
def vent(s): return bruit(s, 90, 520) * (.25 + .75 * lent(s, 2.6)) + .35 * bruit(s, 600, 1500) * lent(s, 1.7) ** 3
def coup(poids=1.0):
    t = np.arange(int(RATE * 1.4)) / RATE
    return poids * (np.sin(2 * np.pi * (62 * t + 5 * (1 - np.exp(-t * 30)))) * np.exp(-t * 9) + .5 * bruit(1.4, 80, 700) * np.exp(-t * 22) + .18 * np.sin(2 * np.pi * 171 * t) * np.exp(-t * 16))
def hache():
    t = np.arange(int(RATE * 1.6)) / RATE
    return np.pad(coup(.9), (0, len(t) - int(RATE * 1.4))) + .55 * bruit(1.6, 900, 5200) * np.exp(-t * 34) + .10 * np.sin(2 * np.pi * 1870 * t) * np.exp(-t * 7) + .3 * bruit(1.6, 300, 1600) * np.exp(-t * 8) * (rng.random(len(t)) > .6)
def cloche(hz=98, s=9.0):
    t = np.arange(int(RATE * s)) / RATE
    return sum(a * np.sin(2 * np.pi * hz * k * t + p) * np.exp(-t * d) for k, a, d, p in ((.5, .5, .35, 0), (1, 1, .5, 1), (1.19, .6, .7, 2), (1.5, .35, .9, 0), (2, .5, 1.1, 1), (2.74, .28, 1.8, 2), (4.1, .16, 3, 0)))
def salle(x, s=2.4, part=.3):
    n = int(RATE * s); r = bruit(s, 120, 3000) * np.exp(-np.arange(n) / RATE * 2.6); L = len(x) + n
    y = np.fft.irfft(np.fft.rfft(x, L) * np.fft.rfft(r, L), L); y *= np.abs(x).max() / np.abs(y).max(); return np.pad(x, (0, n)) + part * y
def poser(piste, x, a, v=1.0):
    i = int(a * RATE); x = x[:max(0, len(piste) - i)]; piste[i:i + len(x)] += v * x

def ouverture():
    d = json.load(open("data/narration.json")); P = d["ouverture"]["phrases"]; voix = []; a = 6.4
    for p in P:
        note, x, lu = phrase(p["texte"], "recit"); x = x / np.sqrt(np.mean(x[np.abs(x) > .02] ** 2)) * .15
        if p["jeu"] == "murmuré": x = .6 * x
        p["a"] = round(a, 2); p["duree"] = round(len(x) / RATE, 2); voix.append((a, x)); a += len(x) / RATE + p["apres"]
        print(f"{note:.2f} {p['a']:6.2f} s  {p['texte']}" + ("" if note > .9 else f"   entendu : {lu}"), flush=True)
    fin = a + 2.2; piste = np.zeros(int(fin * RATE)); n = len(piste)
    poser(piste, vent(fin), 0, .10); t = np.arange(n) / RATE
    piste += .05 * np.sin(2 * np.pi * 41 * t) * (.6 + .4 * np.sin(2 * np.pi * t / 11)) + .025 * np.sin(2 * np.pi * 61.5 * t) * lent(fin, 5)[:n]
    A = [p["a"] for p in P]; E = [p["a"] + p["duree"] for p in P]
    for k, s in enumerate((1.0, 2.1, 3.2)): poser(piste, salle(coup(), 2.8, .5), s, .55 - .06 * k)            # trois coups dans le noir
    poser(piste, salle(cloche()), 4.4, .10)                                                                       # minuit
    for k in range(4): poser(piste, salle(coup(.8), 2.2, .7), E[3] + .15 + k * .52, .30 - .05 * k)              # le monstre frappe
    poser(piste, salle(coup(1.2), 3.2, .8), E[4] + .25, .55)                                                       # la porte se referme sur les enfants
    poser(piste, salle(cloche(73, 11)), E[5] + .3, .10)
    for s in (E[6] - .4,): poser(piste, bruit(5, 200, 1800) * np.clip(np.arange(5 * RATE) / RATE / 1.2, 0, 1) * np.exp(-np.arange(5 * RATE) / RATE * .7), s, .10)  # le brasier prend
    for k in range(8): poser(piste, salle(bruit(.35, 250, 2400) * np.exp(-np.arange(int(.35 * RATE)) / RATE * 16), 1.0, .2), A[7] + .3 + k * .78, .10)            # pas dans la neige
    poser(piste, salle(coup(1.3), 3.5, .8), E[-1] + .7, .80)                                                    # le dernier coup : on passe au jeu
    fx = np.concatenate([np.linspace(0, 1, RATE), np.ones(n - 2 * RATE), np.linspace(1, 0, RATE)])
    creux = np.ones(n)
    for (s, x) in voix: creux[int(max(0, s - .25) * RATE):int(s * RATE) + len(x)] = .62
    creux = np.convolve(creux, np.ones(6000) / 6000, "same"); piste *= creux * fx
    for (s, x) in voix: poser(piste, salle(x, 1.6, .10), s, 1.0)
    d["ouverture"]["duree"] = round(fin, 2); json.dump(d, open("data/narration.json", "w"), ensure_ascii=False, indent=1)
    piste = np.tanh(piste * 1.5) / 1.5
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-af", "loudnorm=I=-18:TP=-1.5:LRA=14,aresample=44100", "-c:a", "libvorbis", "-b:a", "96k", "audio/voix/ouverture.ogg"], input=piste.astype("<f4").tobytes(), check=True)
    print("ouverture : %.1f s" % fin)
if __name__ == "__main__":
    lignes(sys.argv[3] if len(sys.argv) > 3 else "0/1") if sys.argv[2] == "lignes" else ouverture()
