"""Original INAKA leitmotifs, synthesized offline. python3 tools/compose_themes.py
Writes assets/music/themes/<theme>_<arrangement>.ogg. Every melody here is original."""
import numpy as np, subprocess, os, tempfile
SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "music", "themes")
rng = np.random.default_rng(7)

def hz(m): return 440.0 * 2 ** ((m - 69) / 12)
N = {n: i for i, n in enumerate("C C# D D# E F F# G G# A A# B".split())}
N.update({"Db": 1, "Eb": 3, "Gb": 6, "Ab": 8, "Bb": 10})
def m(s):  # "A4" -> midi
    return 12 * (int(s[-1]) + 1) + N[s[:-1]]
CH = {"F": "F A C", "C": "C E G", "Dm": "D F A", "Gm": "G Bb D", "Bb": "Bb D F", "Am": "A C E", "C7": "C E Bb",
      "G": "G B D", "Em": "E G B", "D": "D F# A", "E7": "E G# D", "A7": "A C# G", "Fmaj7": "F A E", "Ebmaj7": "Eb G D"}
def chord(name, octave=3): return [m(n + str(octave)) for n in CH[name].split()]

def env(n, a, d):
    t = np.arange(n) / SR
    e = np.exp(-t / d); k = max(1, int(a * SR)); e[:k] *= np.linspace(0, 1, k); return e
def piano(f, dur, vel=1.0):
    n = int(dur * SR); t = np.arange(n) / SR; s = np.zeros(n)
    for h, amp in [(1, 1), (2, .45), (3, .22), (4, .12), (5, .06)]:
        s += amp * np.sin(2 * np.pi * f * h * (1 + .0004 * h * h) * t) * np.exp(-t * (1.6 + h * .9))
    return vel * s * env(n, .004, 3.0)
def musicbox(f, dur, vel=1.0):
    n = int(dur * SR); t = np.arange(n) / SR
    s = np.sin(2 * np.pi * f * 2 * t) + .3 * np.sin(2 * np.pi * f * 6.02 * t) * np.exp(-t * 9)
    return vel * .8 * s * env(n, .002, .55)
def pluck(f, dur, vel=1.0):
    n = int(dur * SR); p = max(2, int(SR / f)); buf = rng.uniform(-1, 1, p); out = np.zeros(n)
    for i in range(n):
        out[i] = buf[i % p]; buf[i % p] = .5 * (buf[i % p] + buf[(i + 1) % p]) * .996
    return vel * .9 * out
def pad(f, dur, vel=1.0, vib=0.0):
    n = int(dur * SR); t = np.arange(n) / SR; s = np.zeros(n)
    for det in (-.004, 0, .005):
        ph = 2 * np.pi * f * (1 + det) * t + (vib * np.sin(2 * np.pi * 5.2 * t) if vib else 0)
        s += 2 * ((ph / (2 * np.pi)) % 1) - 1
    y = np.zeros(n); a = .06; acc = 0.0
    for i in range(n): acc += a * (s[i] - acc); y[i] = acc
    e = np.minimum(1, t / .35) * np.minimum(1, (dur - t) / .3).clip(0, 1)
    return vel * .25 * y * e
def bass(f, dur, vel=1.0):
    n = int(dur * SR); t = np.arange(n) / SR
    return vel * (.8 * np.sin(2 * np.pi * f * t) + .2 * np.sin(4 * np.pi * f * t)) * env(n, .01, .5)
def hat(dur):
    n = int(dur * SR); s = rng.uniform(-1, 1, n); s = np.diff(s, prepend=0); return .25 * s * env(n, .001, .03)
def kick(dur):
    n = int(dur * SR); t = np.arange(n) / SR; return .9 * np.sin(2 * np.pi * (50 + 90 * np.exp(-t * 30)) * t) * env(n, .001, .15)

def render(events, length):
    out = np.zeros(int(length * SR) + SR * 4)
    for start, sig in events:
        i = int(start * SR); out[i:i + len(sig)] += sig
    return out
def reverb(x, wet=.25):
    y = x.copy()
    for d, g in [(.031, .5), (.047, .42), (.061, .36), (.089, .3), (.113, .25)]:
        k = int(d * SR); z = np.zeros_like(x)
        for i in range(k, len(x), k):
            z[i:] += g * x[:len(x) - i]; g *= .55
            if g < .01: break
        y += wet * z
    return y
def write(name, x):
    os.makedirs(OUT, exist_ok=True)
    x = x / (np.abs(x).max() + 1e-9) * .8
    tail = int(1.5 * SR); x[-tail:] *= np.linspace(1, 0, tail)
    with tempfile.NamedTemporaryFile(suffix=".raw", delete=False) as f:
        f.write((x * 32767).astype("<i2").tobytes()); raw = f.name
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", raw,
                    "-c:a", "libvorbis", "-q:a", "3", os.path.join(OUT, name + ".ogg")], check=True)
    os.unlink(raw)

# ---------------------------------------------------------------- Fumi — "Windowsill" (3/4, F major)
FUMI = [("A4",1),("C5",1),("F5",1), ("E5",2),("D5",1), ("C5",1),("A4",1),("G4",1), ("A4",3),
        ("Bb4",1),("D5",1),("G5",1), ("F5",2),("E5",1), ("D5",1.5),("C5",.5),("Bb4",1), ("C5",3),
        ("A4",1),("C5",1),("F5",1), ("A5",2),("G5",1), ("F5",1),("E5",1),("D5",1), ("C5",3),
        ("D5",1),("Bb4",1),("G4",1), ("A4",2),("C5",1), ("E5",1.5),("D5",.5),("E5",1), ("F5",3)]
FUMI_CH = ["F","C","Dm","F","Gm","Bb","Gm","C","F","F","Bb","C","Gm","F","C","F"]
FUMI_SAD = ["Dm","Am","Bb","F","Gm","Dm","Bb","C","Dm","Fmaj7","Bb","Am","Gm","Dm","C","F"]

def arrange(mel, chords, bpb, bpm, lead, comp, extra=None, octave=0):
    b = 60 / bpm; ev = []; t = 0
    for note, beats in mel:
        ev.append((t, lead(hz(m(note) + octave), beats * b * 1.6, .7))); t += beats * b
    for i, c in enumerate(chords): ev += comp(i * bpb * b, c, bpb, b)
    if extra: ev += extra(len(chords) * bpb, b)
    return render(ev, len(chords) * bpb * b)

def waltz_piano(t0, c, bpb, b):
    ns = chord(c, 3); ev = [(t0, piano(hz(ns[0] - 12), b * 3, .45))]
    for k in (1, 2): ev += [(t0 + k * b, piano(hz(n), b * 1.2, .22)) for n in ns[1:]]
    return ev
def held_pad(t0, c, bpb, b, vib=0.0, oct_=3):
    return [(t0, pad(hz(n), bpb * b + .3, .5, vib)) for n in chord(c, oct_)]
def arp_pluck(t0, c, bpb, b):
    ns = chord(c, 3) + [chord(c, 4)[0]]; return [(t0 + k * b, pluck(hz(ns[k % 4]), b * 2, .5)) for k in range(bpb)]

write("fumi_piano", reverb(arrange(FUMI, FUMI_CH, 3, 84, piano, waltz_piano)))
write("fumi_musicbox", reverb(arrange(FUMI, FUMI_CH, 3, 92, musicbox, lambda t, c, bpb, b: []), .35))
write("fumi_acoustic", reverb(arrange(FUMI, FUMI_CH, 3, 88, pluck, arp_pluck), .18))
write("fumi_ambient", reverb(arrange(FUMI[:18], FUMI_CH[:8], 3, 56, lambda f, d, v: pad(f, d, .55),
                                      lambda t, c, bpb, b: held_pad(t, c, bpb, b)), .45))
write("fumi_melancholic", reverb(arrange(FUMI, FUMI_SAD, 3, 62, lambda f, d, v: piano(f, d, .6), waltz_piano, octave=-12), .4))
write("fumi_orchestral", reverb(arrange(FUMI, FUMI_CH, 3, 76, lambda f, d, v: pad(f, d, .7, 1.2),
                                        lambda t, c, bpb, b: held_pad(t, c, bpb, b, .8) + [(t, bass(hz(chord(c, 2)[0]), bpb * b, .6))]), .35))
def drums(beats, b):
    ev = []
    for k in range(int(beats)): ev += [(k * b, kick(.3))] if k % 3 == 0 else []; ev += [(k * b + b / 2, hat(.1))]
    return ev
write("fumi_upbeat", reverb(arrange(FUMI, FUMI_CH, 3, 132, piano,
        lambda t, c, bpb, b: [(t, bass(hz(chord(c, 2)[0]), b * 2, .7))] + arp_pluck(t, c, bpb, b), drums), .15))

# ---------------------------------------------------------------- Sakura Heights — "Two Bells" (4/4, C major)
HEIGHTS = [("E5",1),("G5",.5),("E5",.5),("D5",1),("C5",1), ("D5",1.5),("E5",.5),("G4",2),
           ("A4",1),("C5",1),("E5",1),("D5",.5),("C5",.5), ("D5",4),
           ("E5",1),("G5",.5),("E5",.5),("D5",1),("C5",1), ("A5",1.5),("G5",.5),("E5",2),
           ("F5",1),("E5",1),("D5",1),("G4",1), ("C5",4)]
HEIGHTS_CH = ["C","G","Am","G","C","Am","Dm","C"]
def strum(t0, c, bpb, b):
    ns = chord(c, 3); ev = []
    for k in range(bpb):
        for j, n in enumerate(ns): ev.append((t0 + k * b + j * .012, pluck(hz(n), b * 1.5, .35 if k % 2 else .5)))
    return ev
write("heights_acoustic", reverb(arrange(HEIGHTS, HEIGHTS_CH, 4, 96, lambda f, d, v: piano(f, d, .7), strum), .15))
write("heights_ambient", reverb(arrange(HEIGHTS, HEIGHTS_CH, 4, 60, lambda f, d, v: musicbox(f / 2, d, .6),
                                        lambda t, c, bpb, b: held_pad(t, c, bpb, b)), .45))
write("heights_piano", reverb(arrange(HEIGHTS, HEIGHTS_CH, 4, 84, piano,
        lambda t, c, bpb, b: [(t + k * b, piano(hz(chord(c, 3)[k % 3]), b * 2, .25)) for k in range(bpb)]), .3))

# ---------------------------------------------------------------- Daichi — "Bike Bell" (4/4, G major)
DAICHI = [("D5",.5),("G5",.5),("B5",1),("A5",.5),("G5",.5),("E5",1), ("D5",.5),("E5",.5),("G5",1),("D5",2),
          ("C5",.5),("E5",.5),("A5",1),("G5",.5),("E5",.5),("C5",1), ("D5",.5),("F#5",.5),("A5",1),("G5",2)]
DAICHI_CH = ["G","Em","C","D"]
write("daichi_upbeat", reverb(arrange(DAICHI * 2, DAICHI_CH * 2, 4, 128, pluck,
        lambda t, c, bpb, b: [(t + k * b, bass(hz(chord(c, 2)[0] + (7 if k % 2 else 0)), b, .7)) for k in range(bpb)],
        lambda beats, b: [(k * b, kick(.3)) for k in range(int(beats)) if k % 2 == 0] + [(k * b + b / 2, hat(.1)) for k in range(int(beats))]), .12))
write("daichi_piano", reverb(arrange(DAICHI * 2, DAICHI_CH * 2, 4, 92, piano,
        lambda t, c, bpb, b: [(t, piano(hz(chord(c, 2)[0]), b * 4, .4))] + [(t + 2 * b, piano(hz(n), b * 2, .2)) for n in chord(c, 3)]), .3))
print("ok")
