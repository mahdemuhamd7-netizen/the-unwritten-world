---
name: palimoria-character-design
description: The hero Midad and every other character of PALIMORIA — locked design, sprite sheets, animation frames, poses, weapon and scabbard, clothes, eye expressions, effects tied to the body (slash, parry spark, shadow), NPC and boss character design. Use it for any change to how a character looks or moves, extra frames, smoother animation, "the hero has no hands", weapon looks, or new characters, even when the owner only says الشخصية, انميشن, حركة, فريمات, السيف, or شكل البطل.
---

# PALIMORIA character design

The hero's identity is locked (Docs/Reference/hero.md, CLAUDE.md). Your job is to make him move
better and to design new characters that belong in the same world — without ever drifting the
approved design or borrowing another game's character.

## Before touching the hero
1. Read Docs/Reference/hero.md: locked parts, frames table, pose parameters, render command.
2. If a request would change a locked part (head shape, eye, cloak, scarf, weapon, scabbard,
   colours), ask the owner first and record the answer with palimoria-game-director.

## Making animation better (the usual request)
- **Add frames, not noise.** Each animation is a list of poses in tools/make_art_v3.py
  `make_midad_v3()`. Add in-betweens where the motion jumps; keep anticipation → action →
  follow-through; then set the fps in Scripts/Player/PlayerVisual.gd `FPS` so the duration stays right.
- **Secondary motion:** scarf tails (`flow`, `wave`), cloak hem (`wave_amp`), back arm against the
  stride (`stride`), head lag (`head_dy`).
- **Weapon logic:** sword sheathed unless the pose names `blade`; every attack opens with a `grip`
  frame (hand on the hilt). Never let the blade pass the canvas edge (check the contact sheet).
- **Render, then look:** render the frames (≈7 min, run in the background), build a contact sheet of
  the changed animations, look at it, then push and check the in-game screenshot.

Contact sheet snippet:
```python
from PIL import Image
names = ['idle_0', 'run_3', 'attack_0', 'attack_4']
ims = [Image.open(f'Assets/Art/Characters/Midad/{n}.png') for n in names]
w, h = ims[0].size
s = Image.new('RGBA', (w * len(ims), h), (70, 110, 130, 255))
for i, m in enumerate(ims): s.alpha_composite(m, (i * w, 0))
s.convert('RGB').save('/tmp/sheet.jpg')
```

## New characters (NPCs, enemies, bosses)
- Silhouette first: readable as a solid shape at 64 px tall; one or two exaggerated features.
- Built from the world's materials: ink, paper, thread, wax, type, glass — tied to their region.
- 3–5 flat colours, one hard shade, a rim light; ink outline like the hero.
- Code-drawn characters (Vendor.gd, PageWisp.gd) are fine for NPCs and small enemies; bosses get
  painted frames in make_art_v3.py.
- Write the design into Docs/Reference/world.md (characters section) with its region.

## Checklist before saying it's done
- [ ] Same canvas, feet anchor (176, 314) and light direction in every frame
- [ ] Contact sheet viewed; nothing clipped; arms and weapon read against the cloak
- [ ] fps table updated; ONE_SHOT list updated for non-looping animations
- [ ] CI screenshot of the animation in game viewed
