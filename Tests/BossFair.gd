extends Node
## Hard, not impossible (Dec 22, the owner). A robot with a person's limits plays each boss from start
## to end: it sees a blow only REACT seconds after it is shown, picks a new action ten times a second,
## walks, jumps and cuts, and nothing else (no relations, tools or parry). Counted: how many blows land
## on it until he falls, from which moves, and how many hearts he gave back. A hero has five.
## Usage: godot --headless --fixed-fps 20 --path . res://Tests/BossFair.tscn -- only=quarry,steppe [runs=3]

const REACT := 0.25
const LOOK := 1.0          ## how far ahead it thinks, seconds
const STEP := 0.07
const LIMIT := 60 * 200    ## ticks a fight may last

var m: Node
var p: PlayerController
var b: GrandBoss
var _seen := {}            ## node id -> tick it was first seen
var _tick := 0
var _bx := 0.0


func _ready() -> void:
	var ids: Array = BossCatalog.BOSSES.keys()
	var runs := 3
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			ids = Array(a.substr(5).split(","))
		elif a.begins_with("runs="):
			runs = int(a.substr(5))
	m = load("res://Scenes/Main.tscn").instantiate()
	add_child(m)
	for i in range(3):
		await get_tree().physics_frame
	m.call("_new_game", true)
	for id: String in ids:
		var hits: Array[int] = []
		var secs: Array[int] = []
		var by := {}
		for r in range(runs):
			seed(hash(id) + r)
			await _fight(id, hits, secs, by)
		hits.sort()
		print("FAIR %-12s hearts lost %s  seconds %s  from %s" % [id, hits, secs, by])
	print("FAIR DONE")
	get_tree().quit()


func _fight(id: String, hits: Array[int], secs: Array[int], by: Dictionary) -> void:
	GameState.bosses_defeated.erase("boss_" + id)
	for r: Dictionary in RoomData.ROOMS:
		if r.has("boss") and r["boss"]["type"] == id:
			m.enter_room(r["id"])
	for i in range(5):
		await get_tree().physics_frame
	p = m.player
	b = m.room.grand
	p.position = Vector2(b.area.get_center().x - 300.0, b.area.end.y - 70.0)
	p.health.maximum = 999.0
	p.health.current = 500.0
	m.room.visible = false   # nothing is drawn: scenery costs time and decides nothing
	m.hud.visible = false
	for n in m.room.find_children("*", "Node2D", true, false):
		if n is Weather or n is Foliage or n is Architecture or n is FarLife or n is Wildlife or n is Clutter or n is HangingRoots:
			n.queue_free()
	_seen.clear()
	_tick = 0
	var taken := 0
	var last := 500.0
	var back := 0
	var fought := 0
	while is_instance_valid(b) and b.state != "dead" and _tick < LIMIT:
		await get_tree().physics_frame
		_tick += 1
		if not is_instance_valid(b) or b.state in ["wait", "intro"]:
			continue
		fought += 1
		if p.health.current < last - 0.01:
			taken += 1
			var who := b.move if b.move != "" else ("fury" if b.phase > 1 else "after")
			by[who] = int(by.get(who, 0)) + 1
		elif p.health.current > last + 0.5:
			back += 1
		last = p.health.current
		if _tick % 6 == 0:
			_think()
	for a: String in ["move_left", "move_right", "jump", "attack"]:
		Input.action_release(a)
	hits.append(taken - back if _tick < LIMIT else 99)
	secs.append(int(fought / 60.0))


## Tries ten short plans (stay, or a step or a run to either side, each with or without a jump) against everything it has
## had time to notice, and takes the one that is hit last and stands best for a cut.
func _think() -> void:
	var vb := (b.position.x - _bx) / 0.1
	_bx = b.position.x
	var threats: Array = []
	for h in get_tree().get_nodes_in_group(BossHazard.GROUP):
		var key := h.get_instance_id()
		if not _seen.has(key):
			_seen[key] = _tick
		if (_tick - int(_seen[key])) / 60.0 >= REACT and not h.is_queued_for_deletion():
			threats.append(h)
	var floor_now := p.is_on_floor()
	var best := -1e9
	var go := 0.0
	var leap := false
	for plan: Array in [[0.0, 0.0], [1.0, 0.15], [-1.0, 0.15], [1.0, LOOK], [-1.0, LOOK]]:
		var dir: float = plan[0]
		for j in range(2 if floor_now else 1):
			var v := _score(dir, plan[1], j == 1, threats, vb)
			if v > best:
				best = v
				go = dir
				leap = j == 1
	Input.action_release("move_left")
	Input.action_release("move_right")
	var gap := b.position.x - p.position.x
	var close := absf(gap) < b.half.x * 0.93 + 125.0 and absf(b.position.y - p.position.y) < b.half.y * 0.93 + 50.0 and b.body.modulate.a > 0.5
	if close and go == 0.0 and p.facing != int(signf(gap)):
		go = signf(gap)
	if go != 0.0:
		Input.action_press("move_right" if go > 0.0 else "move_left")
	if leap:
		Input.action_press("jump")
	elif floor_now or p.velocity.y > -100.0:
		Input.action_release("jump")
	Input.action_release("attack")
	if (close or _orb_near(threats)) and _tick % 18 == 0:
		Input.action_press("attack")


func _orb_near(threats: Array) -> bool:
	for h: Node2D in threats:
		if h is BossOrb and absf(h.position.x - p.position.x - p.facing * 90.0) < 80.0 and absf(h.position.y - p.position.y) < 70.0:
			return true
	return false


func _score(dir: float, lasts: float, leap: bool, threats: Array, vb: float) -> float:
	var q := p.position
	var vy := -p.tuning.jump_velocity() if leap else p.velocity.y
	var floor_y := b.area.end.y - PlayerController.HALF.y
	var hold := leap or Input.is_action_pressed("jump")
	var on := p.is_on_floor() and not leap
	var tau := 0.0
	while tau < LOOK:
		tau += STEP
		q.x = clampf(q.x + (dir * p.tuning.run_speed * STEP if tau < lasts + STEP else 0.0), b.area.position.x + 32.0, b.area.end.x - 32.0)
		if not on:
			vy += (p.tuning.gravity_rise if hold and vy < 0.0 else p.tuning.gravity_fall) * STEP
			q.y += vy * STEP
			if q.y >= floor_y:
				q.y = floor_y
				on = true
		if tau > p.invuln and _struck(q, tau, threats, vb):
			return -1000.0 * (LOOK + 0.1 - tau) - (3.0 if leap else 0.0)
	# nothing lands: stand at arm's length from him, off the walls, and do not hop about for nothing
	var reach := b.half.x * 0.93 + 95.0
	var gap := absf(b.position.x + vb * 0.3 - q.x)
	var safe := reach
	var care := 0.05
	if b.move == "blink" or b.body.wind > 0.0:   # nobody walks up to him while he vanishes or draws back
		safe = maxf(reach, absf(b.position.x - p.position.x))
	if b.body.wind > 0.35 and b.move in ["sweep", "blink", "echo", "rush"]:
		safe = b.half.x + 340.0
		care = 0.3   # he is about to strike: rather against the wall than under the blow
	var wall := minf(q.x - b.area.position.x, b.area.end.x - q.x)
	return -absf(gap - safe) * care - maxf(0.0, 260.0 - wall) * 0.06 - (4.0 if leap else 0.0)


func _struck(q: Vector2, tau: float, threats: Array, vb: float) -> bool:
	var half := PlayerController.HALF
	if b.danger and b.state == "fight":
		var c := b.position + Vector2(vb * tau, b.half.y * 0.1)
		var h := b.half * Vector2(0.62, 0.8)
		if b.low:
			c.y = b.area.end.y - GrandBoss.LOW * 0.5
			h = Vector2(b.half.x * 0.9, GrandBoss.LOW * 0.5)
		if CombatSystem.rects_touch(c, h + Vector2(10, 10), q, half):
			return true
	for n: Node2D in threats:
		if n is BossHazard:
			var z := n as BossHazard
			var t1 := z.t + tau
			if t1 < z.tell - 0.03 or t1 > z.tell + z.live:
				continue
			var at := z.position
			var rot := z._rot
			z.position += z.vel * (t1 - maxf(z.t, z.tell))
			if z.kind == "hand":
				z._rot = lerpf(z.a.x, z.a.y, (t1 - z.tell) / z.live)
			var yes := z.touches(q, half)
			z.position = at
			z._rot = rot
			if yes:
				return true
		elif n is BossOrb:
			var o := n as BossOrb
			if o.returned or o.wait > tau:
				continue
			var v := o.velocity
			var fly := tau
			if o.wait > 0.0:
				v = (p.position - o.position).normalized() * o.aim_speed
				fly = tau - o.wait
			var at := o.position + v * fly + Vector2(0, 0.5 * o.gravity * fly * fly)
			if o.bounce > 0.0 and at.y > b.area.end.y - o.radius:
				at.y = 2.0 * (b.area.end.y - o.radius) - at.y
			var d := (q - at).abs() - half
			if Vector2(maxf(d.x, 0.0), maxf(d.y, 0.0)).length() < o.radius:
				return true
	return false
