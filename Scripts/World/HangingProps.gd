class_name HangingProps
extends Node2D
## The moving parts of the architecture: lanterns and crane hooks that swing on their chains, banners
## that ripple, gears that turn. The hero's body, a heavy landing and a sword swing push them (they
## belong to Foliage.SWAY_GROUP), and they settle back like real weights. Architecture fills them.

const INK := Architecture.INK
const LAMP := Architecture.LAMP
const T := Architecture.T

var banner_color := Color.WHITE
var iron_color := Color.WHITE
var _swing: Array[Dictionary] = []   ## {kind, top, len, w, ang, vel, phase}
var _gears: Array[Dictionary] = []   ## {at, rad, teeth, turn, speed}
var _t := 0.0
var _player: Node2D


func _ready() -> void:
	add_to_group(Foliage.SWAY_GROUP)


func clear() -> void:
	_swing.clear()
	_gears.clear()


## Hangs a "lantern", "hook" or "banner" from [param top]; [param w] is only the banner's width.
func hang(kind: String, top: Vector2, length: float, w := 0.0) -> void:
	_swing.append({"kind": kind, "top": top, "len": length, "w": w, "ang": 0.0, "vel": 0.0, "phase": top.x * 0.013 + top.y * 0.007})


func add_gear(at: Vector2, rad: float, teeth: int, turn: float) -> void:
	_gears.append({"at": at, "rad": rad, "teeth": teeth, "turn": turn, "speed": (0.35 if _gears.size() % 2 == 0 else -0.35) * 150.0 / maxf(rad, 60.0)})


func lantern_lights() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for s in _swing:
		if s["kind"] == "lantern":
			out.append(_tip(s))
	return out


func _tip(s: Dictionary) -> Vector2:
	return (s["top"] as Vector2) + Vector2(sin(float(s["ang"])), cos(float(s["ang"]))) * float(s["len"])


func gust(at: Vector2, radius: float, strength: float) -> void:
	var c := to_local(at)
	for s in _swing:
		var p := _tip(s)
		var d := p.distance_to(c)
		if d < radius:
			s["vel"] = float(s["vel"]) + signf(p.x - c.x + 0.01) * strength * 0.45 * (1.0 - d / radius)


func _process(delta: float) -> void:
	_t += delta
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
	var pp := to_local(_player.global_position) if _player != null else Vector2(-1e9, -1e9)
	for s in _swing:
		var p := _tip(s)
		var ang := float(s["ang"])
		var length := float(s["len"])
		var wind := sin(_t * 0.9 + float(s["phase"])) * 0.045 + sin(_t * 2.3 + float(s["phase"]) * 1.9) * 0.015
		var acc := (wind - ang) * 900.0 / maxf(length, 90.0) - float(s["vel"]) * 0.9
		var top: Vector2 = s["top"]
		var near_y := clampf(pp.y, top.y + length * 0.4, top.y + length)   # the hero brushes the lower part
		if absf(pp.y - near_y) < 75.0 and absf(pp.x - p.x) < 48.0:
			acc += signf(p.x - pp.x + 0.01) * 8.0
		s["vel"] = float(s["vel"]) + acc * delta
		s["ang"] = clampf(ang + float(s["vel"]) * delta, -1.1, 1.1)
	for g in _gears:
		g["turn"] = float(g["turn"]) + float(g["speed"]) * delta
	queue_redraw()


func _draw() -> void:
	var view := WorldObjects.view_rect(self).grow(T * 4.0)
	for g in _gears:
		if view.has_point(g["at"]):
			_gear(g["at"], float(g["rad"]), int(g["teeth"]), float(g["turn"]))
	for s in _swing:
		if not view.has_point(s["top"]):
			continue
		match String(s["kind"]):
			"banner":
				_banner(s)
			"hook":
				_chain(s)
				var c := _tip(s)
				draw_arc(c, 16.0, -PI * 0.1, PI * 1.2, 12, Color(INK, 0.9), 7.0)
				draw_arc(c, 16.0, -PI * 0.1, PI * 1.2, 12, iron_color.lightened(0.2), 3.0)
			_:
				_chain(s)
				draw_set_transform(_tip(s), -float(s["ang"]))
				draw_colored_polygon(PackedVector2Array([Vector2(-16, -16), Vector2(0, -30), Vector2(16, -16)]), Color(INK, 0.9))
				draw_rect(Rect2(-13, -16, 26, 32), Color(INK, 0.9))
				draw_rect(Rect2(-8, -11, 16, 22), Color(LAMP, 0.9))
				draw_set_transform(Vector2.ZERO)


func _chain(s: Dictionary) -> void:
	var top: Vector2 = s["top"]
	var dir := (_tip(s) - top).normalized()
	var y := 0.0
	while y < float(s["len"]) - 30.0:
		draw_arc(top + dir * y, 5.0, 0, TAU, 8, Color(INK, 0.8), 2.0)
		y += 12.0


## Cloth on a rod: the hem follows the swing, a ripple runs down it, the bottom edge is torn.
func _banner(s: Dictionary) -> void:
	var top: Vector2 = s["top"]
	var w := float(s["w"])
	var h := float(s["len"])
	draw_line(top - Vector2(w * 0.7, 0), top + Vector2(w * 0.7, 0), Color(INK, 0.9), 5.0)
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in range(9):
		var t := float(i) / 8.0
		var x := sin(float(s["ang"])) * h * t * t + sin(_t * 2.2 - t * 5.0 + float(s["phase"])) * w * 0.09 * t
		var y := h * t * (1.0 - 0.1 * absf(float(s["ang"])))
		left.append(top + Vector2(x - w * 0.5, y))
		right.append(top + Vector2(x + w * 0.5, y))
	var cloth := PackedVector2Array(left.slice(0, 7))   # the torn hem starts below the last kept point
	var hem := left[8]
	var tear := minf(T * 0.4, h * 0.2)
	cloth.append(hem - Vector2(0, tear))
	cloth.append(hem + Vector2(w * 0.4, -tear * 0.25))
	cloth.append(hem + Vector2(w * 0.65, -tear * 0.9))
	for i in range(8, -1, -1):
		cloth.append(right[i])
	if Geometry2D.triangulate_polygon(cloth).size() > 0:
		draw_colored_polygon(cloth, Color(banner_color, 0.9))
	for k in [0.3, 0.7]:   # folds that travel with the ripple
		var fold := PackedVector2Array()
		for i in range(7):
			fold.append(left[i].lerp(right[i], float(k)))
		draw_polyline(fold, Color(INK, 0.22), 4.0, true)
	draw_polyline(cloth + PackedVector2Array([cloth[0]]), Color(INK, 0.7), 2.5, true)
	var m := left[3].lerp(right[3], 0.5)   # the Writer's mark: a quill nib
	draw_colored_polygon(PackedVector2Array([m + Vector2(0, -T * 0.3), m + Vector2(T * 0.12, 0), m + Vector2(0, T * 0.26), m + Vector2(-T * 0.12, 0)]), Color(LAMP, 0.6))


func _gear(at: Vector2, rad: float, teeth: int, turn: float) -> void:
	var pts := PackedVector2Array()
	var d := TAU / float(teeth)
	for i in range(teeth):
		var a := turn + i * d
		pts.append(at + Vector2.from_angle(a) * rad * 0.84)
		pts.append(at + Vector2.from_angle(a + d * 0.2) * rad)
		pts.append(at + Vector2.from_angle(a + d * 0.5) * rad)
		pts.append(at + Vector2.from_angle(a + d * 0.7) * rad * 0.84)
	draw_colored_polygon(pts, iron_color.lerp(LAMP.darkened(0.5), 0.25))
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color(INK, 0.9), 2.5, true)
	draw_arc(at, rad * 0.62, 0, TAU, 32, Color(INK, 0.6), 3.0)
	for i in range(5):
		draw_line(at, at + Vector2.from_angle(turn + i * TAU / 5.0) * rad * 0.62, Color(INK, 0.7), 6.0)
	draw_circle(at, rad * 0.14, Color(INK, 0.9))
