class_name TerrainSpark
extends Node2D
## Where the blade meets stone: steel on rock. A white-hot flash with a short cross of light, a
## spray of hot sparks (white heads, orange tails) that arc down under gravity and skip once off
## the surface, a few chips of rock, and a puff of stone dust. Frees itself after LIFE seconds.

const LIFE := 0.6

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
	for i in range(18):
		var a := base + randf_range(-1.25, 1.25)
		_sparks.append({"dir": Vector2(cos(a), sin(a)), "speed": randf_range(420.0, 1100.0), "len": randf_range(12.0, 30.0),
			"life": randf_range(0.25, 0.6), "w": randf_range(1.6, 3.2)})
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD   # sparks and flash glow over the dark rock
	material = mat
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
	if k < 0.3:   # the flash at the point of contact, with a short cross of light along the surface
		var f := 1.0 - k / 0.3
		var along := normal.orthogonal()
		draw_circle(Vector2.ZERO, 34.0 * f, Color(1.0, 0.75, 0.35, 0.28 * f))
		draw_circle(Vector2.ZERO, 12.0 * f, Color(1, 0.98, 0.9, 0.95 * f))
		draw_line(-along * 46.0 * f, along * 46.0 * f, Color(1, 0.95, 0.8, 0.8 * f), 3.0, true)
		draw_line(Vector2.ZERO, normal * 30.0 * f, Color(1, 0.95, 0.8, 0.6 * f), 2.0, true)
	for s in _sparks:
		var life := float(s["life"])
		if _t > life:
			continue
		var sk := _t / life
		var d: Vector2 = s["dir"]
		var p := d * float(s["speed"]) * _t * (1.0 - sk * 0.45) + gravity_dir * 900.0 * _t * _t
		if p.dot(normal) < 0.0:   # skip off the surface instead of entering the rock
			p -= normal * p.dot(normal) * 1.6
		var tail := p - d * float(s["len"]) * (1.0 - sk) - gravity_dir * 6.0 * sk
		var w := float(s["w"]) * (1.0 - sk * 0.6)
		draw_line(tail, p, Color(1.0, 0.45, 0.12, 0.85 * (1.0 - sk)), w + 1.5, true)   # orange tail
		draw_line(tail.lerp(p, 0.55), p, Color(1.0, 0.95, 0.75, 1.0 - sk), w, true)     # white-hot head
	for c in _chips:
		var p: Vector2 = c["pos"]
		var sz: float = c["size"]
		var r := float(c["spin"]) * _t
		var pts := PackedVector2Array()
		for i in range(4):
			pts.append(p + Vector2(sz, 0).rotated(r + i * TAU / 4.0 + (0.3 if i % 2 == 0 else 0.0)))
		draw_colored_polygon(pts, Color(0.3, 0.28, 0.34, a * 0.6))
