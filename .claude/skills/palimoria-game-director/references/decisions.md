# PALIMORIA decision log

Newest last. "Owner approved" records what the owner actually said.

## 2026-12-18 — Character art direction phase 1 (CHARACTER_BIBLE) awaits approval
Why: the owner asked for a phased art pass and approval per phase. Owner approved: pending.
Affects: Docs/ArtDirection/Phase01_Character.

## 2026-12-19 — The weapon is a sword (later a curved quill-blade)
Why: owner asked for a sword instead of the quill, then a better-looking weapon. Owner approved: yes.

## 2026-12-19 — No words on screen during play
Why: owner: a platforming metroidvania should not write hints or "puzzle 1" on screen. Teaching is
wordless (LinkGuide). Owner approved: yes. Affects: HUD, Room, PuzzleManager, Lectern messages.

## 2026-12-19 — Map is bought from a vendor; health shaped like the hero's head
Why: owner request. Owner approved: yes. Affects: GameState, Vendor, HudDraw, TouchControls.

## 2026-12-19 — Save only by pressing Rest at a lectern; parry; Arabic + English
Why: owner request. Owner approved: yes. Affects: Lectern, HUD, PlayerController, Lang.

## 2026-12-19 — Sword sheathed except while striking; real arms; swing keeps its side; no camera zoom
Why: owner reported the blade clipping into walls, the hero "moving like an emoji", mirrored swings,
and the hero growing in the paper chimney. Owner approved: yes.

## 2026-12-19 — The game is named PALIMORIA (باليموريا)
Why: owner request. Package id and APK file name kept so shared links and updates keep working.
Owner approved: yes.

## 2026-12-19 — Target ~60 hours to 100%, 16 regions, huge but coherent content
Why: owner first asked for 100 h; after the trade-offs he chose 60 h with very large content.
Regions 6–15 in Docs/Reference/world.md are proposals until he approves them. Owner approved: yes (60 h).

## 2026-12-19 — All proposed regions approved; four more added (20 regions); one connected world
Why: owner approved every proposed region and asked for more if possible; he wants the world to be
one connected place, not separate rooms. Owner approved: yes.

## 2026-12-19 — Interface style: gilded Arabic manuscript illumination
Why: owner asked for better UI with visual references; he approved eight-point star rosettes,
lapis blue with gold and ivory, interlaced borders, and astrolabe rings. Owner approved: yes.

## 2026-12-19 — Tools are a custom loadout; the game grows past 2 GB through high-resolution content
Why: owner wants players to build their own play style, and a 2 GB+ game made of real high-resolution
art, music and scenes (not filler). Owner approved: yes.

## 2026-12-19 — owner's answers for regions 4–20
- Order: skeleton of every region first (areas, enemies, painted layers, music), then abilities and
  bosses region by region; improve animation and motion graphics across the game too.
- World shape: a network that branches in every direction, with return gates after new abilities.
- Colour: every region a completely different palette.
- Enemies: three or more kinds per region.
- Bosses: very hard (but every attack telegraphed).
- Side characters: short written lines (Arabic + English) only when the player talks to them.
- Endings: three (finish the book, erase it, secret ending after all original lines).
- Death: golden ink stays where you fell; die again before reaching it and it is lost.

## 2026-12-22 — New bosses, and an open world
- Bosses: none of the existing region bosses stay. Radically different ones, each with 4 to 9 phases
  (9 for the strongest), another look in every phase; ninety in all, every one with its own idea.
  Drawing, animation and movement matter most. No health bars over enemies or bosses.
- World: the owner asked why regions are locked instead of an open world. No region's boss may stand on
  the only way on: a passage runs under every hall and shafts join regions into rings
  (tools/make_rooms.py asserts it). Only the Blind Calligrapher guards the way out of the first city.
- Nothing is merged to main or published until the owner says so.
