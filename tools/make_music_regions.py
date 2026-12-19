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


if __name__ == "__main__":
    import sys
    if "press" in sys.argv:
        lead_press()
        print("music: lead_press")
    else:
        drowned_archive()
        lead_press()
        print("music: drowned_archive, lead_press")
