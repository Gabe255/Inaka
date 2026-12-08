"""Original lo-fi loop + ambience + small sound effects. python3 -I tools/gen_audio.py"""
import os, subprocess, wave
import numpy as np
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SR = 44100
rng = np.random.default_rng(7)

def wav(path, x, sr=SR):
    x = np.clip(x, -1, 1)
    st = x if x.ndim == 2 else np.stack([x, x], 1)
    with wave.open(path, "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(sr)
        w.writeframes((st * 32767).astype("<i2").tobytes())

def lp(x, cut):
    a = np.exp(-2 * np.pi * cut / SR); y = np.zeros_like(x); s = 0.0
    for i in range(len(x)):
        s = (1 - a) * x[i] + a * s; y[i] = s
    return y

def lp_fast(x, cut, n=2):
    # cheap low-pass: repeated moving average
    k = max(1, int(SR / cut / 2))
    for _ in range(n):
        x = np.convolve(x, np.ones(k) / k, mode="same")
    return x

def midi(n): return 440 * 2 ** ((n - 69) / 12)

def ep(freq, dur):
    t = np.arange(int(dur * SR)) / SR
    env = np.exp(-t * 1.6) * (1 - np.exp(-t * 300))
    s = np.sin(2 * np.pi * freq * t) + 0.35 * np.sin(2 * np.pi * freq * 2 * t) * np.exp(-t * 3) \
        + 0.12 * np.sin(2 * np.pi * freq * 3.01 * t) * np.exp(-t * 6)
    return s * env * (1 + 0.15 * np.sin(2 * np.pi * 4.5 * t))

def music():
    bpm = 76; beat = 60 / bpm; bars = 8; L = int(bars * 4 * beat * SR)
    out = np.zeros(L)
    chords = [[53, 57, 60, 64, 67], [52, 55, 59, 62], [50, 53, 57, 60, 64], [48, 52, 55, 59, 62]]
    bass = [41, 40, 38, 36]
    for b in range(bars):
        c = chords[b % 4]; t0 = b * 4 * beat
        for k, n in enumerate(c):
            for hit, dl in ((0, 0.0), (2.5, 0.0)):
                st = int((t0 + hit * beat + k * 0.018) * SR)
                s = ep(midi(n), 3.2) * 0.11
                e = min(L, st + len(s)); out[st:e] += s[: e - st]
        for hit in (0, 1.5, 2.75):
            st = int((t0 + hit * beat) * SR); t = np.arange(int(beat * 1.2 * SR)) / SR
            s = np.sin(2 * np.pi * midi(bass[b % 4]) * t) * np.exp(-t * 2.5) * 0.32
            e = min(L, st + len(s)); out[st:e] += s[: e - st]
    # melody (pentatonic, sparse)
    scale = [72, 74, 76, 79, 81, 84]
    for b in range(bars):
        for hit in rng.choice([0, 0.5, 1, 1.5, 2, 2.5, 3, 3.5], size=rng.integers(1, 4), replace=False):
            st = int((b * 4 * beat + hit * beat) * SR)
            s = ep(midi(int(rng.choice(scale))), 1.6) * 0.07
            e = min(L, st + len(s)); out[st:e] += s[: e - st]
    # drums
    for b in range(bars * 4):
        st = int(b * beat * SR)
        if b % 4 in (0,) or (b % 8 == 6):
            t = np.arange(int(0.4 * SR)) / SR
            k = np.sin(2 * np.pi * (50 + 90 * np.exp(-t * 30)) * t) * np.exp(-t * 9) * 0.5
            out[st:st + len(k)] += k[: L - st]
        if b % 2 == 1:
            n = rng.standard_normal(int(0.25 * SR)) * np.exp(-np.arange(int(0.25 * SR)) / SR * 18)
            sn = lp_fast(n, 3000) * 0.22
            out[st:st + len(sn)] += sn[: L - st]
        for half in (0, 0.55):
            sh = int((b + half) * beat * SR)
            n = rng.standard_normal(int(0.05 * SR)); n = (n - lp_fast(n, 4000)) * np.exp(-np.arange(len(n)) / SR * 70) * 0.06
            out[sh:sh + len(n)] += n[: max(0, L - sh)]
    out = lp_fast(out, 5200, 1)
    crackle = np.zeros(L); idx = rng.integers(0, L, 900); crackle[idx] = rng.uniform(-0.25, 0.25, 900)
    out += lp_fast(crackle, 2500, 1) + lp_fast(rng.standard_normal(L), 900) * 0.012
    out *= 0.9 / np.max(np.abs(out))
    st = np.stack([out, np.roll(out, 300)], 1)
    return st

def night_city():
    L = SR * 12; t = np.arange(L) / SR
    hum = lp_fast(rng.standard_normal(L), 160, 3) * 0.6
    out = hum
    for _ in range(14):  # crickets
        f = rng.uniform(3800, 4800); st = rng.integers(0, L - SR)
        n = int(SR * rng.uniform(0.4, 1.0)); tt = np.arange(n) / SR
        c = np.sin(2 * np.pi * f * tt) * (np.sin(2 * np.pi * 28 * tt) > 0.2) * 0.03 * np.sin(np.pi * tt / tt[-1])
        out[st:st + n] += c
    fade = np.minimum(1, np.minimum(t, t[-1] - t) * 2)
    out = out * fade + out[::-1] * (1 - fade)
    out *= 0.5 / np.max(np.abs(out))
    return out

def sfx():
    d = {}
    t = np.arange(int(0.12 * SR)) / SR
    n = rng.standard_normal(len(t)); d["step"] = lp_fast(n, 900) * np.exp(-t * 40) * 1.2
    t = np.arange(int(0.5 * SR)) / SR
    d["door"] = (lp_fast(rng.standard_normal(len(t)), 500) * np.exp(-t * 12) * 1.5 + np.sin(2 * np.pi * 180 * t) * np.exp(-t * 20) * 0.3)
    t = np.arange(int(0.35 * SR)) / SR
    d["can"] = (lp_fast(rng.standard_normal(len(t)), 1500) * np.exp(-t * 18) + np.sin(2 * np.pi * 900 * t) * np.exp(-t * 25) * 0.4)
    t = np.arange(int(2.0 * SR)) / SR
    d["bell"] = sum(np.sin(2 * np.pi * f * t) * np.exp(-t * k) * a for f, k, a in ((660, 1.5, 0.5), (1320, 2.5, 0.25), (1980, 4, 0.12), (2475, 5, 0.08)))
    t = np.arange(int(0.06 * SR)) / SR
    d["blip"] = np.sin(2 * np.pi * 1100 * t) * np.exp(-t * 60) * 0.5
    return d

if __name__ == "__main__":
    os.makedirs(f"{ROOT}/assets/music", exist_ok=True)
    tmp = "/tmp/claude-0/s/501492526652/scratchpad/"
    wav(tmp + "lofi.wav", music())
    wav(tmp + "night_city.wav", night_city())
    for src, dst in (("lofi", "music/lofi.ogg"), ("night_city", "sfx/night_city.ogg")):
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp + src + ".wav", "-c:a", "libvorbis", "-q:a", "4", f"{ROOT}/assets/{dst}"], check=True)
    for k, v in sfx().items():
        wav(f"{ROOT}/assets/sfx/{k}.wav", v / max(1e-6, np.max(np.abs(v))) * 0.8, SR)
    print("audio done")
