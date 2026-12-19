"""Sound-effects pass 2: layered, varied, punchy effects (48 kHz, 16-bit mono WAV).
Every effect is built from layers the way foley is: a transient (the "click" of contact),
a body (low thump), a texture (paper, cloth, stone grit) and a short room tail.
Effects with several takes are written as <name>_0.wav, <name>_1.wav ...; AudioManager picks
one at random and nudges its pitch, so repeated sounds never machine-gun.
Run: python3 tools/make_sfx_v2.py
"""
import os
import numpy as np
from scipy import signal
from scipy.io import wavfile

SR = 48000
OUT = os.path.join(os.path.dirname(__file__), "..", "Audio", "sfx")
os.makedirs(OUT, exist_ok=True)

def n(d): return int(SR * d)
def t(d): return np.arange(n(d)) / SR
def noise(d, rng): return rng.uniform(-1, 1, n(d))
def filt(x, kind, f, order=2):
    f = np.atleast_1d(f) / (SR / 2)
    f = np.clip(f, 1e-4, 0.999)
    b, a = signal.butter(order, f if len(f) > 1 else f[0], kind)
    return signal.lfilter(b, a, x)
def lp(x, f, o=2): return filt(x, "low", f, o)
def hp(x, f, o=2): return filt(x, "high", f, o)
def bp(x, lo, hi, o=2): return filt(x, "band", [lo, hi], o)
def env(length, attack=0.001, decay=0.1, curve=1.0):
    tt = np.arange(length) / SR
    return np.clip(tt / max(attack, 1e-5), 0, 1) * np.exp(-(tt / max(decay, 1e-5)) ** curve)
def pad(x, length):
    y = np.zeros(length); y[:min(len(x), length)] = x[:length]; return y
def mix(*parts):
    L = max(len(p) for p in parts)
    return sum(pad(p, L) for p in parts)
def sweep(f0, f1, d, shape=1.0):
    k = np.linspace(0, 1, n(d)) ** shape
    f = f0 * (f1 / f0) ** k
    return np.sin(2 * np.pi * np.cumsum(f) / SR)

def sweep_f(f0, f1, d):
    k = np.linspace(0, 1, n(d))
    return np.cumsum(f0 * (f1 / f0) ** k) / SR

def room(x, rng, size=0.25, wet=0.18, damp=5000):
    """Short room tail from a decaying filtered noise impulse response (stone hall feel)."""
    ir = lp(noise(size, rng), damp) * np.exp(-t(size) / (size / 5))
    ir[0] = 1.0
    wet_sig = signal.fftconvolve(x, ir)[: len(x) + n(size)]
    dry = pad(x, len(wet_sig))
    return dry * (1 - wet) + wet_sig / (np.max(np.abs(wet_sig)) + 1e-9) * np.max(np.abs(x)) * wet * 2.2

def soft_clip(x, drive=1.4): return np.tanh(x * drive) / np.tanh(drive)

def save(name, x, peak=0.89):
    x = np.asarray(x, np.float64)
    x = x - np.mean(x)
    fade = min(len(x), n(0.01))
    x[-fade:] *= np.linspace(1, 0, fade)
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    wavfile.write(os.path.join(OUT, name + ".wav"), SR, (x * 32767).astype(np.int16))

# ---------------------------------------------------------------- footsteps (paper over stone)
def footstep(seed, weight=1.0):
    rng = np.random.default_rng(seed)
    d = 0.22
    heel = lp(noise(d, rng), 380) * env(n(d), 0.002, 0.028) * 2.4 * weight          # low heel thump
    thump = np.sin(2 * np.pi * (70 + rng.uniform(-8, 8)) * t(d)) * env(n(d), 0.001, 0.035) * 0.8 * weight
    grit = bp(noise(d, rng), 1800, 6500) * env(n(d), 0.001, 0.018) * 0.55           # contact click and grit
    toe_delay = n(rng.uniform(0.035, 0.06))                                          # toe lands after the heel
    toe = np.concatenate([np.zeros(toe_delay), bp(noise(d, rng), 700, 3000) * env(n(d), 0.001, 0.02) * 0.6])
    # paper cloak rustle trailing the step
    rustle = bp(noise(d, rng), 2500, 9000) * env(n(d), 0.012, 0.06) * 0.22 * (0.5 + 0.5 * rng.random(n(d)))
    x = mix(heel, thump, grit, toe, rustle)
    return room(x, rng, 0.18, 0.12)

for i in range(6):
    save(f"step_{i}", footstep(100 + i), 0.55)

# ---------------------------------------------------------------- landing
def landing(seed, heavy):
    rng = np.random.default_rng(seed)
    d = 0.5
    body = lp(noise(d, rng), 260) * env(n(d), 0.002, 0.06 + 0.05 * heavy) * 3.0
    sub = np.sin(2 * np.pi * sweep_f(90, 45, d)) * env(n(d), 0.001, 0.09 + 0.06 * heavy) * (0.7 + 0.6 * heavy)
    slap = bp(noise(d, rng), 900, 4000) * env(n(d), 0.001, 0.025) * 0.9
    debris = []
    for k in range(int(3 + 5 * heavy)):     # little bits of grit settling after the impact
        dl = n(rng.uniform(0.04, 0.22))
        g = bp(noise(0.03, rng), 2500, 8000) * env(n(0.03), 0.0005, 0.008) * rng.uniform(0.1, 0.3)
        debris.append(np.concatenate([np.zeros(dl), g]))
    cloth = bp(noise(d, rng), 1500, 7000) * env(n(d), 0.01, 0.08) * 0.3
    return room(mix(body, sub, slap, cloth, *debris), rng, 0.3, 0.16)

for i in range(3):
    save(f"land_{i}", landing(200 + i, 0.3 + 0.35 * i), 0.8)
save("land", landing(210, 0.6), 0.8)

# ---------------------------------------------------------------- jump (push + cloth whoosh)
def jump(seed):
    rng = np.random.default_rng(seed)
    d = 0.32
    push = lp(noise(d, rng), 300) * env(n(d), 0.001, 0.025) * 1.2
    tt = np.linspace(0, 1, n(d))
    whoosh = noise(d, rng)
    whoosh = signal.lfilter(*signal.butter(2, [0.04, 0.25], "band"), whoosh)
    whoosh *= np.sin(np.pi * np.clip(tt * 1.6, 0, 1)) ** 2 * 0.9
    return room(mix(push, whoosh), rng, 0.2, 0.1)

for i in range(3):
    save(f"jump_{i}", jump(300 + i), 0.6)
save("jump", jump(305), 0.6)

# ---------------------------------------------------------------- quill swing (whoosh with a whistle)
def swing(seed):
    rng = np.random.default_rng(seed)
    d = 0.26
    tt = np.linspace(0, 1, n(d))
    shape = np.exp(-((tt - 0.35) / 0.16) ** 2)
    x = noise(d, rng)
    # moving band-pass: the air tone rises then falls with the blade speed
    out = np.zeros_like(x)
    seg = n(0.01)
    for s in range(0, len(x), seg):
        c = 900 + 3200 * shape[min(s, len(x) - 1)]
        b, a = signal.butter(2, [c * 0.6 / (SR / 2), min(c * 1.6 / (SR / 2), 0.99)], "band")
        out[s:s + seg] = signal.lfilter(b, a, x[s:s + seg])
    whistle = np.sin(2 * np.pi * np.cumsum(1500 + 1400 * shape) / SR) * shape * 0.12
    return mix(out * shape * 1.4, whistle)

for i in range(4):
    save(f"attack_{i}", swing(400 + i), 0.7)
save("attack", swing(405), 0.7)

# ---------------------------------------------------------------- hit (quill strikes a creature)
def hit(seed, big=0.0):
    rng = np.random.default_rng(seed)
    d = 0.45
    click = hp(noise(0.006, rng), 3000) * 1.6
    punch = np.sin(2 * np.pi * sweep_f(180 + 60 * big, 60, d)) * env(n(d), 0.0005, 0.06 + 0.04 * big) * 1.6
    crunch = bp(noise(d, rng), 600, 3500) * env(n(d), 0.0008, 0.04) * 1.1
    splat = bp(noise(d, rng), 250, 1200) * env(n(d), 0.004, 0.09) * 0.6 * (0.6 + 0.4 * rng.random(n(d)))   # wet ink
    ring = np.sin(2 * np.pi * 2400 * t(d)) * env(n(d), 0.0005, 0.05) * 0.08
    x = soft_clip(mix(click, punch, crunch, splat, ring), 1.8)
    return room(x, rng, 0.35, 0.2)

for i in range(4):
    save(f"hit_{i}", hit(500 + i, i * 0.2), 0.88)
save("hit", hit(505, 0.3), 0.88)

# ---------------------------------------------------------------- player hurt
def hurt(seed):
    rng = np.random.default_rng(seed)
    d = 0.6
    thud = lp(noise(d, rng), 220) * env(n(d), 0.001, 0.08) * 2.2
    drop = np.sin(2 * np.pi * sweep_f(420, 140, d)) * env(n(d), 0.002, 0.18) * 0.5   # falling tone = "ouch" without a voice
    shatter = bp(noise(d, rng), 2000, 9000) * env(n(d), 0.001, 0.05) * 0.5
    return room(soft_clip(mix(thud, drop, shatter), 1.5), rng, 0.4, 0.22)

save("hurt", hurt(600), 0.85)

# ---------------------------------------------------------------- clang (quill on hard surface)
def clang(seed):
    rng = np.random.default_rng(seed)
    d = 0.9
    partials = [(1.0, 1.0), (2.76, 0.5), (5.4, 0.3), (8.93, 0.18)]
    f0 = 620 + rng.uniform(-30, 30)
    tone = sum(a * np.sin(2 * np.pi * f0 * r * t(d)) * env(n(d), 0.0005, 0.25 / r ** 0.5) for r, a in partials)
    click = hp(noise(0.004, rng), 4000) * 1.5
    return room(mix(click, tone * 0.5), rng, 0.5, 0.25)

for i in range(3):
    save(f"clang_{i}", clang(700 + i), 0.75)
save("clang", clang(705), 0.75)

# ---------------------------------------------------------------- boss: heavy footfall and slam
def boss_step(seed):
    rng = np.random.default_rng(seed)
    d = 0.8
    sub = np.sin(2 * np.pi * sweep_f(55, 32, d)) * env(n(d), 0.002, 0.16) * 1.6
    body = lp(noise(d, rng), 180) * env(n(d), 0.002, 0.1) * 2.0
    rattle = []
    for k in range(6):   # the shelves and inkwells rattle after each step
        dl = n(rng.uniform(0.05, 0.3))
        g = bp(noise(0.05, rng), 1800, 6000) * env(n(0.05), 0.0005, 0.012) * rng.uniform(0.05, 0.15)
        rattle.append(np.concatenate([np.zeros(dl), g]))
    return room(soft_clip(mix(sub, body, *rattle), 1.3), rng, 0.6, 0.25)

for i in range(3):
    save(f"boss_step_{i}", boss_step(800 + i), 0.8)

def boss_slam(seed):
    rng = np.random.default_rng(seed)
    d = 1.6
    sub = np.sin(2 * np.pi * sweep_f(70, 28, d)) * env(n(d), 0.002, 0.35) * 2.0
    crack = bp(noise(d, rng), 800, 5000) * env(n(d), 0.0005, 0.05) * 1.6
    rumble = lp(noise(d, rng), 140) * env(n(d), 0.01, 0.5) * 1.5
    debris = []
    for k in range(18):
        dl = n(rng.uniform(0.08, 0.9))
        g = bp(noise(0.05, rng), 1500, 7000) * env(n(0.05), 0.0005, 0.015) * rng.uniform(0.05, 0.25)
        debris.append(np.concatenate([np.zeros(dl), g]))
    return room(soft_clip(mix(sub, crack, rumble, *debris), 1.6), rng, 0.9, 0.3)

save("boss_slam", boss_slam(900), 0.95)

# ---------------------------------------------------------------- paper tear (brittle parchment breaks)
def tear(seed):
    rng = np.random.default_rng(seed)
    d = 0.7
    grains = np.zeros(n(d))
    pos = 0
    while pos < n(d) * 0.75:   # many tiny fibre snaps, accelerating then thinning out
        g = bp(noise(0.004, rng), 1500, 9000) * rng.uniform(0.2, 1.0)
        grains[pos:pos + len(g)] += g[: len(grains[pos:pos + len(g)])]
        pos += int(rng.exponential(SR * 0.004))
    body = lp(noise(d, rng), 300) * env(n(d), 0.003, 0.08) * 1.4
    return room(mix(grains * np.linspace(1, 0.3, n(d)), body), rng, 0.4, 0.2)

save("brittle", tear(1000), 0.9)
# ---------------------------------------------------------------- item get (rising chime over a soft swell)
def item_get(seed):
    rng = np.random.default_rng(seed)
    d = 1.6
    notes = [293.66, 369.99, 440.0, 587.33]            # D F# A D: bright and certain
    x = np.zeros(n(d))
    for k, f in enumerate(notes):
        st = n(0.07 * k)
        tone = sum(a * np.sin(2 * np.pi * f * r * t(d - 0.07 * k)) for r, a in ((1, 1.0), (2, 0.35), (3, 0.15), (4.2, 0.08)))
        tone *= env(len(tone), 0.004, 0.55)
        x[st:st + len(tone)] += tone[: len(x) - st] * 0.5
    swell = bp(noise(d, rng), 2000, 9000) * np.sin(np.pi * np.clip(t(d) / 0.6, 0, 1)) * 0.12
    shimmer = sum(np.sin(2 * np.pi * (1760 + 40 * k) * t(d)) * env(n(d), 0.02, 0.4) * 0.05 for k in range(3))
    return room(mix(x, swell, shimmer), rng, 0.8, 0.3)

save("item_get", item_get(1100), 0.85)
print("sfx v2 done")
