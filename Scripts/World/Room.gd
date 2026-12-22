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
var architecture: Architecture
var boss: BossController
var grand: GrandBoss      ## the boss of any other region, gone once he has been beaten
var walls: Array[BreakWall] = []   ## stone across a passage (breakable, or solid for now)


func build(p_data: Dictionary) -> void:
	data = p_data
	room_size = Vector2(float(data["size"][0]), float(data["size"][1])) * T
	var kinds: Array[int] = []
	for k in data.get("types", []):
		var id := WorldPhysics.kind_from_name(String(k))
		# the basic relation always; the others only once the player has found their seal
		if id >= 0 and (id == SurfaceResolver.Kind.CONTINUITY or GameState.is_unlocked(id)):
			kinds.append(id)
		if id == SurfaceResolver.Kind.CONTINUITY:   # the found exit-kinds work wherever the basic link does
			for extra in GameState.equipped_kinds():
				if extra >= SurfaceResolver.Kind.REBOUND and not kinds.has(extra):
					kinds.append(extra)
	if kinds.is_empty() and not (data.get("types", []) as Array).is_empty():
		kinds.append(SurfaceResolver.Kind.CONTINUITY)
	var ink := int(data.get("ink", 1))
	if not data.has("goal"):
		ink += GameState.ink_vessels   # extra ink only where it cannot short-cut a puzzle
	SeamManager.reset_room(ink, kinds)
	puzzle.room_id = String(data["id"])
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
			cr.position = Vector2(float(e["x"]) * T, float(e["y"]) * T - (0.0 if cr.flies() else Creature.HALF.y * cr.size + 2.0))
			add_child(cr)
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
	_walls()
	_enemy_walls()
	_pickups()
	_surround()
	_foliage(region)
	if data.has("guide"):
		var g := LinkGuide.new()
		g.room = self
		g.pair = data["guide"]
		add_child(g)


## The openings of this room: Array of {side, at, len, to, wall?, requires?} (tools/make_rooms.py).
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
	if Arena.has(data):   # a boss of the later regions is met in a hall of his own
		var hall := Arena.new()
		hall.region = String(data["boss"]["type"])
		hall.room_size = room_size
		hall.floor_y = float(data["boss"]["y"]) * T
		add_child(hall)
	else:
		var arch := Architecture.new()   # the kingdom's built stone behind the play
		arch.room_size = room_size
		arch.region = region
		arch.seed_text = String(data["id"])
		arch.solids = art.solids
		add_child(arch)
		architecture = arch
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
	_life(region, f.tops)
	_props(region, f.tops)


## Everything that lives, stands about or blows through the room.
func _life(region: String, tops: Array[Dictionary]) -> void:
	var weather := Weather.new()
	weather.region = region
	add_child(weather)
	var inside: Array[Dictionary] = []
	for t in tops:
		if float(t["y"]) > T * 2.0:   # not the ledge above the ceiling
			inside.append(t)
	var clutter := Clutter.new()
	clutter.region = region
	clutter.tops = inside
	for s in data["seams"]:
		for k in range(int(float(s["len"])) + 1):
			clutter.keep_clear.append((float(s["x"]) + k) * T)
	for key in ["lecterns", "vendors", "pickups", "coins"]:
		for o in data.get(key, []):
			clutter.keep_clear.append((float(o["x"]) + 0.5) * T)
	clutter.keep_clear.append(float(data["spawn"][0]) * T)
	if not data.has("boss"):
		add_child(clutter)
		clutter.place(String(data["id"]))
	else:
		clutter.free()   # the arena floor is his: nothing may hide a telegraph
	var life := Wildlife.new()
	life.region = region
	life.tops = inside
	life.air = Rect2(Vector2(T, T), room_size - Vector2(T, T) * 3.0)
	add_child(life)
	if architecture == null:   # a boss's own hall has no lanterns
		life.populate(String(data["id"]))
		return
	# the lanterns are known once the arches have drawn themselves
	architecture.built.connect(func() -> void:
		life.lamps = architecture.lamp_positions()
		life.populate(String(data["id"])), CONNECT_ONE_SHOT)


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
	var pr := Props.new()
	pr.region = region
	pr.z_index = 1
	pr.place(tops, keep, String(data["id"]))
	add_child(pr)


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


## Passages closed by stone (link keys "wall" and "requires"): see BreakWall.
func _walls() -> void:
	var beaten := data.has("boss") and GameState.is_room_completed(String(data["id"]))
	for l in links():
		var id := "%s>%s" % [data["id"], l["to"]]
		var waits: bool = l.has("requires") and not GameState.is_unlocked(WorldPhysics.kind_from_name(String(l["requires"])))
		var stands: bool = bool(l.get("wall", false)) and not beaten and not GameState.broken_walls.has(id)
		if not waits and not stands:
			continue
		var w := BreakWall.new()
		w.setup(opening_rect(l), waits or data.has("boss"))
		w.tex = art._wall
		w.tint = art.modulate
		w.broken.connect(func() -> void: GameState.break_wall(id))
		add_child(w)
		walls.append(w)


## Whoever comes in from the far side of a wall is already through it.
func clear_way(at: Vector2) -> void:
	for w in walls:
		if w.rect.grow(T).has_point(at):
			w.broken.emit()   # remembered, so it is open from now on
			w.queue_free()
	walls = walls.filter(func(w: BreakWall) -> bool: return not w.is_queued_for_deletion())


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
	for lc in data.get("lecterns", []):
		var l := SavePoint.new()
		l.setup(Vector2(float(lc["x"]) * T + T * 0.5, float(lc["y"]) * T))
		add_child(l)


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
	var sky := ParallaxLayer.new()
	sky.motion_scale = Vector2(0.2, 0.2)
	pb.add_child(sky)
	var far_life := FarLife.new()
	far_life.region = String(data.get("region", "city"))
	sky.add_child(far_life)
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
	add_child(a)   # nothing is drawn: the room just remembers that it was crossed


func _boss(spec: Dictionary) -> void:
	var who := String(spec["type"])
	if who != "blind_calligrapher":
		if not GameState.bosses_defeated.has("boss_" + who):
			grand = FoldBoss.new() if who == "folded" else GrandBoss.new()
			grand.setup(who, self)
			add_child(grand)
		return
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
	boss.defeated.connect(func() -> void:
		for w in walls:
			w.crack())
	arena.boss = boss
	add_child(boss)
	puzzle.register_enemy(boss)
