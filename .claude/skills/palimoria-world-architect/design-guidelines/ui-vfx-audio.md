# Interface, effects, animation and sound (as design vision)

## Interface
Phone first, landscape, one thumb each side. Gilded Arabic manuscript illumination (decision log):
eight-point star rosettes, lapis and indigo with gold and ivory, interlaced borders, astrolabe rings,
built around the official logo's arch. Health is ink heads shaped like the hero's head; currency is
golden ink drops; no words in play. Kit and touch layout: Docs/Reference/ui.md and palimoria-ui-ux.
A new screen names: what it shows, what each tap does, how it opens and closes, both languages, and
how it fits 16:9, 20:9 and 4:3.

## Visual effects
Effects are ink behaving: splashes, drips, strokes, sparks of gold where blade meets blade or stone,
pages scattering. They must say something (hit landed, parry, link written, gate open) and never hide
the hero or a telegraph. Glow only for living ink, lanterns and seams (ART_BIBLE.md). Specify colour
role, lifetime, size against the hero, and the event that fires it.

## Animation
Anticipation → action → follow-through; secondary motion on cloth, scarves, threads and pages.
Enemies telegraph with a stop, a shiver and an eye flare before acting. Bosses get a readable windup
per attack. Target smooth play up to 120 fps on the owner's phone, so prefer more in-between frames
and code-driven secondary motion over heavier textures. Write frame counts and fps in the design.

## Sound and music
Instruments shared across the game: oud, qanun, frame drum, and the scratch of a quill. Each region
has its own maqam (city Hijaz, archive Kurd, press Nahawand on D, garden Bayati, tower Saba, first
draft Rast; check WORLD_PLAN.md and lead-press.md, and pick unused maqamat for new regions). Sound
effects are tactile and high quality: footsteps per surface material, impacts, hits, paper and ink.
A soundscape design names: the maqam and tempo, the ambient bed (drips, wind through pages, press
rhythm), three signature sounds of the region, and how the boss music changes by phase.
