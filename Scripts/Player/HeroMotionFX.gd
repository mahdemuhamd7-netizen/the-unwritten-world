class_name HeroMotionFX
extends Node2D
## The hero's motion graphics, drawn in world space (top_level) so they stay where they were born:
## a puff of dust at every footstep, a ring of dust and a push of air on a heavy landing, a kick of
## dust on take-off and on a sharp turn, and small drops of ink shaken from the scarf and cloak hem
## while he runs or falls fast. A landing and every sword swing also gust the grass and the hanging
## roots (Foliage.SWAY_GROUP). All drawn as soft discs in one pass: no extra particle nodes.

const DUST := Color(0.86, 0.82, 0.74)
const INK := Color(0.05, 0.04, 0.1)
const MAX := 140

var player: PlayerController
var _parts: Array[Dictionary] = []   ## {pos, vel, r, grow, life, max, col, drag, grav}
var _was_floor := true
var _last_facing := 1
var _drip_t := 0.0


func _ready() -> void:
	top_level = true
	z_index = 54   # just under the hero (55), over the world
	EventBus.player_footstep.connect(_on_step)
	EventBus.player_landed.connect(_on_land)


func _feet() -> Vector2:
	return player.global_position + player.traveler.gravity_dir * PlayerController.HALF.y


func _puff(at: Vector2, vel: Vector2, r: float, life: float, col := DUST, grow := 26.0, drag := 3.0, grav := -30.0) -> void:
	if _parts.size() >= MAX:
		_parts.pop_front()
	_parts.append({"pos": at, "vel": vel, "r": r, "grow": grow, "life": life, "max": life, "col": col, "drag": drag, "grav": grav})


func _on_step(_pos: Vector2) -> void:
	if player == null:
		return
	var back := -float(player.facing) * PlayerController.move_axis(player.traveler.gravity_dir)
	var up := -player.traveler.gravity_dir
	for i in range(3):
		_puff(_feet() + back * randf_range(4, 18), back * randf_range(50, 120) + up * randf_range(30, 70), randf_range(6, 10), randf_range(0.4, 0.6), DUST, 30.0)


func _on_land(_pos: Vector2, speed: float) -> void:
	if player == null or speed < 380.0:
		return
	var k := clampf((speed - 380.0) / 2200.0, 0.0, 1.0)
	var axis := PlayerController.move_axis(player.traveler.gravity_dir)
	var up := -player.traveler.gravity_dir
	var n := 10 + int(k * 14.0)
	for i in range(n):
		var s := 1.0 if i % 2 == 0 else -1.0
		var sp := randf_range(120, 260 + 380 * k)
		_puff(_feet() + axis * s * randf_range(4, 22), axis * s * sp + up * randf_range(10, 70), randf_range(7, 11 + 8 * k), randf_range(0.5, 0.75 + 0.3 * k), DUST, 40.0, 4.0)
	_gust(_feet(), 120.0 + 160.0 * k, 3.0 + 7.0 * k)


func _gust(at: Vector2, radius: float, strength: float) -> void:
	for n in get_tree().get_nodes_in_group(Foliage.SWAY_GROUP):
		if n.has_method("gust"):
			n.call("gust", at, radius, strength)


## A sword swing pushes the air in front of the blade.
func swing(center: Vector2) -> void:
	_gust(center, 150.0, 6.0)


func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	var g := player.traveler.gravity_dir
	var axis := PlayerController.move_axis(g)
	var on_floor := player.is_on_floor()
	# take-off kick
	if _was_floor and not on_floor and player.velocity.dot(g) < -200.0:
		for i in range(5):
			_puff(_feet() + axis * randf_range(-12, 12), axis * randf_range(-120, 120) + g * randf_range(-10, 30), randf_range(4, 6), 0.4)
	# a sharp turn while running digs in the heels
	if on_floor and player.facing != _last_facing and absf(player.velocity.dot(axis)) > 200.0:
		for i in range(4):
			_puff(_feet(), axis * float(player.facing) * -randf_range(60, 160) - g * randf_range(20, 60), randf_range(4, 6), 0.4)
	_was_floor = on_floor
	_last_facing = player.facing
	# drops of ink shaken loose from the scarf and hem while moving fast
	var speed := player.velocity.length()
	_drip_t -= delta
	if speed > 520.0 and _drip_t <= 0.0:
		_drip_t = 0.07
		var hem := player.global_position - axis * float(player.facing) * 18.0 + g * randf_range(-30, 20)
		_puff(hem, -player.velocity * 0.12 + g * 60.0, randf_range(1.6, 2.8), randf_range(0.3, 0.5), INK, -3.0, 1.0, 900.0)
	for p in _parts:
		var v: Vector2 = p["vel"]
		v *= maxf(0.0, 1.0 - float(p["drag"]) * delta)
		v += g * float(p["grav"]) * delta
		p["vel"] = v
		p["pos"] = (p["pos"] as Vector2) + v * delta
		p["r"] = maxf(0.5, float(p["r"]) + float(p["grow"]) * delta)
		p["life"] = float(p["life"]) - delta
	_parts = _parts.filter(func(p: Dictionary) -> bool: return float(p["life"]) > 0.0)
	queue_redraw()


var _batch: MeshBatch   ## every puff and drop in one mesh a frame (was up to 280 draw calls)


func _draw() -> void:
	if _batch == null:
		_batch = MeshBatch.new(self)
	_batch.begin()
	for p in _parts:
		var t := float(p["life"]) / float(p["max"])
		var c: Color = p["col"]
		var a := sqrt(t) * (0.34 if c == DUST else 0.9)   # thin: under the bloom a denser puff turns into a white ball
		var pos: Vector2 = p["pos"]
		if c == DUST:   # soft: a faint halo under a denser core
			_batch.disc(pos, float(p["r"]) * 1.5, Color(c, a * 0.35), 20)
		_batch.disc(pos, float(p["r"]), Color(c, a), 16)
	_batch.flush(true)
