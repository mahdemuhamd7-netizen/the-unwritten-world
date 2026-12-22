class_name Lectern
extends Area2D
## The reading stand: a save point. Standing by it shows the rest button; resting restores your
## health, saves the journey and makes it the place you return to. The candle flickers and a page lifts now and then.

var _t := 0.0
var _frames: Array[Texture2D] = []
var _used := 0.0


func setup(pos: Vector2) -> void:
	position = pos
	collision_layer = 0
	collision_mask = WorldPhysics.LAYER_PLAYER
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(140, 160)
	cs.shape = shape
	cs.position = Vector2(0, -80)
	add_child(cs)
	z_index = 5
	_frames = ArtLibrary.frames("Items", "lectern")
	body_entered.connect(func(b: Node) -> void:
		if b is PlayerController:
			EventBus.lectern_near.emit(self))
	body_exited.connect(func(b: Node) -> void:
		if b is PlayerController:
			EventBus.lectern_near.emit(null))


func _exit_tree() -> void:
	EventBus.lectern_near.emit(null)


func _process(delta: float) -> void:
	_t += delta
	_used = maxf(0.0, _used - delta)
	queue_redraw()


## Called by the rest button (HUD).
func rest(p: PlayerController) -> void:
	if _used > 0.0:
		return
	for b in get_tree().get_nodes_in_group("boss"):   # no rest while a guardian is fighting
		if b is RegionBoss and (b as RegionBoss).state != RegionBoss.S.INTRO and (b as RegionBoss).state != RegionBoss.S.DEAD:
			return
	_used = 3.0
	p.health.heal(999.0)
	p.spawn_point = p.global_position
	EventBus.lectern_rested.emit(p.position)
	AudioManager.play("goal", 0.8)
	GameState.refill_tools()
	GameState.save_game()


func _draw() -> void:
	var glow := 0.5 + 0.5 * sin(_t * 9.0) * sin(_t * 3.3)
	# candle glow: soft rings centred on the flame (one flat disc read as a grey blot on cold skies)
	var flame := Vector2(37, -152)
	for i in range(5):
		var rr := (16.0 + i * 15.0) * (1.0 + glow * 0.08)
		draw_circle(flame, rr, Color(1.0, 0.78, 0.4, (0.09 + 0.03 * glow) * (1.0 - i / 5.0)))
	if _used > 0.0:
		draw_circle(Vector2(0, -90), 90.0 * (1.0 - _used / 3.0) + 40.0, Color(1.0, 0.9, 0.6, _used / 6.0))
	if _frames.is_empty():
		draw_rect(Rect2(-40, -110, 80, 110), Color(0.5, 0.33, 0.2))
		return
	var tex := ArtLibrary.frame_at(_frames, _t, 6.0)
	var sc := 0.75 / ArtLibrary.K
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(sc, sc))
	draw_texture(tex, Vector2(-96, -248) * ArtLibrary.K)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
