class_name InkCoin
extends Area2D
## أوراق ذهبية, golden pages: the currency. A small gold drop in the shape of the hero's head (a round drop with a
## hooked tip). Enemies spill a few when they fall; caches in the world hold more and are saved once
## taken. Drops pop out, fall, bounce once, then glide to the hero when he comes close.

const MAGNET := 220.0

var value := 1
var pickup_id := ""       ## set for caches, so each cache is taken once
var vel := Vector2.ZERO
var _t := 0.0
var _settled := false
var _taken := false


## Throws [param count] coins out of [param pos] into [param parent].
static func spill(parent: Node, pos: Vector2, count: int) -> void:
	for i in range(count):
		var c := InkCoin.new()
		c.position = pos
		c.vel = Vector2(randf_range(-260.0, 260.0), randf_range(-620.0, -380.0))
		parent.add_child.call_deferred(c)


func _ready() -> void:
	collision_layer = 0
	collision_mask = WorldPhysics.LAYER_PLAYER
	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 34.0
	cs.shape = sh
	add_child(cs)
	z_index = 40
	_t = randf() * TAU
	_settled = pickup_id != ""   # caches rest in place
	body_entered.connect(_on_body)


func _physics_process(delta: float) -> void:
	if _taken:
		return
	_t += delta
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player != null and _t > 0.5 and global_position.distance_to(player.global_position) < MAGNET:
		vel = vel.lerp((player.global_position - global_position).normalized() * 900.0, minf(1.0, delta * 8.0))
		position += vel * delta
	elif not _settled:
		vel.y += 2400.0 * delta
		var q := PhysicsRayQueryParameters2D.create(global_position, global_position + vel * delta + Vector2(0, 16))
		q.collision_mask = WorldPhysics.LAYER_WORLD
		var hit := get_world_2d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			position += vel * delta
		else:
			global_position = (hit["position"] as Vector2) - Vector2(0, 16)
			if absf(vel.y) > 300.0:
				vel = Vector2(vel.x * 0.5, -vel.y * 0.35)
			else:
				_settled = true
				vel = Vector2.ZERO
	queue_redraw()


func _on_body(b: Node) -> void:
	if _taken or not (b is PlayerController):
		return
	_taken = true
	if pickup_id != "":
		GameState.collect(pickup_id, "coins")
	GameState.add_coins(value)
	AudioManager.play("item_get", 1.6 + randf() * 0.3, -10.0)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.8, 1.8), 0.12)
	tw.parallel().tween_property(self, "modulate:a", 0.0, 0.12)
	tw.tween_callback(queue_free)


func _draw() -> void:
	# a golden page (Dec 21, the owner named the currency): a gilt leaf turning as it floats
	var k := 0.36 if value <= 1 else 0.5
	var bob := sin(_t * 3.0) * 3.0 if _settled else 0.0
	draw_circle(Vector2(0, bob), 26.0 * k / 0.36, Color(1.0, 0.8, 0.35, 0.14 + 0.06 * sin(_t * 4.0)))
	var frames := ArtLibrary.frames("Items", "golden_page")
	var tex := ArtLibrary.frame_at(frames, _t, 9.0)
	if tex == null:
		draw_circle(Vector2(0, bob), 11.0, Color(0.93, 0.72, 0.25))
		return
	var w := tex.get_width() * k
	draw_texture_rect(tex, Rect2(Vector2(-w * 0.5, bob - w * 0.5), Vector2(w, w)), false)
