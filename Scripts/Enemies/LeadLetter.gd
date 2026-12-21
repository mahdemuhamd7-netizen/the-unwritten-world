class_name LeadLetter
extends CharacterBody2D
## حرف الرصاص — a crawling piece of lead type from the Lead Press (region 3).
## A heavy block with a mirrored letter cast on its face. It plods along the floor, and when it
## sees the hero it crouches (a fair, visible warning) and hops at him, landing with a thud.
## Too heavy to be thrown far by a parry: a parry only knocks it over for a moment.

signal defeated

const HALF := Vector2(34, 30)
const CRAWL := 55.0
const SIGHT := 6.0 * WorldPhysics.TILE
const HOP := Vector2(340.0, -780.0)
enum S { PATROL, CROUCH, HOP, STUNNED, DEAD }

const LEAD := Color(0.42, 0.41, 0.46)
const LEAD_HI := Color(0.72, 0.71, 0.76)
const LEAD_DK := Color(0.2, 0.19, 0.23)
const EMBER := Color(1.0, 0.55, 0.22)

var state := S.PATROL
var dir := -1
var health := HealthComponent.new()
var timer := 0.0
var _tell := 0.0              ## 0 to 1 through the crouch (Dec 21: strong, readable warnings)
var _glint := 0.0
var _rang := false
var _mark := Vector2.INF      ## where the hop will land (global)
var _t := 0.0
var _flash := 0.0
var _push := 0.0   ## what is left of the last blow's shove
var _squash := Vector2.ONE
var _glyph := 0
var _cool := 0.0


func _ready() -> void:
	InkMaterial.apply(self)   # painterly texture on the body
	collision_layer = WorldPhysics.LAYER_ENEMIES
	collision_mask = WorldPhysics.LAYER_WORLD | WorldPhysics.LAYER_ENEMY_WALL
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = HALF * 2.0
	cs.shape = r
	add_child(cs)
	var hb := Hurtbox2D.new()
	hb.setup(self, "enemy", HALF * 2.0)
	add_child(hb)
	health.setup(4.0)
	health.died.connect(_die)
	_glyph = int(absf(position.x * 7.0 + position.y)) % 4
	_t = fmod(position.x, 3.0)


func _physics_process(delta: float) -> void:
	if state == S.DEAD:
		return
	_push = CombatSystem.knock(self, _push, HALF, delta)
	_t += delta
	_flash = maxf(_flash - delta, 0.0)
	_cool = maxf(_cool - delta, 0.0)
	_squash = _squash.lerp(Vector2.ONE, minf(1.0, delta * 9.0))
	_glint = maxf(_glint - delta, 0.0)
	timer -= delta
	var player := get_tree().get_first_node_in_group("player") as PlayerController
	match state:
		S.PATROL:
			velocity.x = dir * CRAWL
			if is_on_wall() or _edge_ahead():
				dir = -dir
			if player != null and not player.dead and _cool <= 0.0 and is_on_floor():
				var d := player.global_position - global_position
				if absf(d.x) < SIGHT and absf(d.y) < 3.0 * WorldPhysics.TILE:
					dir = 1 if d.x > 0.0 else -1
					state = S.CROUCH
					timer = 0.5
					_rang = false
					AudioManager.play("tell_hop", 1.1, -5.0)
					var air := 2.0 * -HOP.y / WorldPhysics.GRAVITY_FALL
					_mark = global_position + Vector2(dir * HOP.x * air, 0.0)
		S.CROUCH:   # sinks and shivers before the hop
			velocity.x = 0.0
			var k := 1.0 - maxf(timer, 0.0) / 0.5
			_squash = Vector2(1.0 + 0.22 * k + sin(_t * 70.0) * 0.03, 1.0 - 0.3 * k)
			_tell = k
			if not _rang and timer <= 0.16:
				_rang = true
				_glint = 0.3
				AudioManager.play("tell_now", 1.05, -6.0)
			if timer <= 0.0:
				state = S.HOP
				velocity = Vector2(dir * HOP.x, HOP.y)
				_squash = Vector2(0.75, 1.3)
				AudioManager.play("jump", 0.7, -4.0)
		S.HOP:
			if is_on_floor() and velocity.y >= 0.0:
				_land()
		S.STUNNED:
			velocity.x = move_toward(velocity.x, 0.0, 1400.0 * delta)
			if timer <= 0.0:
				state = S.PATROL
	velocity.y = minf(velocity.y + WorldPhysics.GRAVITY_FALL * delta, 1800.0)
	move_and_slide()
	if state == S.HOP and is_on_floor() and velocity.y >= 0.0:
		_land()
	if player != null and not player.dead and state != S.STUNNED \
			and CombatSystem.rects_touch(global_position, HALF, player.global_position, PlayerController.HALF):
		player.take_hit(0.5 if state != S.HOP else 1.0, global_position)
	queue_redraw()


func _land() -> void:
	state = S.PATROL
	_cool = 1.2
	velocity.x = 0.0
	_squash = Vector2(1.35, 0.65)
	AudioManager.play("clang", 0.6, -3.0)
	InkFX.splash(get_parent(), position + Vector2(0, HALF.y), position + Vector2(0, HALF.y + 40.0), 6, Color(0.25, 0.22, 0.24), 300.0)
	var cam := get_viewport().get_camera_2d()
	if cam != null and cam.has_method("shake"):
		cam.call("shake", 4.0, 0.12)


func _edge_ahead() -> bool:
	if not is_on_floor():
		return false
	var from := global_position + Vector2(dir * (HALF.x + 8.0), 0.0)
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, HALF.y + 30.0), WorldPhysics.LAYER_WORLD)
	return get_world_2d().direct_space_state.intersect_ray(q).is_empty()


## Parried: knocked onto its back for a moment, legs kicking.
func on_parried(from: Vector2) -> void:
	if state == S.DEAD:
		return
	state = S.STUNNED
	timer = 1.4
	velocity = Vector2(signf(global_position.x - from.x) * 200.0, -260.0)


func take_hit(damage: float, from_pos: Vector2, _kind := "body", _source := "melee") -> bool:
	if state == S.DEAD:
		return false
	health.damage(damage * (2.0 if state == S.STUNNED else 1.0))
	_flash = 0.14
	_squash = Vector2(1.2, 0.85)
	_push = signf(global_position.x - from_pos.x + 0.01) * 270.0   # heavy: barely moves
	InkFX.splash(get_parent(), position, from_pos, 6, Color(0.55, 0.55, 0.6), 380.0)
	InkFX.hit_stop(get_tree())
	AudioManager.play("clang", 1.2, -2.0)
	if state == S.CROUCH:
		state = S.PATROL
		_cool = 0.6
	return true


func _die() -> void:
	state = S.DEAD
	collision_layer = 0
	InkCoin.spill(get_parent(), position, 3)
	InkFX.splash(get_parent(), position, position, 18, Color(0.5, 0.5, 0.56), 520.0)
	InkFX.scraps(get_parent(), position, 6)
	defeated.emit()
	AudioManager.play("brittle", 0.7)
	var tw := create_tween()
	tw.tween_property(self, "_squash", Vector2(1.5, 0.2), 0.3)
	tw.parallel().tween_property(self, "modulate:a", 0.0, 0.45)
	tw.tween_callback(queue_free)


func _draw() -> void:
	var stunned := state == S.STUNNED
	var walk := sin(_t * 9.0) if state == S.PATROL else 0.0
	# soft shadow, then the body squashed from the feet
	draw_set_transform(Vector2(0, HALF.y), 0.0, Vector2(1.0, 0.22))
	draw_circle(Vector2.ZERO, 40.0 * _squash.x, Color(0.02, 0.01, 0.02, 0.35))
	var feet := Vector2(0, HALF.y)
	draw_set_transform(feet - feet * _squash.y + Vector2(0, -absf(walk) * 3.0), PI if stunned else 0.0, _squash)
	var mod := Color(2, 2, 2) if _flash > 0.0 else Color.WHITE
	# little iron legs, four of them, stepping in pairs
	for i in range(4):
		var lx := -24.0 + i * 16.0
		var ph := walk * (1.0 if i % 2 == 0 else -1.0)
		if stunned:
			ph = sin(_t * 30.0 + i)
		draw_line(Vector2(lx, 18), Vector2(lx + ph * 6.0, 30), LEAD_DK * mod, 4.0, true)
	# the type body: a tall block with a bevel, the nick (groove) across its belly
	var body := Rect2(-32, -28, 64, 48)
	draw_rect(body, LEAD * mod)
	draw_rect(Rect2(-32, -28, 64, 8), LEAD_HI * mod)            # lit top face
	draw_rect(Rect2(26, -28, 6, 48), LEAD_DK * mod)             # shadow side
	draw_line(Vector2(-32, 8), Vector2(32, 8), LEAD_DK * mod, 3.0)   # the nick
	draw_rect(body, Color(0.06, 0.05, 0.07), false, 3.0)
	# the raised mirrored letter on the face it walks toward
	var f := float(dir)
	var gc := Color(0.86, 0.85, 0.9) * mod
	var c := Vector2(0, -6)
	match _glyph:
		0:   # mirrored ب: a bowl and a dot
			draw_arc(c + Vector2(0, -2), 14.0, 0.15, PI - 0.15, 10, gc, 4.0)
			draw_circle(c + Vector2(0, 10), 3.0, gc)
		1:   # mirrored ر: a falling hook
			draw_polyline(PackedVector2Array([c + Vector2(-6 * f, -12), c + Vector2(4 * f, 0), c + Vector2(-8 * f, 12)]), gc, 4.0, true)
		2:   # mirrored د
			draw_polyline(PackedVector2Array([c + Vector2(6 * f, -12), c + Vector2(-8 * f, 2), c + Vector2(8 * f, 6)]), gc, 4.0, true)
		_:   # mirrored ن: a cup and a dot above
			draw_arc(c + Vector2(0, -2), 12.0, 0.1, PI - 0.1, 10, gc, 4.0)
			draw_circle(c + Vector2(0, -12), 3.0, gc)
	# one ember eye, flaring while it crouches
	var eye := 4.0 + (5.0 if state == S.CROUCH else 0.0)
	draw_circle(Vector2(18 * f, -18), eye + 4.0, Color(EMBER, 0.3))
	draw_circle(Vector2(18 * f, -18), eye, EMBER)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if state == S.CROUCH and _mark != Vector2.INF:
		AttackTell.landing(self, to_local(_mark) + Vector2(0, HALF.y), _tell, EMBER, _t)
	if _glint > 0.0:
		AttackTell.glint(self, Vector2(18 * f, -18), 1.0 - _glint / 0.3, EMBER)
