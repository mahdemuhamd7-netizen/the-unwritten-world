"""Generates Resources/Rooms/*.json — the single source of truth for test-room geometry.
All coordinates are in tiles (1 tile = 96 px). Run: python3 tools/make_rooms.py
Seam faces: "top"/"bottom"/"left"/"right" of the solid tiles (x, y .. len tiles).
"""
import json, os

OUT = os.path.join(os.path.dirname(__file__), "..", "Resources", "Rooms")

def box(W, H):
    return [[0, 0, W, 1], [0, 0, 1, H], [W - 1, 0, 1, H]]

rooms = []

rooms.append({
    "id": "movement", "order": 0, "title": "ساحة الحركة",
    "hint": "امشِ واقفز. الجدار العالي عليه درزان: اقرأ ثم اسحب من درز إلى درز لتكتب اتصالاً.",
    "size": [32, 12], "spawn": [2, 10], "ink": 1, "types": ["continuity"],
    "solids": box(32, 12) + [[0, 10, 32, 2], [5, 8, 2, 1], [9, 7, 2, 1], [13, 6, 3, 1], [18, 8, 3, 2], [24, 7, 1, 3]],
    "seams": [
        {"id": "A", "face": "left", "x": 24, "y": 7, "len": 3},
        {"id": "B", "face": "right", "x": 24, "y": 7, "len": 3},
    ],
    "goal": [29, 8, 1, 2],
})

rooms.append({
    "id": "puzzle_1", "order": 1, "title": "اللغز 1: الجسر الذي لم يُكتب",
    "hint": "الجدار الذي عليه درز ليس جداراً بالضرورة.",
    "size": [26, 10], "spawn": [2, 8], "ink": 1, "types": ["continuity"],
    "solids": box(26, 10) + [[0, 8, 10, 2], [19, 8, 7, 2], [10, 9, 9, 1], [8, 5, 2, 3], [19, 5, 2, 3]],
    "spikes": [[10, 8.5, 9, 0.5]],
    "seams": [
        {"id": "A", "face": "left", "x": 8, "y": 5, "len": 3},
        {"id": "B", "face": "right", "x": 20, "y": 5, "len": 3},
    ],
    "goal": [23, 6, 2, 2],
})

rooms.append({
    "id": "puzzle_2", "order": 2, "title": "اللغز 2: السقوط الذي يرفع",
    "hint": "الارتفاع الذي تسقط منه هو الارتفاع الذي تصله.",
    "size": [24, 18], "spawn": [2, 11], "ink": 1, "types": ["continuity"],
    "solids": box(24, 18) + [[0, 15, 24, 3], [0, 11, 4, 4], [7, 11, 17, 4], [18, 6, 5, 1]],
    "seams": [
        {"id": "A", "face": "top", "x": 4, "y": 15, "len": 3},
        {"id": "B", "face": "top", "x": 15, "y": 11, "len": 3},
    ],
    "goal": [20, 4, 2, 2],
})

rooms.append({
    "id": "puzzle_3", "order": 3, "title": "اللغز 3: الجسر تحت الشوك",
    "hint": "الشوك ما ينعبر مشياً. اكتب علاقة بين الأرضين، وانزل من هنا لتطلع من هناك.",
    "size": [26, 10], "spawn": [2, 8], "ink": 1, "types": ["continuity"],
    "solids": box(26, 10) + [[0, 8, 26, 2], [0, 0, 26, 2]],
    "spikes": [[8, 7.6, 12, 0.4]],
    "seams": [
        {"id": "A", "face": "top", "x": 4, "y": 8, "len": 3},
        {"id": "B", "face": "top", "x": 21, "y": 8, "len": 3},
    ],
    "goal": [23, 6, 1, 2],
})

rooms.append({
    "id": "puzzle_4", "order": 4, "title": "اللغز 4: البئر التي لا تنتهي",
    "hint": "اربط الأرض بالسقف: كل ما تطيح، ترجع تطيح أسرع. الرق المختوم ما ينكسر إلا بسرعة عالية.",
    "size": [16, 16], "spawn": [2, 4], "ink": 1, "types": ["continuity"],
    "solids": [[0, 0, 16, 2], [0, 2, 1, 14], [15, 2, 1, 14], [0, 4, 6, 5], [9, 4, 7, 5], [0, 14, 16, 2]],
    "brittle": [{"rect": [6, 9, 3, 1], "threshold": 2200}],
    "seams": [
        {"id": "A", "face": "top", "x": 6, "y": 9, "len": 3, "on_brittle": 0},
        {"id": "B", "face": "bottom", "x": 6, "y": 1, "len": 3},
    ],
    "goal": [12, 12, 2, 2],
})

rooms.append({
    "id": "puzzle_5", "order": 5, "title": "اللغز 5: رسالة الحارس",
    "hint": "العلاقات تؤثر في المقذوفات أيضاً. هناك أكثر من خاتم.",
    "size": [24, 10], "spawn": [4, 8], "ink": 1, "types": ["continuity", "inversion"],
    "solids": [[0, 0, 24, 1], [0, 0, 2, 8], [23, 0, 1, 8], [0, 8, 24, 2], [14, 1, 1, 5]],
    "doors": [{"id": "door", "rect": [14, 6, 1, 2]}],
    "turrets": [{"x": 2, "y": 2.5, "dir": [1, 0], "period": 1.6, "speed": 600}],
    "switches": [{"rect": [20, 2, 1, 1], "opens": "door"}, {"rect": [10, 1, 1, 0.5], "opens": "door"}],
    "seams": [
        {"id": "S1", "face": "left", "x": 14, "y": 2, "len": 1},
        {"id": "S2", "face": "right", "x": 14, "y": 2, "len": 1},
        {"id": "S3", "face": "top", "x": 10, "y": 8, "len": 1},
    ],
    "goal": [21, 6, 1, 2],
})

rooms.append({
    "id": "enemies", "order": 6, "title": "غرفة عُثّ الهامش",
    "hint": "العث يأكل العلاقات. اضربه بسيفك قبل ما يوصل للدرز.",
    "size": [30, 10], "spawn": [2, 8], "ink": 2, "types": ["continuity", "inversion"],
    "solids": box(30, 10) + [[0, 8, 30, 2], [8, 5, 3, 1], [19, 5, 3, 1]],
    "seams": [
        {"id": "F1", "face": "top", "x": 4, "y": 8, "len": 3},
        {"id": "C1", "face": "bottom", "x": 4, "y": 0, "len": 3},
        {"id": "F2", "face": "top", "x": 22, "y": 8, "len": 3},
        {"id": "W1", "face": "left", "x": 29, "y": 2, "len": 3},
        {"id": "W2", "face": "right", "x": 0, "y": 2, "len": 3},
    ],
    "enemies": [{"type": "moth", "x": 12, "y": 8}, {"type": "moth", "x": 17, "y": 8}],
    "goal": [27, 6, 1, 2],
})

rooms.append({
    "id": "boss_calligrapher", "order": 7, "title": "قاعة الهامش الكبرى: الخطّاط الأعمى",
    "hint": "رأسه نقطة ضعفه، ولا يُصاب إلا من الأعلى. هو أعمى: يتبع صوت خطواتك.",
    "size": [30, 14], "spawn": [7, 12], "ink": 1, "types": ["continuity"],
    "solids": box(30, 14) + [[0, 12, 30, 2], [1, 7, 4, 1], [25, 7, 4, 1]],
    "seams": [
        {"id": "F1", "face": "top", "x": 3, "y": 12, "len": 3, "owner": "any"},
        {"id": "F2", "face": "top", "x": 9, "y": 12, "len": 3, "owner": "any"},
        {"id": "F3", "face": "top", "x": 18, "y": 12, "len": 3, "owner": "any"},
        {"id": "F4", "face": "top", "x": 24, "y": 12, "len": 3, "owner": "any"},
        {"id": "P1", "face": "top", "x": 1, "y": 7, "len": 3, "owner": "player"},
        {"id": "P2", "face": "top", "x": 26, "y": 7, "len": 3, "owner": "player"},
        {"id": "C1", "face": "bottom", "x": 4, "y": 0, "len": 3, "owner": "any"},
        {"id": "C2", "face": "bottom", "x": 13, "y": 0, "len": 3, "owner": "any"},
        {"id": "C3", "face": "bottom", "x": 22, "y": 0, "len": 3, "owner": "any"},
        {"id": "W1", "face": "right", "x": 0, "y": 9, "len": 3, "owner": "any"},
        {"id": "W2", "face": "left", "x": 29, "y": 9, "len": 3, "owner": "any"},
    ],
    "boss": {"type": "blind_calligrapher", "x": 22, "y": 12, "inkwell": [14, 11, 2, 1],
             "shelves": [[9, 11, 3, 1], [18, 11, 3, 1]], "shelf_seals": ["F2", "F3"]},
    "save_point": [2, 12],
})

# ---------------------------------------------------------------- vertical branches
# Climbing shafts go up through holes in the ceiling. Each zigzag platform is 2 rows above the last
# (jump height is 2.6 tiles), alternating sides so nothing walkable sits under another platform.
def zigzag_shaft(rid, title, hint, holes_top_exit_rows, H=22):
    W = 12
    solids = [[0, 0, W, 1], [0, 0, 1, H], [W - 1, 0, 1, H], [0, H - 1, W, 1],
              [5, H - 2, 2, 1],                                # step up from the floor beside the hole
              [7, H - 4, 4, 3]]                                # first ledge is a solid block (nothing to bump under)
    for k, y in enumerate(range(H - 6, 5, -2)):               # ledges zigzag up, 2 rows apart
        solids.append([2 if k % 2 == 0 else 7, y, 4, 1])
    solids.append([1, 4, 5, 1])
    return {"id": rid, "order": 0, "title": title, "hint": hint, "size": [W, H], "spawn": [8, H - 4],
            "ink": 1, "types": ["continuity"], "solids": solids, "seams": []}

rooms.append(zigzag_shaft("paper_chimney", "مدخنة الورق", "تسلّق. ما فوق السقف عالم آخر.", None))
rooms.append({
    "id": "first_line_gallery", "order": 0, "title": "شرفة السطر الأول",
    "hint": "سطرٌ أصلي نسيه الكاتب هنا.",
    "size": [20, 8], "spawn": [16, 5], "ink": 1, "types": ["continuity"],
    "solids": [[0, 0, 20, 1], [0, 5, 20, 3], [0, 0, 1, 5], [19, 0, 1, 5], [7, 4, 2, 1], [10, 3, 2, 1]],
    "seams": [], "pickups": [{"id": "line_gallery", "type": "line", "x": 3, "y": 5},
                             {"id": "vessel_gallery", "type": "ink_vessel", "x": 10, "y": 3}],
    "lecterns": [{"x": 16, "y": 5}],
})
rooms.append(dict(zigzag_shaft("echo_tower", "برج الصدى", "البرج يحفظ صدى الخطّاط. في قمته سطرٌ أصلي.", None),
                  pickups=[{"id": "line_tower", "type": "line", "x": 3, "y": 4},
                           {"id": "shard_tower", "type": "heart_shard", "x": 9, "y": 10},
                           {"id": "quill_tower", "type": "quill", "x": 9, "y": 6}]))

# items and save points placed in the original rooms (see Docs/ArtDirection/ITEMS_DESIGN.md)
PLACE = {
    "paper_chimney": {"pickups": [{"id": "shard_chimney", "type": "heart_shard", "x": 9, "y": 10}],
                      "coins": [{"id": "gold_chimney", "x": 2, "y": 8, "value": 5}]},
    "puzzle_2": {"pickups": [{"id": "shard_p2", "type": "heart_shard", "x": 18, "y": 6}], "guide": ["A", "B"]},
    "puzzle_4": {"pickups": [{"id": "shard_p4", "type": "heart_shard", "x": 7, "y": 14}],
                 "coins": [{"id": "gold_puzzle_4", "x": 2, "y": 4, "value": 5}]},
    "puzzle_5": {"pickups": [{"id": "shard_p5", "type": "heart_shard", "x": 18, "y": 8}]},
    "movement": {"lecterns": [{"x": 3, "y": 10}], "pickups": [{"id": "tool_nib_start", "type": "tool_nib", "x": 7, "y": 10}], "coins": [{"id": "gold_movement", "x": 21, "y": 3, "value": 5}], "guide": ["A", "B"]},
    "first_line_gallery": {"vendors": [{"x": 13, "y": 5}], "pickups": [{"id": "tool_snare_gallery", "type": "tool_snare", "x": 7, "y": 4}]},
    "puzzle_1": {"coins": [{"id": "gold_puzzle_1", "x": 23, "y": 8, "value": 5}], "guide": ["A", "B"]},
    "puzzle_3": {"coins": [{"id": "gold_puzzle_3", "x": 2, "y": 8, "value": 5}], "guide": ["A", "B"]},
    "archive_gate": {"coins": [{"id": "gold_archive_gate", "x": 11, "y": 7, "value": 8}],
                     "pickups": [{"id": "tool_bomb_archive", "type": "tool_bomb", "x": 7, "y": 9}]},
    "index_hall": {"coins": [{"id": "gold_index_hall", "x": 20, "y": 3, "value": 10}]},
    "enemies": {"lecterns": [{"x": 3, "y": 8}]},
}
# a room written twice in PLACE silently loses the first entry (that once dropped the Seal of
# Recurrence), so read this file's own source and refuse duplicates
import ast as _ast
for _node in _ast.walk(_ast.parse(open(__file__, encoding="utf-8").read())):
    if isinstance(_node, _ast.Assign) and any(getattr(t, "id", "") == "PLACE" for t in _node.targets):
        _keys = [k.value for k in _node.value.keys]
        _dups = sorted({k for k in _keys if _keys.count(k) > 1})
        assert not _dups, f"PLACE lists these rooms twice: {_dups}"
for r in rooms:
    for key, items in PLACE.get(r["id"], {}).items():
        r.setdefault(key, []).extend(items)

# extra footholds so the ceiling holes can be reached
for r in rooms:
    if r["id"] == "movement":
        r["solids"] += [[17, 4, 2, 1], [20, 3, 3, 1]]
    if r["id"] == "enemies":
        r["solids"].remove([19, 5, 3, 1])   # was out of jump reach; replaced by a real staircase
        r["solids"] += [[24, 6, 2, 2], [21, 4, 2, 1], [18, 3, 2, 1]]   # pillar, ledge, foothold under the hole

# ---------------------------------------------------------------- one connected world
# Horizontal chain: each room is opened on its left and right walls and placed so the floors of
# neighbouring openings line up. Vertical branches are placed by hand. Every link is checked:
# the two openings must cover the same world tiles.
CHAIN = [  # id, entry opening top row, exit opening top row, opening height, left wall thickness
    ("movement", 7, 7, 3, 1), ("puzzle_1", 5, 5, 3, 1), ("puzzle_2", 8, 3, 3, 1), ("puzzle_3", 5, 5, 3, 1),
    ("puzzle_4", 2, 12, 2, 1), ("puzzle_5", 5, 5, 3, 2), ("enemies", 5, 5, 3, 1), ("boss_calligrapher", 4, None, 3, 1),
]

def subtract(rect, cut):
    x, y, w, h = rect; cx, cy, cw, ch = cut
    if cx >= x + w or cx + cw <= x or cy >= y + h or cy + ch <= y:
        return [rect]
    parts = []
    if cy > y: parts.append([x, y, w, cy - y])
    if cy + ch < y + h: parts.append([x, cy + ch, w, y + h - cy - ch])
    y0, y1 = max(y, cy), min(y + h, cy + ch)
    if cx > x: parts.append([x, y0, cx - x, y1 - y0])
    if cx + cw < x + w: parts.append([cx + cw, y0, x + w - cx - cw, y1 - y0])
    return [p for p in parts if p[2] > 0 and p[3] > 0]

def carve(room, cut):
    out = []
    for r in room["solids"]:
        out += subtract(r, cut)
    room["solids"] = out

by_id = {r["id"]: r for r in rooms}
for r in rooms:
    r["links"] = []

def link(a, side, at, length, b, extra=None, thick=1):
    """Opening on [side] of room a, starting at tile [at] along that side, [length] tiles long."""
    ra = by_id[a]; W, H = ra["size"]
    cut = {"left": [0, at, thick, length], "right": [W - 1, at, 1, length],
           "top": [at, 0, length, 1], "bottom": [at, H - 1, length, 1]}[side]
    carve(ra, cut)
    l = {"side": side, "at": at, "len": length, "to": b}
    if extra: l.update(extra)
    ra["links"].append(l)

_walls = [0]
def _way_on(prev, to={}):
    """The way on: a region's boss waits behind a breakable wall; a room with a goal has one every
    second time."""
    if "boss" in to and to["id"] != "boss_calligrapher": return {"wall": True}
    if "goal" not in prev: return {}
    _walls[0] += 1
    return {"wall": True} if _walls[0] % 2 == 0 else {}

wx, wy = 0, 0
for i, (rid, entry, exit_, oh, thick) in enumerate(CHAIN):
    r = by_id[rid]
    if i > 0:
        prev_id, _, p_exit, p_h, _ = CHAIN[i - 1]
        prev = by_id[prev_id]
        wx = prev["world_pos"][0] + prev["size"][0]
        wy = prev["world_pos"][1] + (p_exit + p_h) - (entry + oh)   # floors line up
        link(rid, "left", entry, oh, prev_id, thick=thick)
        link(prev_id, "right", p_exit, p_h, rid, _way_on(prev, r))
    r["world_pos"] = [wx, wy]

# vertical branches (world positions by hand)
by_id["paper_chimney"]["world_pos"] = [20, -22]
by_id["first_line_gallery"]["world_pos"] = [0, -23]
link("movement", "top", 21, 3, "paper_chimney")
link("paper_chimney", "bottom", 1, 3, "movement")
link("paper_chimney", "left", 1, 3, "first_line_gallery")
link("first_line_gallery", "right", 2, 3, "paper_chimney")
by_id["echo_tower"]["world_pos"] = [165, -15]
link("enemies", "top", 18, 3, "echo_tower", {"requires": "inversion"})
link("echo_tower", "bottom", 1, 3, "enemies")

# ---------------------------------------------------------------- region 2: the Drowned Ink Archive
# East of the Calligrapher's hall, through the door that opens when he falls. Everything the city
# erased sank here. Same rules: floors of neighbouring openings line up; every room is checked by
# tools/check_reach.py (walk and jump only, plus the seam routes listed in "reach_extra").
import copy as _copy
# The arena of a region's boss: an empty box that fits the screen whole, both ways out at floor level
# (GrandBoss shuts them), two wall seams above them and two in the floor, so that what he throws can
# be turned on him. No save point inside: passing one heals, and he may be fought for long.
BOSS_ROOM = dict(size=[23, 12], spawn=[2, 10], solids=box(23, 12) + [[0, 10, 23, 2]],
                 seams=[{"id": "W1", "face": "right", "x": 0, "y": 3, "len": 3}, {"id": "W2", "face": "left", "x": 22, "y": 3, "len": 3},
                        {"id": "F1", "face": "top", "x": 4, "y": 10, "len": 3}, {"id": "F2", "face": "top", "x": 16, "y": 10, "len": 3}],
                 types=["continuity"], ink=1)
A = "archive"
archive = [
    {"id": "archive_gate", "title": "بوابة الأرشيف", "region": A,
     "hint": "تحت المدينة، كل ما مُحي نزل هنا وغرق بالحبر.",
     "size": [24, 12], "spawn": [3, 9], "ink": 1, "types": ["continuity"],
     "solids": box(24, 12) + [[0, 9, 24, 3], [10, 7, 3, 2], [15, 5, 3, 1]], "seams": [],
     "pickups": [{"id": "line_archive_gate", "type": "line", "x": 16, "y": 5}],
     "lecterns": [{"x": 4, "y": 9}]},
    {"id": "archive_stacks", "title": "رفوف الأرشيف", "region": A,
     "hint": "الرفوف سلالم لمن يعرف أين يضع قدمه. الصفحات الطائرة تتبع الضوء.",
     "size": [34, 14], "spawn": [2, 11], "ink": 1, "types": ["continuity"],
     "solids": box(34, 14) + [[0, 11, 34, 3], [6, 9, 3, 2], [11, 7, 3, 1], [16, 9, 3, 2], [21, 7, 3, 1], [26, 5, 8, 1]],
     "seams": [], "enemies": [{"type": "moth", "x": 13, "y": 11}, {"type": "wisp", "x": 24, "y": 6}],
     "pickups": [{"id": "shard_archive_stacks", "type": "heart_shard", "x": 31, "y": 11}]},
    {"id": "ink_pools", "title": "برك الحبر", "region": A,
     "hint": "الحبر الراكد يأكل من يسقط فيه. الجدار الذي عليه درز ليس جداراً بالضرورة.",
     "size": [30, 12], "spawn": [2, 9], "ink": 1, "types": ["continuity"],
     "solids": box(30, 12) + [[0, 9, 9, 3], [7, 6, 2, 3], [21, 9, 9, 3], [21, 6, 2, 3], [9, 11, 12, 1]],
     "spikes": [[9, 10.5, 12, 0.5]],
     "seams": [{"id": "A", "face": "left", "x": 7, "y": 6, "len": 3}, {"id": "B", "face": "right", "x": 22, "y": 6, "len": 3}],
     "reach_extra": [[[6, 9], [23, 9]]]},
    {"id": "inverted_reading", "title": "قاعة القراءة المقلوبة", "region": A,
     "hint": "هنا كان النسّاخ يقرؤون من السقف. ما فوق المنصة لا يُبلغ إلا مقلوباً.",
     "size": [28, 12], "spawn": [2, 9], "ink": 1, "types": ["inversion"],
     "solids": box(28, 12) + [[0, 9, 28, 3], [0, 0, 28, 2], [12, 4, 5, 1]],
     "seams": [{"id": "A", "face": "top", "x": 7, "y": 9, "len": 3}, {"id": "B", "face": "bottom", "x": 7, "y": 1, "len": 3}],
     "anchors": [[14, 2, 1, 0.6]], "reach_extra": [[[8, 9], [14, 4]]],
     "enemies": [{"type": "moth", "x": 21, "y": 9}],
     "pickups": [{"id": "vessel_archive", "type": "ink_vessel", "x": 14, "y": 4}]},
    dict(_copy.deepcopy(BOSS_ROOM), id="page_storm", title="عاصفة الصفحات", region=A, boss={"type": "archive", "x": 15, "y": 10}),
    {"id": "index_hall", "title": "قاعة الفهرس", "region": A,
     "hint": "فهرس كل ما مُحي. فوق السقف برجٌ يحرس آخر السطور.",
     "size": [36, 14], "spawn": [2, 11], "ink": 1, "types": ["continuity"],
     "solids": box(36, 14) + [[0, 11, 36, 3], [5, 9, 3, 2], [10, 7, 3, 1], [15, 5, 4, 1], [19, 3, 3, 1],
                              [22, 7, 3, 1], [27, 9, 3, 2]],
     "seams": [], "enemies": [{"type": "wisp", "x": 25, "y": 5}],
     "pickups": [{"id": "shard_index_hall", "type": "heart_shard", "x": 16, "y": 5}],
     "lecterns": [{"x": 32, "y": 11}]},
]
for r in archive:
    r["order"] = 0
    rooms.append(r)
    by_id[r["id"]] = r
    r["links"] = []
spire = dict(zigzag_shaft("archive_spire", "برج الفهرس", "في قمة البرج سطرٌ لم يغرق.", None),
             region=A, pickups=[{"id": "line_archive_spire", "type": "line", "x": 3, "y": 4},
                                {"id": "shard_archive_spire", "type": "heart_shard", "x": 9, "y": 10}])
spire["links"] = []
rooms.append(spire)
by_id["archive_spire"] = spire
for r in archive + [spire]:
    for key, items in PLACE.get(r["id"], {}).items():
        r.setdefault(key, []).extend(items)

boss = by_id["boss_calligrapher"]
link("boss_calligrapher", "right", 4, 3, "archive_gate", {"wall": True})   # cracks when he falls
CHAIN2 = [("archive_gate", 6, 6), ("archive_stacks", 8, 2), ("ink_pools", 6, 6), ("inverted_reading", 6, 6),
          ("page_storm", 7, 7), ("index_hall", 8, 8)]
prev_id, p_exit, prev = "boss_calligrapher", 4, boss
for rid, entry, exit_ in CHAIN2:
    r = by_id[rid]
    r["world_pos"] = [prev["world_pos"][0] + prev["size"][0], prev["world_pos"][1] + (p_exit + 3) - (entry + 3)]
    link(rid, "left", entry, 3, prev_id)
    if prev_id != "boss_calligrapher":
        link(prev_id, "right", p_exit, 3, rid, _way_on(prev, r))
    prev_id, p_exit, prev = rid, exit_, r
hall = by_id["index_hall"]
spire["world_pos"] = [hall["world_pos"][0] + 19 - 1, hall["world_pos"][1] - 22]
link("index_hall", "top", 19, 3, "archive_spire")
link("archive_spire", "bottom", 1, 3, "index_hall")

# ---------------------------------------------------------------- region 3: the Lead Press
# East of the Index Hall. Here the Writer's words were cast in lead and printed by the thousand;
# the type that was never set still crawls the floors. Copper and coal, a molten channel, gears.
P = "press"
press = [
    {"id": "press_gate", "title": "باب المطبعة", "region": P,
     "hint": "حرارة من الأسفل ورائحة رصاص.",
     "size": [26, 12], "spawn": [3, 9], "ink": 1, "types": ["continuity"],
     "solids": box(26, 12) + [[0, 9, 26, 3], [9, 7, 3, 2], [15, 5, 3, 1], [19, 7, 3, 2]], "seams": [],
     "enemies": [{"type": "letter", "x": 21, "y": 7}],
     "lecterns": [{"x": 4, "y": 9}]},
    {"id": "type_foundry", "title": "مسبك الحروف", "region": P,
     "hint": "قناة الرصاص المذاب تحت الجسور. القوالب ترمي حروفاً.",
     "size": [34, 14], "spawn": [3, 11], "ink": 1, "types": ["continuity"],
     "solids": box(34, 14) + [[0, 11, 10, 3], [24, 11, 10, 3], [10, 13, 14, 1], [12, 9, 3, 1], [17, 9, 3, 1],
                              [21, 9, 2, 1], [27, 9, 3, 2], [24, 7, 2, 1], [20, 5, 3, 1], [17, 3, 3, 1]],
     "spikes": [[10, 12.5, 14, 0.5]], "seams": [],
     "turrets": [{"x": 32.5, "y": 6.5, "dir": [-1, 0], "period": 2.4, "speed": 520}],
     "enemies": [{"type": "letter", "x": 6, "y": 11}, {"type": "letter", "x": 30, "y": 11}]},
    {"id": "gear_hall", "title": "قاعة التروس", "region": P,
     "hint": "التروس سلّم لمن لا يخاف الارتفاع.",
     "size": [30, 14], "spawn": [2, 11], "ink": 1, "types": ["continuity"],
     "solids": box(30, 14) + [[0, 11, 30, 3], [5, 9, 3, 2], [10, 7, 3, 1], [15, 5, 3, 1], [20, 6, 10, 1],
                              [1, 5, 7, 1]],   # a quiet ledge to the left, above the stair
     "seams": [], "enemies": [{"type": "letter", "x": 13, "y": 11}, {"type": "wisp", "x": 22, "y": 3}],
     "pickups": [{"id": "shard_gear_hall", "type": "heart_shard", "x": 2, "y": 5}]},
    {"id": "composing_room", "title": "غرفة التنضيد", "region": P,
     "hint": "الصفّاف يصل الحروف ببعضها. الجدار المدروز طريق.",
     "size": [30, 12], "spawn": [2, 9], "ink": 1, "types": ["continuity"],
     "solids": box(30, 12) + [[0, 9, 9, 3], [7, 6, 2, 3], [21, 9, 9, 3], [21, 6, 2, 3], [9, 11, 12, 1]],
     "spikes": [[9, 10.5, 12, 0.5]],
     "seams": [{"id": "A", "face": "left", "x": 7, "y": 6, "len": 3}, {"id": "B", "face": "right", "x": 22, "y": 6, "len": 3}],
     "reach_extra": [[[6, 9], [23, 9]]],
     "enemies": [{"type": "letter", "x": 26, "y": 9}]},
    {"id": "press_floor", "title": "أرض المكبس", "region": P,
     "hint": "المكبس يطبع من الأعلى. ما على لوحه لا يُبلغ إلا مقلوباً.",
     "size": [28, 12], "spawn": [2, 9], "ink": 1, "types": ["inversion"],
     "solids": box(28, 12) + [[0, 9, 28, 3], [0, 0, 28, 2], [13, 4, 5, 1]],
     "seams": [{"id": "A", "face": "top", "x": 8, "y": 9, "len": 3}, {"id": "B", "face": "bottom", "x": 8, "y": 1, "len": 3}],
     "anchors": [[15, 2, 1, 0.6]], "reach_extra": [[[9, 9], [15, 4]]],
     "enemies": [{"type": "letter", "x": 22, "y": 9}],
     "pickups": [{"id": "vessel_press", "type": "ink_vessel", "x": 15, "y": 4}]},
    dict(_copy.deepcopy(BOSS_ROOM), id="printing_line", title="خط الطباعة", region=P, boss={"type": "press", "x": 15, "y": 10}),
    {"id": "drying_lofts", "title": "سقائف التجفيف", "region": P,
     "hint": "الأوراق المطبوعة معلّقة لتجف. في الأعلى سطر لم يُطبع.",
     "size": [34, 14], "spawn": [2, 11], "ink": 1, "types": ["continuity"],
     "solids": box(34, 14) + [[0, 11, 34, 3], [6, 9, 3, 2], [11, 7, 3, 1], [16, 5, 3, 1], [21, 3, 4, 1],
                              [26, 7, 3, 1], [28, 9, 3, 2]],
     "seams": [], "enemies": [{"type": "wisp", "x": 14, "y": 4}, {"type": "letter", "x": 20, "y": 11}],
     "pickups": [{"id": "line_drying_lofts", "type": "line", "x": 22, "y": 3}],
     "lecterns": [{"x": 31, "y": 11}]},
]
for r in press:
    r["order"] = 0
    rooms.append(r)
    by_id[r["id"]] = r
    r["links"] = []
flue = dict(zigzag_shaft("furnace_flue", "مدخنة الفرن", "فوق الفرن هواء ساخن وقطعة قلب.", None),
            region=P, pickups=[{"id": "shard_furnace_flue", "type": "heart_shard", "x": 3, "y": 4}],
            enemies=[{"type": "letter", "x": 9, "y": 18}])
flue["links"] = []
rooms.append(flue)
by_id["furnace_flue"] = flue
for r in press + [flue]:
    for key, items in PLACE.get(r["id"], {}).items():
        r.setdefault(key, []).extend(items)
CHAIN3 = [("press_gate", 6, 6), ("type_foundry", 8, 8), ("gear_hall", 8, 3), ("composing_room", 6, 6),
          ("press_floor", 6, 6), ("printing_line", 7, 7), ("drying_lofts", 8, 8)]
prev_id, p_exit, prev = "index_hall", 8, hall
for rid, entry, exit_ in CHAIN3:
    r = by_id[rid]
    r["world_pos"] = [prev["world_pos"][0] + prev["size"][0], prev["world_pos"][1] + (p_exit + 3) - (entry + 3)]
    link(rid, "left", entry, 3, prev_id)
    link(prev_id, "right", p_exit, 3, rid, _way_on(prev, r))
    prev_id, p_exit, prev = rid, exit_, r
foundry = by_id["type_foundry"]
flue["world_pos"] = [foundry["world_pos"][0] + 17 - 1, foundry["world_pos"][1] - 22]
link("type_foundry", "top", 17, 3, "furnace_flue")
link("furnace_flue", "bottom", 1, 3, "type_foundry")

# ---------------------------------------------------------------- regions 4–20: one connected network
# The main line runs east from the Lead Press; hubs on it (and at the ends of branches) have a hole
# in the ceiling into a climbing shaft, and each shaft opens sideways into a branch region that
# heads east or west a level higher. Every area is built from tested templates (the geometry of
# rooms already proven by check_reach/check_climbs), dressed with its region's creatures and look.
import random as _random

def _mirror(room):
    W = room["size"][0]
    room["solids"] = [[W - x - w, y, w, h] for x, y, w, h in room["solids"]]
    for key in ("pickups", "enemies", "coins", "lecterns", "vendors"):
        for it in room.get(key, []):
            it["x"] = W - it["x"]
    if "boss" in room:
        room["boss"]["x"] = W - room["boss"]["x"]
    room["spawn"] = [W - 1 - room["spawn"][0], room["spawn"][1]]
    return room

def T_gate(): return dict(size=[26, 12], spawn=[3, 9], solids=box(26, 12) + [[0, 9, 26, 3], [9, 7, 3, 2], [15, 5, 3, 1], [19, 7, 3, 2]],
                          ground=[(21, 7), (13, 9)], air=[(15, 3)], lecterns=[{"x": 4, "y": 9}], rows=(6, 6))
def T_hall(): return dict(size=[34, 14], spawn=[2, 11], solids=box(34, 14) + [[0, 11, 34, 3], [5, 9, 3, 2], [10, 7, 3, 1], [15, 5, 4, 1], [22, 7, 3, 1], [27, 9, 3, 2]],
                          ground=[(13, 11), (25, 11)], air=[(19, 3), (8, 4)], shard=(16, 5), rows=(8, 8))
def T_pit(): return dict(size=[34, 14], spawn=[3, 11], solids=box(34, 14) + [[0, 11, 10, 3], [24, 11, 10, 3], [10, 13, 14, 1], [12, 9, 3, 1], [17, 9, 3, 1], [21, 9, 2, 1], [27, 9, 3, 2], [24, 7, 2, 1], [20, 5, 3, 1]],
                         spikes=[[10, 12.5, 14, 0.5]], ground=[(6, 11), (30, 11)], air=[(18, 5)], coin=(21, 5), rows=(8, 8))
def T_climb(): return dict(size=[30, 14], spawn=[2, 11], solids=box(30, 14) + [[0, 11, 30, 3], [5, 9, 3, 2], [10, 7, 3, 1], [15, 5, 3, 1], [20, 6, 10, 1], [1, 5, 7, 1]],
                           ground=[(13, 11)], air=[(22, 3)], shard=(2, 5), rows=(8, 3))
def T_seam(): return dict(size=[30, 12], spawn=[2, 9], solids=box(30, 12) + [[0, 9, 9, 3], [7, 6, 2, 3], [21, 9, 9, 3], [21, 6, 2, 3], [9, 11, 12, 1]],
                          spikes=[[9, 10.5, 12, 0.5]], seams=[{"id": "A", "face": "left", "x": 7, "y": 6, "len": 3}, {"id": "B", "face": "right", "x": 22, "y": 6, "len": 3}],
                          reach_extra=[[[6, 9], [23, 9]]], ground=[(26, 9)], air=[(15, 4)], rows=(6, 6), types=["continuity"])
def T_invert(): return dict(size=[28, 12], spawn=[2, 9], solids=box(28, 12) + [[0, 9, 28, 3], [0, 0, 28, 2], [13, 4, 5, 1]],
                            seams=[{"id": "A", "face": "top", "x": 8, "y": 9, "len": 3}, {"id": "B", "face": "bottom", "x": 8, "y": 1, "len": 3}],
                            anchors=[[15, 2, 1, 0.6]], reach_extra=[[[9, 9], [15, 4]]], ground=[(22, 9)], air=[], vessel=(15, 4), rows=(6, 6), types=["inversion"])
def T_boss(w=23): return dict(_copy.deepcopy(BOSS_ROOM), size=[w, 12], solids=box(w, 12) + [[0, 10, w, 2]], ground=[], air=[], boss={"x": 15, "y": 10}, rows=(7, 7),
                              seams=[{**q, "x": {22: w - 1, 16: w - 7}.get(q["x"], q["x"])} for q in _copy.deepcopy(BOSS_ROOM["seams"])])
# The arena is as wide as the fight wants it (Dec 22, the owner); the same numbers as in tools/make_arenas.py.
ARENA_W = {"quarry": 22, "stapler": 21, "sharpener": 21, "pinboard": 22, "glacier": 22, "scissors": 20, "typewriter": 22}
def T_rest(): return dict(size=[34, 14], spawn=[2, 11], solids=box(34, 14) + [[0, 11, 34, 3], [6, 9, 3, 2], [11, 7, 3, 1], [16, 5, 3, 1], [21, 3, 4, 1], [26, 7, 3, 1], [28, 9, 3, 2]],
                          ground=[(20, 11)], air=[(14, 4)], line=(22, 3), lecterns=[{"x": 31, "y": 11}], rows=(8, 8))
def T_hub(): return dict(size=[36, 14], spawn=[2, 11], solids=box(36, 14) + [[0, 11, 36, 3], [5, 9, 3, 2], [10, 7, 3, 1], [15, 5, 4, 1], [19, 3, 3, 1], [22, 7, 3, 1], [27, 9, 3, 2]],
                         ground=[(31, 11)], air=[(26, 4)], lecterns=[{"x": 32, "y": 11}], rows=(8, 8))

def T_vast():
    """A vast cavern (Dec 21, the owner: regions bigger in width AND height): 60 x 32 tiles, about
    four ordinary rooms. A high walkway runs from the entry (top left) to the exit (top right),
    broken over a drop into the depths, where the shard and the gold wait on the cavern floor.
    Back up: a first climb rises east across the cavern, a second doubles back west above it to the
    walkway. Steps rise 2 tiles with 1-2 tile gaps (T_climb's proven numbers). Entry and exit stay
    at one height so the rest of the world keeps its place."""
    W, H = 60, 32
    solids = box(W, H) + [[0, 29, W, 3]]
    a = [(7 + 5 * i, 27 - 2 * i) for i in range(7)]          # first climb, eastward: y 27 -> 15
    b = [(33 - 5 * i, 13 - 2 * i) for i in range(4)]         # second climb, westward: y 13 -> 7
    solids += [[x, y, 3, 1] for x, y in a + b]
    solids += [[1, 5, 17, 1], [22, 5, W - 22, 1]]             # the high walkway, broken over the drop
    solids += [[1, 25, 4, 1]]                                 # a ledge in the west wall, off the first climb
    return dict(size=[W, H], spawn=[2, 5], solids=solids,
                ground=[(20, 29), (44, 29), (40, 5)], air=[(30, 21), (14, 15), (48, 11)],
                shard=(2, 25), coin=(30, 29), rows=(2, 2))

TEMPLATES = {"gate": T_gate, "hall": T_hall, "pit": T_pit, "climb": T_climb, "seam": T_seam, "invert": T_invert,
             "boss": T_boss, "rest": T_rest, "hub": T_hub, "vast": T_vast}
# slug, region key, Arabic name, creature kinds (walk/ground kinds first, flyers recognised by kind)
REGION_LIST = [
    ("garden", "garden", "حديقة الهوامش المزهرة", ["thorn_crawler", "bloom_spitter", "seed_moth"]),
    ("tower", "tower", "البرج المقلوب", ["comma_guard", "sky_eye", "vane_bird"]),
    ("bindery", "bindery", "مخيط الكعوب", ["stitch_spider", "needle_darter", "spool_roller"]),
    ("ash", "ash", "فهرس الرماد", ["ash_heap", "char_page", "cinder_note"]),
    ("glass", "glass", "محابر الزجاج", ["reflection_twin", "glass_hopper", "prism_mote"]),
    ("footnote", "footnote", "كهوف الحواشي", ["footnote_mite", "asterisk_spinner", "dagger_bat"]),
    ("seal", "seal", "خزائن الأختام", ["wax_golem", "key_crab", "seal_drop"]),
    ("wind", "wind", "صومعة الريح", ["gust_page", "quill_hawk", "kite_scribe"]),
    ("sea", "sea", "بحر الطِّرس", ["draft_crab", "bubble_reader", "ink_eel"]),
    ("clock", "clock", "التقويم المسنّن", ["date_wheel", "tick_beetle", "pendulum_bob"]),
    ("edge", "edge", "حافة الورقة", ["blank_one", "void_mouth", "tear_fly"]),
    ("desk", "desk", "مكتب الكاتب", ["stray_stroke", "wax_drip", "blot_spitter"]),
    ("concordance", "concordance", "الفهرس المفقود", ["index_hound", "dust_reader", "cross_ref"]),
    ("gutter", "gutter", "مجرى الحبر المسكوب", ["spill_leech", "rain_drop", "gutter_gull"]),
    ("calligraphy", "calligraphy", "حديقة الخط", ["reed_stalker", "dot_spitter", "knot_serpent"]),
    ("theatre", "theatre", "مسرح الحكايات", ["puppet_player", "shadow_double", "curtain_bat"]),
    ("draft", "draft", "المسودة الأولى", ["scribble", "eraser_crumb", "sketch_bird"]),
    ("quarry", "quarry", "مقالع الممحاة", ["eraser_crawler", "pencil_digger", "eraser_dust"]),
    ("steppe", "steppe", "سهوب المسطرة", ["ruler_soldier", "set_square", "drafting_pen"]),
    ("stapler", "stapler", "قلعة الدبّاسة", ["stapler_soldier", "staple_cannon", "pin_bomb"]),
    ("sharpener", "sharpener", "طواحين المبراة", ["spinning_sharpener", "sharp_pencil", "flying_shaving"]),
    ("folded", "folded", "الأراضي المطويّة", ["paper_frog", "folded_fox", "paper_crane"]),
    ("pinboard", "pinboard", "أطلس الدبابيس", ["pin_soldier", "file_clip", "sticky_note"]),
    ("postal", "postal", "دهاليز البريد", ["biting_envelope", "rolling_parcel", "flying_stamp"]),
    ("glacier", "glacier", "مثلجة المصحّح", ["corrector_bottle", "correction_tape", "whiteout_flake"]),
    ("highlighter", "highlighter", "كهوف القلم المضيء", ["blackout_marker", "biting_cap", "glow_firefly"]),
    ("observatory", "observatory", "مرصد البركار", ["compass_walker", "telescope_guard", "thorn_star"]),
    ("scissors", "scissors", "وادي المقص", ["walking_scissors", "tape_roll", "paper_clipping"]),
    ("typewriter", "typewriter", "هضاب الآلة الكاتبة", ["type_hammer", "biting_key", "ribbon_coil"]),
]
REGION_INFO = {slug: (key, name, kinds) for slug, key, name, kinds in REGION_LIST}
SECRET_SEALS = {"garden_4": "seal_inversion", "clock_4": "seal_recurrence", "tower_4": "seal_pause", "glass_4": "seal_rebound",
                "wind_4": "seal_feather", "gutter_4": "seal_dash", "desk_4": "seal_spring"}
FLYERS = {"seed_moth", "vane_bird", "cinder_note", "prism_mote", "dagger_bat", "kite_scribe", "ink_eel", "pendulum_bob",
          "tear_fly", "cross_ref", "gutter_gull", "knot_serpent", "curtain_bat", "sketch_bird",
          "eraser_dust", "drafting_pen", "pin_bomb", "flying_shaving", "paper_crane", "sticky_note", "flying_stamp", "whiteout_flake", "glow_firefly", "thorn_star", "paper_clipping", "ribbon_coil"}

def make_area(slug, n, kind, rng, west):
    key, name, kinds = REGION_INFO[slug]
    t = T_boss(ARENA_W.get(slug, 23)) if kind == "boss" else TEMPLATES[kind]()
    rid = f"{slug}_{n}"
    room = {"id": rid, "order": 0, "title": f"{name} {n}", "region": key, "size": t["size"], "spawn": t["spawn"],
            "ink": t.get("ink", 1), "types": t.get("types", ["continuity"]), "solids": t["solids"], "seams": t.get("seams", []),
            "links": []}
    for k in ("spikes", "anchors", "reach_extra", "goal", "lecterns"):
        if k in t: room[k] = t[k]
    walkers = [k for k in kinds if k not in FLYERS]; flyers = [k for k in kinds if k in FLYERS]
    en = [{"type": rng.choice(walkers), "x": x, "y": y} for x, y in t["ground"]]
    en += [{"type": rng.choice(flyers or walkers), "x": x, "y": y} for x, y in t["air"]]
    room["enemies"] = en
    pk = []
    if "shard" in t:
        # Dec 21, the owner: the extra relations are found, not given: each one waits in one region,
        # far from the other, in the vast cavern's hidden west ledge, in place of that room's tear.
        seal = SECRET_SEALS.get(rid)
        if seal:
            pk.append({"id": seal, "type": seal, "x": t["shard"][0], "y": t["shard"][1]})
        else:
            pk.append({"id": f"shard_{rid}", "type": "heart_shard", "x": t["shard"][0], "y": t["shard"][1]})
    if "vessel" in t: pk.append({"id": f"vessel_{rid}", "type": "ink_vessel", "x": t["vessel"][0], "y": t["vessel"][1]})
    if "line" in t: pk.append({"id": f"line_{rid}", "type": "line", "x": t["line"][0], "y": t["line"][1]})
    if pk: room["pickups"] = pk
    if "boss" in t: room["boss"] = {"type": key, **t["boss"]}
    if "coin" in t: room["coins"] = [{"id": f"gold_{rid}", "x": t["coin"][0], "y": t["coin"][1], "value": 12}]
    left, right = t["rows"]
    if west and kind in ("gate", "boss"):   # mirrored so the way on and the first rest face the way in
        _mirror(room)
    rooms.append(room); by_id[rid] = room
    return rid, left, right

def region_seq(slug, end_hub):
    rng = _random.Random(slug)
    middle = rng.sample(["hall", "pit", "climb", "seam", "invert"], 4)
    if middle[3] not in ("hall", "invert"):   # only these have the floor for the passage under the boss
        k = max(i for i in range(3) if middle[i] in ("hall", "invert"))
        middle[k], middle[3] = middle[3], middle[k]
    return ["gate"] + middle[:2] + ["vast"] + middle[2:] + ["boss", "hub" if end_hub else "rest"], rng

def chain(prev_id, p_exit, items, west):
    """items: list of (rid, left_row, right_row). East: enter on the left; west: enter on the right."""
    prev = by_id[prev_id]
    for rid, left, right in items:
        r = by_id[rid]
        entry, exit_ = (right, left) if west else (left, right)
        x = prev["world_pos"][0] - r["size"][0] if west else prev["world_pos"][0] + prev["size"][0]
        r["world_pos"] = [x, prev["world_pos"][1] + p_exit - entry]
        link(rid, "right" if west else "left", entry, 3, prev_id)
        link(prev_id, "left" if west else "right", p_exit, 3, rid, _way_on(prev, r))
        prev_id, p_exit, prev = rid, exit_, r
    return prev_id, p_exit

def build_region(slug, prev_id, p_exit, west, end_hub=False):
    kinds, rng = region_seq(slug, end_hub)
    items = [make_area(slug, i + 1, k, rng, west) for i, k in enumerate(kinds)]
    return chain(prev_id, p_exit, items, west), items[-1][0]

BRANCH_SHAFT_H = 54   # tall enough that a region's vast cavern hangs clear of the region below


def shaft_up(hub_id, rid, region, west_exit):
    """A climbing shaft above a hub's ceiling hole (x 19..21), opening sideways at its top."""
    s = zigzag_shaft(rid, "", "", None, BRANCH_SHAFT_H)
    s["region"] = region; s["links"] = []; s["title"] = rid
    if not west_exit:
        _mirror(s)
    rooms.append(s); by_id[rid] = s
    hub = by_id[hub_id]
    bottom_at = 1 if west_exit else 8
    s["world_pos"] = [hub["world_pos"][0] + 19 - bottom_at, hub["world_pos"][1] - s["size"][1]]
    link(hub_id, "top", 19, 3, rid)
    link(rid, "bottom", bottom_at, 3, hub_id)
    return rid

def branch(hub_id, slug, west, end_hub=False):
    key = REGION_INFO[slug][0]
    sid = shaft_up(hub_id, f"{slug}_shaft", key, west)
    (last, _), last_id = build_region(slug, sid, 1, west, end_hub)
    return last_id

# the main line east of the Press; Ash, Seal and Concordance end in a climbing hub
(last, ex), ash_hub = build_region("ash", "drying_lofts", 8, False, end_hub=True)
(last, ex), seal_hub = build_region("seal", last, ex, False, end_hub=True)
(last, ex), _ = build_region("clock", last, ex, False)
(last, ex), conc_hub = build_region("concordance", last, ex, False, end_hub=True)
(last, ex), _ = build_region("theatre", last, ex, False)
(last, ex), _ = build_region("draft", last, ex, False)
# branches: each climbs from a hub and runs a level higher, some of them ending in a hub again
h = branch(ash_hub, "garden", True, end_hub=True)      # west, above the Press and the Archive
h = branch(h, "wind", True, end_hub=True)               # further west and higher
h = branch(h, "bindery", False, end_hub=True)           # back east, higher still
h = branch(h, "footnote", False, end_hub=True)
h = branch(h, "stapler", False, end_hub=True)           # regions added from the world bible (21 Dec)
h = branch(h, "sharpener", False, end_hub=True)
h = branch(h, "typewriter", True, end_hub=True)
branch(h, "scissors", True)
h = branch(seal_hub, "tower", False, end_hub=True)      # east above the Seal Vaults
h = branch(h, "glass", False, end_hub=True)
h = branch(h, "edge", True, end_hub=True)               # turns back west
h = branch(h, "gutter", False, end_hub=True)
h = branch(h, "glacier", False, end_hub=True)
h = branch(h, "highlighter", False, end_hub=True)
h = branch(h, "postal", True, end_hub=True)
branch(h, "pinboard", True)
h = branch(conc_hub, "sea", False, end_hub=True)        # east above the Concordance
h = branch(h, "calligraphy", False, end_hub=True)
h = branch(h, "desk", True, end_hub=True)
h = branch(h, "folded", False, end_hub=True)
h = branch(h, "observatory", False, end_hub=True)
h = branch(h, "quarry", False, end_hub=True)
branch(h, "steppe", True)

# ---------------------------------------------------------------- an open world (Dec 22, the owner)
# A region's boss used to stand on the only way on: up to 13 fights to see the far regions. Now a
# passage under every hall joins the room before it to the room after it, and shafts tie regions that
# hang above one another into rings. Only the Calligrapher still guards the way out of the first city,
# and the last region of a branch keeps what lies behind its boss for whoever beats him.

def _floor_hole(room, want=None, ok=lambda a, step: True):
    """Four columns of plain floor, three tiles thick, with nothing on or over them, nearest to column
    [want]. Returns (first column, step on the left?)."""
    W, H = room["size"]; f = H - 3
    solid = lambda x, y: any(q[0] <= x < q[0] + q[2] and q[1] <= y < q[1] + q[3] for q in room["solids"])
    busy = {x for q in room["seams"] if q["face"] == "top" for x in range(q["x"] - 1, q["x"] + q["len"] + 1)}
    for key in ("pickups", "lecterns", "coins", "vendors"):
        busy |= {int(i["x"]) + k for i in room.get(key, []) if i["y"] == f for k in (-1, 0, 1)}
    busy |= {x for q in room.get("spikes", []) for x in range(int(q[0]) - 1, int(q[0] + q[2]) + 1)}
    busy |= {int(e[0]) + k for pair in room.get("reach_extra", []) for e in pair if e[1] == f for k in (-1, 0, 1)}
    busy |= {room["spawn"][0] + k for k in (-1, 0, 1)}
    busy |= {x for l in room["links"] if l["side"] == "bottom" for x in range(l["at"] - 6, l["at"] + l["len"] + 6)}
    best = []
    for a in range(3, W - 7):
        cols = range(a - 1, a + 5)
        if any(x in busy for x in cols) or not all(solid(x, y) for x in cols for y in range(f, H)): continue
        if any(solid(x, y) for x in cols for y in range(f - 4, f)): continue
        best += [(abs(a - (want if want is not None else a)), a, step) for step in (True, False) if ok(a, step)]
    return min(best)[1:] if best else None

def _sink(room, a, step):
    """Opens the floor: a well with one step in it. Returns the first column of the opening."""
    H = room["size"][1]; at = a + 1 if step else a
    carve(room, [a if step else a + 1, H - 3, 3, 1])      # three wide on top: a running jump clears it
    carve(room, [a, H - 2, 4, 1]); carve(room, [at, H - 1, 3, 1])
    for e in room.get("enemies", []):      # whoever stood there steps aside
        if e["y"] == H - 3 and a - 2 < e["x"] < a + 5: e["x"] = a - 2
    return at

def _stair_top(at, step, W):
    """The last ledges under such an opening (first column [at] of 3): row 1 on its far side, row 3 beside it."""
    return [[at, 1, 1, 1], [at + 2, 3, 4, 1]] if step else [[at + 2, 1, 1, 1], [at - 3, 3, 4, 1]]

def under_boss(boss_room):
    near, far = [by_id[l["to"]] for l in boss_room["links"]]
    if near["world_pos"][0] > far["world_pos"][0]: near, far = far, near
    rid = "under_" + boss_room["id"]
    a = _floor_hole(near, near["size"][0]); b = _floor_hole(far, 0)
    assert a and b, f"{rid}: no floor to open"
    ax, bx = _sink(near, a[0], True), _sink(far, b[0], False)
    y = near["world_pos"][1] + near["size"][1]
    assert y == far["world_pos"][1] + far["size"][1], rid
    x0 = near["world_pos"][0] + ax - 2
    W = far["world_pos"][0] + bx + 3 + 2 - x0
    la, lb = 2, W - 5
    solids = box(W, 10) + [[0, 7, W, 3]] + _stair_top(la, True, W) + _stair_top(lb, False, W)
    solids += [[la + 7, 5, 3, 2], [lb - 7, 5, 3, 2]]
    for x in range(la + 14, lb - 12, 9):          # low heaps to hop over on the way
        solids.append([x, 6 if (x // 9) % 2 else 5, 2, 1 if (x // 9) % 2 else 2])
    room = {"id": rid, "order": 0, "title": boss_room["title"], "region": boss_room["region"], "size": [W, 10],
            "spawn": [la + 5, 7], "ink": 1, "types": ["continuity"], "solids": solids, "seams": [], "links": [],
            "world_pos": [x0, y], "coins": [{"id": "gold_" + rid, "x": la + 8, "y": 5, "value": 8}]}
    foes = [e["type"] for e in near.get("enemies", [])[:1]]
    room["enemies"] = [{"type": k, "x": la + 14 + 9 * ((W // 2 - la - 14) // 9) + 5, "y": 7} for k in foes]   # between two heaps
    rooms.append(room); by_id[rid] = room
    for up, at, below in ((near, ax, la), (far, bx, lb)):
        link(up["id"], "bottom", at, 3, rid)
        link(rid, "top", below, 3, up["id"])

LAST_OF_BRANCH = {"scissors", "pinboard", "steppe", "draft"}
for r in [r for r in rooms if "boss" in r and r["id"] != "boss_calligrapher" and r["region"] not in LAST_OF_BRANCH]:
    under_boss(r)

def ring(low, high):
    """A climbing shaft from the ceiling of a hall in region [low] to the floor of one in [high]."""
    spots = []
    for r in rooms:
        if r.get("region") != low or any(l["side"] == "top" for l in r["links"]) or r["size"][1] != 14: continue
        ledge = [q for q in r["solids"] if q[1] == 3 and q[2] in (3, 4) and q[3] == 1]
        extra = None
        if not ledge:
            high5 = [q for q in r["solids"] if q[1] == 5 and q[2] == 4 and q[3] == 1]
            if not high5: continue
            extra = [high5[0][0] + 4, 3, 3, 1]
            if extra[0] + 3 >= r["size"][0] - 1: continue
        spots.append((r, (ledge or [extra])[0][0], extra))
    best = None
    for r, col, extra in spots:
        cx, y1 = r["world_pos"][0] + col, r["world_pos"][1]
        for u in rooms:
            if u.get("region") != high or "boss" in u or u["id"].endswith(("_shaft", "_climb")): continue
            ux, y0 = u["world_pos"][0], u["world_pos"][1] + u["size"][1]
            H = y1 - y0
            if H < 18: continue
            for east in (True, False):       # the gallery at the top runs east or west to the opening
                span = lambda a: (ux + a + 3 - (cx - 1) + 2) if east else (cx + 4 - (ux + a + 1 - 2))
                hole = _floor_hole(u, None, lambda a, step: step != east and 22 <= span(a) <= 70)
                if not hole: continue
                W = span(hole[0]); sx = cx - 1 if east else cx + 4 - W
                if any(q["world_pos"][0] < sx + W and sx < q["world_pos"][0] + q["size"][0]
                       and q["world_pos"][1] < y1 and y0 < q["world_pos"][1] + q["size"][1] for q in rooms): continue
                if best is None or H + W < best[0]: best = (H + W, r, col, extra, u, H, W, sx, east, hole)
    assert best, f"no place for a ring from {low} to {high}"
    _, r, col, extra, u, H, W, sx, east, (a, step) = best
    if extra: r["solids"].append(extra)
    at = _sink(u, a, step)
    rid = f"{low}_{high}_climb"
    s = {"id": rid, "order": 0, "title": f"{low}_{high}", "region": low, "size": [W, H], "spawn": [8, H - 4], "ink": 1,
         "types": ["continuity"], "seams": [], "links": [], "world_pos": [sx, r["world_pos"][1] - H], "hint": "",
         "solids": box(W, H) + [[0, H - 1, 12, 1], [5, H - 2, 2, 1], [7, H - 4, 4, 3], [11, 7, W - 11, H - 7]]
                   + _stair_top(W - 5, False, W) + [[W - 12, 5, 3, 2]],
         "enemies": [{"type": e["type"], "x": W - 10 if W < 34 else 18, "y": 5 if W < 34 else 7} for e in u.get("enemies", [])[:1]],
         "coins": [{"id": "gold_" + rid, "x": W - 11, "y": 5, "value": 10}]}
    for k, y in enumerate(range(H - 6, 8, -2)):      # ledges zigzag up to the gallery's floor, row 7
        s["solids"].append([2 if k % 2 == 0 else 7, y, 4, 1])
    if not east: _mirror(s)
    rooms.append(s); by_id[rid] = s
    link(r["id"], "top", col, 3, rid); link(rid, "bottom", 1 if east else W - 4, 3, r["id"])
    link(u["id"], "bottom", at, 3, rid); link(rid, "top", W - 5 if east else 2, 3, u["id"])
    print("ring", r["id"], "->", u["id"], [W, H])

for low, high in (("press", "garden"), ("clock", "tower"), ("concordance", "glass"), ("theatre", "sea"), ("garden", "footnote")):
    ring(low, high)

# check every opening lines up with its partner, tile for tile
def world_tiles(room, l):
    (px, py), (W, H) = room["world_pos"], room["size"]
    s, a, n = l["side"], l["at"], l["len"]
    if s in ("left", "right"):
        x = px - 1 if s == "left" else px + W
        return {(x, py + a + k) for k in range(n)}, "h"
    y = py - 1 if s == "top" else py + H
    return {(px + a + k, y) for k in range(n)}, "v"

for r in rooms:
    for l in r["links"]:
        other = by_id[l["to"]]
        back = [m for m in other["links"] if m["to"] == r["id"]]
        assert back, f"{r['id']} -> {l['to']} has no way back"
        tiles, _ = world_tiles(r, l)
        inner = set()
        for m in back:
            (ox, oy), (OW, OH) = other["world_pos"], other["size"]
            if m["side"] in ("left", "right"):
                x = ox if m["side"] == "left" else ox + OW - 1
                inner |= {(x, oy + m["at"] + k) for k in range(m["len"])}
            else:
                y = oy if m["side"] == "top" else oy + OH - 1
                inner |= {(ox + m["at"] + k, y) for k in range(m["len"])}
        need = min(l["len"], len(inner), 2)   # openings may differ in height, but must share 2+ tiles
        assert len(tiles & inner) >= need, f"{r['id']} {l} does not meet {l['to']}: {sorted(tiles - inner)}"
# no two rooms may overlap
for i, r in enumerate(rooms):
    for q in rooms[i + 1:]:
        (ax, ay), (aw, ah) = r["world_pos"], r["size"]; (bx, by_), (bw, bh) = q["world_pos"], q["size"]
        assert ax + aw <= bx or bx + bw <= ax or ay + ah <= by_ or by_ + bh <= ay, f"{r['id']} overlaps {q['id']}"
for k, r in enumerate(sorted(rooms, key=lambda r: (r["world_pos"][0], r["world_pos"][1]))):
    r["order"] = k
# the world is open: once the Calligrapher falls no other boss stands on the way to any region
seen, todo = {"movement"}, ["movement"]
while todo:
    r = by_id[todo.pop()]
    if "boss" in r and r["id"] != "boss_calligrapher": continue
    for l in r["links"]:
        if l["to"] not in seen: seen.add(l["to"]); todo.append(l["to"])
shut = {r["region"] for r in rooms if "region" in r} - {by_id[i].get("region") for i in seen}
assert not shut, f"regions behind a boss: {shut}"
print("world links OK")

os.makedirs(OUT, exist_ok=True)
# GDScript copy: exported games read rooms from code, so no extra export filters are needed.
gd = os.path.join(os.path.dirname(__file__), "..", "Scripts", "World", "RoomData.gd")
with open(gd, "w", encoding="utf-8") as f:
    f.write("# GENERATED by tools/make_rooms.py — edit the generator, not this file.\n")
    f.write("class_name RoomData\nextends RefCounted\n\nconst ROOMS := ")
    f.write("[\n" + ",\n".join("\t" + json.dumps(r, ensure_ascii=False) for r in sorted(rooms, key=lambda r: r["order"])) + "\n]")
    f.write("\n\n\nstatic func get_room(room_id: String) -> Dictionary:\n\tfor r in ROOMS:\n\t\tif r[\"id\"] == room_id:\n\t\t\treturn r\n\treturn {}\n")
for r in rooms:
    with open(os.path.join(OUT, r["id"] + ".json"), "w", encoding="utf-8") as f:
        json.dump(r, f, ensure_ascii=False, indent=1)
print("wrote", len(rooms), "rooms")
