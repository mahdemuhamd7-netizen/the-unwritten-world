class_name Vendor
extends Node2D
## رسّامة الخرائط: the cartographer. She sits in a quiet corner of the city drawing what the hero
## has walked through, and sells him the map for golden ink. Standing next to her shows the shop
## button (HUD). Painted (tools/make_npcs.py): a tall hooded figure in a cloak sewn from old map
## scraps, a cracked vellum half-mask lit from below by the lantern on her quill-staff.

const ROBE := Color(0.24, 0.27, 0.42)
const ROBE_D := Color(0.15, 0.16, 0.28)
const PARCH := Color(0.93, 0.88, 0.76)
const INK := Color(0.08, 0.07, 0.15)
const GOLD := Color(0.96, 0.77, 0.34)

var _t := 0.0
var _near := false


func setup(pos: Vector2) -> void:
	position = pos
	z_index = 5
	var area := WorldObjects.area_for(Rect2(-180, -260, 360, 260), WorldPhysics.LAYER_PLAYER)
	area.body_entered.connect(func(b: Node) -> void:
		if b is PlayerController:
			_near = true
			EventBus.vendor_near.emit(true))
	area.body_exited.connect(func(b: Node) -> void:
		if b is PlayerController:
			_near = false
			EventBus.vendor_near.emit(false))
	add_child(area)


func _exit_tree() -> void:
	if _near:
		EventBus.vendor_near.emit(false)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var frames := ArtLibrary.frames("NPC", "cartographer")
	if frames.is_empty():
		_draw_fallback()
		return
	# warm lamplight on the ground and the wall behind her (the lantern hangs to her right)
	var flick := 0.85 + 0.15 * sin(_t * 9.0) * sin(_t * 3.7)
	draw_circle(Vector2(72, -150), 120.0, Color(1.0, 0.7, 0.35, 0.05 * flick))
	draw_circle(Vector2(72, -150), 60.0, Color(1.0, 0.78, 0.4, 0.07 * flick))
	var tex := ArtLibrary.frame_at(frames, _t, 3.0)
	var k := 0.82 / ArtLibrary.K   # a head and a half taller than the hero, not a giant
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
	draw_texture(tex, Vector2(-150, -292) * ArtLibrary.K)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _near:   # a gold diamond over her head: she can be spoken to
		var y := -228.0 + sin(_t * 4.0) * 5.0
		draw_colored_polygon(PackedVector2Array([Vector2(0, y - 12), Vector2(12, y), Vector2(0, y + 12), Vector2(-12, y)]), GOLD)
		draw_polyline(PackedVector2Array([Vector2(0, y - 12), Vector2(12, y), Vector2(0, y + 12), Vector2(-12, y), Vector2(0, y - 12)]), INK, 2.0, true)


## The old code drawing, used only if the painted frames are missing.
func _draw_fallback() -> void:
	var sway := sin(_t * 1.3) * 3.0
	# lantern glow on the ground and the wall behind her
	draw_circle(Vector2(78, -170), 90.0, Color(1.0, 0.75, 0.35, 0.07))
	draw_circle(Vector2(78, -170), 45.0, Color(1.0, 0.8, 0.4, 0.10))
	# robe
	var robe := PackedVector2Array([Vector2(-58, 0), Vector2(-34 + sway, -150), Vector2(34 + sway, -150), Vector2(58, 0)])
	draw_colored_polygon(robe, ROBE)
	draw_colored_polygon(PackedVector2Array([Vector2(-58, 0), Vector2(-34 + sway, -150), Vector2(-10 + sway, -150), Vector2(-20, 0)]), ROBE_D)
	var rr := robe.duplicate()
	rr.append(robe[0])
	draw_polyline(rr, INK, 4.0, true)
	# map scraps sewn on the robe
	for p: Array in [[Vector2(-30, -60), 0.15], [Vector2(12, -100), -0.2], [Vector2(18, -36), 0.1]]:
		draw_set_transform(p[0] + Vector2(sway * 0.5, 0), p[1], Vector2.ONE)
		draw_rect(Rect2(-14, -11, 28, 22), PARCH)
		draw_rect(Rect2(-14, -11, 28, 22), INK, false, 2.0)
		draw_polyline(PackedVector2Array([Vector2(-10, 4), Vector2(-3, -3), Vector2(4, 2), Vector2(10, -6)]), Color(INK, 0.6), 1.5, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# head: a rolled scroll lying sideways, two warm eyes
	var hc := Vector2(sway, -176)
	draw_rect(Rect2(hc + Vector2(-40, -20), Vector2(80, 40)), PARCH)
	draw_circle(hc + Vector2(-40, 0), 20.0, PARCH.darkened(0.08))
	draw_circle(hc + Vector2(40, 0), 20.0, PARCH.darkened(0.08))
	draw_arc(hc + Vector2(-40, 0), 20.0, 0.0, TAU, 24, INK, 3.0, true)
	draw_arc(hc + Vector2(40, 0), 20.0, 0.0, TAU, 24, INK, 3.0, true)
	draw_arc(hc + Vector2(-40, 0), 9.0, 0.0, TAU, 16, Color(INK, 0.6), 2.0, true)
	draw_line(hc + Vector2(-40, -20), hc + Vector2(40, -20), INK, 3.0)
	draw_line(hc + Vector2(-40, 20), hc + Vector2(40, 20), INK, 3.0)
	var blink := 0.15 if fmod(_t, 4.0) > 3.85 else 1.0
	for ex in [-12.0, 12.0]:
		draw_set_transform(hc + Vector2(ex, 2), 0.0, Vector2(1.0, blink))
		draw_circle(Vector2.ZERO, 6.0, Color(1.0, 0.85, 0.45))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# the quill staff and its lantern
	var hand := Vector2(44 + sway, -110)
	draw_line(Vector2(60, 0), Vector2(70 + sway, -230), INK, 6.0, true)
	draw_line(Vector2(60, 0), Vector2(70 + sway, -230), Color(0.45, 0.32, 0.2), 3.0, true)
	draw_colored_polygon(PackedVector2Array([Vector2(70 + sway, -230), Vector2(92 + sway, -262), Vector2(76 + sway, -226)]), PARCH)
	draw_circle(hand, 9.0, ROBE_D)
	var swing := sin(_t * 1.8) * 0.25
	var top := Vector2(70 + sway, -214)
	var lamp := top + Vector2(sin(swing), cos(swing)) * 40.0
	draw_line(top, lamp, INK, 2.0, true)
	draw_circle(lamp + Vector2(0, 10), 16.0, Color(1.0, 0.8, 0.4, 0.35))
	draw_rect(Rect2(lamp + Vector2(-9, 0), Vector2(18, 22)), Color(1.0, 0.86, 0.5))
	draw_rect(Rect2(lamp + Vector2(-9, 0), Vector2(18, 22)), INK, false, 2.5)
	# a little rolled map at her feet, the shop's sign
	draw_rect(Rect2(-100, -22, 40, 22), PARCH)
	draw_rect(Rect2(-100, -22, 40, 22), INK, false, 2.5)
	draw_circle(Vector2(-100, -11), 11.0, PARCH.darkened(0.1))
	draw_arc(Vector2(-100, -11), 11.0, 0.0, TAU, 16, INK, 2.5, true)
	draw_line(Vector2(-92, -6), Vector2(-66, -16), Color(0.8, 0.25, 0.2), 2.0, true)
	if _near:   # a gold diamond over her head: she can be spoken to
		var y := -226.0 + sin(_t * 4.0) * 5.0
		draw_colored_polygon(PackedVector2Array([Vector2(sway, y - 14), Vector2(sway + 14, y), Vector2(sway, y + 14), Vector2(sway - 14, y)]), GOLD)
