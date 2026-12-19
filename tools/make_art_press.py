"""The Lead Press's own painted layers (Docs/Reference/world.md, region 3).

Where the Writer's words were cast in lead and printed by the thousand: a hall of coal and copper,
furnace light from below, great gears turning in the smoke, screw presses taller than houses, cases
of lead type hanging on chains, and sparks drifting up. Painted at 2x the city layers (3776x2304)
like the Archive, drawn at half scale in the game.
Writes Assets/Art/Environment/LeadPress/bg_far.png, bg_mid.png, bg_near.png.
Run: python3 tools/make_art_press.py
"""
import math
import os
import random
import sys

import cv2
import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from make_art_v2 import C, out
from make_art_archive import to_img, lay, wrap_rect, W, H, S

COAL = C("120c0e"); SMOKE = C("3a2a2a"); HAZE = C("7a3b1c"); FURNACE = C("ff8a3a"); FURNACE_HOT = C("ffd27a")
COPPER = C("8a4a2a"); COPPER_HI = C("e09a5a"); IRON = C("2a2226"); IRON_MID = C("3b2f30"); INK = C("0b0709")
LEAD = C("6b6870")
OUT = "Environment/LeadPress"


def gear(mask, cx, cy, r, teeth, val=255, hole=0.35, rot=0.0):
    """A toothed wheel with spokes, wrapped horizontally."""
    pts = []
    for i in range(teeth * 4):
        a = rot + i * math.pi * 2 / (teeth * 4)
        rr = r if (i % 4) in (1, 2) else r * 0.86
        pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
    for dx in (-W, 0, W):
        cv2.fillPoly(mask, [np.int32([(x + dx, y) for x, y in pts])], val, cv2.LINE_AA)
        cv2.circle(mask, (int(cx + dx), int(cy)), int(r * 0.62), 0, -1, cv2.LINE_AA)
        for k in range(5):   # spokes
            a = rot + k * math.pi * 2 / 5
            cv2.line(mask, (int(cx + dx), int(cy)), (int(cx + dx + r * 0.66 * math.cos(a)), int(cy + r * 0.66 * math.sin(a))), val, max(2, int(r * 0.12)), cv2.LINE_AA)
        cv2.circle(mask, (int(cx + dx), int(cy)), int(r * 0.2), val, -1, cv2.LINE_AA)
        if hole:
            cv2.circle(mask, (int(cx + dx), int(cy)), int(r * 0.2 * hole), 0, -1, cv2.LINE_AA)


def far_layer():
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    t = (yy / H)[..., None]
    # coal smoke above, furnace haze rising from below
    rgb = COAL * (1 - t) + HAZE * (t ** 2.2)
    r = random.Random(3)
    # chimneys and the silhouettes of distant presses
    for row, (fade, base) in enumerate(((0.55, 0.9), (0.3, 1.0))):
        m = np.zeros((H, W), np.uint8)
        x = r.uniform(0, 200) * S
        while x < W:
            w = r.uniform(70, 140) * S
            top = H * r.uniform(0.15, 0.45)
            wrap_rect(m, x, top, x + w, H)
            if r.random() < 0.5:   # a screw press: two columns and a cross head
                w2 = r.uniform(260, 420) * S
                top2 = H * r.uniform(0.35, 0.55)
                wrap_rect(m, x + w + 30 * S, top2, x + w + 70 * S, H)
                wrap_rect(m, x + w + w2 - 40 * S, top2, x + w + w2, H)
                wrap_rect(m, x + w + 10 * S, top2 - 40 * S, x + w + w2 + 20 * S, top2 + 30 * S)
                x += w2
            x += w + r.uniform(120, 300) * S
        for _ in range(5):
            gear(m, r.uniform(0, W), H * r.uniform(0.35, 0.8), r.uniform(80, 200) * S, r.choice([10, 12, 16]), rot=r.uniform(0, 1))
        mf = cv2.GaussianBlur(m.astype(np.float32) / 255, (0, 0), (5 - row * 2) * S)
        col = COAL * (1 - fade) + HAZE * fade
        rgb = rgb * (1 - mf[..., None] * 0.8) + col[None, None, :] * (mf[..., None] * 0.8)
    # smoke drifting across, lit from below
    smoke = cv2.resize(np.random.default_rng(4).random((H // 64, W // 64)).astype(np.float32), (W, H), interpolation=cv2.INTER_CUBIC)
    smoke = cv2.GaussianBlur(np.clip(smoke - 0.45, 0, 1) * 2.0, (0, 0), 40 * S) * np.clip(0.8 - yy / H, 0, 1)
    rgb = rgb + SMOKE[None, None, :] * smoke[..., None] * 0.6
    # the furnace glow along the floor
    glow = np.exp(-((1.0 - yy / H) ** 2) / 0.02) * (0.7 + 0.3 * np.sin(xx / W * math.pi * 6) ** 2)
    rgb = rgb + FURNACE[None, None, :] * glow[..., None] * 0.35
    rgb = np.ascontiguousarray(rgb, dtype=np.float32)
    for _ in range(420):   # embers
        x, y = r.uniform(0, W), r.uniform(0.2, 1.0) * H
        cv2.circle(rgb, (int(x), int(y)), int(r.uniform(1, 2.5) * S), tuple(float(v) for v in (FURNACE_HOT * r.uniform(0.35, 0.9))), -1, cv2.LINE_8)
    to_img(rgb).save(out(f"{OUT}/bg_far.png"))


def mid_layer():
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    rgb = np.zeros((H, W, 3), np.float32); a = np.zeros((H, W), np.float32)
    r = random.Random(17)
    frame = np.zeros((H, W), np.uint8); copper = np.zeros((H, W), np.uint8)
    presses = []
    x = r.uniform(40, 160) * S
    while x < W - 300 * S:
        w = r.uniform(380, 560) * S
        top = H * r.uniform(0.2, 0.38)
        # columns, cross head, the great screw and the platen
        wrap_rect(frame, x, top, x + 54 * S, H)
        wrap_rect(frame, x + w - 54 * S, top, x + w, H)
        wrap_rect(frame, x - 20 * S, top - 60 * S, x + w + 20 * S, top + 20 * S)
        sx = x + w / 2
        for k in range(int(top + 20 * S), int(top + 0.28 * H), int(22 * S)):   # screw thread
            for dx in (-W, 0, W):
                cv2.line(copper, (int(sx - 34 * S + dx), k), (int(sx + 34 * S + dx), k + int(10 * S)), 255, int(7 * S), cv2.LINE_AA)
        wrap_rect(frame, x + 40 * S, top + 0.28 * H, x + w - 40 * S, top + 0.28 * H + 50 * S)
        wrap_rect(copper, x + 54 * S, top + 0.28 * H + 50 * S, x + w - 54 * S, top + 0.28 * H + 62 * S)
        # rivets along the columns
        for k in range(int(top), H, int(70 * S)):
            for cxp in (x + 27 * S, x + w - 27 * S):
                for dx in (-W, 0, W):
                    cv2.circle(copper, (int(cxp + dx), k), int(6 * S), 255, -1, cv2.LINE_AA)
        presses.append((x, w, top))
        gx, gy = x + w + r.uniform(80, 160) * S, H * r.uniform(0.5, 0.75)
        wrap_rect(frame, x + w - 10 * S, gy - 9 * S, gx, gy + 9 * S)   # the axle that drives the press
        gear(copper, gx, gy, r.uniform(110, 170) * S, 14, rot=r.uniform(0, 1))
        x += w + r.uniform(380, 560) * S
    ff = cv2.GaussianBlur(frame.astype(np.float32) / 255, (0, 0), 1.2 * S)
    t = (yy / H)[..., None]
    body = IRON * (1 - t) + (IRON_MID * 0.6 + HAZE * 0.4) * t
    rgb, a = lay(rgb, a, ff, body)
    cf = cv2.GaussianBlur(copper.astype(np.float32) / 255, (0, 0), 1.0 * S)
    rgb, a = lay(rgb, a, cf, (COPPER * (1 - t) + COPPER_HI * 0.5 * t) * 0.78)   # kept below the gameplay layer
    # rim light from the furnace below: the lower edges glow
    allm = np.maximum(ff, cf)
    rim = np.clip(allm - np.roll(allm, -7 * S, axis=0), 0, 1) * np.clip(yy / H * 1.4, 0, 1)
    rgb, a = lay(rgb, a, rim, FURNACE, 0.8)
    # type cases hanging on chains, each a grid of lead letters catching the light
    cords = np.zeros((H, W), np.uint8); cases = np.zeros((H, W), np.uint8); cells = np.zeros((H, W), np.uint8)
    for (x0, w0, t0) in presses:
        cx = x0 + w0 + r.uniform(230, 320) * S; cy = H * r.uniform(0.18, 0.32); cw = 150 * S; ch = 110 * S
        for dx in (-W, 0, W):
            cv2.line(cords, (int(cx - cw / 2 + dx), 0), (int(cx - cw / 2 + dx), int(cy)), 255, 2 * S, cv2.LINE_AA)
            cv2.line(cords, (int(cx + cw / 2 + dx), 0), (int(cx + cw / 2 + dx), int(cy)), 255, 2 * S, cv2.LINE_AA)
        wrap_rect(cases, cx - cw / 2, cy, cx + cw / 2, cy + ch)
        for i in range(6):
            for j in range(4):
                wrap_rect(cells, cx - cw / 2 + 8 * S + i * 23 * S, cy + 8 * S + j * 25 * S, cx - cw / 2 + 25 * S + i * 23 * S, cy + 27 * S + j * 25 * S)
    rgb, a = lay(rgb, a, cv2.GaussianBlur(cords.astype(np.float32) / 255, (0, 0), S), INK, 0.9)
    rgb, a = lay(rgb, a, cases.astype(np.float32) / 255, COPPER * 0.7)
    rgb, a = lay(rgb, a, cells.astype(np.float32) / 255, LEAD, 0.9)
    # molten lead channel along the bottom: dark with a hot line
    ch_top = int(H * 0.88)
    rgb = np.ascontiguousarray(rgb, dtype=np.float32)
    rgb[ch_top:] = rgb[ch_top:] * 0.2 + INK * 0.8
    a[ch_top:] = 1.0
    hot = np.zeros((H, W), np.float32); hot[ch_top - 2 * S:ch_top + 2 * S] = 1.0
    rgb = rgb + FURNACE_HOT[None, None, :] * cv2.GaussianBlur(hot, (0, 0), 6 * S)[..., None] * 0.9
    for _ in range(80):
        x = r.uniform(0, W); y = r.uniform(ch_top + 10 * S, H); L = r.uniform(20, 80) * S
        rgb[int(y):int(y) + S, int(x):int(x + L)] = FURNACE * r.uniform(0.3, 0.7)
    to_img(rgb, a).save(out(f"{OUT}/bg_mid.png"))


def near_layer():
    rgb = np.zeros((H, W, 3), np.float32) + INK; a = np.zeros((H, W), np.float32)
    r = random.Random(29)
    m = np.zeros((H, W), np.uint8)
    for _ in range(3):   # heavy chains
        x = r.uniform(0, W); L = r.uniform(0.15, 0.35) * H
        for k in range(int(L / (30 * S))):
            for dx in (-W, 0, W):
                cv2.ellipse(m, (int(x + dx), int(k * 30 * S)), (int(9 * S), int(17 * S)), 0 if k % 2 else 90, 0, 360, 255, int(4 * S), cv2.LINE_AA)
    gear(m, r.uniform(0, W), -60 * S, 260 * S, 18)   # a huge wheel edge peeking from the ceiling
    a = np.maximum(a, cv2.GaussianBlur(m.astype(np.float32) / 255, (0, 0), 2 * S))
    sparks = np.zeros((H, W), np.float32)
    for _ in range(60):
        x, y = r.uniform(0, W), r.uniform(0.3, 1.0) * H; L = r.uniform(4, 10) * S
        for dx in (-W, 0, W):
            cv2.line(sparks, (int(x + dx), int(y)), (int(x + dx + L * 0.3), int(y - L)), 1.0, max(1, S), cv2.LINE_8)
    rgb = np.ascontiguousarray(rgb, dtype=np.float32)
    rgb, a = lay(rgb, a, sparks, FURNACE_HOT, 0.9)
    to_img(rgb, a).save(out(f"{OUT}/bg_near.png"))


if __name__ == "__main__":
    far_layer(); mid_layer(); near_layer()
    from make_textures import texture_layer, ROOT
    for layer, s in (("bg_far", 0.6), ("bg_mid", 1.0), ("bg_near", 0.8)):
        texture_layer(f"{ROOT}/LeadPress/{layer}.png", s)
    print("press layers done")
