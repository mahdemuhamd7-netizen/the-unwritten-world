class_name Door
extends StaticBody2D

var door_id := ""
var rect := Rect2()


func setup(p_id: String, p_rect: Rect2) -> void:
	door_id = p_id
	rect = p_rect
	collision_layer = WorldPhysics.LAYER_WORLD
	collision_mask = 0
	add_child(WorldObjects.rect_shape_node(rect))


func open() -> void:
	AudioManager.play("door")
	EventBus.door_opened.emit(door_id)
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.4)
	tw.tween_callback(queue_free)
	collision_layer = 0


func _draw() -> void:
	draw_rect(rect, Color(0.3, 0.2, 0.14))
	draw_rect(rect, Color(0.9, 0.75, 0.35), false, 4.0)
