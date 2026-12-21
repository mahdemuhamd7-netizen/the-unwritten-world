class_name CameraController
extends Camera2D
## Follows the player inside the room limits; can lock onto a whole arena (boss rooms).
## Smoothing makes every transit glide (about 0.25 s) instead of cutting.

var _shake := 0.0
var _shake_time := 0.0
var fixed := false
var fixed_center := Vector2.ZERO
var focus: Node2D = null   ## a guardian: the view leans toward it and pulls back so both fit
var focus_weight := 0.4
var base_zoom := 1.12


func _init() -> void:
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS   # before entering the tree: physics interpolation needs it


func _ready() -> void:
	position_smoothing_enabled = true
	position_smoothing_speed = 8.0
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
		if z >= MIN_ARENA_ZOOM:
			zoom = Vector2(z, z)
			limit_left = -100000
			limit_top = -100000
			limit_right = 100000
			limit_bottom = 100000
		else:   # a wide arena: fitting all of it made the hero a speck, so follow him at a readable size
			fixed = false
			zoom = Vector2(MIN_ARENA_ZOOM, MIN_ARENA_ZOOM)
			base_zoom = MIN_ARENA_ZOOM
			_centre_small(room_size, view / MIN_ARENA_ZOOM)
	else:
		# never zoom in: a narrow shaft or a low room used to be blown up to fill the screen, which
		# made the hero look bigger and hid the ledges above. The room is centred instead, and the
		# room draws stone around itself (Room._surround) so the edges read as rock, not void.
		# a little closer than 1:1 (Dec 21, the owner: the hero read too small on the phone); a
		# room smaller than the closer view is still centred, never blown up to fill the screen
		fixed = false
		zoom = Vector2(PLAY_ZOOM, PLAY_ZOOM)
		base_zoom = PLAY_ZOOM
		_centre_small(room_size, view / PLAY_ZOOM)
	reset_smoothing()


const PLAY_ZOOM := 1.12
const MIN_ARENA_ZOOM := 0.85


func _centre_small(room_size: Vector2, seen: Vector2) -> void:
	if room_size.x < seen.x:
		limit_left = int((room_size.x - seen.x) * 0.5)
		limit_right = limit_left + int(seen.x)
	if room_size.y < seen.y:
		limit_top = int((room_size.y - seen.y) * 0.5)
		limit_bottom = limit_top + int(seen.y)


func shake(amount: float, seconds: float) -> void:
	_shake = amount
	_shake_time = seconds


func _physics_process(delta: float) -> void:
	if fixed:
		global_position = fixed_center
	elif get_parent() is Node2D:
		var lean := Vector2.ZERO
		var z := base_zoom
		if is_instance_valid(focus):
			var gap := focus.global_position - (get_parent() as Node2D).global_position
			lean = Vector2(clampf(gap.x * focus_weight, -760.0, 760.0), clampf(gap.y * focus_weight * 0.5, -260.0, 160.0))
			z = clampf(base_zoom - absf(gap.x) / 4000.0, minf(0.88, base_zoom), base_zoom)
		position = position.lerp(lean, minf(1.0, delta * 2.5))
		zoom = zoom.lerp(Vector2(z, z), minf(1.0, delta * 1.5))
	if _shake_time > 0.0:
		_shake_time -= delta
		offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake
	else:
		offset = Vector2.ZERO
