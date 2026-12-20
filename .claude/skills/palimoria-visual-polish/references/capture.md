# Capturing before/after from the real engine

## Running Godot here
- If `godot` is on PATH, use it. Otherwise download the official Godot 4.5 stable Linux build
  from godotengine.org or the godotengine/godot GitHub releases, unzip it into its own folder and
  use that binary. Import once: `godot --headless --import --path .`.
- Screenshots need a real renderer, not `--headless`: run under a virtual display,
  `xvfb-run -s "-screen 0 2400x1200x24" godot --path . res://Tests/Screenshots.tscn -- out=<dir> size=2400x1080`.
  The desktop GL fallback may differ from a phone's Vulkan Mobile renderer in lighting or blend
  details; say so in the report when a change depends on that.
- If Godot can't run here, push to a branch and use the CI screenshots (the `screenshots` branch
  is updated on pushes to main; for a PR, add a capture step or ask before merging).

## A capture scene for a polish target
Tests/Screenshots.gd covers the standard shots. For a focused pass, add a small scene that:
1. instantiates Scenes/Main.tscn, starts a new game (`_new_game`),
2. for each target room calls `enter_room(room_id, hero_position)` and waits ~60-70 frames so
   particles and animation settle,
3. saves `get_viewport().get_texture().get_image()` after `RenderingServer.frame_post_draw`,
4. optionally triggers the move being polished (a swing, a hurt) and grabs a frame a few ticks in.
Use the same scene, rooms, positions and window size for before and after. Run it on the old
commit (git worktree or stash) for "before".

## Side-by-side sheet
`python3 scripts/before_after.py <before_dir> <after_dir> <out_dir> [--half]` pairs PNGs by file
name, labels them Before / After, and writes one JPG per pair plus `index.jpg` with all pairs.
`--half` also writes the 50% read test. Put sheets the owner should see under
/mnt/project-files/palimoria-work/before-after/ and attach them to the reply.
