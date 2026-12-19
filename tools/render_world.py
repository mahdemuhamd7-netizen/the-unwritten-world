"""Overview of the whole connected world: every room rendered with the game's art and placed at its
world_pos, so the openings line up. Not an engine capture. Run: python3 tools/render_world.py"""
import json, glob, os, sys
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.dirname(__file__))
import preview_scene as ps
T = 96; S = 0.13
rooms = [json.load(open(f, encoding="utf-8")) for f in glob.glob("Resources/Rooms/*.json")]
x0 = min(r["world_pos"][0] for r in rooms); y0 = min(r["world_pos"][1] for r in rooms)
x1 = max(r["world_pos"][0] + r["size"][0] for r in rooms); y1 = max(r["world_pos"][1] + r["size"][1] for r in rooms)
W, H = int((x1 - x0) * T * S) + 40, int((y1 - y0) * T * S) + 40
world = Image.new("RGB", (W, H), (8, 12, 26))
for r in rooms:
    img = ps.scene(r["id"], [], None, ret=True)
    img = img.resize((int(img.width * S), int(img.height * S)), Image.LANCZOS)
    px, py = int((r["world_pos"][0] - x0) * T * S) + 20, int((r["world_pos"][1] - y0) * T * S) + 20
    world.paste(img.convert("RGB"), (px, py))
    SPR = {"line": "original_line", "heart_shard": "heart_shard", "ink_vessel": "ink_vessel", "quill": "quill_margin", "seal_recurrence": "seal_recurrence"}
    for pk in r.get("pickups", []):   # items drawn with their own art, a little enlarged so they read on the overview
        icon = Image.open(f"Assets/Art/Items/{SPR.get(pk.get('type', 'line'), 'original_line')}_0.png").convert("RGBA").resize((40, 40), Image.LANCZOS)
        cx, cy = px + (pk["x"] + 0.5) * T * S, py + (pk["y"] - 0.75) * T * S
        world.paste(icon, (int(cx - 20), int(cy - 20)), icon)
    for lc in r.get("lecterns", []):
        icon = Image.open("Assets/Art/Items/lectern_0.png").convert("RGBA").resize((30, 40), Image.LANCZOS)
        cx, cy = px + (lc["x"] + 0.5) * T * S, py + lc["y"] * T * S
        world.paste(icon, (int(cx - 15), int(cy - 40)), icon)
    for l in r.get("links", []):      # ability gates in red
        if "requires" in l:
            x = px + l["at"] * T * S; y = py
            ImageDraw.Draw(world).rectangle([x, y - 4, x + l["len"] * T * S, y + 10], fill=(200, 40, 40))
world.save("/home/claude/out/world_map.jpg", quality=88)
print(world.size)
