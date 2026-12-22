extends Node
## Flow: title menu -> one connected world. Every room has openings in its side walls; walking out
## of one builds the neighbouring room and places the player in its matching opening, keeping their
## speed and height. Death returns you to the opening you last came through.

var room: Room
var player: PlayerController
var hud: HUD
var touch_layer: CanvasLayer
var touch: TouchControls
var menu_layer: CanvasLayer
var map_layer: CanvasLayer
var fade_layer: CanvasLayer
var fade: ColorRect
var current_id := ""
var entry_pos := Vector2.INF   ## where the player came into this room (death returns here)
var _busy := false
var _transit_lock := 0.0
var _entry_safe := false   ## becomes true once the player has stood on a floor in this room


func _ready() -> void:
	get_window().theme = UIStyle.theme()   # one indigo-and-gold look for every menu and panel
	EventBus.player_died.connect(_on_player_died)
	EventBus.room_completed.connect(_on_room_completed)
	EventBus.boss_defeated.connect(_on_boss_defeated)
	EventBus.rested.connect(func(pos: Vector2) -> void:
		entry_pos = pos
		_entry_safe = true
		GameState.visit(current_id, pos))
	fade_layer = CanvasLayer.new()
	fade_layer.layer = 40
	add_child(fade_layer)
	fade = ColorRect.new()
	fade.color = Color(0.02, 0.03, 0.07, 0.0)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(fade)
	show_menu()


func show_menu() -> void:
	_clear()
	menu_layer = CanvasLayer.new()
	add_child(menu_layer)
	var m := RoomMenu.new()
	m.continue_game.connect(func() -> void: enter_room(GameState.last_room, GameState.last_pos))
	m.new_game.connect(_new_game)
	menu_layer.add_child(m)
	AudioManager.play_music("city_of_margins")


## A new journey opens with the story (IntroScene), then the first room. Tests pass skip_intro.
func _new_game(skip_intro := false) -> void:
	GameState.reset_progress()
	if skip_intro:
		enter_room("movement")
		return
	_clear()
	var layer := CanvasLayer.new()
	layer.layer = 40
	add_child(layer)
	var intro := IntroScene.new()
	layer.add_child(intro)
	intro.finished.connect(func() -> void:
		layer.queue_free()
		enter_room("movement"))


## Builds [param room_id] and puts the player at [param pos] (room pixels; INF = the room's spawn
## point) moving at [param vel]. Rooms share one world grid, so a position just outside one room
## converts exactly into the neighbouring room.
func enter_room(room_id: String, pos := Vector2.INF, vel := Vector2.ZERO, seamless := false) -> void:
	_clear()
	var data := RoomData.get_room(room_id)
	if data.is_empty():
		push_error("Unknown room " + room_id)
		show_menu()
		return
	current_id = room_id
	GameState.current_room_id = room_id
	var waiting: bool = data.has("boss") and not GameState.bosses_defeated.has("boss_" + String(data["boss"]["type"]))
	if waiting and data["boss"]["type"] != "blind_calligrapher":
		AudioManager.stop_music(1.2)   # silence before he is met
	elif not waiting or not data.has("boss"):   # a boss brings his own music
		var theme: String = RegionLook.MUSIC.get(String(data.get("region", "city")), "city_of_margins")
		AudioManager.play_music(theme, true)
	room = Room.new()
	add_child(room)
	room.build(data)
	if GameState.lost_room == room_id and GameState.lost_coins > 0 and GameState.lost_pos != Vector2.INF:
		var shade := InkShade.new()
		shade.position = GameState.lost_pos
		room.add_child(shade)
	player = PlayerController.new()
	var half := PlayerController.HALF
	if pos == Vector2.INF:
		pos = room.spawn_position()
	pos.x = clampf(pos.x, half.x + 2.0, room.room_size.x - half.x - 2.0)
	pos.y = clampf(pos.y, half.y + 2.0, room.room_size.y - half.y - 2.0)
	player.position = pos
	player.reset_physics_interpolation()
	player.velocity = vel
	room.clear_way(pos)
	entry_pos = pos
	_entry_safe = false
	GameState.visit(room_id, pos)
	room.add_child(player)
	player.camera.setup_for_room(room.room_size, data.has("boss"))
	var rig := RenderRig.new()
	rig.region = String(data.get("region", "city"))
	rig.player = player
	rig.architecture = room.architecture
	room.add_child(rig)
	touch_layer = CanvasLayer.new()
	touch_layer.layer = 20
	add_child(touch_layer)
	touch = TouchControls.new()
	touch_layer.add_child(touch)
	hud = HUD.new()
	hud.main = self
	add_child(hud)
	hud.setup(data, player, touch)
	_transit_lock = 0.25
	_prepare_neighbours(data)
	if not seamless:   # walking from one place to the next is one connected world: no black flash
		fade.color.a = 1.0
		create_tween().tween_property(fade, "color:a", 0.0, 0.3)


## Kept for the pause menu: back to the opening you last came through.
func restart_room() -> void:
	enter_room(current_id, entry_pos)


func show_map() -> void:
	if map_layer != null or room == null:
		return
	if not GameState.has_map:   # sold by the cartographer
		EventBus.message.emit(Lang.t("no_map"), 1.5)
		return
	get_tree().paused = true
	map_layer = CanvasLayer.new()
	map_layer.layer = 30
	map_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(map_layer)
	var m := WorldMap.new()
	m.current_room = current_id
	m.player_pos = player.position if player != null else Vector2.ZERO
	m.closed.connect(_close_map)
	map_layer.add_child(m)


func _close_map() -> void:
	if map_layer != null:
		map_layer.queue_free()
		map_layer = null
	get_tree().paused = false


func _physics_process(delta: float) -> void:
	if room == null or player == null or _busy:
		return
	_transit_lock -= delta
	if not _entry_safe and player.is_on_floor():
		# the first floor you stand on becomes the return point (an opening in a floor or ceiling is not)
		_entry_safe = true
		entry_pos = player.position
		player.spawn_point = player.global_position
		GameState.visit(current_id, entry_pos)
	if _transit_lock > 0.0:
		return
	var p := player.position
	var side := ""
	if p.x > room.room_size.x + 4.0:
		side = "right"
	elif p.x < -4.0:
		side = "left"
	elif p.y < -4.0:
		side = "top"
	elif p.y > room.room_size.y + 4.0:
		side = "bottom"
	if side == "":
		return
	var l := room.link_at(side, p)
	if l.is_empty():
		return
	var target := RoomData.get_room(String(l["to"]))
	var wp: Array = target.get("world_pos", [0, 0])
	var new_pos := p + room.world_origin() - Vector2(float(wp[0]), float(wp[1])) * WorldPhysics.TILE
	var vel := player.velocity
	if side == "top":
		vel.y = minf(vel.y, -820.0)   # a little lift so you clear the hole and land beside it
	enter_room(String(l["to"]), new_pos, vel, true)


func _clear() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	if map_layer != null and is_instance_valid(map_layer):
		map_layer.queue_free()
	map_layer = null
	for n in [hud, touch_layer, menu_layer]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	if room != null and is_instance_valid(room):
		room.teardown()
		remove_child(room)
		room.queue_free()
	room = null
	player = null
	hud = null
	touch = null
	touch_layer = null
	menu_layer = null
	var none: Array[int] = []
	SeamManager.reset_room(1, none)
	for a in ["move_left", "move_right", "move_up", "move_down", "jump", "attack", "read", "cycle_type"]:
		Input.action_release(a)


func _on_player_died() -> void:
	if _busy:
		return
	_busy = true
	if player != null:
		# where he last stood safely, not inside the spikes or the pit that killed him
		var at := player.last_ground_pos if player.last_ground_pos != Vector2.INF else entry_pos
		GameState.drop_coins_at(current_id, at)
	await get_tree().create_timer(1.5, true, false, true).timeout
	_busy = false
	restart_room()


func _on_boss_defeated(_boss_id: String) -> void:
	GameState.add_coins(40)
	var arena := current_id   # he may have walked on before the timer ends
	await get_tree().create_timer(2.5, true, false, true).timeout
	_on_room_completed(arena)


func _on_room_completed(room_id: String) -> void:
	GameState.mark_room_completed(room_id)


## The regions one opening away start loading their painted backdrops in the background now, so
## walking on into them never stalls; backdrops of regions further off are let go.
func _prepare_neighbours(data: Dictionary) -> void:
	var keep: Array = [_backdrop_folder(String(data.get("region", "city")))]
	for l in data.get("links", []):
		var next := RoomData.get_room(String(l.get("to", "")))
		if next.is_empty():
			continue
		var folder := _backdrop_folder(String(next.get("region", "city")))
		if not keep.has(folder):
			keep.append(folder)
			for layer in ["bg_far", "bg_mid", "bg_near"]:
				ArtLibrary.prefetch("Environment/%s/%s.png" % [folder, layer])
	ArtLibrary.release_backdrops(keep)


func _backdrop_folder(region: String) -> String:
	var folder: String = RegionLook.ART.get(region, "CityOfMargins")
	if not ResourceLoader.exists("res://Assets/Art/Environment/%s/bg_far.png" % folder):
		folder = "CityOfMargins"
	return folder
