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
var _land_t := -1.0                     ## drop: time since it struck the floor (its debris and ring)
var _seed := 0

const PALE := Color(1.0, 0.97, 0.88)
const INK := Color(0.04, 0.03, 0.06)


func _ready() -> void:
	add_to_group("boss_hazard")
	z_index = 30
	_fall_y = ceil_y
	_seed = get_instance_id() & 0xffff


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
			if _land_t < 0.0:
				_touch(Vector2(0, _fall_y), Vector2(28, 28))
			if _land_t >= 0.0:
				_land_t += delta
				if _land_t > 0.45:
					_finish()
			elif _fall_y >= floor_y - 20.0:
				_fall_y = floor_y - 20.0
				_land_t = 0.0
				InkFX.splash(get_parent(), Vector2(position.x, floor_y - 10.0), Vector2(position.x, floor_y - 200.0), 8, col.darkened(0.5), 380.0)
				AudioManager.play("land", 0.7, -8.0)
				_shake(5.0, 0.12)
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
			else:   # the crest: a curling wall of ink with a bright lip, spray thrown off its top and a wake behind
				var bob := sin(_t * 30.0) * 5.0
				draw_rect(Rect2(Vector2(-dir * 260.0 if dir > 0 else 0.0, fy - 12.0), Vector2(260.0, 12.0)), Color(INK, 0.55))
				draw_rect(Rect2(Vector2(-dir * 260.0 if dir > 0 else 0.0, fy - 14.0), Vector2(260.0, 3.0)), Color(col, 0.5))
				var crest := PackedVector2Array([Vector2(-dir * 70, fy), Vector2(-dir * 50, fy - 60), Vector2(-dir * 10, fy - 104 + bob), Vector2(dir * 30, fy - 96 + bob),
					Vector2(dir * 44, fy - 70), Vector2(dir * 24, fy - 58), Vector2(dir * 48, fy)])
				draw_colored_polygon(crest, Color(INK, 0.96))
				draw_polyline(crest, Color(pale, 0.95), 5.0)
				draw_line(Vector2(-dir * 30, fy - 20), Vector2(-dir * 8, fy - 80 + bob), Color(col, 0.7), 4.0)
				for i in range(7):   # spray: each fleck flies up and back off the lip, then falls
					var k := fposmod(_t * 2.6 + i / 7.0, 1.0)
					var sx := -dir * (20.0 + 140.0 * k + i * 6.0)
					var sy := fy - 100.0 - 120.0 * k + 260.0 * k * k
					draw_circle(Vector2(sx, sy), 7.0 * (1.0 - k) + 2.0, Color(INK if i % 2 == 0 else col, 0.9 * (1.0 - k)))
				draw_circle(Vector2(dir * 18, fy - 90 + bob), 9.0, Color(col, 0.95))
				draw_circle(Vector2(dir * 18, fy - 90 + bob), 4.0, PALE)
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
			elif _land_t < 0.0:   # it falls with a streak of air behind it
				var at := Vector2(0, _fall_y - position.y)
				draw_rect(Rect2(at + Vector2(-18, -minf(_fall_v * 0.12, 220.0) - 20.0), Vector2(36, minf(_fall_v * 0.12, 220.0))), Color(pale, 0.18))
				_draw_falling(at)
			else:
				_impact(Vector2(0, fy), _land_t, 1.0)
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
				_impact(Vector2(0, fy), _t, 1.3)
				draw_colored_polygon(spike, Color(INK, 0.97))
				draw_polyline(spike, Color(pale, 0.85), 3.5)
				for s in [-1.0, 1.0]:   # barbs along its sides
					draw_line(Vector2(s * width * 0.38, fy - h * 0.35), Vector2(s * width * 0.75, fy - h * 0.5), Color(INK, 0.97), 7.0)
				draw_line(Vector2(0, fy), Vector2(0, fy - h), Color(col, 0.55 + 0.45 * pulse), 5.0)
				draw_circle(Vector2(0, fy - h), 8.0 * k, Color(PALE, 0.9))
		"beam":
			var d := Vector2.from_angle(angle)
			if not _live:   # a thin line flickers along the path, thickening as it fills
				draw_line(Vector2.ZERO, d * length, Color(INK, 0.6), 4.0 + 10.0 * w)
				draw_line(Vector2.ZERO, d * length, Color(pale, (0.3 + 0.6 * w) * pulse), 1.5 + 5.0 * w)
				draw_circle(Vector2.ZERO, 12.0 + 26.0 * w, Color(col, 0.5 * w))
			else:
				var k := 1.0 - clampf(_t / 0.5, 0.0, 1.0)
				var flare := 1.0 + 0.6 * clampf(1.0 - _t / 0.08, 0.0, 1.0)   # it opens wide for its first frames
				var nrm := d.orthogonal()
				var edge_a := PackedVector2Array()
				var edge_b := PackedVector2Array()
				for i in range(17):   # its edges crackle: a body that wavers, never a ruled line
					var x := length * i / 16.0
					var j := sin(i * 2.3 + _t * 70.0) * 10.0 + sin(i * 5.1 - _t * 50.0) * 6.0
					edge_a.append(d * x + nrm * (width * 0.6 * flare + j))
					edge_b.append(d * x - nrm * (width * 0.6 * flare - j))
				edge_b.reverse()
				var body := edge_a + edge_b
				draw_line(Vector2.ZERO, d * length, Color(col, 0.25 * k), width * 2.6 * flare)
				draw_colored_polygon(body, Color(col, 0.9 * k))
				draw_line(Vector2.ZERO, d * length, Color(PALE, k), width * 0.4 * flare)
				for i in range(10):   # sparks thrown out sideways along it
					var u := fposmod(i * 0.137 + _t * 3.0, 1.0)
					var side := 1.0 if i % 2 == 0 else -1.0
					var at := d * (length * fposmod(i * 0.61, 1.0)) + nrm * side * (width * 0.6 + 140.0 * u)
					draw_line(at, at + nrm * side * 26.0 + d * 10.0, Color(PALE, k * (1.0 - u)), 3.0)
				draw_circle(Vector2.ZERO, width * 1.2 * flare, Color(col, 0.5 * k))
				draw_circle(Vector2.ZERO, width * 0.6 * flare, Color(PALE, k))


## A blow landing on the floor: a flat ring running out along it and chunks of floor thrown up.
func _impact(at: Vector2, t: float, size: float) -> void:
	var k := clampf(t / 0.35, 0.0, 1.0)
	if k < 1.0:
		_ellipse(at + Vector2(0, -4), Vector2(30.0 + 170.0 * k, 10.0 + 26.0 * k) * size, Color(col.lerp(PALE, 0.5), 1.0 - k), 6.0 * (1.0 - k) + 1.0)
		draw_circle(at + Vector2(0, -10), 40.0 * size * (1.0 - k), Color(PALE, 0.5 * (1.0 - k)))
	for i in range(8):
		var r := float((_seed * (i + 3) * 7919) % 1000) / 1000.0
		var vx := (r - 0.5) * 900.0 * size
		var vy := -(420.0 + 380.0 * fposmod(r * 7.0, 1.0)) * size
		var p := at + Vector2(vx * t, vy * t + 1800.0 * t * t)
		if p.y > at.y + 4.0:
			continue
		var s := 5.0 + 7.0 * fposmod(r * 13.0, 1.0)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-s, 0), p + Vector2(0, -s), p + Vector2(s, s * 0.4)]), Color(INK, 0.95))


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
