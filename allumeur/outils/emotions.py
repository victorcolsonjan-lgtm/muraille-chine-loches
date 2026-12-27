"""Musique des dialogues importants : un thème court par émotion. python outils/emotions.py SORTIE
Compositions originales ; instruments de FluidR3_GM (licence MIT, paquet fluid-soundfont-gm), joués par fluidsynth."""
import sys, os, struct, subprocess, random
SF = "/usr/share/sounds/sf2/FluidR3_GM.sf2"; TPQ = 480
N = {n: i for i, n in enumerate("C C# D D# E F F# G G# A A# B".split())}
def h(s): return N[s[:-1]] + 12 * (int(s[-1]) + 1)
def vlq(n):
    b = [n & 127]
    while n := n >> 7: b.append(n & 127 | 128)
    return bytes(reversed(b))
class Partition:
    def __init__(s, bpm): s.ev = []; s.bpm = bpm; s.c = 0; random.seed(5)
    def piste(s, prog, vol=100, pan=64, rev=80):
        c = s.c; s.c += 1 + (s.c == 8); s.ev += [(0, bytes([0xC0 | c, prog])), (0, bytes([0xB0 | c, 7, vol])), (0, bytes([0xB0 | c, 10, pan])), (0, bytes([0xB0 | c, 91, rev]))]; return c
    def note(s, c, n, t, d, v):  # un peu de jeu humain : jamais pile sur le temps, jamais la même force
        n = h(n) if isinstance(n, str) else n; a = max(0, int((t + random.uniform(-.012, .018)) * TPQ)); v = max(1, min(127, int(v + random.uniform(-5, 5))))
        s.ev += [(a, bytes([0x90 | c, n, v])), (a + int(d * TPQ), bytes([0x80 | c, n, 0]))]
    def nuance(s, c, t0, t1, a, b):  # crescendo
        for i in range(25): s.ev.append((int((t0 + (t1 - t0) * i / 24) * TPQ), bytes([0xB0 | c, 11, int(a + (b - a) * i / 24)])))
    def ecrire(s, f):
        o = vlq(0) + b"\xff\x51\x03" + struct.pack(">I", int(6e7 / s.bpm))[1:]; t = 0
        for a, b in sorted(s.ev, key=lambda e: (e[0], e[1][0] >> 4 == 9)): o += vlq(a - t) + b; t = a
        o += vlq(0) + b"\xff\x2f\x00"; open(f, "wb").write(b"MThd" + struct.pack(">IHHH", 6, 0, 1, TPQ) + b"MTrk" + struct.pack(">I", len(o)) + o)
PIANO, CORDES, TREM, VIOLON, CELLO, COR, CHOEUR, TIMB, HARPE, BASSE, PIZZ, CLAR = 0, 48, 44, 40, 42, 60, 52, 47, 46, 43, 45, 71
def nappe(p, c, acc, t, d, v):
    for n in acc.split(): p.note(c, n, t, d * 1.02, v)
def melo(p, c, m, v):  # "note:début:durée"
    for x in m.split(): n, t, d = x.split(":"); p.note(c, n, float(t), float(d), v)
def triste():
    p = Partition(58); pi = p.piste(PIANO, 105); co = p.piste(CORDES, 62, 54); ce = p.piste(CELLO, 88, 76)
    for i, (b, a) in enumerate([("D3 A3", "F4"), ("A#2 F3", "D4"), ("G2 D3", "A#3"), ("A2 E3", "C#4"), ("D3 A3", "F4"), ("A#2 F3", "D4"), ("G2 D3", "A#3"), ("A2 E3", "C#4")]):
        q = b.split(); [p.note(pi, n, i * 4 + k, 3.4 - k * .6, 50) for k, n in enumerate(q + [a, q[1]])]
        if i > 1: nappe(p, co, b + " " + a, i * 4, 4, 46)
    melo(p, pi, "A4:1:2 F5:3:1 E5:4:3 D5:7:1 D5:8:2 A#4:10:2 A4:12:3.5 A4:17:1 D5:18:1 F5:19:1 F5:20:2 E5:22:1 D5:23:1 A#4:24:3 D5:27:1 C#5:28:4", 66)
    melo(p, ce, "D3:8:4 E3:12:4 F3:16:3 E3:19:1 D3:20:4 G3:24:3 F3:27:1 E3:28:4", 62); return p
def tendre():
    p = Partition(66); ha = p.piste(HARPE, 84, 46); co = p.piste(CORDES, 72, 58); vi = p.piste(VIOLON, 66, 78); pi = p.piste(PIANO, 92)
    A = ["F2 C3 A3 C4 F4", "D2 A2 F3 A3 D4", "A#2 F3 A#3 D4 F4", "C3 G3 C4 E4 G4"] * 2
    for i, a in enumerate(A):
        n = a.split(); [p.note(ha, n[[0, 1, 2, 3, 4, 3, 2, 1][k]], i * 4 + k * .5, 1.6, 52 + (k == 0) * 10) for k in range(8)]; nappe(p, co, " ".join(n[1:4]), i * 4, 4, 48 + (i > 3) * 8)
    melo(p, pi, "A4:0:1.5 C5:1.5:.5 F5:2:2 E5:4:1 D5:5:1 A4:6:2 A#4:8:1.5 D5:9.5:.5 F5:10:2 G5:12:3 E5:15:1", 68)
    melo(p, vi, "A5:16:3 G5:19:1 F5:20:3 D5:23:1 F5:24:2 G5:26:1 A5:27:1 G5:28:4", 60); p.nuance(vi, 16, 28, 70, 115); return p
def menace():
    p = Partition(72); ba = p.piste(BASSE, 112, 60); tr = p.piste(TREM, 82, 74); ch = p.piste(CHOEUR, 70, 50, 110); ti = p.piste(TIMB, 100); co = p.piste(COR, 74, 40)
    for i, (b, t, k) in enumerate([("D2", "D3 G#3", "D3 F3"), ("D2", "D3 A3", "D3 F3"), ("C#2", "C#3 G3", "C#3 E3"), ("C2", "C3 F#3", "C3 D#3")] * 2):
        p.note(ba, b, i * 4, 3.9, 84); nappe(p, tr, t, i * 4, 4, 52 + i * 3); nappe(p, ch, k + (" A3" if i > 3 else ""), i * 4, 4, 58); p.note(ti, "D2", i * 4, 1, 74 + i * 3); p.note(ti, "D2", i * 4 + (2.5 if i % 2 else 3.5), .5, 58)
    melo(p, co, "D3:8:3 D#3:11:1 D3:12:4 A3:20:2 G#3:22:2 F3:24:3 D#3:27:1 D3:28:4", 72); p.nuance(tr, 0, 30, 50, 120); return p
def heros():
    p = Partition(104); os_ = p.piste(CORDES, 92, 56); ba = p.piste(BASSE, 110, 70); co = p.piste(COR, 108, 44); ti = p.piste(TIMB, 112); ch = p.piste(CHOEUR, 76, 64, 100); tp = p.piste(61, 82, 80)
    A = [("D", "D4 F4 A4"), ("A#", "D4 F4 A#4"), ("F", "C4 F4 A4"), ("C", "C4 E4 G4")] * 3
    for i, (b, a) in enumerate(A):
        q = a.split(); [p.note(os_, q[[0, 1, 2, 1][k % 4]], i * 4 + k * .5, .42, 72 + (k % 4 == 0) * 16) for k in range(8)]; [p.note(ba, b + "2", i * 4 + k, .8, 88) for k in (0, 1.5, 2, 3)]
        p.note(ti, "D2" if b != "C" else "C2", i * 4, 1, 104)
        if i % 4 == 3: [p.note(ti, "C2", i * 4 + 2 + k * .25, .25, 60 + k * 7) for k in range(8)]
        if i > 3: nappe(p, ch, a, i * 4, 4, 74)
    melo(p, co, "D4:0:3 A4:3:1 F4:4:3 D4:7:1 C4:8:2 F4:10:2 G4:12:4 D4:16:1.5 A4:17.5:2.5 A#4:20:3 A4:23:1 A4:24:2 F4:26:2 G4:28:3 A4:31:1 D5:32:3 C5:35:1 A#4:36:3 F4:39:1 A4:40:3 G4:43:1 E4:44:4", 94)
    melo(p, tp, "D4:16:4 F4:20:4 A4:24:4 G4:28:4 D5:32:4 D5:36:4 C5:40:4 C5:44:4", 78); return p
def revelation():
    p = Partition(60); pi = p.piste(PIANO, 108, 64, 110); tr = p.piste(TREM, 60, 56); ch = p.piste(CHOEUR, 72, 64, 120); ba = p.piste(BASSE, 96); vi = p.piste(VIOLON, 60, 82, 110)
    for i, (b, a, m) in enumerate([("D2", "A3 D4", "D5"), ("D2", "A3 D4", "E5"), ("A#1", "F3 D4", "F5"), ("G1", "G3 D4", "A5"), ("D2", "A3 F4", "A5"), ("A#1", "A#3 F4", "D6"), ("G1", "A#3 G4", "A#5"), ("A1", "A3 E4", "A5")]):
        p.note(pi, b, i * 4, 3.8, 66); p.note(pi, m, i * 4 + 1, 2.8, 60); p.note(pi, a.split()[1], i * 4 + 2, 1.8, 46); p.note(ba, b[:-1] + str(int(b[-1]) + (b[-1] == "1")), i * 4, 4, 56); nappe(p, tr, a, i * 4, 4, 44)
        if i > 1: nappe(p, ch, a, i * 4, 4, 54)
        if i > 3: p.note(vi, m, i * 4, 4, 56)
    p.nuance(tr, 0, 28, 45, 115); p.nuance(ch, 8, 28, 50, 118); return p
def malice():
    p = Partition(112); pz = p.piste(PIZZ, 100, 54, 50); cl = p.piste(CLAR, 82, 72, 60); ba = p.piste(32, 88, 64, 40)
    for i, (b, q, a) in enumerate([("F2", "C2", "A3 C4"), ("D2", "A2", "F3 A3"), ("G2", "D2", "A#3 D4"), ("C2", "G2", "E3 A#3")] * 3):
        p.note(ba, b, i * 4, .7, 84); p.note(ba, q, i * 4 + 2, .7, 74); [p.note(pz, n, i * 4 + k, .3, 70) for k in (1, 3) for n in a.split()]
    melo(p, cl, "C5:0:.5 A4:.5:.5 C5:1:.5 F5:2:1.5 D5:4:.5 C5:4.5:.5 A4:5:1 F4:6.5:.5 G4:8:.5 A4:8.5:.5 A#4:9:.5 D5:10:1.5 C5:12:2.5 C5:16:.5 A4:16.5:.5 C5:17:.5 A5:18:1.5 G5:20:.5 F5:20.5:.5 D5:21:1.5 A#4:24:.5 D5:24.5:.5 G5:25:1 E5:27:1 F5:28:3 C5:32:.5 D5:32.5:.5 F5:33:2 A5:36:1 F5:37:2 G5:40:1 F5:41:.5 D5:41.5:1 E5:44:3", 74); return p
if __name__ == "__main__":
    S = sys.argv[1]; os.makedirs(S, exist_ok=True)
    for f in (triste, tendre, menace, heros, revelation, malice):
        n = f.__name__; p = f(); fin = max(a for a, _ in p.ev) / TPQ * 60 / p.bpm; p.ecrire(f"{S}/{n}.mid")
        subprocess.run(["fluidsynth", "-ni", "-q", "-g", ".6", "-r", "44100", "-o", "synth.reverb.room-size=0.85", "-o", "synth.reverb.level=0.75", "-F", f"{S}/{n}.wav", SF, f"{S}/{n}.mid"], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", f"{S}/{n}.wav", "-t", f"{fin + 3:.2f}", "-af", f"highpass=f=32,aecho=0.9:0.6:67|113:0.10|0.07,loudnorm=I=-19:TP=-2:LRA=11,afade=t=out:st={fin - .3:.2f}:d=3.2", "-ar", "44100", "-b:a", "96k", f"{S}/{n}.mp3"], check=True); print(n, round(fin + 3, 1), "s", os.path.getsize(f"{S}/{n}.mp3") // 1000, "ko")
