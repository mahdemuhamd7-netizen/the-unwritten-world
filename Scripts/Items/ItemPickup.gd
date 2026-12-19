class_name ItemPickup
extends Area2D
## A collectible waiting in the world. Idle: floats, its frames shimmer, a halo pulses and motes rise
## so it can be spotted from far away. Touched: a short freeze, a flash, the item rises and spins,
## a ring spreads, ink bursts out, the banner shows its name, and the game saves.

var pickup_id := ""
var kind := "line"
var _t := 0.0
var _taken := false
var _reveal_t := -1.0
var _frames: Array[Texture2D] = []
var _color := Color.WHITE
var _motes: CPUParticles2D


func setup(p_id: String, p_kind: String, pos: Vector2) -> void:
	pickup_id = p_id
	kind = p_kind
	position = pos
	collision_layer = 0
	collision_mask = WorldPhysics.LAYER_PLAYER
	var cs := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 56.0
	cs.shape = shape
	add_child(cs)
	var info := ItemCatalog.info(kind)
	_color = info["color"]
	_frames = ArtLibrary.frames("Items", String(info["sprite"]))
	z_index = 45
	body_entered.connect(_on_body)
	_motes = CPUParticles2D.new()
	_motes.amount = 10
	_motes.lifetime = 1.8
	_motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_motes.emission_sphere_radius = 30.0
	_motes.direction = Vector2(0, -1)
	_motes.spread = 25.0
	_motes.gravity = Vector2(0, -30)
	_motes.initial_velocity_min = 10.0
	_motes.initial_velocity_max = 30.0
	_motes.scale_amount_min = 3.0
	_motes.scale_amount_max = 6.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(_color, 0.9))
	ramp.set_color(1, Color(_color, 0.0))
	_motes.color_ramp = ramp
	add_child(_motes)


func _process(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.01)
	_t += real
	if _reveal_t >= 0.0:
		_reveal_t += real
		if _reveal_t > 1.1:
			queue_free()
	queue_redraw()


func _on_body(b: Node) -> void:
	if _taken or not (b is PlayerController):
		return
	_taken = true
	_reveal_t = 0.0
	_motes.emitting = false
	GameState.collect(pickup_id, kind)
	(b as PlayerController).apply_upgrades()
	AudioManager.play("item_get")
	MobileInputManager.buzz(40)
	var info := ItemCatalog.info(kind)
	EventBus.item_collected.emit(kind, String(info["title"]), String(info["text"]))
	_burst(b as Node2D)
	# hit-stop: the world holds its breath for a moment
	Engine.time_scale = 0.05
	await get_tree().create_timer(0.15, true, false, true).timeout
	Engine.time_scale = 1.0


func _burst(target: Node2D) -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 28
	p.lifetime = 0.7
	p.spread = 180.0
	p.initial_velocity_min = 180.0
	p.initial_velocity_max = 420.0
	p.gravity = (target.global_position - global_position).normalized() * 900.0   # ink flies to the player
	p.scale_amount_min = 4.0
	p.scale_amount_max = 9.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(_color, 1.0))
	ramp.set_color(1, Color(0.1, 0.12, 0.3, 0.0))
	p.color_ramp = ramp
	p.z_index = 46
	add_child(p)
	p.emitting = true


func _draw() -> void:
	var bob := sin(_t * 2.2) * 8.0
	var pulse := 0.5 + 0.5 * sin(_t * 3.0)
	if _reveal_t < 0.0:
		draw_circle(Vector2(0, bob), 64.0 + pulse * 8.0, Color(_color, 0.10))
		draw_circle(Vector2(0, bob), 40.0, Color(_color, 0.16 + 0.08 * pulse))
		_draw_item(Vector2(0, bob), 0.0, 1.0, 1.0)
		return
	# reveal: flash, rise and spin, ring spreading out, then fade
	var r := _reveal_t
	if r < 0.12:
		draw_circle(Vector2.ZERO, 90.0, Color(1, 1, 1, 1.0 - r / 0.12))
	var ring_r := 40.0 + r * 420.0
	draw_arc(Vector2(0, -r * 60.0), ring_r, 0.0, TAU, 48, Color(_color, maxf(0.0, 0.8 - r)), 6.0)
	var spin := cos(minf(r / 0.8, 1.0) * TAU)
	var a := clampf(1.4 - r * 1.4, 0.0, 1.0)
	_draw_item(Vector2(0, -r * 90.0), 0.0, spin, a)


func _draw_item(at: Vector2, rot: float, sx: float, alpha: float) -> void:
	if _frames.is_empty():
		if kind.begins_with("tool_"):
			ToolArt.draw(self, kind.substr(5), at, 1.4 * maxf(absf(sx), 0.2), alpha)
		else:
			draw_circle(at, 24.0, Color(_color, alpha))
		return
	var tex := ArtLibrary.frame_at(_frames, _t, 4.0)
	var sc := 0.5 / ArtLibrary.K
	draw_set_transform(at, rot, Vector2(sc * sx, sc))
	draw_texture(tex, Vector2(-80, -80) * ArtLibrary.K, Color(1, 1, 1, alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
