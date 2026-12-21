# Visual polish checklist (Godot 4.5, Mobile renderer, phones)

Go through the sections that match the target. For each item: look at the capture, then decide.
Setting names are Godot 4.5 project settings unless a file is named.

## Contents
1. Resolution and scaling
2. Edges and anti-aliasing
3. Textures: filtering, import, memory
4. Lighting and glow
5. Atmosphere and depth
6. Animation
7. Effects
8. Mobile budget

## 1. Resolution and scaling
- Base viewport 1920x1080, stretch `canvas_items`, aspect `expand`: art is drawn for 1080p and
  shrunk on smaller screens. Check 1280x720 and 2400x1080 captures for blur, shimmer and empty
  bands at the sides.
- Painted assets are saved at K = 1.5 so they stay sharp when a phone's screen is denser than the
  base. Raising K makes files larger (this helps the 2 GB target, but loading time and memory grow
  with it); lowering it makes art soft. Change K in the generator, regenerate, then re-capture.
- Never upscale a small PNG with an image tool to "add resolution": regenerate it from its
  generator at a higher K, or redraw it.
- Camera smoothing with fractional positions can make painted art crawl. Test
  `rendering/2d/snap/snap_2d_transforms_to_pixel` only if crawling is visible; it can add stutter.
- `physics/common/physics_interpolation` makes motion smooth on 90/120 Hz phones. It is a visual
  change but touches every moving body: test the smoke run and the movement rooms carefully, and
  check the camera and teleports (SeamTraveler2D) for one-frame smears.

## 2. Edges and anti-aliasing
- Code-drawn polygons (`draw_polygon`, `draw_colored_polygon`) have hard aliased edges.
  Options, cheapest first: `antialiased = true` on `draw_polyline` / `draw_line` outlines around
  the shape (the ink outline then hides the hard fill edge); or
  `rendering/anti_aliasing/quality/msaa_2d` = 2x (smooths every polygon edge, costs fill rate on
  phones; measure). Do not use FXAA for 2D, it blurs the ink line.
- Polygons must not self-intersect or repeat a point (invisible shapes, `triangulation failed`).
- Hard rectangular silhouettes in the world (flat boxes, square gaps above openings) are a
  common "looks cheap" complaint here: replace them with the organic terrain edge or a drawn cap.

## 3. Textures: filtering, import, memory
- No `.import` files are committed, so every PNG imports with defaults (lossless, no mipmaps).
- Painted art shown smaller than its source shimmers when moving. Fix: enable mipmaps on import
  for backgrounds and large sprites and set `rendering/textures/canvas_textures/default_texture_filter`
  to Linear Mipmap, or set `texture_filter` per CanvasItem. Mipmaps add about a third more
  memory, so use them on what shimmers, not on everything.
- VRAM compression (ETC2/ASTC) saves memory but bands soft painted gradients; keep lossless for
  skies and fog, consider VRAM compression for big detailed layers only after comparing captures.
- If import settings are added, commit the `.import` files so CI and phones match.

## 4. Lighting and glow
- The world's light is painted. Keep it that way for the gameplay layer: Light2D on every tile
  costs a draw per light per item on the Mobile renderer.
- Lanterns, candles, the hero's eye, golden ink: an additive glow sprite (CanvasItemMaterial,
  blend mode Add) gives light for almost nothing. A few PointLight2D with a CanvasModulate can
  sell a special room (a boss arena), capped at a handful per screen.
- True bloom needs `rendering/viewport/hdr_2d` plus a WorldEnvironment glow: expensive on phones.
  Only with a settings toggle and a measured frame time.
- Keep one key-light direction per region in painted layers and on characters (rim light side).

## 5. Atmosphere and depth
- Depth reads from value: far layers low contrast and tinted toward the region's fog colour, near
  silhouettes darkest and sparse. Check with the 50% shrink test.
- Ambient particles per region, slow and few (drifting pages, ink dust, ash, bubbles, petals),
  placed behind the gameplay layer, so the world is never fully still. One CPUParticles2D per
  room, amount in the tens, local coords off so they don't follow the camera oddly.
- Region identity: RegionLook.gd WALL tint and layer folder; palettes in
  palimoria-art-direction's references/regions.md. A region that still only tints the city
  layers is a candidate for its own layers (art-direction decides the look).

## 6. Animation
- Jumps between frames: add in-betweens in the generator pose list and raise that animation's
  FPS in PlayerVisual.gd so the duration stays the same.
- Weight: a few frames of squash on landing and stretch on jump take-off can be a visual-only
  scale on the sprite node, never on the collision shape.
- Hit flash: a short white/ivory flash through a shader uniform reads better than modulate alone.
- Enemies and bosses: every attack has a readable wind-up; idle loops breathe; deaths end in ink
  and paper, not a pop.
- Environmental motion: foliage sway, hanging pages, water ink. Small, slow, out of phase.

## 7. Effects
- One-shot CPUParticles2D that free themselves (InkFX pattern). Prefer reusing InkFX helpers to
  new nodes.
- Colour code: the hero's ink ivory/gold, threats in the warning colour TelegraphLayer uses.
- Size matches the hitbox; lifetime short enough not to hide the next telegraph.
- Screen shake and hit-stop are feel, owned by items-abilities: suggest, don't change.

## 8. Mobile budget (mid-range Android)
- Hold 60 fps in the busiest room and the boss fights. Measure with the Godot monitors
  (`Performance.TIME_PROCESS`, draw calls, `RENDER_TOTAL_PRIMITIVES_IN_FRAME`, video memory) in a
  headless capture or a debug overlay, before and after.
- Particles on screen: a few hundred at most at once.
- Overdraw: stacked full-screen transparent layers are the usual frame killer on phones; merge
  layers that never move relative to each other.
- Shaders: one pass per character is fine; avoid per-tile shaders and screen-reading shaders.
