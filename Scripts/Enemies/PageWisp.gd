class_name PageWisp
extends Node2D
## الصفحة الطائرة (Drowned Ink Archive): a torn page folded like a bird, looking for a writer.
## It hovers around its shelf, swoops at the hero when he comes near, and pulls back after a touch
## or a hit. Two sword cuts tear it apart. It flies, but stone stops it like any other body and it
## never leaves its room; an inversion link can't flip it, only the blade answers it.
## Drawn in code with the same ink outline and parchment fill as the rest of the cast.

signal defeated

const HALF := Vector2(54, 38)
const SIGHT := 7.0 * WorldPhysics.TILE
const SPEED := 170.0
const PARCHMENT := Color(0.93, 0.88, 0.76)
const INK := Color(0.08, 0.07, 0.15)
enum S { HOVER, WINDUP, SWOOP, RECOIL, DEAD }
var _to_p := Vector2.ZERO     ## toward the hero while it winds up: the line of the coming swoop
var _glint := 0.0
var _rang := false

var state := S.HOVER
var home := Vector2.ZERO
var vel := Vector2.ZERO
var health := HealthComponent.new()
var _t := 0.0
var _timer := 0.0
var _flash := 0.0
var _seed := 0.0
var _trail_t := 0.0


func _ready() -> void:
	InkMaterial.apply(self)   # painterly texture on the body
	home = position
	_seed = randf() * TAU
	_t = _seed
	var hb := Hurtbox2D.new()
	hb.setup(self, "enemy", HALF * 2.0)
	add_child(hb)
	health.setup(2.0)
	health.died.connect(_die)


func _physics_process(delta: float) -> void:
	if state == S.DEAD:
		return
	_t += delta
	_flash = maxf(_flash - delta, 0.0)
	_glint = maxf(_glint - delta, 0.0)
	_timer -= delta
	var player := get_tree().get_first_node_in_group("player") as PlayerController
	var target := home + Vector2(sin(_t * 0.9) * 70.0, sin(_t * 1.7) * 26.0)
	match state:
		S.HOVER:
			if player != null and not player.dead and global_position.distance_to(player.global_position) < SIGHT:
				state = S.WINDUP   # rears back and flares its eye before diving: a fair warning
				_timer = 0.45
				_rang = false
				AudioManager.play("tell_swoop", 1.2, -6.0)
		S.WINDUP:
			if player != null:
				target = global_position + (global_position - player.global_position).normalized() * 60.0
				_to_p = player.global_position - global_position
			if not _rang and _timer <= 0.14:
				_rang = true
				_glint = 0.3
				AudioManager.play("tell_now", 1.15, -7.0)
			if _timer <= 0.0:
				state = S.SWOOP
				_timer = 2.6
				AudioManager.play("transit", 1.4, -6.0)
		S.SWOOP:
			if player == null or player.dead or _timer <= 0.0:
				state = S.RECOIL
				_timer = 1.0
			else:
				var aim := player.global_position + Vector2(0, -30) - global_position
				target = global_position + aim.normalized() * SPEED + Vector2(0, sin(_t * 6.0) * 40.0)
		S.RECOIL:
			if _timer <= 0.0:
				state = S.HOVER
	var want := (target - global_position)
	if state == S.SWOOP:
		vel = vel.lerp(want.normalized() * SPEED, minf(1.0, delta * 3.0))
		_trail_t += delta
		if _trail_t > 0.12:   # loose letters peel off behind it
			_trail_t = 0.0
			InkFX.scraps(get_parent(), position, 1)
	elif state == S.WINDUP:
		vel = vel.lerp(want * 2.0, minf(1.0, delta * 6.0))
	elif state == S.RECOIL:
		vel = vel.lerp((home - position).normalized() * SPEED * 0.8, minf(1.0, delta * 2.0))
	else:
		vel = vel.lerp(want * 1.5, minf(1.0, delta * 2.0))
	_move(vel * delta)
	if player != null and not player.dead and state != S.RECOIL \
			and CombatSystem.rects_touch(global_position, HALF * 0.8, player.global_position, PlayerController.HALF):
		player.take_hit(0.5, global_position)
		state = S.RECOIL
		_timer = 1.2
		vel = (global_position - player.global_position).normalized() * SPEED * 1.4
	queue_redraw()


## Moves by [param motion] but never into stone or through a room's opening: slides along what it
## meets, one axis at a time, and turns back when it is boxed in.
func _move(motion: Vector2) -> void:
	if _blocked(global_position):   # already overlapping (spawned against a shelf): drift free
		position += motion
		return
	var steps: Array[Vector2] = [motion, Vector2(motion.x, 0.0), Vector2(0.0, motion.y)]
	for step in steps:
		if not _blocked(global_position + step):
			position += step
			return
	vel = -vel * 0.4


func _blocked(at: Vector2) -> bool:
	var params := PhysicsShapeQueryParameters2D.new()
	var shape := RectangleShape2D.new()
	shape.size = HALF * 1.1
	params.shape = shape
	params.transform = Transform2D(0.0, at)
	params.collision_mask = WorldPhysics.LAYER_WORLD | WorldPhysics.LAYER_ENEMY_WALL
	return not get_world_2d().direct_space_state.intersect_shape(params, 1).is_empty()


## Parried by the hero: flung away and stunned, wings folded, for a moment.
func on_parried(from: Vector2) -> void:
	if state == S.DEAD:
		return
	state = S.RECOIL
	_timer = 1.4
	vel = (global_position - from).normalized() * 700.0


func take_hit(damage: float, from_pos: Vector2, _kind := "body", _source := "melee") -> bool:
	if state == S.DEAD:
		return false
	health.damage(damage)
	_flash = 0.15
	InkFX.splash(get_parent(), position, from_pos, 8, Color(0.08, 0.07, 0.18), 420.0)
	InkFX.scraps(get_parent(), position, 3)
	InkFX.hit_stop(get_tree())
	AudioManager.play("hit")
	state = S.RECOIL
	_timer = 0.8
	vel = (global_position - from_pos).normalized() * 520.0
	return true


func _die() -> void:
	state = S.DEAD
	# (Dec 21) no money from enemies: golden pages are hidden in jars, pen cases and desks
	InkFX.scraps(get_parent(), position, 14)   # it tears apart into fluttering scraps
	InkFX.splash(get_parent(), position, position, 16, Color(0.08, 0.07, 0.18), 480.0)
	defeated.emit()
	AudioManager.play("scrape", 1.3)
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.35)
	tw.parallel().tween_property(self, "scale", Vector2(1.6, 0.2), 0.35)
	tw.tween_callback(queue_free)


func _draw() -> void:
	# wings flap; the facing follows the flight direction
	var flap := sin(_t * (14.0 if state == S.SWOOP else (22.0 if state == S.WINDUP else 7.0)))
	var face := 1.0 if vel.x >= 0.0 else -1.0
	var fill := PARCHMENT if _flash <= 0.0 else Color(1, 1, 1)
	draw_set_transform(Vector2.ZERO, clampf(vel.x / 900.0, -0.35, 0.35), Vector2(face, 1.0) * 1.4)
	# soft shadow of ink under the page
	draw_circle(Vector2(0, 6), 30.0, Color(INK, 0.18))
	# lines of the erased text it still carries, across both wings
	for k in range(4):
		draw_line(Vector2(-30 + k * 4, -2 + k * 5), Vector2(30 - k * 6, -6 + k * 5), Color(INK, 0.25), 1.5, true)
	for side: float in [-1.0, 1.0]:
		var tip_y: float = -10.0 - flap * 30.0 * side * side
		# four points, always a simple shape whatever the flap: root top, wing tip, trailing edge, root bottom
		var wing := PackedVector2Array([Vector2(0, -4), Vector2(side * 46, tip_y), Vector2(side * 32, tip_y + 16), Vector2(side * 6, 12)])
		draw_colored_polygon(wing, fill.darkened(0.08 if side < 0 else 0.0))
		var rim := wing.duplicate()
		rim.append(wing[0])
		draw_polyline(rim, INK, 3.0, true)
		# lines of erased writing on the wing
		for k in range(3):
			var a := Vector2(side * (10 + k * 9), 4 - k * 2)
			draw_line(a, a + Vector2(side * 14, tip_y * 0.25), Color(INK, 0.5), 2.0, true)
	# body: the folded spine with one dark eye
	draw_colored_polygon(PackedVector2Array([Vector2(-6, -10), Vector2(10, -6), Vector2(8, 16), Vector2(-4, 18)]), fill)
	draw_polyline(PackedVector2Array([Vector2(-6, -10), Vector2(10, -6), Vector2(8, 16), Vector2(-4, 18), Vector2(-6, -10)]), INK, 3.0, true)
	draw_circle(Vector2(5, -1), 5.0, INK)
	if state == S.SWOOP or state == S.WINDUP:
		var flare := 9.0 if state == S.SWOOP else 9.0 + 10.0 * (1.0 - _timer / 0.45)
		draw_circle(Vector2(5, -1), flare, Color(0.95, 0.35, 0.25, 0.45))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if state == S.WINDUP and _to_p != Vector2.ZERO:
		var k := clampf(1.0 - _timer / 0.45, 0.0, 1.0)
		AttackTell.line(self, _to_p.normalized(), minf(_to_p.length(), SIGHT) * clampf(k * 1.6, 0.0, 1.0), Color(0.95, 0.35, 0.25), _t)
	if _glint > 0.0:
		AttackTell.glint(self, Vector2(5, -1) * 1.4, 1.0 - _glint / 0.3, Color(0.95, 0.35, 0.25))
