class_name InkFX
extends RefCounted
## Shared hit and death effects for creatures: ink splashes, paper scraps, a brief hit-stop.
## Each effect is a one-shot CPUParticles2D that frees itself.


## A splash of ink drops thrown away from [param from] (or in all directions when from == pos).
static func splash(parent: Node, pos: Vector2, from: Vector2, amount := 14, col := Color(0.08, 0.07, 0.18), speed := 520.0) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var p := CPUParticles2D.new()
	p.position = pos
	p.amount = amount
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = 0.55
	p.direction = (pos - from).normalized() if pos.distance_to(from) > 1.0 else Vector2.UP
	p.spread = 55.0 if pos.distance_to(from) > 1.0 else 180.0
	p.gravity = Vector2(0, 1400)
	p.initial_velocity_min = speed * 0.45
	p.initial_velocity_max = speed
	p.scale_amount_min = 4.0
	p.scale_amount_max = 10.0
	var ramp := Gradient.new()
	ramp.set_color(0, col)
	ramp.set_color(1, Color(col, 0.0))
	p.color_ramp = ramp
	p.z_index = 57
	parent.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


## Torn paper scraps that flutter down slowly.
static func scraps(parent: Node, pos: Vector2, amount := 8, col := Color(0.93, 0.88, 0.76)) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var p := CPUParticles2D.new()
	p.position = pos
	p.amount = amount
	p.one_shot = true
	p.explosiveness = 0.9
	p.lifetime = 1.3
	p.direction = Vector2.UP
	p.spread = 120.0
	p.gravity = Vector2(0, 300)
	p.initial_velocity_min = 120.0
	p.initial_velocity_max = 380.0
	p.angular_velocity_min = -540.0
	p.angular_velocity_max = 540.0
	p.damping_min = 80.0
	p.damping_max = 160.0
	p.scale_amount_min = 7.0
	p.scale_amount_max = 14.0
	var ramp := Gradient.new()
	ramp.set_color(0, col)
	ramp.set_color(1, Color(col, 0.0))
	p.color_ramp = ramp
	p.z_index = 57
	parent.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


## A very short freeze so blows land with weight (real time, so it never sticks).
static func hit_stop(tree: SceneTree, seconds := 0.045) -> void:
	if Engine.time_scale < 0.99:
		return   # already slowed (reading or a parry)
	Engine.time_scale = 0.05
	tree.create_timer(seconds, true, false, true).timeout.connect(func() -> void:
		if Engine.time_scale < 0.99 and not SeamManager.reading:
			Engine.time_scale = 1.0)
