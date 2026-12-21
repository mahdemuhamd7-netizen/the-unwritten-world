class_name Clutter
extends Node2D
## Breakable things people left standing about: ink pots, piles of books, tied scrolls. They rattle
## when the hero passes and burst under the sword. Not enemies and not solid: no hurtbox (so they
## can never be used to bounce over a puzzle), nothing drops, and they stand again on the next visit.

const INK := Color(0.05, 0.04, 0.09)

var region := "city"
var tops: Array[Dictionary] = []     ## open walkable faces {y, x0, x1}
var keep_clear: Array[float] = []    ## x of things that must stay visible: seams, lecterns, pickups
var _items: Array[Dictionary] = []   ## {pos, kind, k, rot, vel, shade}
var _light := Color.WHITE
var _dark := Color.BLACK
var _player: Node2D


func _ready() -> void:
	add_to_group(Foliage.GROUP)
	add_to_group(Foliage.SWAY_GROUP)
	z_index = 1
	var look: Array = RegionLook.FOLIAGE.get(region, RegionLook.FOLIAGE["city"])
	_dark = Color(String(look[1]))
	_light = Color(String(look[2]))


func place(seed_text: String) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(seed_text + "clutter")
	for f in tops:
		var x := float(f["x0"]) + r.randf_range(90.0, 420.0)
		while x < float(f["x1"]) - 60.0:
			if keep_clear.all(func(k: float) -> bool: return absf(k - x) > 150.0):
				for i in range(r.randi_range(1, 3)):
					var px := x + i * 46.0
					if px < float(f["x1"]) - 30.0:
						_items.append({"pos": Vector2(px, float(f["y"]) + 3.0), "kind": r.randi() % 3, "k": r.randf_range(0.8, 1.2), "rot": 0.0, "vel": 0.0, "shade": r.randf()})
			x += r.randf_range(420.0, 1100.0)
	queue_redraw()


func count() -> int:
	return _items.size()


func gust(at: Vector2, radius: float, strength: float) -> void:
	var c := to_local(at)
	for it in _items:
		var p: Vector2 = it["pos"]
		if p.distance_to(c) < radius:
			it["vel"] = float(it["vel"]) + signf(p.x - c.x + 0.01) * strength * 0.5


## The sword sweeps [param rect] (global): everything standing in it bursts. Returns how many.
func cut(rect: Rect2) -> int:
	var local := Rect2(to_local(rect.position), rect.size).grow(12.0)
	var n := 0
	for it in _items:
		var c: Vector2 = (it["pos"] as Vector2) - Vector2(0, 26)
		if not local.has_point(c):
			continue
		it["kind"] = -1
		n += 1
		InkFX.scraps(get_parent(), c, 7, Color(0.93, 0.88, 0.76).lerp(_light, 0.3))
		InkFX.splash(get_parent(), c, c + Vector2(0, 30), 9, _dark.lerp(_light, 0.25), 460.0)
	if n > 0:
		_items = _items.filter(func(it: Dictionary) -> bool: return int(it["kind"]) >= 0)
		AudioManager.play("brittle", 1.5, -8.0)
		InkFX.hit_stop(get_tree(), 0.03)
		queue_redraw()
	return n


func _process(frame: float) -> void:
	var delta := minf(frame, 1.0 / 30.0)   # a stiff spring blows up on a long frame
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
	var pp := to_local(_player.global_position) if _player != null else Vector2(-1e9, -1e9)
	var moved := false
	for it in _items:
		var p: Vector2 = it["pos"]
		if absf(p.x - pp.x) < 34.0 and absf(p.y - pp.y) < 90.0 and absf(float(it["vel"])) < 0.4 and (_player as CharacterBody2D).velocity.length() > 160.0:
			it["vel"] = signf(p.x - pp.x + 0.01) * 1.6
		if float(it["vel"]) == 0.0 and float(it["rot"]) == 0.0:
			continue
		it["vel"] = float(it["vel"]) - (float(it["rot"]) * 260.0 + float(it["vel"]) * 5.0) * delta
		it["rot"] = clampf(float(it["rot"]) + float(it["vel"]) * delta, -0.3, 0.3)
		if absf(float(it["vel"])) < 0.02 and absf(float(it["rot"])) < 0.002:
			it["vel"] = 0.0
			it["rot"] = 0.0
		moved = true
	if moved:
		queue_redraw()


func _draw() -> void:
	for it in _items:
		var k := float(it["k"])
		var base := _dark.lerp(_light, 0.28 + 0.2 * float(it["shade"]))
		draw_set_transform(it["pos"], float(it["rot"]), Vector2(k, k))
		match int(it["kind"]):
			0:   # an ink pot with a spill down one side
				_shape(PackedVector2Array([Vector2(-20, 0), Vector2(-25, -18), Vector2(-18, -36), Vector2(-10, -41), Vector2(10, -41), Vector2(18, -36), Vector2(25, -18), Vector2(20, 0)]), base)
				_shape(PackedVector2Array([Vector2(-14, -41), Vector2(-14, -49), Vector2(14, -49), Vector2(14, -41)]), base.lightened(0.15))
				draw_line(Vector2(9, -46), Vector2(12, -20), INK, 5.0, true)
				draw_line(Vector2(-15, -30), Vector2(-18, -16), Color(_light, 0.6), 3.0, true)
			1:   # a pile of books
				for i in range(3):
					var o := [0.0, -5.0, 4.0][i] as float
					var w := [27.0, 24.0, 20.0][i] as float
					_shape(PackedVector2Array([Vector2(o - w, -i * 15), Vector2(o - w, -i * 15 - 15), Vector2(o + w, -i * 15 - 15), Vector2(o + w, -i * 15)]), base.lerp([Color(0.5, 0.16, 0.18), Color(0.16, 0.32, 0.34), Color(0.5, 0.38, 0.16)][i] as Color, 0.45))
					draw_line(Vector2(o + w - 3.0, -i * 15 - 8), Vector2(o - w + 12.0, -i * 15 - 8), Color(0.93, 0.88, 0.76, 0.75), 4.0)
			_:   # rolled scrolls standing in a bundle
				for i in range(3):
					var x := -13.0 + i * 13.0
					var h := [46.0, 58.0, 42.0][i] as float
					_shape(PackedVector2Array([Vector2(x - 7, 0), Vector2(x - 7, -h), Vector2(x + 7, -h - 3), Vector2(x + 7, 0)]), Color(0.86, 0.8, 0.66).lerp(base, 0.3))
				draw_line(Vector2(-21, -19), Vector2(21, -17), Color(0.55, 0.14, 0.18), 5.0)
	draw_set_transform(Vector2.ZERO)


func _shape(pts: PackedVector2Array, col: Color) -> void:
	draw_colored_polygon(pts, col)
	draw_polyline(pts + PackedVector2Array([pts[0]]), INK, 2.5, true)
