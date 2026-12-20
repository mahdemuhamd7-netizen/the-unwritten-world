class_name Creature
extends CharacterBody2D
## Data-driven creature for regions 4–20. A kind (KINDS) picks one of five behaviours and one of
## twelve drawn bodies, with its region's colours. Every attack is telegraphed: the creature
## stops, shivers and its eye flares before it charges, hops, swoops or shoots.
##   walker  — patrols, turns at walls and edges
##   charger — patrols; on sight winds up, then rushes until it hits a wall (then dazed)
##   hopper  — patrols; on sight crouches, then leaps at the hero
##   flyer   — drifts around home; on sight rears back, then swoops through
##   shooter — keeps its distance; on sight winds up, then spits a slow ink orb

signal defeated

const KINDS := {
	# 4 Blooming Margin Garden — pale green
	"thorn_crawler": {"arch": "walker", "shape": "spiky", "hp": 3, "c": Color(0.42, 0.62, 0.34), "d": Color(0.16, 0.3, 0.14), "l": Color(0.78, 0.92, 0.6), "e": Color(0.95, 0.35, 0.45)},
	"bloom_spitter": {"arch": "shooter", "shape": "flower", "hp": 3, "c": Color(0.9, 0.62, 0.72), "d": Color(0.3, 0.45, 0.22), "l": Color(1.0, 0.9, 0.95), "e": Color(0.98, 0.85, 0.3)},
	"seed_moth": {"arch": "flyer", "shape": "winged", "hp": 2, "c": Color(0.7, 0.82, 0.5), "d": Color(0.3, 0.42, 0.2), "l": Color(0.95, 1.0, 0.8), "e": Color(0.95, 0.4, 0.3)},
	# 5 Inverted Tower — silver
	"comma_guard": {"arch": "charger", "shape": "comma", "hp": 4, "c": Color(0.78, 0.8, 0.88), "d": Color(0.3, 0.32, 0.42), "l": Color(1, 1, 1), "e": Color(0.4, 0.75, 1.0)},
	"sky_eye": {"arch": "shooter", "shape": "orb", "hp": 3, "c": Color(0.82, 0.86, 0.95), "d": Color(0.35, 0.4, 0.55), "l": Color(1, 1, 1), "e": Color(0.3, 0.55, 1.0)},
	"vane_bird": {"arch": "flyer", "shape": "winged", "hp": 2, "c": Color(0.7, 0.74, 0.84), "d": Color(0.28, 0.3, 0.4), "l": Color(0.95, 0.97, 1.0), "e": Color(0.4, 0.75, 1.0)},
	# 6 Bindery of Threads — red thread
	"stitch_spider": {"arch": "hopper", "shape": "insect", "hp": 3, "c": Color(0.72, 0.16, 0.2), "d": Color(0.3, 0.05, 0.08), "l": Color(0.95, 0.6, 0.55), "e": Color(1.0, 0.85, 0.4)},
	"needle_darter": {"arch": "charger", "shape": "needle", "hp": 3, "c": Color(0.8, 0.8, 0.84), "d": Color(0.35, 0.1, 0.12), "l": Color(1, 1, 1), "e": Color(0.9, 0.2, 0.25)},
	"spool_roller": {"arch": "walker", "shape": "wheel", "hp": 4, "c": Color(0.62, 0.42, 0.28), "d": Color(0.3, 0.06, 0.08), "l": Color(0.85, 0.2, 0.24), "e": Color(1.0, 0.85, 0.4)},
	# 7 Ash Index — embers
	"cinder_note": {"arch": "flyer", "shape": "flame", "hp": 2, "c": Color(1.0, 0.5, 0.18), "d": Color(0.35, 0.1, 0.05), "l": Color(1.0, 0.88, 0.5), "e": Color(1, 1, 0.85)},
	"ash_heap": {"arch": "walker", "shape": "blob", "hp": 4, "c": Color(0.35, 0.32, 0.32), "d": Color(0.12, 0.1, 0.1), "l": Color(0.6, 0.55, 0.52), "e": Color(1.0, 0.45, 0.15)},
	"char_page": {"arch": "shooter", "shape": "page", "hp": 3, "c": Color(0.45, 0.32, 0.22), "d": Color(0.12, 0.08, 0.06), "l": Color(0.95, 0.55, 0.2), "e": Color(1.0, 0.6, 0.2)},
	# 8 Glass Inkwells — glass
	"reflection_twin": {"arch": "charger", "shape": "shard", "hp": 3, "c": Color(0.6, 0.9, 0.95, 0.8), "d": Color(0.15, 0.35, 0.45), "l": Color(1, 1, 1), "e": Color(0.9, 0.3, 0.9)},
	"prism_mote": {"arch": "shooter", "shape": "orb", "hp": 2, "c": Color(0.7, 0.95, 1.0, 0.75), "d": Color(0.2, 0.4, 0.55), "l": Color(1, 1, 1), "e": Color(1.0, 0.45, 0.85)},
	"glass_hopper": {"arch": "hopper", "shape": "block", "hp": 3, "c": Color(0.55, 0.85, 0.9, 0.85), "d": Color(0.15, 0.35, 0.45), "l": Color(0.95, 1.0, 1.0), "e": Color(0.9, 0.3, 0.9)},
	# 9 Footnote Caverns — cramped, ochre
	"footnote_mite": {"arch": "hopper", "shape": "insect", "hp": 2, "c": Color(0.7, 0.55, 0.3), "d": Color(0.28, 0.2, 0.1), "l": Color(0.95, 0.85, 0.6), "e": Color(0.3, 0.9, 0.5)},
	"asterisk_spinner": {"arch": "charger", "shape": "star", "hp": 3, "c": Color(0.85, 0.75, 0.45), "d": Color(0.3, 0.22, 0.1), "l": Color(1, 0.95, 0.75), "e": Color(0.3, 0.9, 0.5)},
	"dagger_bat": {"arch": "flyer", "shape": "winged", "hp": 2, "c": Color(0.5, 0.4, 0.25), "d": Color(0.2, 0.14, 0.08), "l": Color(0.85, 0.75, 0.5), "e": Color(0.3, 0.9, 0.5)},
	# 10 Seal Vaults — wax
	"wax_golem": {"arch": "walker", "shape": "wax", "hp": 5, "c": Color(0.75, 0.15, 0.15), "d": Color(0.35, 0.05, 0.05), "l": Color(0.98, 0.5, 0.4), "e": Color(1.0, 0.9, 0.5)},
	"key_crab": {"arch": "charger", "shape": "insect", "hp": 3, "c": Color(0.8, 0.65, 0.25), "d": Color(0.35, 0.25, 0.08), "l": Color(1.0, 0.9, 0.55), "e": Color(0.8, 0.15, 0.15)},
	"seal_drop": {"arch": "shooter", "shape": "wax", "hp": 3, "c": Color(0.6, 0.12, 0.2), "d": Color(0.28, 0.04, 0.08), "l": Color(0.95, 0.45, 0.5), "e": Color(1.0, 0.9, 0.5)},
	# 11 Wind Scriptorium — open sky
	"kite_scribe": {"arch": "flyer", "shape": "kite", "hp": 2, "c": Color(0.95, 0.9, 0.75), "d": Color(0.35, 0.45, 0.6), "l": Color(1, 1, 1), "e": Color(0.95, 0.4, 0.3)},
	"gust_page": {"arch": "charger", "shape": "page", "hp": 2, "c": Color(0.92, 0.9, 0.82), "d": Color(0.4, 0.45, 0.55), "l": Color(1, 1, 1), "e": Color(0.3, 0.55, 0.9)},
	"quill_hawk": {"arch": "shooter", "shape": "winged", "hp": 3, "c": Color(0.85, 0.82, 0.75), "d": Color(0.3, 0.32, 0.4), "l": Color(1, 1, 1), "e": Color(0.95, 0.6, 0.2)},
	# 12 Palimpsest Sea — layered water
	"ink_eel": {"arch": "flyer", "shape": "serpent", "hp": 3, "c": Color(0.2, 0.35, 0.6), "d": Color(0.05, 0.1, 0.25), "l": Color(0.55, 0.8, 0.95), "e": Color(0.95, 0.95, 0.5)},
	"draft_crab": {"arch": "walker", "shape": "insect", "hp": 4, "c": Color(0.45, 0.55, 0.7), "d": Color(0.15, 0.2, 0.3), "l": Color(0.8, 0.9, 1.0), "e": Color(0.95, 0.95, 0.5)},
	"bubble_reader": {"arch": "shooter", "shape": "orb", "hp": 2, "c": Color(0.5, 0.75, 0.9, 0.7), "d": Color(0.1, 0.25, 0.4), "l": Color(1, 1, 1), "e": Color(0.95, 0.95, 0.5)},
	# 13 Clockwork Calendar — brass
	"date_wheel": {"arch": "charger", "shape": "wheel", "hp": 4, "c": Color(0.82, 0.62, 0.25), "d": Color(0.35, 0.22, 0.06), "l": Color(1.0, 0.88, 0.5), "e": Color(0.2, 0.8, 0.8)},
	"tick_beetle": {"arch": "hopper", "shape": "insect", "hp": 3, "c": Color(0.7, 0.5, 0.2), "d": Color(0.3, 0.18, 0.05), "l": Color(1.0, 0.85, 0.45), "e": Color(0.2, 0.8, 0.8)},
	"pendulum_bob": {"arch": "flyer", "shape": "orb", "hp": 3, "c": Color(0.85, 0.7, 0.3), "d": Color(0.35, 0.25, 0.08), "l": Color(1, 0.95, 0.7), "e": Color(0.2, 0.8, 0.8)},
	# 14 Edge of the Page — white void
	"blank_one": {"arch": "walker", "shape": "blob", "hp": 4, "c": Color(0.95, 0.95, 0.95), "d": Color(0.6, 0.6, 0.65), "l": Color(1, 1, 1), "e": Color(0.1, 0.1, 0.1)},
	"tear_fly": {"arch": "flyer", "shape": "page", "hp": 2, "c": Color(0.9, 0.9, 0.88), "d": Color(0.5, 0.5, 0.55), "l": Color(1, 1, 1), "e": Color(0.1, 0.1, 0.1)},
	"void_mouth": {"arch": "shooter", "shape": "orb", "hp": 3, "c": Color(0.12, 0.12, 0.14), "d": Color(0.0, 0.0, 0.0), "l": Color(0.85, 0.85, 0.9), "e": Color(1, 1, 1)},
	# 15 The Writer's Desk — candle and ink
	"stray_stroke": {"arch": "charger", "shape": "scribble", "hp": 3, "c": Color(0.1, 0.08, 0.15), "d": Color(0.0, 0.0, 0.0), "l": Color(0.4, 0.35, 0.55), "e": Color(1.0, 0.75, 0.3)},
	"wax_drip": {"arch": "hopper", "shape": "wax", "hp": 3, "c": Color(0.95, 0.88, 0.7), "d": Color(0.6, 0.5, 0.3), "l": Color(1, 1, 0.9), "e": Color(1.0, 0.5, 0.15)},
	"blot_spitter": {"arch": "shooter", "shape": "blob", "hp": 3, "c": Color(0.12, 0.1, 0.22), "d": Color(0.02, 0.02, 0.05), "l": Color(0.4, 0.4, 0.7), "e": Color(1.0, 0.75, 0.3)},
	# 16 The Lost Concordance — gold and dust
	"index_hound": {"arch": "charger", "shape": "hound", "hp": 4, "c": Color(0.85, 0.7, 0.35), "d": Color(0.35, 0.25, 0.1), "l": Color(1.0, 0.92, 0.6), "e": Color(0.9, 0.2, 0.2)},
	"cross_ref": {"arch": "flyer", "shape": "star", "hp": 2, "c": Color(0.95, 0.82, 0.45), "d": Color(0.4, 0.3, 0.1), "l": Color(1, 1, 0.8), "e": Color(0.9, 0.2, 0.2)},
	"dust_reader": {"arch": "shooter", "shape": "blob", "hp": 3, "c": Color(0.75, 0.65, 0.45), "d": Color(0.3, 0.25, 0.15), "l": Color(0.95, 0.9, 0.7), "e": Color(0.9, 0.2, 0.2)},
	# 17 Gutter of Spilled Ink — black rivers
	"spill_leech": {"arch": "walker", "shape": "serpent", "hp": 3, "c": Color(0.08, 0.08, 0.12), "d": Color(0.0, 0.0, 0.0), "l": Color(0.35, 0.4, 0.6), "e": Color(0.6, 1.0, 0.6)},
	"rain_drop": {"arch": "hopper", "shape": "blob", "hp": 2, "c": Color(0.15, 0.15, 0.25), "d": Color(0.02, 0.02, 0.06), "l": Color(0.5, 0.55, 0.8), "e": Color(0.6, 1.0, 0.6)},
	"gutter_gull": {"arch": "flyer", "shape": "winged", "hp": 2, "c": Color(0.25, 0.25, 0.32), "d": Color(0.05, 0.05, 0.08), "l": Color(0.6, 0.62, 0.75), "e": Color(0.6, 1.0, 0.6)},
	# 18 Garden of Calligraphy — flowing letters
	"knot_serpent": {"arch": "flyer", "shape": "serpent", "hp": 3, "c": Color(0.12, 0.3, 0.28), "d": Color(0.03, 0.1, 0.1), "l": Color(0.45, 0.85, 0.7), "e": Color(1.0, 0.8, 0.3)},
	"reed_stalker": {"arch": "charger", "shape": "needle", "hp": 3, "c": Color(0.55, 0.6, 0.3), "d": Color(0.2, 0.25, 0.1), "l": Color(0.9, 0.95, 0.6), "e": Color(1.0, 0.8, 0.3)},
	"dot_spitter": {"arch": "shooter", "shape": "flower", "hp": 3, "c": Color(0.2, 0.5, 0.45), "d": Color(0.05, 0.18, 0.15), "l": Color(0.7, 0.95, 0.85), "e": Color(1.0, 0.8, 0.3)},
	# 19 Theatre of Stories — paper stage
	"puppet_player": {"arch": "walker", "shape": "puppet", "hp": 4, "c": Color(0.85, 0.3, 0.25), "d": Color(0.25, 0.08, 0.06), "l": Color(0.98, 0.85, 0.6), "e": Color(1, 1, 1)},
	"shadow_double": {"arch": "charger", "shape": "puppet", "hp": 3, "c": Color(0.08, 0.06, 0.1), "d": Color(0.0, 0.0, 0.0), "l": Color(0.3, 0.25, 0.35), "e": Color(1.0, 0.85, 0.4)},
	"curtain_bat": {"arch": "flyer", "shape": "winged", "hp": 2, "c": Color(0.6, 0.1, 0.15), "d": Color(0.25, 0.03, 0.05), "l": Color(0.95, 0.75, 0.3), "e": Color(1, 1, 1)},
	# 20 The First Draft — pencil on white
	"scribble": {"arch": "charger", "shape": "scribble", "hp": 3, "c": Color(0.35, 0.35, 0.38), "d": Color(0.15, 0.15, 0.17), "l": Color(0.7, 0.7, 0.72), "e": Color(0.9, 0.2, 0.2)},
	"eraser_crumb": {"arch": "hopper", "shape": "block", "hp": 3, "c": Color(0.92, 0.6, 0.62), "d": Color(0.55, 0.3, 0.32), "l": Color(1, 0.85, 0.85), "e": Color(0.15, 0.15, 0.17)},
	"sketch_bird": {"arch": "flyer", "shape": "winged", "hp": 2, "c": Color(0.85, 0.85, 0.86), "d": Color(0.35, 0.35, 0.38), "l": Color(1, 1, 1), "e": Color(0.15, 0.15, 0.17)},
}

const HALF := Vector2(32, 28)
const SIGHT := 7.0 * WorldPhysics.TILE
enum S { IDLE, WINDUP, ACT, RECOVER, DAZED, DEAD }

var kind := "thorn_crawler"
var spec: Dictionary = {}
var arch := "walker"
var shape := "blob"
var col := Color.WHITE
var dark := Color.BLACK
var lite := Color.WHITE
var eye_col := Color.RED

var state := S.IDLE
var dir := -1
var health := HealthComponent.new()
var timer := 0.0
var cool := 0.0
var home := Vector2.ZERO
var _t := 0.0
var _flash := 0.0
var _squash := Vector2.ONE
var _aim := Vector2.RIGHT


func setup(kind_id: String) -> void:
	kind = kind_id if KINDS.has(kind_id) else "thorn_crawler"
	spec = KINDS[kind]
	arch = String(spec["arch"])
	shape = String(spec["shape"])
	col = spec["c"]
	dark = spec["d"]
	lite = spec["l"]
	eye_col = spec["e"]


func flies() -> bool:
	return arch == "flyer"


func _ready() -> void:
	InkMaterial.apply(self)   # painterly texture on the body
	if spec.is_empty():
		setup(kind)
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
	health.setup(float(spec["hp"]))
	health.died.connect(_die)
	home = position
	_t = fmod(absf(position.x) * 0.013, 3.0)


func _physics_process(delta: float) -> void:
	if state == S.DEAD:
		return
	_t += delta
	timer -= delta
	cool = maxf(cool - delta, 0.0)
	_flash = maxf(_flash - delta, 0.0)
	_squash = _squash.lerp(Vector2.ONE, minf(1.0, delta * 9.0))
	var p := get_tree().get_first_node_in_group("player") as PlayerController
	var sees := false
	var to_p := Vector2.ZERO
	if p != null and not p.dead:
		to_p = p.global_position - global_position
		sees = to_p.length() < SIGHT and (flies() or absf(to_p.y) < 3.5 * WorldPhysics.TILE)
	match arch:
		"flyer":
			_fly(delta, p, sees, to_p)
		_:
			_ground(delta, sees, to_p)
	if p != null and not p.dead and state != S.DAZED \
			and CombatSystem.rects_touch(global_position, HALF * 0.85, p.global_position, PlayerController.HALF):
		p.take_hit(1.0 if state == S.ACT else 0.5, global_position)
	queue_redraw()


func _ground(delta: float, sees: bool, to_p: Vector2) -> void:
	match state:
		S.IDLE:
			var speed := 58.0 if arch != "shooter" else 32.0
			speed *= 0.85 + 0.15 * sin(_t * 1.3)   # an unhurried, uneven gait, not a conveyor belt
			velocity.x = dir * speed
			if is_on_wall() or _edge_ahead():
				dir = -dir
			if sees and cool <= 0.0 and arch != "walker" and is_on_floor():
				dir = 1 if to_p.x > 0.0 else -1
				_aim = to_p.normalized()
				state = S.WINDUP
				timer = 0.7
		S.WINDUP:   # the tell: it stops, shivers and its eye flares
			velocity.x = 0.0
			var k := 1.0 - maxf(timer, 0.0) / 0.7
			_squash = Vector2(1.0 + 0.18 * k + sin(_t * 70.0) * 0.03, 1.0 - 0.22 * k)
			if timer <= 0.0:
				state = S.ACT
				match arch:
					"charger":
						timer = 1.0
						AudioManager.play("transit", 0.8, -6.0)
					"hopper":
						velocity = Vector2(dir * 330.0, -760.0)
						_squash = Vector2(0.75, 1.3)
						AudioManager.play("jump", 0.8, -4.0)
					"shooter":
						_shoot()
						state = S.RECOVER
						timer = 0.6
		S.ACT:
			match arch:
				"charger":
					velocity.x = move_toward(velocity.x, dir * 400.0, 1600.0 * get_physics_process_delta_time())   # builds up speed
					if is_on_wall() or timer <= 0.0 or _edge_ahead():
						_squash = Vector2(1.3, 0.7)
						state = S.DAZED if is_on_wall() else S.RECOVER
						timer = 0.9
						velocity.x = -dir * 120.0
						if is_on_wall():
							AudioManager.play("clang", 0.8, -4.0)
				"hopper":
					if is_on_floor() and velocity.y >= 0.0:
						_squash = Vector2(1.35, 0.65)
						velocity.x = 0.0
						state = S.RECOVER
						timer = 0.5
						AudioManager.play("land", 0.8, -4.0)
				_:
					state = S.RECOVER
		S.RECOVER, S.DAZED:
			velocity.x = move_toward(velocity.x, 0.0, 1400.0 * delta)
			if timer <= 0.0:
				state = S.IDLE
				cool = 1.6
	velocity.y = minf(velocity.y + WorldPhysics.GRAVITY_FALL * delta, 1800.0)
	move_and_slide()


func _fly(delta: float, p: PlayerController, sees: bool, to_p: Vector2) -> void:
	var want := Vector2.ZERO
	match state:
		S.IDLE:
			want = home + Vector2(sin(_t * 0.9) * 90.0, sin(_t * 1.7) * 30.0) - global_position
			velocity = velocity.lerp(want * 2.0, minf(1.0, delta * 3.0))
			if sees and cool <= 0.0:
				state = S.WINDUP
				timer = 0.65
		S.WINDUP:
			velocity = velocity.lerp(-to_p.normalized() * 120.0, minf(1.0, delta * 6.0))
			_squash = Vector2(1.0 + sin(_t * 60.0) * 0.05, 1.0)
			if timer <= 0.0 and p != null:
				_aim = (p.global_position - global_position).normalized()
				state = S.ACT
				timer = 0.8
				AudioManager.play("transit", 1.3, -7.0)
		S.ACT:
			velocity = velocity.lerp(_aim * 420.0, minf(1.0, delta * 4.0))
			if timer <= 0.0:
				state = S.RECOVER
				timer = 1.2
		S.RECOVER, S.DAZED:
			want = home - global_position
			velocity = velocity.lerp(want.normalized() * 220.0, minf(1.0, delta * 2.0))
			if timer <= 0.0 or want.length() < 30.0:
				state = S.IDLE
				cool = 1.5
	move_and_slide()
	if is_on_wall() or is_on_ceiling() or is_on_floor():
		if state == S.ACT:
			state = S.RECOVER
			timer = 1.0


func _shoot() -> void:
	var orb := InkOrb.new()
	orb.position = position + Vector2(dir * 30.0, -10.0)
	orb.vel = _aim * 330.0
	orb.tint = eye_col
	get_parent().add_child(orb)
	_squash = Vector2(1.25, 0.8)
	AudioManager.play("shoot", 1.1, -4.0)


func _edge_ahead() -> bool:
	if not is_on_floor():
		return false
	var from := global_position + Vector2(dir * (HALF.x + 8.0), 0.0)
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, HALF.y + 30.0), WorldPhysics.LAYER_WORLD)
	return get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func on_parried(from: Vector2) -> void:
	if state == S.DEAD:
		return
	state = S.DAZED
	timer = 1.3
	velocity = Vector2(signf(global_position.x - from.x) * 320.0, -240.0 if not flies() else 0.0)


func take_hit(damage: float, from_pos: Vector2, _kind := "body", _source := "melee") -> bool:
	if state == S.DEAD:
		return false
	health.damage(damage * (2.0 if state == S.DAZED else 1.0))
	_flash = 0.14
	_squash = Vector2(1.25, 0.8)
	velocity += (global_position - from_pos).normalized() * 220.0
	InkFX.splash(get_parent(), position, from_pos, 8, dark, 400.0)
	InkFX.hit_stop(get_tree())
	AudioManager.play("hit")
	if state == S.WINDUP and arch != "hopper":
		state = S.RECOVER
		timer = 0.4
	return true


func _die() -> void:
	state = S.DEAD
	collision_layer = 0
	InkCoin.spill(get_parent(), position, 2 + int(float(spec["hp"]) * 0.5))
	InkFX.splash(get_parent(), position, position, 20, dark, 520.0)
	InkFX.scraps(get_parent(), position, 6)
	defeated.emit()
	var tw := create_tween()
	tw.tween_property(self, "_squash", Vector2(1.6, 0.2), 0.3)
	tw.parallel().tween_property(self, "modulate:a", 0.0, 0.45)
	tw.tween_callback(queue_free)


# ------------------------------------------------------------------ drawing
func _draw() -> void:
	var mod := Color(2, 2, 2) if _flash > 0.0 else Color.WHITE
	var c := col * mod
	var dk := dark * mod
	var lt := lite * mod
	var f := float(dir)
	if not flies():
		draw_set_transform(Vector2(0, HALF.y), 0.0, Vector2(1.0, 0.22))
		draw_circle(Vector2.ZERO, 38.0 * _squash.x, Color(0, 0, 0, 0.3))
	var feet := Vector2(0, HALF.y) if not flies() else Vector2.ZERO
	var rot := PI if state == S.DAZED and not flies() else 0.0
	draw_set_transform(feet - feet * _squash.y, rot, _squash)
	var walk := sin(_t * 9.0) if state == S.IDLE else sin(_t * 22.0) * 0.6
	var eye_r := 4.0 + (5.0 if state == S.WINDUP else 0.0)
	var eye := Vector2(14 * f, -12)
	match shape:
		"spiky":
			for i in range(9):
				var a := PI + i * PI / 8.0
				var b := Vector2(cos(a), sin(a) * 0.8)
				draw_colored_polygon(PackedVector2Array([b * 20.0 + Vector2(cos(a + 0.3), 0) * 6.0, b * 20.0 - Vector2(cos(a + 0.3), 0) * 6.0, b * (36.0 + sin(_t * 4.0 + i) * 3.0)]), dk)
			_ellipse(Vector2(0, 4), Vector2(30, 22), c)
			_ellipse(Vector2(-6, -4), Vector2(14, 8), lt)
			_legs(4, walk, dk)
		"flower":
			draw_line(Vector2(0, 28), Vector2(0, 0), dk, 6.0)
			for i in range(6):
				var a := _t * 0.6 + i * TAU / 6.0
				_ellipse(Vector2(cos(a), sin(a)) * 18.0 + Vector2(0, -12), Vector2(13, 9), c)
			draw_circle(Vector2(0, -12), 11.0, dk)
			eye = Vector2(0, -12)
		"winged":
			var flap := sin(_t * (16.0 if state == S.ACT else 8.0))
			for s: float in [-1.0, 1.0]:
				draw_colored_polygon(PackedVector2Array([Vector2(s * 6, -4), Vector2(s * 40, -18 - flap * 18.0), Vector2(s * 30, 8 + flap * 6.0)]), c)
				draw_line(Vector2(s * 6, -4), Vector2(s * 40, -18 - flap * 18.0), dk, 2.0)
			_ellipse(Vector2.ZERO, Vector2(12, 18), dk)
			_ellipse(Vector2(0, -4), Vector2(6, 9), lt)
			eye = Vector2(4 * f, -8)
		"comma":
			draw_circle(Vector2(0, -6), 22.0, c)
			draw_colored_polygon(PackedVector2Array([Vector2(-14, 6), Vector2(14, 6), Vector2(-10 * f, 30)]), c)
			draw_arc(Vector2(0, -6), 22.0, 0, TAU, 24, dk, 3.0)
			draw_line(Vector2(18 * f, -26), Vector2(40 * f, -40 + walk * 4.0), lt, 4.0)   # a spear
			_legs(2, walk, dk)
		"orb":
			var bob := sin(_t * 2.0) * 4.0
			draw_circle(Vector2(0, bob), 26.0, Color(c, 0.35))
			draw_circle(Vector2(0, bob), 20.0, c)
			draw_arc(Vector2(0, bob), 26.0, _t, _t + 4.5, 20, lt, 2.0)
			draw_circle(Vector2(0, bob), 10.0, Color.WHITE * mod)
			eye = Vector2(4 * f, bob)
			eye_r += 2.0
		"insect":
			_legs(6, walk, dk)
			_ellipse(Vector2(-6 * f, 4), Vector2(24, 15), c)
			_ellipse(Vector2(18 * f, -2), Vector2(12, 11), dk)
			draw_line(Vector2(24 * f, -8), Vector2(36 * f, -24 + walk * 3.0), dk, 2.0)
			_ellipse(Vector2(-10 * f, -2), Vector2(10, 5), lt)
			eye = Vector2(22 * f, -4)
		"needle":
			_legs(2, walk, dk)
			draw_colored_polygon(PackedVector2Array([Vector2(-26 * f, -6), Vector2(-26 * f, 10), Vector2(40 * f, 2)]), c)
			draw_circle(Vector2(-18 * f, 2), 9.0, dk)
			draw_line(Vector2(-26 * f, 2), Vector2(-46 * f, 12 + walk * 6.0), lt, 2.0)   # trailing thread
			eye = Vector2(6 * f, 0)
		"wheel":
			var spin := _t * (8.0 if state == S.ACT else 2.5) * f
			draw_circle(Vector2(0, -2), 28.0, dk)
			for i in range(10):
				var a := spin + i * TAU / 10.0
				draw_line(Vector2(cos(a), sin(a)) * 22.0 + Vector2(0, -2), Vector2(cos(a), sin(a)) * 31.0 + Vector2(0, -2), c, 6.0)
			draw_circle(Vector2(0, -2), 20.0, c)
			draw_arc(Vector2(0, -2), 14.0, spin, spin + 5.0, 16, lt, 3.0)
			eye = Vector2(0, -2)
		"flame":
			var fl := sin(_t * 12.0) * 3.0
			draw_colored_polygon(PackedVector2Array([Vector2(-18, 10), Vector2(18, 10), Vector2(8 + fl, -14), Vector2(fl, -38), Vector2(-8 + fl, -14)]), c)
			draw_colored_polygon(PackedVector2Array([Vector2(-9, 10), Vector2(9, 10), Vector2(fl * 0.5, -18)]), lt)
			draw_circle(Vector2(0, 12), 10.0, dk)
			eye = Vector2(4 * f, -2)
		"page":
			var bend := sin(_t * 5.0) * 6.0
			draw_colored_polygon(PackedVector2Array([Vector2(-24, -22 + bend), Vector2(22, -26), Vector2(26, 22 - bend), Vector2(-22, 24)]), c)
			for k in range(4):
				draw_line(Vector2(-16, -12 + k * 9), Vector2(16, -14 + k * 9), dk, 2.0)
			draw_line(Vector2(-24, -22 + bend), Vector2(-22, 24), lt, 2.0)
			if not flies():
				_legs(2, walk, dk)
		"shard":
			draw_colored_polygon(PackedVector2Array([Vector2(0, -36), Vector2(22, -4), Vector2(10, 28), Vector2(-14, 26), Vector2(-24, -6)]), c)
			draw_polyline(PackedVector2Array([Vector2(0, -36), Vector2(22, -4), Vector2(10, 28), Vector2(-14, 26), Vector2(-24, -6), Vector2(0, -36)]), lt, 2.0)
			draw_line(Vector2(-8, -20), Vector2(4, 10), Color(1, 1, 1, 0.6), 3.0)
		"block":
			_legs(4, walk, dk)
			draw_rect(Rect2(-28, -26, 56, 46), c)
			draw_rect(Rect2(-28, -26, 56, 8), lt)
			draw_rect(Rect2(-28, -26, 56, 46), dk, false, 3.0)
		"star":
			var sp := _t * (9.0 if state == S.ACT else 1.5)
			for i in range(6):
				var a := sp + i * TAU / 6.0
				draw_line(Vector2.ZERO, Vector2(cos(a), sin(a)) * 30.0, c, 9.0)
				draw_circle(Vector2(cos(a), sin(a)) * 30.0, 5.0, lt)
			draw_circle(Vector2.ZERO, 12.0, dk)
			eye = Vector2.ZERO
		"wax":
			var melt := sin(_t * 2.0) * 3.0
			_ellipse(Vector2(0, 4), Vector2(30, 24 + melt), c)
			draw_circle(Vector2(-16, 22 + melt), 7.0, c)
			draw_circle(Vector2(12, 26), 5.0, c)
			_ellipse(Vector2(-6, -8), Vector2(12, 7), lt)
			draw_arc(Vector2(0, 6), 12.0, 0, TAU, 16, dk, 3.0)   # the pressed seal mark
		"serpent":
			for i in range(7):
				var x := -float(i) * 11.0 * f
				var y := sin(_t * 6.0 - i * 0.8) * 8.0
				draw_circle(Vector2(x, y), 13.0 - i * 1.2, c if i % 2 == 0 else dk)
			draw_circle(Vector2(6 * f, sin(_t * 6.0) * 8.0), 14.0, c)
			eye = Vector2(10 * f, sin(_t * 6.0) * 8.0 - 4.0)
		"kite":
			var sway := sin(_t * 3.0) * 0.2
			var pts := PackedVector2Array([Vector2(0, -34), Vector2(24, -4), Vector2(0, 30), Vector2(-24, -4)])
			for i in range(pts.size()):
				pts[i] = pts[i].rotated(sway)
			draw_colored_polygon(pts, c)
			draw_line(pts[0], pts[2], dk, 2.0)
			draw_line(pts[1], pts[3], dk, 2.0)
			draw_polyline(PackedVector2Array([pts[2], pts[2] + Vector2(8, 14), pts[2] + Vector2(-4, 28), pts[2] + Vector2(6, 42)]), lt, 2.0)
			eye = Vector2(4 * f, -6)
		"hound":
			_legs(4, walk * 1.4, dk)
			_ellipse(Vector2(-4 * f, 0), Vector2(30, 16), c)
			_ellipse(Vector2(24 * f, -12), Vector2(14, 11), c)
			draw_colored_polygon(PackedVector2Array([Vector2(20 * f, -22), Vector2(28 * f, -22), Vector2(22 * f, -36)]), dk)
			draw_line(Vector2(-32 * f, -4), Vector2(-46 * f, -18 + walk * 6.0), dk, 4.0)
			eye = Vector2(28 * f, -14)
		"puppet":
			for s: float in [-1.0, 1.0]:   # strings from above
				draw_line(Vector2(s * 12, -26), Vector2(s * 16, -80), Color(lt, 0.5), 1.0)
			draw_circle(Vector2(0, -20), 12.0, c)
			draw_line(Vector2(0, -8), Vector2(0, 12), dk, 5.0)
			draw_line(Vector2(0, -2), Vector2(18 * f, -10 + walk * 8.0), dk, 4.0)
			draw_line(Vector2(0, -2), Vector2(-16 * f, 4 - walk * 6.0), dk, 4.0)
			draw_line(Vector2(0, 12), Vector2(10, 28 + walk * 2.0), dk, 4.0)
			draw_line(Vector2(0, 12), Vector2(-10, 28 - walk * 2.0), dk, 4.0)
			draw_colored_polygon(PackedVector2Array([Vector2(-14, -4), Vector2(14, -4), Vector2(10, 14), Vector2(-10, 14)]), c)
			eye = Vector2(4 * f, -22)
		"scribble":
			var pts := PackedVector2Array()
			for i in range(16):
				var a := i * 1.7 + _t * 3.0
				pts.append(Vector2(cos(a) * (24.0 + sin(i * 3.1 + _t * 9.0) * 6.0), sin(a * 1.3) * 22.0))
			draw_polyline(pts, c, 4.0, true)
			draw_polyline(pts, Color(lt, 0.4), 1.5, true)
		_:   # blob
			var wob := sin(_t * 3.0) * 2.0
			_ellipse(Vector2(0, 4), Vector2(30 + wob, 24 - wob), c)
			_ellipse(Vector2(-8, -6), Vector2(12, 7), lt)
			_ellipse(Vector2(0, 22), Vector2(26, 6), dk)
	# the eye: one bright point that flares during the tell
	draw_circle(eye, eye_r + 4.0, Color(eye_col, 0.3))
	draw_circle(eye, eye_r, eye_col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _ellipse(c: Vector2, r: Vector2, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(18):
		var a := i * TAU / 18.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_colored_polygon(pts, color)


func _legs(n: int, walk: float, color: Color) -> void:
	for i in range(n):
		var lx := -22.0 + i * (44.0 / maxf(1.0, n - 1.0))
		var ph := walk * (1.0 if i % 2 == 0 else -1.0)
		draw_line(Vector2(lx, 16), Vector2(lx + ph * 6.0, 28), color, 3.0, true)
