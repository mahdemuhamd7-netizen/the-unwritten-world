"""Teaser trailer, ~35 s, 1920x1080 at 30 fps, built from the game's own art, sound and music.
Scenes (each encoded to its own file, then joined, then the sound mix laid on top):
  1 ink      0-4 s    a drop of ink falls and spreads a gold ring; opening line
  2 city     4-9 s    the title painting, slow push-in; the city waits
  3 explore  9-16 s   the hero runs through the start room, jumps, cuts down a margin moth
  4 seam     16-21 s  PALIMPSEST: the hero walks into a wall and comes out the other side
  5 items    21-25 s  seals and treasures rise one by one
  6 boss     25-30 s  the Blind Calligrapher, push-in, the slam
  7 title    30-36 s  title card and "demo out now"
Run from the project root: python3 tools/make_trailer.py   ->  Docs/Media/teaser.mp4 (+ teaser.gif)
"""
import math, os, subprocess, sys, json, random
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
sys.path.insert(0, os.path.dirname(__file__))
import preview_scene as ps

W, H, FPS = 1920, 1080, 30
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
ART = os.path.join(ROOT, "Assets/Art")
OUT = os.path.join(ROOT, "Docs/Media")
TMP = os.path.join(OUT, "_scenes")
os.makedirs(TMP, exist_ok=True)
AR = os.path.join(ROOT, "Assets/Fonts/DejaVuSans-Bold.ttf")
SERIF = "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf" if os.path.exists("/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf") else AR
GOLD = (245, 196, 87); PALE = (255, 242, 209); INDIGO = (11, 12, 30)
T = 96
K = 1.5            # ArtLibrary.K: character frames are drawn 1.5x
HERO_S = 1 / 3     # in-world scale of a hero frame (0.5 / K)

def art(p): return Image.open(os.path.join(ART, p)).convert("RGBA")
def frames(folder, name):
    out, i = [], 0
    while os.path.exists(os.path.join(ART, folder, f"{name}_{i}.png")):
        out.append(art(f"{folder}/{name}_{i}.png")); i += 1
    return out
def ease(x): x = max(0.0, min(1.0, x)); return x * x * (3 - 2 * x)
def font(path, size): return ImageFont.truetype(path, size)

def text(img, s, y, size=58, col=PALE, alpha=1.0, path=AR, glow=True, x=None):
    """Centred text with a soft dark glow behind it so it reads over any picture (Arabic shaped by raqm)."""
    if alpha <= 0: return
    f = font(path, size)
    lay = Image.new("RGBA", img.size)
    d = ImageDraw.Draw(lay)
    bb = d.textbbox((0, 0), s, font=f, direction="rtl" if path == AR and any("\u0600" <= ch <= "\u06ff" for ch in s) else None)
    tw = bb[2] - bb[0]
    px = (W - tw) // 2 - bb[0] if x is None else x
    kw = {"direction": "rtl"} if path == AR and any("\u0600" <= ch <= "\u06ff" for ch in s) else {}
    if glow:
        g = Image.new("RGBA", img.size); gd = ImageDraw.Draw(g)
        gd.text((px, y), s, font=f, fill=(0, 0, 0, int(200 * alpha)), **kw)
        lay.alpha_composite(g.filter(ImageFilter.GaussianBlur(10)))
    d.text((px, y), s, font=f, fill=col + (int(255 * alpha),), **kw)
    img.alpha_composite(lay)

def tint(img, rgba):
    """Lay a see-through colour over the whole frame (ImageDraw would replace pixels, not blend)."""
    img.alpha_composite(Image.new("RGBA", img.size, rgba))

def glow_layer(img, draw_fn, blur=0):
    """Draw shapes with alpha on their own layer, then blend it onto the frame."""
    lay = Image.new("RGBA", img.size)
    draw_fn(ImageDraw.Draw(lay))
    img.alpha_composite(lay.filter(ImageFilter.GaussianBlur(blur)) if blur else lay)

def vignette():
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    v = np.clip(((xx - W / 2) / (W * 0.62)) ** 2 + ((yy - H / 2) / (H * 0.62)) ** 2, 0, 1) ** 1.4
    a = (v * 200).astype(np.uint8)
    return Image.fromarray(np.dstack([np.zeros((H, W, 3), np.uint8), a]), "RGBA")
VIG = vignette()

def place_hero(img, fr, feet_x, feet_y, flip=False, scale=HERO_S, alpha=1.0):
    """Feet of a hero frame sit at (176, 314) in frame units (x K in pixels)."""
    im = fr.transpose(Image.FLIP_LEFT_RIGHT) if flip else fr
    im = im.resize((int(im.width * scale), int(im.height * scale)), Image.LANCZOS)
    if alpha < 1: im.putalpha(im.getchannel("A").point(lambda v: int(v * alpha)))
    fx = 176 * K * scale; fy = 314 * K * scale
    if flip: fx = im.width - fx
    img.alpha_composite(im, (int(feet_x - fx), int(feet_y - fy)))

class Scene:
    def __init__(self, name, dur): self.name, self.dur = name, dur
    def render(self, draw):
        n = int(round(self.dur * FPS))
        tmp = os.path.join(TMP, f"{self.name}.tmp.mp4"); dst = os.path.join(TMP, f"{self.name}.mp4")
        p = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS),
                              "-i", "-", "-c:v", "libx264", "-preset", "veryfast", "-crf", "18", "-pix_fmt", "yuv420p", tmp], stdin=subprocess.PIPE)
        for i in range(n):
            t = i / FPS
            img = draw(t, self.dur)
            fade = min(1.0, t / 0.35, (self.dur - t) / 0.35)   # every scene fades in and out of black
            if fade < 1:
                img = Image.blend(Image.new("RGBA", (W, H), (0, 0, 0, 255)), img, max(0.0, fade))
            p.stdin.write(img.convert("RGB").tobytes())
        p.stdin.close()
        assert p.wait() == 0, self.name
        os.replace(tmp, dst)
        print("scene", self.name, n, "frames")
        return dst

# ---------------------------------------------------------------- shared art
far = art("Environment/CityOfMargins/bg_far.png")
title_bg = art("UI/title_bg.png")
run = frames("Characters/Midad", "run"); idle = frames("Characters/Midad", "idle")
jump = frames("Characters/Midad", "jump"); fall = frames("Characters/Midad", "fall"); land = frames("Characters/Midad", "land")
attack = frames("Characters/Midad", "attack"); read = frames("Characters/Midad", "read")
moth_crawl = frames("Enemies/MarginMoth", "crawl"); moth_flip = frames("Enemies/MarginMoth", "flipped")
boss_idle = frames("Bosses/BlindCalligrapher", "idle"); boss_slam = frames("Bosses/BlindCalligrapher", "slam"); boss_raise = frames("Bosses/BlindCalligrapher", "raise")
room_move = ps.scene("movement", [], None, ret=True)
room_boss = ps.scene("boss_calligrapher", [], None, ret=True)
dust = [(random.Random(i).uniform(0, W), random.Random(i + 99).uniform(0, H), random.Random(i + 7).uniform(2, 5)) for i in range(60)]

def motes(img, t, warm=False):
    lay = Image.new("RGBA", img.size); d = ImageDraw.Draw(lay)
    for i, (x, y, r) in enumerate(dust):
        yy = (y - t * (18 + i % 7 * 4)) % H; xx = (x + math.sin(t * 0.7 + i) * 14) % W
        c = (255, 214, 140) if (warm or i % 3 == 0) else (190, 230, 255)
        d.ellipse([xx - r, yy - r, xx + r, yy + r], fill=c + (int(110 + 60 * math.sin(t * 2 + i)),))
    img.alpha_composite(lay)

def cam_crop(room, cx, cy, zoom=1.0):
    w, h = W / zoom, H / zoom
    x0 = min(max(cx - w / 2, 0), room.width - w); y0 = min(max(cy - h / 2, 0), room.height - h)
    return room.crop((int(x0), int(y0), int(x0 + w), int(y0 + h))).resize((W, H), Image.LANCZOS), x0, y0, zoom

# ---------------------------------------------------------------- 1 ink
def s_ink(t, dur):
    img = Image.new("RGBA", (W, H), INDIGO + (255,))
    lay = Image.new("RGBA", (W, H)); d = ImageDraw.Draw(lay)
    y = min(H / 2, -40 + t * t * 900)
    if t < 1.05:
        d.ellipse([W / 2 - 14, y - 22, W / 2 + 14, y + 14], fill=(24, 26, 60, 255), outline=GOLD + (200,), width=2)
    else:
        k = t - 1.05
        for j in range(3):
            r = 30 + (k - j * 0.18) * 520
            if r > 30:
                a = max(0, 1 - (k - j * 0.18) / 1.6)
                d.ellipse([W / 2 - r, H / 2 - r * 0.28, W / 2 + r, H / 2 + r * 0.28], outline=GOLD + (int(220 * a),), width=4)
        d.ellipse([W / 2 - 60, H / 2 - 16, W / 2 + 60, H / 2 + 16], fill=(24, 26, 60, 255))
    img.alpha_composite(lay)
    text(img, "قبل أن يُكتب العالم...", 690, 64, alpha=ease((t - 1.6) / 0.8))
    return img

# ---------------------------------------------------------------- 2 city
def s_city(t, dur):
    z = 1.0 + 0.08 * (t / dur)
    w, h = W / z, H / z
    img = title_bg.crop((int((W - w) * 0.55), int((H - h) * 0.4), int((W - w) * 0.55 + w), int((H - h) * 0.4 + h))).resize((W, H), Image.LANCZOS)
    motes(img, t, warm=True)
    img.alpha_composite(VIG)
    text(img, "مدينة الحواف... كُتبت نصفها، ونُسي الباقي", 860, 54, alpha=ease((t - 0.6) / 0.8))
    return img

# ---------------------------------------------------------------- 3 explore: run, jump, cut a moth
FLOOR = 10 * T
def hero_path(t):
    """x, feet y, frame for the explore run: run, hop the low platforms, land, slash at the moth."""
    x = 3 * T + t * 300
    if t < 4.2:
        hop = (t % 1.4) / 1.4 if 1.0 < t < 3.8 else 0
        y = FLOOR - math.sin(hop * math.pi) * 150
        if 0 < hop < 0.5: fr = jump[min(3, int(hop * 8))]
        elif hop >= 0.5: fr = fall[int(t * 10) % len(fall)]
        else: fr = run[int(t * 16) % len(run)]
        return x, y, fr
    x = 3 * T + 4.2 * 300
    k = t - 4.2
    if k < 0.5: return x, FLOOR, attack[min(len(attack) - 1, int(k * 10))]
    return x + (k - 0.5) * 300, FLOOR, run[int(t * 16) % len(run)]

def s_explore(t, dur):
    hx, hy, fr = hero_path(t)
    room, x0, y0, z = cam_crop(room_move, hx + 260, FLOOR - 260)
    img = room
    # the moth: crawls toward the hero, is cut and flips
    mx = 3 * T + 4.2 * 300 + 170 - (0 if t > 4.3 else (4.3 - t) * -40)
    sx = lambda wx: (wx - x0) * z
    if t < 4.35:
        m = moth_crawl[int(t * 12) % len(moth_crawl)].transpose(Image.FLIP_LEFT_RIGHT)
    else:
        m = moth_flip[int(t * 8) % len(moth_flip)]
    m = m.resize((m.width // 3, m.height // 3), Image.LANCZOS)
    img.alpha_composite(m, (int(sx(mx) - m.width / 2), int((FLOOR - y0) * z - 100 * K / 3)))
    place_hero(img, fr, sx(hx), (hy - y0) * z)
    if 4.25 < t < 4.6:   # the gold crescent of the sword cut
        a = 1 - (t - 4.25) / 0.35
        cx, cy = sx(hx) + 70, (hy - y0) * z - 70
        glow_layer(img, lambda d: d.arc([cx - 110, cy - 90, cx + 110, cy + 90], 280, 80, fill=GOLD + (int(200 * a),), width=26), blur=6)
        glow_layer(img, lambda d: d.arc([cx - 110, cy - 90, cx + 110, cy + 90], 280, 80, fill=PALE + (int(255 * a),), width=7))
    motes(img, t)
    img.alpha_composite(VIG)
    text(img, "عالمٌ واحد متصل... اركض، اقفز، واقطع", 920, 50, alpha=ease((t - 0.5) / 0.6))
    return img

# ---------------------------------------------------------------- 4 seam: through the wall
def s_seam(t, dur):
    wall_x = 24 * T
    hx = wall_x - 520 + t * 260
    through = hx > wall_x - 30
    if through: hx += T + 60          # comes out of the matching seam on the other face, same speed
    room, x0, y0, z = cam_crop(room_move, wall_x + 40, FLOOR - 300, 1.15)
    img = room
    sx = lambda wx: (wx - x0) * z; sy = lambda wy: (wy - y0) * z
    pulse = 0.6 + 0.4 * math.sin(t * 6)
    def seams(d):
        for face_x in (wall_x, wall_x + T):   # the two linked seams glow gold
            d.line([(sx(face_x), sy(7 * T)), (sx(face_x), sy(10 * T))], fill=GOLD + (int(200 * pulse),), width=22)
    glow_layer(img, seams, blur=10)
    link_a = ease((t - 0.5) / 0.8)
    def lines(d):
        for face_x in (wall_x, wall_x + T):
            d.line([(sx(face_x), sy(7 * T)), (sx(face_x), sy(10 * T))], fill=PALE + (255,), width=5)
        if link_a > 0:   # the stitched arc that shows the relation
            cx = sx(wall_x + T / 2); top = sy(7 * T) - 60
            d.arc([cx - 90, top - 70, cx + 90, top + 70], 200, 340, fill=GOLD + (int(220 * link_a),), width=6)
    glow_layer(img, lines)
    k = abs(hx - (wall_x + T + 30))
    if k < 60:   # flash as the hero crosses
        glow_layer(img, lambda d: d.ellipse([sx(wall_x + T / 2) - 120, sy(FLOOR - 70) - 120, sx(wall_x + T / 2) + 120, sy(FLOOR - 70) + 120], fill=PALE + (int(160 * (1 - k / 60)),)), blur=18)
    fr = read[int(t * 6) % len(read)] if t < 0.9 else run[int(t * 16) % len(run)]
    place_hero(img, fr, sx(hx if t >= 0.9 else wall_x - 520 + 0.9 * 260), sy(FLOOR), scale=HERO_S * z)
    motes(img, t)
    img.alpha_composite(VIG)
    text(img, "لا تكسر الجدار... غيّر علاقته", 900, 56, alpha=ease((t - 0.4) / 0.6))
    text(img, "نظام الطِّرس: اتصال، انعكاس، دوران", 980, 36, col=GOLD, alpha=ease((t - 1.4) / 0.6))
    return img

# ---------------------------------------------------------------- 5 items
ITEMS = ["seal_continuity", "seal_inversion", "seal_recurrence", "heart_shard", "ink_vessel", "quill_margin"]
item_frames = {n: frames("Items", n) for n in ITEMS}
def s_items(t, dur):
    img = far.resize((W, int(far.height * W / far.width))).crop((0, 0, W, H))
    tint(img, (8, 8, 26, 60))
    for i, n in enumerate(ITEMS):
        k = ease((t - 0.25 - i * 0.28) / 0.5)
        if k <= 0: continue
        cx = W / 2 + (i - 2.5) * 270; cy = 520 + (1 - k) * 80 + math.sin(t * 2.2 + i) * 10
        g = Image.new("RGBA", (W, H)); ImageDraw.Draw(g).ellipse([cx - 110, cy - 110, cx + 110, cy + 110], fill=(255, 214, 140, int(70 * k)))
        img.alpha_composite(g.filter(ImageFilter.GaussianBlur(22)))
        fr = item_frames[n][int(t * 4 + i) % len(item_frames[n])]
        fr = fr.resize((180, 180), Image.LANCZOS)
        if k < 1: fr.putalpha(fr.getchannel("A").point(lambda v: int(v * k)))
        img.alpha_composite(fr, (int(cx - 90), int(cy - 90)))
    motes(img, t, warm=True)
    img.alpha_composite(VIG)
    text(img, "أختام تُفتح بها الأبواب، وأسرارٌ لم تُكتب بعد", 820, 52, alpha=ease((t - 1.0) / 0.6))
    return img

# ---------------------------------------------------------------- 6 boss
def s_boss(t, dur):
    z = 1.0 + 0.12 * ease(t / dur)
    shake = (math.sin(t * 90) * 14 * max(0, 1 - (t - 3.0) / 0.5)) if t > 3.0 else 0
    room, x0, y0, _ = cam_crop(room_boss, 15 * T + shake, 8.5 * T, z)
    img = room
    tint(img, (6, 4, 18, 70))
    if t < 2.4: fr = boss_idle[int(t * 7) % len(boss_idle)]
    elif t < 3.0: fr = boss_raise[min(len(boss_raise) - 1, int((t - 2.4) * 9))]
    else: fr = boss_slam[min(len(boss_slam) - 1, int((t - 3.0) * 12))]
    sc = 0.5 * z * 1.25
    b = fr.resize((int(fr.width * sc), int(fr.height * sc)), Image.LANCZOS)
    feet_y = (12 * T - y0) * z
    img.alpha_composite(b, (int(W / 2 + 120 - 320 * sc), int(feet_y - 870 * sc)))
    place_hero(img, idle[int(t * 8) % len(idle)], W / 2 - 430, feet_y, scale=HERO_S * z)
    if 3.0 < t < 3.4:
        tint(img, (255, 240, 210, int(110 * (1 - (t - 3.0) / 0.4))))
    img.alpha_composite(VIG)
    text(img, "الخطّاط الأعمى", 120, 84, col=(255, 214, 170), alpha=ease((t - 0.8) / 0.6), path=AR)
    text(img, "يكتب العالم... ولا يراه", 230, 44, alpha=ease((t - 1.4) / 0.6))
    return img

# ---------------------------------------------------------------- 7 title
def s_title(t, dur):
    # the left part of the painting, enlarged: the city without the hero, so the title has room
    img = title_bg.crop((0, 70, 1600, 970)).resize((W, H), Image.LANCZOS)
    tint(img, (8, 6, 26, int(105 * ease(t / 0.8))))
    motes(img, t, warm=True)
    a = ease((t - 0.3) / 0.9)
    half = 380 * ease((t - 0.6) / 1.0)   # a gold rule drawn out from the centre under the title
    def rule(d):
        d.line([(W / 2 - half, 560), (W / 2 + half, 560)], fill=GOLD + (int(220 * a),), width=3)
        d.polygon([(W / 2, 545), (W / 2 + 12, 560), (W / 2, 575), (W / 2 - 12, 560)], fill=GOLD + (int(255 * a),))
    glow_layer(img, rule)
    text(img, "THE UNWRITTEN WORLD", 300, 118, col=PALE, alpha=a, path=SERIF)
    text(img, "العالم غير المكتوب", 450, 64, col=GOLD, alpha=ease((t - 0.9) / 0.7))
    text(img, "ديمو أندرويد متاح الآن", 700, 56, alpha=ease((t - 1.8) / 0.7))
    text(img, "github.com/mahdemuhamd7-netizen/the-unwritten-world", 790, 34, col=(200, 190, 240), alpha=ease((t - 2.3) / 0.7), path=AR)
    return img

SCENES = [("1_ink", 4.0, s_ink), ("2_city", 5.0, s_city), ("3_explore", 7.0, s_explore), ("4_seam", 5.0, s_seam),
          ("5_items", 4.0, s_items), ("6_boss", 5.0, s_boss), ("7_title", 6.0, s_title)]

def preview():
    """Full-size stills at the busiest moments, to check before the full render."""
    for name, dur, fn in SCENES:
        for k in (0.45, 0.75):
            fn(dur * k, dur).convert("RGB").save(os.path.join(TMP, f"still_{name}_{int(k * 100)}.jpg"), quality=88)

def build():
    files = [Scene(n, d).render(fn) for n, d, fn in SCENES]
    lst = os.path.join(TMP, "list.txt")
    open(lst, "w").write("".join(f"file '{f}'\n" for f in files))
    silent = os.path.join(TMP, "silent.mp4")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "concat", "-safe", "0", "-i", lst, "-c", "copy", silent], check=True)
    # sound: city music under the first scenes, the boss theme from the boss on, effects on the beats
    A = os.path.join(ROOT, "Audio")
    starts = {}; acc = 0.0
    for n, d, _ in SCENES: starts[n] = acc; acc += d
    total = acc
    sfx = [("sfx/land_1.wav", 1.05), ("sfx/item_get.wav", 1.1), ("sfx/step_0.wav", starts["3_explore"] + 0.4), ("sfx/jump_0.wav", starts["3_explore"] + 1.0),
           ("sfx/land_0.wav", starts["3_explore"] + 1.7), ("sfx/jump_1.wav", starts["3_explore"] + 2.4), ("sfx/land_2.wav", starts["3_explore"] + 3.1),
           ("sfx/attack_0.wav", starts["3_explore"] + 4.2), ("sfx/hit_2.wav", starts["3_explore"] + 4.3),
           ("sfx/transit_0.wav", starts["4_seam"] + 0.6), ("sfx/transit_1.wav", starts["4_seam"] + 2.1),
           ("sfx/item_get.wav", starts["5_items"] + 0.3), ("sfx/boss_step_0.wav", starts["6_boss"] + 0.8), ("sfx/boss_step_1.wav", starts["6_boss"] + 1.9),
           ("sfx/boss_slam.wav", starts["6_boss"] + 3.0), ("sfx/item_get.wav", starts["7_title"] + 0.4)]
    sfx = [(p, s) for p, s in sfx if os.path.exists(os.path.join(A, p))]
    cmd = ["ffmpeg", "-y", "-loglevel", "error", "-i", silent, "-i", os.path.join(A, "music/city_of_margins.ogg"), "-i", os.path.join(A, "music/boss_calligrapher_1.ogg")]
    for p, _ in sfx: cmd += ["-i", os.path.join(A, p)]
    b0 = starts["6_boss"]
    fl = [f"[1:a]atrim=0:{b0 + 0.6},afade=t=in:d=1.5,afade=t=out:st={b0 - 0.6}:d=1.2,volume=0.8[m1]",
          f"[2:a]atrim=0:{total - b0 + 1},adelay={int(b0 * 1000)}|{int(b0 * 1000)},afade=t=out:st={total - 1.8}:d=1.8,volume=0.85[m2]"]
    names = ["[m1]", "[m2]"]
    for i, (_, s) in enumerate(sfx):
        fl.append(f"[{3 + i}:a]adelay={int(s * 1000)}|{int(s * 1000)},volume=0.9[s{i}]"); names.append(f"[s{i}]")
    fl.append("".join(names) + f"amix=inputs={len(names)}:normalize=0,atrim=0:{total},alimiter=limit=0.9[aout]")
    final = os.path.join(OUT, "teaser.mp4")
    subprocess.run(cmd + ["-filter_complex", ";".join(fl), "-map", "0:v", "-map", "[aout]", "-c:v", "copy", "-c:a", "aac", "-b:a", "192k", "-shortest", final + ".tmp.mp4"], check=True)
    os.replace(final + ".tmp.mp4", final)
    # a small looping preview for the README (the explore and seam scenes)
    gif = os.path.join(OUT, "teaser.gif")
    s0 = starts["3_explore"] + 0.5
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-ss", str(s0), "-t", "9", "-i", final, "-vf",
                    "fps=12,scale=720:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=128[p];[b][p]paletteuse=dither=bayer:bayer_scale=4", gif], check=True)
    print("done", final, gif)

if __name__ == "__main__":
    if "--preview" in sys.argv: preview()
    else: build()
