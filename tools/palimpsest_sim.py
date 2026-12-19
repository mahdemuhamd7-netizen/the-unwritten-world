"""Reference implementation of the PALIMPSEST math (mirrors Scripts/Palimpsest/SurfaceResolver.gd).
Used to verify the formulas and that the five test rooms are solvable with the tuning values.
Run: python3 tools/palimpsest_sim.py
"""
import json, math, os, random

TILE = 96.0
EPS = 2.0
FIT_TOL = 4.0
MIN_ENTRY_SPEED = 200.0
G_FALL, G_RISE = 3600.0, 2200.0
TERM, TERM_LOOP = 2000.0, 3200.0
RUN = 330.0
JUMP_V = math.sqrt(2 * G_RISE * 250.0)
DT = 1.0 / 60.0
ROOMS = os.path.join(os.path.dirname(__file__), "..", "Resources", "Rooms")

def add(a, b): return (a[0] + b[0], a[1] + b[1])
def sub(a, b): return (a[0] - b[0], a[1] - b[1])
def mul(a, k): return (a[0] * k, a[1] * k)
def dot(a, b): return a[0] * b[0] + a[1] * b[1]
def length(a): return math.hypot(a[0], a[1])

NORMALS = {"top": (0, -1), "bottom": (0, 1), "left": (-1, 0), "right": (1, 0)}

class Seam:
    def __init__(self, spec):
        self.id = spec["id"]
        f, x, y, L = spec["face"], spec["x"], spec["y"], spec["len"]
        self.n = NORMALS[f]
        self.t = (-self.n[1], self.n[0])
        self.L = L * TILE
        if f == "top": self.p = (x * TILE, y * TILE)
        elif f == "bottom": self.p = ((x + L) * TILE, (y + 1) * TILE)
        elif f == "left": self.p = (x * TILE, (y + L) * TILE)
        else: self.p = ((x + 1) * TILE, y * TILE)
    def local(self, c):
        r = sub(c, self.p); return (dot(r, self.t), dot(r, self.n))
    def extents(self, half):  # (w along t, h along n)
        return (half[1], half[0]) if self.n[0] != 0 else (half[0], half[1])

def map_vec(v, A, B, kind):
    lt, ln = dot(v, A.t), dot(v, A.n)
    if kind == "continuity": lt, ln = -lt, -ln
    elif kind == "inversion": ln = -ln
    else: return v  # recurrence: identity
    return add(mul(B.t, lt), mul(B.n, ln))

def map_gravity(g, A, B):  # inversion only: B becomes the floor
    return add(mul(B.t, dot(g, A.t)), mul(B.n, dot(g, A.n)))

def map_s(s, A, B, kind):
    k = B.L / A.L
    if kind == "inversion": return k * s
    return B.L - k * s  # continuity and recurrence

def validate(A, B, kind):
    if A is B: return False
    if kind == "recurrence":
        return abs(A.L - B.L) < 0.5 and dot(A.n, B.n) < -0.99
    k = B.L / A.L
    return 0.5 <= k <= 2.0

def overlaps(c, half, solids):
    for (x, y, w, h) in solids:
        if abs(c[0] - (x + w / 2)) < half[0] + w / 2 - 0.01 and abs(c[1] - (y + h / 2)) < half[1] + h / 2 - 0.01:
            return True
    return False

def try_transit(c, v, half, links, solids, dt, g=(0.0, 1.0)):
    m = mul(v, dt)
    for (A, B, kind) in links:
        for (S, D) in ((A, B), (B, A)):
            w, h = S.extents(half)
            s0, d0 = S.local(c)
            dn = dot(m, S.n)
            floor_like = dot(S.n, g) < -0.5  # surface the body would stand on
            if dn >= 0 or dot(v, S.n) > (-MIN_ENTRY_SPEED if floor_like else 0.0): continue
            if d0 < h - 1.0 or d0 + dn >= h: continue
            tau = max(0.0, min(1.0, (d0 - h) / -dn))
            s = s0 + dot(m, S.t) * tau
            if s < w - FIT_TOL or s > S.L - w + FIT_TOL: continue
            s2 = map_s(s, S, D, kind)
            w2, h2 = D.extents(half)
            if s2 < w2 - FIT_TOL or s2 > D.L - w2 + FIT_TOL: continue
            c2 = add(add(D.p, mul(D.t, s2)), mul(D.n, h2 + EPS))
            if overlaps(c2, half, solids): continue
            return {"pos": c2, "vel": map_vec(v, S, D, kind), "tau": tau, "kind": kind, "from": S, "to": D}
    return None

def check_math():
    rnd = random.Random(1)
    faces = ["top", "bottom", "left", "right"]
    worst = 0.0
    for _ in range(20000):
        A = Seam({"id": "a", "face": rnd.choice(faces), "x": rnd.randint(0, 20), "y": rnd.randint(0, 20), "len": rnd.randint(1, 4)})
        B = Seam({"id": "b", "face": rnd.choice(faces), "x": rnd.randint(0, 20), "y": rnd.randint(0, 20), "len": rnd.randint(1, 4)})
        kind = rnd.choice(["continuity", "inversion"])
        if not validate(A, B, kind): continue
        v = (rnd.uniform(-3000, 3000), rnd.uniform(-3000, 3000))
        v2 = map_vec(v, A, B, kind)
        worst = max(worst, abs(length(v2) - length(v)) / max(1.0, length(v)))
        back = map_vec(v2, B, A, kind)
        assert length(sub(back, v)) < 1e-6, "relation must be its own inverse when travelled back"
        if dot(v, A.n) < 0: assert dot(v2, B.n) > 0, "exit must leave B along its normal"
        s = rnd.uniform(0, A.L)
        assert abs(map_s(map_s(s, A, B, kind), B, A, kind) - s) < 1e-6
    print(f"speed preserved: worst relative error {worst:.2e}")
    # inversion floor->ceiling flips gravity to point into the ceiling
    A = Seam({"id": "a", "face": "top", "x": 0, "y": 5, "len": 3}); B = Seam({"id": "b", "face": "bottom", "x": 0, "y": 0, "len": 3})
    g2 = map_gravity((0, 1), A, B)
    assert g2 == (0, -1), g2
    # recurrence is a pure translation
    B2 = Seam({"id": "b", "face": "bottom", "x": 0, "y": 0, "len": 3})
    for s in (40.0, 144.0, 250.0):
        c = add(A.p, mul(A.t, s)); s2 = map_s(s, A, B2, "recurrence")
        c2 = add(B2.p, mul(B2.t, s2))
        assert abs(c2[0] - c[0]) < 1e-6, "recurrence must keep the horizontal position"
    print("involution, exit direction, gravity re-anchoring and recurrence translation: OK")

class Body:
    def __init__(self, room, half=(30.0, 65.0)):
        self.half = half
        self.c = (room["spawn"][0] * TILE, room["spawn"][1] * TILE - half[1])
        self.v = (0.0, 0.0); self.g = (0.0, 1.0); self.on_floor = False
        self.jumping = False; self.loop_t = 0.0; self.events = []

def step(body, room, solids, links, move_x=0.0, jump=False, jump_held=False, t=0.0):
    vx, vy = body.v
    target = move_x * RUN
    vx += max(-2400 * DT, min(2400 * DT, target - vx)) if body.on_floor or True else 0
    if jump and body.on_floor:
        vy = -JUMP_V * body.g[1]; body.jumping = True
    rising = vy * body.g[1] < 0
    g = G_RISE if (body.jumping and jump_held and rising) else G_FALL
    if not rising: body.jumping = False
    vy += body.g[1] * g * DT
    term = TERM_LOOP if body.loop_t > 0 else TERM
    if vy * body.g[1] > term: vy = term * body.g[1]
    body.v = (vx, vy)
    body.loop_t = max(0.0, body.loop_t - DT)
    tr = try_transit(body.c, body.v, body.half, links, solids, DT, body.g)
    frac = 1.0
    if tr:
        body.c, body.v = tr["pos"], tr["vel"]; frac = 1.0 - tr["tau"]
        if tr["kind"] == "inversion": body.g = map_gravity(body.g, tr["from"], tr["to"])
        if tr["kind"] == "recurrence": body.loop_t = 0.6
        body.events.append((round(t, 2), "transit", tr["from"].id, tr["to"].id, round(length(body.v))))
    # axis-separated movement with collision
    body.on_floor = False
    for axis in (0, 1):
        d = body.v[axis] * DT * frac
        c = list(body.c); c[axis] += d
        hit = None
        for (x, y, w, h) in solids:
            if abs(c[0] - (x + w / 2)) < body.half[0] + w / 2 - 0.01 and abs(c[1] - (y + h / 2)) < body.half[1] + h / 2 - 0.01:
                hit = (x, y, w, h); break
        if hit:
            x, y, w, h = hit
            speed_into = abs(body.v[axis])
            br = next((b for b in room["_brittle"] if b["px"] == hit), None)
            if br and speed_into >= br["threshold"]:
                solids.remove(hit); room["_brittle"].remove(br)
                body.events.append((round(t, 2), "brittle_broken", round(speed_into)))
                body.c = tuple(c); continue
            if axis == 1:
                c[1] = (y - body.half[1]) if d > 0 else (y + h + body.half[1])
                if (d > 0) == (body.g[1] > 0): body.on_floor = True
                body.v = (body.v[0], 0.0)
            else:
                c[0] = (x - body.half[0]) if d > 0 else (x + w + body.half[0])
                body.v = (0.0, body.v[1])
        body.c = tuple(c)

def load(room_id):
    with open(os.path.join(ROOMS, room_id + ".json"), encoding="utf-8") as f:
        room = json.load(f)
    solids = [tuple(v * TILE for v in r) for r in room["solids"]]
    room["_brittle"] = []
    for b in room.get("brittle", []):
        px = tuple(v * TILE for v in b["rect"]); solids.append(px)
        room["_brittle"].append({"px": px, "threshold": b["threshold"]})
    for d in room.get("doors", []):
        solids.append(tuple(v * TILE for v in d["rect"]))
    seams = {s["id"]: Seam(s) for s in room["seams"]}
    return room, solids, seams

def in_rect(c, r):
    x, y, w, h = (v * TILE for v in r)
    return x <= c[0] <= x + w and y <= c[1] <= y + h

def run(room_id, link, script, seconds=8.0, scrape_when=None):
    room, solids, seams = load(room_id)
    links = [(seams[link[0]], seams[link[1]], link[2])] if link else []
    assert not links or validate(*links[0]), "invalid link"
    b = Body(room); t = 0.0; reached = False; min_y = b.c[1]
    while t < seconds:
        mx, jp, jh = script(t, b)
        if scrape_when and links and scrape_when(t, b): links = []; b.events.append((round(t, 2), "scraped"))
        step(b, room, solids, links, mx, jp, jh, t)
        for a in room.get("anchors", []):
            if in_rect(b.c, [a[0], a[1] - 1, a[2], a[3] + 2]) and b.g != (0.0, 1.0):
                b.g = (0.0, 1.0); b.events.append((round(t, 2), "anchor"))
        for sp in room.get("spikes", []):
            x, y, w, h = (v * TILE for v in sp)
            if abs(b.c[0] - (x + w / 2)) < b.half[0] + w / 2 and abs(b.c[1] - (y + h / 2)) < b.half[1] + h / 2:
                return {"ok": False, "why": "spikes", "t": round(t, 2), "events": b.events}
        min_y = min(min_y, b.c[1] + b.half[1])
        if in_rect(b.c, room["goal"]): reached = True; break
        t += DT
    return {"ok": reached, "t": round(t, 2), "events": b.events, "highest_feet_px": round(min_y), "end": tuple(round(v) for v in b.c)}

def report(name, res):
    print(f"{name}: {'SOLVED' if res['ok'] else 'not solved'} t={res['t']} events={res['events'][:8]}"
          + ("" if res["ok"] else f" end={res.get('end')} why={res.get('why', '')} highest_feet={res.get('highest_feet_px')}"))
    return res["ok"]

if __name__ == "__main__":
    check_math()
    ok = True
    # Puzzle 1: walk right into the wall seam
    ok &= report("puzzle_1 walk through", run("puzzle_1", ("A", "B", "continuity"), lambda t, b: (1.0, False, False)))
    ok &= not report("puzzle_1 no link (must fail)", run("puzzle_1", None, lambda t, b: (1.0, t > 0.5 and t < 0.6, True), 4))
    # Puzzle 2: walk to the well edge, jump in, steer right after launch
    def p2_jump(t, b):
        x = b.c[0]
        if b.c[1] < 11 * TILE and x > 14 * TILE: return (1.0, False, False)  # launched: steer right
        if x < 3.55 * TILE: return (1.0, False, False)
        if x < 4.4 * TILE: return (1.0, b.on_floor, True)
        return (0.0, False, False)
    ok &= report("puzzle_2 jump-in", run("puzzle_2", ("A", "B", "continuity"), p2_jump, 10))
    def p2_walk(t, b):
        x = b.c[0]
        if b.c[1] < 11 * TILE and x > 14 * TILE: return (1.0, False, False)
        return (1.0 if x < 4.6 * TILE else 0.0, False, False)
    ok &= not report("puzzle_2 walk-in (trap, must fail)", run("puzzle_2", ("A", "B", "continuity"), p2_walk, 6))
    # Puzzle 3: jump onto floor seam, then walk right on the ceiling to the anchor
    def p3(t, b):
        if b.g[1] < 0: return (1.0, False, False)
        if b.c[0] < 3.3 * TILE: return (1.0, False, False)
        if b.c[0] < 5.0 * TILE: return (0.4, b.on_floor, True)
        return (1.0, False, False)
    ok &= report("puzzle_3 mirror", run("puzzle_3", ("A", "B", "inversion"), p3, 10))
    # Puzzle 4: drop into the shaft, scrape the loop after one cycle
    def p4(t, b): return (1.0 if b.c[0] < 7.5 * TILE else 0.0, False, False) if b.c[1] < 9 * TILE else (1.0, False, False)   # after breaking through, walk right to the exit
    cycles = {"n": 0}
    def scrape(t, b):
        n = sum(1 for e in b.events if e[1] == "transit")
        return n >= 1 and b.c[1] < 5 * TILE and b.v[1] > 0
    ok &= report("puzzle_4 scrape mid-fall", run("puzzle_4", ("A", "B", "recurrence"), p4, 8, scrape))
    ok &= not report("puzzle_4 no link (must fail)", run("puzzle_4", None, p4, 4))
    # Puzzle 5 projectile: turret at (2*96, 2.5*96) shooting right at 600 px/s, radius 12
    room, solids, seams = load("puzzle_5")
    for link, target in ((("S1", "S2", "continuity"), [20, 2, 1, 1]), (("S1", "S3", "continuity"), [10, 1, 1, 0.5]), (("S1", "S2", "inversion"), [20, 2, 1, 1])):
        c, v = (2 * TILE + 14, 2.5 * TILE), (600.0, 0.0); half = (12.0, 12.0); hit = False
        L = [(seams[link[0]], seams[link[1]], link[2])]
        for _ in range(600):
            tr = try_transit(c, v, half, L, solids, DT)
            if tr: c, v = tr["pos"], tr["vel"]
            else: c = add(c, mul(v, DT))
            if in_rect(c, [target[0] - 0.15, target[1] - 0.15, target[2] + 0.3, target[3] + 0.3]): hit = True; break
            if overlaps(c, half, solids): break
        print(f"puzzle_5 projectile via {link}: {'hits switch' if hit else 'MISSES'}"); ok &= hit
    # Boss arena: the boss body (220x400) must fit through floor->ceiling seams
    room, solids, seams = load("boss_calligrapher")
    c = (19.5 * TILE, 12 * TILE - 200); v = (0.0, 700.0)
    tr = try_transit(c, v, (110.0, 200.0), [(seams["F3"], seams["C3"], "continuity")], solids, DT)
    print("boss sinks F3 -> C3:", "OK" if tr else "BLOCKED"); ok &= bool(tr)
    print("\nALL CHECKS PASSED" if ok else "\nSOME CHECKS FAILED")
