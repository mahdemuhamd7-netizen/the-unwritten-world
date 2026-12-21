class_name BossHazard
extends Node2D
## One piece of a region boss's attack, with its warning first (Dec 21, the owner: "show their
## attacks in a crazy way, strong tells, not a red dot"). Every hazard spends [member warn] seconds
## showing exactly where it will strike, then strikes:
##   wave   — a crest of ink racing along the floor from the boss's feet (jump it)
##   drop   — something falling from the ceiling; a lit column and a ring mark where it lands
##   pillar — a spike erupting from the floor; the floor cracks and glows there first
##   beam   — a straight blast; a thin line flickers along its path, then it thickens and fires
## A hazard checks the hero itself (as the creatures do) and frees itself when spent.

var kind := "wave"
var warn := 0.6
var col := Color(0.9, 0.3, 0.3)          ## the boss's accent
var dir := 1.0                           ## wave: direction along the floor
var floor_y := 0.0                       ## where the floor is (local to the room)
var ceil_y := 0.0
var length := 900.0                      ## beam: how far it reaches
var angle := 0.0                         ## beam: its direction
var width := 70.0                        ## pillar / beam thickness
var tall := 260.0                        ## pillar height
var speed := 760.0                       ## wave speed
var art := ""                            ## drop: what falls ("book", "letter", "shard", "drop", "key")

var _t := 0.0
var _live := false
var _done := false
var _fall_y := 0.0
var _fall_v := 0.0
var _hit := false

const PALE := Color(1.0, 0.97, 0.88)
const INK := Color(0.04, 0.03, 0.06)


func _ready() -> void:
	add_to_group("boss_hazard")
	z_index = 30
	_fall_y = ceil_y


func _physics_process(delta: float) -> void:
	_t += delta
	if not _live and _t >= warn:
		_live = true
		_t = 0.0
		_on_strike()
	if _live:
		_strike(delta)
	queue_redraw()


func _on_strike() -> void:
	match kind:
		"pillar":
			AudioManager.play("boss_drop", 0.7, -4.0)
			_shake(9.0, 0.18)
		"beam":
			AudioManager.play("boss_sweep", 1.4, -2.0)
			_shake(12.0, 0.35)
		"wave":
			AudioManager.play("boss_slam", 1.3, -6.0)


func _shake(amount: float, seconds: float) -> void:
	var p := get_tree().get_first_node_in_group("player") as PlayerController
	if p != null and p.camera != null:
		p.camera.shake(amount, seconds)


func _player() -> PlayerController:
	var p := get_tree().get_first_node_in_group("player") as PlayerController
	return p if p != null and not p.dead else null


func _touch(center: Vector2, half: Vector2) -> void:
	var p := _player()
	if p != null and not _hit and CombatSystem.rects_touch(to_global(center), half, p.global_position, PlayerController.HALF * 0.8):
		if p.take_hit(1.0, to_global(center)):
			_hit = true


func _strike(delta: float) -> void:
	match kind:
		"wave":
			position.x += dir * speed * delta
			_touch(Vector2(0, floor_y - position.y - 34.0), Vector2(26, 34))
			if _t > 3.0 or position.x < -200.0 or position.x > 20000.0:
				_finish()
		"drop":
			_fall_v += 2600.0 * delta
			_fall_y += _fall_v * delta
			_touch(Vector2(0, _fall_y), Vector2(28, 28))
			if _fall_y >= floor_y - 20.0:
				InkFX.splash(get_parent(), Vector2(position.x, floor_y - 10.0), Vector2(position.x, floor_y - 200.0), 8, col.darkened(0.5), 380.0)
				AudioManager.play("land", 0.7, -8.0)
				_finish()
		"pillar":
			var k := clampf(_t / 0.12, 0.0, 1.0)
			_touch(Vector2(0, floor_y - tall * k * 0.5), Vector2(width * 0.45, tall * k * 0.5))
			if _t > 0.6:
				_finish()
		"beam":
			var p := _player()
			if p != null and not _hit:
				var a := global_position
				var b := a + Vector2.from_angle(angle) * length
				var q := Geometry2D.get_closest_point_to_segment(p.global_position, a, b)
				if q.distance_to(p.global_position) < width * 0.5 + 24.0 and p.take_hit(1.0, q):
					_hit = true
			if _t > 0.5:
				_finish()


func _finish() -> void:
	if _done:
		return
	_done = true
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.15)
	tw.tween_callback(queue_free)


func _draw() -> void:
	var w := clampf(_t / maxf(warn, 0.01), 0.0, 1.0) if not _live else 1.0
	var pulse := 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.025)
	var pale := col.lerp(PALE, 0.55)
	match kind:
		"wave":
			var fy := floor_y - position.y
			if not _live:   # a streak along the floor, running out the way the crest will go
				var reach := 60.0 + 1400.0 * w
				draw_rect(Rect2(Vector2(0.0 if dir > 0 else -reach, fy - 10.0), Vector2(reach, 10.0)), Color(col, 0.35 * pulse))
				for i in range(int(reach / 90.0)):
					var x := dir * (40.0 + i * 90.0)
					draw_colored_polygon(PackedVector2Array([Vector2(x, fy - 30), Vector2(x + dir * 26, fy - 16), Vector2(x, fy - 2)]), Color(pale, 0.8 * pulse))
			else:   # the crest: a curling wall of ink with a bright lip
				var crest := PackedVector2Array([Vector2(-dir * 40, fy), Vector2(-dir * 30, fy - 46), Vector2(0, fy - 74), Vector2(dir * 22, fy - 52), Vector2(dir * 30, fy)])
				draw_colored_polygon(crest, Color(INK, 0.95))
				draw_polyline(crest, Color(pale, 0.9), 4.0)
				draw_circle(Vector2(dir * 6, fy - 66), 7.0, Color(col, 0.9))
		"drop":
			var fy := floor_y - position.y
			var cy := ceil_y - position.y
			if not _live:   # a lit column from ceiling to floor and a ring tightening on the spot
				draw_rect(Rect2(Vector2(-30, cy), Vector2(60, fy - cy)), Color(col, 0.08 + 0.14 * w))
				var rad := lerpf(90.0, 34.0, w)
				_ellipse(Vector2(0, fy - 4.0), Vector2(rad, rad * 0.3), Color(INK, 0.7), 9.0)
				_ellipse(Vector2(0, fy - 4.0), Vector2(rad, rad * 0.3), Color(pale, 0.5 + 0.5 * pulse), 4.0)
				draw_line(Vector2(0, fy - 90), Vector2(0, fy - 40), Color(pale, 0.7 * pulse), 5.0)
				draw_colored_polygon(PackedVector2Array([Vector2(-12, fy - 46), Vector2(12, fy - 46), Vector2(0, fy - 28)]), Color(pale, 0.8 * pulse))
			else:
				_draw_falling(Vector2(0, _fall_y - position.y))
		"pillar":
			var fy := floor_y - position.y
			if not _live:   # the floor cracks and glows: the spike is coming up right here
				draw_rect(Rect2(Vector2(-width * 0.5, fy - 8.0), Vector2(width, 8.0)), Color(col, 0.5 + 0.5 * pulse))
				for i in range(5):
					var a := -PI * 0.5 + (i - 2) * 0.35
					draw_line(Vector2(0, fy - 4), Vector2(0, fy - 4) + Vector2.from_angle(a) * (20.0 + 50.0 * w), Color(pale, 0.6 * w), 3.0)
				draw_rect(Rect2(Vector2(-width * 0.5, fy - tall), Vector2(width, tall)), Color(col, 0.05 + 0.1 * w), false, 2.0)
			else:
				var k := clampf(_t / 0.12, 0.0, 1.0)
				var h := tall * k
				var spike := PackedVector2Array([Vector2(-width * 0.5, fy), Vector2(-width * 0.3, fy - h * 0.7), Vector2(0, fy - h),
					Vector2(width * 0.3, fy - h * 0.7), Vector2(width * 0.5, fy)])
				draw_colored_polygon(spike, Color(INK, 0.97))
				draw_polyline(spike, Color(pale, 0.85), 3.5)
				draw_line(Vector2(0, fy), Vector2(0, fy - h), Color(col, 0.7), 3.0)
		"beam":
			var d := Vector2.from_angle(angle)
			if not _live:   # a thin line flickers along the path, thickening as it fills
				draw_line(Vector2.ZERO, d * length, Color(INK, 0.6), 4.0 + 10.0 * w)
				draw_line(Vector2.ZERO, d * length, Color(pale, (0.3 + 0.6 * w) * pulse), 1.5 + 5.0 * w)
				draw_circle(Vector2.ZERO, 12.0 + 26.0 * w, Color(col, 0.5 * w))
			else:
				var k := 1.0 - clampf(_t / 0.5, 0.0, 1.0)
				draw_line(Vector2.ZERO, d * length, Color(col, 0.35 * k), width * 1.8)
				draw_line(Vector2.ZERO, d * length, Color(col, 0.9 * k), width)
				draw_line(Vector2.ZERO, d * length, Color(PALE, k), width * 0.35)


func _ellipse(c: Vector2, r: Vector2, color: Color, w: float) -> void:
	var pts := PackedVector2Array()
	for i in range(25):
		var a := i * TAU / 24.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_polyline(pts, color, w)


func _draw_falling(at: Vector2) -> void:
	var c := col
	match art:
		"book":
			draw_rect(Rect2(at - Vector2(30, 20), Vector2(60, 40)), c.darkened(0.4))
			draw_rect(Rect2(at - Vector2(26, 16), Vector2(52, 6)), Color(1, 0.95, 0.8, 0.9))
			draw_rect(Rect2(at - Vector2(30, 20), Vector2(60, 40)), INK, false, 3.0)
		"key":
			draw_circle(at + Vector2(0, -14), 14.0, c)
			draw_circle(at + Vector2(0, -14), 6.0, INK)
			draw_rect(Rect2(at + Vector2(-4, -2), Vector2(8, 34)), c)
			draw_rect(Rect2(at + Vector2(4, 20), Vector2(10, 6)), c)
		"shard":
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, 34), at + Vector2(-16, -20), at + Vector2(14, -28)]), Color(c.lightened(0.3), 0.85))
			draw_polyline(PackedVector2Array([at + Vector2(0, 34), at + Vector2(-16, -20), at + Vector2(14, -28), at + Vector2(0, 34)]), Color(PALE, 0.9), 2.0)
		"letter":
			draw_rect(Rect2(at - Vector2(22, 26), Vector2(44, 52)), Color(0.35, 0.34, 0.4))
			draw_rect(Rect2(at - Vector2(10, 18), Vector2(20, 30)), INK)
		_:   # a drop of ink
			draw_circle(at + Vector2(0, 6), 20.0, INK)
			draw_colored_polygon(PackedVector2Array([at + Vector2(-14, 0), at + Vector2(0, -30), at + Vector2(14, 0)]), INK)
			draw_circle(at + Vector2(-6, 2), 5.0, Color(c, 0.8))
