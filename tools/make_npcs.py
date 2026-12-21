"""Characters of the kingdom, painted (same method as make_items_v3.py: lit volumes from distance
fields, cloth and paper grain, one small light of their own). Mature and dark, no cartoon shapes.

  NPC/cartographer_0..5.png   رسّامة الخرائط, the map-seller: a tall hooded figure in a cloak sewn
                              from old map scraps, a cracked vellum half-mask lit from below by the
                              lantern that hangs from her quill-staff, rolled maps in a satchel.
  NPC/cartographer_portrait.png  the same face, close, for the shop screen.
Feet at the bottom centre of a 300x300-unit frame, saved at 1.5 px per unit (ArtLibrary.K).
Run: python3 tools/make_npcs.py
"""
import math, os, sys
import numpy as np
import cv2
sys.path.insert(0, os.path.dirname(__file__))
import make_items_v3 as M
from make_items_v3 import Canvas, C, INK, noise, ragged, rot

TAU = math.tau
ROOT = os.path.join(os.path.dirname(__file__), "..", "Assets", "Art", "NPC")
LAMP = C("ffb85a")


def save(cv, name):
    os.makedirs(ROOT, exist_ok=True)
    cv.image().save(os.path.join(ROOT, name + ".png"))


def cartographer(i, portrait=False):
    ph = i / 6 * TAU
    cv = Canvas(300, 450, ss=3)
    sw = 2.5 * math.sin(ph)                   # a slow breathing sway of the upper body
    br = 1.2 * math.sin(ph)
    X = lambda x, y: x + sw * (1 - y / 300)   # sway grows toward the head
    g_cloth = noise(cv.N, 61, ((30, 0.45), (8, 0.35), (2, 0.2)))
    # the staff behind her right side: a tall dark quill-shaft of wood, a brass hook at the top
    st0, st1 = (206, 296), (X(214, 40), 40 + br)
    staff = cv.stroke([st0, (X(211, 170), 170), st1], 5.0, 3.6)
    cv.volume(staff, C("4a3424"), C("0c0806"), C("d8b890"), rough=0.6, spec=0.3, grain=g_cloth)
    cv.contour(staff, 0.7)
    nib = cv.poly([(st1[0] - 4, st1[1] + 2), (st1[0] + 4, st1[1] + 2), (st1[0] + 9, st1[1] - 22), (st1[0] + 1, st1[1] - 6)], smooth=False)
    cv.volume(nib, C("8a8c96"), C("1a1a22"), C("ffffff"), spec=0.9, shine=40)
    cv.contour(nib, 0.6)
    hook = cv.stroke([(st1[0] + 2, st1[1] + 8), (st1[0] + 16, st1[1] + 10), (st1[0] + 20, st1[1] + 18)], 1.6)
    cv.put(hook, C("6a5030"))
    # cloak: a tall hooded A-shape, hem frayed
    neck_y = 104 + br
    hem = ragged([(78, 292), (232, 292)], 3, 4, 14)
    cloak_pts = [(X(110, 118), neck_y + 12), (X(150, 96), neck_y - 4), (X(190, 118), neck_y + 12), (X(204, 168), 168),
                 (222, 240), (234, 286)] + hem[::-1][1:-1] + [(76, 286), (84, 240), (X(98, 168), 168)]
    cloak = cv.poly(cloak_pts[:6], smooth=True)
    cloak = np.maximum(cloak, cv.poly(cloak_pts, smooth=False))
    cloak = cv.blur(cloak, 0.6)
    cv.put(cv.blur(cloak, 8), INK, 0.4)
    cv.volume(cloak, C("2c2a3c"), C("07060c"), C("8a88a8"), rough=0.9, spec=0.08, grain=g_cloth, curve=1.4)
    # folds: long darker grooves falling from the shoulders, lit edges beside them
    for k, x in enumerate((104, 126, 150, 176, 198)):
        top = (X(x * 0.6 + 60, 130), 132)
        bot = (x + (x - 150) * 0.45, 288)
        f = cv.stroke([top, ((top[0] + bot[0]) / 2 + 3 * math.sin(k + ph * 0.5), 210), bot], 0.6, 3.0) * cloak
        cv.put(cv.blur(f, 1.2), C("050409"), 0.7)
        cv.put(cv.stroke([(top[0] - 2.5, top[1]), (bot[0] - 4, bot[1])], 0.4, 1.0) * cloak, C("4a4862"), 0.35)
    # map scraps sewn onto the cloak: old vellum with faded coastlines, cross-stitched in red
    rng = np.random.default_rng(14)
    for (px, py, ang, w_, h_) in ((168, 230, -0.18, 24, 18), (132, 262, 0.05, 20, 15), (180, 170, 0.2, 16, 13)):
        c0 = (X(px, py), py)
        corners = [rot((c0[0] + dx, c0[1] + dy), c0, ang) for dx, dy in ((-w_ / 2, -h_ / 2), (w_ / 2, -h_ / 2), (w_ / 2, h_ / 2), (-w_ / 2, h_ / 2))]
        pm = cv.poly(ragged(corners, int(px), 1.2, 4), smooth=False) * cloak
        shade = 0.35 + 0.35 * (1 - (py - 150) / 150)
        cv.put(pm, C("8a7350") * shade + C("1a140e") * (1 - shade), 0.92)
        cv.put(pm * g_cloth, C("3a2c1a"), 0.25)
        coast = [rot((c0[0] - w_ * 0.35 + t * w_ * 0.7, c0[1] + 4 * math.sin(t * 7 + px)), c0, ang) for t in np.linspace(0, 1, 7)]
        cv.put(cv.stroke(coast, 0.5) * pm, C("3a2a18"), 0.8)
        cv.put(cv.circle(rot((c0[0] + w_ * 0.15, c0[1] - h_ * 0.15), c0, ang), 1.0) * pm, C("7a1a14"), 0.9)
        for k in range(4):   # stitches on the top edge
            a = np.array(corners[0]) + (np.array(corners[1]) - np.array(corners[0])) * (0.15 + k * 0.23)
            cv.put(cv.stroke([tuple(a + [-1.2, -1.2]), tuple(a + [1.2, 1.2])], 0.45), C("8a2020"), 0.9)
            cv.put(cv.stroke([tuple(a + [1.2, -1.2]), tuple(a + [-1.2, 1.2])], 0.45), C("8a2020"), 0.9)
        cv.contour(pm, 0.35, C("120c08"), 0.8)
    # a leather map-case at her left hip, rolled maps standing out of it
    for k, (sx, ang, ln) in enumerate(((90, -0.32, 30), (99, -0.12, 36), (108, 0.1, 28))):
        b = (sx, 214); t = (sx + ln * math.sin(ang), 214 - ln * math.cos(ang))
        roll = cv.stroke([b, t], 9.0, 9.0)
        cv.volume(roll, C("a08a64"), C("2a2016"), C("f0e0c0"), rough=0.7, spec=0.15, grain=g_cloth)
        cv.put(cv.circle(t, 4.4), C("4a3a26")); cv.put(cv.circle(t, 2.2), C("1a120a"))
        cv.put(cv.stroke([(b[0] - 4, b[1] - ln * 0.5), (b[0] + 4, b[1] - ln * 0.5 - 1)], 0.8), C("7a1a14"), 0.8)
        cv.contour(roll, 0.4)
    bag = cv.poly([(74, 210), (126, 206), (128, 252), (78, 256)], smooth=False)
    cv.volume(bag, C("5a4430"), C("0c0906"), C("c0a080"), rough=0.9, spec=0.15, grain=g_cloth, curve=2.0)
    flap = cv.poly([(73, 208), (127, 204), (122, 226), (100, 232), (78, 228)], smooth=False)
    cv.volume(flap, C("6a5038"), C("14100a"), C("d0b090"), rough=0.9, spec=0.2, grain=g_cloth, curve=2.0)
    cv.put(cv.circle((100, 226), 2.6), C("b08a40")); cv.put(cv.circle((99.4, 225.4), 1.0), C("fff0c0"), 0.8)
    cv.put(cv.stroke([(74, 210), (X(150, 110), 112)], 2.2), C("1a120c"), 0.9)   # strap
    cv.contour(np.clip(bag + flap, 0, 1), 0.6)
    # the hand on the staff: a thin gloved hand
    hc = (X(206, 150), 150 + br)
    sleeve = cv.poly([(X(178, 128), 126), (X(196, 132), 134), (hc[0] + 4, hc[1] - 2), (hc[0] - 6, hc[1] + 8), (X(172, 150), 150)])
    cv.volume(sleeve, C("2a2838"), C("05040a"), C("7a78a0"), rough=0.9, spec=0.08, grain=g_cloth)
    hand = cv.poly([(hc[0] - 6, hc[1] - 5), (hc[0] + 7, hc[1] - 6), (hc[0] + 8, hc[1] + 6), (hc[0] - 5, hc[1] + 8)])
    cv.volume(hand, C("3a3028"), C("0a0806"), C("b09070"), spec=0.2)
    cv.contour(np.clip(sleeve + hand, 0, 1), 0.5)
    # hood: a deep cowl; inside, darkness and a cracked vellum half-mask lit from below
    hood_c = (X(150, 70), 70 + br)
    hood = cv.poly([(hood_c[0] - 30, hood_c[1] + 40), (hood_c[0] - 32, hood_c[1] + 6), (hood_c[0] - 20, hood_c[1] - 26),
                    (hood_c[0] + 2, hood_c[1] - 40), (hood_c[0] + 22, hood_c[1] - 28), (hood_c[0] + 32, hood_c[1] + 2),
                    (hood_c[0] + 30, hood_c[1] + 40), (hood_c[0], hood_c[1] + 48)])
    cv.volume(hood, C("302e42"), C("06050b"), C("8e8cb0"), rough=0.9, spec=0.1, grain=g_cloth, curve=1.2)
    opening = cv.poly([(hood_c[0] - 18, hood_c[1] + 30), (hood_c[0] - 19, hood_c[1] + 2), (hood_c[0] - 8, hood_c[1] - 18),
                       (hood_c[0] + 8, hood_c[1] - 18), (hood_c[0] + 19, hood_c[1] + 2), (hood_c[0] + 18, hood_c[1] + 30)])
    cv.put(opening, C("030206"))
    mask = cv.poly([(hood_c[0] - 13, hood_c[1] + 8), (hood_c[0] + 13, hood_c[1] + 8), (hood_c[0] + 12, hood_c[1] + 22),
                    (hood_c[0] + 2, hood_c[1] + 30), (hood_c[0] - 6, hood_c[1] + 28), (hood_c[0] - 12, hood_c[1] + 20)]) * opening
    yy = np.mgrid[0:cv.N, 0:cv.N][0].astype(np.float32) / cv.f
    under = np.clip((yy - (hood_c[1] + 6)) / 24, 0, 1)   # lamplight from below: brighter toward the chin
    face = C("2a2018")[None, None, :] * (1 - under[..., None]) + C("d8b88a")[None, None, :] * under[..., None]
    cv.put(mask, face)
    cv.put(cv.stroke([(hood_c[0] - 2, hood_c[1] + 12), (hood_c[0] + 3, hood_c[1] + 19), (hood_c[0] + 1, hood_c[1] + 26)], 0.45) * mask, C("2a1a10"), 0.9)
    cv.put(cv.stroke([(hood_c[0] - 9, hood_c[1] + 16), (hood_c[0] - 4, hood_c[1] + 24)], 0.4) * mask, C("2a1a10"), 0.7)
    cv.contour(mask, 0.4, C("0a0604"), 0.8)
    blink = 0.15 if i == 4 else 1.0
    for ex in (-7, 7):   # two small ember eyes above the mask
        e = (hood_c[0] + ex, hood_c[1] + 3)
        em = cv.poly([(e[0] - 3, e[1]), (e[0], e[1] - 1.4 * blink), (e[0] + 3, e[1]), (e[0], e[1] + 1.0 * blink)], smooth=False)
        cv.add(cv.blur(em, 2.0), C("ff8a2a"), 0.8)
        cv.add(em, C("ffd890"), 1.0)
    cv.contour(hood, 0.7)
    # the lantern swinging from the staff's hook, her one light
    sws = 0.22 * math.sin(ph + 0.6)
    top = (st1[0] + 20, st1[1] + 18)
    lamp = (top[0] + math.sin(sws) * 30, top[1] + math.cos(sws) * 30)
    cv.put(cv.stroke([top, lamp], 0.7), C("2a2018"))
    body = cv.poly([(lamp[0] - 7, lamp[1] + 2), (lamp[0] + 7, lamp[1] + 2), (lamp[0] + 8, lamp[1] + 22), (lamp[0] - 8, lamp[1] + 22)], smooth=False)
    cv.add(cv.blur(body, 26), LAMP, 0.45)
    glass = cv.poly([(lamp[0] - 5, lamp[1] + 5), (lamp[0] + 5, lamp[1] + 5), (lamp[0] + 6, lamp[1] + 19), (lamp[0] - 6, lamp[1] + 19)], smooth=False)
    cv.put(body, C("2a1e10"))
    cv.put(glass, C("ffcf7a"))
    cv.add(cv.blur(cv.circle((lamp[0], lamp[1] + 13), 2.6), 1.5), C("fff4d0"), 1.0)
    for dx in (-2, 2):
        cv.put(cv.stroke([(lamp[0] + dx, lamp[1] + 5), (lamp[0] + dx, lamp[1] + 19)], 0.5), C("2a1e10"), 0.9)
    cv.put(cv.poly([(lamp[0] - 8, lamp[1] + 2), (lamp[0], lamp[1] - 6), (lamp[0] + 8, lamp[1] + 2)], smooth=False), C("3a2a14"))
    cv.contour(body, 0.5)
    # lamplight catching the cloak edge nearest the lantern
    near = cv.blur(cv.circle((lamp[0], lamp[1] + 12), 40), 14) * np.clip(cloak + hood, 0, 1)
    cv.add(near, C("ff9a40"), 0.16)
    if portrait:
        return cv
    return cv


def portrait():
    """The head and shoulders, cropped from frame 0 and enlarged, for the shop screen."""
    cv = cartographer(0, portrait=True)
    img = cv.image()
    box = (int(90 * 1.5), int(10 * 1.5), int(250 * 1.5), int(170 * 1.5))
    return img.crop(box).resize((360, 360))


def build():
    for i in range(6):
        save(cartographer(i), f"cartographer_{i}")
    os.makedirs(ROOT, exist_ok=True)
    portrait().save(os.path.join(ROOT, "cartographer_portrait.png"))


if __name__ == "__main__":
    build()
