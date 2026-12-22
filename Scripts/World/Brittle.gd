class_name Brittle
extends StaticBody2D
## Brittle parchment / sealed wood: breaks only when hit faster than its threshold (GDD 5).

var rect := Rect2()
var threshold := 1300.0
var seams: Array[SeamNode2D] = []
var _broken := false
var _strain := 0.0   ## 0..1: how close a fall through its seam has come to breaking it (cracks show it)


func setup(p_rect: Rect2, p_threshold: float) -> void:
	rect = p_rect
	threshold = p_threshold
	collision_layer = WorldPhysics.LAYER_WORLD
	collision_mask = 0
	add_child(WorldObjects.rect_shape_node(rect))
	z_index = 5


func attach_seam(s: SeamNode2D) -> void:
	seams.append(s)
	s.set_meta("brittle", self)


## A fall through its seam that did not break it: it creaks and cracks, so the player sees that
## more speed will do it (Dec 22, the owner was stuck looping above the sealed vellum).
func strain(ratio: float) -> void:
	if _broken or ratio <= _strain + 0.05:
		return
	_strain = clampf(ratio, 0.0, 1.0)
	AudioManager.play("brittle", 0.7 + 0.4 * _strain, -10.0 + 6.0 * _strain)
	InkFX.splash(get_parent(), rect.get_center(), rect.get_center() + Vector2(0, 80), int(4 + 8 * _strain), Color(0.85, 0.75, 0.55), 260.0)
	queue_redraw()


func try_break(speed_into: float) -> bool:
	if _broken or speed_into < threshold:
		return false
	_broken = true
	collision_layer = 0   # the body falls on through this very frame
	for s in seams:
		if is_instance_valid(s):
			s.queue_free()
	AudioManager.play("brittle")
	EventBus.brittle_broken.emit(rect.get_center())
	var p := CPUParticles2D.new()
	p.position = rect.get_center()
	p.amount = 40
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = 0.9
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = rect.size * 0.5
	p.direction = Vector2.DOWN
	p.spread = 70.0
	p.initial_velocity_min = 200.0
	p.initial_velocity_max = 500.0
	p.gravity = Vector2(0, 1800)
	p.scale_amount_min = 6.0
	p.scale_amount_max = 14.0
	p.color = Color(0.85, 0.75, 0.55)
	var bit := ArtLibrary.texture("FX/paper_bit.png")
	if bit != null:
		p.texture = bit
		p.scale_amount_min = 0.4
		p.scale_amount_max = 0.9
		p.color = Color(1, 1, 1)
	get_parent().add_child(p)
	p.emitting = true
	get_tree().create_timer(1.5).timeout.connect(p.queue_free)
	queue_free()
	return true


func _draw() -> void:
	var col := Color(0.86, 0.76, 0.55) if threshold < 2000.0 else Color(0.7, 0.55, 0.35)
	draw_rect(rect, col)
	draw_rect(rect, Color(0.4, 0.28, 0.15), false, 3.0)
	var n := int(rect.size.x / 32.0)
	for i in range(n):
		var x := rect.position.x + 16.0 + i * 32.0
		draw_line(Vector2(x, rect.position.y + 8.0), Vector2(x + 10.0, rect.end.y - 8.0), Color(0.4, 0.28, 0.15, 0.6), 2.0)
	if threshold >= 2000.0:
		draw_circle(rect.get_center(), 14.0, Color(0.7, 0.1, 0.1))
	if _strain > 0.0:   # cracks spreading out from the seal
		var c := rect.get_center()
		for i in range(7):
			var a := -PI * (i + 0.5) / 7.0 + PI
			var reach := rect.size.x * 0.5 * _strain * (0.6 + 0.4 * sin(i * 2.7))
			var mid := c + Vector2(cos(a) * reach * 0.5, sin(a) * rect.size.y * 0.3)
			draw_polyline(PackedVector2Array([c, mid, c + Vector2(cos(a) * reach, sin(a) * rect.size.y * 0.45)]), Color(0.15, 0.08, 0.04), 3.0)
