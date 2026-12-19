# Building rooms in tools/make_rooms.py

Units are tiles (96 px). Jump rises 2.6 tiles; body is 0.6 × 1.35 tiles.

## Geometry rules
- A step the player walks onto: a **block down to the floor** (e.g. `[6, 9, 3, 2]` on floor row 11).
- A floating platform over a walkway: its bottom at least **2 empty rows** above the floor below.
- Rise between standing places ≤ 2 tiles; horizontal gaps ≤ 3 tiles (≤ 2 with a rise).
- Openings to neighbours: 3 tiles tall, floor right under them; `box(W, H)` makes the shell.
- Chain rooms with a CHAIN list (entry row, exit row): floors of neighbouring openings line up.
- Every link needs a way back; the generator asserts it, and asserts no rooms overlap.
- Puzzle routes that walking can't do are declared: `"reach_extra": [[[x1, y1], [x2, y2]]]`.
- First rooms of a new relation carry `"guide": ["A", "B"]` for the wordless teacher.

## Room data keys
`id, title (never shown), region, size, spawn, ink, types, solids, seams, spikes, anchors, brittle,
doors, switches, turrets, enemies [{type: moth|wisp, x, y}], goal, goal_requires_clear, pickups,
coins, lecterns, vendors, guide, reach_extra, links (generated), world_pos (generated)`.

## Placing things in existing rooms
Add to `PLACE`, one key per room (the generator refuses a room listed twice).

## After editing
```
python3 tools/make_rooms.py && python3 tools/check_reach.py && python3 tools/check_climbs.py
```
then push; the smoke test enters every room and the screenshots show them.
