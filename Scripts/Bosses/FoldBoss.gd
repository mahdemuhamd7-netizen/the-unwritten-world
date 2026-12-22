class_name FoldBoss
extends GrandBoss
## The Unwilling Page (region "folded"). A sheet that refuses to be written on: whenever the hero has
## hurt it enough it opens, lies blank for a breath, and folds itself into another body with another
## fight. Six phases, six bodies, and each changes the rule of the arena, not only the speed:
##   1 frog   it owns the ground: leap on the hero, tongue along the floor
##   2 boat   ink drowns the floor and slows the hero: ledges, or jump the hull
##   3 snake  it walks the walls and the ceiling and falls from above
##   4 wheel  its blades reach from the middle and turn: run with them or jump them
##   5 crane  it owns the air: dives, feathers with one gap
##   6 ball   crumpled with rage: flies off the walls along a line it shows, then lies open

const FORMS := [
	{"form": "frog", "half": [150, 110], "moves": [["leap", {"n": 2}], ["tongue", {}], ["hops", {"n": 4}]]},
	{"form": "boat", "half": [190, 130], "moves": [["sail", {"n": 2}], ["anchor", {"n": 4}], ["swell", {"n": 3}]]},
	{"form": "snake", "half": [110, 90], "moves": [["crawl", {}], ["spring", {"n": 2}], ["shed", {}]]},
	{"form": "wheel", "half": [150, 150], "moves": [["blades", {}], ["scatter", {}], ["gale", {}]]},
	{"form": "crane", "half": [150, 130], "moves": [["dive", {"n": 2}], ["feathers", {"n": 2}], ["beat", {}]]},
	{"form": "ball", "half": [112, 112], "moves": [["pinball", {"n": 6}], ["crumbs", {"n": 3}]]},
]
const FLOOD := 86.0          ## how deep the ink stands in the second phase

var paper: FoldBody
var _tide := 0.0
var _tide_to := 0.0
var _water := Node2D.new()
var _gale := 0.0             ## wind on the hero, px/s
var _roll := 0.0             ## turning speed of the wheel and the ball


func _new_body() -> BossBody:
	paper = FoldBody.new()
	paper.form = "frog"
	return paper


func _ready() -> void:
	super._ready()
	_water.z_index = 54
	_water.draw.connect(_draw_water)
	get_parent().add_child.call_deferred(_water)


func _exit_tree() -> void:
	super._exit_tree()
	if is_instance_valid(_water):
		_water.queue_free()


func phases() -> int:
	return FORMS.size()


func _ends_at() -> float:
	return 1.0 - float(phase) / phases()


func moves() -> Array:
	return FORMS[phase - 1]["moves"]


func haste() -> float:
	return 1.0 - 0.025 * (phase - 1)


## Takes the body of [param n] at once (its measure, its reach, its place at rest).
func become(n: int) -> void:
	phase = n
	var f: Dictionary = FORMS[n - 1]
	half = Vector2(f["half"][0], f["half"][1])
	(_box.shape as RectangleShape2D).size = half * 1.85
	lift = 60.0 if n == 5 else 0.0
	_tide_to = FLOOD if n == 2 else 0.0
	paper.leap = 0.0
	paper.reach = 0.0
	paper.trail.clear()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_tide = move_toward(_tide, _tide_to if state != "dead" else 0.0, 90.0 * delta)
	_water.visible = _tide > 0.5
	_water.queue_redraw()
	paper.turn += _roll * delta
	if state == "wait" or state == "dead":
		return
	if phase == 3:   # the body follows the way the head went
		if paper.trail.is_empty():
			for i in range(62):
				paper.trail.append(position + Vector2(-facing * i * 9.0, 0))
		while paper.trail[0].distance_to(position) > 9.0:
			paper.trail.push_front(paper.trail[0].move_toward(position, 9.0))
		paper.trail.resize(mini(paper.trail.size(), 62))
	var p := hero()
	if p != null and not p.dead:
		var slow := 0.0
		if _tide > 40.0 and p.is_on_floor() and p.position.y > area.end.y - 100.0:
			slow = -p.velocity.x * 0.3   # wading
		if absf(_gale) > 1.0 or absf(slow) > 1.0:
			p.move_and_collide(Vector2((_gale + slow) * delta, 0))


func _cut() -> void:
	super._cut()
	_gale = 0.0
	if paper != null:
		paper.leap = 0.0
		paper.reach = 0.0
	_roll = 0.0


func touches(q: Vector2) -> bool:
	match String(FORMS[phase - 1]["form"]):
		"snake":
			for i in range(0, mini(paper.trail.size(), 54), 6):
				if CombatSystem.rects_touch(paper.trail[i], Vector2(30, 36) if i > 0 else Vector2(66, 54), q, PlayerController.HALF):
					return true
			return false
		"wheel":
			var hub := position + Vector2(0, half.y - 170.0)
			if paper.reach > 0.9:
				for i in range(4):
					var end := hub + Vector2.from_angle(paper.turn * facing + (0.0 if facing > 0.0 else PI) + i * TAU / 4.0) * 350.0
					var c := Geometry2D.get_closest_point_to_segment(q, hub, end)
					if absf(c.x - q.x) < PlayerController.HALF.x + 8.0 and absf(c.y - q.y) < PlayerController.HALF.y + 4.0:
						return true
			return CombatSystem.rects_touch(hub, Vector2(66, 66), q, PlayerController.HALF)
		"boat":   # the hull; the sail is only cloth, and a jump clears the hull
			return CombatSystem.rects_touch(Vector2(position.x, area.end.y - 100.0), Vector2(150, 48), q, PlayerController.HALF)
		"crane":   # the body and the neck, not the wings
			return CombatSystem.rects_touch(position + Vector2(facing * 40.0, half.y - 145.0), Vector2(130, 44), q, PlayerController.HALF)
	return super.touches(q)


func _pose(delta: float) -> void:
	super._pose(delta)
	if state == "wait":
		return
	match paper.form:
		"snake":   # drawn along its own trail: no mirror, no squash
			body.scale = Vector2.ONE
			body.rotation = 0.0
			body.position = Vector2(0, half.y)
		"boat":
			body.position.y = half.y - _tide * 0.55 + sin(_t * 2.0) * 7.0


## A sheet has no other self to leave behind: a pale print of the pose, without the ink.
func _after_image() -> void:
	var g := FoldBody.new()
	g.setup(id, spec)
	g.set_process(false)
	for k: String in ["form", "leap", "reach", "turn", "t", "wind"]:
		g.set(k, paper.get(k))
	g.trail = paper.trail.duplicate()
	g.transform = transform * body.transform
	g.modulate = Color(1.0, 0.55, 0.4, 0.3)
	g.z_index = 51
	get_parent().add_child(g)
	var tw := g.create_tween()
	tw.tween_property(g, "modulate:a", 0.0, 0.24)
	tw.tween_callback(g.queue_free)


func _draw_water() -> void:
	var top := PackedVector2Array()
	for i in range(41):
		var x := area.position.x + area.size.x * i / 40.0
		var bow := 26.0 * exp(-pow((x - position.x) / 190.0, 2.0)) if paper.form == "boat" else 0.0
		top.append(Vector2(x, area.end.y - _tide - bow + 7.0 * sin(_t * 2.6 + i * 0.7) + 4.0 * sin(_t * 4.1 - i * 0.33)))
	if _tide < 14.0:
		return
	var fill := top.duplicate()
	fill.append(area.end)
	fill.append(Vector2(area.position.x, area.end.y))
	_water.draw_colored_polygon(fill, Color(0.07, 0.07, 0.2, 0.72))
	_water.draw_polyline(top, Color(0.62, 0.68, 0.95, 0.9), 4.0, true)
	for i in range(top.size()):
		top[i] += Vector2(0, 15.0 + 4.0 * sin(_t * 3.0 + i))
	_water.draw_polyline(top, Color(0.4, 0.44, 0.75, 0.45), 3.0, true)


# --- from one body to the next ----------------------------------------------------------------------------

func _in_unfold(s: float) -> void:   # a blank sheet drifts down from the ceiling and folds itself
	paper.form = "sheet"
	position = Vector2(area.get_center().x, area.position.y + 60.0)
	var k := 0.0
	while k < 1.0:
		k = minf(1.0, k + float(await ticked) / (0.7 * s))
		position = Vector2(area.get_center().x + sin(k * 9.0) * 190.0 * (1.0 - k), lerpf(area.position.y + 60.0, rest_y(), k))
		_tilt = sin(k * 9.0) * 0.35 * (1.0 - k)
	_tilt = 0.0
	paper.go("frog", 0.5 * s)
	AudioManager.play("brittle", 0.7)


func _next_phase() -> void:
	_cut()
	_poise = 0
	state = "roar"
	_clear_blows()
	InkFX.hit_stop(get_tree(), 0.16)
	danger = false
	AudioManager.play("brittle", 0.6)
	paper.go("sheet", 0.45)   # it opens: every fold it ever had comes out
	BossHeart.drop(self)
	InkFX.scraps(get_parent(), position, 26, Color(String(spec["l"])))
	var mid := Vector2(clamp_x(lerpf(position.x, area.get_center().x, 0.7)), area.end.y - 330.0)
	await glide(mid, 0.55, 0.6)
	_tide_to = 0.0
	await wait(0.3)
	become(phase + 1)
	if phase == 2:
		AudioManager.play("boss_sink", 0.8)
	paper.go(FORMS[phase - 1]["form"], 0.75)
	for i in range(4):
		AudioManager.play("brittle", 0.8 + i * 0.12, -5.0)
		_squash = Vector2(1.12 - 0.05 * i, 0.9 + 0.05 * i)
		await wait(0.17)
	face_hero()
	await glide(Vector2(clamp_x(position.x), rest_y()), 0.3, 1.8)
	stomp()
	_roar(1.1)
	if phase == phases() / 2 + 1:
		AudioManager.play_music("boss_%s_2" % spec["music"], true)
	var p := hero()
	if p != null and absf(p.position.x - position.x) < 420.0:
		p.velocity = Vector2(signf(p.position.x - position.x + 0.01) * 700.0, -380.0)
		p.controls_locked = maxf(p.controls_locked, 0.2)
	await wait(0.7)
	danger = true
	state = "fight"
	_brain(true)


func _fall() -> void:   # beaten, it lets every fold go and lies blank
	paper.go("sheet", 0.7)
	half = Vector2(150, 60)
	super._fall()


# --- 1: frog ----------------------------------------------------------------------------------------------

func _jump(to: float, s: float, high: float) -> void:
	paper.leap = 1.0
	release(5.0)
	AudioManager.play("attack", 0.6)
	await glide(Vector2(clamp_x(to), rest_y()), s, 1.0, high)
	paper.leap = 0.0


func m_leap(o: Dictionary) -> void:
	for i in range(int(o["n"])):
		var at := clamp_x(hero_pos().x)   # chosen before it crouches: leaving the place is the answer
		await gather(0.62)
		facing = 1.0 if at > position.x else -1.0
		await _jump(at, 0.66, 400.0)
		stomp()
		waves(500.0)
		await wait(0.55)


func m_hops(o: Dictionary) -> void:
	await gather(0.5)
	for i in range(int(o["n"])):
		face_hero()
		await _jump(position.x + facing * 250.0, 0.42, 150.0)
		_squash = Vector2(1.2, 0.8)
		shake(6.0)
		await wait(0.26)


func m_tongue(_o: Dictionary) -> void:
	face_hero()
	var y := area.end.y - 62.0
	var from := Vector2(position.x + facing * 150.0, area.end.y - 120.0)
	var to := Vector2(clampf(from.x + facing * 860.0, area.position.x, area.end.x), y)
	hazard("slash", Vector2.ZERO, {"a": from, "b": to, "tell": 0.7, "live": 0.2, "size": Vector2(0, 46)})
	await gather(0.7, "boss_grasp")
	paper.reach = 1.0
	release(8.0)
	AudioManager.play("attack", 0.9)
	await wait(0.34)
	paper.reach = 0.0
	await wait(0.4)


# --- 2: boat ------------------------------------------------------------------------------------------------

func m_sail(o: Dictionary) -> void:
	for i in range(int(o["n"])):
		var end := area.end.x - half.x if hero_pos().x > position.x else area.position.x + half.x
		facing = signf(end - position.x + 0.01)
		await gather(0.95)
		release(8.0)
		paper.leap = 1.0
		ghost = 0.5
		AudioManager.play("attack", 0.5)
		await glide(Vector2(end, rest_y()), maxf(0.35, absf(end - position.x) / 740.0), 1.25)
		paper.leap = 0.0
		shake(14.0)
		InkFX.splash(get_parent(), Vector2(end + facing * 150.0, area.end.y - 80.0), Vector2(end, area.end.y), 20, Color(0.1, 0.1, 0.3), 800.0)
		await wait(0.8)


func m_anchor(o: Dictionary) -> void:
	await gather(0.4, "boss_write")
	for i in range(int(o["n"])):
		hazard("pillar", Vector2(clampf(hero_pos().x, area.position.x + 60.0, area.end.x - 60.0), 0), {"tell": 0.85, "live": 0.18, "size": Vector2(120, 0)})
		body.strike = 1.0
		await wait(0.62)
	await wait(0.6)


func m_swell(o: Dictionary) -> void:
	face_hero()
	for i in range(int(o["n"])):
		await gather(0.55)
		release(8.0)
		hazard("wave", Vector2(position.x + facing * half.x * 0.8, area.end.y), {"tell": 0.4, "live": 4.0, "vel": Vector2(facing * (480.0 + 50.0 * i), 0), "size": Vector2(130, 170)})
		await wait(0.55)
	await wait(0.4)


# --- 3: snake -----------------------------------------------------------------------------------------------

func _creep(to: Vector2, speed: float) -> void:
	while position.distance_to(to) > 2.0:
		position = position.move_toward(to, speed * float(await ticked))


func m_crawl(_o: Dictionary) -> void:
	var up := area.position.y + 74.0
	var side := area.position.x + half.x if position.x < area.get_center().x else area.end.x - half.x
	await gather(0.35)
	await _creep(Vector2(side, rest_y()), 760.0)
	await _creep(Vector2(side, up), 860.0)
	for i in range(2):
		var over := clamp_x(hero_pos().x)
		var k := 0.0
		while absf(position.x - over) > 6.0 and k < 1.6:   # it follows him along the ceiling
			var d: float = await ticked
			k += d
			over = clamp_x(hero_pos().x)
			position.x = move_toward(position.x, over, 700.0 * d)
		hazard("pillar", Vector2(position.x, 0), {"tell": 0.62, "live": 0.2, "size": Vector2(130, 0)})
		await gather(0.62)
		paper.reach = 1.0
		await glide(Vector2(position.x, rest_y()), 0.16, 1.6)
		paper.reach = 0.0
		stomp()
		await wait(0.85)   # its head is down: now
		if i == 0:
			await _creep(Vector2(position.x, up), 1100.0)


func m_spring(o: Dictionary) -> void:
	for i in range(int(o["n"])):
		face_hero()
		await gather(0.7)
		var to := clamp_x(position.x + facing * 1500.0)
		release(8.0)
		paper.reach = 1.0
		AudioManager.play("attack", 0.7)
		await _creep(Vector2(to, rest_y()), 1050.0)
		paper.reach = 0.0
		shake(9.0)
		await wait(0.6)


func m_shed(_o: Dictionary) -> void:
	var left := position.x < area.get_center().x
	var a := area.position.x + half.x if left else area.end.x - half.x
	var b := area.end.x - half.x if left else area.position.x + half.x
	var up := area.position.y + 74.0
	await gather(0.35)
	await _creep(Vector2(a, rest_y()), 760.0)
	await _creep(Vector2(a, up), 860.0)
	var n := 0
	var next := 0.0
	while absf(position.x - b) > 2.0:   # scraps fall from its whole way, two steps apart
		var d: float = await ticked
		position.x = move_toward(position.x, b, 620.0 * d)
		next -= 620.0 * d
		if next <= 0.0:
			next = 210.0
			n += 1
			orb(position + Vector2(0, 40), Vector2(0, 40), 20.0, {"gravity": 420.0, "wait": 0.35, "spin": 5.0})
	await _creep(Vector2(b, rest_y()), 900.0)
	await wait(0.7)


# --- 4: wheel -----------------------------------------------------------------------------------------------

func m_blades(_o: Dictionary) -> void:
	await gather(0.5)
	await glide(Vector2(position.x, area.end.y - 350.0), 0.45, 0.7)
	var k := 0.0
	var way := signf(hero_pos().x - position.x + 0.01)
	while k < 1.0:   # the blades grow out slowly and do not cut yet
		var d: float = await ticked
		k += d / 0.8
		paper.reach = minf(k, 0.89)
		_roll = lerpf(0.0, 0.95, k) * way * facing
	paper.reach = 1.0
	AudioManager.play("boss_grasp", 0.7)
	var s := 4.4
	while s > 0.0:
		var d: float = await ticked
		s -= d
		position.x = clamp_x(move_toward(position.x, hero_pos().x, 120.0 * d))
	paper.reach = 0.0
	_roll = 0.0
	await glide(Vector2(position.x, rest_y()), 0.3, 1.8)
	stomp()
	body.daze = 1.1   # it has turned itself giddy
	await wait(1.1)


func m_scatter(_o: Dictionary) -> void:
	await gather(0.6)
	release(8.0)
	_roll = 14.0
	for s: float in [-1.0, 1.0]:
		for y: float in [-40.0, 120.0]:
			orb(position + Vector2(s * 90.0, y), Vector2(s * (820.0 if y > 0.0 else 640.0), 0), 26.0, {"wait": 0.4, "back": 900.0, "spin": 16.0, "life": 2.4})
	await wait(1.9)
	_roll = 0.0
	await wait(0.4)


func m_gale(_o: Dictionary) -> void:
	await gather(0.6)
	var way := facing
	_roll = 12.0
	_gale = way * 150.0
	for i in range(5):   # low, high, low: jump, stay, jump
		var x := area.position.x + 30.0 if way > 0.0 else area.end.x - 30.0
		orb(Vector2(x, area.end.y - (46.0 if i % 2 == 0 else 210.0)), Vector2(way * 520.0, 0), 22.0, {"wait": 0.5, "spin": 8.0, "life": 4.5})
		await wait(0.72)
	_gale = 0.0
	_roll = 0.0
	await wait(0.7)


# --- 5: crane -------------------------------------------------------------------------------------------------

func m_dive(o: Dictionary) -> void:
	for i in range(int(o["n"])):
		var side := -1.0 if position.x < area.get_center().x else 1.0
		var from := Vector2(area.get_center().x + side * (area.size.x * 0.5 - half.x), area.position.y + 190.0)
		await glide(from, 0.55, 0.7)
		facing = -side
		var low_x := clamp_x(hero_pos().x)
		var to := Vector2(area.get_center().x - side * (area.size.x * 0.5 - half.x), from.y)
		var deep := area.end.y - half.y - 6.0 - from.y
		for q: Vector2 in [from, to]:   # the way it will come and go
			hazard("slash", Vector2.ZERO, {"a": q, "b": Vector2(low_x, from.y + deep), "tell": 0.7, "live": 0.0, "size": Vector2(0, 40)})
		await gather(0.7)
		paper.leap = 1.0
		ghost = 0.7
		AudioManager.play("attack", 0.8)
		var k := 0.0
		while k < 1.0:   # down to where the hero stood, and up again on the far side
			k = minf(1.0, k + float(await ticked) / 1.3)
			var u := clampf(inverse_lerp(from.x, to.x, low_x), 0.15, 0.85)
			var x := lerpf(from.x, to.x, k)
			var v := k / u if k < u else (1.0 - k) / (1.0 - u)
			position = Vector2(x, from.y + deep * smoothstep(0.0, 1.0, v))
		paper.leap = 0.0
		await wait(0.2)
	await to_rest(0.5)
	await wait(0.7)


func m_feathers(o: Dictionary) -> void:
	await glide(Vector2(area.get_center().x, area.position.y + 200.0), 0.5, 0.7)
	for i in range(int(o["n"])):
		await gather(0.55)
		release(6.0)
		var gap := clampf(hero_pos().x + randf_range(-320.0, 320.0), area.position.x + 180.0, area.end.x - 180.0)
		var x := area.position.x + 50.0
		while x < area.end.x - 30.0:   # everywhere but over one place
			if absf(x - gap) > 135.0:
				orb(Vector2(x, area.position.y + 60.0), Vector2(0, 120), 18.0, {"gravity": 260.0, "wait": 0.75, "strong": true})
			x += 112.0
		await wait(1.5)
	await to_rest(0.5)
	await wait(0.8)


func m_beat(_o: Dictionary) -> void:
	for i in range(3):
		await gather(0.55)
		release(9.0)
		_gale = facing * 210.0
		AudioManager.play("boss_sweep", 0.7)
		hazard("wave", Vector2(position.x + facing * 120.0, area.end.y), {"tell": 0.36, "live": 4.0, "vel": Vector2(facing * 600.0, 0), "size": Vector2(96, 100)})
		await wait(0.4)
		_gale = 0.0
	await wait(0.6)


# --- 6: ball ---------------------------------------------------------------------------------------------------

func m_pinball(o: Dictionary) -> void:
	var box := area.grow_individual(-half.x, -half.y, -half.x, -half.y)
	face_hero()
	var v := Vector2(facing * 0.72, -0.69)
	for i in range(int(o["n"])):
		var t := INF   # the next wall along the way
		if absf(v.x) > 0.01:
			t = minf(t, ((box.end.x if v.x > 0.0 else box.position.x) - position.x) / v.x)
		if absf(v.y) > 0.01:
			t = minf(t, ((box.end.y if v.y > 0.0 else box.position.y) - position.y) / v.y)
		var to := position + v * maxf(t, 1.0)
		hazard("slash", Vector2.ZERO, {"a": position, "b": to, "tell": 0.5 if i > 0 else 0.75, "live": 0.0, "size": Vector2(0, 50)})   # only shows the way
		_roll = 5.0
		await wait(0.5 if i > 0 else 0.75)
		_roll = 15.0
		ghost = 0.3
		AudioManager.play("attack", 0.7)
		await glide(to, position.distance_to(to) / 1150.0)
		position = position.clamp(box.position, box.end)
		shake(12.0)
		AudioManager.play("boss_drop", 0.9)
		InkFX.scraps(get_parent(), position, 5, Color(String(spec["l"])))
		if position.x <= box.position.x + 2.0 or position.x >= box.end.x - 2.0:
			v.x = -v.x
		if position.y <= box.position.y + 2.0 or position.y >= box.end.y - 2.0:
			v.y = -v.y
	_roll = 0.0
	await glide(Vector2(position.x, rest_y()), 0.4, 1.8)
	stomp()
	body.daze = 1.6
	danger = false
	await wait(1.6)


func m_crumbs(o: Dictionary) -> void:
	for i in range(int(o["n"])):
		await gather(0.6)
		release(8.0)
		for j in range(9):
			orb(position, Vector2.from_angle(PI + (j + 0.5 * (i % 2)) * PI / 8.0) * 380.0, 17.0, {"spin": 6.0, "life": 3.5})
		await wait(0.5)
	await wait(0.6)
