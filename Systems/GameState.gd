extends Node
## Persistent progress: unlocked relations, ink, finished rooms, defeated bosses and their rewards.

const SAVE_PATH := "user://save.json"

var unlocked_kinds: Array = [SurfaceResolver.Kind.CONTINUITY]
var ink_max := 1
var completed_rooms: Array = []
var bosses_defeated: Array = []
var original_lines := 0   ## "السطور الأصلية" collected
var current_room_id := ""
var collected: Array = []        ## ids of every item picked up in the world
var heart_shards := 0            ## four shards = one extra mask
var ink_vessels := 0             ## +1 ink each, in rooms that are not puzzles
var has_quill := false           ## ريشة الهامش: +50% attack damage
var visited_rooms: Array = []     ## rooms revealed on the world map
var last_room := "movement"       ## where "continue" puts you
var last_pos := Vector2.INF       ## player position in last_room (INF = its spawn point)
var coins := 0                    ## الحبر الذهبي: dropped by enemies, found in caches, spent at the cartographer
var has_map := false              ## bought from the cartographer; until then the map can't be opened

const MAP_PRICE := 20


func add_coins(n: int) -> void:
	coins += n
	EventBus.coins_changed.emit(coins)


func buy_map() -> bool:
	if has_map or coins < MAP_PRICE:
		return false
	coins -= MAP_PRICE
	has_map = true
	EventBus.coins_changed.emit(coins)
	save_game()
	return true


func _ready() -> void:
	load_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()


func is_unlocked(kind: int) -> bool:
	return unlocked_kinds.has(kind)


func unlock_kind(kind: int) -> void:
	if not unlocked_kinds.has(kind):
		unlocked_kinds.append(kind)
		save_game()


func mark_room_completed(room_id: String) -> void:
	if not completed_rooms.has(room_id):
		completed_rooms.append(room_id)
	save_game()


func is_room_completed(room_id: String) -> bool:
	return completed_rooms.has(room_id)


func record_boss(boss_id: String) -> void:
	if not bosses_defeated.has(boss_id):
		bosses_defeated.append(boss_id)
	save_game()


func save_game() -> void:
	SaveSystem.write_json_atomic(SAVE_PATH, {
		"version": 1,
		"unlocked_kinds": unlocked_kinds,
		"ink_max": ink_max,
		"completed_rooms": completed_rooms,
		"bosses_defeated": bosses_defeated,
		"original_lines": original_lines,
		"visited_rooms": visited_rooms,
		"collected": collected,
		"heart_shards": heart_shards,
		"ink_vessels": ink_vessels,
		"has_quill": has_quill,
		"coins": coins,
		"has_map": has_map,
		"last_room": last_room,
		"last_pos": [last_pos.x, last_pos.y] if last_pos != Vector2.INF else [],
	})


func collect(pickup_id: String, kind := "line") -> void:
	if collected.has(pickup_id):
		return
	collected.append(pickup_id)
	match kind:
		"line":
			original_lines += 1
		"heart_shard":
			heart_shards += 1
		"ink_vessel":
			ink_vessels += 1
		"quill":
			has_quill = true
		"seal_recurrence":
			if not unlocked_kinds.has(SurfaceResolver.Kind.RECURRENCE):
				unlocked_kinds.append(SurfaceResolver.Kind.RECURRENCE)
	save_game()


func bonus_masks() -> float:
	return floorf(heart_shards / 4.0)


func damage_multiplier() -> float:
	return 1.5 if has_quill else 1.0


func visit(room_id: String, pos: Vector2) -> void:
	if not visited_rooms.has(room_id):
		visited_rooms.append(room_id)
	last_room = room_id
	last_pos = pos
	save_game()


func load_game() -> void:
	var d := SaveSystem.read_json(SAVE_PATH)
	if d.is_empty():
		return
	unlocked_kinds = []
	for k in d.get("unlocked_kinds", [0]):
		unlocked_kinds.append(int(k))
	ink_max = int(d.get("ink_max", 1))
	completed_rooms = d.get("completed_rooms", [])
	bosses_defeated = d.get("bosses_defeated", [])
	original_lines = int(d.get("original_lines", 0))
	visited_rooms = d.get("visited_rooms", [])
	collected = d.get("collected", [])
	heart_shards = int(d.get("heart_shards", 0))
	ink_vessels = int(d.get("ink_vessels", 0))
	has_quill = bool(d.get("has_quill", false))
	coins = int(d.get("coins", 0))
	has_map = bool(d.get("has_map", false))
	last_room = String(d.get("last_room", "movement"))
	var lp: Array = d.get("last_pos", [])
	last_pos = Vector2(float(lp[0]), float(lp[1])) if lp.size() == 2 else Vector2.INF
	if RoomData.get_room(last_room).is_empty():
		last_room = "movement"
		last_pos = Vector2.INF


func reset_progress() -> void:
	unlocked_kinds = [SurfaceResolver.Kind.CONTINUITY]
	ink_max = 1
	completed_rooms = []
	bosses_defeated = []
	original_lines = 0
	visited_rooms = []
	collected = []
	heart_shards = 0
	ink_vessels = 0
	has_quill = false
	coins = 0
	has_map = false
	last_room = "movement"
	last_pos = Vector2.INF
	save_game()
