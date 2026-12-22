class_name BossRig
extends BossBody
## The bosses of regions 21-32, joined from painted pieces (tools/make_grand_bosses.py). Each has its
## own skeleton and its own way to move: feet are planted by distance walked, so they never slide;
## heads, tails and cloth arrive late; a blow is gathered, thrown past its mark and pulled back.

var walked := 0.0             ## ground covered, which drives every gait
var drag := 0.0               ## how far the loose parts trail behind (-1 to 1)
var w := 0.0                  ## wind, eased
var s := 0.0                  ## strike, eased: two or three drawn frames on the way out
var act := ""                 ## the blow he is in; BossPoses says how he throws it
var ch := {}                  ## the channels of that pose, eased
var base := Transform2D.IDENTITY
var _spin := 0.0
var _px := INF
var _drag_v := 0.0

static var _tex := {}


func setup(region: String, p_spec: Dictionary) -> void:
	super.setup(region, p_spec)
	if painted():
		material = null


func painted() -> bool:
	return BossParts.PIVOT.has(id + "_" + String(FIRST.get(id, "-")))


const FIRST := {"quarry": "torso", "steppe": "torso", "stapler": "upper", "sharpener": "drum", "folded": "body", "pinboard": "sheet",
	"postal": "head", "glacier": "face", "highlighter": "body", "observatory": "head", "scissors": "thorax", "typewriter": "chassis"}


func _process(delta: float) -> void:
	var x := (get_parent() as Node2D).global_position.x if get_parent() is Node2D else 0.0
	var step := 0.0 if _px == INF or absf(x - _px) > 160.0 else (x - _px) * signf(scale.x)
	_px = x
	walked += step
	_drag_v += (-clampf(step / maxf(delta, 0.001) / 420.0, -1.4, 1.4) - drag) * 90.0 * delta - _drag_v * minf(1.0, 9.0 * delta)
	drag = clampf(drag + _drag_v * delta, -1.6, 1.6)
	w = lerpf(w, wind, 1.0 - exp(-16.0 * delta))
	s = lerpf(s, strike, 1.0 - exp(-38.0 * delta))
	_ease(delta)
	super._process(delta)


## Every channel glides to where the blow wants it: slowly while he gathers, in a snap when he lets go.
func _ease(delta: float) -> void:
	var pose: Array = (BossPoses.OF.get(id, {}) as Dictionary).get(act, [])
	var want := {}
	if not pose.is_empty():
		var how := [1.0, wind, strike]
		for i in range(3):
			for key: String in pose[i]:
				want[key] = float(want.get(key, 0.0)) + float(pose[i][key]) * how[i]
	var f := 1.0 - exp(-(38.0 if strike > 0.35 else 11.0) * delta)
	for key: String in want:
		if not ch.has(key):
			ch[key] = 0.0
	for key: String in ch:
		ch[key] = lerpf(ch[key], want.get(key, 0.0), f)
	_spin += c_("spin") * delta


func c_(key: String) -> float:
	return ch.get(key, 0.0)


## Light that fades outwards.
func halo(at: Vector2, r: float, col: Color, k := 1.0) -> void:
	for i in range(9):
		draw_circle(at, r * (1.0 - i * 0.1), Color(col, 0.035 * k))


func _draw() -> void:
	if not painted():
		super._draw()
		return
	base = Transform2D.IDENTITY
	call("_r_" + id)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if rage > 0.3:   # he bleeds what he is made of
		for i in range(int(rage * 9.0)):
			var k := fposmod(t * 0.7 + i * 0.37, 1.0)
			var p := Vector2(sin(i * 2.4) * float(spec["half"][0]) * 0.8, -float(spec["tall"]) * (0.3 + 0.08 * (i % 6)) + k * k * 190.0)
			draw_line(p, p + Vector2(0, 16.0 + 22.0 * k), Color(e, 0.8 * (1.0 - k)), 5.0, true)


# --- joints --------------------------------------------------------------------------------------

func _pic(piece: String) -> Texture2D:
	var k := id + "_" + piece
	if not _tex.has(k):
		_tex[k] = load("res://Assets/Art/GrandBosses/%s.png" % k)
	return _tex[k]


## One painted piece, turned about its own joint.
func part(piece: String, at: Vector2, rot := 0.0, sc := Vector2.ONE, tint := Color.WHITE) -> void:
	var col := tint.lerp(Color(1.0, 0.72, 0.7), rage * 0.35)
	if flash > 0.0:
		col = Color(3.2, 3.0, 2.8, tint.a)
	draw_set_transform_matrix(base * Transform2D(rot, sc, 0.0, at))
	draw_texture(_pic(piece), -(BossParts.PIVOT[id + "_" + piece] as Vector2), col)
	draw_set_transform_matrix(base)


## A piece laid from [param a] to [param b]; [param l] is how long it was painted.
func bone(piece: String, a: Vector2, b: Vector2, l: float, tint := Color.WHITE, thick := 1.0) -> void:
	part(piece, a, (b - a).angle(), Vector2(a.distance_to(b) / l, thick), tint)


## The middle joint of a limb of two bones; [param side] says which way it bends.
func knee(a: Vector2, b: Vector2, l1: float, l2: float, side: float) -> Vector2:
	var r := clampf(a.distance_to(b), absf(l1 - l2) + 1.0, l1 + l2 - 1.0)
	var k := acos(clampf((l1 * l1 + r * r - l2 * l2) / (2.0 * l1 * r), -1.0, 1.0))
	return a + (b - a).normalized().rotated(k * side) * l1


## Where foot [param phase] (0..1) stands: still on the ground for half its cycle, then swung ahead.
func foot(home: float, phase: float, stride: float, up: float) -> Vector2:
	var k := fposmod(walked / (stride * 2.0) + phase, 1.0)
	var at := lerpf(0.5, -0.5, k * 2.0) if k < 0.5 else lerpf(-0.5, 0.5, smoothstep(0.0, 1.0, k * 2.0 - 1.0))
	return Vector2(home + at * stride * moving, -(sin((k * 2.0 - 1.0) * PI) if k > 0.5 else 0.0) * up * moving)


## Loose cloth hung at [param at], trailing with his speed and stirred by the air.
func cloth(at: Vector2, width: float, length: float, col: Color, back := 0.4) -> void:
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	for i in range(9):
		var k := i / 8.0
		var p := at + Vector2((-back + drag * 0.9) * length * k * (0.5 + 0.5 * k) + sin(t * 3.0 - k * 5.0) * 16.0 * k, length * k * (1.0 - 0.3 * minf(absf(drag), 1.0) * k))
		var wd := width * (1.0 + 0.7 * k) * 0.5
		a.append(p + Vector2(-wd, 0))
		b.append(p + Vector2(wd, sin(i * 2.7) * 12.0 * k))
	b.reverse()
	a.append_array(b)
	poly(a, col, 4.0, false)


## The trace a fast limb leaves in the air: a crescent, thick where the limb is now.
func smear(at: Vector2, r: float, from: float, to: float, wide: float, blows: Array) -> void:
	if act not in blows or s < 0.25 or strike < 0.35:
		return
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	for i in range(13):
		var k := i / 12.0
		var u := Vector2.from_angle(lerpf(from, to, k))
		a.append(at + u * r)
		b.append(at + u * (r - wide * k - 1.0))
	b.reverse()
	a.append_array(b)
	draw_colored_polygon(a, Color(l, 0.55 * s))
	draw_polyline(a.slice(0, 13), Color(1, 1, 1, 0.8 * s), 4.0, true)


const FAR := Color(0.5, 0.5, 0.6)   ## limbs on his other side sink into the dark


# --- the bodies ------------------------------------------------------------------------------------

## The Quarry Lord goes on his knuckles; the whole cliff rolls over whichever fist is down.
func _r_quarry() -> void:
	var roll := sin(walked / 150.0 * PI) * 0.05 * moving + c_("lean")
	var b := sin(t * 1.5) * 6.0 + c_("hop")
	var o := Vector2(-50, -330 + b)
	for i in range(2):
		var f := foot(-230.0 + i * 100.0, 0.25 + 0.5 * i, 130.0, 26.0)
		var hip := o + Vector2(-140 + i * 70, 30).rotated(roll)
		part("leg", hip, (f - hip).angle() - PI * 0.5, Vector2(1.12, hip.distance_to(f) / 154.0), FAR if i == 0 else Color.WHITE)
	var far := foot(150.0, 0.5, 150.0, 46.0) + Vector2(0, -148)
	_fist(o + Vector2(120, -50).rotated(roll), far + Vector2(c_("fx"), c_("fy")), FAR)
	part("torso", o, roll)
	var near := foot(60.0, 0.0, 150.0, 46.0) + Vector2(0, -148)
	part("head", o + Vector2(222, 6).rotated(roll) + Vector2(0, drag * 10.0), 0.06 * sin(t * 1.5 - 0.7) + c_("head") + look.y * 0.1, Vector2(1.12, 1.12))
	smear(o + Vector2(60, 0), 380.0, -1.9, 0.5, 110.0, ["boulders", "slam"])
	_fist(o + Vector2(66, -70).rotated(roll), near + Vector2(c_("nx"), c_("ny")), Color.WHITE)


func _fist(a: Vector2, f: Vector2, tint: Color) -> void:
	var k := knee(a, f, 180.0, 180.0, 1.0)
	bone("arm", a, k, 190.0, tint, 1.05)
	bone("arm", k, f, 190.0, tint, 0.9)
	part("fist", f, clampf((f.y + 148.0) * 0.0042, -1.7, 0.2), Vector2(0.98, 0.98), tint)


## The Straight Marshal walks on stilts whose knees bend the wrong way; every blow is a drill movement.
func _r_steppe() -> void:
	base = Transform2D(0.0, Vector2(0.86, 0.86), 0.0, Vector2.ZERO)
	var b := sin(t * 1.8) * 5.0 + absf(sin(walked / 120.0 * PI)) * 12.0 * moving + c_("hop")
	var hip := Vector2(-6 + c_("lean") * 90.0, -412 + b)
	for i in range(2):
		var f := foot(-40.0 + 90.0 * i + c_("fore") * i, 0.5 * i, 190.0, 80.0)
		var k := knee(hip, f, 248.0, 272.0, 1.0)
		var tint := FAR if i == 0 else Color.WHITE
		bone("shin", k, f, 272.0, tint)
		bone("thigh", hip, k, 248.0, tint)
	var tilt := 0.05 + 0.03 * sin(t * 1.8) + c_("lean") + drag * -0.1
	var neck := hip + Vector2(6, -246).rotated(tilt)
	cloth(neck + Vector2(-18, 16), 44, 330, e.darkened(0.45), 0.35 + 0.5 * s)
	var hand := neck + Vector2(96 + c_("hx"), 150 + c_("hy"))
	var back := hand + Vector2(-50, 20)
	var k1 := knee(neck + Vector2(16, 26), hand, 130.0, 130.0, -1.0)
	bone("arm", neck + Vector2(16, 26), k1, 152.0, FAR)
	bone("arm", k1, hand, 152.0, FAR)
	part("torso", hip, tilt)
	part("head", neck, tilt * 0.4 + 0.05 * sin(t * 1.8 - 0.8) + look.y * 0.12 + c_("head"))
	var la := -1.25 + 0.04 * sin(t * 1.8) + c_("la")
	if s > 0.25:
		var u := Vector2.from_angle(la)
		draw_line(hand - u * 200.0, hand + u * 470.0, Color(l, 0.45 * s), 54.0 * s)
	part("lance", hand, la)
	var k2 := knee(neck + Vector2(-10, 24), back, 130.0, 130.0, -1.0)
	bone("arm", neck + Vector2(-10, 24), k2, 152.0)
	bone("arm", k2, back, 152.0)


## The Iron Jaw drags its belly; the plates follow the head one after another, the spring last.
func _r_stapler() -> void:
	var rear := c_("rear")
	var at := Vector2(-70 + c_("x"), -98 + c_("y") + 120.0 * minf(rear, 0.0))
	var op := 0.07 + 0.03 * sin(t * 2.0) + maxf(c_("op"), -0.09)
	var spring := PackedVector2Array()
	for i in range(14):   # the tail is what is left of its spring
		var k := i / 13.0
		spring.append(Vector2(-330 - (190 - 110 * c_("tail")) * k + c_("x") * 0.3, -62 - 50 * k * k - 90.0 * c_("tail") * k * k + sin(t * 3.2 - k * 4.0) * 26.0 * k + drag * 20.0 * k + (17.0 if i % 2 == 0 else -17.0) * (1.0 - 0.6 * k)))
	draw_polyline(spring, INK, 17.0)
	draw_polyline(spring, l.darkened(0.35), 8.0, true)
	for i in range(4):
		var side := i % 2
		var f := foot(-290.0 + 210.0 * float(i >> 1) + 40.0 * side, 0.5 * side + 0.25 * float(i >> 1), 90.0, 26.0)
		part("leg", Vector2(f.x - 40.0, -86 + f.y * 0.8), 0.1 * sin(walked * 0.03 + i), Vector2.ONE, FAR if side == 0 else Color.WHITE)
	for i in range(4, -1, -1):
		var near := 1.0 - i * 0.22
		var q := Vector2(-66.0 * i + at.x * 0.6 + c_("x") * 0.4 * near, -62 + sin(walked / 60.0 - i * 0.9) * 7.0 * moving + sin(t * 2.0 - i * 0.5) * 3.0 + (at.y + 98.0) * near)
		var k := 1.12 - 0.13 * i
		part("plate", q, 0.05 * sin(t * 2.0 - i * 0.5) + rear * 0.7 * near, Vector2(k, k * 0.95))
	part("lower", at + Vector2(0, 14), rear + 0.12 * op)
	if op > 0.2:
		halo(at + Vector2(40, -4).rotated(rear), 90.0, e, op * 2.0)
	part("upper", at, rear - op)
	if s > 0.4 and op < 0.2:   # sparks where the teeth met
		var m := at + Vector2(400, 0).rotated(rear)
		for i in range(7):
			var u := Vector2.from_angle(-0.9 + i * 0.3 + rear)
			draw_line(m + u * 30.0, m + u * (70.0 + 50.0 * s), Color(l, s), 6.0 * s, true)


## The Grinder is a wheel: it turns exactly as far as it travels, and grinds on the spot when angry.
func _r_sharpener() -> void:
	var shiver := sin(t * 60.0) * 6.0 * (c_("shake") + absf(c_("spin")) * 0.012)
	var o := Vector2(shiver + c_("x"), -186 + absf(sin(t * 2.0)) * 3.0 + c_("y"))
	var a := walked / 178.0 + _spin
	var open := clampf(c_("open"), -0.4, 1.3)
	part("fork", o, 0.62 + 0.1 * sin(t * 2.0) + drag * 0.25 + c_("fork"), Vector2(-1.1, 1.1), FAR)
	var fast := clampf(absf(c_("spin")) / 14.0, 0.0, 1.5)
	for i in range(8):
		var k := fposmod(t * (0.45 + fast) + i * 0.125, 1.0)
		if i < 5 or fast > 0.4:
			var out := o + Vector2(-120 - (190 + 130 * fast) * k, 120 - (160 + 180 * fast) * sin(k * PI * 0.8) + 60 * k)
			part("curl", out, k * 4.0 + i, Vector2.ONE * (0.9 - 0.5 * k), Color(1, 1, 1, 1.0 - k * k))
	if fast > 0.5:   # at speed the teeth are a ring, not teeth
		draw_arc(o, 196.0, 0, TAU, 40, Color(l, 0.25 * minf(fast, 1.0)), 26.0, true)
	part("drum", o, a, Vector2.ONE * (1.0 + c_("size")))
	halo(o, 120.0 * (1.0 + open), e, 0.6 + c_("core"))
	part("core", o, -t, Vector2.ONE * maxf(0.4, 1.0 + c_("core") + 0.12 * sin(t * 9.0)))
	part("iris", o, -a * 1.6 - open * 1.3, Vector2.ONE * (0.96 + 0.3 * open + c_("size")))


## The Thousand Folds: slow wingbeats that lift the whole body, a neck that arrives after it.
func _r_folded() -> void:
	var beat := sin(t * 2.6) * (1.0 - 0.6 * w)
	var o := Vector2(-30, -250 - beat * 16.0 + c_("hop"))
	var lean := c_("lean")
	var up := -0.12 - 0.42 * sin(t * 2.6 + 0.5) * (1.0 - 0.7 * maxf(w, s)) + c_("wu")
	var span := 1.0 + c_("span")
	part("wing", o + Vector2(40, -30).rotated(lean), up + 0.1 + lean, Vector2(0.92 * span, 0.92), FAR)
	part("tail", o + Vector2(-120, 0).rotated(lean), 0.14 * sin(t * 2.6 - 1.4) - drag * 0.2 + lean * 1.4)
	for i in range(2):
		var hip := o + Vector2(-20 + 46 * i, 60).rotated(lean)
		var ft := hip + Vector2(-70 + drag * 60.0 + 26 * i + c_("legs"), 150 + 10.0 * sin(t * 2.6 - 1.0 + i) - absf(c_("legs")) * 0.6)
		var k := knee(hip, ft, 90.0, 100.0, 1.0)
		var tint := FAR if i == 0 else Color.WHITE
		bone("leg", hip, k, 158.0, tint)
		bone("leg", k, ft, 158.0, tint)
		part("foot", ft, 0.5 - c_("legs") * 0.008, Vector2.ONE * 0.8, tint)
	var p := o + Vector2(120, -10).rotated(lean)
	var angs := [-0.9 + c_("n1") + lean, -1.75 + c_("n2") + lean, -0.8 + c_("n3") + lean]
	for i in range(3):
		var q := p + Vector2.from_angle(angs[i] + 0.09 * sin(t * 2.6 - 0.7 * (i + 1)) + drag * 0.15) * (88.0 + 30.0 * s)
		bone("neck", p, q + (q - p) * 0.12, 130.0, Color.WHITE, 1.0 - 0.14 * i)
		p = q
	part("head", p, 0.22 + 0.08 * sin(t * 2.6 - 2.6) + look.y * 0.2 + c_("head") + lean * 0.5)
	part("body", o, 0.05 * beat + lean)
	smear(o, 430.0, -2.6, -4.2, 120.0, ["volley", "slashes"])
	part("wing", o + Vector2(-20, -34).rotated(lean), -up - 0.05 - c_("nu") + lean, Vector2(-1.02 * span, 1.02))


## The Pinned Atlas never touches the ground: someone above pulls its threads, one jerk at a time.
func _r_pinboard() -> void:
	var jerk := absf(sin(t * 1.4)) * 10.0
	var sway := drag * 0.22 + 0.04 * sin(t * 1.1) + c_("sway")
	var top := Vector2(0, -455 - jerk + c_("hop"))
	var hands: Array[Vector2] = [
		Vector2(-250 + drag * 50.0 + c_("lx"), -190 + 18.0 * sin(t * 1.4 - 1.0) + c_("ly")),
		Vector2(250 + drag * 50.0 + c_("rx"), -190 + 18.0 * sin(t * 1.4 + 1.0) + c_("ry"))]
	var ties := [top + Vector2(-150, 6), top + Vector2(150, 6), hands[0], hands[1], top + Vector2(0, -110)]
	for i in range(5):
		var q: Vector2 = ties[i]
		var hook := Vector2(q.x * 0.8 + 40.0 * sin(i * 2.0), -1000)
		draw_line(q, hook, Color(INK, 0.9), 6.0)
		draw_line(q, hook, Color("b8323a"), 2.6, true)
	for i in range(4):
		part("strip", top + Vector2(-120 + 80 * i, 190).rotated(sway), sway * 1.8 + 0.12 * sin(t * 1.7 - i), Vector2(0.9, 0.86), FAR)
	var lift_l := clampf((hands[0].y + 190.0) * 0.0016, -0.7, 0.3)
	var lift_r := clampf((hands[1].y + 190.0) * 0.0016, -0.7, 0.3)
	part("flap", top + Vector2(-90, 10), -lift_l + 0.12 * sin(t * 1.4) + sway, Vector2(-1, 1))
	part("flap", top + Vector2(90, 10), lift_r - 0.12 * sin(t * 1.4) + sway, Vector2.ONE)
	part("sheet", top, sway, Vector2(1.0 + 0.02 * sin(t * 2.2), 0.98))
	for i in range(2):
		var h := hands[i]
		var a := top + Vector2(-190.0 if i == 0 else 190.0, 60).rotated(sway)
		var slack := (a + h) * 0.5 + Vector2(0, maxf(0.0, 180.0 - a.distance_to(h) * 0.5) * 0.5)
		draw_polyline(PackedVector2Array([a, slack, h]), INK, 12.0)
		draw_polyline(PackedVector2Array([a, slack, h]), Color("b8323a"), 5.0, true)
		part("claw", h, (h - a).angle() if a.distance_to(h) > 30.0 else PI * 0.5, Vector2(1.15, 1.15))
	for q: Vector2 in [Vector2(-150, 0), Vector2(150, 0), Vector2(-60, 200), Vector2(70, 150)]:
		part("pin", top + q.rotated(sway) + Vector2(0, 26), 0.2 * sin(q.x))
	var turn := sway * -1.4 + 0.12 * sin(t * 1.4 + 0.6) + c_("mask")
	part("mask", top + Vector2(0, -30), turn)
	for x: float in [-34.0, 34.0]:
		var q := top + Vector2(0, -30) + Vector2(x, -12).rotated(turn)
		halo(q, 40.0 * w, e, 1.4)
		draw_circle(q, 4.0 + 4.0 * w, e)


## The Dead Letter swims: the wave starts at the jaws and reaches the string a second later.
func _r_postal() -> void:
	var amp := maxf(0.1, 1.0 + c_("amp"))
	var coil := clampf(c_("coil"), 0.0, 1.0)
	var head := Vector2(150 + c_("hx"), -300 + sin(t * 2.2) * 26.0 * amp + c_("hy"))
	var pts: Array[Vector2] = []
	for i in range(10):
		var k := i / 9.0
		var free := Vector2(head.x - 30 * signf(i) - 58.0 * i - c_("hx") * k + drag * 40.0 * k, lerpf(-230.0, head.y, (1.0 - k) * (1.0 - k)) + sin(t * 2.2 - i * 0.72) * (34.0 + 70.0 * k) * amp * minf(i, 1))
		var a := -0.4 + i * 0.95 + t * 1.5   # rolled up like post in a pigeonhole
		pts.append(free.lerp(Vector2(0, -230) + Vector2.from_angle(a) * (150.0 - 11.0 * i), coil))
	part("tail", pts[9], (pts[8] - pts[9]).angle() + 0.2 * sin(t * 2.2 - 7.0), Vector2(1.1, 1.1))
	for i in range(9, 0, -1):
		var a := (pts[i - 1] - pts[i]).angle()
		if i == 2 or i == 5:
			for far in range(2):
				part("fin", pts[i], a - 1.9 - 0.35 * sin(t * 4.4 - i) - c_("fins") + far * 0.5, Vector2.ONE * (1.05 if i == 2 else 0.75), FAR if far == 1 else Color.WHITE)
		part("seg" if i % 2 == 1 else "seg2", pts[i], a if coil > 0.4 else a * 0.8, Vector2.ONE * (1.05 - 0.06 * i))
	var turn := 0.1 * sin(t * 2.2 + 0.6) + look.y * 0.15 + c_("rot") + coil * ((pts[0] - pts[1]).angle())
	halo(pts[0] + Vector2(95, -34).rotated(turn), 80.0 * w, e, 1.2)
	part("head", pts[0], turn, Vector2.ONE * (1.05 + 0.12 * s))


## The White Silence is not walking; the ice moves under it. Its hands do what the face will not.
func _r_glacier() -> void:
	var b := sin(t * 0.9) * 5.0 + c_("hop")
	var tilt := 0.012 * sin(t * 0.7) + c_("face")
	for i in range(7):
		var a := -1.05 + i * 0.35
		var root := Vector2(sin(a) * 200, -262 - cos(a) * 175 + b).rotated(tilt)
		part("crown", root, a * 0.9 + 0.01 * sin(t + i) + tilt, Vector2(0.62, maxf(0.1, 0.5 + 0.28 * cos(a * 1.6) + 0.3 * c_("crown") * (0.5 + 0.5 * (i % 2)))), FAR if i % 2 == 0 else Color.WHITE)
	part("hand", Vector2(-310 + c_("fx"), 40 + minf(c_("fy"), 0.0)), -0.3 + 0.04 * sin(t * 0.9) + c_("fa"), Vector2(-0.72, 0.72 * _above(c_("fy"))), FAR if c_("fy") > -30.0 and c_("fx") < 40.0 else Color.WHITE)
	part("face", Vector2(0, 10 + b), tilt)
	var lid := clampf(0.12 + w * 0.5 + c_("lid") + rage * 0.5, 0.0, 1.0) * (0.0 if daze > 0.0 else 1.0)
	for x: float in [-84.0, 86.0]:
		part("lid", Vector2(x, -176 + b).rotated(tilt), 0.0, Vector2(1.5, 0.35 + lid), Color(1, 1, 1, lid))
	smear(Vector2(150, -60), 400.0, -1.5, 0.15, 120.0, ["waves", "boulders"])
	part("hand", Vector2(345 + c_("hx"), 40 + minf(c_("hy"), 0.0)), 0.22 + 0.03 * sin(t * 0.9 - 1.0) + c_("ha"), Vector2(0.86, 0.86 * _above(c_("hy"))))
	part("drift", Vector2(0, -40), 0.0, Vector2(1.08, 0.9))


## How much of a hand still stands out of the snow once it is pushed [param down] into it.
func _above(down: float) -> float:
	return clampf(1.0 - down / 130.0, 0.12, 1.0)


## The Last Highlight hangs from its own legs; they step in two sets of four, the body only follows.
func _r_highlighter() -> void:
	var o := Vector2(-20 + c_("x"), -262 + sin(t * 1.7) * 12.0 + c_("hop"))
	var tip := Vector2.ZERO
	for far in range(2):
		for i in range(4):
			var home: float = [-350.0, -190.0, 170.0, 330.0][i] + (36.0 if far == 0 else 0.0)
			var f := foot(home, 0.5 * ((i + far) % 2) + 0.06 * i, 150.0, 90.0)
			if i == 3:
				f += Vector2(c_("front") * 0.3, -absf(c_("front")))
			var hip := o + Vector2(-46 + 30 * i, -20)
			var k := knee(hip, f, 260.0, 420.0, 1.0 if i < 2 else -1.0)
			var tint := FAR if far == 0 else Color.WHITE
			bone("tibia", k, f, 384.0, tint)
			bone("femur", hip, k, 312.0, tint)
		if far == 0:   # the tail arches over it, a lit pen for a sting
			var p := o + Vector2(-90, -20)
			var turn := -2.3 + c_("tail") + c_("whirl") * 0.5 * sin(t * 7.0)
			for i in range(4):
				var q := p + Vector2.from_angle(turn) * 105.0
				bone("femur", p, q, 312.0, Color.WHITE, 1.0 - 0.1 * i)
				p = q
				turn += 0.55 + 0.05 * sin(t * 1.7 - i * 0.6) + c_("bend") + c_("whirl") * 0.25 * sin(t * 7.0 - i)
			turn += -0.1 + c_("pen")
			tip = p + Vector2.from_angle(turn) * 215.0
			part("pen", p, turn)
	halo(tip, 60.0 + 80.0 * w, e, 1.0 + w)
	if s > 0.3:
		smear(o + Vector2(0, -160), 460.0, -2.0, 0.1, 60.0, ["slashes", "bars"])
	part("body", o, 0.05 * sin(t * 1.7) + drag * 0.05 + 0.1 * s - 0.08 * w, Vector2.ONE * (1.0 + 0.02 * sin(t * 3.4)))
	part("head", o + Vector2(88, 24), 0.12 * sin(t * 1.7 - 0.8) + look.y * 0.25 + c_("head"))


## The Circle's End walks as compasses do: one leg holds, the other swings the sky over it.
func _r_observatory() -> void:
	var a := foot(-170.0, 0.0, 240.0, 60.0) + Vector2(c_("ax"), 0)
	var b := foot(170.0, 0.5, 240.0, 60.0) + Vector2(c_("bx"), c_("by"))
	var hinge := Vector2(a.x * 0.25 + minf(b.x, 300.0) * 0.25 + c_("hx"), -585 + c_("hy") + sin(t * 1.4) * 6.0 + minf(absf(a.x - b.x), 420.0) * 0.1)
	if hinge.distance_to(b) > 620.0 and c_("by") < -40.0:   # a lifted leg keeps its length
		b = hinge + (b - hinge).normalized() * 620.0
	_spin += c_("orb") * 0.016
	for i in range(2):
		_orbit(hinge, i, 0.24 + 0.2 * i, true)
	bone("needle", hinge, a, 590.0, FAR.lightened(0.3))
	if s > 0.25:
		draw_line(hinge, b, Color(l, 0.4 * s), 90.0 * s)
	bone("pencil", hinge, b, 590.0)
	part("head", hinge + Vector2(0, 6), (a.x + b.x) * -0.0005 + 0.03 * sin(t * 1.4), Vector2(0.86, 0.86))
	if daze <= 0.0:
		halo(hinge + look * 22.0, 130.0 * w, e, 1.2)
		part("sun", hinge + look * 22.0, 0.0, Vector2.ONE * (0.8 + 0.5 * w + 0.06 * sin(t * 6.0)))
	for i in range(2):
		_orbit(hinge, i, 0.24 + 0.2 * i, false)


func _orbit(o: Vector2, i: int, sq: float, behind: bool) -> void:
	var tilt := (0.35 if i == 0 else -0.5) + 0.08 * sin(t * 0.8 + i) + drag * 0.12 + _spin * 0.2
	var r := 0.72 + 0.2 * i + c_("size")
	if behind:
		part("ring", o, tilt, Vector2(r, sq + c_("size") * 0.6))
	var a := (t * 1.2 + _spin) * (1.0 if i == 0 else -0.8) + i * 2.0
	if (sin(a) < 0.0) == behind:
		part("planet", o + Vector2(cos(a) * 209.0 * r, sin(a) * 209.0 * (sq + c_("size") * 0.6)).rotated(tilt), a, Vector2.ONE * (0.8 + 0.25 * sin(a)))


## The Severer stands folded like a mantis; the two blades only ever meet in front of it.
func _r_scissors() -> void:
	var o := Vector2(-50 + c_("x"), -205 + sin(t * 2.0) * 7.0 + c_("hop"))
	for i in range(4):
		var far := i % 2 == 0
		var f := foot([-250.0, -190.0, 70.0, 120.0][i], 0.5 * float(far) + 0.25 * float(i >> 1), 120.0, 44.0)
		var hip := o + Vector2(-24 + 14 * i, 10)
		var k := knee(hip, f, 150.0, 235.0, 1.0 if i < 2 else -1.0)
		bone("leg", hip, k, 198.0, FAR if far else Color.WHITE)
		bone("leg", k, f, 198.0, FAR if far else Color.WHITE)
	part("abdomen", o, 0.08 * sin(t * 2.0 - 0.9) + drag * -0.18 - c_("lean") * 0.6)
	var tilt := 0.16 + 0.03 * sin(t * 2.0) + c_("lean")
	var top := o + Vector2(4, -210).rotated(tilt)
	_shear(top + Vector2(-6, 26), c_("fu"), c_("fa"), 0.0, FAR)
	part("thorax", o, tilt)
	part("head", top + Vector2(8, -10), 0.1 * sin(t * 2.0 - 0.5) + 0.12 * sin(floorf(t * 0.8) * 2.1) + look.y * 0.2 - c_("lean") * 0.4)
	_shear(top + Vector2(4, 34), c_("nu"), c_("na"), 1.0, Color.WHITE)


func _shear(sh: Vector2, up: float, turn: float, near: float, tint: Color) -> void:
	up += -0.42 + 0.07 * sin(t * 2.0 - near)
	turn += 2.15 - 0.3 * near + 0.05 * sin(t * 2.0 - 0.6)
	var pin := sh + Vector2.from_angle(up) * 176.0
	part("ring", sh, up, Vector2(0.8, 0.8), tint)
	if near > 0.5:
		smear(pin, 340.0, turn - 1.5, turn, 110.0, ["slashes", "swoop", "boomerang", "blink", "sweep"])
	part("blade", pin, turn, Vector2(0.96, 0.96 if near > 0.5 else -0.96), tint)


## The Iron Typist does not chase: the carriage runs, the bell rings, and the fan of type comes down.
func _r_typewriter() -> void:
	var tilt := c_("tilt")
	var b := sin(t * 1.6) * 4.0 + c_("hop")
	for x: float in [-250.0, -110.0, 110.0, 250.0]:
		var f := foot(x, 0.5 * float(absf(x) > 200.0), 60.0, 20.0)
		limb([[x * 0.92, -70 + b + x * tilt], [f.x + signf(x) * 14, -34 + f.y], [f.x, f.y - 6]], 34, 22, d.lightened(0.25))
	base = Transform2D(tilt, Vector2(0, -34 + b))
	draw_set_transform_matrix(base)
	var root := Vector2(0, -196)
	var spread := 0.62 + 0.03 * sin(t * 1.6) + c_("fan")
	for i in range(13):
		var k := (i - 6) / 6.0
		var a := -PI * 0.5 + k * 1.45 * spread
		var out := 0.9 + 0.1 * cos(k * 1.4) + 0.05 * sin(t * 3.0 - i * 0.7)
		if i % 3 == 1:
			a = lerpf(a, 0.25 - 0.04 * i, clampf(c_("fwd"), 0.0, 1.0))
			out += 0.15 * c_("fwd")
		part("hammer", root, a, Vector2(out, 1.0), FAR.lerp(Color.WHITE, 0.5 + 0.5 * float(i % 2)))
	var cx := 90.0 * (1.0 - 2.0 * fposmod(t * 0.35, 1.0)) * (1.0 - maxf(w, s)) + c_("cx")
	part("paper", Vector2(cx, -366), 0.02 * sin(t * 2.0) + drag * 0.08, Vector2(0.85, 0.9 + c_("paper")))
	part("carriage", Vector2(cx, -342), 0.0, Vector2(0.9, 0.9))
	if c_("bell") > 0.1:
		halo(Vector2(cx + 280, -350), 60.0 + 50.0 * s, GOLD_, c_("bell") * (1.0 + sin(t * 30.0)))
	part("chassis", Vector2.ZERO)
	for x: float in [-1.0, 1.0]:
		halo(Vector2(x * 150, -258), 90.0 * w, e, 1.2)
		part("eye", Vector2(x * 150, -258), t * (0.8 + 3.0 * c_("keys")) * x, Vector2.ONE * 0.92)
	for row in range(3):
		for i in range(9 + row):
			var dn := 9.0 if sin(t * 13.0 + i * 5.1 + row * 2.3) > 0.9 - 1.1 * maxf(c_("keys"), 0.5 * w) else 0.0
			part("key", Vector2((i - (8 + row) * 0.5) * 46.0, -122 + row * 38.0 + dn), 0.0, Vector2(0.86, 0.86))


const GOLD_ := Color(1.0, 0.8, 0.35)
