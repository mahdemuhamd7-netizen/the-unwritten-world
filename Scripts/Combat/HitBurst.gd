class_name HitBurst
extends Node2D
## A blow that hurts a boss: a white-gold star cut along the blade's direction, a ring that opens
## through it and ink thrown out behind. Frees itself after LIFE seconds.

const LIFE := 0.34

var dir := Vector2.RIGHT
var _t := 0.0
var _rays: Array[Vector2] = []


static func spawn(parent: Node, at: Vector2, from: Vector2, power := 1.0) -> void:
	var h := HitBurst.new()
	h.position = at
	h.dir = (at - from).normalized() if at.distance_to(from) > 1.0 else Vector2.DOWN
	h.scale = Vector2.ONE * power
	parent.add_child(h)
	InkFX.splash(parent, at, from, int(26 * power), Color(0.08, 0.07, 0.22), 820.0)
	InkFX.scraps(parent, at, int(5 * power))


func _ready() -> void:
	z_index = 58
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat
	for i in range(9):
		_rays.append(Vector2.from_angle(randf() * TAU) * randf_range(90.0, 190.0))


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var k := clampf(_t / LIFE, 0.0, 1.0)
	var out := 1.0 - pow(1.0 - k, 3.0)
	var a := 1.0 - k
	var side := dir.orthogonal()
	draw_circle(Vector2.ZERO, 90.0 * a, Color(1.0, 0.8, 0.45, 0.35 * a))
	for s in [[side, 210.0, 15.0], [dir, 120.0, 9.0]]:   # the cut across him, and a shorter one through him
		var d: Vector2 = (s[0] as Vector2) * float(s[1]) * (0.5 + out * 0.6)
		var w: Vector2 = (s[0] as Vector2).orthogonal() * float(s[2]) * a
		if w.length() > 0.5:
			draw_colored_polygon(PackedVector2Array([-d, w, d, -w]), Color(1.0, 0.96, 0.85, a))
	draw_arc(Vector2.ZERO, 30.0 + 150.0 * out, 0, TAU, 40, Color(1.0, 0.85, 0.55, 0.7 * a), 7.0 * a + 0.5, true)
	for r in _rays:
		draw_line(r * out * 0.7, r * out, Color(1.0, 0.88, 0.6, a), 4.0 * a + 0.5, true)
