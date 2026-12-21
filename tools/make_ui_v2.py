"""Interface art, second pass: the same gold line work, now on real materials (dark ink-stained
vellum for panels, oiled leather with gilt edges for buttons) and a title screen whose ledge is the
same painted stone as the world. Writes only these files:
  UI/panel_vellum.png      512x512 tileable fill for every arch panel
  UI/btn_normal.png, btn_hover.png, btn_pressed.png   9-slice buttons (margins 28 px)
  UI/title_bg.png          (rebuilt from the city layers, the hero and painted stone)
  UI/shop_map.png          a rolled map, the cartographer's ware (128 px)
Run: python3 tools/make_ui_v2.py
"""
import math, os, sys
import numpy as np
import cv2
from PIL import Image
sys.path.insert(0, os.path.dirname(__file__))
from make_items_v3 import Canvas, C, INK, noise, ragged

ART = os.path.join(os.path.dirname(__file__), "..", "Assets", "Art")
def out(p): return os.path.join(ART, p)


def tileable_noise(n, seed, scales):
    """Noise that wraps at the edges (sum of wrapped low-res grids)."""
    r = np.random.default_rng(seed)
    g = np.zeros((n, n), np.float32)
    for s, amp in scales:
        k = max(2, n // s)
        sm = r.random((k, k)).astype(np.float32)
        big = np.tile(sm, (3, 3))
        big = cv2.resize(big, (n * 3, n * 3), interpolation=cv2.INTER_CUBIC)
        g += big[n:2 * n, n:2 * n] * amp
    return (g - g.min()) / max(g.max() - g.min(), 1e-6)


def panel_vellum():
    n = 512
    g = tileable_noise(n, 3, ((128, 0.4), (32, 0.3), (8, 0.2), (2, 0.1)))
    stain = tileable_noise(n, 9, ((170, 1.0),))
    base = C("0b0c16")[None, None, :] * (1 - g[..., None]) + C("1a1a2a")[None, None, :] * g[..., None]
    base = base * (0.75 + 0.25 * stain[..., None])
    # faint ruled lines and ghost script, as if the panel were a page written over many times
    img = (np.clip(base, 0, 1) * 255).astype(np.uint8)
    r = np.random.default_rng(5)
    for y in range(24, n, 48):
        cv2.line(img, (0, y), (n, y), (40, 36, 52), 1, cv2.LINE_AA)
        x = int(r.uniform(0, 60))
        while x < n - 20:
            w = int(r.uniform(14, 44))
            pts = np.array([[x + t, y - 6 - int(5 * math.sin(t * 0.45 + x))] for t in range(0, w, 3)], np.int32)
            cv2.polylines(img, [pts], False, (34, 32, 46), 1, cv2.LINE_AA)
            x += w + int(r.uniform(6, 20))
    Image.fromarray(img).save(out("UI/panel_vellum.png"))


def button(state):
    W, H = 256, 96
    g = noise(W * 4, {"normal": 1, "hover": 2, "pressed": 3}[state], ((40, 0.5), (10, 0.3), (3, 0.2)))
    g = cv2.resize(g, (W, H))
    yy = np.linspace(0, 1, H)[:, None]
    top, bot = {"normal": (C("1c1826"), C("08070c")), "hover": (C("2a2236"), C("0e0b14")), "pressed": (C("3a2a14"), C("140e06"))}[state]
    rgb = top[None, None, :] * (1 - yy[..., None]) + bot[None, None, :] * yy[..., None]
    rgb = rgb * (0.85 + 0.3 * g[..., None])
    img = (np.clip(rgb, 0, 1) * 255).astype(np.uint8)
    a = np.zeros((H, W), np.uint8)
    cv2.rectangle(a, (2, 2), (W - 3, H - 3), 255, -1)
    gold = (int(0.96 * 255), int(0.77 * 255), int(0.34 * 255)) if state != "normal" else (int(0.62 * 255), int(0.48 * 255), int(0.22 * 255))
    cv2.rectangle(img, (3, 3), (W - 4, H - 4), gold, 2, cv2.LINE_AA)
    cv2.rectangle(img, (9, 9), (W - 10, H - 10), tuple(int(c * 0.55) for c in gold), 1, cv2.LINE_AA)
    for cx, cy in ((9, H // 2), (W - 10, H // 2)):   # gilt studs at the ends of the bar
        pts = np.array([[cx, cy - 7], [cx + 7, cy], [cx, cy + 7], [cx - 7, cy]], np.int32)
        cv2.fillPoly(img, [pts], gold, cv2.LINE_AA)
    cv2.line(img, (12, 5), (W - 13, 5), tuple(min(255, int(c * 1.2)) for c in gold), 1, cv2.LINE_AA)   # lit top edge
    Image.fromarray(np.dstack([img, a]), "RGBA").save(out(f"UI/btn_{state}.png"))


def title_bg():
    far = Image.open(out("Environment/CityOfMargins/bg_far.png")).convert("RGBA").resize((1920, 1170)).crop((0, 45, 1920, 1125))
    mid = Image.open(out("Environment/CityOfMargins/bg_mid.png")).convert("RGBA").resize((1920, 1170)).crop((0, 45, 1920, 1125))
    far.alpha_composite(mid)
    # the ledge: painted stone of the city, its top lit by the dusk, falling into shadow below
    rock = np.array(Image.open(out("Environment/CityOfMargins/wall_tile.png")).convert("RGB")).astype(np.float32) / 255
    th, tw = rock.shape[:2]
    tiled = np.tile(rock, (1080 // th + 2, 1920 // tw + 2, 1))[:1080, :1920]
    m = np.zeros((1080, 1920), np.uint8)
    edge = ragged([(1150, 1080), (1210, 850), (1260, 812), (1420, 796), (1600, 790), (1920, 800), (1920, 1080)], 7, 7, 6)
    cv2.fillPoly(m, [np.array(edge, np.int32)], 255, cv2.LINE_AA)
    mf = m.astype(np.float32) / 255
    d = cv2.distanceTransform((m > 127).astype(np.uint8), cv2.DIST_L2, 5)
    depth = np.clip(d / 150, 0, 1) ** 0.8
    col = tiled * (1 - 0.85 * depth[..., None])
    col = col * np.array([0.95, 0.9, 1.05])
    rim = np.clip(1 - d / 6, 0, 1) * mf
    top_side = np.zeros_like(mf); top_side[:860] = 1
    col = col + C("e8c890")[None, None, :] * (rim * top_side * 0.55)[..., None]
    arr = np.dstack([np.clip(col, 0, 1) * 255, mf * 255]).astype(np.uint8)
    far.alpha_composite(Image.fromarray(arr, "RGBA"))
    md = Image.open(out("Characters/Midad/idle_0.png"))
    MW, MH, OX, OY = 352, 336, 80, 32
    if md.width != 192:
        md = md.resize((MW, MH), Image.LANCZOS).crop((OX, OY, OX + 192, OY + 288))
    far.alpha_composite(md, (1430, 796 - 282))
    near = Image.open(out("Environment/CityOfMargins/bg_near.png")).convert("RGBA").resize((1920, 1170)).crop((0, 45, 1920, 1125))
    far.alpha_composite(near)
    # a vignette so the menu in the middle stays the brightest thing
    yy, xx = np.mgrid[0:1080, 0:1920].astype(np.float32)
    v = np.clip(((xx - 960) / 1100) ** 2 + ((yy - 540) / 700) ** 2, 0, 1)
    img = np.array(far.convert("RGB")).astype(np.float32) * (1 - 0.45 * v[..., None])
    Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).save(out("UI/title_bg.png"))


def shop_map():
    cv = Canvas(160, 128)
    # a half-unrolled map: the roll on the left, the sheet curling out to the right
    sheet = cv.poly(ragged([(52, 40), (138, 46), (134, 118), (54, 112)], 2, 1.6, 5), smooth=False)
    g = noise(cv.N, 4, ((30, 0.5), (8, 0.3), (2, 0.2)))
    cv.put(cv.blur(sheet, 5), INK, 0.4)
    cv.volume(sheet, C("b8a078"), C("3a2c1a"), C("fff0d0"), rough=0.9, spec=0.1, grain=g, curve=2.0)
    for pts in ([(62, 70), (76, 62), (90, 72), (104, 64), (118, 76), (128, 70)], [(66, 96), (84, 90), (100, 98), (124, 92)]):
        cv.put(cv.stroke(pts, 0.8) * sheet, C("3a2a18"), 0.8)
    cv.put(cv.stroke([(92, 58), (96, 104)], 0.4) * sheet, C("6a4a2a"), 0.6)
    cv.put(cv.stroke([(70, 84), (126, 80)], 0.4) * sheet, C("6a4a2a"), 0.6)
    x = cv.stroke([(108, 84), (114, 90)], 1.0) + cv.stroke([(114, 84), (108, 90)], 1.0)
    cv.put(np.clip(x, 0, 1) * sheet, C("8a1c14"))
    cv.contour(sheet, 0.6)
    roll = cv.stroke([(48, 30), (50, 124)], 14, 14)
    cv.volume(roll, C("a8906a"), C("2a2016"), C("fff0d0"), rough=0.8, spec=0.2, grain=g)
    cv.contour(roll, 0.6)
    cv.put(cv.stroke([(40, 76), (58, 78)], 2.0), C("7a1a14"))
    return cv


if __name__ == "__main__":
    panel_vellum()
    for s in ("normal", "hover", "pressed"):
        button(s)
    title_bg()
    shop_map().image().save(out("UI/shop_map.png"))
