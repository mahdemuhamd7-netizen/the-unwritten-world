# PALIMORIA · باليموريا

Hand-drawn 2D Metroidvania for Android/iOS, Godot 4.5 GDScript, landscape, touch first.
A Writer wrote a city and left it unfinished; what was erased sank and drowned. Midad, born from the
last drop of ink in the Writer's pen, rewrites the *relations between surfaces* (the PALIMPSEST system)
to cross a world that was never finished. Target: ~60 hours to full completion, 20 regions in one
connected world, 2 GB+ of high-resolution content on the phone.

The owner speaks Iraqi Arabic. Reply to him in Iraqi Arabic with no English words mixed in; code,
comments, commit messages and these instruction files stay in English.

## Decisions that need the owner's approval before they change
- The hero's identity (Docs/Reference/hero.md): dark round ink head with one hooked tip, one glowing
  eye, no mouth/horns/mask; ivory tattered cloak with gold thread; saffron scarf; quill-blade sword
  that lives in a scabbard at the back hip and is drawn only to strike.
- The name PALIMORIA (باليموريا); package id `com.deeteam.unwrittenworld` and the download file name
  `TheUnwrittenWorld.apk` stay as they are so links and updates keep working.
- No words on screen during play: no room titles, puzzle names, hints or narration. Teaching is
  wordless (LinkGuide). Allowed text: menus, shop, item names, boss name card, intro narration.
- Never copy Hollow Knight / Silksong characters, assets or UI. Their *qualities* are the bar.
- Health is shown as ink heads shaped like the hero's head; currency is golden ink drops.
- The camera never zooms in to fill a room.

## Where things are
| Need | Read |
|---|---|
| Story, regions, characters, bosses | Docs/Reference/world.md |
| The hero (locked design, frames, pose parameters) | Docs/Reference/hero.md |
| PALIMPSEST relations and rules | Docs/Reference/palimpsest.md |
| Items, abilities, currency, balance | Docs/Reference/items-abilities.md |
| Interface kit, touch layout, languages | Docs/Reference/ui.md |
| Code architecture, pipelines, CI | Docs/Reference/tech.md |
| Visual identity per region | Docs/ArtDirection/ART_BIBLE.md, Docs/Reference/world.md |
| Everything designed so far, duplicates, open contradictions | Docs/Design/README.md |

## Skills, agents and commands (.claude/)
Load only the skills a task needs:
- Invent or review anything (region, map, boss, enemy, ability, weapon, item, quest, system), check
  the world's consistency or look for duplicates → `palimoria-world-architect` first (design
  database in Docs/Design), then the specialist skill below
- Design a region / story / boss → `palimoria-worldbuilding` + `palimoria-art-direction`
- New ability, weapon or item → `palimoria-items-abilities` + `palimoria-godot-developer`
- Interface or HUD → `palimoria-ui-ux` + `palimoria-art-direction`
- Hero art or animation → `palimoria-character-design`
- Make what exists look finished (sharpness, light, atmosphere, effects, smooth animation) →
  `palimoria-visual-polish` + `palimoria-quality-review`
- Any code change → read the code first, then `palimoria-godot-developer`, then `palimoria-quality-review`
- Cross-cutting or contradictory decisions → `palimoria-game-director`
Commands: `/palimoria-design`, `/palimoria-build`, `/palimoria-review`, `/palimoria-world`,
`/palimoria-ui`, `/palimoria-test`. Agents: art-director, game-designer, godot-developer, qa-tester.

## Working rules
- Never claim a test passed unless it ran. The checks: `python3 tools/make_rooms.py`,
  `python3 tools/check_reach.py`, `python3 tools/check_climbs.py`, `python3 tools/gd_lint.py`,
  then the cloud build (GitHub Actions) for import, PALIMPSEST tests, the all-rooms smoke test,
  screenshots and the APK. Look at the screenshots before saying something looks right.
- Every push to `main` rebuilds the APK and replaces the single `demo` release.
- Generated files are edited through their generators: rooms in tools/make_rooms.py, hero and moth
  frames in tools/make_art_v2.py + tools/make_art_v3.py, music in tools/make_audio*.py.
- Commit messages: what changed and why; end with the Co-Authored-By line.
