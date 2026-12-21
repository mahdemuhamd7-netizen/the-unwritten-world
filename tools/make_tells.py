"""Attack tells: one sound per kind of attack, so the ear knows what is coming before the eye does
(a charge growls and scrapes, a leap creaks like a drawn spring, a swoop breathes in, a spit
gurgles up), plus a bright glint at the instant the attack is released. Run: python3 tools/make_tells.py
"""
import importlib.util, os
import numpy as np
from scipy import signal

spec = importlib.util.spec_from_file_location("ma", os.path.join(os.path.dirname(__file__), "make_audio.py"))
ma = importlib.util.module_from_spec(spec); spec.loader.exec_module(ma)
SR = ma.SR

def growl(dur, f0, f1):
    t = ma.t_(dur); f = np.linspace(f0, f1, len(t)) * (1 + 0.08 * np.sin(2 * np.pi * 23 * t))
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = signal.sawtooth(ph) * 0.6 + np.sin(ph * 0.5) * 0.4
    return ma.lp(x, 700) * np.linspace(0.2, 1, len(t)) ** 1.5 * np.exp(-np.maximum(0, t - dur * 0.85) * 40)

def creak(dur):
    t = ma.t_(dur); f = 70 + 160 * (t / dur) ** 2
    pulses = signal.square(2 * np.pi * np.cumsum(f) / SR, 0.12)
    return ma.bp(pulses, 300, 2400) * np.linspace(0.3, 1, len(t)) * np.exp(-np.maximum(0, t - dur * 0.9) * 50)

S = {}
S["tell_charge"] = ma.mix(growl(0.62, 70, 130), ma.scratch(0.6, 70) * 0.35)
S["tell_hop"] = ma.mix(creak(0.6), ma.thump(80, 0.3, 0.3) * 0.25)
S["tell_swoop"] = ma.mix(ma.whoosh(0.6, 2400, 500) * 0.8, ma.bell(ma.deg(5, ma.D3 * 4), 0.6, (1, 2.7)) * 0.12)
t = ma.t_(0.6)
S["tell_spit"] = ma.mix(ma.lp(ma.noise(0.6), 500) * (0.5 + 0.5 * np.sin(2 * np.pi * (6 + 18 * t) * t)) * np.linspace(0.2, 1, len(t)),
                        np.sin(2 * np.pi * np.cumsum(180 + 420 * t) / SR) * 0.3 * t)
S["tell_now"] = ma.mix(ma.bell(1760, 0.35, (1, 2.76, 5.4)) * 0.8, ma.hp(ma.noise(0.05), 5000) * ma.env(int(SR * 0.05), 0.0005, 0.01) * 0.4)
for k, v in S.items():
    ma.save_wav(k, v, 0.7)
print("tells:", len(S))
