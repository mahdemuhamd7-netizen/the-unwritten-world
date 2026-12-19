"""Renders top-down layout previews of every test room from Resources/Rooms/*.json."""
import json, glob, os
from PIL import Image, ImageDraw
S = 24  # px per tile in the preview
COL = {"continuity": (40, 90, 200), "inversion": (200, 50, 50), "recurrence": (200, 150, 20)}
def draw(room):
    W, H = room["size"]; im = Image.new("RGB", (W*S, H*S), (238, 228, 205)); d = ImageDraw.Draw(im)
    R = lambda r: [r[0]*S, r[1]*S, (r[0]+r[2])*S-1, (r[1]+r[3])*S-1]
    for r in room["solids"]: d.rectangle(R(r), fill=(92, 70, 52))
    for b in room.get("brittle", []): d.rectangle(R(b["rect"]), fill=(205, 180, 130), outline=(120, 90, 50))
    for r in room.get("doors", []): d.rectangle(R(r["rect"]), fill=(60, 40, 30), outline=(240, 200, 90), width=2)
    for r in room.get("spikes", []):
        x0, y0, x1, y1 = R(r)
        for x in range(int(x0), int(x1), 8): d.polygon([(x, y1), (x+4, y0), (x+8, y1)], fill=(150, 30, 30))
    for r in room.get("anchors", []): d.ellipse(R(r), outline=(30, 140, 90), width=3)
    for s in room.get("switches", []): d.rectangle(R(s["rect"]), fill=(240, 200, 90))
    for t in room.get("turrets", []): d.ellipse([t["x"]*S-10, t["y"]*S-10, t["x"]*S+10, t["y"]*S+10], fill=(60, 60, 80))
    if "goal" in room: d.rectangle(R(room["goal"]), outline=(30, 140, 90), width=3)
    for s in room["seams"]:
        f, x, y, L = s["face"], s["x"], s["y"], s["len"]
        seg = {"top": [(x*S, y*S), ((x+L)*S, y*S)], "bottom": [(x*S, (y+1)*S), ((x+L)*S, (y+1)*S)],
               "left": [(x*S, y*S), (x*S, (y+L)*S)], "right": [((x+1)*S, y*S), ((x+1)*S, (y+L)*S)]}[f]
        c = (150, 70, 210) if s.get("owner") == "player" else (230, 170, 30)
        d.line(seg, fill=c, width=7)
    sx, sy = room["spawn"]; d.rectangle([sx*S-7, sy*S-31, sx*S+7, sy*S], fill=(30, 30, 60))
    b = room.get("boss")
    if b: d.rectangle([b["x"]*S-28, b["y"]*S-100, b["x"]*S+28, b["y"]*S], fill=(20, 20, 20)); d.rectangle(R(b["inkwell"]), fill=(40, 40, 90))
    for e in room.get("enemies", []): d.ellipse([e["x"]*S-12, e["y"]*S-12, e["x"]*S+12, e["y"]*S], fill=(170, 160, 140), outline=(60, 50, 40))
    return im
rooms = sorted((json.load(open(p, encoding="utf-8")) for p in glob.glob("Resources/Rooms/*.json")), key=lambda r: r["order"])
for r in rooms: draw(r).save(f"/home/claude/out/room_{r['order']}_{r['id']}.png")
print([f"room_{r['order']}_{r['id']}.png" for r in rooms])
