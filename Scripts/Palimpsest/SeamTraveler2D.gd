class_name SeamTraveler2D
extends RefCounted
## Per-body travel state: personal gravity, loop speed allowance, anti ping-pong cooldowns.
## Owned by the player, enemies, the boss and projectiles; all use exactly the same rules.

signal gravity_restored

var gravity_dir := Vector2.DOWN
var loop_timer := 0.0
var inverted_timer := 0.0
var recurrence_passes := 0
var feather_timer := 0.0    ## FEATHER: slow fall
var hover_timer := 0.0      ## PAUSE: held still in the air
var momentum_timer := 0.0   ## DASH / REBOUND: the air barely slows the body
var is_player := false
var _cooldowns := {}   # link instance id -> seconds left
var _window := 0.0
var _count := 0


func tick(delta: float) -> void:
	loop_timer = maxf(loop_timer - delta, 0.0)
	feather_timer = maxf(feather_timer - delta, 0.0)
	hover_timer = maxf(hover_timer - delta, 0.0)
	momentum_timer = maxf(momentum_timer - delta, 0.0)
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
	if feather_timer > 0.0:
		return WorldPhysics.FEATHER_TERMINAL
	return WorldPhysics.TERMINAL_LOOP if loop_timer > 0.0 else WorldPhysics.TERMINAL


## Asks SeamManager whether this motion enters a relation. On success updates the bookkeeping
## and returns {"pos", "vel", "tau", "link", "from", "to"}; the caller moves the body.
func step(body: Node2D, center: Vector2, vel: Vector2, half: Vector2, dt: float) -> Dictionary:
	if _count >= WorldPhysics.MAX_TRANSITS_PER_SECOND and loop_timer <= 0.0:
		return {}
	var t: Dictionary = SeamManager.find_transit(body, center, vel, half, dt, self)
	if t.is_empty():
		return t
	var from: SeamNode2D = t["from"]
	if from.has_meta("brittle") and is_instance_valid(from.get_meta("brittle")):   # a seam on brittle vellum
		var b: Brittle = from.get_meta("brittle")
		var into := vel.dot(-from.normal)
		if b.try_break(into):
			return {}   # fast enough: it breaks, and the body falls on through instead of crossing
		b.strain(into / b.threshold)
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
		SurfaceResolver.Kind.REBOUND:   # out harder, the run along the seam turned back
			var to: SeamNode2D = t["to"]
			var ov: Vector2 = t["vel"]
			var ln := maxf(ov.dot(to.normal) * WorldPhysics.REBOUND_BOOST, WorldPhysics.REBOUND_MIN)
			var lt := -ov.dot(to.tangent) * WorldPhysics.REBOUND_BOOST
			t["vel"] = to.normal * ln + to.tangent * lt
			loop_timer = WorldPhysics.LOOP_GRACE
			momentum_timer = WorldPhysics.MOMENTUM_TIME
		SurfaceResolver.Kind.DASH:   # twice as fast
			t["vel"] = (t["vel"] as Vector2) * WorldPhysics.DASH_BOOST
			loop_timer = WorldPhysics.LOOP_GRACE
			momentum_timer = WorldPhysics.MOMENTUM_TIME
		SurfaceResolver.Kind.SPRING:   # thrown out and up like a spring
			var to2: SeamNode2D = t["to"]
			var up := -gravity_dir
			var dir := (to2.normal + up).normalized() if to2.normal.dot(up) < 0.7 else up
			t["vel"] = dir * maxf(WorldPhysics.SPRING_SPEED, (t["vel"] as Vector2).length())
		SurfaceResolver.Kind.FEATHER:
			feather_timer = WorldPhysics.FEATHER_TIME
		SurfaceResolver.Kind.PAUSE:
			hover_timer = WorldPhysics.PAUSE_TIME
			t["vel"] = Vector2.ZERO
		SurfaceResolver.Kind.ECHO, SurfaceResolver.Kind.QUILL:   # the body carries them out once it has moved
			if body.has_method("seam_after"):
				body.call_deferred("seam_after", link.kind, (t["from"] as SeamNode2D).global_position)
	SeamManager.after_transit(link, body, self)
	return t
