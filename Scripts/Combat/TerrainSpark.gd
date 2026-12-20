class_name TerrainSpark
extends Node2D
## Where the blade meets stone: a short white-gold flash, sparks thrown back off the surface and a
## few chips of rock that fall under gravity. Frees itself after LIFE seconds.

const LIFE := 0.45

var normal := Vector2.UP
var gravity_dir := Vector2.DOWN
var _t := 0.0
var _sparks: Array[Dictionary] = []
var _chips: Array[Dictionary] = []


func setup(at: Vector2, surface_normal: Vector2, g: Vector2) -> void:
	global_position = at
	normal = surface_normal.normalized() if surface_normal != Vector2.ZERO else Vector2.UP
	gravity_dir = g
	z_index = 45
	var base := normal.angle()
	for i in range(9):
		var a := base + randf_range(-1.1, 1.1)
		_sparks.append({"dir": Vector2(cos(a), sin(a)), "speed": randf_range(380.0, 820.0), "len": randf_range(10.0, 24.0)})
	for i in range(5):
		var a := base + randf_range(-0.9, 0.9)
		_chips.append({"vel": Vector2(cos(a), sin(a)) * randf_range(120.0, 320.0), "pos": Vector2.ZERO,
			"size": randf_range(3.0, 7.0), "spin": randf_range(-12.0, 12.0)})


func _process(delta: float) -> void:
	_t += delta
	for c in _chips:
		c["vel"] = (c["vel"] as Vector2) + gravity_dir * 1500.0 * delta
		c["pos"] = (c["pos"] as Vector2) + (c["vel"] as Vector2) * delta
	if _t >= LIFE:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var k := _t / LIFE
	var a := 1.0 - k
	if k < 0.35:   # the flash at the point of contact
		var f := 1.0 - k / 0.35
		draw_circle(Vector2.ZERO, 26.0 * f, Color(1.0, 0.92, 0.6, 0.35 * f))
		draw_circle(Vector2.ZERO, 9.0 * f, Color(1, 1, 1, 0.9 * f))
	for s in _sparks:
		var d: Vector2 = s["dir"]
		var p := d * float(s["speed"]) * _t * (1.0 - k * 0.5) + gravity_dir * 300.0 * _t * _t
		var tail := p - d * float(s["len"]) * (1.0 - k)
		draw_line(tail, p, Color(1.0, 0.85, 0.45, a), 3.0, true)
	for c in _chips:
		var p: Vector2 = c["pos"]
		var sz: float = c["size"]
		var r := float(c["spin"]) * _t
		var pts := PackedVector2Array()
		for i in range(4):
			pts.append(p + Vector2(sz, 0).rotated(r + i * TAU / 4.0 + (0.3 if i % 2 == 0 else 0.0)))
		draw_colored_polygon(pts, Color(0.12, 0.1, 0.16, a))
