class_name BossMoves
extends Node2D
## Everything a region boss can do. Each move is a coroutine that waits on the boss's own clock
## (ticked), so a stagger, a new phase or his death simply cuts it off (GrandBoss._cut).
## Rules kept by every move: he winds up first (BossBody.wind), whatever will hurt is drawn before it
## hurts, and there is always a way out for a hero who runs 330 px/s and jumps 250 px high.

signal ticked(delta: float)

const T := 96.0
const LOW := 150.0          ## a rush stays under this height, so it can be jumped

var spec: Dictionary = {}
var area := Rect2()
var half := Vector2(100, 180)
var body: BossBody
var facing := -1.0
var lift := 0.0             ## how far off the ground he floats at rest
var phase := 1
var danger := true          ## touching him hurts
var low := false            ## stretched low along the ground: only LOW high
var ghost := 0.0            ## leaves after-images while above zero
var _tilt := 0.0
var _squash := Vector2.ONE


# --- tools -------------------------------------------------------------------------------------------

func hero() -> PlayerController:
	return get_tree().get_first_node_in_group("player") as PlayerController


func hero_pos() -> Vector2:
	var p := hero()
	return p.position if p != null else area.get_center()


func haste() -> float:
	return [1.0, 0.93, 0.86][phase - 1]


func rest_y() -> float:
	return area.end.y - half.y - lift


func hand() -> Vector2:
	return position + Vector2(facing * half.x * 1.1, -half.y * 0.35)


func shake(amount: float, seconds := 0.25) -> void:
	var p := hero()
	if p != null and p.camera != null:
		p.camera.shake(amount, seconds)


func face_hero() -> void:
	facing = 1.0 if hero_pos().x > position.x else -1.0


func wait(s: float) -> void:
	while s > 0.0:
		s -= await ticked


## Gathers the blow: the arms go up, the eyes flare, and he turns to the hero.
func gather(s: float, sound := "boss_sweep") -> void:
	face_hero()
	AudioManager.play(sound, randf_range(0.85, 1.05), -4.0)
	var n := maxf(s * haste(), 0.38)   # never quicker than a person can answer
	var k := 0.0
	while k < 1.0:
		k += float(await ticked) / n
		body.wind = clampf(k, 0.0, 1.0)
		_squash = Vector2(1.0 + 0.07 * k, 1.0 - 0.08 * k)


func release(power := 8.0) -> void:
	body.wind = 0.0
	body.strike = 1.0
	_squash = Vector2(0.92, 1.09)
	shake(power, 0.18)


## Moves to [param to] in [param s] seconds; pow > 1 starts slowly, below 1 ends slowly.
func glide(to: Vector2, s: float, curve := 1.0, arc := 0.0) -> void:
	var from := position
	var k := 0.0
	while k < 1.0:
		k = minf(1.0, k + float(await ticked) / maxf(s, 0.02))
		position = from.lerp(to, pow(k, curve)) + Vector2(0, -arc * 4.0 * k * (1.0 - k))


func clamp_x(x: float) -> float:
	return clampf(x, area.position.x + half.x, area.end.x - half.x)


func orb(at: Vector2, v: Vector2, r := 20.0, opts := {}) -> BossOrb:
	var o := BossOrb.new()
	o.boss = self
	o.position = at
	o.velocity = v
	o.radius = r
	o.glyph = String(spec["glyph"])
	o.color = Color(String(spec["e"])).lerp(Color(String(spec["l"])), 0.25)
	for k: String in opts:
		o.set(k, opts[k])
	get_parent().add_child(o)
	return o


func hazard(kind: String, at: Vector2, opts := {}) -> BossHazard:
	return BossHazard.add(self, kind, at, opts)


func waves(speed := 640.0) -> void:
	for s: float in [-1.0, 1.0]:
		hazard("wave", Vector2(position.x + s * half.x * 0.6, area.end.y), {"tell": 0.36, "live": 4.0, "vel": Vector2(s * speed, 0), "size": Vector2(96, 92)})


func stomp() -> void:
	_squash = Vector2(1.28, 0.74)
	shake(20.0, 0.32)
	AudioManager.play("boss_slam", 1.0)
	MobileInputManager.buzz(35)
	var foot := Vector2(position.x, area.end.y - 8.0)
	InkFX.splash(get_parent(), foot, foot, 22, Color(String(spec["d"])).lightened(0.2), 760.0)
	InkFX.scraps(get_parent(), foot, 7, Color(String(spec["l"])))
	get_tree().call_group(Foliage.SWAY_GROUP, "gust", global_position, 900.0, 1.6)


func to_rest(s := 0.35) -> void:
	low = false
	await glide(Vector2(clamp_x(position.x), rest_y()), s, 0.6)


# --- the moves ---------------------------------------------------------------------------------------

func use(id: String, o: Dictionary) -> void:
	await call("m_" + id, o)
	low = false
	danger = true
	body.wind = 0.0


## A halo of his own letters forms around him, turns to look at the hero, and leaves one by one.
func m_volley(o: Dictionary) -> void:
	var n := int(o.get("n", 7)) + phase - 1
	var stay: bool = o.get("stay", false)
	gather(0.55, "boss_write")
	for i in range(n):
		var a := -PI * (0.08 + 0.84 * float(i) / float(n - 1))
		var at := position + Vector2(cos(a) * (half.x + 90.0), sin(a) * 130.0 - half.y * 0.45)
		at = at.clamp(area.position + Vector2(30, 30), area.end - Vector2(30, 60))
		orb(at, Vector2.ZERO, 21.0, {"wait": (0.62 + i * 0.13) * haste(), "aim_speed": 620.0 + 40.0 * phase, "stay": 0.9 if stay else 0.0})
		await wait(0.035)
	await wait(0.62 * haste())
	for i in range(n):
		body.strike = 0.6
		if i % 2 == 0:
			AudioManager.play("shoot", 0.9 + i * 0.03, -5.0)
		await wait(0.13 * haste())
	await wait(0.95 if stay else 0.2)


## Curtains of ink cross the room: stand still under the high ones, jump through the raised gap.
func m_gates(o: Dictionary) -> void:
	await gather(0.6, "boss_write")
	release()
	var from_left := hero_pos().x > area.get_center().x
	for i in range(int(o.get("n", 2)) + (1 if phase == 3 else 0)):
		var s := 1.0 if from_left else -1.0
		var x := area.position.x + 10.0 if from_left else area.end.x - 10.0
		var raised := i % 2 == 1
		hazard("wall", Vector2(x, area.end.y), {"tell": 0.7 * haste(), "live": 6.0, "vel": Vector2(s * 520.0, 0), "size": Vector2(64, 0),
			"gap": Vector2(92, 520) if raised else Vector2(0, 215)})
		AudioManager.play("boss_sweep", 0.8 + 0.2 * i, -4.0)
		await wait(1.15 * haste())
	await wait(1.4)


## He leaps out of sight; only his shadow stays, running after the hero, until he comes down on it.
func m_slam(o: Dictionary) -> void:
	await gather(0.5, "boss_sink")
	danger = false
	for i in range(int(o.get("n", 1)) + (1 if phase == 3 else 0)):
		_squash = Vector2(0.72, 1.32)
		ghost = 0.3
		shake(9.0)
		await glide(Vector2(position.x, area.position.y - half.y * 2.4), 0.24, 1.4)
		var mark := hazard("spike", Vector2(position.x, area.end.y), {"tell": 0.95 * haste(), "live": 0.02, "size": Vector2(half.x * 2.0, 0)})
		var left := 0.78 * haste()
		while left > 0.0:   # the shadow
			left -= await ticked
			position.x = move_toward(position.x, clamp_x(hero_pos().x), 900.0 * get_physics_process_delta_time())
			if is_instance_valid(mark):
				mark.position.x = position.x
		await wait((half.x * 0.62 + 44.0) / 330.0)   # it stops first, for as long as walking out from under him takes
		danger = true
		ghost = 0.25
		body.strike = 1.0
		await glide(Vector2(position.x, area.end.y - half.y), 0.13, 1.6)
		stomp()
		waves(600.0 + 40.0 * phase)
		danger = false
		await wait(0.42 * haste())
	danger = true
	await to_rest(0.3)


## Rings of letters burst out of him, each ring turned to fill the last one's gaps.
func m_burst(o: Dictionary) -> void:
	await gather(0.6, "boss_write")
	var n := int(o.get("n", 12))
	for r in range(int(o.get("rings", 2)) + (1 if phase == 3 else 0)):
		release(7.0)
		AudioManager.play("shoot", 0.7, -2.0)
		for i in range(n):
			var a := (i + 0.5 * (r % 2)) * TAU / n
			orb(position + Vector2.from_angle(a) * 60.0, Vector2.from_angle(a) * (330.0 + 30.0 * phase), 20.0, {"spin": 5.0})
		await gather(0.42, "boss_drop")
	release(3.0)
	await wait(0.4)


## A run of sword strokes, each with its own small wind-up and step.
func m_sweep(o: Dictionary) -> void:
	for i in range(int(o.get("n", 2)) + phase - 1):
		var gap := hero_pos().x - position.x   # he aims before he draws back: whoever steps away while he gathers is out of reach
		await gather(0.5 if i == 0 else 0.42)
		var d := signf(gap) * clampf(absf(gap) - half.x - 110.0, 0.0, 430.0)
		ghost = 0.2
		await glide(Vector2(clamp_x(position.x + d), rest_y()), 0.12, 0.7)
		release(9.0)
		AudioManager.play("attack", 0.6)
		hazard("arc", position + Vector2(facing * (half.x + 55.0), half.y * 0.25), {"tell": 0.0, "live": 0.14, "size": Vector2(210, half.y * 1.5), "face": facing})
		await wait(0.2 * haste())


## Columns of ink fall from the ceiling: marching across, in two alternating halves, or after him.
func m_rain(o: Dictionary) -> void:
	await gather(0.45, "boss_write")
	release(5.0)
	var mode := String(o.get("mode", "march"))
	if mode == "track":
		for i in range(4 + phase * 2):
			hazard("pillar", Vector2(clampf(hero_pos().x, area.position.x + 60.0, area.end.x - 60.0), 0), {"tell": 0.8 * haste(), "live": 0.16, "size": Vector2(120, 0)})
			AudioManager.play("boss_drop", 1.2, -8.0)
			await wait(0.52 * haste())
	elif mode == "gaps":
		var step := 236.0
		for r in range(2 + (1 if phase == 3 else 0)):
			for i in range(10):
				var x := area.position.x + 60.0 + i * step + (step * 0.5 if r % 2 == 1 else 0.0)
				if x < area.end.x:
					hazard("pillar", Vector2(x, 0), {"tell": 0.85 * haste(), "live": 0.2, "size": Vector2(112, 0)})
			AudioManager.play("boss_drop", 0.8)
			await wait(0.85 * haste())
			shake(12.0, 0.2)
			AudioManager.play("boss_slam", 1.3, -6.0)
			await wait(0.3)
	else:
		for r in range(1 + phase / 2):
			var left := (hero_pos().x > area.get_center().x) == (r % 2 == 0)
			for i in range(int(area.size.x / 225.0) + 1):
				var x := 110.0 + i * 225.0
				if x > area.size.x - 40.0:
					break
				hazard("pillar", Vector2(area.position.x + x if left else area.end.x - x, 0), {"tell": 0.7 * haste(), "live": 0.16, "size": Vector2(112, 0)})
				await wait(0.15 * haste())
				if i > 3:
					AudioManager.play("boss_drop", 1.0 + i * 0.05, -9.0)
	await wait(0.7 * haste())


## Beams across the whole page: low ones are jumped, high ones are stood under.
func m_bars(o: Dictionary) -> void:
	await gather(0.4, "boss_write")
	var was := false
	for i in range(int(o.get("n", 4)) + phase - 1):
		var high := randf() < 0.5 if i < 2 else not was
		was = high
		var y := area.end.y - (238.0 if high else 52.0)
		hazard("slash", Vector2(0, y), {"a": Vector2(area.position.x, y), "b": Vector2(area.end.x, y), "tell": 0.66 * haste(), "live": 0.2, "size": Vector2(0, 58)})
		await wait(0.66 * haste())
		release(8.0)
		AudioManager.play("boss_sweep", 1.5, -4.0)
		await wait(0.3)


## He pounds the ground and the ground answers, both ways at once.
func m_waves(o: Dictionary) -> void:
	for i in range(int(o.get("n", 3)) + phase - 1):
		await gather(0.42 if i == 0 else 0.3, "boss_sink")
		await glide(position + Vector2(0, -70.0), 0.1, 0.6)
		await glide(Vector2(position.x, area.end.y - half.y), 0.08, 1.5)
		release()
		stomp()
		waves(600.0 + 60.0 * phase + 50.0 * i)
		await wait(0.34 * haste())
	await to_rest(0.2)


## Teeth out of the ground: a row running at the hero from under him, or everywhere but two islands.
func m_thorns(o: Dictionary) -> void:
	await gather(0.55, "boss_grasp")
	release(10.0)
	if String(o.get("mode", "row")) == "gaps":
		var n := int(area.size.x / 118.0)
		for r in range(phase):
			var here := int((hero_pos().x - area.position.x) / 118.0)   # one island is always a short run away
			var safe := clampi(here + (2 if randf() < 0.5 else -2), 1, n - 2)
			var safe2 := (safe + n / 2) % n
			for i in range(n):
				if absi(i - safe) > 1 and absi(i - safe2) > 1:
					hazard("spike", Vector2(area.position.x + 59.0 + i * 118.0, area.end.y), {"tell": 1.0 * haste(), "live": 0.5, "size": Vector2(118, 300)})
			await wait(1.0 * haste())
			shake(14.0)
			AudioManager.play("boss_slam", 1.2, -4.0)
			await wait(0.7)
		return
	for r in range(1 + (1 if phase > 1 else 0)):
		for i in range(16):
			for s: float in [-1.0, 1.0]:
				var x := position.x + s * (half.x + 40.0 + i * 118.0)
				if x > area.position.x + 20.0 and x < area.end.x - 20.0:
					hazard("spike", Vector2(x, area.end.y), {"tell": (0.62 + i * 0.085) * haste(), "live": 0.2, "size": Vector2(124, 165)})
		AudioManager.play("boss_slam", 1.3, -5.0)
		await wait(1.15 * haste())
	await wait(0.6)


## Cuts across the page: thin lines first, each through where the hero is, then all of them open.
func m_slashes(o: Dictionary) -> void:
	await gather(0.45)
	var n := int(o.get("n", 6)) + phase * 2 - 2
	for i in range(n):
		var c := hero_pos() + Vector2(randf_range(-60, 60), randf_range(-40, 20))
		var u := Vector2.from_angle([0.8, -0.9, 1.25, -1.15, 1.0, -0.75][i % 6] + randf_range(-0.12, 0.12))
		hazard("slash", c, {"a": c - u * 1500.0, "b": c + u * 1500.0, "tell": 0.6 * haste(), "live": 0.12, "size": Vector2(0, 38)})
		if i % 2 == 0:
			body.strike = 0.8
		AudioManager.play("attack", 0.75 + 0.04 * i, -5.0)
		await wait(0.24 * haste())
	await wait(0.7 * haste())


## Gone in a scatter of scraps, back at the hero's shoulder with the blow already raised.
func m_blink(o: Dictionary) -> void:
	for i in range(int(o.get("n", 2)) + phase - 1):
		InkFX.scraps(get_parent(), position, 10, Color(String(spec["l"])))
		AudioManager.play("transit_0", 0.6, -3.0)
		danger = false
		await _fade(0.0, 0.16)
		var h := hero_pos().x
		var far := maxf(330.0, half.x + 215.0)   # near the end of his reach: a step away while he gathers is enough
		var s := -1.0 if h + far > area.end.x - half.x else (1.0 if h - far < area.position.x + half.x else (1.0 if randf() < 0.5 else -1.0))
		position = Vector2(clamp_x(h + s * far), rest_y())
		reset_physics_interpolation()
		face_hero()
		InkFX.splash(get_parent(), position, position, 14, Color(String(spec["e"])), 520.0)
		await _fade(1.0, 0.12)
		danger = true
		await gather(0.62)
		release(9.0)
		AudioManager.play("attack", 0.6)
		hazard("arc", position + Vector2(facing * (half.x + 100.0), half.y * 0.25), {"tell": 0.0, "live": 0.14, "size": Vector2(270, half.y * 1.5), "face": facing})
		await wait(0.26 * haste())


func _fade(to: float, s: float) -> void:
	var from := body.modulate.a
	var k := 0.0
	while k < 1.0:
		k = minf(1.0, k + float(await ticked) / s)
		body.modulate.a = lerpf(from, to, k)


## Arms of letters turning slowly out of him; the hero circles with them.
func m_spiral(o: Dictionary) -> void:
	await glide(Vector2(area.get_center().x, area.end.y - half.y - maxf(lift, 60.0)), 0.5, 0.7)
	await gather(0.6, "boss_write")
	var arms := int(o.get("arms", 3))
	var a := randf() * TAU
	var way := 1.0 if randf() < 0.5 else -1.0
	for i in range(16 + phase * 5):
		for k in range(arms):
			var u := Vector2.from_angle(a + k * TAU / arms)
			if u.y < 0.55:   # none straight into the ground at his feet
				orb(position + u * 80.0, u * (290.0 + 25.0 * phase), 18.0, {"spin": 6.0})
		a += way * 0.21
		body.wind = 0.5 + 0.5 * sin(i * 0.8)
		if i % 3 == 0:
			AudioManager.play("shoot", 1.1, -12.0)
		await wait(0.15)
	await to_rest(0.4)


## Great spinning letters that go out over the ground and come home over his head.
func m_boomerang(o: Dictionary) -> void:
	for i in range(int(o.get("n", 2)) + phase - 1):
		await gather(0.42)
		release(6.0)
		AudioManager.play("boss_sweep", 1.3, -4.0)
		var up := i % 2 == 1
		orb(Vector2(hand().x, area.end.y - (215.0 if up else 62.0)), Vector2(facing * 1080.0, 0.0), 46.0, {"wait": 0.4, "back": 1150.0, "spin": 16.0, "life": 3.2, "strong": true})
		await wait(0.55 * haste())
	await wait(0.9)


## Flat along the ground from wall to wall, leaving himself behind; he meets the wall hard.
func m_rush(o: Dictionary) -> void:
	for i in range(int(o.get("n", 2)) + (1 if phase == 3 else 0)):
		await gather(0.58 if i == 0 else 0.42, "boss_grasp")
		var s := facing
		var to := area.end.x - half.x * 0.8 if s > 0.0 else area.position.x + half.x * 0.8
		var y := area.end.y - half.y
		hazard("slash", position, {"a": Vector2(position.x, area.end.y - 70.0), "b": Vector2(to, area.end.y - 70.0), "tell": 0.22, "live": 0.0, "size": Vector2(0, 40)})
		low = true
		_squash = Vector2(1.3, 0.42)
		await wait(0.2)
		body.wind = 0.0
		body.strike = 1.0
		ghost = 9.0
		AudioManager.play("boss_sweep", 1.4)
		await glide(Vector2(to, y), maxf(absf(to - position.x) / (1220.0 + 70.0 * phase), 0.12), 1.15)
		ghost = 0.0
		low = false
		stomp()
		for k in range(phase):
			hazard("pillar", Vector2(randf_range(area.position.x + 100.0, area.end.x - 100.0), 0), {"tell": 0.7, "live": 0.16, "size": Vector2(100, 0)})
		danger = false
		body.daze = 0.4
		await wait(0.4)
		danger = true
	await to_rest(0.25)


## Signs that close and burst: scattered, or going round like the hours.
func m_mines(o: Dictionary) -> void:
	await gather(0.5, "boss_write")
	release(5.0)
	var n := int(o.get("n", 7)) + (phase - 1) * 2
	var c := area.get_center() + Vector2(0, 60)
	for i in range(n):
		var at := Vector2(randf_range(area.position.x + 90.0, area.end.x - 90.0), area.end.y - randf_range(60.0, 330.0))
		if i % 3 == 0:
			at = hero_pos()
		if o.get("circle", false):
			at = c + Vector2.from_angle(-PI * 0.5 + i * TAU / n) * Vector2(700, 320)
		hazard("mine", at, {"tell": 0.95 * haste(), "live": 0.18, "size": Vector2(112, 0)})
		AudioManager.play("cycle", 0.6 + i * 0.05, -6.0)
		await wait(0.13 * haste())
	if o.get("circle", false):
		hazard("mine", c + Vector2(0, 140), {"tell": 0.95 * haste(), "live": 0.2, "size": Vector2(190, 0)})
	await wait(1.0 * haste())
	AudioManager.play("boss_slam", 1.4, -8.0)


## He lets go of the ground and flies about the arena like a thrown stone.
func m_spin(o: Dictionary) -> void:
	await gather(0.6)
	var v := Vector2(facing * 0.75, -0.66).normalized() * (590.0 + 60.0 * phase)
	var left := float(o.get("time", 3.6))
	var r := minf(half.x, 130.0)
	ghost = left
	while left > 0.0:
		var d: float = await ticked
		left -= d
		position += v * d
		body.wind = 1.0
		_tilt += signf(v.x) * d * 9.0
		var hit := false
		if (position.x < area.position.x + r and v.x < 0.0) or (position.x > area.end.x - r and v.x > 0.0):
			v.x = -v.x
			hit = true
		if (position.y < area.position.y + r and v.y < 0.0) or (position.y > area.end.y - r and v.y > 0.0):
			v.y = -v.y
			hit = true
		if hit:
			shake(11.0, 0.14)
			AudioManager.play("land", 0.6)
			_squash = Vector2(1.2, 0.8)
			for i in range(1 + phase):
				orb(position, Vector2.from_angle(randf() * TAU) * 330.0, 18.0, {"spin": 6.0})
	ghost = 0.0
	_tilt = 0.0
	await to_rest(0.4)
	danger = false
	body.daze = 0.6
	await wait(0.6)


## Out of one side and back through the other: high, raining as he goes, or low enough to jump.
func m_swoop(o: Dictionary) -> void:
	await gather(0.45)
	var s := facing
	await glide(Vector2(area.end.x + half.x * 2.4 if s > 0.0 else area.position.x - half.x * 2.4, position.y - 160.0), 0.4, 1.5)
	for i in range(int(o.get("n", 3)) + (1 if phase == 3 else 0)):
		s = -s
		facing = s
		var under := i % 2 == 0
		var y := area.end.y - (half.y if under else half.y * 2.0 + 190.0)
		var x0 := area.position.x - half.x * 2.0 if s > 0.0 else area.end.x + half.x * 2.0
		var x1 := area.end.x + half.x * 2.0 if s > 0.0 else area.position.x - half.x * 2.0
		var line := area.end.y - (70.0 if under else half.y + 190.0)
		position = Vector2(x0, y)
		reset_physics_interpolation()
		hazard("slash", position, {"a": Vector2(area.position.x, line), "b": Vector2(area.end.x, line), "tell": 0.6 * haste(), "live": 0.0, "size": Vector2(0, 30)})
		AudioManager.play("boss_sweep", 1.0)
		await wait(0.55 * haste())
		low = under
		_squash = Vector2(1.25, 0.5) if under else Vector2(1.1, 0.92)
		ghost = 2.0
		var n := 0
		while (x1 - position.x) * s > 0.0:
			position.x += s * (1300.0 + 90.0 * phase) * float(await ticked)
			if not under and int(absf(position.x - x0) / 250.0) > n:
				n += 1
				orb(position + Vector2(0, half.y), Vector2(0, 260), 20.0, {"gravity": 900.0})
		ghost = 0.0
		low = false
	position = Vector2(clamp_x(area.get_center().x - s * 500.0), area.position.y - half.y * 2.0)
	reset_physics_interpolation()
	face_hero()
	await glide(Vector2(position.x, rest_y()), 0.5, 0.6)


## He breathes the whole room in, then gives it back.
func m_inhale(_o: Dictionary) -> void:
	await gather(0.6, "boss_grasp")
	var left := 2.1
	var next := 0.0
	while left > 0.0:
		var d: float = await ticked
		left -= d
		next -= d
		body.wind = 0.85 + 0.15 * sin(left * 30.0)
		var p := hero()
		if p != null and not p.dead:
			var pull := signf(position.x - p.position.x) * (190.0 + 20.0 * phase) * d
			p.move_and_collide(Vector2(pull, 0))
		if next <= 0.0:
			next = 0.44
			var side := -1.0 if hero_pos().x < position.x else 1.0
			var at := Vector2(area.position.x + 24.0 if side < 0.0 else area.end.x - 24.0, area.end.y - [60.0, 260.0, 160.0, 380.0][randi() % 4])
			orb(at, Vector2(-side * 520.0, 0), 19.0, {"life": absf(at.x - position.x) / 520.0, "spin": 8.0})
	release(16.0)
	AudioManager.play("boss_phase", 1.2, -4.0)
	for i in range(14):
		var a := -PI * (0.02 + 0.96 * i / 13.0)
		orb(position + Vector2.from_angle(a) * 70.0, Vector2.from_angle(a) * 560.0, 20.0, {"gravity": 420.0})
	await wait(0.7)


## The hands of a clock swing down from the ceiling: under one, over the next.
func m_hands(_o: Dictionary) -> void:
	await gather(0.6, "boss_write")
	var pivot := Vector2(area.get_center().x, area.position.y + 20.0)
	for i in range(2 + phase):
		var s := 1.0 if i % 2 == 0 else -1.0
		hazard("hand", pivot, {"tell": 0.75 * haste(), "live": 2.3 * haste(), "a": Vector2(s * 0.93, -s * 0.93), "gap": Vector2(0, 215) if i % 2 == 0 else Vector2(92, 520)})
		AudioManager.play("cycle", 0.5)
		await wait(1.9 * haste())   # two hands never meet where one asks to stand and the other to jump
	await wait(1.6)


## His shadows stand up around the hero and strike in turn; he is only one of them.
func m_echo(o: Dictionary) -> void:
	await gather(0.5, "boss_phase")
	var n := int(o.get("n", 3)) + phase - 1
	for i in range(n):
		var s := 1.0 if i % 2 == 0 else -1.0
		var x := clampf(hero_pos().x + s * 300.0, area.position.x + 40.0, area.end.x - 40.0)
		s = signf(x - hero_pos().x + 0.01)
		_shadow(Vector2(x, area.end.y), -s, 0.62 * haste())
		await wait(0.46 * haste())
	await wait(0.6)


func _shadow(foot: Vector2, face: float, tell: float) -> void:
	var g := BossRig.new()
	g.setup(body.id, spec)
	g.position = foot
	g.scale = Vector2(face, 1.0) * 0.86
	g.modulate = Color(Color(String(spec["e"])).lerp(Color.BLACK, 0.45), 0.0)
	g.z_index = 51
	get_parent().add_child(g)
	g.add_to_group(BossHazard.GROUP)
	var tw := g.create_tween()
	tw.tween_property(g, "modulate:a", 0.72, tell * 0.5)
	tw.parallel().tween_property(g, "wind", 1.0, tell)
	tw.tween_callback(func() -> void:
		g.wind = 0.0
		g.strike = 1.0
		AudioManager.play("attack", 0.55, -3.0)
		hazard("arc", foot + Vector2(face * 190.0, -120.0), {"tell": 0.0, "live": 0.14, "size": Vector2(340, 230), "face": face}))
	tw.tween_property(g, "position:x", foot.x + face * 120.0, 0.12)
	tw.tween_property(g, "modulate:a", 0.0, 0.3)
	tw.tween_callback(g.queue_free)


## Little ones of his kind that turn after the hero until the sword finds them.
func m_swarm(o: Dictionary) -> void:
	await gather(0.6, "boss_write")
	release(6.0)
	for i in range(int(o.get("n", 8)) + (phase - 1) * 2):
		var a := -PI * randf_range(0.1, 0.9)
		orb(position + Vector2(0, -half.y * 0.5), Vector2.from_angle(a) * 330.0, 22.0, {"home": 1.7, "life": 4.6})
		AudioManager.play("shoot", 1.3, -8.0)
		await wait(0.16 * haste())
	await wait(1.0)


## Heavy ones that bounce the length of the room: run under them.
func m_boulders(o: Dictionary) -> void:
	for i in range(int(o.get("n", 3)) + phase - 1):
		await gather(0.42)
		release(10.0)
		AudioManager.play("boss_slam", 1.4, -5.0)
		orb(hand() + Vector2(0, -60), Vector2(facing * (330.0 + 70.0 * (i % 3)), -720.0), 50.0, {"gravity": 1500.0, "bounce": 0.97, "life": 5.0, "spin": facing * 5.0, "strong": true})
		await wait(0.5 * haste())
	await wait(0.8)
