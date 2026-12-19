# GRAPH_REPORT: THE UNWRITTEN WORLD

112 nodes, 357 edges (192 EXTRACTED, 165 INFERRED), 7 communities.

## God nodes (most connected)

- **BossController** (script, 29 links) : الخطّاط الأعمى — the first boss (GDD section 8). This node only wires the nine boss systems
- **PlayerController** (script, 29 links) : مِداد: walk, one jump, quill strikes and PALIMPSEST transit. No other movement ability exists.
- **Room** (script, 28 links) : Builds a playable room from RoomData (generated from tools/make_rooms.py). All units in tiles.
- **SeamManager** (script, 26 links) : PALIMPSEST runtime: registry of seams, the relation graph, ink, writing/scraping and transit queries.
- **WorldPhysics** (script, 25 links) : World-wide physical constants (GDD section 5). Pixels at 1080p reference, 1 tile = 96 px.
- **HUD** (script, 22 links) : Health, ink, current relation, reading meter, boss bar, messages, hints and the pause menu.
- **RoomData** (script, 22 links)
- **AudioManager** (script, 20 links) : Sound effects load from res://Audio/sfx/<name>.wav and music from res://Audio/music/<name>.ogg
- **MarginMoth** (script, 19 links) : عُثّ الهامش (GDD section 9): eats relations, curls and rolls at the player,
- **Main** (script, 19 links) : Flow: title menu -> one connected world. Every room has openings in its side walls; walking out
- **EventBus** (script, 18 links) : Global signal hub. Systems announce events here instead of calling each other directly.
- **ItemPickup** (script, 17 links) : A collectible waiting in the world. Idle: floats, its frames shimmer, a halo pulses and motes rise

## Communities

### 0. PALIMPSEST surface relations (22 nodes)
BossArenaController, BossRewardSystem, HUD, ItemCatalog, LinkLayer, PlayerAbilities, SeamGraph, SeamLink, SeamManager, SeamNode2D, SurfaceResolver, TestRunner, signal:boss_defeated, signal:ink_changed, signal:item_collected, signal:link_rejected, signal:link_removed, signal:link_written, signal:message, signal:reading_changed, signal:relation_type_changed, tool:palimpsest_sim.py

### 1. World map (rooms and their openings) (20 nodes)
ItemPickup, Lectern, RoomData, room:boss_calligrapher, room:echo_tower, room:enemies, room:first_line_gallery, room:movement, room:paper_chimney, room:puzzle_1, room:puzzle_2, room:puzzle_3, room:puzzle_4, room:puzzle_5, signal:lectern_rested, tool:check_climbs.py, tool:make_rooms.py, tool:preview_scene.py, tool:render_rooms.py, tool:render_world.py

### 2. Boss fight (18 nodes)
Audio, AudioManager, BossAnimationManager, BossAttack, BossAttackManager, BossAudioManager, BossController, BossPhaseManager, BossStateMachine, Inkwell, TelegraphLayer, Turret, signal:boss_phase_changed, signal:entity_transited, signal:player_footstep, tool:make_audio.py, tool:make_sfx_v2.py, tool:project_graph.py

### 3. Player (17 nodes)
BossHealthSystem, CameraController, CombatSystem, FallingShelf, HealthComponent, Hurtbox2D, MarginMoth, PlayerController, PlayerTuning, PlayerVisual, Projectile2D, SeamTraveler2D, WorldPhysics, signal:boss_health_changed, signal:player_died, signal:player_health_changed, signal:player_landed

### 4. World building (13 nodes)
BackgroundPages, Brittle, Door, EventBus, PuzzleManager, Room, Switch, WorldObjects, art:FX, signal:brittle_broken, signal:door_opened, signal:enemies_cleared, signal:room_completed

### 5. Art pipeline (13 nodes)
ArtLibrary, HudDraw, RoomArt, RoomMenu, art:Bosses, art:Characters, art:Enemies, art:Environment, art:Items, art:UI, tool:make_art_v2.py, tool:make_art_v3.py, tool:make_items.py

### 6. Interface (9 nodes)
GameState, Main, MobileInputManager, SaveSystem, SettingsManager, TouchControls, WorldMap, doc:Docs/PROJECT_MAP.md, doc:README.md

## Bridges (nodes that join communities)

- Room: betweenness 0.149
- RoomData: betweenness 0.145
- BossController: betweenness 0.123
- PlayerController: betweenness 0.117
- Main: betweenness 0.112
- AudioManager: betweenness 0.107
- SeamManager: betweenness 0.103
- HUD: betweenness 0.099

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
  - BossController -> BossAnimationManager -> TelegraphLayer -> BossController
  - BossController -> BossAnimationManager -> BossController
  - BossController -> BossArenaController -> BossController
  - BossController -> BossArenaController -> Room -> BossController
  - BossController -> BossAttackManager -> BossController
  - Inkwell -> BossArenaController -> Inkwell
  - BossArenaController -> Room -> BossArenaController
  - PlayerAbilities -> PlayerController -> PlayerAbilities
  - PlayerVisual -> PlayerController -> PlayerVisual
- Unconnected nodes: none
