class_name Turret
extends Node2D
## A guard tower fixed in the wall. It cannot be destroyed; its ink balls are the puzzle's tool.

var direction := Vector2.RIGHT
var period := 1.6
var speed := 600.0
var _t := 0.5


func _physics_process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = period
		var p := Projectile2D.new()
		p.velocity = direction * speed
		p.global_position = global_position + direction * 26.0
		p.team = "enemy"
		get_parent().add_child(p)
		AudioManager.play("shoot")
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 24.0, Color(0.25, 0.22, 0.3))
	draw_line(Vector2.ZERO, direction * 34.0, Color(0.15, 0.12, 0.18), 12.0)
	var warn := clampf(1.0 - _t / 0.4, 0.0, 1.0)
	draw_circle(direction * 30.0, 8.0, Color(0.9, 0.3, 0.2, warn))
