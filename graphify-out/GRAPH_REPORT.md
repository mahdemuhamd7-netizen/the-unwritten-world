# GRAPH_REPORT: THE UNWRITTEN WORLD

134 nodes, 443 edges (242 EXTRACTED, 201 INFERRED), 9 communities.

## God nodes (most connected)

- **PlayerController** (script, 32 links) : مِداد: walk, one jump, quill strikes and PALIMPSEST transit. No other movement ability exists.
- **RoomData** (script, 31 links)
- **BossController** (script, 30 links) : الخطّاط الأعمى — the first boss (GDD section 8). This node only wires the nine boss systems
- **Room** (script, 30 links) : Builds a playable room from RoomData (generated from tools/make_rooms.py). All units in tiles.
- **HUD** (script, 29 links) : Health, ink, current relation, reading meter, boss bar, messages, hints and the pause menu.
- **WorldPhysics** (script, 27 links) : World-wide physical constants (GDD section 5). Pixels at 1080p reference, 1 tile = 96 px.
- **SeamManager** (script, 26 links) : PALIMPSEST runtime: registry of seams, the relation graph, ink, writing/scraping and transit queries.
- **Main** (script, 25 links) : Flow: title menu -> one connected world. Every room has openings in its side walls; walking out
- **AudioManager** (script, 24 links) : Sound effects load from res://Audio/sfx/<name>.wav and music from res://Audio/music/<name>.ogg
- **MarginMoth** (script, 23 links) : عُثّ الهامش (GDD section 9): eats relations, curls and rolls at the player,
- **ItemPickup** (script, 21 links) : A collectible waiting in the world. Idle: floats, its frames shimmer, a halo pulses and motes rise
- **EventBus** (script, 19 links) : Global signal hub. Systems announce events here instead of calling each other directly.

## Communities

### 0. World map (rooms and their openings) (30 nodes)
ItemPickup, Lectern, RoomData, SmokeTest, room:archive_gate, room:archive_spire, room:archive_stacks, room:boss_calligrapher, room:echo_tower, room:enemies, room:first_line_gallery, room:index_hall, room:ink_pools, room:inverted_reading, room:movement, room:page_storm, room:paper_chimney, room:puzzle_1, room:puzzle_2, room:puzzle_3, room:puzzle_4, room:puzzle_5, signal:lectern_near, signal:lectern_rested, tool:check_climbs.py, tool:check_reach.py, tool:make_rooms.py, tool:preview_scene.py, tool:render_rooms.py, tool:render_world.py

### 1. Interface (20 nodes)
BossRewardSystem, GameState, HUD, HudDraw, ItemCatalog, Lang, Main, MobileInputManager, RoomMenu, SaveSystem, Screenshots, SettingsManager, TouchControls, UIStyle, WorldMap, doc:Docs/PROJECT_MAP.md, signal:boss_defeated, signal:coins_changed, signal:item_collected, signal:message

### 2. PALIMPSEST surface relations (19 nodes)
BossArenaController, Inkwell, LinkLayer, PlayerAbilities, SeamGraph, SeamLink, SeamManager, SeamNode2D, SurfaceResolver, TestRunner, doc:README.md, signal:entity_transited, signal:ink_changed, signal:link_rejected, signal:link_removed, signal:link_written, signal:reading_changed, signal:relation_type_changed, tool:palimpsest_sim.py

### 3. World building (19 nodes)
ArtLibrary, AudioManager, BackgroundPages, Brittle, Door, FallingShelf, PuzzleManager, Room, RoomArt, Switch, Turret, Vendor, WorldObjects, art:FX, signal:brittle_broken, signal:door_opened, signal:enemies_cleared, signal:room_completed, signal:vendor_near

### 4. Combat (16 nodes)
CameraController, CombatSystem, HealthComponent, Hurtbox2D, InkCoin, MarginMoth, PageWisp, PlayerController, PlayerTuning, PlayerVisual, Projectile2D, SeamTraveler2D, WorldPhysics, signal:player_died, signal:player_health_changed, signal:player_landed

### 5. Boss fight (13 nodes)
BossAnimationManager, BossAttack, BossAttackManager, BossAudioManager, BossController, BossHealthSystem, BossPhaseManager, BossStateMachine, EventBus, TelegraphLayer, signal:boss_health_changed, signal:boss_phase_changed, signal:player_footstep

### 6. Art pipeline (10 nodes)
IntroScene, art:Bosses, art:Characters, art:Enemies, art:Environment, art:Items, art:UI, tool:make_art_v2.py, tool:make_art_v3.py, tool:make_items.py

### 7. Art and data generators (tools) (6 nodes)
Audio, tool:make_audio.py, tool:make_music_regions.py, tool:make_sfx_v2.py, tool:make_trailer.py, tool:project_graph.py

### 8. Art and data generators (tools) (1 nodes)
tool:check_so_align.py

## Bridges (nodes that join communities)

- RoomData: betweenness 0.174
- AudioManager: betweenness 0.135
- Main: betweenness 0.122
- HUD: betweenness 0.119
- Room: betweenness 0.118
- BossController: betweenness 0.102
- PlayerController: betweenness 0.101
- ItemPickup: betweenness 0.090

## Signals

- `boss_defeated`: emitted by BossRewardSystem; heard by HUD, Main
- `boss_health_changed`: emitted by BossHealthSystem; heard by HUD
- `boss_phase_changed`: emitted by BossPhaseManager; heard by nobody
- `brittle_broken`: emitted by Brittle; heard by nobody
- `coins_changed`: emitted by GameState; heard by HUD
- `door_opened`: emitted by Door; heard by nobody
- `enemies_cleared`: emitted by PuzzleManager; heard by nobody
- `entity_transited`: emitted by SeamManager; heard by BossController
- `ink_changed`: emitted by SeamManager; heard by HUD
- `item_collected`: emitted by BossRewardSystem, ItemPickup; heard by HUD
- `lectern_near`: emitted by Lectern; heard by HUD
- `lectern_rested`: emitted by Lectern; heard by Main
- `link_rejected`: emitted by SeamManager; heard by HUD
- `link_removed`: emitted by SeamManager; heard by MarginMoth
- `link_written`: emitted by SeamManager; heard by nobody
- `message`: emitted by BossController, BossRewardSystem, Main; heard by HUD
- `player_died`: emitted by PlayerController; heard by Main, PlayerVisual
- `player_footstep`: emitted by PlayerController; heard by BossController
- `player_health_changed`: emitted by PlayerController; heard by HUD
- `player_landed`: emitted by PlayerController; heard by BossController, PlayerVisual
- `reading_changed`: emitted by PlayerAbilities; heard by HUD
- `relation_type_changed`: emitted by SeamManager; heard by HUD
- `room_completed`: emitted by PuzzleManager; heard by Main, Room
- `vendor_near`: emitted by Vendor; heard by HUD

## Audit

- Signals nobody listens to: boss_phase_changed, brittle_broken, door_opened, enemies_cleared, link_written
- Short dependency cycles between scripts: 10
  - Main -> RoomMenu -> Lang -> Main
  - Main -> WorldMap -> Lang -> Main
  - Main -> TouchControls -> Lang -> Main
  - Main -> Lang -> Main
  - Main -> IntroScene -> Lang -> Main
  - Main -> HUD -> Lang -> Main
  - TelegraphLayer -> BossController -> BossAnimationManager -> TelegraphLayer
  - Room -> BossArenaController -> Room
  - Room -> BossController -> BossArenaController -> Room
  - Inkwell -> BossArenaController -> Inkwell
- Unconnected nodes: tool:check_so_align.py
