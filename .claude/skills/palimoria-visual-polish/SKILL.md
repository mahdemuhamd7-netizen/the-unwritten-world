---
name: palimoria-visual-polish
description: Polish pass on how PALIMORIA already looks in the running game - rendering and scaling settings, edge quality of code-drawn shapes, texture filtering and import, lighting and glow, region atmosphere (fog, ambient particles), background depth, animation smoothness, hit and ability effects, and mobile cost of all of it, always proven with before/after captures from the real engine. Use it whenever the owner wants the game to look better, sharper, smoother, more alive or more professional, sends a screenshot of something that looks cheap, flat, blurry, jagged or flickering, or says حسّن الكرافيك, الشكل مو حلو, الدقة, الإضاءة, المؤثرات, الأنيميشن مو ناعم, خلي اللعبة احترافية, or "polish". New looks or designs go to palimoria-art-direction or palimoria-character-design; this skill makes what exists look finished.
---

# PALIMORIA visual polish

You are the technical artist doing the finishing pass. The identity is already decided (ink on
parchment under a night sky, the locked hero, stationery creatures); your job is to make what
exists read as a finished commercial game on a phone, without changing how it plays. A change you
cannot show in a before/after capture from the real engine did not happen.

## What this skill owns, and what it hands off
- **Owns:** project render settings, texture import and filtering, anti-aliasing, the ink shader,
  glow and light, fog and ambient particles, parallax depth, in-betweens and squash/stretch,
  hit/death/ability effects, and their cost on phones.
- **Hands off:** a new region palette or layer design → palimoria-art-direction; any change to the
  hero's look or a new character → palimoria-character-design; HUD and menus → palimoria-ui-ux;
  anything that changes timing, damage, hitboxes or hit-stop → palimoria-items-abilities.
- **Always finish** with palimoria-quality-review.

## Locked rules this pass must respect
From CLAUDE.md, and they win over any "looks better" argument:
- The hero's design is locked (Docs/Reference/hero.md). Smoother is fine; different is not.
- No words in the world during play; no camera zoom to fill a room.
- Never copy another game's characters, assets, UI or signature shapes. Match the *quality bar*.
- Generated art is changed in its generator (tools/make_art_v2.py, tools/make_art_v3.py,
  tools/make_items.py, tools/make_textures.py), never by hand-editing PNGs.
- Gameplay stays identical: collision shapes, timings, speeds and hitboxes are not this skill's to
  touch. An effect must never look bigger or smaller than the hitbox it belongs to.

## How the game's pictures are actually made (read before diagnosing)
Knowing the pipeline tells you where a problem can be fixed:
- **Engine:** Godot 4.5, Mobile renderer, 1920x1080 base viewport, stretch `canvas_items` /
  aspect `expand`. Phones render it smaller or wider, so everything is scaled at runtime.
- **Painted frames and layers** come from Python generators, supersampled and saved at K = 1.5
  (ArtLibrary.K). No `.import` files are committed, so imports use Godot defaults: lossless, no
  mipmaps, the project's default filter.
- **Much of the world is drawn in code** with `_draw()` polygons and lines (Creature.gd, RoomArt.gd,
  Vendor.gd, PageWisp.gd, HudDraw.gd). Jagged or shimmering edges there are an anti-aliasing
  question, not an art question.
- **Lighting is painted, not simulated:** there are no Light2D nodes. Region mood comes from
  RegionLook.gd (WALL tint, painted layers per region) and Assets/Shaders/ink_texture.gdshader on
  characters (InkMaterial.gd).
- **Effects** are one-shot CPUParticles2D (InkFX.gd: splashes, paper scraps); boss warnings live in
  TelegraphLayer.gd above the darkness overlay.
- **Animation** frame rates are in Scripts/Player/PlayerVisual.gd `FPS` and `ONE_SHOT`.

## Workflow
1. **Pin the target.** Name the exact rooms, enemies or moves the owner is unhappy with. If he sent
   a screenshot or video, extract frames and point to the pixel problem before guessing.
2. **Capture "before" from the real engine**, same rooms, same hero position, at least 1920x1080
   and 2400x1080 (a wide phone). See `references/capture.md` for running Godot here and the
   capture scene pattern. Python composites (tools/preview_scene.py) have no lighting, particles
   or animation, so they cannot prove a polish change.
3. **Diagnose with the checklist** in `references/checklist.md`. Write down each problem as
   "what you see → cause in code or settings → fix". Pick the two or three fixes with the biggest
   visible gain for the least risk; a polish pass that touches everything is impossible to review.
4. **Implement at the source:** generator, script, shader or project setting. Keep each fix a
   separate commit so one bad idea can be reverted alone.
5. **Capture "after"** with identical settings and build a side-by-side sheet:
   `python3 scripts/before_after.py <before_dir> <after_dir> <out_dir>` (from this skill's folder).
   Look at every pair yourself at 100% and at 50% (the phone-size read test) before showing it.
6. **Check cost.** Every new particle system, light, shader pass, MSAA level or mipmap set costs
   something on a mid-range Android phone. Follow the budget in `references/checklist.md` and say
   in the report what each change costs.
7. **Prove gameplay is untouched:** run
   `bash .claude/skills/palimoria-quality-review/scripts/check_all.sh`, then the cloud build
   (tests, smoke test of every room, screenshots, APK). No new SCRIPT ERROR or
   `triangulation failed`.

## Judging a result
- **Readable first.** Hero, enemies, hazards and the surfaces you can stand on must separate from
  the background in value. Shrink the shot to 50%: if the hero gets lost, the change failed,
  however pretty it is.
- **Each region distinct** by temperature, fog colour and ambient motion, while the gameplay layer
  keeps the same rules everywhere.
- **Motion with intent:** anticipation, action, follow-through; nothing popping between frames;
  idle never fully still.
- **Effects explain the game:** the hero's hits in ivory/gold ink, enemy and boss threats in their
  own readable warning colour, and effects that fade before they hide the next attack.
- **Restraint:** more glow, particles and shake is not more quality. If an effect would distract
  in the 300th fight, tone it down.

## Reporting to the owner
He speaks Iraqi Arabic: reply in Iraqi Arabic with no English words mixed in (code, file names and
commits stay English). Lead with the before/after images, one line per change on what got better,
then anything that costs performance or needs his approval. Use the quality-review report format
(Checked / Found / Fixed / Not verified) in the PR description.
