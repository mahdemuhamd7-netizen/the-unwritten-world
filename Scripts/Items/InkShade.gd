class_name InkShade
extends Node2D
## The golden ink the hero carried when he fell, left as a glowing pool where he dropped.
## Touch it to take everything back; fall again before that and it is gone.

var _t := 0.0
var _taken := false


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _taken:
		return
	var p := get_tree().get_first_node_in_group("player") as PlayerController
	if p != null and not p.dead and p.global_position.distance_to(global_position) < 70.0:
		_taken = true
		GameState.recover_coins()
		AudioManager.play("item_get", 1.2)
		InkFX.splash(get_parent(), position, position + Vector2(0, 40), 14, Color(1.0, 0.8, 0.3), 420.0)
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector2(1.6, 0.1), 0.3)
		tw.parallel().tween_property(self, "modulate:a", 0.0, 0.3)
		tw.tween_callback(queue_free)


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(_t * 3.0)
	draw_circle(Vector2(0, -10), 46.0 + pulse * 8.0, Color(1.0, 0.75, 0.25, 0.12))
	draw_set_transform(Vector2(0, 8), 0.0, Vector2(1.0, 0.3))
	draw_circle(Vector2.ZERO, 34.0, Color(0.95, 0.68, 0.2, 0.85))
	draw_circle(Vector2(-6, -4), 20.0, Color(1.0, 0.9, 0.55, 0.9))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i in range(5):   # drops rising and falling back into the pool
		var k := fmod(_t * 0.7 + i * 0.21, 1.0)
		var x := sin(i * 2.3) * 22.0
		draw_circle(Vector2(x, 4.0 - sin(k * PI) * (30.0 + i * 6.0)), 4.0 - k * 2.0, Color(1.0, 0.82, 0.35, 1.0 - k * 0.5))
