class_name PlayerVisual
extends Node2D
## مِداد's frames come from Assets/Art/Characters/Midad (tools/make_art.py), drawn at 2x and shown at 0.5.
## If the frames are missing, the older drawn figure is used instead.

const FOLDER := "Characters/Midad"
const SCALE := 0.5 / ArtLibrary.K
const FPS := {"idle": 8.0, "run": 16.0, "jump": 14.0, "fall": 10.0, "land": 20.0, "attack": 32.0, "attack_down": 24.0, "read": 6.0, "hurt": 16.0, "death": 12.0}
const ONE_SHOT := ["jump", "land", "attack", "attack_down", "hurt", "death"]

var player: PlayerController
var _slash_t := 0.0
var _slash_off := Vector2.ZERO
var _slash_size := Vector2.ZERO
var _slash_down := false
var _time := 0.0
var _anim := "idle"
var _anim_time := 0.0
var _land_t := 0.0     ## time left on the landing squash
var _dead := false
var _squash := Vector2.ONE   ## code-side squash and stretch layered on top of the frames


func _ready() -> void:
	z_index = 55   # stays visible in the boss's dark phase (fairness rule: the player always sees itself)
	EventBus.player_landed.connect(_on_landed)
	EventBus.player_died.connect(func() -> void: _dead = true)


func _on_landed(_pos: Vector2, speed: float) -> void:
	if speed > 500.0:
		_land_t = 0.15
		var k := clampf(speed / 2600.0, 0.08, 0.3)
		_squash = Vector2(1.0 + k, 1.0 - k)


func show_slash(offset: Vector2, size: Vector2, down: bool) -> void:
	_slash_t = 0.12
	_slash_off = offset
	_slash_size = size
	_slash_down = down


func _process(delta: float) -> void:
	_time += delta
	_slash_t = maxf(_slash_t - delta, 0.0)
	_land_t = maxf(_land_t - delta, 0.0)
	# stretch while moving fast along gravity, ease back to rest otherwise
	var g_speed := player.velocity.dot(player.traveler.gravity_dir) if not player.is_on_floor() else 0.0
	var target := Vector2.ONE
	if absf(g_speed) > 600.0:
		var k := clampf((absf(g_speed) - 600.0) / 3000.0, 0.0, 0.12)
		target = Vector2(1.0 - k, 1.0 + k)
	_squash = _squash.lerp(target, clampf(delta * 14.0, 0.0, 1.0))
	var next := _pick_anim()
	if next != _anim:
		_anim = next
		_anim_time = 0.0
	else:
		_anim_time += delta
	queue_redraw()


func _pick_anim() -> String:
	if _dead or player.dead:
		return "death"
	if player.controls_locked > 0.0 and player.invuln > 0.0:
		return "hurt"
	if _slash_t > 0.0:
		return "attack_down" if _slash_down else "attack"
	if player.abilities != null and player.abilities.reading:
		return "read"
	var g := player.traveler.gravity_dir
	if not player.is_on_floor():
		return "jump" if player.velocity.dot(g) < 0.0 else "fall"
	if absf(player.velocity.dot(PlayerController.move_axis(g))) > 40.0:
		return "run"
	return "idle"


func _draw_frames(blink: bool) -> bool:
	var list := ArtLibrary.frames(FOLDER, _anim)
	var loop := not ONE_SHOT.has(_anim)
	var tex := ArtLibrary.frame_at(list, _anim_time, FPS.get(_anim, 8.0), loop)
	if tex == null:
		return false
	if blink:
		return true
	var o := ArtLibrary.orient(player.traveler.gravity_dir, player.facing)
	# feet of the 352x336 frame (drawn at K times that size) sit at (176, 314); the body's feet are at +HALF.y.
	# Squash and stretch pivot on the feet so the character never sinks into the floor.
	var feet_local := Vector2(0.0, PlayerController.HALF.y).rotated(o.x)
	draw_set_transform(feet_local - feet_local * _squash.y, o.x, Vector2(o.y * _squash.x, _squash.y) * SCALE)
	var feet_y := PlayerController.HALF.y / SCALE
	draw_texture(tex, Vector2(-176.0 * ArtLibrary.K, feet_y - 314.0 * ArtLibrary.K))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true


func _draw() -> void:
	var g := player.traveler.gravity_dir
	var up := -g
	var side := Vector2(-up.y, up.x)
	var flip := float(player.facing)
	var half := PlayerController.HALF
	var blink := player.invuln > 0.0 and int(_time * 20.0) % 2 == 0
	# a soft contact shadow under the feet, on the ground below: dark ink, never red. In the air it
	# stays on the ground and grows smaller and fainter with height, so jumps read clearly.
	var feet := g * half.y
	var drop := _ground_distance(g, half.y)
	if drop >= 0.0:
		var k := clampf(1.0 - drop / 420.0, 0.0, 1.0)
		if k > 0.02:
			draw_set_transform(feet + g * drop, up.angle() + PI / 2.0, Vector2(1.0, 0.22))
			for i in range(4):   # stacked ellipses make a soft edge
				var rr := (30.0 + i * 7.0) * (0.55 + 0.45 * k)
				draw_circle(Vector2.ZERO, rr, Color(0.02, 0.02, 0.07, 0.16 * k))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _draw_frames(blink):
		_draw_slash(float(player.facing))
		return
	if blink:
		return
	var ink := Color(0.1, 0.13, 0.25)
	if player.abilities and player.abilities.reading:
		ink = Color(0.2, 0.25, 0.5)
	# body (ink figure) and parchment cloak strips
	var body := PackedVector2Array([
		g * half.y + side * 22.0, g * half.y - side * 22.0,
		up * 40.0 - side * 26.0, up * (half.y - 6.0) - side * 14.0,
		up * (half.y - 6.0) + side * 14.0, up * 40.0 + side * 26.0,
	])
	draw_colored_polygon(body, ink)
	for i in range(3):
		var x := (-16.0 + i * 16.0) * flip
		var sway := sin(_time * 6.0 + i) * 4.0 - player.velocity.x * 0.01
		draw_line(up * 30.0 + side * x, g * (half.y - 8.0) + side * (x + sway), Color(0.85, 0.78, 0.6, 0.85), 5.0)
	# face: a single white ink dot
	var eye := 7.0 if not (player.abilities and player.abilities.reading) else 4.0
	draw_circle(up * (half.y - 24.0) + side * 6.0 * flip, eye, Color(1, 1, 1))
	# quill
	var hand := up * 10.0 + side * 22.0 * flip
	draw_line(hand, hand + up * 44.0 + side * 18.0 * flip, Color(0.75, 0.7, 0.55), 4.0)
	_draw_slash(flip)


func _draw_slash(flip: float) -> void:
	if _slash_t > 0.0:
		var a := _slash_t / 0.12
		var r := Rect2(_slash_off - _slash_size * 0.5, _slash_size)
		if _slash_down:
			draw_arc(_slash_off, _slash_size.x * 0.5, 0.2, PI - 0.2, 16, Color(1.0, 0.78, 0.3, a * 0.55), 16.0)
			draw_arc(_slash_off, _slash_size.x * 0.5, 0.2, PI - 0.2, 16, Color(1.0, 0.96, 0.8, a), 6.0)
		else:
			var start := -PI * 0.5 if flip > 0.0 else PI * 0.5
			draw_arc(_slash_off - Vector2(30.0 * flip, 0.0), r.size.x * 0.55, start - 1.2 * flip, start + 1.2 * flip, 16, Color(1.0, 0.78, 0.3, a * 0.55), 16.0)
			draw_arc(_slash_off - Vector2(30.0 * flip, 0.0), r.size.x * 0.55, start - 1.2 * flip, start + 1.2 * flip, 16, Color(1.0, 0.96, 0.8, a), 6.0)


## How far below the feet the ground is, along gravity (0 when standing; -1 if nothing within reach).
func _ground_distance(g: Vector2, half_h: float) -> float:
	if player.is_on_floor():
		return 0.0
	var from := player.global_position + g * half_h
	var q := PhysicsRayQueryParameters2D.create(from, from + g * 420.0)
	q.exclude = [player.get_rid()]
	var hit := player.get_world_2d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return -1.0
	return (hit["position"] as Vector2 - from).dot(g)
