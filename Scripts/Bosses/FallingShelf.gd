class_name FallingShelf
extends Node2D
## A bookshelf that falls in phase 2 and becomes solid ground, covering a seam.

var rect := Rect2()
var _y := -600.0
var _landed := false
var _speed := 0.0


func _ready() -> void:
	z_index = 30


func _physics_process(delta: float) -> void:
	if _landed:
		return
	_speed += WorldPhysics.GRAVITY_FALL * delta
	_y = minf(_y + _speed * delta, 0.0)
	var player := get_tree().get_first_node_in_group("player") as PlayerController
	var r := Rect2(rect.position + Vector2(0, _y), rect.size)
	if player != null and CombatSystem.rects_touch(r.get_center(), r.size * 0.5, player.global_position, PlayerController.HALF):
		player.take_hit(1.0, r.get_center())
	if _y >= 0.0:
		_landed = true
		var body := StaticBody2D.new()
		body.collision_layer = WorldPhysics.LAYER_WORLD
		body.add_child(WorldObjects.rect_shape_node(rect))
		add_child(body)
		if player != null and CombatSystem.rects_touch(rect.get_center(), rect.size * 0.5, player.global_position, PlayerController.HALF):
			player.global_position.y = rect.position.y - PlayerController.HALF.y - 2.0
		AudioManager.play("boss_slam", 1.3)
	queue_redraw()


func _draw() -> void:
	var r := Rect2(rect.position + Vector2(0, _y), rect.size)
	draw_rect(r, Color(0.32, 0.2, 0.12))
	for i in range(6):
		draw_rect(Rect2(r.position + Vector2(12 + i * 44, 10), Vector2(30, r.size.y - 20)), Color(0.55 + 0.05 * (i % 3), 0.3, 0.2))
