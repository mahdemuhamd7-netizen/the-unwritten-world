class_name BossArenaController
extends Node2D
## Owns the arena's rules: the relations the boss writes, falling shelves (phase 2),
## darkness (phase 3) and the inkwell that stops his writing when struck three times.

var room: Room
var boss: BossController
var inkwell_rect := Rect2()
var shelf_rects: Array[Rect2] = []
var shelf_seals: Array[String] = []
var inkwell: Inkwell
var writing_disabled := 0.0
var boss_links: Array[SeamLink] = []
var _expiry := {}   # link instance id -> seconds left


func _ready() -> void:
	inkwell = Inkwell.new()
	inkwell.arena = self
	inkwell.rect = inkwell_rect
	add_child(inkwell)


func _process(delta: float) -> void:
	writing_disabled = maxf(writing_disabled - delta, 0.0)
	for l in boss_links.duplicate():
		if not SeamManager.graph.links.has(l):
			boss_links.erase(l)
			_expiry.erase(l.get_instance_id())
			continue
		var key: int = l.get_instance_id()
		if _expiry.has(key):
			_expiry[key] -= delta
			if _expiry[key] <= 0.0:
				SeamManager.remove_link(l, "expired")


func write_boss_link(a: SeamNode2D, b: SeamNode2D, pull: bool, telegraph: float, lifetime := -1.0) -> SeamLink:
	var l := SeamManager.write_link(a, b, SurfaceResolver.Kind.CONTINUITY, "boss", pull, telegraph)
	if l != null:
		boss_links.append(l)
		if lifetime > 0.0:
			_expiry[l.get_instance_id()] = lifetime + telegraph
	return l


## Periodic writing: phase N keeps up to N of his own relations alive, oldest scraped first.
func boss_write(phase: int) -> void:
	if writing_disabled > 0.0:
		return
	var pool := SeamManager.free_seams("boss")
	if pool.size() < 2:
		return
	pool.shuffle()
	var a := pool[0]
	var b := pool[1]
	if phase >= 3:
		var floors := pool.filter(func(s: SeamNode2D) -> bool: return s.face == "top")
		var ceils := pool.filter(func(s: SeamNode2D) -> bool: return s.face == "bottom")
		if not floors.is_empty() and not ceils.is_empty():
			a = floors[0]
			b = ceils[0]
	var permanent := 0
	for l in boss_links:
		if not _expiry.has(l.get_instance_id()):
			permanent += 1
	while permanent >= phase and not boss_links.is_empty():
		var oldest: SeamLink = null
		for l in boss_links:
			if not _expiry.has(l.get_instance_id()):
				oldest = l
				break
		if oldest == null:
			break
		SeamManager.remove_link(oldest, "boss_rewrite")
		boss_links.erase(oldest)
		permanent -= 1
	if write_boss_link(a, b, false, 1.0) != null:
		AudioManager.play("boss_write")


func floor_seam_under_player() -> SeamNode2D:
	var p := get_tree().get_first_node_in_group("player") as PlayerController
	if p == null or not p.is_on_floor():
		return null
	for s in SeamManager.free_seams("boss"):
		if s.face != "top":
			continue
		if not SurfaceResolver.resting_on(s, p.global_position, PlayerController.HALF, Vector2.DOWN).is_empty():
			return s
	return null


func free_ceiling_seam() -> SeamNode2D:
	var list := SeamManager.free_seams("boss").filter(func(s: SeamNode2D) -> bool: return s.face == "bottom")
	if list.is_empty():
		return null
	list.shuffle()
	return list[0]


## For the dark phase: the free floor seam nearest the boss and a free ceiling seam far from it.
func sink_pair(from: Vector2) -> Array:
	var floors := SeamManager.free_seams("boss").filter(func(s: SeamNode2D) -> bool: return s.face == "top")
	var ceils := SeamManager.free_seams("boss").filter(func(s: SeamNode2D) -> bool: return s.face == "bottom")
	if floors.is_empty() or ceils.is_empty():
		return []
	floors.sort_custom(func(x: SeamNode2D, y: SeamNode2D) -> bool: return absf(x.midpoint().x - from.x) < absf(y.midpoint().x - from.x))
	ceils.sort_custom(func(x: SeamNode2D, y: SeamNode2D) -> bool: return absf(x.midpoint().x - from.x) > absf(y.midpoint().x - from.x))
	return [floors[0], ceils[0]]


func on_phase(phase: int) -> void:
	if phase == 2:
		for i in range(shelf_rects.size()):
			_drop_shelf(shelf_rects[i])
		for sid in shelf_seals:
			var s: SeamNode2D = room.seams_by_id.get(sid)
			if s != null:
				SeamManager.scrape_at_seam(s)
				s.blocked = true
		EventBus.message.emit("سقطت الرفوف وغطّت درزين", 2.0)
	elif phase == 3:
		room.dark_overlay.visible = true
		EventBus.message.emit("انطفأ الضوء. اتبع الدروز وصوت الحبر.", 2.5)


func _drop_shelf(rect: Rect2) -> void:
	var shelf := FallingShelf.new()
	shelf.rect = rect
	room.add_child(shelf)


func inkwell_struck() -> void:
	writing_disabled = 10.0
	for l in boss_links.duplicate():
		SeamManager.remove_link(l, "scraped")
	boss_links.clear()
	EventBus.message.emit("انسكبت المحبرة: لا يستطيع الكتابة 10 ثوانٍ", 2.5)


func on_boss_dead() -> void:
	for l in boss_links.duplicate():
		SeamManager.remove_link(l, "boss_dead")
	boss_links.clear()
	room.dark_overlay.visible = false
