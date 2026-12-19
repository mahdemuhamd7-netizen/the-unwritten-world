"""Composite preview of a room built from the same room data and art files the game loads.
Not an engine capture: no lighting, particles or animation. Run: python3 tools/preview_scene.py"""
import json, os
from PIL import Image, ImageDraw
A = "Assets/Art/"; T = 96
def load(p): return Image.open(A + p).convert("RGBA")
def scene(room_id, actors, out, view=None, dark=False, links=(), ret=False):
    room = json.load(open(f"Resources/Rooms/{room_id}.json", encoding="utf-8"))
    W, H = room["size"][0] * T, room["size"][1] * T
    far = load("Environment/CityOfMargins/bg_far.png"); mid = load("Environment/CityOfMargins/bg_mid.png")
    img = Image.new("RGBA", (W, H), (11, 18, 38, 255))
    for x in range(0, W, far.width): img.alpha_composite(far, (x, -60))
    for x in range(0, W, mid.width): img.alpha_composite(mid, (x, H - mid.height + 140))
    tile = load("Environment/wall_tile.png"); edge = load("Environment/surface_edge.png")
    solids = [[v * T for v in r] for r in room["solids"]]
    for x, y, w, h in solids:
        x, y, w, h = int(x), int(y), int(w), int(h)
        for i in range(0, w, 192):
            for j in range(0, h, 192):
                img.alpha_composite(tile.crop((0, 0, min(192, w - i), min(192, h - j))), (x + i, y + j))
        ImageDraw.Draw(img).rectangle([x, y, x + w - 1, y + h - 1], outline=(18, 15, 28, 255), width=3)
    for x, y, w, h in solids:
        covered = any(o != [x, y, w, h] and o[0] < x + w - 4 and o[0] + o[2] > x + 4 and o[1] < y - 2 and o[1] + o[3] > y - 6 for o in solids)
        if y > 0 and not covered:
            for i in range(0, int(w), 192):
                img.alpha_composite(edge.crop((0, 0, min(192, int(w) - i), 40)), (int(x) + i, int(y) - 6))
    d = ImageDraw.Draw(img)
    for b in room.get("brittle", []):
        x, y, w, h = [v * T for v in b["rect"]]; d.rectangle([x, y, x + w, y + h], fill=(178, 140, 90), outline=(70, 50, 30), width=3)
    for sp in room.get("spikes", []):
        x, y, w, h = [v * T for v in sp]
        for k in range(int(x), int(x + w), 24): d.polygon([(k, y + h), (k + 12, y), (k + 24, y + h)], fill=(140, 26, 26))
    for an in room.get("anchors", []):
        x, y, w, h = [v * T for v in an]; d.ellipse([x + w / 2 - 30, y + h / 2 - 30, x + w / 2 + 30, y + h / 2 + 30], outline=(38, 140, 90), width=5)
    if dark:
        ov = Image.new("RGBA", img.size, (5, 5, 10, 225)); img.alpha_composite(ov); d = ImageDraw.Draw(img)
    cols = {"continuity": (46, 97, 217), "inversion": (209, 51, 51), "recurrence": (217, 158, 26)}
    seg = {}
    for s in room["seams"]:
        f, x, y, L = s["face"], s["x"] * T, s["y"] * T, s["len"] * T
        p = {"top": [(x, y - 3), (x + L, y - 3)], "bottom": [(x, y + T + 3), (x + L, y + T + 3)], "left": [(x - 3, y), (x - 3, y + L)], "right": [(x + T + 3, y), (x + T + 3, y + L)]}[f]
        seg[s["id"]] = p
        d.line(p, fill=(242, 214, 110, 255) if not dark else (255, 230, 140, 255), width=6)
    for a, b, kind in links:
        pa = [(seg[a][0][0] + seg[a][1][0]) / 2, (seg[a][0][1] + seg[a][1][1]) / 2]; pb = [(seg[b][0][0] + seg[b][1][0]) / 2, (seg[b][0][1] + seg[b][1][1]) / 2]
        for sid in (a, b): d.line(seg[sid], fill=cols[kind], width=8)
        mid_ = ((pa[0] + pb[0]) / 2, (pa[1] + pb[1]) / 2 - 60 - abs(pa[0] - pb[0]) * 0.08)
        pts = [((1 - t) ** 2 * pa[0] + 2 * (1 - t) * t * mid_[0] + t * t * pb[0], (1 - t) ** 2 * pa[1] + 2 * (1 - t) * t * mid_[1] + t * t * pb[1]) for t in [i / 30 for i in range(31)]]
        d.line(pts, fill=cols[kind], width=5)
    for path, feet, scale, flipx, flipy in actors:
        if "Characters/" in path or "Enemies/" in path: scale = scale / 1.5   # high-resolution frames
        im = load(path); im = im.resize((int(im.width * scale), int(im.height * scale)), Image.LANCZOS)
        if flipx: im = im.transpose(Image.FLIP_LEFT_RIGHT)
        if flipy: im = im.transpose(Image.ROTATE_180)
        fx, fy = feet
        foot = im.height * (314 / 336) if "Characters/" in path else im.height   # player frames keep room under the feet
        img.alpha_composite(im, (int(fx - im.width / 2), int(fy - foot) if not flipy else int(fy - (im.height - foot))))
    near = load("Environment/CityOfMargins/bg_near.png")
    for x in range(0, W, near.width): img.alpha_composite(near, (x, -60))
    if view: img = img.crop(view)
    if ret: return img
    img.convert("RGB").save(out, quality=90)
if __name__ == "__main__":
    os.makedirs("/home/claude/out", exist_ok=True)
    scene("puzzle_3", [("Characters/Midad/run_3.png", (14 * T, 2 * T), 0.5, False, True)], "/home/claude/out/preview_puzzle3.jpg", (0, 0, 2496, 960), links=[("A", "B", "inversion")])
    scene("boss_calligrapher", [("Characters/Midad/fall_1.png", (19 * T, 7 * T), 0.5, False, False), ("Bosses/BlindCalligrapher/raise_2.png", (19.5 * T, 12 * T), 0.5, True, False)], "/home/claude/out/preview_boss.jpg", links=[("F1", "C3", "continuity")])
    scene("enemies", [("Characters/Midad/attack_1.png", (10 * T, 8 * T), 0.5, False, False), ("Enemies/MarginMoth/crawl_2.png", (13 * T, 8 * T), 0.5, True, False), ("Enemies/MarginMoth/flipped_0.png", (18 * T, 8 * T), 0.5, False, False)], "/home/claude/out/preview_moths.jpg", (0, 0, 2880, 960), links=[("F1", "C1", "inversion")])
    print("ok")
