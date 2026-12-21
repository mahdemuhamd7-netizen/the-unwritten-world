# World structure: regions, maps, gates, secrets

## One connected world
No level select: every region joins the next through real passages, and routes go up through
ceilings and down through floors as much as left and right (owner's words). Today the main line runs
east (City → Archive → Press → Ash Index hub → Seal Vaults hub → Clockwork Calendar → Lost
Concordance hub → Theatre → First Draft) and branches climb from three hubs (Docs/Reference/world.md
"World layout"). A new region must say which existing region it attaches to and through which
opening (floor, ceiling, wall).

## Growing to 32 regions
The owner asked (Dec 20) for 32 distinct regions, growing in size, each with its own story, concept
and traversal system. Until the decision log records it, treat 21–32 as requested slots
(Docs/Design/db/regions.yaml). Rules for filling a slot:
- **A new concept, not a new tint.** Each region is a different part of the Writer's craft or of a
  book's life (drafting, editing, translating, censoring, illuminating, rebinding, forgetting,
  reading aloud...). Check the `story` and `material` tags of all regions first.
- **Its own traversal system.** A movement rule the player did not have before, or an old relation
  used in a new way, that the region's rooms are built around. Check abilities.yaml and every
  region's `traversal` so two regions never teach the same thing.
- **Growing size.** Later regions are bigger: more rooms, more branches, longer loops. Note the room
  target in the brief (the recipe is 12–16; late regions can go beyond).
- **Placement.** Where it attaches, what it gates, what earlier gate it finally opens.

## Region recipe (from world.md, keep it)
12–16 rooms; one shop or traveller; 2 original lines; 3 heart shards; 1 ink vessel; a lectern at
least every three rooms; a mini-boss and a boss; one gate back into an earlier region; one side story
with a character; music in its own maqam; its own painted layers.

## Map design rules
- **Loops, not corridors.** Each region has at least one loop that brings the player back to a
  lectern by a shortcut that opens from the far side.
- **Gates have a colour and a shape.** A room that needs an ability shows a gate in that ability's
  look before the player owns it; the player should remember it and come back.
- **Return gates.** Each new ability opens at least one old locked route and one new route
  (items-abilities.md balance rule).
- **Vertical first.** Shafts, ceilings that open with inversion, floors that break with recurrence.
- **Secret routes.** One hidden room behind a seam trick per region; a breakable wall or floor for
  the ink bomb; a ledge that only a later ability reaches. Secrets reward with heart shards, lines,
  vessels, lore or a shortcut, never with nothing.
- **Rest and danger rhythm.** Hard room, then breathing room; a lectern before every boss.
- **Geometry limits** are in palimoria-worldbuilding references/room-design.md (jump 2.6 tiles, gap
  ≤ 3, openings 3 tiles tall, every link has a way back). Design within them or say which ability
  changes them.

## Environments, buildings and structures
Each region names its architecture in one line (what the Writer built there and from what), three
landmark structures the player navigates by, and props that react (cut foliage, swinging lanterns,
pages that scatter, ink that ripples). Landmarks double as map memory: a player should be able to say
"the room with the broken press" without a map.
