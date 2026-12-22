class_name Wildlife
extends Node2D
## Small harmless life that knows the hero is there. Folded paper birds sit and peck, and the whole
## flock bursts into the air when he runs up (he can creep closer than he can run); ink beetles
## scuttle off and dig in; moths circle the lanterns and scatter from the sword; fireflies and small
## fish drift out of his way. Who lives where: RegionLook.FAUNA. No collisions, no damage.

const INK := Color(0.05, 0.04, 0.09)
const STARTLE := 250.0

var region := "city"
var tops: Array[Dictionary] = []      ## open walkable faces {y, x0, x1}
var lamps: Array[Vector2] = []        ## where moths gather
var air := Rect2()                    ## where the drifting kinds may live
var _all: Array[Dictionary] = []      ## {kind, pos, vel, home, face, phase, state, t, x0, x1}
var _t := 0.0
var _player: PlayerController
var _light := Color.WHITE


func _ready() -> void:
	add_to_group(Foliage.SWAY_GROUP)
	z_index = 3
	_light = Color(String((RegionLook.FOLIAGE.get(region, RegionLook.FOLIAGE["city"]) as Array)[2]))


func populate(seed_text: String) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(seed_text + "life")
	var kinds: Array = RegionLook.FAUNA.get(region, ["bird"])
	for f in tops:
		var w := float(f["x1"]) - float(f["x0"])
		if w < 200.0:
			continue
		var spots := 1 + int(w / 1500.0)
		for i in range(spots):
			var x := r.randf_range(float(f["x0"]) + 60.0, float(f["x1"]) - 60.0)
			if "bird" in kinds and r.randf() < 0.6:
				for k in range(r.randi_range(2, 5)):
					_add("bird", Vector2(clampf(x + r.randf_range(-130.0, 130.0), float(f["x0"]) + 20.0, float(f["x1"]) - 20.0), float(f["y"])), f, r)
			elif "beetle" in kinds and r.randf() < 0.7:
				for k in range(r.randi_range(1, 3)):
					_add("beetle", Vector2(clampf(x + r.randf_range(-90.0, 90.0), float(f["x0"]) + 20.0, float(f["x1"]) - 20.0), float(f["y"])), f, r)
	for kind in ["firefly", "fish"]:
		if kind in kinds:
			for i in range(clampi(int(air.get_area() / 420000.0), 5, 26)):
				_add(kind, air.position + Vector2(r.randf(), r.randf()) * air.size, {}, r)
	if "moth" in kinds:
		for l in lamps.slice(0, 10):
			for i in range(r.randi_range(2, 4)):
				_add("moth", l + Vector2(r.randf_range(-40, 40), r.randf_range(-40, 40)), {}, r, l)


func _add(kind: String, at: Vector2, top: Dictionary, r: RandomNumberGenerator, home := Vector2.INF) -> void:
	_all.append({"kind": kind, "pos": at, "vel": Vector2.ZERO, "home": at if home == Vector2.INF else home, "face": 1.0 if r.randf() < 0.5 else -1.0,
		"phase": r.randf() * TAU, "state": "rest", "t": r.randf_range(0.5, 3.0), "x0": float(top.get("x0", 0.0)), "x1": float(top.get("x1", 0.0))})


func count() -> int:
	return _all.size()


## A sword swing or a heavy landing frightens everything near it.
func gust(at: Vector2, radius: float, strength: float) -> void:
	var c := to_local(at)
	for a in _all:
		var p: Vector2 = a["pos"]
		if p.distance_to(c) < radius * 1.8:
			_startle(a, c)
			if a["kind"] in ["moth", "firefly", "fish"]:
				a["vel"] = (a["vel"] as Vector2) + (p - c).normalized() * strength * 45.0


func _startle(a: Dictionary, from: Vector2) -> void:
	if a["state"] != "rest" or not a["kind"] in ["bird", "beetle"]:
		return
	var away := signf((a["pos"] as Vector2).x - from.x + 0.01)
	a["face"] = away
	a["state"] = "alarm"
	a["t"] = randf_range(0.0, 0.22)   # never all on the same frame
	a["vel"] = Vector2(away * randf_range(220.0, 420.0), -randf_range(380.0, 620.0)) if a["kind"] == "bird" else Vector2(away * randf_range(240.0, 330.0), 0)


func _process(delta: float) -> void:
	_t += delta
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as PlayerController
	var pp := to_local(_player.global_position) if _player != null else Vector2(-1e9, -1e9)
	var reach := STARTLE if _player != null and _player.velocity.length() > 160.0 else STARTLE * 0.5
	for a in _all:
		a["t"] = float(a["t"]) - delta
		match String(a["kind"]):
			"bird":
				_bird(a, pp, reach, delta)
			"beetle":
				_beetle(a, pp, reach, delta)
			_:
				_drift(a, pp, delta)
	_all = _all.filter(func(a: Dictionary) -> bool: return a["state"] != "gone")
	queue_redraw()


func _bird(a: Dictionary, pp: Vector2, reach: float, delta: float) -> void:
	var p: Vector2 = a["pos"]
	match String(a["state"]):
		"rest":
			if p.distance_to(pp) < reach:
				for b in _all:   # one takes fright, the flock goes with it
					if b["kind"] == "bird" and (b["pos"] as Vector2).distance_to(p) < 280.0:
						_startle(b, pp)
			elif float(a["t"]) <= 0.0:   # a small hop, sometimes turning round
				a["t"] = randf_range(0.8, 3.5)
				if randf() < 0.4:
					a["face"] = -float(a["face"])
				p.x = clampf(p.x + float(a["face"]) * 14.0, float(a["x0"]) + 12.0, float(a["x1"]) - 12.0)
				a["pos"] = p
		"alarm":
			if float(a["t"]) <= 0.0:
				a["state"] = "fly"
				a["t"] = 3.0
		"fly":
			var v: Vector2 = a["vel"]
			v += Vector2(float(a["face"]) * 180.0, 60.0 + sin(_t * 9.0 + float(a["phase"])) * 260.0) * delta
			a["vel"] = v
			a["pos"] = p + v * delta
			if float(a["t"]) <= 0.0:
				a["state"] = "gone"


func _beetle(a: Dictionary, pp: Vector2, reach: float, delta: float) -> void:
	var p: Vector2 = a["pos"]
	match String(a["state"]):
		"rest":
			if p.distance_to(pp) < reach * 0.75:
				_startle(a, pp)
			else:
				if float(a["t"]) <= 0.0:
					a["t"] = randf_range(0.6, 2.4)
					a["vel"] = Vector2.ZERO if randf() < 0.4 else Vector2(randf_range(-46.0, 46.0), 0)
				_crawl(a, delta)
		"alarm":
			if float(a["t"]) <= 0.0:
				a["state"] = "run"
				a["t"] = randf_range(0.6, 1.1)
		"run":
			if float(a["t"]) <= 0.0 or not _crawl(a, delta):
				a["state"] = "dug"
				a["t"] = randf_range(4.0, 7.0)
		"dug":
			if float(a["t"]) <= 0.0 and p.distance_to(pp) > STARTLE * 1.6:
				a["state"] = "rest"
				a["vel"] = Vector2.ZERO


## Walks along its ledge; false when it has reached the end.
func _crawl(a: Dictionary, delta: float) -> bool:
	var v: Vector2 = a["vel"]
	var p: Vector2 = a["pos"]
	if v.x != 0.0:
		a["face"] = signf(v.x)
	var x := clampf(p.x + v.x * delta, float(a["x0"]) + 12.0, float(a["x1"]) - 12.0)
	a["pos"] = Vector2(x, p.y)
	return x == p.x + v.x * delta


## Moths, fireflies and fish: pulled to their home, wandering on their own rhythm, shy of the hero.
func _drift(a: Dictionary, pp: Vector2, delta: float) -> void:
	var p: Vector2 = a["pos"]
	var v: Vector2 = a["vel"]
	var ph := float(a["phase"])
	var moth: bool = a["kind"] == "moth"
	var pace := 2.6 if moth else (0.5 if a["kind"] == "fish" else 0.7)
	var span := Vector2(62, 46) if moth else Vector2(150, 60)
	var goal: Vector2 = (a["home"] as Vector2) + Vector2(sin(_t * pace + ph), sin(_t * pace * 1.7 + ph * 2.0)) * span
	v += (goal - p) * (7.0 if moth else 1.4) * delta
	var d := p.distance_to(pp)
	if d < 150.0:
		v += (p - pp).normalized() * (150.0 - d) * 9.0 * delta
	v *= maxf(0.0, 1.0 - 2.2 * delta)
	a["vel"] = v
	a["pos"] = p + v * delta
	if absf(v.x) > 6.0:
		a["face"] = signf(v.x)


func _draw() -> void:
	var view := WorldObjects.view_rect(self).grow(80.0)
	for a in _all:
		var p: Vector2 = a["pos"]
		if not view.has_point(p):
			continue
		var f := float(a["face"])
		var ph := float(a["phase"])
		var big := 1.35 if a["kind"] == "bird" else 1.0
		draw_set_transform(p, 0.0, Vector2(f, 1.0) * big)
		match String(a["kind"]):
			"bird":
				_draw_bird(a, ph)
			"beetle":
				_draw_beetle(a, ph)
			"moth":
				var flap := absf(sin(_t * 17.0 + ph))
				for s in [-1.0, 1.0]:
					draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s * 11.0 * (0.25 + flap), -9.0), Vector2(s * 8.0 * (0.25 + flap), 5.0)]), Color(0.93, 0.87, 0.72, 0.9))
				draw_line(Vector2(0, -4), Vector2(0, 6), INK, 3.0, true)
			"firefly":
				var glow := 0.45 + 0.55 * maxf(0.0, sin(_t * 1.8 + ph))
				draw_circle(Vector2.ZERO, 15.0, Color(_light, 0.13 * glow))
				draw_circle(Vector2.ZERO, 7.0, Color(_light, 0.3 * glow))
				draw_circle(Vector2.ZERO, 2.8, Color(_light.lightened(0.5), 0.4 + 0.6 * glow))
			"fish":
				var tail := sin(_t * 7.0 + ph) * 5.0
				draw_colored_polygon(PackedVector2Array([Vector2(15, 0), Vector2(4, -6), Vector2(-9, -1), Vector2(-18, -7 + tail), Vector2(-16, 7 + tail), Vector2(-9, 1), Vector2(4, 6)]), Color(_light.darkened(0.35), 0.85))
				draw_circle(Vector2(9, -1.5), 1.6, INK)
	draw_set_transform(Vector2.ZERO)


## A bird folded from a scrap of paper.
func _draw_bird(a: Dictionary, ph: float) -> void:
	var paper := Color(0.93, 0.89, 0.78)
	if a["state"] == "fly":
		var up := sin(_t * 24.0 + ph) * 19.0
		var alpha := clampf(float(a["t"]) / 0.8, 0.0, 1.0)
		draw_colored_polygon(PackedVector2Array([Vector2(18, -3), Vector2(4, -7), Vector2(-20, 0), Vector2(4, 4)]), Color(paper, alpha))
		draw_colored_polygon(PackedVector2Array([Vector2(7, -3), Vector2(-3, -up - 4.0), Vector2(-9, -2)]), Color(paper.darkened(0.2), alpha))
		draw_polyline(PackedVector2Array([Vector2(18, -3), Vector2(4, -7), Vector2(-3, -up - 4.0), Vector2(-9, -2), Vector2(-20, 0), Vector2(4, 4), Vector2(18, -3)]), Color(INK, alpha), 2.0, true)
		return
	var peck := maxf(0.0, sin(_t * 5.0 + ph * 3.0) - 0.55) * 20.0 if sin(_t * 0.7 + ph) > 0.2 else 0.0
	if a["state"] == "alarm":
		peck = -4.0   # head up
	var head := Vector2(12, -25 + peck)
	draw_line(Vector2(-1, -9), Vector2(-3, 0), INK, 2.0)
	draw_line(Vector2(4, -9), Vector2(5, 0), INK, 2.0)
	var body := PackedVector2Array([head, Vector2(7, -9), Vector2(-7, -8), Vector2(-21, -17), Vector2(-3, -18), head + Vector2(-7, -1)])
	if Geometry2D.triangulate_polygon(body).size() > 0:
		draw_colored_polygon(body, paper)
	draw_colored_polygon(PackedVector2Array([Vector2(3, -17), Vector2(-15, -15), Vector2(-3, -9)]), paper.darkened(0.2))
	draw_colored_polygon(PackedVector2Array([head + Vector2(-2, -3), head + Vector2(9, 1), head + Vector2(-1, 3)]), INK)
	draw_polyline(body + PackedVector2Array([body[0]]), INK, 2.0, true)


func _draw_beetle(a: Dictionary, ph: float) -> void:
	if a["state"] == "dug":
		return
	var moving := (a["vel"] as Vector2).x != 0.0
	for i in range(3):
		var step := sin(_t * (38.0 if a["state"] == "run" else 14.0) + ph + i * 2.1) * 3.0 if moving else 0.0
		draw_line(Vector2(-6 + i * 6, -5), Vector2(-9 + i * 7 + step, 0), INK, 2.0)
	draw_circle(Vector2(0, -8), 8.5, INK)
	draw_circle(Vector2(9, -6), 4.5, INK)
	draw_arc(Vector2(0, -8), 5.5, PI * 1.1, PI * 1.7, 6, Color(_light, 0.75), 2.0)
	draw_line(Vector2(12, -8), Vector2(17, -13), INK, 1.5)
