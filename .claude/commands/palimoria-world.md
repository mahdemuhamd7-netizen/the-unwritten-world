---
description: Develop PALIMORIA's world — a region, its story, characters, secrets and rooms
argument-hint: [region or story topic]
allowed-tools: Read, Write, Edit, Bash, Glob, Grep, Skill, Agent
---

# /palimoria-world $ARGUMENTS

1. Load palimoria-world-architect, palimoria-worldbuilding and palimoria-art-direction.
2. Read Docs/Reference/world.md. If the region is "proposed", write its brief and ask the owner to
   approve before building rooms.
3. For an approved region: write Docs/World/<region>.md, then build rooms in tools/make_rooms.py
   following references/room-design.md, and run make_rooms, check_reach and check_climbs.
4. Hand code needs (new enemies, mechanics) to /palimoria-build; finish with /palimoria-test.
