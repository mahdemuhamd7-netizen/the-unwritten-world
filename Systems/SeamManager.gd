extends Node
## PALIMPSEST runtime: registry of seams, the relation graph, ink, writing/scraping and transit queries.

var seams: Array[SeamNode2D] = []
var graph := SeamGraph.new()
var ink_max := 1
var bonus_ink := 0
var _bonus_timer := 0.0
var allowed_kinds: Array[int] = []
var current_kind := 0
var reading := false
## drag preview drawn by LinkLayer while the player writes
var preview_from: SeamNode2D = null
var preview_to := Vector2.ZERO

var _query_shape := RectangleShape2D.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE


func reset_room(ink: int, kinds: Array[int]) -> void:
	for l in graph.links.duplicate():
		remove_link(l, "room_reset")
	graph.clear()
	seams.clear()
	ink_max = ink
	bonus_ink = 0
	allowed_kinds = kinds
	current_kind = kinds[0] if kinds.size() > 0 else 0
	reading = false
	preview_from = null
	_emit_ink()
	EventBus.relation_type_changed.emit(current_kind)


## The reading wheel changed (the satchel): the room keeps its links, only the choice changes.
func set_allowed(kinds: Array[int]) -> void:
	allowed_kinds = kinds
	if not kinds.has(current_kind):
		current_kind = kinds[0] if kinds.size() > 0 else 0
	EventBus.relation_type_changed.emit(current_kind)


func register_seam(s: SeamNode2D) -> void:
	if not seams.has(s):
		seams.append(s)


func unregister_seam(s: SeamNode2D) -> void:
	var l := graph.link_for(s)
	if l != null:
		remove_link(l, "seam_destroyed")
	seams.erase(s)


func set_reading(on: bool) -> void:
	reading = on
	if not on:
		preview_from = null


func cycle_kind() -> void:
	if allowed_kinds.size() <= 1:
		return
	var i := allowed_kinds.find(current_kind)
	current_kind = allowed_kinds[(i + 1) % allowed_kinds.size()]
	EventBus.relation_type_changed.emit(current_kind)
	AudioManager.play("cycle")


func ink_total() -> int:
	return ink_max + bonus_ink


func player_ink_used() -> int:
	return graph.count_owner("player")


func grant_bonus_ink(seconds: float) -> void:
	bonus_ink = 1
	_bonus_timer = seconds
	_emit_ink()


func _emit_ink() -> void:
	EventBus.ink_changed.emit(player_ink_used(), ink_total())


func write_link(a: SeamNode2D, b: SeamNode2D, kind: int, owner_tag := "player", pull := false, telegraph := 0.0) -> SeamLink:
	var reason := SurfaceResolver.validate(a, b, kind)
	if reason == "" and owner_tag == "player":
		if not allowed_kinds.has(kind):
			reason = "هذا النوع من العلاقات غير متاح هنا"
		elif a.owner_mode == "boss" or b.owner_mode == "boss":
			reason = "هذا الدرز لا يقبل كتابتك"
		elif player_ink_used() >= ink_total():
			reason = "لا يوجد حبر كافٍ: اكشط علاقة أولاً"
	if reason == "" and owner_tag == "boss" and (a.owner_mode == "player" or b.owner_mode == "player"):
		reason = "player_only"
	if reason == "" and (a.sealed or b.sealed or a.blocked or b.blocked):
		reason = "الدرز مختوم"
	if reason == "" and (graph.link_for(a) != null or graph.link_for(b) != null):
		reason = "أحد الدرزين مرتبط بعلاقة أخرى"
	if reason != "":
		if owner_tag == "player":
			EventBus.link_rejected.emit(reason)
			AudioManager.play("reject")
		return null
	var link := SeamLink.new(a, b, kind, owner_tag)
	link.pull = pull
	link.pending = telegraph
	graph.add(link)
	if telegraph <= 0.0:
		_activate(link)
	_emit_ink()
	return link


func _activate(link: SeamLink) -> void:
	link.pending = 0.0
	EventBus.link_written.emit(link)
	AudioManager.play("write_%d" % link.kind)


func remove_link(link: SeamLink, reason := "scraped") -> void:
	if not graph.links.has(link):
		return
	graph.remove(link)
	EventBus.link_removed.emit(link, reason)
	if reason == "scraped" or reason == "eaten" or reason == "dissolved":
		AudioManager.play("scrape")
	_emit_ink()


## Scrape whatever relation uses this seam (the player may scrape boss relations too).
func scrape_at_seam(seam: SeamNode2D) -> bool:
	var l := graph.link_for(seam)
	if l == null:
		return false
	remove_link(l, "scraped")
	return true


func seam_near(world_pos: Vector2, radius: float) -> SeamNode2D:
	var best: SeamNode2D = null
	var best_d := radius
	for s in seams:
		var d := s.distance_to_point(world_pos)
		if d < best_d:
			best_d = d
			best = s
	return best


func free_seams(owner_filter: String) -> Array[SeamNode2D]:
	var out: Array[SeamNode2D] = []
	for s in seams:
		if s.sealed or s.blocked or graph.link_for(s) != null:
			continue
		if owner_filter == "boss" and s.owner_mode == "player":
			continue
		out.append(s)
	return out


func _process(delta: float) -> void:
	for l in graph.links.duplicate():
		l.age += delta
		if l.pending > 0.0:
			l.pending -= delta
			if l.pending <= 0.0:
				_activate(l)
	if bonus_ink > 0:
		_bonus_timer -= delta
		if _bonus_timer <= 0.0:
			bonus_ink = 0
			while player_ink_used() > ink_total():
				remove_link(graph.oldest_of("player"), "dissolved")
			_emit_ink()


## Core query used by SeamTraveler2D.step(). See GDD section 5 for every condition.
func find_transit(body: Node2D, center: Vector2, vel: Vector2, half: Vector2, dt: float, traveler: SeamTraveler2D) -> Dictionary:
	var motion := vel * dt
	for link in graph.links:
		if not link.is_active() or traveler.on_cooldown(link):
			continue
		for dir in range(2):
			var src: SeamNode2D = link.a if dir == 0 else link.b
			var dst: SeamNode2D = link.b if dir == 0 else link.a
			if src.blocked or dst.blocked:
				continue
			var hit := SurfaceResolver.crossing(src, center, vel, motion, half, traveler.gravity_dir)
			var v_in := vel
			if hit.is_empty() and link.pull:
				hit = SurfaceResolver.resting_on(src, center, half, traveler.gravity_dir)
				if not hit.is_empty():
					v_in = vel - src.normal * (vel.dot(src.normal) + 500.0)
			if hit.is_empty():
				continue
			var s2 := SurfaceResolver.map_s(hit["s"], src, dst, link.kind)
			if not SurfaceResolver.fits(dst, s2, half):
				continue
			var c2 := SurfaceResolver.exit_center(dst, s2, half)
			if _blocked_at(body, c2, half):
				src.flash_blocked()
				continue
			return {
				"link": link, "from": src, "to": dst, "pos": c2,
				"vel": SurfaceResolver.map_vector(v_in, src, dst, link.kind), "tau": hit["tau"],
			}
	return {}


func _blocked_at(body: Node2D, c2: Vector2, half: Vector2) -> bool:
	var space := body.get_world_2d().direct_space_state
	var params := PhysicsShapeQueryParameters2D.new()
	_query_shape.size = half * 2.0 - Vector2(4, 4)
	params.shape = _query_shape
	params.transform = Transform2D(0.0, c2)
	params.collision_mask = WorldPhysics.LAYER_WORLD
	params.collide_with_bodies = true
	params.collide_with_areas = false
	if body is CollisionObject2D:
		var ex: Array[RID] = [(body as CollisionObject2D).get_rid()]
		params.exclude = ex
	return not space.intersect_shape(params, 1).is_empty()


func after_transit(link: SeamLink, body: Node2D, traveler: SeamTraveler2D) -> void:
	EventBus.entity_transited.emit(body, link, link.kind)
	if link.kind == SurfaceResolver.Kind.RECURRENCE and traveler.is_player:
		link.cycles += 1
		if link.cycles >= link.max_cycles:
			remove_link(link, "dissolved")
	if traveler.is_player:
		AudioManager.play("transit_%d" % link.kind)
