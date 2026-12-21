# Map: <region id> — <area or route name>

## Graph
List rooms as nodes and passages as edges. Mark: entry, exit, lectern (L), shop (S), gate (G:<ability>),
secret (X), boss (B), shortcut opening from one side (→|).
```
<room_a> --> <room_b> (floor opening, row 11)
<room_b> --G:inversion--> <room_c> (ceiling)
```

## Routes
- Main route:
- Loop back to the lectern (shortcut):
- Return gate (needs <ability> from <region>):
- Secret route (how it is hinted without words):
- Vertical routes (ceilings up / floors down):

## Per room (one line each)
id · template (gate, hall, pit, climb, seam, invert, arena, rest, hub) · size in tiles · the one idea of
the room · enemies · pickups

## Limits checked
Jumps ≤ 2.6 tiles, gaps ≤ 3, openings 3 tall, every link has a way back, `reach_extra` declared for
puzzle-only routes. Verified with make_rooms + check_reach + check_climbs: <yes / not built yet>
