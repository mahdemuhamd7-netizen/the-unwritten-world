# Sources of truth

## Order of authority
When two sources disagree, the higher one wins, and the disagreement is written down.

1. **The owner's own words, recorded.** CLAUDE.md (locked decisions) and the decision log
   .claude/skills/palimoria-game-director/references/decisions.md. A newer owner decision beats an
   older document.
2. **Reference documents.** Docs/Reference/world.md (story, regions, scale, recipe, characters),
   hero.md (locked hero), palimpsest.md (relations), items-abilities.md (numbers, items, tools,
   enemies, balance), ui.md (interface kit), tech.md (architecture, generators, CI).
3. **Art direction.** Docs/ArtDirection/ART_BIBLE.md, the reference pictures in Docs/ArtDirection
   (reference_key_art.png is the final word on the hero's silhouette and colour; ui_reference.png for
   the interface), ITEMS_DESIGN.md, and .claude/skills/palimoria-art-direction/references/regions.md
   for region palettes.
4. **What is built.** Scripts/ and Resources/Rooms/*.json. If a document says something is built and
   the code says otherwise, the code is the fact and the document needs fixing.
5. **This skill's database.** Docs/Design/db (curated designs) and Docs/Design/registry.generated.json
   (generated from 4). It summarises the sources above; it never overrides them.

Older plans: Docs/World/WORLD_PLAN.md is the first 6-region plan (Arabic). Keep it as history; its
region list, room counts and size estimate are superseded by world.md and the decision log.

## Where each kind of fact lives
| Fact | Document | Code / data |
|---|---|---|
| Regions, moods, teaching, bosses | Docs/Reference/world.md | Resources/Rooms/*.json (`region`), tools/make_rooms.py |
| Region briefs | Docs/World/<region-slug>.md (only lead-press.md so far) | |
| Region palettes and layers | palimoria-art-direction references/regions.md | Scripts/World/Room.gd, RegionLook.gd, tools/make_art_v3.py |
| Hero | Docs/Reference/hero.md | tools/make_art_v2.py, make_art_v3.py, Scripts/Player/ |
| Relations (PALIMPSEST) | Docs/Reference/palimpsest.md | Scripts/Palimpsest/, Systems/SeamManager.gd |
| Hero numbers, items, tools, economy | Docs/Reference/items-abilities.md | Scripts/Player/PlayerTuning.gd, Scripts/Items/ItemCatalog.gd |
| Enemies | items-abilities.md (moth, wisp), world.md (families) | Scripts/Enemies/Creature.gd `KINDS` (regions 4–20), MarginMoth.gd, PageWisp.gd, LeadLetter.gd |
| Bosses | world.md table | Scripts/Bosses/ (only the Blind Calligrapher is built) |
| Dialogue and characters | world.md "Characters met so far" | Scripts/UI/Lang.gd `DIALOGUE` |
| Interface | Docs/Reference/ui.md | Scripts/UI/ (UIStyle, HUD, HudDraw, TouchControls) |
| Music per region | Docs/World/WORLD_PLAN.md (maqam per region, first 6) | tools/make_audio*.py |

## Known contradictions (as of 2026-12-20)
Check whether each is still open before relying on either side; when one is settled, move it out of
Docs/Design/conflicts.md and update the losing document.

| Topic | Says A | Says B | Status |
|---|---|---|---|
| Number of regions | CLAUDE.md, world.md, decision log: 20 | Owner in chat on Dec 20: 32 regions, growing in size, each with its own story, concept and traversal | Not yet in the decision log; regions 21–32 are empty slots in Docs/Design/db/regions.yaml |
| Number of bosses | world.md: 20 (one per region) | Owner in chat on Dec 20: 90 bosses, far apart, each fight unique | Not yet in the decision log |
| Endings | world.md: two (Finish, Free) | Decision log Dec 19: three (finish the book, erase it, secret ending after all original lines) | Decision log wins (newer, owner's words); world.md not updated |
| Enemy theme | world.md families include animals (moths, spiders, crabs, hounds, gulls, bats) | Owner in chat on Dec 20: all enemies and bosses stationery-inspired | Redesign under way in PR #1 (look-terrain-combat-feel); kind ids unchanged |
| Region count in skills | palimoria-worldbuilding says "16-region table" in one line, "20 regions" in its description | world.md: 20 | Wording slip; 20 is current |
| Lead Press maqam | Docs/World/WORLD_PLAN.md: Nahawand | Docs/World/lead-press.md: Hijaz on D (also the City's maqam) | lead-press.md is newer; two regions sharing Hijaz needs the owner's word |
| Room count | world.md recipe: 12–16 rooms per region | Built: 7–8 areas per region (skeletons) | Expected: skeletons grow toward the recipe |

Owner statements that exist only in chat must be confirmed with him (or recorded in the decision log
by palimoria-game-director) before they reshape documents. Until then, design for them as the
direction he gave, and say which numbers are still unconfirmed in the docs.
