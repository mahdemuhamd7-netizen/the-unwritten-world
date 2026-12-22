"""Generates the prototype sound set: effects (WAV) and music loops (OGG).
Instruments are synthesised: plucked strings (oud and qanun colours), frame drum, reed-pen scratches.
Music is in maqam Hijaz on D. Run: python3 tools/make_audio.py
Final recordings replace these files one by one (same names).
"""
import os, subprocess
import numpy as np
from scipy import signal
from scipy.io import wavfile

ROOT = os.path.join(os.path.dirname(__file__), "..", "Audio")
SR = 44100
rng = np.random.default_rng(3)

def out(p):
    p = os.path.join(ROOT, p); os.makedirs(os.path.dirname(p), exist_ok=True); return p

def t_(d): return np.arange(int(SR * d)) / SR
def env(n, a=0.005, decay=0.2):
    t = np.arange(n) / SR
    e = np.exp(-t / max(decay, 1e-4))
    att = np.clip(t / max(a, 1e-4), 0, 1)
    return e * att
def bp(x, lo, hi, order=2):
    b, a = signal.butter(order, [lo / (SR / 2), min(hi / (SR / 2), 0.99)], "band"); return signal.lfilter(b, a, x)
def lp(x, f, order=2):
    b, a = signal.butter(order, f / (SR / 2), "low"); return signal.lfilter(b, a, x)
def hp(x, f, order=2):
    b, a = signal.butter(order, f / (SR / 2), "high"); return signal.lfilter(b, a, x)
def noise(d): return rng.uniform(-1, 1, int(SR * d))

def pluck(freq, dur, bright=0.5, decay=0.996):
    """Karplus-Strong string, vectorised one period at a time."""
    N = max(2, int(SR / freq)); n = int(SR * dur)
    y = np.zeros(n + N)
    burst = rng.uniform(-1, 1, N)
    burst = lp(burst, 1200 + bright * 7000)
    y[:N] = burst
    k = N
    while k < n + N:
        prev = y[k - N:k]
        nxt = decay * (bright * prev + (1 - bright) * 0.5 * (prev + np.roll(prev, 1)))
        m = min(N, n + N - k)
        y[k:k + m] = nxt[:m]; k += N
    return y[N:N + n] * env(n, 0.002, dur * 0.6)

def oud(freq, dur):
    x = mix(pluck(freq, dur, 0.25, 0.995), 0.35 * pluck(freq * 2.003, dur, 0.2, 0.993))
    return bp(x, 90, 3500)
def qanun(freq, dur):
    return bp(mix(pluck(freq, dur, 0.7, 0.997), 0.2 * pluck(freq * 3.0, dur * 0.5, 0.6, 0.99)), 150, 9000)
def bell(freq, dur, partials=(1, 2.4, 3.9, 5.4)):
    t = t_(dur); x = np.zeros_like(t)
    for i, p in enumerate(partials):
        x += np.sin(2 * np.pi * freq * p * t) * np.exp(-t * (2 + i * 2.5)) / (1 + i)
    return x
def thump(freq, dur, drop=0.5):
    t = t_(dur); f = freq * (1 + drop * np.exp(-t * 30))
    ph = 2 * np.pi * np.cumsum(f) / SR
    return np.sin(ph) * np.exp(-t * 9)
def daf(kind):
    if kind == "dum":
        return thump(70, 0.5, 1.2) * 0.9 + lp(noise(0.5), 400) * env(int(SR * 0.5), 0.001, 0.05) * 0.4
    return hp(noise(0.25), 2500) * env(int(SR * 0.25), 0.001, 0.035) * 0.6 + bell(420, 0.25) * 0.08
def scratch(dur, density=40):
    x = np.zeros(int(SR * dur))
    for _ in range(int(density * dur)):
        s = rng.integers(0, len(x) - 800); L = rng.integers(200, 800)
        x[s:s + L] += hp(rng.uniform(-1, 1, L), 3000) * np.hanning(L)
    return x
def whoosh(dur, f0, f1):
    x = noise(dur); n = len(x); out_ = np.zeros(n); step = 1024
    for i in range(0, n, step):
        t = i / n; f = f0 + (f1 - f0) * t
        seg = x[i:i + step]
        out_[i:i + step] = bp(seg, max(60, f * 0.6), f * 1.6)
    return out_ * np.sin(np.linspace(0, np.pi, n)) ** 1.5

def norm(x, peak=0.85):
    m = np.max(np.abs(x)) or 1.0; return x / m * peak
def mix(*parts):
    n = max(len(p) for p in parts); y = np.zeros(n)
    for p in parts: y[:len(p)] += p
    return y
def at(x, sec, total):
    y = np.zeros(int(SR * total)); s = int(SR * sec); y[s:s + len(x)] += x[:max(0, len(y) - s)]; return y

def save_wav(name, x, peak=0.85, sr_out=32000):
    x = norm(x, peak)
    y = signal.resample_poly(x, sr_out, SR) if sr_out != SR else x
    wavfile.write(out(f"sfx/{name}.wav"), sr_out, (np.clip(y, -1, 1) * 32767).astype(np.int16))

# Hijaz on D
D3 = 146.83
HIJAZ = [1.0, 16 / 15, 5 / 4, 4 / 3, 3 / 2, 8 / 5, 16 / 9, 2.0]   # D Eb F# G A Bb C D
def deg(i, base=D3):
    o, k = divmod(i, 7); return base * HIJAZ[k] * (2 ** o)

def make_sfx():
    S = {}
    S["jump"] = mix(whoosh(0.18, 700, 2200) * 0.6, pluck(deg(4, D3 * 2), 0.2, 0.6) * 0.4)
    S["land"] = mix(thump(95, 0.2, 0.6), lp(noise(0.15), 900) * env(int(SR * 0.15), 0.001, 0.04) * 0.6)
    S["attack"] = mix(whoosh(0.13, 1500, 4500), scratch(0.1, 60) * 0.5)
    S["hit"] = mix(thump(140, 0.2, 0.8) * 0.8, lp(noise(0.2), 1800) * env(int(SR * 0.2), 0.001, 0.05))
    S["clang"] = bell(880, 0.4, (1, 1.63, 2.51, 3.7))
    S["hurt"] = mix(oud(deg(1, D3), 0.5), oud(deg(0, D3) * 1.06, 0.5) * 0.7, lp(noise(0.3), 700) * env(int(SR * 0.3), 0.001, 0.08) * 0.5)
    S["read"] = mix(*[at(qanun(deg(i, D3 * 2), 0.6), i * 0.05, 0.9) * 0.5 for i in range(6)])
    S["cycle"] = pluck(deg(5, D3 * 4), 0.1, 0.8)
    S["reject"] = mix(at(oud(deg(1, D3 / 2), 0.25), 0, 0.4), at(oud(deg(0, D3 / 2), 0.25), 0.12, 0.4))
    S["write_0"] = mix(at(qanun(deg(0, D3 * 2), 0.8), 0, 0.9), at(qanun(deg(4, D3 * 2), 0.8), 0.08, 0.9), scratch(0.3, 80) * 0.3)
    S["write_1"] = mix(at(qanun(deg(1, D3 * 2), 0.8), 0, 0.9), at(qanun(deg(0, D3 * 2), 0.8), 0.1, 0.9), scratch(0.3, 80) * 0.3)
    S["write_2"] = mix(*[at(qanun(deg(3, D3 * 2), 0.3), i * 0.07, 0.9) for i in range(6)], scratch(0.3, 80) * 0.3)
    S["transit_0"] = mix(whoosh(0.22, 400, 1800) * 0.7, bell(deg(4, D3 * 4), 0.5) * 0.4)
    S["transit_1"] = mix(whoosh(0.28, 2200, 300) * 0.7, bell(deg(1, D3 * 2), 0.6) * 0.4)
    S["transit_2"] = mix(whoosh(0.12, 1200, 1300) * 0.5, bell(deg(3, D3 * 4), 0.3) * 0.5)
    S["scrape"] = scratch(0.35, 140)
    tear = np.zeros(int(SR * 0.7))
    for _ in range(90):
        s = rng.integers(0, len(tear) - 600); tear[s:s + 600] += bp(rng.uniform(-1, 1, 600), 600, 5000) * np.hanning(600) * rng.uniform(0.3, 1)
    S["brittle"] = mix(tear, thump(80, 0.5, 0.4) * 0.6)
    t = t_(0.9); creak = signal.sawtooth(2 * np.pi * (90 + 12 * np.sin(2 * np.pi * 7 * t)) * t) * np.exp(-t * 2.5)
    S["door"] = mix(lp(creak, 900), thump(60, 0.6) * 0.7)
    S["goal"] = mix(*[at(qanun(deg(i, D3 * 2), 1.2), j * 0.14, 1.6) for j, i in enumerate((0, 2, 4, 7))])
    S["anchor"] = bell(deg(2, D3 * 2), 0.9)
    munch = np.zeros(int(SR * 1.0))
    for k in range(7):
        s = int(SR * k * 0.14); L = int(SR * 0.08)
        munch[s:s + L] += lp(rng.uniform(-1, 1, L), 1500) * np.hanning(L)
    S["eat"] = munch
    S["shoot"] = mix(thump(300, 0.12, 1.5) * 0.6, whoosh(0.15, 900, 600) * 0.5)
    S["switch"] = mix(thump(110, 0.25) * 0.7, bell(deg(7, D3 * 2), 0.8) * 0.6)
    S["boss_sweep"] = mix(whoosh(0.7, 200, 1400), scratch(0.7, 30) * 0.4)
    S["boss_slam"] = mix(thump(48, 1.1, 0.8), lp(noise(0.6), 300) * env(int(SR * 0.6), 0.002, 0.2) * 0.7)
    S["boss_write"] = mix(scratch(1.0, 90) * 0.7, bell(deg(1, D3 / 2), 1.0) * 0.6)
    S["boss_drop"] = mix(*[at(thump(600 - i * 90, 0.15, 2.0) * 0.6, i * 0.12, 0.5) for i in range(3)])
    t = t_(1.0); sw = np.sin(2 * np.pi * (deg(0, D3 / 2) + 40 * t) * t) + np.sin(2 * np.pi * (deg(1, D3 / 2) + 44 * t) * t)
    S["boss_grasp"] = sw * np.linspace(0.1, 1, len(t)) * np.exp(-np.maximum(0, t - 0.85) * 30)
    gurgle = lp(noise(0.9), 250) * (0.6 + 0.4 * np.sin(2 * np.pi * 9 * t_(0.9)))
    S["boss_sink"] = mix(gurgle * env(len(gurgle), 0.05, 0.5), thump(55, 0.9, 0.6) * 0.5)
    S["boss_phase"] = bell(D3 / 2, 2.2, (1, 2.01, 2.76, 4.07, 5.4))
    S["boss_dead"] = mix(bell(D3 / 4, 3.0, (1, 1.5, 2.76, 4.07)), at(whoosh(1.5, 2000, 200) * 0.4, 0.6, 3.0))
    S["heartbeat"] = mix(at(thump(55, 0.25, 0.4), 0, 0.5), at(thump(50, 0.25, 0.4) * 0.7, 0.18, 0.5))
    for k, v in S.items():
        save_wav(k, v, 0.8)
    return list(S.keys())

def save_ogg(name, x, peak=0.7):
    x = norm(x, peak)
    tmp = out(f"music/{name}.tmp.wav")
    wavfile.write(tmp, SR, (np.clip(x, -1, 1) * 32767).astype(np.int16))
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", "4", out(f"music/{name}.ogg")], check=True)
    os.remove(tmp)

def reverb(x, amount=0.25):
    ir_len = int(SR * 1.6); t = np.arange(ir_len) / SR
    ir = rng.uniform(-1, 1, ir_len) * np.exp(-t * 3.2); ir[0] = 1.0 / amount
    y = signal.fftconvolve(x, ir)[:len(x)]
    return x + norm(y, np.max(np.abs(x))) * amount

def loop_tail(x, tail):
    """Fold the reverb/decay tail back to the start so the loop has no seam."""
    n = len(x) - tail
    y = x[:n].copy(); y[:tail] += x[n:]
    return y

def city_theme():
    bpm = 66; beat = 60 / bpm
    # melody (degree, beats) on the oud; two 16-beat phrases answered by the qanun
    phrase_a = [(4, 1), (5, 0.5), (4, 0.5), (3, 1), (2, 1), (1, 1.5), (2, 0.5), (3, 1), (2, 1), (1, 1), (0, 3), (None, 3)]
    phrase_b = [(0, 1), (1, 0.5), (2, 0.5), (3, 1), (4, 1), (5, 1), (4, 0.5), (5, 0.5), (6, 1), (7, 2), (6, 1), (5, 1), (4, 2), (None, 2)]
    beats = 64; total = beats * beat + 2.0
    y = np.zeros(int(SR * total))
    def place(x, sec): s = int(SR * sec); y[s:s + len(x)] += x[:len(y) - s]
    t = 0.0
    for part in (phrase_a, phrase_b, phrase_a, phrase_b):
        for d, b in part:
            if d is not None:
                place(oud(deg(d, D3), b * beat * 1.8) * 0.8, t)
                if b >= 1 and rng.random() < 0.35:   # qanun echo an octave up
                    place(qanun(deg(d, D3 * 2), 1.2) * 0.25, t + beat * 0.5)
            t += b * beat
    # low drone D2 + A2, slowly breathing
    tt = t_(total)
    drone = (np.sin(2 * np.pi * D3 / 2 * tt) + 0.5 * np.sin(2 * np.pi * D3 * 0.75 * tt) + 0.2 * np.sin(2 * np.pi * D3 * tt)) * (0.6 + 0.4 * np.sin(2 * np.pi * tt / (beats * beat / 2)))
    y += lp(drone, 500) * 0.12
    # reed-pen scratches and distant page turns
    for k in range(0, beats, 8):
        place(scratch(0.6, 30) * 0.08, k * beat + 0.3)
        place(whoosh(0.8, 300, 900) * 0.06, k * beat + 4 * beat)
    y = reverb(y, 0.3)
    save_ogg("city_of_margins", loop_tail(y, int(SR * 2.0)))

def boss_themes():
    bpm = 104; beat = 60 / bpm; beats = 32; total = beats * beat + 2.0
    def layer():
        return np.zeros(int(SR * total))
    base = layer()
    def place(buf, x, sec): s = int(SR * sec); buf[s:s + len(x)] += x[:len(buf) - s]
    # qanun tremolo ostinato on D - Eb - D - C (the "blind" circling figure)
    figure = [0, 1, 0, -1, 0, 1, 2, 1]
    for i in range(beats * 2):
        dgi = figure[i % len(figure)]
        f = deg(dgi % 7 if dgi >= 0 else 6, D3 if dgi >= 0 else D3 / 2)
        for r in range(2):
            place(base, qanun(f, 0.35) * (0.5 if r == 0 else 0.3), i * beat / 2 + r * beat / 4)
    tt = t_(total)
    base += lp(np.sin(2 * np.pi * D3 / 2 * tt) + 0.4 * np.sin(2 * np.pi * D3 / 2 * 1.5 * tt), 300) * 0.18
    phase1 = reverb(base.copy(), 0.22)
    # phase 2: maqsum rhythm on the frame drum + a high oud line
    drums = layer()
    pattern = [("dum", 0), ("tak", 1), ("tak", 1.5), ("dum", 2), ("tak", 3)]
    for bar in range(beats // 4):
        for k, b in pattern:
            place(drums, daf(k), (bar * 4 + b) * beat)
    line = layer()
    melody = [(7, 2), (6, 1), (5, 1), (4, 2), (5, 1), (4, 1), (2, 2), (1, 2), (0, 4)]
    t = 0.0
    for rep in range(2):
        for d, b in melody:
            place(line, oud(deg(d, D3), b * beat * 1.5) * 0.6, t); t += b * beat
    phase2 = reverb(base + drums * 0.9 + line, 0.22)
    tail = int(SR * 2.0)
    save_ogg("boss_calligrapher_1", loop_tail(phase1, tail))
    save_ogg("boss_calligrapher_2", loop_tail(phase2, tail))

# The region bosses share four pieces, each in its own maqam and rhythm, in two layers: the first
# phase, and the wounded one (drums doubled, a line above it). Same length, so they swap in place.
MAQAM = {
    "kurd": [1.0, 16 / 15, 6 / 5, 4 / 3, 3 / 2, 8 / 5, 16 / 9],
    "saba": [1.0, 12 / 11, 32 / 27, 81 / 64, 3 / 2, 8 / 5, 16 / 9],
    "nahawand": [1.0, 9 / 8, 6 / 5, 4 / 3, 3 / 2, 8 / 5, 15 / 8],
    "nikriz": [1.0, 9 / 8, 6 / 5, 45 / 32, 3 / 2, 5 / 3, 16 / 9],
}
GRAND = {   # maqam, tonic, beats a minute, beats a bar, ostinato, drum pattern, melody (degree, beats)
    "machine": ("kurd", 110.0, 132, 4, [0, 0, 1, 0, 0, 3, 1, 0], [("dum", 0), ("dum", .75), ("tak", 1.5), ("dum", 2), ("tak", 3), ("tak", 3.5)],
                [(4, 1), (5, 1), (4, 2), (3, 1), (1, 1), (0, 2), (7, 1.5), (6, .5), (5, 2), (4, 1), (3, 1), (1, 2)]),
    "beast": ("saba", 98.0, 144, 3, [0, 1, 2, 3, 2, 1], [("dum", 0), ("tak", 1), ("tak", 1.5), ("dum", 2), ("tak", 2.5)],
              [(3, 1.5), (2, .5), (1, 1), (3, 3), (5, 1.5), (4, .5), (3, 1), (2, 3), (7, 2), (5, 1), (3, 2), (1, 1), (0, 6)]),
    "scribe": ("nahawand", 130.8, 120, 4, [0, 2, 4, 2, 0, 2, 5, 4], [("dum", 0), ("tak", 1), ("tak", 1.5), ("dum", 2), ("tak", 3)],
               [(7, 1), (6, 1), (7, 2), (4, 1), (5, 1), (4, 2), (3, 1), (2, 1), (3, 1), (4, 1), (2, 2), (0, 2)]),
    "writer": ("nikriz", 98.0, 112, 4, [0, 4, 7, 4, 3, 4, 2, 1], [("dum", 0), ("dum", 1), ("tak", 1.5), ("dum", 2.5), ("tak", 3)],
               [(4, 2), (3, 1), (2, 1), (4, 3), (7, 1), (8, 2), (7, 1), (6, 1), (4, 4), (3, 2), (2, 1), (1, 1), (0, 4)]),
}

def grand_boss_themes():
    for name, (maqam, tonic, bpm, bar, ost, pattern, melody) in GRAND.items():
        beat = 60 / bpm; beats = bar * (16 if bar == 3 else 12); total = beats * beat + 2.0
        def pitch(i, base): o, k = divmod(i, 7); return base * MAQAM[maqam][k] * (2 ** o)
        def layer(): return np.zeros(int(SR * total))
        def place(buf, x, sec): s = int(SR * sec); buf[s:s + len(x)] += x[:len(buf) - s]
        base, drums, line = layer(), layer(), layer()
        for i in range(beats * 2):
            f = pitch(ost[i % len(ost)], tonic)
            place(base, oud(f, 0.4) * (0.75 if i % 2 == 0 else 0.45), i * beat / 2)
            if name == "machine" and i % 4 == 2: place(base, bell(1240, 0.16) * 0.05, i * beat / 2)   # the anvil
        for b in range(beats // bar):
            place(base, daf("dum") * 0.8, b * bar * beat)
            for k, at_ in pattern: place(drums, daf(k), (b * bar + at_) * beat)
            if b % 4 == 3:   # a roll into the next four bars
                for r in range(6): place(drums, daf("tak") * (0.3 + 0.1 * r), ((b + 1) * bar - 1 + r / 6) * beat)
        tt = t_(total)
        swell = 0.75 + 0.25 * np.sin(2 * np.pi * tt / (bar * 4 * beat))
        base += lp(signal.sawtooth(2 * np.pi * tonic / 2 * tt) + signal.sawtooth(2 * np.pi * tonic / 2 * 1.006 * tt), 260) * 0.16 * swell
        t = 0.0; i = 0
        while t < beats * beat - 0.01:
            d, b = melody[i % len(melody)]; i += 1
            f = pitch(d, tonic * 2)
            place(line, qanun(f, b * beat * 1.4) * 0.5, t); place(line, oud(f / 2, b * beat * 1.4) * 0.5, t)
            t += b * beat
        tail = int(SR * 2.0)
        save_ogg(f"boss_{name}_1", loop_tail(reverb(base + drums * 0.35, 0.22), tail))
        save_ogg(f"boss_{name}_2", loop_tail(reverb(base + drums * 0.95 + line * 0.9, 0.22), tail))

if __name__ == "__main__":
    names = make_sfx(); city_theme(); boss_themes(); grand_boss_themes()
    print("sfx:", len(names), "music: 11")
