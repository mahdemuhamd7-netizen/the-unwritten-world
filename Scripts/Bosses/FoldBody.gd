class_name FoldBody
extends BossBody
## One sheet of paper that is never cut: 24 triangles, always the same ones. Every body it takes is
## only another way to lay them, so it folds from one into the next before the hero's eyes.
## Feet at (0, 0), up is negative, looking along +x. Forms: sheet, frog, boat, snake, wheel, crane, ball.

const N := 24
const LIGHT := Vector2(-0.56, -0.83)
const PAPER := Color(0.97, 0.94, 0.85)
const DUSK := Color(0.4, 0.37, 0.52)
const BACK := Color(0.72, 0.13, 0.16)      ## the other side of the sheet, seen while it turns
const RULE := Color(0.25, 0.45, 0.75)

var form := "sheet"
var leap := 0.0                 ## frog, crane: stretched out in the air
var reach := 0.0                ## wheel: how far the blades are out (0..1); frog: the tongue
var turn := 0.0                 ## wheel, ball: angle
var trail: Array[Vector2] = []  ## snake: the way the head came, in room pixels, newest first
var _pts := PackedVector2Array()
var _red: Array[float] = []     ## how much of the back side a triangle shows
var _from := PackedVector2Array()
var _from_red: Array[float] = []
var _k := 1.0
var _s := 1.0
var _eye := Vector2(0, -150)
var _look_from := Vector2.ZERO


func setup(region: String, p_spec: Dictionary) -> void:
	super.setup(region, p_spec)
	material = null   # paper is bright and flat; the ink shader would dirty it
	_lay()


## Folds into another body in [param s] seconds.
func go(to: String, s: float) -> void:
	_from = _pts.duplicate()
	_from_red = _red.duplicate()
	_look_from = _eye
	_k = 0.0
	_s = maxf(s, 0.01)
	form = to


func folding() -> bool:
	return _k < 1.0


func _process(delta: float) -> void:
	_k = minf(1.0, _k + delta / _s)
	super._process(delta)


func _draw() -> void:
	_lay()
	if _k < 1.0:
		for i in range(N):   # one crease after the other
			var u := smoothstep(0.0, 1.0, clampf(_k * 1.35 - 0.35 * float(i) / N, 0.0, 1.0))
			var thin := 1.0 - 0.4 * sin(u * PI)
			var mid := Vector2.ZERO
			for j in range(3):
				_pts[i * 3 + j] = _from[i * 3 + j].lerp(_pts[i * 3 + j], u)
				mid += _pts[i * 3 + j] / 3.0
			var axis := (_pts[i * 3] - mid).normalized()
			for j in range(3):   # it turns over about one of its own edges
				var r := _pts[i * 3 + j] - mid
				_pts[i * 3 + j] = mid + axis * r.dot(axis) + axis.orthogonal() * r.dot(axis.orthogonal()) * thin
			_red[i] = maxf(lerpf(_from_red[i], _red[i], u), sin(u * PI))
		_eye = _look_from.lerp(_eye, smoothstep(0.0, 1.0, _k))
	_paint()


func _paint() -> void:
	for i in range(N):   # the ink edge goes under everything: one silhouette
		var a := _pts[i * 3]
		var b := _pts[i * 3 + 1]
		var g := _pts[i * 3 + 2]
		if absf((b - a).cross(g - a)) < 30.0:
			continue
		for q: Array in [[a, b], [b, g], [g, a]]:
			draw_line(q[0], q[1], INK, 13.0)
			draw_circle(q[0], 6.5, INK)
	for i in range(N):
		_facet(i)
	var at := _eye
	var hot := 0.75 + 0.25 * sin(t * 5.0) + wind
	draw_circle(at, 24.0, Color(e, 0.16 + 0.14 * wind))
	draw_circle(at, 14.0, INK)
	var gaze := look * 3.5
	if daze > 0.0:
		draw_line(at + Vector2(-9, -7), at + Vector2(9, 7), e, 4.0)
		draw_line(at + Vector2(-9, 7), at + Vector2(9, -7), e, 4.0)
	else:
		draw_circle(at + gaze, 8.0 + 1.5 * wind, e * hot)
		draw_circle(at + gaze, 3.4, PALE)


func _facet(i: int) -> void:
	var a := _pts[i * 3]
	var b := _pts[i * 3 + 1]
	var g := _pts[i * 3 + 2]
	if absf((b - a).cross(g - a)) < 30.0:
		return
	var n := ((a + b) * 0.5 - g).normalized()
	var lit := 0.5 + 0.5 * n.dot(LIGHT)
	var col := DUSK.lerp(PAPER, 0.32 + 0.68 * lit)
	col = col.lerp(BACK * (0.62 + 0.5 * lit), _red[i])
	col.a = 1.0
	if flash > 0.0:
		col = PALE
	draw_colored_polygon(PackedVector2Array([a, b, g]), col)
	for k: float in [0.28, 0.52, 0.76]:   # the ruled lines of a page nobody wrote on
		draw_line(g.lerp(a, k), g.lerp(b, k), Color(RULE, 0.26 * (1.0 - _red[i])), 2.0, true)
	if lit < 0.42:   # pen hatching where the fold is in shade
		for k: float in [0.12, 0.2, 0.36, 0.44, 0.6]:
			draw_line(a.lerp(g, k), a.lerp(b, k), Color(INK, 0.32), 2.2, true)
	for q: Array in [[a, b], [b, g], [g, a]]:
		draw_line(q[0], q[1], Color(INK, 0.75), 2.6, true)
	draw_line(a.lerp(b, 0.06), a.lerp(b, 0.94), Color(1, 1, 0.96, 0.65 * lit), 2.0, true)


# --- the ways to lay it --------------------------------------------------------------------------------

func _tri(a: Vector2, b: Vector2, g: Vector2, red := 0.0) -> void:
	if _pts.size() < N * 3:
		_pts.append_array([a, b, g])
		_red.append(red)


func _quad(a: Vector2, b: Vector2, g: Vector2, h: Vector2, red := 0.0) -> void:
	_tri(a, b, g, red)
	_tri(g, h, a, red)


func _lay() -> void:
	_pts.clear()
	_red.clear()
	call("_f_" + form)
	while _pts.size() < N * 3:   # what is left of the sheet lies folded away inside
		_tri(_pts[0], _pts[0], _pts[0])


func _f_sheet() -> void:
	var at := func(i: int, j: int) -> Vector2:
		var u := i / 4.0 - 0.5
		return Vector2(u * 400.0 + 26.0 * sin(t * 2.2 + j * 0.9), -40.0 - j * 120.0 + 22.0 * sin(t * 3.0 + i * 1.3 + j * 0.5))
	for j in range(3):
		for i in range(4):
			_quad(at.call(i, j), at.call(i + 1, j), at.call(i + 1, j + 1), at.call(i, j + 1))
	_eye = Vector2(0, -230)


func _f_frog() -> void:
	var c0 := wind * 34.0
	var up := leap
	var breath := sin(t * 3.4) * 6.0 * (1.0 - up)
	var o := Vector2(0, c0)                       # the whole back sinks before a leap
	var hip := Vector2(-88, -74) + o
	var knee := Vector2(-176, -150).lerp(Vector2(-190, -30), up) + o
	var heel := Vector2(-104, 0).lerp(Vector2(-290, 34), up)
	var toe := Vector2(-20, 0).lerp(Vector2(-352, 74), up)
	var rear := Vector2(-140, -66) + o
	var peak := Vector2(-44, -206 - breath) + o
	var brow := Vector2(84, -214) + o
	var nose := Vector2(188, -138 - reach * 10.0) + o
	var jaw := Vector2(108, -84 + reach * 26.0) + o * 0.8
	var belly := Vector2(6, -34) + o * 0.5
	var paw := Vector2(134, 0).lerp(Vector2(214, -26), up)
	var elbow := Vector2(150, -64).lerp(Vector2(168, -74), up) + o * 0.5
	# far legs
	_tri(hip + Vector2(26, 4), knee + Vector2(40, 12), heel + Vector2(46, 0), 0.0)
	_tri(heel + Vector2(46, 0), knee + Vector2(40, 12), toe + Vector2(40, 0), 0.0)
	_tri(jaw, elbow + Vector2(-46, 0), paw + Vector2(-60, 0))
	# body
	_tri(rear, peak, belly)
	_tri(rear, belly, hip + Vector2(0, 46))
	_tri(peak, Vector2(30, -120) + o, belly)
	_tri(peak, brow, Vector2(30, -120) + o)
	_tri(brow, jaw, Vector2(30, -120) + o)
	_tri(Vector2(30, -120) + o, jaw, belly)
	_tri(belly, jaw, Vector2(70, -14 + c0 * 0.3))
	# head and mouth
	_tri(brow, nose, jaw + Vector2(6, -34))
	_tri(brow, brow + Vector2(38, -40), brow + Vector2(56, 22))
	_tri(jaw + Vector2(6, -34), nose, jaw + Vector2(10, -14), 1.0)
	_tri(jaw + Vector2(10, -10), nose + Vector2(-26, 26 + reach * 40.0), jaw + Vector2(-20, 18))
	# back ridge
	_tri(rear, rear + Vector2(-30, -52), peak + Vector2(-40, 36), 1.0)
	_tri(peak + Vector2(-46, 30), peak + Vector2(-20, -34), peak + Vector2(26, 0), 1.0)
	_tri(peak + Vector2(20, 0), peak + Vector2(62, -34), brow + Vector2(-20, 2), 1.0)
	# near legs
	_tri(hip + Vector2(40, 30), hip + Vector2(-10, -40), knee)
	_tri(hip + Vector2(40, 30), knee, heel)
	_tri(heel, knee + Vector2(8, 20), heel + Vector2(26, -20))
	_tri(heel, heel + Vector2(20, -26), toe)
	_tri(jaw + Vector2(-26, 2), jaw + Vector2(22, -4), elbow)
	_tri(elbow, jaw + Vector2(-6, 8), paw)
	_tri(paw, paw + Vector2(-26, -24), paw + Vector2(42, 0))
	_eye = brow + Vector2(28, -4)


func _f_boat() -> void:
	var a := sin(t * 1.7) * 0.05 - wind * 0.16 + leap * 0.12
	var q := func(x: float, y: float) -> Vector2: return Vector2(x, y).rotated(a)
	var puff := 26.0 * leap + 9.0 * sin(t * 2.3)
	# far side of the hull, then the sail, then the near side
	_quad(q.call(-226, -146), q.call(-60, -104), q.call(60, -104), q.call(236, -154), 1.0)
	_tri(q.call(0, -372), q.call(-120, -100), q.call(-16, -100))
	_tri(q.call(0, -372), q.call(-16, -100), q.call(30 + puff, -210))
	_tri(q.call(30 + puff, -210), q.call(-16, -100), q.call(118, -100))
	_tri(q.call(0, -372), q.call(30 + puff, -210), q.call(118, -100))
	_tri(q.call(-60, -238), q.call(-16, -100), q.call(-120, -100), 0.0)
	_tri(q.call(0, -372), q.call(0, -330), q.call(-74 - puff, -352 + 8.0 * sin(t * 9.0)), 1.0)
	_tri(q.call(0, -338), q.call(-74 - puff, -352 + 8.0 * sin(t * 9.0)), q.call(0, -312), 1.0)
	# near hull: five folds
	_tri(q.call(-226, -146), q.call(-120, -96), q.call(-132, 0))
	_tri(q.call(-120, -96), q.call(0, -112), q.call(-132, 0))
	_tri(q.call(-132, 0), q.call(0, -112), q.call(0, 0))
	_tri(q.call(0, 0), q.call(0, -112), q.call(132, 0))
	_tri(q.call(0, -112), q.call(124, -98), q.call(132, 0))
	_tri(q.call(124, -98), q.call(236, -154), q.call(132, 0))
	_tri(q.call(236, -154), q.call(290, -128), q.call(172, -58), 1.0)   # the ram
	_tri(q.call(-226, -146), q.call(-262, -178), q.call(-196, -100))
	_tri(q.call(-132, 0), q.call(-40, -34), q.call(0, 0))
	_tri(q.call(132, 0), q.call(40, -34), q.call(0, 0))
	_eye = q.call(172, -106)


func _f_snake() -> void:
	var to := global_transform.affine_inverse()
	var p: Array[Vector2] = []
	for i in range(11):
		var j := mini(i * 6, trail.size() - 1)
		p.append(to * trail[j] if j >= 0 else Vector2(-i * 40.0, -60))
	var strip: Array = []
	for i in range(1, 10):   # a concertina: every fold leans the other way
		var dir := (p[i - 1] - p[i + 1]).normalized() if p[i - 1].distance_to(p[i + 1]) > 1.0 else Vector2.RIGHT
		var w := (64.0 - i * 3.6) * (1.0 + 0.12 * sin(t * 6.0 - i))
		var side := dir.orthogonal() * w
		var lean := dir * (30.0 if i % 2 == 0 else -30.0)
		strip.append([p[i] + side + lean, p[i] - side - lean])
	var tail := p[10]
	_tri(strip[8][0], strip[8][1], tail, 1.0)
	for i in range(7, -1, -1):
		_quad(strip[i + 1][0], strip[i][0], strip[i][1], strip[i + 1][1], 1.0 if i % 2 == 0 else 0.0)
	var f := (p[0] - p[1]).normalized() if p[0].distance_to(p[1]) > 1.0 else Vector2.RIGHT
	var s := f.orthogonal()
	if s.y > 0.0 or (absf(s.y) < 0.2 and s.x > 0.0):
		s = -s
	var h := p[0]
	var gape := 14.0 + 40.0 * wind + 26.0 * reach
	_quad(strip[0][0], h - f * 45.9 + s * 83.7, h - f * 45.9 - s * 75.6, strip[0][1])
	_tri(h - f * 54.0 + s * 89.1, h + f * 129.6 + s * gape * 0.7, h - f * 8.1)
	_tri(h - f * 54.0 - s * 78.3, h - f * 8.1, h + f * 105.3 - s * gape)
	_tri(h - f * 10.8, h + f * 113.4 + s * gape * 0.6, h + f * 27.0 - s * 5.4, 1.0)
	_tri(h - f * 54.0 + s * 86.4, h - f * 140.4 + s * 140.4, h - f * 94.5 + s * 40.5, 1.0)
	_tri(h + f * 129.6 + s * gape * 0.7, h + f * 99.9 + s * gape * 0.6, h + f * 110.7 - s * 5.4)
	_eye = h + f * 10.0 + s * 44.0


func _f_wheel() -> void:
	var o := Vector2(0, -170)
	var far := lerpf(178.0, 372.0, reach)
	for i in range(4):
		var u := Vector2.from_angle(turn + i * TAU / 4.0)
		var v := u.orthogonal()
		var w := lerpf(92.0, 54.0, reach)
		# a vane caught up and folded back to the pin
		_tri(o, o + u * far * 0.62 + v * w, o + u * far * 0.55)
		_tri(o + u * far * 0.55, o + u * far * 0.62 + v * w, o + u * far)
		_tri(o + u * 30.0, o + u * far * 0.55, o + u * far * 0.44 - v * w * 0.55, 1.0)
		_tri(o + u * far * 0.55, o + u * far * 0.96 - v * 6.0, o + u * far * 0.44 - v * w * 0.55, 1.0)
		_tri(o + v * 26.0, o + u * far * 0.4 + v * w * 0.9, o + u * far * 0.2)
		_tri(o, o + u * 46.0, o + v * 46.0)
	_eye = o


func _f_crane() -> void:
	var flap := sin(t * lerpf(4.2, 11.0, leap)) * lerpf(70.0, 40.0, leap) - wind * 130.0
	var o := Vector2(0, -150)
	var tip := Vector2(-96 - 120.0 * leap, -170 + flap)
	for far: bool in [true, false]:   # far wing first
		if far:
			var r := Vector2(40, -14)
			_tri(o + r + Vector2(56, 0), o + r + Vector2(-70, 6), o + r + tip * 0.55 + Vector2(66, 0))
			_tri(o + r + Vector2(-70, 6), o + r + tip * 0.55 + Vector2(66, 0), o + r + tip * 0.95 + Vector2(18, 0))
			_tri(o + r + tip * 0.55 + Vector2(66, 0), o + r + tip * 1.05 + Vector2(46, 0), o + r + tip * 0.95 + Vector2(18, 0))
			# tail
			_tri(o + Vector2(-60, 0), o + Vector2(-226, -64 + flap * 0.1), o + Vector2(-70, 36))
			_tri(o + Vector2(-60, 0), o + Vector2(-190, -92 + flap * 0.1), o + Vector2(-226, -64 + flap * 0.1), 1.0)
			# legs trail behind in the dive
			_tri(o + Vector2(-10, 40), o + Vector2(2, 40), Vector2(-26, 0).lerp(Vector2(-190, -70), leap), 1.0)
			_tri(o + Vector2(20, 38), o + Vector2(32, 36), Vector2(26, 0).lerp(Vector2(-160, -50), leap), 1.0)
			# body
			_tri(o + Vector2(-84, 2), o + Vector2(4, -34), o + Vector2(0, 58))
			_tri(o + Vector2(4, -34), o + Vector2(92, -10), o + Vector2(0, 58))
			_tri(o + Vector2(-84, 2), o + Vector2(0, 58), o + Vector2(-56, 42))
			_tri(o + Vector2(92, -10), o + Vector2(58, 40), o + Vector2(0, 58))
			# neck and head
			var bend := Vector2(146, -118).lerp(Vector2(210, -10), leap) + Vector2(0, 5.0 * sin(t * 2.0))
			_tri(o + Vector2(92, -14), o + bend, o + Vector2(58, -22))
			_tri(o + bend, o + bend + Vector2(-26, 18), o + Vector2(62, -24))
			_tri(o + bend + Vector2(-26, 14), o + bend + Vector2(22, -30).lerp(Vector2(30, -14), leap), o + bend + Vector2(26, 12))
			_tri(o + bend + Vector2(16, -22).lerp(Vector2(26, -12), leap), o + bend + Vector2(118, 22).lerp(Vector2(140, 8), leap), o + bend + Vector2(24, 12))
			_tri(o + bend + Vector2(20, 6), o + bend + Vector2(112, 26).lerp(Vector2(134, 16), leap), o + bend + Vector2(8, 18), 1.0)
			_tri(o + bend + Vector2(-20, 4), o + bend + Vector2(-46, -44), o + bend + Vector2(16, -24), 1.0)
			_eye = o + bend + Vector2(12, -6)
		else:
			_tri(o + Vector2(70, 4), o + Vector2(-66, 18), o + tip * 0.6 + Vector2(40, 0))
			_tri(o + Vector2(-66, 18), o + tip * 0.6 + Vector2(40, 0), o + tip + Vector2(-60, 20))
			_tri(o + tip * 0.6 + Vector2(40, 0), o + tip * 1.25 + Vector2(20, 0), o + tip + Vector2(-60, 20))
			_tri(o + Vector2(-66, 18), o + tip + Vector2(-60, 20), o + Vector2(-120, 6 + flap * 0.3), 1.0)
			_tri(o + Vector2(-66, 18), o + Vector2(-120, 6 + flap * 0.3), o + Vector2(-96, 40), 1.0)
			_tri(o + Vector2(70, 4), o + tip * 0.6 + Vector2(40, 0), o + tip * 0.3 + Vector2(80, 0))


func _f_ball() -> void:
	var o := Vector2(0, -132)
	var ring := func(i: int, r: float, off: float, m: int) -> Vector2:
		var j := posmod(i, 8)
		return o + Vector2.from_angle(turn + (j + off) * TAU / 8.0) * r * (1.0 + 0.16 * sin(j * 2.4 + m * 1.7) + 0.03 * sin(t * 9.0 + j))
	for i in range(8):
		_tri(ring.call(i, 138.0, 0.0, 0), ring.call(i + 1, 138.0, 0.0, 0), ring.call(i, 82.0, 0.5, 1), 1.0 if i % 3 == 0 else 0.0)
	for i in range(8):
		_tri(ring.call(i, 82.0, 0.5, 1), ring.call(i + 1, 82.0, 0.5, 1), ring.call(i + 1, 138.0, 0.0, 0))
	for i in range(8):
		_tri(ring.call(i, 82.0, 0.5, 1), ring.call(i + 1, 82.0, 0.5, 1), o + Vector2.from_angle(turn) * 14.0, 0.0 if i % 2 == 0 else 0.35)
	_eye = o + Vector2.from_angle(turn) * 14.0
