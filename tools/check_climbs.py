"""Checks that every climbing route can really be jumped with the player's numbers:
run 330 px/s, jump 250 px (rise gravity 2200 while held, fall 3600), body 60x130.
For each hop it tries take-off points along the platform and reports whether one lands on the next.
Run: python3 tools/check_climbs.py"""
import json, math
T = 96; HW, HH = 30, 65; RUN = 330; GR, GF = 2200, 3600; VJ = math.sqrt(2 * GR * 250)
def load(rid): return json.load(open(f"Resources/Rooms/{rid}.json", encoding="utf-8"))
def hits(c, solids):
    x0, y0, x1, y1 = c[0] - HW, c[1] - HH, c[0] + HW, c[1] + HH
    return any(x0 < (s[0] + s[2]) * T and x1 > s[0] * T and y0 < (s[1] + s[3]) * T and y1 > s[1] * T for s in solids)
def hop(solids, a, b, exit_up=False):
    """a, b: platform rects in tiles. Jump from the top of a to the top of b (or up out of the room)."""
    for k in range(0, 41):
        sx = (a[0] + (a[2]) * k / 40) * T
        sx = min(max(sx, a[0] * T + 2), (a[0] + a[2]) * T - 2)
        for dirx in (-1, 1, 0):
            c = [sx, a[1] * T - HH - 0.5]
            if hits(c, solids): continue
            vx, vy = dirx * RUN, -VJ; dt = 1 / 240
            for _ in range(int(2.0 / dt)):
                g = GR if vy < 0 else GF
                vy += g * dt
                nx = [c[0] + vx * dt, c[1]]
                if hits(nx, solids): vx = 0; nx = c[:]
                ny = [nx[0], nx[1] + vy * dt]
                if hits(ny, solids):
                    if vy > 0:
                        feet = ny[1] + HH
                        if b is not None and abs(feet - b[1] * T) < 12 and b[0] * T - HW < ny[0] < (b[0] + b[2]) * T + HW:
                            return True
                        break
                    vy = 0; ny = nx[:]
                c = ny
                if exit_up and c[1] < -4: return True
                # steer toward the target once above it
                if b is not None and dirx != 0:
                    if c[1] + HH < b[1] * T - 4:
                        vx = RUN if c[0] < (b[0] + b[2] / 2) * T else -RUN
    return False
ok = True
def route(rid, plats, exit_up=False):
    global ok
    r = load(rid)
    for a, b in zip(plats, plats[1:]):
        good = hop(r["solids"], a, b); ok &= good
        print(f"{rid}: {a} -> {b}: {'OK' if good else 'FAILS'}")
    if exit_up:
        good = hop(r["solids"], plats[-1], None, True); ok &= good
        print(f"{rid}: {plats[-1]} -> up through the ceiling hole: {'OK' if good else 'FAILS'}")
shaft = [[4, 21, 1, 1], [5, 20, 2, 1], [7, 18, 4, 1], [2, 16, 4, 1], [7, 14, 4, 1], [2, 12, 4, 1], [7, 10, 4, 1], [2, 8, 4, 1], [7, 6, 4, 1], [1, 4, 5, 1]]
route("paper_chimney", shaft)
route("echo_tower", shaft)
route("movement", [[0, 10, 32, 1], [5, 8, 2, 1], [9, 7, 2, 1], [13, 6, 3, 1], [17, 4, 2, 1], [20, 3, 3, 1]], exit_up=True)
route("enemies", [[0, 8, 24, 1], [24, 6, 2, 2], [21, 4, 2, 1], [18, 3, 2, 1]], exit_up=True)
route("first_line_gallery", [[1, 5, 18, 1], [7, 4, 2, 1], [10, 3, 2, 1]])
print("ALL CLIMBS OK" if ok else "SOME CLIMBS FAIL")
