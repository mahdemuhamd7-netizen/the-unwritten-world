class_name Room
extends Node2D
## Builds a playable room from RoomData (generated from tools/make_rooms.py). All units in tiles.

const T := WorldPhysics.TILE

var data: Dictionary = {}
var room_size := Vector2.ZERO
var seams_by_id := {}
var brittles: Array[Brittle] = []
var puzzle := PuzzleManager.new()
var art: RoomArt
var link_layer: LinkLayer
var dark_overlay: Polygon2D
var boss: BossController
var seal_body: StaticBody2D   ## blocks the right opening until the room's puzzle is solved


## The relations this room allows: its own types, filtered by what the player has put on the
## reading wheel, plus the found exit-kinds wherever the basic link works.
static func relation_kinds(data: Dictionary) -> Array[int]:
	var kinds: Array[int] = []
	for k in data.get("types", []):
		var id := WorldPhysics.kind_from_name(String(k))
		# the basic relation always; the others only once the player has found their seal
		if id >= 0 and (id == SurfaceResolver.Kind.CONTINUITY or GameState.equipped_kinds().has(id)):
			kinds.append(id)
		if id == SurfaceResolver.Kind.CONTINUITY:   # the found exit-kinds work wherever the basic link does
			for extra in GameState.equipped_kinds():
				if extra >= SurfaceResolver.Kind.REBOUND and not kinds.has(extra):
					kinds.append(extra)
	if kinds.is_empty() and not (data.get("types", []) as Array).is_empty():
		kinds.append(SurfaceResolver.Kind.CONTINUITY)
	return kinds


func build(p_data: Dictionary) -> void:
	data = p_data
	room_size = Vector2(float(data["size"][0]), float(data["size"][1])) * T
	var kinds := relation_kinds(data)
	var ink := int(data.get("ink", 1))
	if not data.has("goal"):
		ink += GameState.ink_vessels   # extra ink only where it cannot short-cut a puzzle
	SeamManager.reset_room(ink, kinds)
	puzzle.room_id = String(data["id"])
	puzzle.goal_requires_clear = bool(data.get("goal_requires_clear", false))
	add_child(puzzle)

	_background()
	art = RoomArt.new()
	var region := String(data.get("region", "city"))
	art.wall_folder = RegionLook.ART.get(region, "")
	if region == "city" or not ResourceLoader.exists("res://Assets/Art/Environment/%s/wall_tile.png" % art.wall_folder):
		art.modulate = RegionLook.WALL.get(region, Color.WHITE)   # no own material: tint the city stone
	add_child(art)
	var solids_body := StaticBody2D.new()
	solids_body.collision_layer = WorldPhysics.LAYER_WORLD
	solids_body.collision_mask = 0
	add_child(solids_body)
	for r in data["solids"]:
		var rect := _rect(r)
		solids_body.add_child(WorldObjects.rect_shape_node(rect))
		art.solids.append(rect)
	for b in data.get("brittle", []):
		var br := Brittle.new()
		br.setup(_rect(b["rect"]), float(b["threshold"]))
		add_child(br)
		brittles.append(br)
	for d in data.get("doors", []):
		var door := Door.new()
		door.setup(String(d["id"]), _rect(d["rect"]))
		add_child(door)
		puzzle.register_door(door)
	for s in data["seams"]:
		var seam := SeamNode2D.new()
		seam.setup(String(s["id"]), String(s["face"]), float(s["x"]), float(s["y"]), float(s["len"]), String(s.get("owner", "any")))
		add_child(seam)
		seams_by_id[seam.seam_id] = seam
		if s.has("on_brittle"):
			brittles[int(s["on_brittle"])].attach_seam(seam)
	for sp in data.get("spikes", []):
		_spikes(_rect(sp))
	for an in data.get("anchors", []):
		_anchor(_rect(an))
	for sw in data.get("switches", []):
		var swn := Switch.new()
		swn.setup(_rect(sw["rect"]), String(sw["opens"]))
		add_child(swn)
		puzzle.register_switch(swn)
	for tu in data.get("turrets", []):
		var tn := Turret.new()
		tn.position = Vector2(float(tu["x"]), float(tu["y"])) * T
		tn.direction = Vector2(float(tu["dir"][0]), float(tu["dir"][1]))
		tn.period = float(tu["period"])
		tn.speed = float(tu["speed"])
		add_child(tn)
	if data.has("goal"):
		_goal(_rect(data["goal"]))
	for e in data.get("enemies", []):
		if String(e["type"]) == "moth":
			var m := MarginMoth.new()
			m.position = Vector2(float(e["x"]) * T, float(e["y"]) * T - MarginMoth.HALF.y - 2.0)
			add_child(m)
			puzzle.register_enemy(m)
		elif String(e["type"]) == "letter":
			var lt := LeadLetter.new()
			lt.position = Vector2(float(e["x"]) * T, float(e["y"]) * T - LeadLetter.HALF.y - 2.0)
			add_child(lt)
			puzzle.register_enemy(lt)
		elif Creature.KINDS.has(String(e["type"])):
			var cr := Creature.new()
			cr.setup(String(e["type"]))
			cr.position = Vector2(float(e["x"]) * T, float(e["y"]) * T - (0.0 if cr.flies() else Creature.HALF.y + 2.0))
			add_child(cr)
			_creatures.append(cr)
			puzzle.register_enemy(cr)
		elif String(e["type"]) == "wisp":
			var w := PageWisp.new()
			w.position = Vector2(float(e["x"]) * T, float(e["y"]) * T)
			add_child(w)
			puzzle.register_enemy(w)
	link_layer = LinkLayer.new()
	add_child(link_layer)
	dark_overlay = Polygon2D.new()
	dark_overlay.polygon = PackedVector2Array([Vector2.ZERO, Vector2(room_size.x, 0), room_size, Vector2(0, room_size.y)])
	dark_overlay.color = Color(0.02, 0.02, 0.04, 0.9)
	dark_overlay.z_index = 50
	dark_overlay.visible = false
	add_child(dark_overlay)
	if data.has("boss"):
		_boss(data["boss"])
	_seal_exit()
	_enemy_walls()
	_pickups()
	_surround()
	_foliage(region)
	if data.has("guide"):
		var g := LinkGuide.new()
		g.room = self
		g.pair = data["guide"]
		add_child(g)


## The openings of this room: Array of {side, at, len, to, sealed?, requires?} (tools/make_rooms.py).
func links() -> Array:
	return data.get("links", [])


## Pixel rectangle of an opening, one tile deep, inside the room.
func opening_rect(l: Dictionary) -> Rect2:
	var at := float(l["at"]) * T
	var n := float(l["len"]) * T
	match String(l["side"]):
		"left":
			return Rect2(0.0, at, T, n)
		"right":
			return Rect2(room_size.x - T, at, T, n)
		"top":
			return Rect2(at, 0.0, n, T)
		_:
			return Rect2(at, room_size.y - T, n, T)


## The link the player leaves through when crossing [param side] at [param pos], or {}.
func link_at(side: String, pos: Vector2) -> Dictionary:
	for l in links():
		if String(l["side"]) != side:
			continue
		var r := opening_rect(l).grow(T * 0.5)
		if side == "left" or side == "right":
			if pos.y >= r.position.y and pos.y <= r.end.y:
				return l
		elif pos.x >= r.position.x and pos.x <= r.end.x:
			return l
	return {}


## Stone all around the room, drawn only (no collision), so the camera never shows empty void
## beside narrow or low rooms. The openings to neighbouring rooms stay open.
func _surround() -> void:
	const M := 3000.0
	var parts: Array[Rect2] = [Rect2(-M, -M, room_size.x + 2.0 * M, M), Rect2(-M, room_size.y, room_size.x + 2.0 * M, M),
		Rect2(-M, 0.0, M, room_size.y), Rect2(room_size.x, 0.0, M, room_size.y)]
	for l in links():
		var o := opening_rect(l)
		var cut: Rect2
		match String(l["side"]):
			"left": cut = Rect2(-M, o.position.y, M + T, o.size.y)
			"right": cut = Rect2(o.position.x, o.position.y, M + T, o.size.y)
			"top":
				cut = Rect2(o.position.x, -M, o.size.x, M + T)
				art.shafts.append(Rect2(o.position.x, -1400.0, o.size.x, 1400.0))
			_:
				cut = Rect2(o.position.x, o.position.y, o.size.x, M + T)
				art.shafts.append(Rect2(o.position.x, room_size.y, o.size.x, 1400.0))
		var next: Array[Rect2] = []
		for r in parts:
			next.append_array(_subtract(r, cut))
		parts = next
	for r in parts:
		art.solids.append(r)


## Tufts on every open walkable top, kept clear of hazards and the sealed exits.
func _foliage(region: String) -> void:
	if art.terrain == null:
		return
	art.terrain.grow_roots()   # the rock is complete now (surround included)
	var arch := Architecture.new()   # the kingdom's built stone behind the play
	arch.room_size = room_size
	arch.region = region
	arch.seed_text = String(data["id"])
	arch.solids = art.solids
	add_child(arch)
	var f := Foliage.new()
	f.region = region
	for top in art.terrain.open_tops(Rect2(Vector2.ZERO, room_size)):
		var clear := true
		for sp in art.spikes:
			if sp.grow(24.0).intersects(Rect2(float(top["x0"]), float(top["y"]) - 30.0, float(top["x1"]) - float(top["x0"]), 40.0)):
				clear = false
		if clear:
			f.tops.append(top)
	add_child(f)
	f.grow()
	_place_creatures(f.tops)
	var guardian := RegionBossArena.boss_for_room(data)
	if guardian != "" and not GameState.bosses_defeated.has(guardian):
		for cr in _creatures:   # the guardian fights alone
			puzzle.unregister_enemy(cr)
			cr.queue_free()
		_creatures.clear()
		var arena := RegionBossArena.new()
		arena.room = self
		arena.boss_id = guardian
		arena.tops = f.tops
		add_child(arena)
	_props(region, f.tops)


var _creatures: Array[Creature] = []


## Each creature where its nature puts it (Dec 21, the owner: "enemies in logical places, not
## random"): a charger on the longest run of floor, a hopper by a ledge's edge, a shooter up high
## where it can watch the way through, a flyer in the widest open air. Never by the way in.
## Placement depends only on the room's shape, so it is the same every visit.
func _place_creatures(tops: Array[Dictionary]) -> void:
	if _creatures.is_empty() or tops.is_empty() or data.has("boss") or bool(data.get("goal_requires_clear", false)):
		return   # a room that must be cleared keeps its tested places, so every foe stays reachable
	var spawn := spawn_position()
	var taken: Array[Vector2] = [spawn]
	for l in links():   # the ways in: nobody waits right at a door
		var side := String(l.get("side", ""))
		var at := float(l.get("at", 0)) * T
		match side:
			"left": taken.append(Vector2(0, at))
			"right": taken.append(Vector2(room_size.x, at))
			"top": taken.append(Vector2(at, 0))
			"bottom": taken.append(Vector2(at, room_size.y))
	var clear := func(p: Vector2, gap: float) -> bool:
		for q in taken:
			if q.distance_to(p) < gap:
				return false
		return true
	var floor_y := 0.0
	for tp in tops:
		floor_y = maxf(floor_y, float(tp["y"]))
	for cr in _creatures:
		var best := Vector2.INF
		var best_score := -INF
		for tp in tops:
			var x0 := float(tp["x0"]) + T * 0.8
			var x1 := float(tp["x1"]) - T * 0.8
			var y := float(tp["y"])
			if x1 <= x0:
				continue
			var w := x1 - x0
			var steps := maxi(1, int(w / T))
			for i in range(steps + 1):
				var x := lerpf(x0, x1, float(i) / float(steps))
				var p := Vector2(x, y)
				var score := 0.0
				match cr.arch:
					"charger", "walker":   # long runs of floor, mid-run
						score = w * 0.01 - absf(x - (x0 + x1) * 0.5) * 0.004
					"hopper":   # close to a ledge's edge, with somewhere to leap
						score = 6.0 - minf(x - x0, x1 - x) / T + (2.0 if y < floor_y - T else 0.0)
					"shooter":   # high ground, looking over the floor below
						score = (floor_y - y) / T * 1.5 + (1.0 if w < T * 6.0 else 0.0)
					"flyer":   # the open air above a wide floor
						p = Vector2(x, y - T * 3.5)
						score = w * 0.008 + (floor_y - y) * 0.0
				if p.y < T * 1.5:
					continue
				if not clear.call(p, T * 5.0):
					score -= 100.0
				score += fposmod(sin(p.x * 0.013 + p.y * 0.007) * 437.58, 1.0) * 0.3   # a fixed tie-break
				if score > best_score:
					best_score = score
					best = p
		if best == Vector2.INF or best_score < -50.0:
			continue   # no good spot: it keeps the place the room gave it
		cr.position = best - Vector2(0.0, 0.0 if cr.flies() else Creature.HALF.y + 2.0)
		cr.home = cr.position
		cr.reset_physics_interpolation()
		taken.append(best)


## Props on the open floors, kept away from everything the player must see or reach.
func _props(region: String, tops: Array[Dictionary]) -> void:
	var keep: Array[Rect2] = []
	keep.append(Rect2(spawn_position() - Vector2(T * 2.0, T * 2.0), Vector2(T * 4.0, T * 4.0)))
	for sid in seams_by_id:
		var sn: SeamNode2D = seams_by_id[sid]
		keep.append(Rect2(sn.origin, Vector2.ZERO).expand(sn.origin + sn.tangent * sn.length).grow(T * 0.9))
	for key in ["pickups", "coins", "vendors", "lecterns", "enemies"]:
		for it in data.get(key, []):
			keep.append(Rect2(Vector2(float(it["x"]), float(it["y"]) - 2.0) * T - Vector2(T, 0), Vector2(T * 3.0, T * 2.5)))
	for d in data.get("doors", []):
		keep.append(_rect(d["rect"]).grow(T))
	for sw in data.get("switches", []):
		keep.append(_rect(sw["rect"]).grow(T))
	if data.has("goal"):
		keep.append(_rect(data["goal"]).grow(T))
	for sp in art.spikes:
		keep.append(sp.grow(T))
	for st in _stashes(tops, keep):
		keep.append(Rect2(st.position - Vector2(T * 1.5, T * 2.0), Vector2(T * 3.0, T * 2.0)))
	var stone := _chronicle(tops, keep)
	if stone != null:
		keep.append(Rect2(stone.position - Vector2(T * 1.5, T * 2.2), Vector2(T * 3.0, T * 2.2)))
	var pr := Props.new()
	pr.region = region
	pr.z_index = 1
	pr.place(tops, keep, String(data["id"]))
	add_child(pr)


## The region's chronicle stone, in its first room (with the cartographer if it has one): on clear floor
## away from the way in, so the hero comes on it while crossing the room.
func _chronicle(tops: Array[Dictionary], keep: Array[Rect2]) -> ChronicleStone:
	var reg := String(data.get("region", "city"))
	if not Landmarks.DATA.has(reg) or _first_room(reg) != String(data["id"]) or data.has("boss"):
		return null
	var spawn := spawn_position()
	var best := Vector2.INF
	var best_score := -INF
	for near in [T * 6.0, T * 2.0]:   # a small room: nearer the way in rather than none
		if best != Vector2.INF:
			break
		best_score = -INF
		best = _chronicle_spot(tops, keep, spawn, near)
	if best == Vector2.INF:
		return null
	var s := ChronicleStone.new()
	s.setup(best, reg)
	add_child(s)
	return s


func _chronicle_spot(tops: Array[Dictionary], keep: Array[Rect2], spawn: Vector2, near: float) -> Vector2:
	var best := Vector2.INF
	var best_score := -INF
	for tp in tops:
		var x0 := float(tp["x0"]) + T * 1.5
		var x1 := float(tp["x1"]) - T * 1.5
		var x := x0
		while x <= x1:
			var at := Vector2(x, float(tp["y"]))
			var foot := Rect2(at - Vector2(T * 1.2, T * 2.2), Vector2(T * 2.4, T * 2.2))
			var clear := true
			for r in keep:
				if r.intersects(foot):
					clear = false
					break
			var d := at.distance_to(spawn)
			if clear and d > near:
				var score := -absf(d - room_size.x * 0.4) - absf(at.y - spawn.y) * 2.0
				if score > best_score:
					best_score = score
					best = at
			x += T
	return best


## The golden pages' hiding places, chosen by the room's shape so they reward looking around:
## a writing bureau at the far end of the room, a pen case on the highest ledge, old jars in the
## corners where a floor meets a wall. Never on a seam, the spawn, a pickup or spikes.
func _stashes(tops: Array[Dictionary], keep: Array[Rect2]) -> Array[Stash]:
	var out: Array[Stash] = []
	if data.has("boss") or tops.is_empty():
		return out
	var spawn := spawn_position()
	var free := func(at: Vector2) -> bool:
		var foot := Rect2(at - Vector2(T * 0.7, T * 1.6), Vector2(T * 1.4, T * 1.6))
		for r in keep:
			if r.intersects(foot):
				return false
		for st in out:
			if st.position.distance_to(at) < T * 2.5:
				return false
		return true
	var picks: Array = []   # [kind, floor point]
	var far_top: Dictionary = {}
	var far_d := 0.0
	var high_top: Dictionary = {}
	for tp in tops:
		var w := float(tp["x1"]) - float(tp["x0"])
		var y := float(tp["y"])
		for end in [float(tp["x0"]) + T * 1.2, float(tp["x1"]) - T * 1.2]:
			var d := Vector2(end, y).distance_to(spawn)
			if w >= T * 4.0 and d > far_d:
				far_d = d
				far_top = {"at": Vector2(end, y)}
		if w >= T * 2.0 and y < spawn.y - T * 2.5 and (high_top.is_empty() or y < float(high_top["y"])):
			high_top = {"y": y, "at": Vector2((float(tp["x0"]) + float(tp["x1"])) * 0.5, y)}
	if not far_top.is_empty() and room_size.x >= T * 20.0:
		picks.append(["bureau", far_top["at"]])
	if not high_top.is_empty():
		picks.append(["pencase", high_top["at"]])
	var jars := 0
	for tp in tops:
		if jars >= 2:
			break
		if float(tp["x1"]) - float(tp["x0"]) < T * 3.0:
			continue
		var left := int(float(tp["x0"]) / T + float(tp["y"]) / T) % 2 == 0
		picks.append(["jar", Vector2(float(tp["x0"]) + T * 0.8 if left else float(tp["x1"]) - T * 0.8, float(tp["y"]))])
		jars += 1
	for pk in picks:
		var at: Vector2 = pk[1]
		if not free.call(at):
			continue
		var st := Stash.new()
		st.setup(String(pk[0]), "stash_%s_%d" % [String(data["id"]), out.size()], at)
		add_child(st)
		out.append(st)
	return out


func _subtract(r: Rect2, c: Rect2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if not r.intersects(c):
		out.append(r)
		return out
	if c.position.y > r.position.y:
		out.append(Rect2(r.position.x, r.position.y, r.size.x, c.position.y - r.position.y))
	if c.end.y < r.end.y:
		out.append(Rect2(r.position.x, c.end.y, r.size.x, r.end.y - c.end.y))
	var y0 := maxf(r.position.y, c.position.y)
	var y1 := minf(r.end.y, c.end.y)
	if c.position.x > r.position.x:
		out.append(Rect2(r.position.x, y0, c.position.x - r.position.x, y1 - y0))
	if c.end.x < r.end.x:
		out.append(Rect2(c.end.x, y0, r.end.x - c.end.x, y1 - y0))
	return out


func world_origin() -> Vector2:
	var wp: Array = data.get("world_pos", [0, 0])
	return Vector2(float(wp[0]), float(wp[1])) * T


func _seal_exit() -> void:
	for l in links():
		var rect := opening_rect(l)
		var why := ""
		if bool(l.get("sealed", false)) and not GameState.is_room_completed(String(data["id"])):
			why = "goal"
		elif l.has("requires") and not GameState.is_unlocked(WorldPhysics.kind_from_name(String(l["requires"]))):
			why = String(l["requires"])
		if why == "":
			continue
		var body := StaticBody2D.new()
		body.collision_layer = WorldPhysics.LAYER_WORLD
		body.collision_mask = 0
		body.add_child(WorldObjects.rect_shape_node(rect))
		add_child(body)
		if why == "goal":
			seal_body = body
			art.seal = rect
			EventBus.room_completed.connect(_on_completed)
		else:
			art.gates.append(rect)
			# no words: the gate's own colour says which relation opens it


## Every opening of the room gets a wall only enemies feel: they stop at the threshold and never
## wander into the next room. The hero passes as if it were not there.
func _enemy_walls() -> void:
	var body := StaticBody2D.new()
	body.collision_layer = WorldPhysics.LAYER_ENEMY_WALL
	body.collision_mask = 0
	add_child(body)
	for l in links():
		var r := opening_rect(l)
		match String(l["side"]):
			"left": r = r.grow_individual(T, 0.0, -T * 0.5, 0.0)
			"right": r = r.grow_individual(-T * 0.5, 0.0, T, 0.0)
			"top": r = r.grow_individual(0.0, T, 0.0, -T * 0.5)
			_: r = r.grow_individual(0.0, -T * 0.5, 0.0, T)
		body.add_child(WorldObjects.rect_shape_node(r))


## The first room of a region that has no cartographer of its own (by the rooms' order).
static var _carto := {}


static func _cartographer_room(region: String) -> String:
	if _carto.is_empty():
		var has_vendor := {}
		for r in RoomData.ROOMS:
			var reg := String(r.get("region", "city"))
			if not (r.get("vendors", []) as Array).is_empty():
				has_vendor[reg] = true
		for r in RoomData.ROOMS:
			var reg := String(r.get("region", "city"))
			if has_vendor.has(reg) or r.has("boss") or r.has("goal"):
				continue
			if not _carto.has(reg) or int(r.get("order", 0)) < int(RoomData.get_room(_carto[reg]).get("order", 0)):
				_carto[reg] = String(r["id"])
	return String(_carto.get(region, ""))


## The first room of every region (by order, no boss or goal): where its chronicle stone stands.
static var _first := {}


static func _first_room(region: String) -> String:
	if _first.is_empty():
		for r in RoomData.ROOMS:
			var reg := String(r.get("region", "city"))
			if r.has("boss") or int(r["size"][0]) < 24:   # a small gallery has no floor to spare
				continue
			if not _first.has(reg) or int(r.get("order", 0)) < int(RoomData.get_room(_first[reg]).get("order", 0)):
				_first[reg] = String(r["id"])
	var c := _cartographer_room(region)
	return c if c != "" else String(_first.get(region, ""))


func _pickups() -> void:
	for pk in data.get("pickups", []):
		var pid := String(pk["id"])
		if GameState.collected.has(pid):
			continue
		var item := ItemPickup.new()
		item.setup(pid, String(pk.get("type", "line")), Vector2(float(pk["x"]) * T + T * 0.5, float(pk["y"]) * T - T * 0.75))
		add_child(item)
	for cn in data.get("coins", []):
		var cid := String(cn["id"])
		if GameState.collected.has(cid):
			continue
		var coin := InkCoin.new()
		coin.pickup_id = cid
		coin.value = int(cn.get("value", 5))
		coin.position = Vector2(float(cn["x"]) * T + T * 0.5, float(cn["y"]) * T - 36.0)
		add_child(coin)
	for vd in data.get("vendors", []):
		var v := Vendor.new()
		v.setup(Vector2(float(vd["x"]) * T + T * 0.5, float(vd["y"]) * T))
		add_child(v)
	if data.get("vendors", []).is_empty() and _cartographer_room(String(data.get("region", "city"))) == String(data["id"]):
		# every region sells its own map (Dec 21): the cartographer waits on the floor by the way in
		var sp := spawn_position() + Vector2(0.0, PlayerController.HALF.y + 2.0)
		var dx := T * 3.0 if sp.x < room_size.x * 0.5 else -T * 3.0
		var at := Vector2(sp.x + dx, sp.y)
		var q := PhysicsRayQueryParameters2D.create(at - Vector2(0, T), at + Vector2(0, T * 0.5), WorldPhysics.LAYER_WORLD)
		if get_world_2d() != null and get_world_2d().direct_space_state.intersect_ray(q).is_empty():
			at = sp + Vector2(dx * 0.5, 0.0)   # no floor there: stand nearer the way in
		var cv := Vendor.new()
		cv.setup(at)
		add_child(cv)
	for lc in data.get("lecterns", []):
		var l := Lectern.new()
		l.setup(Vector2(float(lc["x"]) * T + T * 0.5, float(lc["y"]) * T))
		add_child(l)


func _on_completed(room_id: String) -> void:
	if room_id != String(data["id"]) or seal_body == null:
		return
	seal_body.queue_free()
	seal_body = null
	art.open_seal()


func spawn_position() -> Vector2:
	return Vector2(float(data["spawn"][0]) * T, float(data["spawn"][1]) * T - PlayerController.HALF.y - 2.0)


func teardown() -> void:
	puzzle.completed = true


func _rect(r: Array) -> Rect2:
	return Rect2(float(r[0]) * T, float(r[1]) * T, float(r[2]) * T, float(r[3]) * T)


## Layers painted at double resolution (taller than 1500 px) are drawn at half scale: same size on
## screen, sharper on high-density phones.
func _art_scale(tex: Texture2D) -> float:
	return 0.5 if tex.get_height() > 1500 else 1.0


## Each region re-lights the painted city layers: the Drowned Ink Archive is the same city seen
## through deep ink water, cold teal and darker, so the regions read apart at a glance.
const REGION_TINT := {"city": Color.WHITE, "archive": Color.WHITE, "press": Color.WHITE}
## Regions with their own painted layers (Assets/Art/Environment/<folder>); others use the city's.
var _tint := Color.WHITE


## Three painted layers of the City of Margins: far sky, page cliffs with houses, and hanging
## paper tags in front of the play layer. Falls back to drawn faint pages if the art is missing.
func _background() -> void:
	_tint = REGION_TINT.get(String(data.get("region", "city")), Color.WHITE)
	var pb := ParallaxBackground.new()
	pb.scroll_ignore_camera_zoom = true   # painted layers keep their size when the arena camera zooms out
	add_child(pb)
	var folder: String = RegionLook.ART.get(String(data.get("region", "city")), "CityOfMargins")
	if ArtLibrary.texture("Environment/%s/bg_far.png" % folder) == null:
		folder = "CityOfMargins"
	var far_tex := ArtLibrary.texture("Environment/%s/bg_far.png" % folder)
	if far_tex == null:
		var far := ParallaxLayer.new()
		far.motion_scale = Vector2(0.35, 0.35)
		pb.add_child(far)
		var pages := BackgroundPages.new()
		pages.area = room_size
		far.add_child(pages)
		return
	var view_h := 1080.0
	_layer(pb, far_tex, 0.12, -60.0 + 0.12 * maxf(room_size.y - view_h, 0.0) * 0.5)
	var lm := ArtLibrary.texture("Landmarks/%s.png" % String(data.get("region", "city")))
	if lm != null:   # the region's great building, far off, once (it does not repeat like the painted layers)
		var ll := ParallaxLayer.new()
		ll.motion_scale = Vector2(0.2, 0.2)
		pb.add_child(ll)
		var spr := Sprite2D.new()
		spr.texture = lm
		spr.centered = false
		var k := 1.1
		spr.scale = Vector2(k, k)
		spr.position = Vector2(960.0 + 0.2 * maxf(room_size.x * 0.5 - 960.0, 0.0) - lm.get_width() * k * 0.5,
			view_h * 0.62 - lm.get_height() * k * 0.95 + 0.2 * maxf(room_size.y - view_h, 0.0) * 0.5)   # its foot in the haze above the mid layer
		spr.modulate = Color(_tint, 0.9)
		ll.add_child(spr)
	var mid_tex := ArtLibrary.texture("Environment/%s/bg_mid.png" % folder)
	if mid_tex != null:
		_layer(pb, mid_tex, 0.4, view_h - mid_tex.get_height() * _art_scale(mid_tex) + 140.0 + 0.4 * maxf(room_size.y - view_h, 0.0))
	var fog_tex := ArtLibrary.texture("FX/fog_band.png")
	if fog_tex != null:   # a fog band drifting slowly sideways between the towers and the play layer
		var fog := _layer(pb, fog_tex, 0.6, view_h - 520.0 + 0.6 * maxf(room_size.y - view_h, 0.0))
		var tw := fog.create_tween().set_loops()
		tw.tween_property(fog, "motion_offset:x", -float(fog_tex.get_width()), 90.0).from(0.0)
	_dust()
	var near_tex := ArtLibrary.texture("Environment/%s/bg_near.png" % folder)
	if near_tex != null:
		var front := ParallaxBackground.new()
		front.layer = 5   # in front of the world, behind the HUD
		front.scroll_ignore_camera_zoom = true
		add_child(front)
		var l := _layer(front, near_tex, 1.25, -60.0)
		l.modulate = Color(1, 1, 1, 0.85)


## Floating motes across the whole room: warm lamp sparks and cool fog dust, drifting upward.
func _dust() -> void:
	var tex := ArtLibrary.texture("FX/dust_mote.png")
	if tex == null:
		return
	for warm in [false, true]:
		var p := CPUParticles2D.new()
		p.texture = tex
		p.amount = 26 if not warm else 12
		p.lifetime = 9.0
		p.preprocess = 9.0
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = room_size * 0.5
		p.position = room_size * 0.5
		p.direction = Vector2(0.3, -1.0)
		p.spread = 50.0
		p.gravity = Vector2(0.0, -6.0)
		p.initial_velocity_min = 6.0
		p.initial_velocity_max = 22.0
		p.scale_amount_min = 0.25
		p.scale_amount_max = 0.9
		var ramp := Gradient.new()
		var c := Color(1.0, 0.86, 0.55) if warm else Color(0.75, 0.92, 1.0)
		ramp.set_color(0, Color(c, 0.0))
		ramp.set_color(1, Color(c, 0.0))
		ramp.add_point(0.25, Color(c, 0.55))
		ramp.add_point(0.75, Color(c, 0.4))
		p.color_ramp = ramp
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		p.material = mat
		p.z_index = 40
		add_child(p)


func _layer(pb: ParallaxBackground, tex: Texture2D, motion: float, y: float) -> ParallaxLayer:
	var layer := ParallaxLayer.new()
	layer.motion_scale = Vector2(motion, motion)
	var k := _art_scale(tex)
	var w := tex.get_width() * k
	# A layer narrower than the screen left an empty band (half the screen dark on wide phones) when
	# the camera moved, because the engine repeats a layer only once. Lay enough copies side by side
	# to cover the widest phone (and the arena camera zoomed out) before it repeats.
	# Every other copy is mirrored, so a painting whose left and right edges differ still joins
	# without a hard vertical line where one copy meets the next (seen in the wide caverns).
	var copies := maxi(2, int(ceil(3200.0 / w)))
	copies += copies % 2
	layer.motion_mirroring = Vector2(w * copies, 0)
	pb.add_child(layer)
	for i in range(copies):
		var spr := Sprite2D.new()
		spr.texture = tex
		spr.centered = false
		spr.position = Vector2(w * i, y)
		spr.scale = Vector2(k, k)
		spr.flip_h = i % 2 == 1
		spr.modulate = _tint
		layer.add_child(spr)
	return layer


func _spikes(rect: Rect2) -> void:
	var a := WorldObjects.area_for(rect, WorldPhysics.LAYER_PLAYER)
	a.body_entered.connect(func(b: Node) -> void:
		if b is PlayerController:
			(b as PlayerController).hazard_hit())
	add_child(a)
	art.spikes.append(rect)


func _anchor(rect: Rect2) -> void:
	var a := WorldObjects.area_for(rect.grow(40.0), WorldPhysics.LAYER_PLAYER | WorldPhysics.LAYER_ENEMIES)
	a.body_entered.connect(func(b: Node) -> void:
		var tr: Variant = b.get("traveler")
		if tr is SeamTraveler2D:
			(tr as SeamTraveler2D).reset_gravity())
	add_child(a)
	art.anchors.append(rect)


func _goal(rect: Rect2) -> void:
	var a := WorldObjects.area_for(rect, WorldPhysics.LAYER_PLAYER)
	a.body_entered.connect(func(b: Node) -> void:
		if b is PlayerController:
			puzzle.reach_goal())
	add_child(a)
	art.goal = rect


func _boss(spec: Dictionary) -> void:
	var arena := BossArenaController.new()
	arena.room = self
	arena.inkwell_rect = _rect(spec["inkwell"])
	for s in spec.get("shelves", []):
		arena.shelf_rects.append(_rect(s))
	for sid in spec.get("shelf_seals", []):
		arena.shelf_seals.append(String(sid))
	add_child(arena)
	boss = BossController.new()
	boss.position = Vector2(float(spec["x"]) * T, float(spec["y"]) * T - BossController.HALF.y - 2.0)
	boss.arena = arena
	arena.boss = boss
	add_child(boss)
	puzzle.goal_requires_clear = true
	puzzle.register_enemy(boss)
