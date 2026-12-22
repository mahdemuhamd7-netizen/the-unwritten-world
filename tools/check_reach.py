"""Proves that every room can be crossed with the player's real movement numbers.

For each room it finds every place the player can stand (the tops of solids with room for the body
above), then joins two places when a simulated jump or walk-off from one lands on the other
(tools/check_climbs.py does the physics). Seam routes that walking cannot do are listed in the room
as "reach_extra": [[[x1, y1], [x2, y2]], ...] (tiles the player stands on before and after).
Every opening in a left or right wall must be reachable from the spawn point, every opening in the
ceiling must be jumpable through from a reachable place, and so must the goal.
Run: python3 tools/check_reach.py [room ids...]   (no ids: every room with a "region")
"""
import json
import multiprocessing
import sys

sys.path.insert(0, "tools")
import io, contextlib
with contextlib.redirect_stdout(io.StringIO()):
    import check_climbs as cc   # prints its own report on import; silenced here
T = cc.T


def load(rid):
    return json.load(open(f"Resources/Rooms/{rid}.json", encoding="utf-8"))


def solid_at(solids, x, y):
    return any(s[0] <= x < s[0] + s[2] and s[1] <= y < s[1] + s[3] for s in solids)


def stand_spans(room):
    """Runs of tiles the player can stand on: tile (x, y) solid, tiles (x, y-1) and (x, y-2) free."""
    solids, (W, H) = room["solids"], room["size"]
    hazard = room.get("spikes", [])
    spans = []
    for y in range(1, H):
        x = 0
        while x < W:
            ok = lambda xx: (solid_at(solids, xx, y) and not solid_at(solids, xx, y - 1)
                             and not solid_at(solids, xx, y - 2)
                             and not any(h[0] <= xx < h[0] + h[2] and h[1] - 1 <= y <= h[1] + h[3] + 1 for h in hazard))
            if ok(x):
                x0 = x
                while x < W and ok(x):
                    x += 1
                spans.append([x0, y, x - x0, 1])
            else:
                x += 1
    return spans


def near(a, b):
    """Only try jumps between spans that could plausibly connect."""
    gap = max(b[0] - (a[0] + a[2]), a[0] - (b[0] + b[2]), 0)
    return gap <= 6 and a[1] - b[1] <= 3


def span_of(spans, x, y):
    for s in spans:
        if s[1] == y and s[0] <= x < s[0] + s[2]:
            return spans.index(s)
    return None


def check(rid):
    room = load(rid)
    spans = stand_spans(room)
    solids = room["solids"]
    n = len(spans)
    adj = {i: set() for i in range(n)}
    for i in range(n):
        for j in range(n):
            if i != j and near(spans[i], spans[j]) and cc.hop(solids, spans[i], spans[j]):
                adj[i].add(j)
    for a, b in room.get("reach_extra", []):
        ia, ib = span_of(spans, *a), span_of(spans, *b)
        assert ia is not None and ib is not None, f"{rid}: reach_extra {a}->{b} is not on standable tiles"
        adj[ia].add(ib); adj[ib].add(ia)
    sx, sy = room["spawn"]
    start = span_of(spans, sx, sy)
    assert start is not None, f"{rid}: spawn {room['spawn']} is not on a standable tile"
    seen, todo = {start}, [start]
    while todo:
        i = todo.pop()
        for j in adj[i]:
            if j not in seen:
                seen.add(j); todo.append(j)
    W, H = room["size"]
    problems = []
    for l in room.get("links", []):
        if l["side"] in ("left", "right"):
            x = 0 if l["side"] == "left" else W - 1
            floor_y = l["at"] + l["len"]
            # the floor just inside the opening
            cand = [i for i in seen if spans[i][1] == floor_y and spans[i][0] <= x + (1 if l["side"] == "left" else -1) < spans[i][0] + spans[i][2] + 1
                    or (spans[i][1] == floor_y and (spans[i][0] <= 1 if l["side"] == "left" else spans[i][0] + spans[i][2] >= W - 1))]
            if not cand:
                problems.append(f"{l['side']} opening to {l['to']} (floor row {floor_y}) not reachable")
        elif l["side"] == "top":
            if not any(cc.hop(solids, spans[i], None, True) for i in seen if spans[i][0] < l["at"] + l["len"] and spans[i][0] + spans[i][2] > l["at"] - 2):
                problems.append(f"ceiling opening to {l['to']} cannot be jumped through")
    if "goal" in room:
        gx, gy, gw, gh = room["goal"]
        if not any(spans[i][1] == gy + gh and spans[i][0] < gx + gw and spans[i][0] + spans[i][2] > gx for i in seen):
            problems.append("goal not reachable")
    for p in room.get("pickups", []):
        if not any(spans[i][1] == p["y"] and spans[i][0] <= p["x"] < spans[i][0] + spans[i][2] for i in seen) and not p.get("reach_skip"):
            problems.append(f"pickup {p['id']} at ({p['x']}, {p['y']}) not reachable on foot")
    status = "OK" if not problems else "FAIL"
    return not problems, "\n".join([f"{rid}: {len(seen)}/{n} places reachable  {status}"] + [f"   - {p}" for p in problems])


if __name__ == "__main__":
    ids = sys.argv[1:]
    if not ids:
        import glob, os
        ids = [os.path.basename(f)[:-5] for f in sorted(glob.glob("Resources/Rooms/*.json")) if "region" in load(os.path.basename(f)[:-5])]
    ok = True
    with multiprocessing.Pool() as pool:   # every room is proven on its own: one per core
        for good, report in pool.imap(check, ids):
            print(report, flush=True)
            ok = ok and good
    print("ALL ROOMS REACHABLE" if ok else "SOME ROOMS FAIL")
    sys.exit(0 if ok else 1)
