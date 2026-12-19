class_name TelegraphLayer
extends Node2D
## Warnings for every boss attack, in world coordinates, above the darkness overlay.

var boss: BossController
var _t := 0.0


func _ready() -> void:
	top_level = true
	z_index = 62


func _process(delta: float) -> void:
	_t += delta
	global_position = Vector2.ZERO
	queue_redraw()


func _draw() -> void:
	if boss == null or not is_instance_valid(boss):
		return
	# the ink dripping from his head is always visible: in the dark phase it is how you find him
	var head := boss.global_position + Vector2(0, -BossController.HALF.y + 40.0)
	for i in range(3):
		var k := fmod(_t * 1.3 + i * 0.33, 1.0)
		draw_circle(head + Vector2(-20 + i * 20, 40 + k * 200.0), 5.0 * (1.0 - k) + 2.0, Color(0.35, 0.45, 1.0, 1.0 - k))
	if boss.fsm.state != "telegraph" or boss.current_attack == null:
		return
	var a := boss.current_attack
	var p := 1.0 - boss.fsm.time_left / maxf(a.telegraph, 0.01)
	var warn := Color(0.95, 0.35, 0.2, 0.25 + 0.5 * p)
	match a.id:
		"reed_sweep":
			var c := boss.global_position + Vector2(boss.facing * (BossController.HALF.x + 288.0), BossController.HALF.y - 60.0)
			draw_rect(Rect2(c - Vector2(288, 60), Vector2(576, 120)), Color(warn, 0.12 + 0.25 * p))
			draw_rect(Rect2(c - Vector2(288, 60), Vector2(576, 120)), warn, false, 3.0)
		"dot_slam":
			var r := 40.0 + 152.0 * p
			draw_set_transform(boss.attack_target, 0.0, Vector2(1.0, 0.3))
			draw_circle(Vector2.ZERO, r, Color(0.05, 0.05, 0.1, 0.55))
			draw_arc(Vector2.ZERO, 192.0, 0.0, TAU, 40, warn, 4.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"repeated_line":
			var dir_x := 1.0 if boss.heard_pos.x > boss.global_position.x else -1.0
			var y := boss.global_position.y + BossController.HALF.y - 70.0
			draw_line(Vector2(boss.global_position.x, y), Vector2(boss.global_position.x + dir_x * 800.0 * p, y), warn, 4.0)
		"grasp", "sink":
			draw_circle(boss.attack_target, 30.0 + 40.0 * p, Color(warn, 0.3))
			draw_arc(boss.attack_target, 160.0, 0.0, TAU, 32, warn, 5.0)
