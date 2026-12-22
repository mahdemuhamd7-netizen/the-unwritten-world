"""Music for the regions after the City of Margins, in the same synthesised voice (tools/make_audio.py).

drowned_archive: the Drowned Ink Archive. Slower than the city, in maqam Kurd on D, the oud low and
sparse, qanun drops like water from the shelves, a deep drone and slow page-turn swells.
lead_press: the Lead Press. Maqam Hijaz on D over a machine pulse: the press stroke on every beat,
metal clanks off the beat, steam hisses at the bar ends, the qanun sings over the noise.
Run: python3 tools/make_music_regions.py
"""
import numpy as np
import make_audio as m

KURD = [1.0, 16 / 15, 6 / 5, 4 / 3, 3 / 2, 8 / 5, 9 / 5, 2.0]   # D Eb F G A Bb C D


def kdeg(i, base=m.D3):
    o, k = divmod(i, 7)
    return base * KURD[k] * (2 ** o)


def drowned_archive():
    bpm = 54; beat = 60 / bpm; beats = 64; total = beats * beat + 2.5
    y = np.zeros(int(m.SR * total))

    def place(x, sec):
        s = int(m.SR * sec); y[s:s + len(x)] += x[:len(y) - s]

    phrase_a = [(0, 2), (1, 1), (2, 1), (3, 2), (2, 1), (1, 1), (0, 4), (None, 4)]
    phrase_b = [(4, 2), (3, 1), (2, 1), (3, 1.5), (4, 0.5), (5, 2), (4, 2), (2, 2), (1, 1), (0, 1), (None, 2)]
    t = 0.0
    for part in (phrase_a, phrase_b, phrase_a, phrase_b):
        for d, b in part:
            if d is not None:
                place(m.oud(kdeg(d, m.D3 / 2) * 2, b * beat * 2.0) * 0.7, t)
            t += b * beat
    # water drops: high qanun notes at uneven times, falling from the shelves
    rng = np.random.default_rng(11)
    k = 0.5
    while k < beats - 1:
        place(m.qanun(kdeg(int(rng.integers(7, 12)), m.D3), 1.4) * 0.18, k * beat)
        k += float(rng.choice([1.5, 2.0, 2.5, 3.0]))
    # bells at the phrase heads
    for b in (0, 16, 32, 48):
        place(m.bell(kdeg(0, m.D3), 4.0) * 0.12, b * beat)
    tt = m.t_(total)
    drone = (np.sin(2 * np.pi * m.D3 / 4 * tt) + 0.6 * np.sin(2 * np.pi * m.D3 / 2 * tt)
             + 0.25 * np.sin(2 * np.pi * m.D3 * 0.6 * tt)) * (0.55 + 0.45 * np.sin(2 * np.pi * tt / (beats * beat / 4)))
    y += m.lp(drone, 380) * 0.16
    for b in range(4, beats, 8):
        place(m.whoosh(1.6, 180, 520) * 0.07, b * beat)
    y = m.reverb(y, 0.45)
    m.save_ogg("drowned_archive", m.loop_tail(y, int(m.SR * 2.5)))


HIJAZ = [1.0, 16 / 15, 5 / 4, 4 / 3, 3 / 2, 8 / 5, 16 / 9, 2.0]   # D Eb F# G A Bb C D


def hdeg(i, base=m.D3):
    o, k = divmod(i, 7)
    return base * HIJAZ[k] * (2 ** o)


def lead_press():
    bpm = 84; beat = 60 / bpm; beats = 64; total = beats * beat + 2.0
    y = np.zeros(int(m.SR * total))

    def place(x, sec):
        s = int(m.SR * sec); y[s:s + len(x)] += x[:len(y) - s]

    for b in range(beats):   # the press: a heavy stroke on the beat, a clank on the off-beat
        place(m.thump(55.0 if b % 4 == 0 else 70.0, 0.35, 0.6) * (0.55 if b % 4 == 0 else 0.3), b * beat)
        if b % 2 == 1:
            place(m.bell(310.0 + 40.0 * (b % 3), 0.25, (1, 2.76, 5.4, 8.9)) * 0.09, b * beat + beat * 0.5)
        if b % 8 == 7:   # steam
            place(m.hp(m.noise(0.7), 2500) * np.linspace(0.12, 0.0, int(m.SR * 0.7)), b * beat + beat * 0.25)
    phrase_a = [(0, 1), (1, 0.5), (2, 0.5), (3, 1), (2, 1), (1, 1), (0, 2), (None, 1),
                (4, 1), (3, 0.5), (2, 0.5), (1, 2), (None, 2)]
    phrase_b = [(4, 1), (5, 1), (6, 0.5), (5, 0.5), (4, 1), (3, 1), (2, 1), (1, 0.5), (2, 0.5), (0, 3), (None, 3)]
    t = 4 * beat
    for part in (phrase_a, phrase_b, phrase_a, phrase_b):
        for d, bb in part:
            if d is not None:
                place(m.qanun(hdeg(d, m.D3 * 2), bb * beat * 1.6) * 0.32, t)
                place(m.oud(hdeg(d, m.D3), bb * beat * 1.6) * 0.3, t)
            t += bb * beat
            if t > total - 3:
                break
    tt = m.t_(total)
    drone = (np.sin(2 * np.pi * m.D3 / 4 * tt) + 0.4 * np.sin(2 * np.pi * m.D3 * 0.375 * tt))
    y += m.lp(drone, 300) * 0.14
    y = m.reverb(y, 0.28)
    m.save_ogg("lead_press", m.loop_tail(y, int(m.SR * 2.0)))


import sys
if __name__ == "__main__" and "regions" not in sys.argv:
    if "press" in sys.argv:
        lead_press()
        print("music: lead_press")
    else:
        drowned_archive()
        lead_press()
        print("music: drowned_archive, lead_press")


# ---------------------------------------------------------------- regions 4–20
# One generator, each region its own maqam, tempo and colour of sound.
MAQAM = {
    "rast": [1.0, 9 / 8, 27 / 22, 4 / 3, 3 / 2, 27 / 16, 11 / 6, 2.0],
    "bayati": [1.0, 12 / 11, 6 / 5, 4 / 3, 3 / 2, 8 / 5, 16 / 9, 2.0],
    "saba": [1.0, 12 / 11, 6 / 5, 9 / 7, 3 / 2, 8 / 5, 16 / 9, 2.0],
    "nahawand": [1.0, 9 / 8, 6 / 5, 4 / 3, 3 / 2, 8 / 5, 15 / 8, 2.0],
    "ajam": [1.0, 9 / 8, 5 / 4, 4 / 3, 3 / 2, 5 / 3, 15 / 8, 2.0],
    "sikah": [1.0, 12 / 11, 27 / 22, 4 / 3, 3 / 2, 18 / 11, 11 / 6, 2.0],
    "hijaz": HIJAZ, "kurd": KURD,
}
# name: maqam, bpm, base (Hz), lead (oud|qanun|bell|ney), pulse (none|daf|thump|tick), texture (none|water|wind|fire|rain)
REGION_MUSIC = {
    "blooming_garden": ("ajam", 72, 196.0, "qanun", "daf", "wind"),
    "inverted_tower": ("sikah", 60, 220.0, "bell", "none", "wind"),
    "bindery": ("bayati", 92, 146.8, "oud", "tick", "none"),
    "ash_index": ("hijaz", 66, 130.8, "oud", "thump", "fire"),
    "glass_inkwells": ("ajam", 58, 261.6, "bell", "none", "water"),
    "footnote_caverns": ("saba", 70, 146.8, "oud", "daf", "water"),
    "seal_vaults": ("nahawand", 64, 130.8, "qanun", "thump", "none"),
    "wind_scriptorium": ("rast", 88, 196.0, "ney", "daf", "wind"),
    "palimpsest_sea": ("bayati", 54, 146.8, "ney", "none", "water"),
    "clockwork_calendar": ("nahawand", 100, 174.6, "qanun", "tick", "none"),
    "edge_of_page": ("sikah", 46, 220.0, "bell", "none", "wind"),
    "writers_desk": ("rast", 62, 146.8, "oud", "none", "fire"),
    "lost_concordance": ("hijaz", 76, 164.8, "qanun", "daf", "none"),
    "gutter_of_ink": ("kurd", 80, 123.5, "oud", "thump", "rain"),
    "garden_calligraphy": ("bayati", 68, 196.0, "ney", "daf", "wind"),
    "theatre_stories": ("saba", 84, 174.6, "qanun", "daf", "none"),
    "first_draft": ("rast", 50, 196.0, "bell", "none", "none"),
    "eraser_quarries": ("saba", 64, 146.8, "oud", "thump", "none"),
    "ruler_steppe": ("rast", 80, 174.6, "qanun", "daf", "wind"),
    "stapler_fortress": ("nahawand", 96, 130.8, "qanun", "thump", "none"),
    "sharpener_mills": ("bayati", 96, 146.8, "oud", "tick", "none"),
    "folded_lands": ("ajam", 76, 220.0, "qanun", "none", "wind"),
    "pinboard_atlas": ("kurd", 72, 146.8, "oud", "tick", "none"),
    "postal_tubes": ("hijaz", 92, 164.8, "qanun", "daf", "wind"),
    "whiteout_glacier": ("sikah", 52, 246.9, "bell", "none", "wind"),
    "highlighter_caves": ("saba", 58, 130.8, "bell", "none", "water"),
    "compass_observatory": ("rast", 66, 220.0, "qanun", "none", "none"),
    "scissors_canyon": ("hijaz", 88, 146.8, "oud", "thump", "wind"),
    "typewriter_highlands": ("nahawand", 108, 146.8, "qanun", "tick", "none"),
}


def ney(freq, dur):
    t = m.t_(dur)
    vib = 1 + 0.006 * np.sin(2 * np.pi * 5.2 * t) * np.clip(t / 0.4, 0, 1)
    ph = 2 * np.pi * np.cumsum(freq * vib) / m.SR
    tone = np.sin(ph) + 0.25 * np.sin(2 * ph) + 0.1 * np.sin(3 * ph)
    breath = m.bp(m.noise(dur), freq * 0.8, freq * 3.0) * 0.25
    env = np.clip(t / 0.12, 0, 1) * np.clip((dur - t) / 0.3, 0, 1)
    return (tone + breath) * env * 0.6


def region_theme(name):
    scale_name, bpm, base, lead, pulse, tex = REGION_MUSIC[name]
    sc = MAQAM[scale_name]
    rng = np.random.default_rng(sum(map(ord, name)))
    beat = 60 / bpm; beats = 48; total = beats * beat + 2.0
    y = np.zeros(int(m.SR * total))

    def place(x, sec):
        s = int(m.SR * sec); y[s:s + len(x)] += x[:len(y) - s]

    def deg(i):
        o, k = divmod(i, 7)
        return base * sc[k] * (2 ** o)

    # a melody that walks the maqam: mostly steps, a leap now and then, resting on the tonic
    t = 2 * beat; d = 0
    while t < total - 4 * beat:
        dur = float(rng.choice([0.5, 1, 1, 1.5, 2]))
        d = int(np.clip(d + rng.choice([-2, -1, -1, 0, 1, 1, 2, 3]), -2, 8))
        if rng.random() < 0.15:
            t += dur * beat
            continue
        f = deg(d)
        voice = {"oud": m.oud(f, dur * beat * 1.8) * 0.7, "qanun": m.qanun(f * 2, dur * beat * 1.6) * 0.35,
                 "bell": m.bell(f * 2, dur * beat * 2.5) * 0.25, "ney": ney(f * 2, dur * beat * 1.05) * 0.5}[lead]
        place(voice, t)
        if rng.random() < 0.3:   # a quiet answer an octave below
            place(m.oud(deg(d - 7), beat * 1.6) * 0.3, t + beat * 0.5)
        t += dur * beat
    for b in range(beats):
        if pulse == "daf" and b % 2 == 0:
            place(m.daf("dum" if b % 4 == 0 else "tak") * 0.25, b * beat)
        elif pulse == "thump":
            place(m.thump(55.0, 0.3, 0.5) * (0.4 if b % 4 == 0 else 0.18), b * beat)
        elif pulse == "tick":
            place(m.bell(1800.0, 0.06, (1, 2.7)) * 0.08, b * beat)
            place(m.bell(1500.0, 0.06, (1, 2.7)) * 0.05, b * beat + beat / 2)
    tt = m.t_(total)
    drone = np.sin(2 * np.pi * base / 2 * tt) + 0.5 * np.sin(2 * np.pi * base * 0.75 * tt)
    y += m.lp(drone, 400) * 0.1 * (0.6 + 0.4 * np.sin(2 * np.pi * tt / (beats * beat / 3)))
    n = m.noise(total)
    if tex == "water":
        y += m.lp(n, 600) * 0.03 * (0.5 + 0.5 * np.sin(2 * np.pi * 0.2 * tt))
    elif tex == "wind":
        y += m.bp(n, 300, 1200) * 0.04 * (0.4 + 0.6 * np.sin(2 * np.pi * 0.11 * tt) ** 2)
    elif tex == "fire":
        crack = (rng.random(len(n)) > 0.9996).astype(float)
        y += m.hp(crack, 1500) * 0.4 + m.lp(n, 250) * 0.03
    elif tex == "rain":
        y += m.hp(n, 3000) * 0.025
    y = m.reverb(y, 0.35)
    m.save_ogg(name, m.loop_tail(y, int(m.SR * 2.0)))


if __name__ == "__main__" and "regions" in sys.argv:
    for nm in REGION_MUSIC:
        region_theme(nm)
        print("music:", nm)
