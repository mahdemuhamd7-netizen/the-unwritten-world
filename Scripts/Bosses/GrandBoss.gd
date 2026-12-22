class_name GrandBoss
extends BossMoves
## The boss of one region. BossCatalog says who he is, BossMoves what he can do, BossBody how he
## looks; this is his life: he waits, the way out closes, he makes his entrance, fights through three
## phases (each torn open with a roar), can be broken off his feet, and dies as light through paper.

signal defeated

const STAGGER := 8          ## blows that knock him off his feet
const REWARD_LINES := 1

static var _met := {}        ## bosses whose long entrance was seen in this session

var id := ""
var boss_id := ""
var hp := 30.0
var hp_max := 30.0
var state := "wait"          ## wait, intro, fight, stagger, roar, dead
var gates: Array[InkGate] = []
var twin: BossBody
var move := ""               ## the one running now (read by the tests)
var _poise := 0
var _last := ""
var _push := 0.0
var _t := 0.0
var _touch_cd := 0.0
var _ghost_cd := 0.0
var _fury_cd := 3.0
var _twin_cd := 3.0
var _wind_dir := 1.0
var _show: BossShow
var _box: CollisionShape2D


func setup(region: String, room: Room) -> void:
	id = region
	boss_id = "boss_" + region
	spec = BossCatalog.BOSSES[region]
	hp_max = float(spec["hp"])
	hp = hp_max
	half = Vector2(float(spec["half"][0]), float(spec["half"][1]))
	area = Rect2(T, T, room.room_size.x - T * 2.0, float(room.data["boss"]["y"]) * T - T)
	lift = 34.0 if String(spec["loco"]) == "hover" else 0.0
	position = Vector2(float(room.data["boss"]["x"]) * T, rest_y())
	for l in room.links():
		var g := InkGate.new()
		g.setup(room.opening_rect(l), Color(String(spec["e"])))
		room.add_child(g)
		gates.append(g)


func _ready() -> void:
	z_index = 52
	var box := Hurtbox2D.new()
	box.setup(self, "boss", half * 1.85)
	_box = box.get_child(0) as CollisionShape2D
	add_child(box)
	body = _new_body()
	body.setup(id, spec)
	add_child(body)
	if spec.get("twin", false):
		twin = BossRig.new()
		twin.setup(id, spec)
		twin.scale = Vector2(-0.9, -0.9)
		twin.z_index = 51
		get_parent().add_child.call_deferred(twin)
	_show = BossShow.new()
	_show.boss = self
	add_child(_show)
	face_hero()
	if String(spec["enter"]) == "wake":   # he was there all along, among the furniture
		body.daze = 1.0
		body.modulate = Color(0.45, 0.45, 0.52)
	else:
		body.visible = false


func _new_body() -> BossBody:
	return BossRig.new()


## How many bodies or tempers he goes through.
func phases() -> int:
	return 3


## The share of his life at which the phase he is in ends.
func _ends_at() -> float:
	return [0.6, 0.28, 0.0][phase - 1]


## What he can do now.
func moves() -> Array:
	return spec["moves"]


## Does he, as he is now, touch a hero standing at [param q]?
func touches(q: Vector2) -> bool:
	var c := position + Vector2(0, half.y * 0.1)
	var h := half * Vector2(0.62, 0.8)
	if low:
		c.y = area.end.y - LOW * 0.5
		h = Vector2(half.x * 0.9, LOW * 0.5)
	return CombatSystem.rects_touch(c, h, q, PlayerController.HALF)


func _exit_tree() -> void:
	_cut()


## Lets go of whatever move was running: its coroutine never hears the clock again.
func _cut() -> void:
	for c in ticked.get_connections():
		ticked.disconnect(c["callable"])
	low = false
	ghost = 0.0
	_tilt = 0.0
	danger = true
	move = ""
	if body != null:
		body.wind = 0.0
		if state != "wait" and state != "intro":
			body.modulate.a = 1.0


func _clear_blows() -> void:
	for h in get_tree().get_nodes_in_group(BossHazard.GROUP):
		if h.has_method("dispel"):
			h.call("dispel")
		else:
			h.queue_free()


func _physics_process(delta: float) -> void:
	_t += delta
	if state == "wait":
		var p := hero()
		if p != null and p.position.x > area.position.x + 230.0 and p.position.x < area.end.x - 230.0:
			_enter()
	ticked.emit(delta)
	_pose(delta)
	if state == "dead":
		return
	_push = move_toward(_push, 0.0, 1900.0 * delta)
	if state in ["fight", "stagger"] and not low and area.has_point(position):
		position.x = clamp_x(position.x + _push * delta)
	_touch_cd -= delta
	if state == "fight" and danger and _touch_cd <= 0.0:
		_touch()
	if phase > 1 and state == "fight":
		_fury(delta)
	if twin != null:
		_twin(delta)


func _touch() -> void:
	var p := hero()
	if p != null and touches(p.position) and p.take_hit(1.0, position):
		_touch_cd = 0.8


func _pose(delta: float) -> void:
	_squash = _squash.lerp(Vector2(1.28, 0.44) if low else Vector2.ONE, minf(1.0, delta * 11.0))
	if body is BossRig:
		(body as BossRig).act = move
	body.daze = maxf(0.0, body.daze - delta) if state != "wait" else 1.0
	body.look = Vector2((hero_pos().x - position.x) * facing, hero_pos().y - position.y).normalized()
	body.rage = lerpf(body.rage, 1.0 - hp / hp_max, minf(1.0, delta * 3.0))
	body.position.y = half.y + (sin(_t * 1.9) * 9.0 if lift > 0.0 and not low else 0.0)
	body.scale = Vector2(facing, 1.0) * _squash
	if String(spec["loco"]) == "roll" and move != "spin":
		body.rotation = 0.0
	else:   # he turns about his middle, not about his feet
		body.rotation = _tilt
		if _tilt != 0.0:
			body.position = Vector2(0, half.y).rotated(_tilt)
			return
	body.position.x = 0.0
	ghost = maxf(0.0, ghost - delta)
	_ghost_cd -= delta
	if ghost > 0.0 and _ghost_cd <= 0.0:
		_ghost_cd = 0.045
		_after_image()


## A flat, burning copy of him that stays where he was and fades.
func _after_image() -> void:
	var g := BossRig.new()
	g.setup(id, spec)
	g.set_process(false)
	g.t = body.t
	g.wind = body.wind
	g.strike = body.strike
	g.look = body.look
	if body is BossRig:
		g.ch = (body as BossRig).ch.duplicate()
		g.walked = (body as BossRig).walked
		g.s = (body as BossRig).s
		g.w = (body as BossRig).w
	g.transform = transform * body.transform
	g.modulate = Color(Color(String(spec["e"])).lerp(Color.BLACK, 0.3), 0.4)
	g.z_index = 51
	get_parent().add_child(g)
	var tw := g.create_tween()
	tw.tween_property(g, "modulate:a", 0.0, 0.24)
	tw.tween_callback(g.queue_free)


# --- entrance -----------------------------------------------------------------------------------------

func _enter() -> void:
	state = "intro"
	for g in gates:
		g.shut()
	var long := not _met.has(id)
	_met[id] = true
	if String(spec["enter"]) != "wake":   # always across the room from whichever way the hero came
		position.x = area.get_center().x + (380.0 if hero_pos().x < area.get_center().x else -380.0)
	var p := hero()
	if p != null and long:
		p.controls_locked = 1.5
	_show.bars(true)
	if long:
		AudioManager.play("boss_sink", 0.7)
		await wait(0.45)
	danger = false
	body.modulate.a = 1.0
	body.visible = true
	call("_in_" + String(spec["enter"]), 1.0 if long else 0.55)
	await wait(0.95 if long else 0.55)
	face_hero()
	_roar(1.0)
	EventBus.boss_met.emit(BossCatalog.boss_name(id))
	AudioManager.play_music("boss_%s_1" % spec["music"])
	await wait(1.0 if long else 0.35)
	_show.bars(false)
	danger = true
	state = "fight"
	_brain(true)


func _in_fall(s: float) -> void:
	position.y = area.position.y - half.y * 2.6
	ghost = 0.7 * s
	await glide(Vector2(position.x, area.end.y - half.y), 0.7 * s, 2.4)
	stomp()
	_dust(9)
	await to_rest(0.2)


func _in_rise(s: float) -> void:
	position.y = area.end.y + half.y * 1.3
	body.wind = 1.0
	InkFX.splash(get_parent(), Vector2(position.x, area.end.y), Vector2(position.x, area.end.y), 30, Color(String(spec["d"])).lightened(0.15), 900.0)
	shake(8.0, 0.8 * s)
	await glide(Vector2(position.x, rest_y()), 0.85 * s, 0.55)
	body.wind = 0.0


func _in_gather(s: float) -> void:
	body.modulate.a = 0.0
	for i in range(26):   # the letters that make him fly in from every side
		var u := Vector2.from_angle(i * TAU / 26.0)
		var at := (position + u * 900.0).clamp(area.position, area.end)
		var g := orb(at, (position - at) / (0.75 * s), 17.0, {"life": 0.75 * s, "spin": 9.0, "strong": true})
		g.returned = true   # harmless: they are his own
		g.remove_from_group(BossHazard.GROUP)
	await wait(0.6 * s)
	await _fade(1.0, 0.25 * s)
	body.flash = 0.25
	stomp()


func _in_wake(s: float) -> void:
	body.daze = 0.0
	shake(5.0, 0.6 * s)
	_dust(12)
	var k := 0.0
	while k < 1.0:
		k = minf(1.0, k + float(await ticked) / (0.8 * s))
		body.modulate = Color(0.45, 0.45, 0.52).lerp(Color.WHITE, k)
		position.x += sin(_t * 70.0) * 2.0 * (1.0 - k)


func _in_swim(s: float) -> void:
	var home := position
	position = Vector2(area.end.x + half.x * 2.6, area.position.y + 260.0)
	facing = -1.0
	ghost = 0.4 * s
	await glide(Vector2(area.position.x + half.x, area.position.y + 300.0), 0.42 * s, 1.0, -90.0)
	facing = 1.0
	await glide(home, 0.45 * s, 0.6, 120.0)


func _in_unfold(s: float) -> void:
	_squash = Vector2(0.02, 1.0)   # a sheet seen edge-on that opens
	var k := 0.0
	while k < 1.0:
		k = minf(1.0, k + float(await ticked) / (0.8 * s))
		_squash = Vector2(absf(sin(k * PI * 2.5)) * 0.9 + 0.1 * k, 0.6 + 0.4 * k)
	InkFX.scraps(get_parent(), position, 24, Color(String(spec["l"])))


func _dust(n: int) -> void:
	for i in range(n):
		InkFX.scraps(get_parent(), Vector2(randf_range(area.position.x, area.end.x), area.position.y + 20.0), 2, Color(String(spec["l"])).darkened(0.3))


## The cry that shakes the page: rings run out of him and everything loose is blown away.
func _roar(power: float) -> void:
	body.strike = 1.0
	_squash = Vector2(1.16, 1.12)
	shake(22.0 * power, 0.6)
	AudioManager.play("boss_phase", randf_range(0.8, 0.95))
	MobileInputManager.buzz(90)
	_show.ring(position)
	_dust(6)
	get_tree().call_group(Foliage.SWAY_GROUP, "gust", global_position, 2600.0, 2.2)


# --- the fight -----------------------------------------------------------------------------------------

func _brain(opening := false) -> void:
	while true:
		var all := moves()
		var pick: Array = all[0]
		if not opening:
			while true:
				pick = all[randi() % all.size()]
				if String(pick[0]) != _last:
					break
		opening = false
		_last = String(pick[0])
		move = _last
		await use(_last, pick[1])
		move = ""
		await _step(randf_range(0.8, 1.1) * haste())


## Between blows he comes to within two steps of the hero and stands his ground: this is the moment
## to strike him. He never backs away from a sword, only out of a corner he would shut the hero into.
func _step(s: float) -> void:
	while s > 0.0:
		var d: float = await ticked
		s -= d
		face_hero()
		var h := hero_pos().x
		var side := 1.0 if position.x >= h else -1.0
		var room_behind := h - area.position.x if side > 0.0 else area.end.x - h
		var keep := half.x + (240.0 if room_behind > 260.0 else 420.0)
		var gap := absf(position.x - h)
		var before := position.x
		if gap > keep or room_behind <= 260.0:
			position.x = move_toward(position.x, clamp_x(h + side * keep), (170.0 + 40.0 * phase) * d)
		position.y = lerpf(position.y, rest_y(), minf(1.0, d * 6.0))
		body.moving = lerpf(body.moving, 1.0 if absf(position.x - before) > 0.4 else 0.0, minf(1.0, d * 8.0))
	body.moving = 0.0


## What the region itself does once he is wounded.
func _fury(delta: float) -> void:
	_fury_cd -= delta
	match String(spec["fury"]):
		"wind":
			var p := hero()
			if p != null and not p.dead:
				p.move_and_collide(Vector2(_wind_dir * (70.0 + 25.0 * phase) * delta, 0))
			if _fury_cd <= 0.0:
				_fury_cd = 5.0
				_wind_dir = -_wind_dir
		"drizzle":
			if _fury_cd <= 0.0:
				_fury_cd = 1.5 if phase == 2 else 1.0
				orb(Vector2(randf_range(area.position.x + 60.0, area.end.x - 60.0), area.position.y + 24.0), Vector2(0, 60), 17.0, {"gravity": 330.0, "wait": 0.5})
		"quake":
			if _fury_cd <= 0.0:
				_fury_cd = 4.2 if phase == 2 else 3.0
				hazard("pillar", Vector2(clampf(hero_pos().x, area.position.x + 60.0, area.end.x - 60.0), 0), {"tell": 0.95, "live": 0.16, "size": Vector2(120, 0)})
				_dust(2)
		"close":
			if _fury_cd <= 0.0:
				_fury_cd = 9999.0
				for s: float in [-1.0, 1.0]:
					for i in range(phase - 1):
						hazard("spike", Vector2((area.position.x + 60.0 + i * 105.0) if s < 0.0 else (area.end.x - 60.0 - i * 105.0), area.end.y), {"tell": 1.4, "live": 9999.0, "size": Vector2(118, 190)})


## The second Warden walks the ceiling above the hero and drops his spear's ink on him.
func _twin(delta: float) -> void:
	twin.visible = body.visible and state != "dead"
	twin.position.x = move_toward(twin.position.x if twin.position.x > 1.0 else area.get_center().x, clamp_x(hero_pos().x), 150.0 * delta)
	twin.position.y = area.position.y
	twin.moving = 1.0
	twin.look = Vector2.DOWN
	twin.rage = body.rage
	if state != "fight":
		return
	_twin_cd -= delta
	twin.wind = clampf(1.0 - _twin_cd / 0.8, 0.0, 1.0)
	if _twin_cd <= 0.0:
		_twin_cd = 3.4 * haste()
		twin.strike = 1.0
		hazard("pillar", Vector2(twin.position.x, 0), {"tell": 0.6, "live": 0.18, "size": Vector2(130, 0)})


func take_hit(_damage: float, from_pos: Vector2, _kind := "body", source := "melee") -> bool:
	if state == "wait":   # struck in his sleep
		_enter()
		return true
	if state in ["dead", "intro", "roar"]:
		return false
	var amount := 2.0 if source == "returned" else maxf(_damage, 1.0)
	hp -= amount
	_poise += 1
	body.flash = 0.09
	_push = signf(position.x - from_pos.x + 0.01) * 240.0
	_squash = Vector2(0.9, 1.07)
	var at := Vector2(clampf(from_pos.x, position.x - half.x * 0.7, position.x + half.x * 0.7), clampf(from_pos.y, position.y - half.y * 0.8, position.y + half.y * 0.8))
	HitBurst.spawn(get_parent(), at, from_pos, 1.0)
	InkFX.hit_stop(get_tree(), 0.07)
	shake(10.0, 0.16)
	MobileInputManager.buzz(35)
	AudioManager.play("hit", 0.75)
	AudioManager.play("brittle", 0.8, -8.0)
	if hp <= 0.0:
		_die()
	elif phase < phases() and hp < hp_max * _ends_at():
		_next_phase()
	elif _poise >= STAGGER and state == "fight" and area.has_point(position):
		_stagger()
	return true


func _stagger() -> void:
	_cut()
	_poise = 0
	state = "stagger"
	body.daze = 1.9
	BossHeart.drop(self)
	AudioManager.play("boss_drop", 0.6)
	InkFX.scraps(get_parent(), position, 16, Color(String(spec["l"])))
	await glide(Vector2(clamp_x(position.x), area.end.y - half.y + 14.0), 0.18, 1.5)
	_squash = Vector2(1.2, 0.8)
	shake(12.0)
	_tilt = -facing * 0.12
	await wait(1.7)
	_tilt = 0.0
	state = "fight"
	_brain()


func _next_phase() -> void:
	_cut()
	_poise = 0
	state = "roar"
	phase += 1
	_clear_blows()
	InkFX.hit_stop(get_tree(), 0.16)
	await glide(Vector2(clamp_x(position.x), rest_y()), 0.25, 0.6)
	await gather(0.8, "boss_grasp")
	body.wind = 0.0
	_roar(1.2)
	_fury_cd = 1.2
	AudioManager.play_music("boss_%s_2" % spec["music"], true)
	if String(spec["fury"]) == "dark":
		_show.dark = 0.55 if phase == 2 else 0.72
	var p := hero()   # the roar throws him back but does not wound
	if p != null and absf(p.position.x - position.x) < 520.0:
		p.velocity = Vector2(signf(p.position.x - position.x + 0.01) * 760.0, -420.0)
		p.controls_locked = maxf(p.controls_locked, 0.2)
	await wait(0.8)
	state = "fight"
	_brain(phase == 3)


func _die() -> void:
	_cut()
	state = "dead"
	hp = 0.0
	_box.set_deferred("disabled", true)
	_clear_blows()
	GameState.original_lines += 0 if GameState.bosses_defeated.has(boss_id) else REWARD_LINES
	GameState.record_boss(boss_id)   # at once: closing the game during the fall still counts
	AudioManager.stop_music(0.6)
	AudioManager.play("boss_dead")
	MobileInputManager.buzz(160)
	_show.dark = 0.0
	_show.bars(true)
	InkFX.hit_stop(get_tree(), 0.35)
	_show.ring(position)
	_fall()


func _fall() -> void:
	if twin != null:
		InkFX.scraps(get_parent(), twin.position + Vector2(0, 160), 30, Color(String(spec["l"])))
	glide(Vector2(clamp_x(position.x), area.end.y - half.y), 0.6, 1.6)
	body.daze = 99.0
	_show.beams = true
	for i in range(9):   # light breaks out of him, faster and faster
		var at := position + Vector2(randf_range(-half.x, half.x), randf_range(-half.y, half.y)) * 0.8
		HitBurst.spawn(get_parent(), at, position, 0.8 + i * 0.05)
		AudioManager.play("brittle", 0.7 + i * 0.07, -4.0)
		shake(6.0 + i * 1.6, 0.2)
		body.flash = 0.06
		_squash = Vector2(randf_range(0.92, 1.1), randf_range(0.92, 1.1))
		await wait(0.24 - i * 0.017)
	body.visible = false
	_show.beams = false
	_show.ring(position)
	_show.ring(position, 0.18)
	stomp()
	for i in range(5):
		InkFX.scraps(get_parent(), position + Vector2(randf_range(-half.x, half.x), randf_range(-half.y, half.y)), 16, Color(String(spec["l"])))
		InkFX.splash(get_parent(), position, position, 26, Color(String(spec["d"])).lightened(0.15), 1000.0)
	AudioManager.play("goal", 0.8)
	EventBus.boss_defeated.emit(boss_id)
	_show.gold = 3.5
	await wait(1.0)
	_show.bars(false)
	for g in gates:
		g.open()
	defeated.emit()
	await wait(3.0)
	AudioManager.play_music(RegionLook.MUSIC.get(id, "city_of_margins"))
	queue_free()
