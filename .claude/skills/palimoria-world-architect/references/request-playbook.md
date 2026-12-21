# Request playbook

For each kind of request: what to read first, which template to fill, which guideline applies, and
who builds it. "Build" happens only when the owner asked for it; otherwise stop at a proposal.

## صمم منطقة جديدة · design a new region
- Read: regions.yaml (all 32 slots, which neighbours exist), world.md (scale, recipe, world layout),
  art-direction references/regions.md (palettes already used), abilities.yaml (what is taught where).
- Template: `templates/region-brief.md`, then `templates/map-layout.md`.
- Guidelines: world-structure.md (growth, traversal, gates), identity.md (a palette nobody else has),
  narrative.md (what was written here and why it was erased).
- Similarity: compare the region's traversal verb, mood and material against every region.
- Build: palimoria-worldbuilding (rooms in tools/make_rooms.py) + palimoria-art-direction (look).
- Database: regions.yaml entry; enemy family, boss, quest and secrets entries it introduces.

## صمم خريطة · design a map, route or secret path
- Read: the region entry, Resources/Rooms/<region>_*.json (what is built), world.md world layout,
  palimoria-worldbuilding references/room-design.md (geometry limits: jump 2.6 tiles, gaps ≤ 3).
- Template: `templates/map-layout.md`.
- Guidelines: world-structure.md (loops, return gates, ceilings and floors as routes).
- Build: palimoria-worldbuilding; prove with make_rooms + check_reach + check_climbs.

## ابتكر زعيم · design a boss
- Read: bosses.yaml (every boss, its verbs and arena), the region entry, the enemy family,
  Scripts/Bosses/ (what the boss framework supports: phases, attacks, telegraphs, rewards).
- Template: `templates/boss-sheet.md`.
- Guidelines: creatures-and-bosses.md (stationery rule, unique fight, telegraphs, seams in the fight).
- Similarity: boss verbs and arena mechanics against all bosses; phase ideas against each other.
- Build: palimoria-character-design (look and frames) + palimoria-godot-developer (fight code).

## عدو جديد · design an enemy
- Read: enemies.yaml, the registry's `creatures` (behaviour `arch` and body `shape` per kind),
  Scripts/Enemies/Creature.gd (five behaviours today: walker, charger, hopper, flyer, shooter).
- Template: `templates/enemy-sheet.md`.
- Guidelines: creatures-and-bosses.md. A new kind that only changes colours on an existing
  behaviour + body is a duplicate; give it a new verb or a new reaction to PALIMPSEST.
- Build: palimoria-character-design + palimoria-godot-developer.

## صمم سلاح / أداة · weapon or tool
- Read: weapons-tools.yaml, items-abilities.md (numbers, belt loadout, balance rules), hero.md
  (the sword is locked).
- Template: `templates/weapon-tool-sheet.md`.
- Guidelines: abilities-items-systems.md.
- Build: palimoria-items-abilities + palimoria-godot-developer.

## ابتكر قدرة جديدة · ability or relation
- Read: abilities.yaml, palimpsest.md, items-abilities.md, the regions that teach abilities.
- Template: `templates/ability-sheet.md` (verb, read, gate, combat use, touch, no words).
- Similarity: verbs against every ability AND every region's `teaches`; movement abilities the owner
  asked for (double jump, dash, wall cling, grapple, short flight) must each get one clear home.
- Build: palimoria-items-abilities + palimoria-godot-developer.

## عنصر · item or collectible
- Template: `templates/item-sheet.md`. Read items.yaml and Scripts/Items/ItemCatalog.gd.
- Build: palimoria-items-abilities.

## شخصية · character or NPC
- Read: characters.yaml, Scripts/UI/Lang.gd DIALOGUE, hero.md (never drift the hero).
- Template: `templates/character-sheet.md`. Guidelines: narrative.md, identity.md.
- Build: palimoria-character-design (+ Lang.gd lines in Arabic and English).

## مهمة جانبية · side quest or event
- Read: quests.yaml, the regions it spans, characters.yaml.
- Template: `templates/quest-sheet.md` (or `templates/set-piece-event.md` for a scripted event).
- Guidelines: narrative.md (wordless play, lines only when the player talks to someone).
- Build: palimoria-worldbuilding (placement) + palimoria-godot-developer (logic, save flags).

## لغز / تحدي · puzzle or challenge room
- Template: `templates/puzzle-challenge.md`. Read palimpsest.md and room-design.md.
- Build: palimoria-worldbuilding; declare non-walkable routes with `reach_extra`.

## حسّن البيئة · improve an environment
- Read: the region entry, art-direction references/regions.md, ART_BIBLE.md, the latest screenshots.
- Template: `templates/region-brief.md` sections Mood, Layers, Props; `templates/set-piece-event.md`
  for interactive props.
- Build: palimoria-art-direction; verify with screenshots at 1920×1080, 2400×1080, 1600×1200.

## نظام لعب · gameplay system
- Read: systems.yaml, tech.md, the Systems/ scripts involved, items-abilities.md balance rules.
- Template: `templates/system-sheet.md`.
- Guidelines: abilities-items-systems.md; check touch input and save data.
- Build: palimoria-godot-developer, then palimoria-quality-review.

## واجهة / مؤثرات / انميشن / صوت · UI, effects, animation, sound
- Templates: `templates/ui-screen.md`, `templates/vfx-animation.md`, `templates/soundscape.md`.
- Guidelines: ui-vfx-audio.md.
- Build: palimoria-ui-ux, palimoria-character-design, palimoria-godot-developer (audio generators
  in tools/make_audio*.py).

## راجع تناسق العالم · world consistency review
1. `python3 .claude/skills/palimoria-world-architect/scripts/build_registry.py`
2. `python3 .claude/skills/palimoria-world-architect/scripts/check_db.py --against-registry`
   (database vs code: missing kinds, regions with no rooms, built things marked proposed).
3. Read sources-of-truth.md "Known contradictions" and confirm each against the files.
4. Walk the regions in order: does each teach something new, use its own palette and material, have
   a boss and a return gate? Does the story beat follow from the region before?
5. Report with `templates/design-review.md`; record new contradictions in Docs/Design/conflicts.md.

## شوف التكرار · duplication scan
1. Refresh the registry, then
   `python3 .claude/skills/palimoria-world-architect/scripts/find_similar.py --scan --out Docs/Design/overlaps.md`
2. Read the pairs at 0.6 and above. For each, decide: real duplicate (redesign one), deliberate
   echo (a later variant that says so in `notes`), or false alarm (tags too coarse; refine tags).
3. Propose a fix per real duplicate (new verb, new counterplay, new silhouette), not a recolour.
4. Repetition is also in placement: `check_db.py --against-registry` warns about kinds put in slots
   their behaviour can't use (tools/make_rooms.py FLYERS), winged bodies that walk, and kinds placed
   3 times or fewer. Read the area templates in tools/make_rooms.py too: identical enemy positions
   across regions feel like the same room. Report these as fixes for palimoria-worldbuilding.
