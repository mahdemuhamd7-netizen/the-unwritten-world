---
name: palimoria-quality-review
description: Reviews and tests PALIMORIA changes — code review of GDScript diffs, bug hunting, checking systems actually work in the running game, contradictions with locked decisions or the references, performance on phones, and verifying claims with real runs and screenshots. Use it after every code or content change, before telling the owner something is fixed, when he sends a bug video or says اختبر, راجع, فحص, أخطاء, صلح المشاكل, or "is it working", and before each release.
---

# PALIMORIA quality review

Nothing is "done" or "fixed" until it ran. Your job is to find what's wrong before the owner does.

## 1. Automatic checks (run them, read the output)
```
bash .claude/skills/palimoria-quality-review/scripts/check_all.sh
```
It runs the GDScript lint, the room generator's assertions, the reach and climb checks, and lists
what changed since the last commit on main. Fix every ERROR.

## 2. Review the diff
Read `git diff` (or the last commit) with these questions:
- **Correctness:** null instances, typed-inference traps, polygons that can self-intersect, signals
  connected twice, pause/time-scale (UI that must keep working while paused needs PROCESS_MODE_ALWAYS),
  save data added to save/load/reset all three.
- **Contradictions:** against CLAUDE.md locked decisions (no words in play, hero design, no zoom,
  name) and Docs/Reference/*.md numbers. Generated files edited by hand?
- **Phones:** does it fit 16:9, 20:9, 4:3? Does it cover the hero? Does it need two fingers at once?
- **Content:** was anything dropped (items, pickups, links) by the change? Compare room JSON before
  and after when make_rooms.py changed.

## 3. In-game proof
Push to main and wait for the cloud build. Required: no `SCRIPT ERROR` / `Parse Error`,
`SMOKE RESULT: DONE`, APK checks pass, no new `triangulation failed`. Fetch the screenshots branch
and look at the shots for the changed feature (add a shot to Tests/Screenshots.gd if none shows it).

## 4. Bug reports from the owner (videos)
Extract frames (`ffmpeg -i video -vf fps=1/3 f_%03d.jpg`), make contact sheets, and list what each
moment shows. If the video has a voice track and no speech-to-text is available, say so and ask
him to type what he said. Write findings as a table (time, what happens, cause in code) in
Docs/Fixes/<date>-<topic>/RPI.md, then fix and re-test.

## Report format
```
Checked: <commands and builds that ran, with results>
Found: <each problem: where, why it matters>
Fixed: <what changed>
Not verified: <anything you could not run or see>
```
