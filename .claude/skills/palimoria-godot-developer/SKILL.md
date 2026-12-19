---
name: palimoria-godot-developer
description: Building PALIMORIA in Godot 4.5 with GDScript — scenes and nodes, the PALIMPSEST code, player physics, enemies and bosses, rooms, saving, audio, input and touch, performance on Android/iOS, exports and the GitHub Actions build. Use it for any code change, bug fix, new system, crash, "it doesn't work on my phone", APK/install problem or CI failure in PALIMORIA, even if the owner only says برمج, صلح, خطأ, ما يشتغل, or جليتش. Always analyse the existing code first and finish with palimoria-quality-review.
---

# PALIMORIA Godot developer

## Start by reading, not writing
1. Read Docs/Reference/tech.md (architecture, generators, CI, known pitfalls) and the scripts the
   change touches. `references/patterns.md` here has the house patterns.
2. Find who else uses what you change: `grep -rn "<name>" Scripts Systems Tests`.
3. If the change touches design (numbers, abilities, UI), check the matching skill first
   (items-abilities, ui-ux, worldbuilding).

## Building
- Typed GDScript. `:=` only where the right side has a known type; type loop variables over literal
  arrays (`for side: float in [-1.0, 1.0]`).
- Signals through EventBus for cross-system events; state in GameState (saved) or SettingsManager.
- Generated data is edited in its generator (tools/make_rooms.py → RoomData.gd).
- Every on-screen string through Lang.t; no hint text in play.
- Mobile performance: draw with `_draw` + queue_redraw only where something moves; no per-frame
  allocations in hot loops; textures at their in-game size.
- Polygons must be simple (no self-intersection, no repeated points).

## Proving it works
1. Local: `python3 tools/gd_lint.py`, and when rooms changed, make_rooms + check_reach + check_climbs.
2. Add or extend a test: Tests/SmokeTest.gd (enters every room) and Tests/Screenshots.gd (visual
   proof). For timing-sensitive features, script inputs with Input.action_press/release.
3. Commit and push to main; poll `gh run list` / `gh run view <id> --log` and look for
   `SCRIPT ERROR`, `Parse Error`, `SMOKE RESULT: DONE`, `triangulation failed`.
4. Fetch screenshots: `git fetch origin screenshots` into a separate clone and look at them.
5. Then run palimoria-quality-review on the change.

## Reporting to the owner
In Iraqi Arabic, no English words: what was wrong, what changed, how it was tested, the APK link
(https://github.com/mahdemuhamd7-netizen/the-unwritten-world/releases/latest/download/TheUnwrittenWorld.apk).
