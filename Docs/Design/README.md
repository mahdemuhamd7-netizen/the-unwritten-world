# PALIMORIA design database

The design memory of the game, kept by the `palimoria-world-architect` skill
(.claude/skills/palimoria-world-architect). Read before inventing anything; update with every design.

| Path | What | Edited by |
|---|---|---|
| db/*.yaml | Curated designs: regions (32 slots), characters, enemy families, bosses, relations and abilities, weapons and tools, items, quests, secrets, lore, systems | hand, through the skill |
| registry.generated.json | What the code and room data contain (rooms per region, creature kinds, items, boss scripts, dialogue keys, world.md table) | `scripts/build_registry.py` only |
| overlaps.md | Pairs of designs that do the same thing in the same shape | `scripts/find_similar.py --scan` only |
| conflicts.md | Contradictions between documents, waiting for the owner | hand |

Design decisions the owner made are logged in
.claude/skills/palimoria-game-director/references/decisions.md (one log for the whole project);
entries here point to it with `owner_said` or `source`.

Commands (from the repository root):
```
python3 .claude/skills/palimoria-world-architect/scripts/build_registry.py
python3 .claude/skills/palimoria-world-architect/scripts/check_db.py --against-registry
python3 .claude/skills/palimoria-world-architect/scripts/find_similar.py candidate.yaml
python3 .claude/skills/palimoria-world-architect/scripts/find_similar.py --scan --out Docs/Design/overlaps.md
```
Statuses: built (in the game) · skeleton (rooms and enemies built, ability and boss not yet) ·
approved (owner said yes, not built) · proposed (waiting for the owner) · requested (owner asked for
it, not designed) · retired (rejected or replaced; kept so it is not proposed again).
