# GRAPH_REPORT: THE UNWRITTEN WORLD

127 nodes, 408 edges (229 EXTRACTED, 179 INFERRED), 8 communities.

## God nodes (most connected)

- **RoomData** (script, 31 links)
- **PlayerController** (script, 30 links) : مِداد: walk, one jump, quill strikes and PALIMPSEST transit. No other movement ability exists.
- **BossController** (script, 29 links) : الخطّاط الأعمى — the first boss (GDD section 8). This node only wires the nine boss systems
- **Room** (script, 29 links) : Builds a playable room from RoomData (generated from tools/make_rooms.py). All units in tiles.
- **WorldPhysics** (script, 26 links) : World-wide physical constants (GDD section 5). Pixels at 1080p reference, 1 tile = 96 px.
- **SeamManager** (script, 26 links) : PALIMPSEST runtime: registry of seams, the relation graph, ink, writing/scraping and transit queries.
- **MarginMoth** (script, 23 links) : عُثّ الهامش (GDD section 9): eats relations, curls and rolls at the player,
- **HUD** (script, 23 links) : Health, ink, current relation, reading meter, boss bar, messages, hints and the pause menu.
- **ItemPickup** (script, 22 links) : A collectible waiting in the world. Idle: floats, its frames shimmer, a halo pulses and motes rise
- **Main** (script, 22 links) : Flow: title menu -> one connected world. Every room has openings in its side walls; walking out
- **AudioManager** (script, 21 links) : Sound effects load from res://Audio/sfx/<name>.wav and music from res://Audio/music/<name>.ogg
- **EventBus** (script, 18 links) : Global signal hub. Systems announce events here instead of calling each other directly.

## Communities

### 0. Boss fight (31 nodes)
AudioManager, BossAnimationManager, BossArenaController, BossAttack, BossAttackManager, BossAudioManager, BossController, BossHealthSystem, BossPhaseManager, BossStateMachine, CameraController, CombatSystem, EventBus, FallingShelf, HealthComponent, Hurtbox2D, Inkwell, PageWisp, PlayerController, PlayerTuning, PlayerVisual, Projectile2D, TelegraphLayer, Turret, WorldPhysics, signal:boss_health_changed, signal:boss_phase_changed, signal:entity_transited, signal:player_died, signal:player_footstep, signal:player_landed

### 1. World map (rooms and their openings) (30 nodes)
ItemPickup, Lectern, MarginMoth, RoomData, room:archive_gate, room:archive_spire, room:archive_stacks, room:boss_calligrapher, room:echo_tower, room:enemies, room:first_line_gallery, room:index_hall, room:ink_pools, room:inverted_reading, room:movement, room:page_storm, room:paper_chimney, room:puzzle_1, room:puzzle_2, room:puzzle_3, room:puzzle_4, room:puzzle_5, signal:lectern_rested, signal:link_removed, tool:check_climbs.py, tool:check_reach.py, tool:make_rooms.py, tool:preview_scene.py, tool:render_rooms.py, tool:render_world.py

### 2. Interface (25 nodes)
BossRewardSystem, GameState, HUD, HudDraw, ItemCatalog, Main, MobileInputManager, RoomMenu, SaveSystem, Screenshots, SettingsManager, SmokeTest, TouchControls, UIStyle, WorldMap, art:UI, doc:Docs/PROJECT_MAP.md, doc:README.md, signal:boss_defeated, signal:ink_changed, signal:item_collected, signal:link_rejected, signal:player_health_changed, signal:reading_changed, signal:relation_type_changed

### 3. World building (15 nodes)
ArtLibrary, BackgroundPages, Brittle, Door, PuzzleManager, Room, RoomArt, Switch, WorldObjects, art:FX, signal:brittle_broken, signal:door_opened, signal:enemies_cleared, signal:message, signal:room_completed

### 4. PALIMPSEST surface relations (11 nodes)
LinkLayer, PlayerAbilities, SeamGraph, SeamLink, SeamManager, SeamNode2D, SeamTraveler2D, SurfaceResolver, TestRunner, signal:link_written, tool:palimpsest_sim.py

### 5. Art pipeline (8 nodes)
art:Bosses, art:Characters, art:Enemies, art:Environment, art:Items, tool:make_art_v2.py, tool:make_art_v3.py, tool:make_items.py

### 6. Art and data generators (tools) (6 nodes)
Audio, tool:make_audio.py, tool:make_music_regions.py, tool:make_sfx_v2.py, tool:make_trailer.py, tool:project_graph.py

### 7. Art and data generators (tools) (1 nodes)
tool:check_so_align.py

## Bridges (nodes that join communities)

- RoomData: betweenness 0.172
- Room: betweenness 0.133
- Main: betweenness 0.129
- AudioManager: betweenness 0.121
- ItemPickup: betweenness 0.108
- PlayerController: betweenness 0.105
- BossController: betweenness 0.103
- SeamManager: betweenness 0.091

## Signals

- `boss_defeated`: emitted by BossRewardSystem; heard by HUD, Main
- `boss_health_changed`: emitted by BossHealthSystem; heard by HUD
- `boss_phase_changed`: emitted by BossPhaseManager; heard by nobody
- `brittle_broken`: emitted by Brittle; heard by nobody
- `door_opened`: emitted by Door; heard by nobody
- `enemies_cleared`: emitted by PuzzleManager; heard by nobody
- `entity_transited`: emitted by SeamManager; heard by BossController
- `ink_changed`: emitted by SeamManager; heard by HUD
- `item_collected`: emitted by BossRewardSystem, ItemPickup; heard by HUD
- `lectern_rested`: emitted by Lectern; heard by Main
- `link_rejected`: emitted by SeamManager; heard by HUD
- `link_removed`: emitted by SeamManager; heard by MarginMoth
- `link_written`: emitted by SeamManager; heard by nobody
- `message`: emitted by BossArenaController, BossController, BossRewardSystem, Lectern, Main, MarginMoth, PlayerAbilities, PuzzleManager, Room; heard by HUD
- `player_died`: emitted by PlayerController; heard by Main, PlayerVisual
- `player_footstep`: emitted by PlayerController; heard by BossController
- `player_health_changed`: emitted by PlayerController; heard by HUD
- `player_landed`: emitted by PlayerController; heard by BossController, PlayerVisual
- `reading_changed`: emitted by PlayerAbilities; heard by HUD
- `relation_type_changed`: emitted by SeamManager; heard by HUD
- `room_completed`: emitted by PuzzleManager; heard by Main, Room

## Audit

- Signals nobody listens to: boss_phase_changed, brittle_broken, door_opened, enemies_cleared, link_written
- Short dependency cycles between scripts: 10
  - HudDraw -> HUD -> HudDraw
  - BossArenaController -> Inkwell -> BossArenaController
  - BossArenaController -> BossController -> BossArenaController
  - BossArenaController -> Room -> BossArenaController
  - BossArenaController -> Room -> BossController -> BossArenaController
  - BossAttackManager -> BossController -> BossAttackManager
  - TelegraphLayer -> BossController -> BossAnimationManager -> TelegraphLayer
  - BossAnimationManager -> BossController -> BossAnimationManager
  - PlayerAbilities -> PlayerController -> PlayerAbilities
  - PlayerVisual -> PlayerController -> PlayerVisual
- Unconnected nodes: tool:check_so_align.py
