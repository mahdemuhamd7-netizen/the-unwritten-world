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
var lost_coins := 0               ## golden ink left where the hero last fell
var lost_room := ""
var lost_pos := Vector2.INF
var coins := 0                    ## الحبر الذهبي: dropped by enemies, found in caches, spent at the cartographer
var has_map := false              ## owns at least one region's map; until then the map can't be opened
var maps: Array = []              ## regions whose map was bought (Dec 21, the owner: one map a region)

const MAP_PRICE := 20             ## the first regions' maps; later regions cost more (map_price)
const REFILL_PRICE := 6   ## the cartographer re-stocks the belt between lecterns


## How much of the whole game is done, 0..100. The owner (Dec 21): exploring does not count; 100%
## means every item collected, every boss beaten (main, side and secret), every weapon and tool and
## every ability gained. Weights: items 35, bosses 30, abilities 20, weapons and tools 15. Totals come
## from the generated world and the game's own lists, so new bosses, tools and abilities count as soon
## as they are added there.
func completion_percent() -> float:
	var items := 0
	var bosses := 0
	for r: Dictionary in RoomData.ROOMS:
		items += (r.get("pickups", []) as Array).size() + (r.get("coins", []) as Array).size()
		if r.has("boss"):
			bosses += 1
	bosses += RegionBoss.BOSSES.size()   # every region's guardian
	var weapons := ToolArt.MAX_CHARGES.size() + 1   # the belt tools and the margin quill
	var owned := tools_owned.size() + (1 if has_quill else 0)
	# weights from the world bible (GAME_CHANGES.md): bosses 35, abilities 25, weapons 20, items 20
	var p := 35.0 * float(bosses_defeated.size()) / float(maxi(bosses, 1))
	p += 25.0 * float(unlocked_kinds.size()) / float(SurfaceResolver.Kind.size())
	p += 20.0 * float(owned) / float(weapons)
	var found := 0
	for id in collected:   # broken stashes are not items
		if not String(id).begins_with("stash_"):
			found += 1
	p += 20.0 * float(found) / float(maxi(items, 1))
	return clampf(p, 0.0, 100.0)

# --- tools: the player's own loadout (Docs/Reference/items-abilities.md) ---
var tools_owned: Array = []          ## tool ids found so far, e.g. "nib", "bomb", "snare"
var belt: Array = ["", ""]           ## the two slots the player chose; "" is empty
var belt_active := 0                 ## which slot the tool button uses
var tool_charges := {}               ## tool id -> charges left (refilled when resting)


func give_tool(tool: String) -> void:
	if not tools_owned.has(tool):
		tools_owned.append(tool)
	tool_charges[tool] = max_charges(tool)
	if not belt.has(tool):
		var free := belt.find("")
		if free >= 0:
			belt[free] = tool
	EventBus.tools_changed.emit()


func equip(tool: String, slot: int) -> void:
	if not tools_owned.has(tool) or slot < 0 or slot >= belt.size():
		return
	var other := belt.find(tool)
	if other >= 0:
		belt[other] = belt[slot]   # swap places
	belt[slot] = tool
	save_game()
	EventBus.tools_changed.emit()


func active_tool() -> String:
	var t: String = String(belt[belt_active])
	if t == "":   # fall back to the other slot when the active one is empty
		for s in belt:
			if String(s) != "":
				return String(s)
	return t


func next_tool() -> void:
	for i in range(1, belt.size() + 1):
		var j := (belt_active + i) % belt.size()
		if String(belt[j]) != "":
			belt_active = j
			break
	EventBus.tools_changed.emit()


func spend_tool(tool: String) -> bool:
	if int(tool_charges.get(tool, 0)) <= 0:
		return false
	tool_charges[tool] = int(tool_charges[tool]) - 1
	EventBus.tools_changed.emit()
	return true


func refill_tools() -> void:
	for t in tools_owned:
		tool_charges[t] = max_charges(String(t))
	EventBus.tools_changed.emit()


## The hero fell: all carried golden ink stays here as a pool. A pool left from an earlier death
## that was never reached is gone for good.
func drop_coins_at(room_id: String, pos: Vector2) -> void:
	lost_coins = coins
	lost_room = room_id if coins > 0 else ""
	lost_pos = pos
	coins = 0
	EventBus.coins_changed.emit(coins)


func recover_coins() -> void:
	add_coins(lost_coins)
	lost_coins = 0
	lost_room = ""
	lost_pos = Vector2.INF


func add_coins(n: int) -> void:
	coins += n
	EventBus.coins_changed.emit(coins)


## Belt tools refilled away from a lectern, for golden ink. False if none are owned, none are
## spent, or the ink is short.
func buy_refill() -> bool:
	if tools_owned.is_empty() or coins < REFILL_PRICE:
		return false
	var spent := false
	for t in tools_owned:
		if int(tool_charges.get(t, 0)) < max_charges(String(t)):
			spent = true
	if not spent:
		return false
	coins -= REFILL_PRICE
	refill_tools()
	EventBus.coins_changed.emit(coins)
	save_game()
	return true


## The regions in the order the world opens, so a later region's map costs more.
static var _region_order: Array = []


static func region_order() -> Array:
	if _region_order.is_empty():
		var first := {}
		for r in RoomData.ROOMS:
			var reg := String(r.get("region", "city"))
			first[reg] = mini(int(first.get(reg, 1 << 30)), int(r.get("order", 0)))
		_region_order = first.keys()
		_region_order.sort_custom(func(a: String, b: String) -> bool: return int(first[a]) < int(first[b]))
	return _region_order


func map_price(region: String) -> int:
	return MAP_PRICE + 5 * int(maxi(region_order().find(region), 0) / 3)


func has_region_map(region: String) -> bool:
	return maps.has(region)


func buy_map(region: String) -> bool:
	if maps.has(region) or coins < map_price(region):
		return false
	coins -= map_price(region)
	maps.append(region)
	has_map = true
	EventBus.coins_changed.emit(coins)
	save_game()
	return true


func _ready() -> void:
	load_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()


## The reading wheel holds four relations: the basic one and the first three others found
## (an equip screen to choose them comes with the upgrade screen).
const WHEEL_SLOTS := 4
var equipped: Array = []   ## relations the player put on the reading wheel (inventory); empty = the first found


func equipped_kinds() -> Array[int]:
	var out: Array[int] = []
	var src: Array = equipped if not equipped.is_empty() else unlocked_kinds
	for k in src:
		if out.size() < WHEEL_SLOTS and unlocked_kinds.has(int(k)) and not out.has(int(k)):
			out.append(int(k))
	return out


## Puts a found relation on the wheel, or takes it off (the basic link always stays on).
func toggle_equipped(kind: int) -> void:
	if equipped.is_empty():
		equipped = equipped_kinds()
	if equipped.has(kind):
		if kind != SurfaceResolver.Kind.CONTINUITY:
			equipped.erase(kind)
	elif unlocked_kinds.has(kind) and equipped.size() < WHEEL_SLOTS:
		equipped.append(kind)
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
		"lost_coins": lost_coins,
		"lost_room": lost_room,
		"lost_pos": [lost_pos.x, lost_pos.y] if lost_pos != Vector2.INF else [],
		"tools_owned": tools_owned,
		"belt": belt,
		"belt_active": belt_active,
		"tool_charges": tool_charges,
		"has_map": has_map,
		"maps": maps,
		"equipped": equipped,
		"sword_level": sword_level,
		"tool_levels": tool_levels,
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
		"tool_nib", "tool_bomb", "tool_snare":
			give_tool(kind.substr(5))
		_ when kind.begins_with("seal_"):   # a hidden relation seal: inversion, recurrence, rebound, ...
			var k := WorldPhysics.kind_from_name(kind.substr(5))
			if k >= 0:
				unlock_kind(k)
	save_game()


func bonus_masks() -> float:
	return floorf(heart_shards / 4.0)


func damage_multiplier() -> float:
	return (1.5 if has_quill else 1.0) * (1.0 + 0.25 * sword_level)


## --- upgrades, paid in golden pages at a lectern (Dec 21, the owner: a place to improve the
## tools and weapons). The sword sharpens three times; each belt tool can carry two more.
var sword_level := 0
var tool_levels := {}   ## tool id -> extra charges bought
const SWORD_COSTS := [30, 70, 130]
const TOOL_COSTS := [25, 60]


func max_charges(tool: String) -> int:
	return int(ToolArt.MAX_CHARGES.get(tool, 3)) + int(tool_levels.get(tool, 0))


func upgrade_cost(what: String) -> int:
	if what == "sword":
		return SWORD_COSTS[sword_level] if sword_level < SWORD_COSTS.size() else -1
	var lv := int(tool_levels.get(what, 0))
	return TOOL_COSTS[lv] if lv < TOOL_COSTS.size() else -1


func buy_upgrade(what: String) -> bool:
	var cost := upgrade_cost(what)
	if cost < 0 or coins < cost or (what != "sword" and not tools_owned.has(what)):
		return false
	coins -= cost
	if what == "sword":
		sword_level += 1
	else:
		tool_levels[what] = int(tool_levels.get(what, 0)) + 1
		tool_charges[what] = max_charges(what)
	EventBus.coins_changed.emit(coins)
	save_game()
	return true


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
	lost_coins = int(d.get("lost_coins", 0))
	lost_room = String(d.get("lost_room", ""))
	var lsp: Array = d.get("lost_pos", [])
	lost_pos = Vector2(float(lsp[0]), float(lsp[1])) if lsp.size() == 2 else Vector2.INF
	tools_owned = d.get("tools_owned", [])
	belt = d.get("belt", ["", ""])
	belt_active = int(d.get("belt_active", 0))
	tool_charges = d.get("tool_charges", {})
	has_map = bool(d.get("has_map", false))
	maps = d.get("maps", ["city"] if has_map else [])   # an older save's one map was the city's
	equipped = d.get("equipped", [])
	sword_level = int(d.get("sword_level", 0))
	tool_levels = d.get("tool_levels", {})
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
	lost_coins = 0
	lost_room = ""
	lost_pos = Vector2.INF
	has_map = false
	maps = []
	equipped = []
	sword_level = 0
	tool_levels = {}
	tools_owned = []
	belt = ["", ""]
	belt_active = 0
	tool_charges = {}
	last_room = "movement"
	last_pos = Vector2.INF
	save_game()
