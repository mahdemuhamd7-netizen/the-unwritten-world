class_name CameraController
extends Camera2D
## Follows the player inside the room limits; can lock onto a whole arena (boss rooms).
## Smoothing makes every transit glide (about 0.25 s) instead of cutting.

var _shake := 0.0
var _shake_time := 0.0
var fixed := false
var fixed_center := Vector2.ZERO


func _ready() -> void:
	position_smoothing_enabled = true
	position_smoothing_speed = 8.0
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	make_current()


func setup_for_room(room_size: Vector2, lock_whole_room: bool) -> void:
	var view := get_viewport_rect().size
	limit_left = 0
	limit_top = 0
	limit_right = int(room_size.x)
	limit_bottom = int(room_size.y)
	if lock_whole_room:
		fixed = true
		fixed_center = room_size * 0.5
		var z := minf(view.x / room_size.x, view.y / room_size.y)
		zoom = Vector2(z, z)
		limit_left = -100000
		limit_top = -100000
		limit_right = 100000
		limit_bottom = 100000
	else:
		var z := maxf(1.0, maxf(view.x / room_size.x, view.y / room_size.y))
		zoom = Vector2(z, z)
	reset_smoothing()


func shake(amount: float, seconds: float) -> void:
	_shake = amount
	_shake_time = seconds


func _physics_process(delta: float) -> void:
	if fixed:
		global_position = fixed_center
	if _shake_time > 0.0:
		_shake_time -= delta
		offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake
	else:
		offset = Vector2.ZERO
