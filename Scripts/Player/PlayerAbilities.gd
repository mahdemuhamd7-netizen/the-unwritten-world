class_name PlayerAbilities
extends Node
## Reading (slow time, reveal seams), writing (drag seam to seam), scraping (tap a related seam).
## Touch: tap the eye to start reading, drag from seam to seam with one finger; reading ends after
## a link is written, when the budget runs out, or on a second tap. Keyboard/mouse: hold read.
## Gamepad: hold the right shoulder, aim with the right stick, press attack on each seam.

const MAX_BUDGET := 6.0     ## real seconds of reading
const SLOW := 0.2
const PICK_RADIUS := 100.0

var player: PlayerController
var reading := false
var budget := MAX_BUDGET
var drag_from: SeamNode2D = null
var drag_index := -1
var cursor := Vector2.ZERO
var cursor_active := false
var _last_ms := 0


func _ready() -> void:
	_last_ms = Time.get_ticks_msec()


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	var real_dt := minf((now - _last_ms) / 1000.0, 0.1)
	_last_ms = now
	if get_tree().paused:
		return
	var want := (Input.is_action_pressed("read") or MobileInputManager.read_latched) and not player.dead
	if want and budget > 0.05 and not reading:
		_start()
	elif reading and (not want or budget <= 0.0):
		_stop()
	if reading:
		budget = maxf(budget - real_dt, 0.0)
		_gamepad_cursor(real_dt)
		SeamManager.preview_from = drag_from
	else:
		budget = minf(MAX_BUDGET, budget + real_dt * 0.75)
	EventBus.reading_changed.emit(reading, budget / MAX_BUDGET)
	if Input.is_action_just_pressed("cycle_type"):
		SeamManager.cycle_kind()


func _start() -> void:
	reading = true
	Engine.time_scale = SLOW
	SeamManager.set_reading(true)
	cursor = player.global_position
	cursor_active = false
	AudioManager.play("read")


func _stop() -> void:
	reading = false
	MobileInputManager.read_latched = false
	Engine.time_scale = 1.0
	SeamManager.set_reading(false)
	drag_from = null
	drag_index = -1
	cursor_active = false


func force_stop() -> void:
	if reading:
		_stop()


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _unhandled_input(event: InputEvent) -> void:
	if not reading:
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		var wp := _to_world(touch.position)
		if touch.pressed and drag_index == -1:
			var s := SeamManager.seam_near(wp, PICK_RADIUS)
			if s != null:
				drag_from = s
				drag_index = touch.index
				SeamManager.preview_to = wp
				get_viewport().set_input_as_handled()
		elif not touch.pressed and touch.index == drag_index:
			_finish(wp)
			drag_index = -1
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == drag_index:
			SeamManager.preview_to = _to_world(drag.position)


func _gamepad_cursor(real_dt: float) -> void:
	var aim := MobileInputManager.aim_vector()
	if aim.length() > 0.2:
		cursor_active = true
		cursor += aim * 1100.0 * real_dt
	if not cursor_active:
		return
	SeamManager.preview_to = cursor
	if Input.is_action_just_pressed("attack"):
		if drag_from == null:
			drag_from = SeamManager.seam_near(cursor, PICK_RADIUS * 1.3)
		else:
			_finish(cursor)


func _finish(world_pos: Vector2) -> void:
	if drag_from == null:
		return
	var target := SeamManager.seam_near(world_pos, PICK_RADIUS)
	if target == drag_from:
		if not SeamManager.scrape_at_seam(drag_from):
			pass   # no words on screen: the world shows it
	elif target != null:
		SeamManager.write_link(drag_from, target, SeamManager.current_kind, "player")
		MobileInputManager.read_latched = false   # the link is written: back to playing
	drag_from = null
	SeamManager.preview_from = null


func _to_world(screen_pos: Vector2) -> Vector2:
	return player.get_canvas_transform().affine_inverse() * screen_pos
