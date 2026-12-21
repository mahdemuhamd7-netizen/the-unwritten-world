class_name PlayerVisual
extends Node2D
## مِداد's frames come from Assets/Art/Characters/Midad (tools/make_art.py), drawn at 2x and shown at 0.5.
## If the frames are missing, the older drawn figure is used instead.

const FOLDER := "Characters/Midad"
const SCALE := 0.5 / ArtLibrary.K
const FPS := {"idle": 10.0, "run": 19.0, "jump": 18.0, "fall": 12.0, "land": 28.0, "attack": 35.0, "attack_down": 23.0, "read": 10.0, "look": 10.0, "hurt": 20.0, "death": 12.0}
const ONE_SHOT := ["jump", "land", "attack", "attack_down", "hurt", "death"]

var player: PlayerController
var _slash_t := 0.0
var _slash_off := Vector2.ZERO
var _slash_size := Vector2.ZERO
var _slash_down := false
var _slash_seed := 0
var _slash_flip := 1.0
var _slash_wall := INF   ## how far along the swing the rock begins; the arc is pressed flat there
var _idle_time := 0.0
var _parry_t := 0.0
var _parry_at := Vector2.ZERO   ## how long he has stood still; after a while he looks around
var _time := 0.0
var _anim := "idle"
var _anim_time := 0.0
var _land_t := 0.0     ## time left on the landing squash
var _dead := false
var _squash := Vector2.ONE   ## code-side squash and stretch layered on top of the frames


func _ready() -> void:
	InkMaterial.apply(self)   # painterly texture on the body
	z_index = 55   # stays visible in the boss's dark phase (fairness rule: the player always sees itself)
	EventBus.player_landed.connect(_on_landed)
	EventBus.player_died.connect(func() -> void: _dead = true)


func _on_landed(_pos: Vector2, speed: float) -> void:
	if speed > 500.0:
		_land_t = 0.15
		var k := clampf(speed / 2600.0, 0.08, 0.3)
		_squash = Vector2(1.0 + k, 1.0 - k)


const SLASH_TIME := 0.26   ## the whole swing: wind-up, cut, follow-through (matches the 6 attack frames)


func show_slash(offset: Vector2, size: Vector2, down: bool) -> void:
	_slash_t = SLASH_TIME
	_slash_seed = randi()
	_slash_flip = float(player.facing)   # the arc stays on the side the cut began
	_slash_off = offset
	_slash_size = size
	_slash_down = down
	_slash_wall = INF


## The blade met rock [param dist] px from the hero's centre along the swing: the arc stops there.
func clip_slash(dist: float) -> void:
	_slash_wall = dist


func show_parry(at: Vector2) -> void:
	_parry_t = 0.3
	_parry_at = at


func _process(delta: float) -> void:
	_time += delta
	_parry_t = maxf(_parry_t - delta / maxf(Engine.time_scale, 0.05), 0.0)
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
	if next == "idle" or next == "look":
		_idle_time += delta
	else:
		_idle_time = 0.0
	if next == "idle" and _idle_time > 3.5:
		next = "look"
	if _anim == "look" and next == "look" and _anim_time > 1.55:   # 16 frames at 10 fps, then idle again
		_idle_time = -2.5
		next = "idle"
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
	var o := ArtLibrary.orient(player.traveler.gravity_dir, player.facing)
	# feet of the 352x336 frame (drawn at K times that size) sit at (176, 314); the body's feet are at +HALF.y.
	# Squash and stretch pivot on the feet so the character never sinks into the floor.
	var feet_local := Vector2(0.0, PlayerController.HALF.y).rotated(o.x)
	draw_set_transform(feet_local - feet_local * _squash.y, o.x, Vector2(o.y * _squash.x, _squash.y) * SCALE)
	var feet_y := PlayerController.HALF.y / SCALE
	draw_texture(tex, Vector2(-176.0 * ArtLibrary.K, feet_y - 314.0 * ArtLibrary.K), _hurt_tint())
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true


func _draw() -> void:
	var g := player.traveler.gravity_dir
	var up := -g
	var side := Vector2(-up.y, up.x)
	var flip := float(player.facing)
	var half := PlayerController.HALF
	var blink := false   # (Dec 21) he no longer vanishes while hurt: _hurt_tint() fades him instead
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
		_draw_slash(_slash_flip)
		_draw_parry()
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


## While he cannot be hurt again he stays on screen: a red-white flash for the first moment of the
## blow, then a soft pulse between full and half strength, never invisible (the owner lost sight of
## him when every other frame was hidden).
func _hurt_tint() -> Color:
	if player.invuln <= 0.0 or _dead:
		return Color.WHITE
	var since := player.tuning.invulnerability - player.invuln
	if since < 0.12 and player.controls_locked > 0.0:
		return Color(1.0, 0.55, 0.5)
	return Color(1, 1, 1, 0.55 + 0.45 * (0.5 + 0.5 * cos(_time * 22.0)))


## The cut: a wide, flat crescent of wet ink with a gold edge, swept sideways in front of the hero
## (downward for the pogo cut). It is drawn, not stamped: the edges wobble a little like a brush,
## it grows along the swing, thins at both tips, and flicks a few drops off its end.
func _draw_slash(flip: float) -> void:
	if _slash_t <= 0.0:
		return
	var e := 1.0 - _slash_t / SLASH_TIME            # 0 at the press, 1 at the end of the swing
	var p := clampf((e - 0.22) / 0.3, 0.0, 1.0)     # how much of the arc has been drawn
	var fade := clampf((0.95 - e) / 0.35, 0.0, 1.0)
	if p <= 0.0 or fade <= 0.0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = _slash_seed
	var c := _slash_off - Vector2(70.0 * flip, 0.0) if not _slash_down else _slash_off - Vector2(0, 40)
	var rot := 0.0 if not _slash_down else PI * 0.5 * flip
	var rx := 150.0
	var ry := 58.0 if not _slash_down else 70.0
	var a0 := -1.35
	var a1 := a0 + 2.7 * p
	if a1 - a0 < 0.12:   # the stroke has barely begun (or a hit-stop froze it): too thin to fill
		return
	var n := 22
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in range(n + 1):
		var t := float(i) / n
		var a := lerpf(a0, a1, t)
		var thick := maxf(sin(t * PI) * (0.55 + 0.45 * t), 0.06)   # thin at both tips, fullest past the middle
		var wob := 1.0 + rng.randf_range(-0.03, 0.03)
		var o := Vector2(cos(a) * rx * wob, sin(a) * ry * wob)
		var inn := o * Vector2(1.0 - 0.45 * thick, 1.0 - 0.55 * thick)   # always inside the outer edge
		outer.append(c + (o * Vector2(flip, 1.0)).rotated(rot))
		inner.append(c + (inn * Vector2(flip, 1.0)).rotated(rot))
	var poly := outer.duplicate()
	for i in range(inner.size() - 1, -1, -1):
		poly.append(inner[i])
	var band := outer.duplicate()
	for i in range(outer.size() - 1, -1, -1):
		band.append(outer[i].lerp(inner[i], 0.35))
	if _slash_wall < INF:   # the edge never enters the rock: cut the arc off at the surface
		var dir := Vector2(0, 1) if _slash_down else Vector2(flip, 0)
		var side := dir.orthogonal()
		var keep := PackedVector2Array([dir * (_slash_wall - 2000.0) + side * 2000.0, dir * _slash_wall + side * 2000.0,
			dir * _slash_wall - side * 2000.0, dir * (_slash_wall - 2000.0) - side * 2000.0])
		for part in Geometry2D.intersect_polygons(poly, keep):
			_fill(part, Color(0.1, 0.09, 0.22, 0.55 * fade))
		for part in Geometry2D.intersect_polygons(band, keep):
			_fill(part, Color(0.98, 0.84, 0.48, 0.55 * fade))
		for i in range(outer.size()):   # the bright edge stops at the rock too
			var d := outer[i].dot(dir)
			if d > _slash_wall:
				outer[i] -= dir * (d - _slash_wall)
	else:
		_fill(poly, Color(0.1, 0.09, 0.22, 0.55 * fade))           # wet ink body
		_fill(band, Color(0.98, 0.84, 0.48, 0.55 * fade))          # a brighter band along the leading edge
	draw_polyline(outer, Color(1.0, 0.97, 0.86, 0.95 * fade), 3.0, true)
	# drops flicked off the end of the stroke
	var tip := outer[outer.size() - 1]
	for i in range(4):
		var d := Vector2(rng.randf_range(10, 46) * flip, rng.randf_range(-22, 22)).rotated(rot)
		draw_circle(tip + d * (0.6 + e), rng.randf_range(2.5, 6.0), Color(0.1, 0.09, 0.22, 0.8 * fade))


## Fills a polygon only when it is a valid shape: a stroke squeezed thin against rock or frozen by
## a hit-stop can fold over itself, and the engine then logs an error every frame.
func _fill(poly: PackedVector2Array, col: Color) -> void:
	if poly.size() >= 3 and not Geometry2D.triangulate_polygon(poly).is_empty():
		draw_colored_polygon(poly, col)


## Parry spark: a white-gold star of strokes and a ring spreading from where the blows met.
func _draw_parry() -> void:
	if _parry_t <= 0.0:
		return
	var k := 1.0 - _parry_t / 0.3
	var a := 1.0 - k
	draw_arc(_parry_at, 20.0 + 90.0 * k, 0.0, TAU, 32, Color(1.0, 0.9, 0.55, a), 4.0, true)
	for i in range(8):
		var ang := i * TAU / 8.0 + 0.2
		var r0 := 14.0 + 30.0 * k
		var r1 := r0 + (46.0 if i % 2 == 0 else 26.0) * (1.0 - k * 0.5)
		draw_line(_parry_at + Vector2(cos(ang), sin(ang)) * r0, _parry_at + Vector2(cos(ang), sin(ang)) * r1, Color(1.0, 0.97, 0.85, a), 4.0, true)
	draw_circle(_parry_at, 12.0 * (1.0 - k), Color(1, 1, 1, a))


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
