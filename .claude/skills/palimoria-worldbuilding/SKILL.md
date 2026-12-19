---
name: palimoria-worldbuilding
description: The world of PALIMORIA — its 16 regions, their history and civilisations, side stories, characters, enemies, bosses, secrets and quests, and the room layouts that make a region. Use it whenever the owner wants a new region or area, more content, more hours of play, a boss or enemy idea, lore, an NPC, a quest, or rooms built in tools/make_rooms.py, even if he only says منطقة, قصة, عالم, زعيم, عدو, محتوى ضخم, أسرار, or "make the game bigger". Pair it with palimoria-art-direction for the look.
---

# PALIMORIA worldbuilding

The world is a book that was never finished: each region is a different part of the Writer's
craft (margins, archive, press, bindery, desk...). Regions, history and characters must all grow
from that idea and from PALIMPSEST.

## Read first
Docs/Reference/world.md (story, 16-region table with status, region recipe, characters) and
`references/room-design.md` here before writing rooms.

## Designing a region
1. Pick the row from Docs/Reference/world.md. If its status is *proposed*, present the design to the
   owner and record his answer (palimoria-game-director) before building.
2. Write a one-page region brief into Docs/World/<region-slug>.md:
   history (what was written here and why it was erased), mood, the ability it teaches, enemy family,
   mini-boss and boss (phases and how they use seams), side story with one character, secrets
   (2 original lines, 3 heart shards, 1 ink vessel), the gate back into an earlier region, music maqam.
3. Map the rooms: 12–16 rooms as a graph (entrances, gates, shortcuts, save points every ~3 rooms).
4. Build the rooms in tools/make_rooms.py (see references/room-design.md), then run
   `python3 tools/make_rooms.py && python3 tools/check_reach.py && python3 tools/check_climbs.py`.
5. Hand enemies/bosses to palimoria-character-design and their code to palimoria-godot-developer.

## Writing lore
Short, concrete, sad-funny, in Arabic first with an English line. Lore lives in original lines and in
what characters say (Scripts/UI/Lang.gd DIALOGUE) — never as on-screen hint text.

## Content density (toward ~60 h)
Per region: one optional hard room, one hidden room behind a seam trick, one return gate, a side
story that pays off in a later region, and one repeatable activity (trial, arena, or archive depth).
