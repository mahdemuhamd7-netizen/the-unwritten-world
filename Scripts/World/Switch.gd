class_name Switch
extends Area2D
## A wax seal that opens a door when a projectile hits it.

signal triggered(opens: String)

var rect := Rect2()
var opens := ""
var on := false


func setup(p_rect: Rect2, p_opens: String) -> void:
	rect = p_rect
	opens = p_opens
	collision_layer = WorldPhysics.LAYER_TRIGGERS
	collision_mask = 0
	monitorable = true
	monitoring = false
	add_child(WorldObjects.rect_shape_node(rect))
	z_index = 20


func trigger() -> void:
	if on:
		return
	on = true
	AudioManager.play("switch")
	triggered.emit(opens)
	queue_redraw()


func _draw() -> void:
	var c := Color(0.95, 0.8, 0.3) if on else Color(0.75, 0.15, 0.12)
	draw_rect(rect, c)
	draw_circle(rect.get_center(), minf(rect.size.x, rect.size.y) * 0.3, Color(1, 1, 1, 0.5))
