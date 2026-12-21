class_name SeamTraveler2D
extends RefCounted
## Per-body travel state: personal gravity, loop speed allowance, anti ping-pong cooldowns.
## Owned by the player, enemies, the boss and projectiles; all use exactly the same rules.

signal gravity_restored

var gravity_dir := Vector2.DOWN
var loop_timer := 0.0
var inverted_timer := 0.0
var recurrence_passes := 0
var is_player := false
var _cooldowns := {}   # link instance id -> seconds left
var _window := 0.0
var _count := 0


func tick(delta: float) -> void:
	loop_timer = maxf(loop_timer - delta, 0.0)
	_window -= delta
	if _window <= 0.0:
		_window = 1.0
		_count = 0
	if inverted_timer > 0.0:
		inverted_timer -= delta
		if inverted_timer <= 0.0:
			reset_gravity()
	for k in _cooldowns.keys():
		_cooldowns[k] -= delta
		if _cooldowns[k] <= 0.0:
			_cooldowns.erase(k)


func on_cooldown(link: SeamLink) -> bool:
	return _cooldowns.has(link.get_instance_id())


func is_inverted() -> bool:
	return gravity_dir.distance_to(Vector2.DOWN) > 0.01


func reset_gravity() -> void:
	if is_inverted():
		gravity_dir = Vector2.DOWN
		inverted_timer = 0.0
		gravity_restored.emit()


func terminal_speed() -> float:
	return WorldPhysics.TERMINAL_LOOP if loop_timer > 0.0 else WorldPhysics.TERMINAL


## Asks SeamManager whether this motion enters a relation. On success updates the bookkeeping
## and returns {"pos", "vel", "tau", "link", "from", "to"}; the caller moves the body.
func step(body: Node2D, center: Vector2, vel: Vector2, half: Vector2, dt: float) -> Dictionary:
	if _count >= WorldPhysics.MAX_TRANSITS_PER_SECOND and loop_timer <= 0.0:
		return {}
	var t: Dictionary = SeamManager.find_transit(body, center, vel, half, dt, self)
	if t.is_empty():
		return t
	var link: SeamLink = t["link"]
	_cooldowns[link.get_instance_id()] = WorldPhysics.TRANSIT_COOLDOWN
	_count += 1
	match link.kind:
		SurfaceResolver.Kind.INVERSION:
			gravity_dir = SurfaceResolver.map_gravity(gravity_dir, t["from"], t["to"]).round()
			inverted_timer = WorldPhysics.INVERTED_GRAVITY_TIME if is_inverted() else 0.0
		SurfaceResolver.Kind.RECURRENCE:
			loop_timer = WorldPhysics.LOOP_GRACE
			recurrence_passes += 1
		SurfaceResolver.Kind.CONTINUITY:
			# a fall that comes back out still falling (floor seam to ceiling seam) is a loop too:
			# the basic relation can build a well, so the main path never needs Recurrence
			var out_vel: Vector2 = t["vel"]
			if vel.dot(gravity_dir) > 0.0 and out_vel.dot(gravity_dir) > 0.0:
				loop_timer = WorldPhysics.LOOP_GRACE
	SeamManager.after_transit(link, body, self)
	return t
