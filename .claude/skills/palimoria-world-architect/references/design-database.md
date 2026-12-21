# The design database (Docs/Design)

The database is the game's design memory: every region, character, creature, boss, ability, weapon,
tool, item, quest, secret, piece of lore and system that exists or has been proposed. It is how the
next session knows what was already invented, and how duplicates are caught.

## Files
| File | Holds |
|---|---|
| Docs/Design/db/regions.yaml | the 32 region slots (20 designed, 12 requested) |
| Docs/Design/db/characters.yaml | hero, NPCs, named figures of the story |
| Docs/Design/db/enemies.yaml | enemy families per region (individual kinds come from the registry) |
| Docs/Design/db/bosses.yaml | bosses and mini-bosses |
| Docs/Design/db/abilities.yaml | relations and movement or combat abilities |
| Docs/Design/db/weapons-tools.yaml | the sword and the belt tools |
| Docs/Design/db/items.yaml | collectibles, upgrades, keys, currency |
| Docs/Design/db/quests.yaml | side stories, quests, events |
| Docs/Design/db/secrets.yaml | hidden rooms, secret routes, hidden lines |
| Docs/Design/db/lore.yaml | story beats, history, endings |
| Docs/Design/db/systems.yaml | gameplay systems (death, economy, loadout, save, map, modes) |
| Docs/Design/registry.generated.json | generated from code and room data; never edit by hand |
| Docs/Design/overlaps.md | output of the last `find_similar.py --scan` |
| Docs/Design/conflicts.md | contradictions waiting for the owner |

## Entry schema
Every file is a YAML list of entries. Required fields:

```yaml
- id: blind_calligrapher          # snake_case, unique across the whole database
  kind: boss                      # region | character | enemy_family | boss | relation | ability |
                                  # weapon | tool | item | quest | secret | lore | system |
                                  # puzzle | event | set_piece | ui_screen
  name: {en: The Blind Calligrapher, ar: الخطّاط الأعمى}
  region: city                    # a region id from regions.yaml, or "any"
  status: built                   # built | skeleton | approved | proposed | requested | retired
  summary: Towering hooded scribe who hunts by the sound of footsteps.
  verbs: [hunt_by_sound, slam, ink_projectile]   # what it DOES or lets the player do (function)
  shape: [hooded, hunched, tall, long_arms]      # silhouette words
  material: [ink, reed_pen, cloth]               # what it is made of
  story: [blindness, authorship]                 # themes it carries
  source: [Docs/Reference/world.md, Scripts/Bosses/BossController.gd]
```

Optional fields used by some kinds:
- region: `order` (1–32), `mood`, `temperature` (cold | warm | neutral), `teaches`, `traversal`,
  `enemy_family`, `boss`, `maqam`, `palette`, `hub` (true for hubs), `connects` (region ids).
- boss: `phases` (list of one-line phase ideas), `arena`, `counterplay`, `reward`, `telegraphs`.
- enemy_family: `kinds` (creature kind ids in Scripts/Enemies/Creature.gd), `role` in the region.
- ability / weapon / tool / item: `gate` (what it opens), `combat`, `touch`, `read`, `numbers`.
- any: `links` (related ids), `notes`, `owner_said` (the owner's words with a date), `proposed_on`.

Unknown fields are allowed; `check_db.py` only enforces the required ones and the references.

## Tags
Tags live in `references/tags.yaml` (verbs, shape, material, story). Prefer an existing tag so the
similarity check can see that two designs share a function; add a new tag to that file when nothing
fits, with a short comment. Tag what the thing *does and looks like*, not its colour or size:
"red" and "big" are not tags, because a red or big copy is the same design.

## Ids
- Regions: the short slug used in room data (`city`, `archive`, `press`, ... `draft`), and
  `region_21` ... `region_32` for empty slots until they are named.
- Creature kinds keep the code id (`stitch_spider`), even if the drawing changes.
- Everything else: English snake_case of its name.

## Keeping it true
- Add or change the entry in the same change as the design or the build.
- When something is built, set `status: built` and add the code file to `source`.
- When the owner rejects a proposal, keep the entry with `status: retired` and a `notes` line, so the
  same idea is not proposed again.
- Run `scripts/check_db.py` after every edit; it checks ids, references, required fields and tags.
- Run `scripts/build_registry.py` before a design session; it reads the code so the database can be
  compared with what really exists.
