class_name BossBody
extends Node2D
## The bodies of the region bosses, drawn live so every part moves on its own: they breathe, follow
## the hero with their eyes, raise what they are about to strike with, and tear open as they weaken.
## The origin is the ground under the boss, up is negative y, and he faces right.
## Pose: wind 0..1 (gathering a blow), strike 1..0 (letting it go), rage 0..1 (how hurt he is).

const INK := Color(0.03, 0.02, 0.055)
const PALE := Color(1.0, 0.96, 0.86)

var id := "archive"
var spec: Dictionary = {}
var wind := 0.0
var strike := 0.0
var rage := 0.0
var moving := 0.0
var flash := 0.0
var daze := 0.0
var look := Vector2.RIGHT     ## towards the hero, in his own facing space
var t := 0.0
var c := Color.GRAY
var d := Color.BLACK
var l := Color.WHITE
var e := Color.RED
var _eyes: Array[Vector2] = []


func setup(region: String, p_spec: Dictionary) -> void:
	id = region
	spec = p_spec
	c = Color(String(spec["c"]))
	d = Color(String(spec["d"]))
	l = Color(String(spec["l"]))
	e = Color(String(spec["e"]))
	InkMaterial.apply(self)


func _process(delta: float) -> void:
	t += delta
	flash = maxf(0.0, flash - delta)
	strike = maxf(0.0, strike - delta * 3.2)
	queue_redraw()


func _draw() -> void:
	if spec.is_empty():
		return
	_eyes.clear()
	call("_b_" + id)
	if rage > 0.3:   # the wound: light through the torn ink
		var h := float(spec.get("tall", 360.0))
		for i in range(int(rage * 5.0)):
			var p := Vector2(sin(i * 2.4 + 1.0) * h * 0.16, -h * (0.28 + 0.13 * i))
			var crack := PackedVector2Array([p + Vector2(-26, -16), p + Vector2(-6, 2), p + Vector2(4, -10), p + Vector2(28, 14)])
			draw_polyline(crack, INK, 11.0)
			draw_polyline(crack, Color(e.lightened(0.35), 0.7 + 0.3 * sin(t * 7.0 + i)), 4.0, true)


# --- tools ---------------------------------------------------------------------------------------

func _tone(col: Color) -> Color:
	return col.lerp(Color(1.6, 1.5, 1.4), 0.75) if flash > 0.0 else col


## A solid part: thick ink edge, lit from above, sinking to shadow below, a thin rim of light.
func pl(a: Array, col: Color, o := 7.0, rim := true) -> void:
	var pts := PackedVector2Array()
	for q: Array in a:
		pts.append(Vector2(float(q[0]), float(q[1])))
	poly(pts, col, o, rim)


func poly(pts: PackedVector2Array, col: Color, o := 7.0, rim := true) -> void:
	var ring := pts.duplicate()
	ring.append(pts[0])
	draw_polyline(ring, INK, o * 2.0)
	for q in pts:
		draw_circle(q, o, INK)
	var top := INF
	var bottom := -INF
	for q in pts:
		top = minf(top, q.y)
		bottom = maxf(bottom, q.y)
	var base := _tone(col)
	var cols := PackedColorArray()
	for q in pts:
		var k := (q.y - top) / maxf(bottom - top, 1.0)
		cols.append(base.lightened(0.16 * (1.0 - k)).lerp(_tone(d), 0.62 * k * k))
	if Geometry2D.triangulate_polygon(pts).is_empty():
		return
	draw_polygon(pts, cols)
	if rim and pts.size() > 2:
		for i in range(pts.size()):   # only the edges that look up and to the left catch light
			var q0 := pts[i]
			var q1 := pts[(i + 1) % pts.size()]
			var n := (q1 - q0).orthogonal().normalized()
			if n.dot(Vector2(-0.5, -0.85)) > 0.35 or (-n).dot(Vector2(-0.5, -0.85)) > 0.35:
				if minf(q0.y, q1.y) < top + (bottom - top) * 0.55:
					draw_line(q0, q1, Color(_tone(l), 0.55), 2.5, true)


func el(x: float, y: float, rx: float, ry: float, col: Color, rot := 0.0, o := 7.0) -> void:
	var pts := PackedVector2Array()
	for i in range(22):
		pts.append(Vector2(x, y) + Vector2(cos(i * TAU / 22.0) * rx, sin(i * TAU / 22.0) * ry).rotated(rot))
	poly(pts, col, o)


## A jointed limb through the points [x, y], from thickness w0 to w1.
func limb(a: Array, w0: float, w1: float, col: Color) -> void:
	var pts: Array[Vector2] = []
	for q: Array in a:
		pts.append(Vector2(float(q[0]), float(q[1])))
	var n := pts.size()
	for pass_i in range(3):
		for i in range(n - 1):
			var wa := lerpf(w0, w1, float(i) / float(n - 1))
			var wb := lerpf(w0, w1, float(i + 1) / float(n - 1))
			var dirn := (pts[i + 1] - pts[i]).orthogonal().normalized()
			var g := 7.0 if pass_i == 0 else 0.0
			var tint := INK if pass_i == 0 else _tone(col)
			if pass_i < 2:
				draw_colored_polygon(PackedVector2Array([pts[i] + dirn * (wa * 0.5 + g), pts[i + 1] + dirn * (wb * 0.5 + g), pts[i + 1] - dirn * (wb * 0.5 + g), pts[i] - dirn * (wa * 0.5 + g)]), tint)
				draw_circle(pts[i], wa * 0.5 + g, tint)
				draw_circle(pts[i + 1], wb * 0.5 + g, tint)
			else:
				var up := dirn if dirn.y < 0.0 else -dirn
				draw_line(pts[i] + up * wa * 0.3, pts[i + 1] + up * wb * 0.3, Color(_tone(l), 0.45), 3.0, true)


## A robe from the shoulders down to a torn hem that moves with him.
func robe(y0: float, w0: float, y1: float, w1: float, col: Color, teeth := 7, lean := 0.0) -> void:
	var pts := PackedVector2Array([Vector2(-w0 + lean, y0), Vector2(-w0 * 0.4 + lean, y0 - 14.0), Vector2(w0 * 0.4 + lean, y0 - 14.0), Vector2(w0 + lean, y0)])
	pts.append(Vector2(lerpf(w0, w1, 0.55) + lean * 0.5 + sin(t * 1.9) * 5.0, lerpf(y0, y1, 0.5)))
	for i in range(teeth * 2 + 1):
		var k := 1.0 - float(i) / float(teeth * 2)
		var x := lerpf(-w1, w1, k) + sin(t * 2.3 + i * 0.8) * 7.0
		pts.append(Vector2(x, y1 - (0.0 if i % 2 == 0 else 30.0 + 12.0 * sin(i * 3.7)) + sin(t * 2.0 + i) * 3.0))
	pts.append(Vector2(-lerpf(w0, w1, 0.55) + lean * 0.5 + sin(t * 1.9 + 1.0) * 5.0, lerpf(y0, y1, 0.5)))
	poly(pts, col)
	for i in range(3):   # folds
		var x := lerpf(-w1, w1, 0.25 + i * 0.25)
		draw_polyline(PackedVector2Array([Vector2(x * 0.35 + lean, y0 + 30.0), Vector2(x * 0.75 + lean * 0.5, lerpf(y0, y1, 0.55)), Vector2(x + sin(t * 2.0 + i) * 6.0, y1 - 34.0)]), Color(INK, 0.55), 5.0, true)


## A burning eye that follows the hero; it flares while he gathers a blow.
func eye(x: float, y: float, r: float) -> void:
	var p := Vector2(x, y)
	var k := 1.0 + 0.45 * wind + 0.12 * sin(t * 5.0)
	draw_circle(p, r * 1.7, INK)
	if daze > 0.0:
		draw_line(p - Vector2(r, 0), p + Vector2(r, 4), Color(e, 0.6), 4.0, true)
		return
	draw_circle(p, r * 2.4 * k, Color(e, 0.12))
	draw_circle(p, r * k, e)
	draw_circle(p + look * r * 0.35, r * 0.5, PALE)
	_eyes.append(p)


func gl(g: String, x: float, y: float, size: float, rot: float, col: Color, hot := 0.0) -> void:
	BossGlyph.draw(self, g, Vector2(x, y), size, rot, _tone(col), hot)


func line(a: Array, col: Color, w: float) -> void:
	var pts := PackedVector2Array()
	for q: Array in a:
		pts.append(Vector2(float(q[0]), float(q[1])))
	draw_polyline(pts, col, w, true)


## Fingers or claws of a hand at (x, y) opening with [param open].
func claw(x: float, y: float, size: float, rot: float, open: float, col: Color, n := 4) -> void:
	for i in range(n):
		var a := rot + (float(i) - (n - 1) * 0.5) * (0.28 + 0.3 * open)
		var p := Vector2(x, y)
		var k := p + Vector2.from_angle(a) * size * 0.55
		var tip := k + Vector2.from_angle(a + 0.5 * (1.0 - open)) * size * 0.6
		limb([[p.x, p.y], [k.x, k.y], [tip.x, tip.y]], size * 0.24, size * 0.05, col)


# --- the bodies ------------------------------------------------------------------------------------

## Keeper of the Index: a card cabinet that learned to walk; its drawers are its mouths.
func _b_archive() -> void:
	var b := sin(t * 2.0) * 5.0
	for i in range(4):
		var x := -105.0 + i * 70.0
		var ph := t * 7.0 * moving + i * 1.7
		limb([[x, -90 + b], [x * 1.45, -52 - maxf(0, sin(ph)) * 22.0], [x * 1.25 + cos(ph) * 14.0 * moving, 0]], 26, 10, d.lightened(0.12))
	pl([[-132, -345 + b], [132, -345 + b], [142, -86 + b], [-142, -86 + b]], c, 8)
	pl([[-152, -372 + b], [0, -408 + b], [152, -372 + b], [140, -340 + b], [-140, -340 + b]], c.lightened(0.12), 7)
	for row in range(4):
		for col in range(3):
			var x := -88.0 + col * 88.0
			var y := -306.0 + row * 56.0 + b
			var out := maxf(0.0, sin(t * 2.4 + row * 1.9 + col * 2.7)) * 10.0 + (34.0 * wind if (row + col) % 2 == 0 else 0.0) + 40.0 * strike
			pl([[x - 38, y - 22], [x + 38, y - 22], [x + 38 + out * 0.3, y + 20 + out * 0.4], [x - 38 + out * 0.3, y + 20 + out * 0.4]], d.lightened(0.18), 4)
			if out > 14.0:
				gl("card", x + 4, y - 18 - out * 0.3, 24, -0.2, l)
			draw_circle(Vector2(x + out * 0.3, y + 4 + out * 0.4), 6, Color("c89a4a"))
	eye(-44, -372 + b, 10)
	eye(44, -372 + b, 10)
	limb([[138, -270 + b], [196, -220 - 120 * wind], [236 + 40 * strike, -150 - 190 * wind + 120 * strike]], 28, 16, d.lightened(0.16))
	gl("card", 246 + 40 * strike, -160 - 190 * wind + 120 * strike, 42, -0.6 + strike, l, wind)
	limb([[-138, -270 + b], [-190, -190], [-176, -110 + b]], 28, 16, d.lightened(0.16))


## The Mother Press: iron frame, a platen for a jaw, one great screw for a spine.
func _b_press() -> void:
	var bite := 62.0 * wind - 40.0 * strike
	pl([[-190, 0], [-150, -70], [150, -70], [190, 0]], d.lightened(0.14), 8)
	for s: float in [-1.0, 1.0]:
		pl([[s * 170, -60], [s * 128, -60], [s * 122, -372], [s * 176, -372]], c, 7)
		el(s * 150, -380, 40, 40, c.lightened(0.1), t * 0.8 * s)
		gl("gear", s * 150, -380, 38, t * (0.9 + 2.0 * wind) * s, l.darkened(0.25))
	pl([[-150, -120], [150, -120], [158, -72], [-158, -72]], l.darkened(0.45), 6)
	limb([[0, -430], [0, -212 - bite]], 46, 46, d.lightened(0.3))
	for i in range(8):
		var y := -428.0 + fposmod(i * 28.0 + t * 34.0 * (wind + 0.15), 210.0)
		line([[-24, y], [24, y - 12]], INK, 5)
	pl([[-126, -224 - bite], [126, -224 - bite], [138, -166 - bite], [-138, -166 - bite]], c.lightened(0.16), 8)
	for i in range(6):
		pl([[-120 + i * 42, -164 - bite], [-90 + i * 42, -164 - bite], [-96 + i * 42, -138 - bite], [-114 + i * 42, -138 - bite]], l.darkened(0.2), 4)
	pl([[-92, -436], [92, -436], [120, -392], [-120, -392]], c.lightened(0.05), 7)
	eye(-58, -196 - bite, 13)
	eye(58, -196 - bite, 13)
	for i in range(3):   # the furnace breathing in its belly
		draw_circle(Vector2(-60 + i * 60, -36), 13 + 3 * sin(t * 6 + i), Color(e, 0.7 + 0.3 * wind))


## The Erasing Gardener: a tall gown of leaves, a flower that hides her face, shears of eraser rubber.
func _b_garden() -> void:
	var sw := sin(t * 1.6) * 8.0
	for i in range(5):
		var x := -120.0 + i * 60.0
		limb([[x * 0.4, -60], [x, -24 - 8 * sin(t * 3 + i)], [x * 1.5, 0]], 18, 5, d.lightened(0.16))
	robe(-300, 52, -20, 128, c, 8, sw * 0.5)
	for i in range(7):
		gl("thorn", -74 + (i % 3) * 66 + sw * 0.3, -238 + int(i / 3.0) * 74, 22, -0.8 + i, l.darkened(0.3))
	limb([[44 + sw * 0.5, -286], [126, -262 - 80 * wind], [176 + 60 * strike, -196 - 210 * wind + 180 * strike]], 24, 12, c.darkened(0.15))
	var sp := Vector2(188 + 60 * strike, -204 - 210 * wind + 180 * strike)
	var op := 0.18 + 0.5 * wind
	for s: float in [-1.0, 1.0]:
		var a := -0.35 + op * s - 0.6 * wind + 1.1 * strike
		var tip := sp + Vector2.from_angle(a) * 176.0
		var nn := Vector2.from_angle(a).orthogonal() * 17.0
		poly(PackedVector2Array([sp - nn, sp + nn, tip]), l, 6)
		draw_arc(sp - Vector2.from_angle(a) * 40.0, 22, 0, TAU, 18, INK, 15)
		draw_arc(sp - Vector2.from_angle(a) * 40.0, 22, 0, TAU, 18, Color("e08aa0"), 7)
	limb([[-44 + sw * 0.5, -286], [-120, -214], [-96, -140 + sw]], 22, 8, c.darkened(0.15))
	var hd := Vector2(sw, -364)
	for ring in range(2):
		for i in range(9):
			var a := i * TAU / 9.0 + ring * 0.35 + sin(t * 1.2) * 0.08
			var rr := (74.0 if ring == 0 else 48.0) * (1.0 + 0.22 * wind)
			var q := hd + Vector2.from_angle(a) * rr
			el(q.x, q.y, 34 - ring * 8, 18 - ring * 3, (Color("e8a0b8") if ring == 0 else Color("fbe0e6")), a, 5)
	el(hd.x, hd.y, 32, 32, d, 0, 5)
	eye(hd.x - 11, hd.y - 2, 7)
	eye(hd.x + 13, hd.y - 2, 7)


## One of the Twin Wardens: an armoured comma with a halberd; his brother stands on the ceiling.
func _b_tower() -> void:
	var b := sin(t * 2.2) * 5.0
	for s: float in [-1.0, 1.0]:
		var ph := sin(t * 8.0 + s) * 18.0 * moving
		limb([[s * 34, -120 + b], [s * 46 + ph, -62], [s * 40 + ph * 1.5, -6]], 34, 26, d.lightened(0.25))
	var tail := PackedVector2Array([Vector2(-56, -322 + b), Vector2(6, -352 + b), Vector2(74, -318 + b), Vector2(92, -238 + b), Vector2(70, -166 + b), Vector2(16, -104 + b), Vector2(-88 - 10 * sin(t * 2.0), -44 + b),
		Vector2(-156 - 18 * sin(t * 2.0), -52), Vector2(-86, -96 + b), Vector2(-34, -160 + b), Vector2(-66, -230 + b)])
	poly(tail, c, 8)
	for i in range(4):
		line([[-52 + i * 5, -290 + i * 42 + b], [20, -270 + i * 42 + b], [84 - i * 8, -290 + i * 42 + b]], Color(INK, 0.7), 5)
	pl([[-52, -330 + b], [0, -420 + b], [58, -334 + b], [70, -286 + b], [6, -262 + b], [-58, -288 + b]], l.darkened(0.12), 8)
	pl([[-26, -318 + b], [62, -324 + b], [60, -298 + b], [-22, -294 + b]], INK, 2, false)
	eye(24, -308 + b, 9)
	gl("feather", -30, -412 + b, 56, -2.2 + 0.1 * sin(t * 3), Color("8aa0c8"))
	var hx := 128.0 + 90.0 * strike
	var hy := -210.0 - 130.0 * wind + 90.0 * strike
	limb([[66, -276 + b], [108, -232 - 70 * wind], [hx, hy]], 32, 22, l.darkened(0.25))
	var a := -1.3 - 0.7 * wind + 1.5 * strike
	var u := Vector2.from_angle(a)
	var p := Vector2(hx, hy)
	limb([[p.x - u.x * 130, p.y - u.y * 130], [p.x + u.x * 170, p.y + u.y * 170]], 13, 13, d.lightened(0.3))
	gl("nib", p.x + u.x * 206, p.y + u.y * 206, 62, a, l, wind)


## The Seamstress of Spines: a book sewn to eight needles, always threading the next stitch.
func _b_bindery() -> void:
	var b := sin(t * 2.4) * 7.0 - 20.0 * wind
	for i in range(8):
		var s := -1.0 if i < 4 else 1.0
		var k := float(i % 4)
		var ph := t * 9.0 * maxf(moving, 0.12) + i * 0.9
		var fx := s * (96.0 + k * 58.0) + cos(ph) * 12.0
		var lift := maxf(0.0, sin(ph)) * 24.0 * maxf(moving, 0.2) + (190.0 * wind - 60.0 * strike if k == 0.0 else 0.0)
		limb([[s * 58, -190 + b], [s * (100 + k * 44), -302 + k * 34 + b], [fx, -lift]], 15, 4, l.darkened(0.25))
	pl([[-104, -290 + b], [92, -302 + b], [104, -128 + b], [-92, -112 + b]], c, 8)
	pl([[-110, -292 + b], [-82, -300 + b], [-68, -110 + b], [-98, -106 + b]], d.lightened(0.18), 6)
	for i in range(5):
		var y := -272.0 + i * 34.0 + b
		line([[-88, y], [-58, y + 6], [-86, y + 14]], Color("ffe6c0"), 4)
	el(58, -316 + b, 52, 46, d.lightened(0.1), 0.2)
	for i in range(5):
		eye(34 + i * 13, -326 + b + absf(i - 2) * 9, 5.5)
	for s: float in [0.0, 1.0]:
		limb([[92, -296 + s * 14 + b], [122 + 24 * strike, -286 + s * 30 + b], [104 + 34 * strike, -262 + s * 30 + b]], 10, 3, l)
	line([[-90, -200 + b], [-160, -330 + b + 10 * sin(t * 2)], [-60, -520]], Color("e0304a"), 4)
	for i in range(3):
		gl("needle", -20 + i * 40, -212 + b + i * 9, 30, 0.9, l)


## The Burner of Names: a candelabrum wearing a cloak of ash, a fire for a head.
func _b_ash() -> void:
	robe(-268, 60, -8, 138, c, 9)
	for i in range(6):
		draw_circle(Vector2(-90 + i * 36 + 8 * sin(t + i), -40 - 26 * absf(sin(i * 2.0))), 5, Color(e, 0.5 + 0.5 * sin(t * 5 + i * 2)))
	for s: float in [-1.0, 1.0]:
		var up := 90.0 * wind + 20.0 * sin(t * 1.7 + s)
		limb([[s * 50, -258], [s * 128, -232 - up * 0.5], [s * (166 + 40 * strike), -302 - up + 90 * strike]], 20, 12, Color("a0713a"))
		_flame(Vector2(s * (166 + 40 * strike), -318 - up + 90 * strike), 34 + 26 * wind)
	pl([[-38, -262], [38, -262], [54, -300], [-54, -300]], Color("a0713a"), 6)
	_flame(Vector2(0, -306), 92 + 34 * wind + 20 * strike)
	pl([[-30, -352], [30, -352], [24, -314], [0, -296], [-24, -314]], INK, 2, false)
	eye(-12, -334, 8)
	eye(14, -334, 8)


func _flame(p: Vector2, s: float) -> void:
	for k in range(3):
		var q := 1.0 - k * 0.3
		var col: Color = [e.darkened(0.25), Color("ff9a3a"), Color("fff0b0")][k]
		var pts := PackedVector2Array()
		for i in range(13):
			var a := PI + PI * float(i) / 12.0
			var up := sin(PI * float(i) / 12.0)
			var wob := sin(t * 11.0 + i * 1.7 + k) * 0.1 + (0.34 * absf(sin(i * 2.1 + t * 6.0)) if i % 2 == 0 else 0.0)
			pts.append(p + Vector2(cos(a) * s * 0.52 * q, -up * s * (1.05 + wob) * q + 6.0 - sin(PI * float(i) / 12.0) * 0.0))
		pts.append(p + Vector2(s * 0.3 * q, 14 * q))
		pts.append(p + Vector2(-s * 0.3 * q, 14 * q))
		if k == 0:
			draw_polyline(pts + PackedVector2Array([pts[0]]), INK, 10.0)
		if not Geometry2D.triangulate_polygon(pts).is_empty():
			draw_colored_polygon(pts, col)


## The Prism Scribe: a hollow robe of glass turning around one bright prism.
func _b_glass() -> void:
	var b := sin(t * 1.8) * 12.0
	for i in range(8):
		var a := t * 0.7 + i * TAU / 8.0
		var q := Vector2(cos(a) * (168 + 40 * wind), -210 + sin(a) * 60 + b)
		if sin(a) < 0.0:
			gl("shard", q.x, q.y, 34, a + PI * 0.5, c.darkened(0.2), 0.3)
	pl([[0, -86 + b], [66, -176 + b], [96, -280 + b], [40, -330 + b], [-40, -330 + b], [-96, -280 + b], [-66, -176 + b]], Color(c, 0.93), 7)
	pl([[0, -120 + b], [40, -196 + b], [52, -276 + b], [0, -300 + b]], l.lerp(c, 0.4), 2, false)
	pl([[0, -120 + b], [-40, -196 + b], [-52, -276 + b], [0, -300 + b]], d.lightened(0.25), 2, false)
	el(0, -238 + b, 27, 27, INK, 0, 3)
	eye(0, -238 + b, 17)
	pl([[-34, -338 + b], [0, -432 - 30 * wind + b], [34, -338 + b], [0, -318 + b]], l, 7)
	for s: float in [-1.0, 1.0]:
		var hy := -260.0 - 110.0 * wind + 70.0 * strike + b
		limb([[s * 88, -286 + b], [s * 138, -240 + b], [s * (170 + 34 * strike), hy]], 17, 9, c.lightened(0.2))
		gl("shard", s * (184 + 34 * strike), hy - 26, 46, -PI * 0.5 + s * 0.3, l, wind)
	for i in range(8):
		var a := t * 0.7 + i * TAU / 8.0
		if sin(a) >= 0.0:
			gl("shard", cos(a) * (168 + 40 * wind), -210 + sin(a) * 60 + b, 40, a + PI * 0.5, l, 0.4)


## The Asterisk: a footnote mark grown monstrous; six arms, one eye, always turning.
func _b_footnote() -> void:
	var o := Vector2(0, -170)
	var spin := t * (0.8 + 5.0 * wind + 9.0 * strike + 4.0 * moving)
	for i in range(6):
		var a := spin + i * TAU / 6.0
		var u := Vector2.from_angle(a)
		var n := u.orthogonal()
		poly(PackedVector2Array([o + n * 20, o + u * 104 + n * 38, o + u * 166, o + u * 104 - n * 38, o - n * 20]), c if i % 2 == 0 else c.darkened(0.18), 8)
		var m := o + u * 112
		draw_circle(m, 9, INK)
		draw_circle(m, 5, Color(e, 0.8))
	el(o.x, o.y, 58, 58, d.lightened(0.14))
	draw_arc(o, 44, 0, TAU, 32, Color(l, 0.6), 4.0, true)
	eye(o.x, o.y, 25)


## The Keymaster: a hill of dripping wax with keys for ribs and a lock for a heart.
func _b_seal() -> void:
	var b := sin(t * 1.5) * 6.0
	var pts := PackedVector2Array([Vector2(-150, 0), Vector2(-172, -120 + b), Vector2(-150, -250 + b), Vector2(-74, -330 + b), Vector2(74, -330 + b), Vector2(150, -250 + b), Vector2(172, -120 + b), Vector2(150, 0)])
	for i in range(9):
		pts.append(Vector2(120 - i * 30, -22 - 16 * absf(sin(i * 1.9 + t))))
	poly(pts, c, 9)
	for i in range(6):   # running wax
		var x := -128.0 + i * 50.0
		var ln := 40.0 + 34.0 * absf(sin(i * 2.3)) + 8.0 * sin(t + i)
		limb([[x, -250 + 40 * absf(x) / 128.0 + b], [x, -250 + 40 * absf(x) / 128.0 + ln + b]], 22, 15, c.lightened(0.14))
	el(0, -178 + b, 64, 70, Color("c8943c"), 0, 7)
	el(0, -194 + b, 19, 19, INK, 0, 1)
	pl([[-10, -190 + b], [10, -190 + b], [18, -136 + b], [-18, -136 + b]], INK, 1, false)
	draw_circle(Vector2(0, -194 + b), 9 + 7 * wind, Color(e, 0.8))
	for s: float in [-1.0, 1.0]:
		limb([[s * 150, -238 + b], [s * 212, -170 - 90 * wind], [s * (222 + 40 * strike), -72 - 220 * wind + 70 * strike]], 54, 42, c.lightened(0.05))
		gl("key", s * (238 + 40 * strike), -40 - 236 * wind + 70 * strike, 58, (PI * 0.5 if s > 0 else PI * 0.5) - s * 1.2 * wind, Color("e0b050"), wind)
	el(0, -352 + b, 62, 50, c.lightened(0.1))
	pl([[-54, -388 + b], [-34, -440 + b], [-12, -398 + b], [0, -452 + b], [14, -398 + b], [36, -440 + b], [56, -386 + b]], Color("e0b050"), 6)
	eye(-22, -350 + b, 10)
	eye(24, -350 + b, 10)


## The Storm Copyist: a great bird of loose pages whose feathers are quills.
func _b_wind() -> void:
	var fl := sin(t * (4.0 + 3.0 * moving)) * (1.0 - wind) - 1.1 * wind + 1.3 * strike
	for s: float in [-1.0, 1.0]:
		for i in range(7):
			var k := float(i) / 6.0
			var a := -PI * 0.5 + s * (0.55 + k * 1.25) + s * fl * 0.42
			var root := Vector2(s * (40 + k * 34), -240 + k * 18)
			var tip := root + Vector2.from_angle(a) * (250.0 - k * 90.0)
			gl("feather", (root.x + tip.x) * 0.5, (root.y + tip.y) * 0.5, 104 - k * 30, a, l if i % 2 == 0 else c)
	for i in range(5):
		gl("feather", -30 + i * 15, -96, 66, PI * 0.5 + (i - 2) * 0.22 + 0.08 * sin(t * 3), c.darkened(0.12))
	el(0, -210, 62, 88, c, 0.0, 8)
	for i in range(3):
		line([[-34, -244 + i * 34], [4, -232 + i * 34], [36, -248 + i * 34]], Color(INK, 0.5), 4)
	el(22, -316, 46, 42, l, 0.2, 7)
	pl([[54, -334], [134 + 20 * strike, -306 + 10 * wind], [52, -292]], Color("e0a83c"), 6)
	eye(34, -324, 10)
	for i in range(3):
		gl("feather", -16 - i * 14, -360 - i * 5, 40, -2.3 - i * 0.2 + 0.1 * sin(t * 4 + i), d.lightened(0.35))
	for s: float in [-1.0, 1.0]:
		limb([[s * 24, -126], [s * 34, -70]], 13, 9, Color("e0a83c"))
		claw(s * 34, -70, 44, PI * 0.5, 0.4 + 0.6 * wind, Color("e0a83c"), 3)


## The Leviathan of Drafts: a long whale of layered pages, whole paragraphs on its ribs.
func _b_sea() -> void:
	var seg: Array[Vector2] = []
	for i in range(9):
		seg.append(Vector2(120 - i * 62, -180 + sin(t * 2.4 - i * 0.62) * (12 + i * 5) - 40 * wind * (1.0 - i / 9.0)))
	for i in range(8, -1, -1):
		var r := 112.0 * (1.0 - pow(float(i) / 9.4, 1.5))
		el(seg[i].x, seg[i].y, r * 0.86, r, c.darkened(0.03 * i), 0.0, 8)
		if i in [2, 4, 6]:
			gl("tear", seg[i].x - 10, seg[i].y - r * 0.95, 40, -2.0 + 0.2 * sin(t * 3 + i), l.darkened(0.1))
		for k in range(3):
			line([[seg[i].x - r * 0.42, seg[i].y - r * 0.3 + k * r * 0.3], [seg[i].x + r * 0.4, seg[i].y - r * 0.34 + k * r * 0.3]], Color(INK, 0.32), 3)
	var tl := seg[8]
	gl("tear", tl.x - 52, tl.y - 26, 52, 2.6 + 0.3 * sin(t * 3), c.darkened(0.2))
	gl("tear", tl.x - 52, tl.y + 26, 52, -2.6 + 0.3 * sin(t * 3), c.darkened(0.2))
	var h := seg[0]
	var jaw := 26.0 + 74.0 * wind - 20.0 * strike
	pl([[h.x + 6, h.y - 96], [h.x + 150, h.y - 60], [h.x + 214, h.y - 10], [h.x + 60, h.y + 12]], c.lightened(0.1), 8)
	pl([[h.x + 10, h.y + 40], [h.x + 60, h.y + 26], [h.x + 190, h.y + 14 + jaw], [h.x + 110, h.y + 62 + jaw * 0.7], [h.x + 6, h.y + 92]], d.lightened(0.22), 8)
	for i in range(6):
		pl([[h.x + 74 + i * 22, h.y + 6], [h.x + 90 + i * 22, h.y + 4], [h.x + 82 + i * 22, h.y + 34]], PALE, 3)
	eye(h.x + 74, h.y - 46, 14)
	limb([[h.x - 30, h.y + 70], [h.x - 70, h.y + 130 + 16 * sin(t * 2.4)], [h.x - 130, h.y + 150]], 40, 10, c.darkened(0.1))


## The Hour Binder: a clock that carries its own face; the two hands are swords.
func _b_clock() -> void:
	var b := sin(t * 2.0) * 4.0
	for s: float in [-1.0, 1.0]:
		var ph := sin(t * 7.0 + s * 1.5) * 16.0 * moving
		limb([[s * 40, -106 + b], [s * 62 + ph, -56], [s * 54 + ph, 0]], 26, 18, d.lightened(0.3))
	robe(-160, 86, -44, 112, d.lightened(0.16), 6)
	var o := Vector2(0, -256 + b)
	gl("gear", o.x, o.y, 152, t * 0.35, c.darkened(0.25))
	el(o.x, o.y, 118, 118, l.lerp(c, 0.25), 0, 8)
	draw_arc(o, 104, 0, TAU, 48, Color(INK, 0.7), 4.0, true)
	for i in range(12):
		var u := Vector2.from_angle(i * TAU / 12.0)
		draw_line(o + u * 84, o + u * (100 if i % 3 else 74), INK, 9.0 if i % 3 == 0 else 5.0, true)
	var fast := t * (0.6 + 11.0 * wind)
	for k: Array in [[fast, 92.0, 11.0], [fast * 0.31 + 2.0, 62.0, 15.0]]:
		var u := Vector2.from_angle(float(k[0]))
		var n := u.orthogonal() * float(k[2])
		poly(PackedVector2Array([o - u * 16 - n * 0.6, o + u * float(k[1]) * 0.6 - n, o + u * float(k[1]), o + u * float(k[1]) * 0.6 + n, o - u * 16 + n * 0.6]), d.lightened(0.1), 3)
	eye(o.x, o.y, 20)
	for s: float in [-1.0, 1.0]:
		var hx: float = s * (178 + 60 * strike)
		var hy := -206.0 - 150.0 * wind + 130.0 * strike
		limb([[s * 116, -230 + b], [s * 168, -190 - 60 * wind], [hx, hy]], 22, 15, c.darkened(0.1))
		var a := (-PI * 0.5 + s * 0.5) - s * 0.5 * wind + s * 1.2 * strike
		gl("needle", hx + cos(a) * 92, hy + sin(a) * 92, 100, a, l, wind)
	pl([[-34, -376 + b], [-14, -410 + b], [14, -410 + b], [34, -376 + b]], c, 6)
	draw_arc(Vector2(0, -426 + b), 18, 0, TAU, 20, INK, 15)
	draw_arc(Vector2(0, -426 + b), 18, 0, TAU, 20, c.lightened(0.15), 7)


## The Torn Margin: the edge of the page itself, a white wound that walks on its own shreds.
func _b_edge() -> void:
	var pts := PackedVector2Array()
	for i in range(26):
		var a := i * TAU / 26.0
		var r := (156.0 if i % 2 == 0 else 116.0) + 22.0 * sin(i * 2.7) + 10.0 * sin(t * 3.0 + i)
		pts.append(Vector2(cos(a) * r * 0.92, -206 + sin(a) * r * 1.18))
	poly(pts, c, 8)
	for i in range(5):
		var x := -90.0 + i * 46.0
		limb([[x, -70], [x * 1.2 + 10 * sin(t * 5 * maxf(moving, 0.3) + i), -30], [x * 1.35, 0]], 24, 5, c.darkened(0.1))
	var op := 34.0 + 52.0 * wind + 20.0 * strike
	var mouth := PackedVector2Array()
	for i in range(19):
		var k := float(i) / 18.0
		mouth.append(Vector2(lerpf(-98, 104, k), -196 - sin(k * PI) * op - (20.0 if i % 2 else 0.0)))
	for i in range(19):
		var k := 1.0 - float(i) / 18.0
		mouth.append(Vector2(lerpf(-98, 104, k), -190 + sin(k * PI) * op + (20.0 if i % 2 else 0.0)))
	draw_polyline(mouth + PackedVector2Array([mouth[0]]), Color(d, 0.9), 9.0)
	if not Geometry2D.triangulate_polygon(mouth).is_empty():
		draw_colored_polygon(mouth, INK)
	draw_circle(Vector2(4, -192), 10 + 14 * wind, Color(e, 0.35))
	draw_circle(Vector2(4, -192), 5 + 8 * wind, e)
	eye(-46, -306, 11)
	eye(52, -314, 14)
	for s: float in [-1.0, 1.0]:
		limb([[s * 128, -232], [s * 196, -220 - 90 * wind], [s * (226 + 46 * strike), -130 - 200 * wind + 110 * strike]], 26, 12, c)
		claw(s * (226 + 46 * strike), -130 - 200 * wind + 110 * strike, 66, (0.9 if s > 0 else PI - 0.9) - s * 1.4 * wind, 0.3 + 0.7 * wind, c.darkened(0.08))


## The Writer's Hand: only a hand, large as a house, holding the pen that wrote everything.
func _b_desk() -> void:
	var b := sin(t * 1.6) * 8.0 - 60.0 * wind + 40.0 * strike
	robe(-420 + b * 0.4, 70, -262 + b, 92, d.lightened(0.14), 6, -60)
	pl([[-150, -300 + b], [40, -312 + b], [104, -230 + b], [84, -130 + b], [-60, -96 + b], [-150, -160 + b]], c, 9)
	for i in range(4):
		var y := -276.0 + i * 46.0 + b
		var curl := 26.0 * wind
		limb([[62 - i * 14, y], [140 - i * 8, y + 6 - curl], [128 - i * 12, y + 62 - curl * 0.4], [70 - i * 8, y + 72]], 44 - i * 4, 28 - i * 2, c.lightened(0.05 - i * 0.03))
		line([[132 - i * 8, y - 8 - curl], [150 - i * 8, y + 10 - curl]], Color(INK, 0.5), 4)
	limb([[-40, -150 + b], [40, -92 + b], [104, -122 + b]], 48, 30, c.lightened(0.08))
	var a := 1.05 - 0.9 * wind + 0.5 * strike
	var u := Vector2.from_angle(a)
	var p := Vector2(96, -160 + b)
	limb([[p.x - u.x * 210, p.y - u.y * 210], [p.x + u.x * 90, p.y + u.y * 90]], 22, 18, Color("6a3a22"))
	gl("feather", p.x - u.x * 250, p.y - u.y * 250, 130, a + PI, l)
	gl("nib", p.x + u.x * 126, p.y + u.y * 126, 56, a, Color("d8b060"), 0.3 + wind)
	el(-84, -226 + b, 30, 22, d, -0.2, 4)
	eye(-84, -226 + b, 14)


## The Concordant: a gold mask at the centre of rings of open books.
func _b_concordance() -> void:
	var o := Vector2(0, -214 + sin(t * 1.6) * 10.0)
	for ring in range(2):
		for i in range(8 + ring * 4):
			var a := (t * (0.5 + 2.0 * wind) if ring == 0 else -t * (0.35 + 1.4 * wind)) + i * TAU / (8.0 + ring * 4.0)
			var q := o + Vector2(cos(a), sin(a) * 0.92) * (126.0 + ring * 52.0 + 26.0 * wind)
			gl("book", q.x, q.y, 25 + ring * 3, a + PI * 0.5, c if (i + ring) % 2 == 0 else d.lightened(0.35), 0.25 * wind)
	robe(o.y + 46, 44, -14, 84, d.lightened(0.16), 6)
	pl([[o.x - 66, o.y - 78], [o.x, o.y - 104], [o.x + 66, o.y - 78], [o.x + 72, o.y - 6], [o.x + 38, o.y + 58], [o.x, o.y + 88], [o.x - 38, o.y + 58], [o.x - 72, o.y - 6]], Color("e8c060"), 8)
	line([[o.x, o.y - 98], [o.x, o.y + 80]], Color(INK, 0.5), 4)
	for s: float in [-1.0, 1.0]:
		pl([[o.x + s * 12, o.y - 16], [o.x + s * 50, o.y - 34], [o.x + s * 56, o.y - 10], [o.x + s * 18, o.y + 4]], INK, 2, false)
		eye(o.x + s * 34, o.y - 14, 8)
		line([[o.x + s * 60, o.y - 60], [o.x + s * 30, o.y - 48]], Color(INK, 0.7), 5)
	pl([[o.x - 26, o.y + 34], [o.x + 26, o.y + 34], [o.x + 14, o.y + 46 + 16 * wind], [o.x - 14, o.y + 46 + 16 * wind]], INK, 2, false)
	for i in range(5):
		gl("nib", o.x - 60 + i * 30, o.y - 106 - 16 * (2 - absf(i - 2)), 25, -PI * 0.5 + (i - 2) * 0.16, Color("fff0b0"))


## The Blot: spilled ink that swallowed everything it touched, eyes and all.
func _b_gutter() -> void:
	var pts := PackedVector2Array()
	var sq := 1.0 + 0.3 * strike - 0.22 * wind
	for i in range(28):
		var a := PI + PI * float(i) / 27.0
		var r := 1.0 + 0.09 * sin(t * 3.0 + i * 1.3) + 0.06 * sin(t * 5.0 - i * 2.1)
		pts.append(Vector2(cos(a) * 172.0 * sq * r, sin(a) * 292.0 / sq * r - 4.0))
	poly(pts, c, 8)
	for i in range(7):
		var x := -140.0 + i * 46.0
		limb([[x, -30], [x * 1.25, -8]], 44, 18, c.lightened(0.04))
	for i in range(3):
		var x := -90.0 + i * 88.0
		var y := -150.0 - 60.0 * absf(sin(i * 1.7)) - 100.0 * wind
		limb([[x, -120], [x * 1.5, y - 60], [x * 2.0 + 20 * sin(t * 2 + i), y - 40 + 80 * strike]], 42, 12, c.lightened(0.06))
	draw_circle(Vector2(-70, -230), 26, Color(l, 0.14))
	for q: Array in [[-58, -196, 17], [14, -232, 23], [74, -178, 13], [-14, -150, 10], [44, -128, 8]]:
		eye(q[0] * sq, q[1] / sq, q[2])
	var m := 18.0 + 40.0 * wind
	pl([[-66, -92], [-20, -104], [34, -102], [84, -88], [40, -92 + m], [-24, -90 + m]], INK, 2, false)


## The Master of the Reed: a duellist who is one long brushstroke, sword of cut reed.
func _b_calligraphy() -> void:
	var b := sin(t * 2.0) * 4.0
	var ln := 22.0 * moving + 26.0 * strike
	for s: float in [-1.0, 1.0]:
		var ph := sin(t * 9.0 + (0.0 if s < 0 else PI)) * 26.0 * moving
		limb([[ln * 0.3, -150 + b], [s * 30 + ph, -78], [s * 40 + ph * 1.4 - 30 * strike * s, 0]], 25, 9, d.lightened(0.2))
	robe(-296 + b, 40, -92, 84, c, 5, ln)
	for i in range(4):   # the sash, writing in the air behind him
		var x := -30.0 - i * 44.0
		gl("stroke", x + ln * 0.5, -236 + b + 20 * sin(t * 3 - i * 0.9), 40 - i * 5, PI + 0.4 * sin(t * 3 - i), e.darkened(0.1))
	limb([[-24 + ln, -280 + b], [-76 + ln, -222], [-30 + ln, -186]], 19, 10, c.darkened(0.1))
	el(ln + 6, -334 + b, 33, 38, l.darkened(0.08), 0.1)
	pl([[ln - 104, -340 + b], [ln + 2, -404 + b], [ln + 112, -338 + b], [ln + 2, -350 + b]], d.lightened(0.22), 7)
	eye(ln + 20, -330 + b, 7)
	var h := Vector2(96 + ln + 80 * strike, -236 - 120 * wind + 80 * strike)
	limb([[24 + ln, -282 + b], [66 + ln, -240 - 50 * wind], [h.x, h.y]], 20, 11, c.darkened(0.05))
	var a := -0.7 - 1.7 * wind + 1.5 * strike
	var u := Vector2.from_angle(a)
	limb([[h.x - u.x * 50, h.y - u.y * 50], [h.x + u.x * 150, h.y + u.y * 150]], 14, 12, Color("c8a050"))
	gl("nib", h.x + u.x * 186, h.y + u.y * 186, 48, a, l, wind)


## The Narrator: a stage of a man; strings from his fingers, a mask for each side of the story.
func _b_theatre() -> void:
	var b := sin(t * 1.7) * 7.0
	for i in range(4):
		var x := -170.0 + i * 112.0
		line([[x * 0.3, -560], [x, -280 - 40 * sin(t + i) - 90 * wind]], Color(l, 0.35), 2)
	robe(-292 + b, 66, -4, 148, c, 9)
	robe(-292 + b, 40, -40, 62, d.lightened(0.1), 4)
	for i in range(5):
		el(0, -262 + i * 42 + b, 7, 7, Color("e8c060"), 0, 3)
	for s: float in [-1.0, 1.0]:
		var hx: float = s * (178 + 34 * strike)
		var hy := -262.0 - 128.0 * wind + 110.0 * strike + 10.0 * sin(t * 2 + s)
		limb([[s * 58, -282 + b], [s * 122, -226 - 40 * wind], [hx, hy]], 30, 15, c.lightened(0.05))
		claw(hx, hy, 52, (PI * 0.5) - s * 0.4 - s * wind, 0.4 + 0.6 * wind, PALE.darkened(0.1), 5)
	pl([[-82, -304 + b], [0, -278 + b], [82, -304 + b], [60, -262 + b], [0, -246 + b], [-60, -262 + b]], PALE.darkened(0.12), 6)
	var flip := cos(t * 0.8 + 3.0 * wind)
	gl("mask", 0, -368 + b, 64, 0, PALE if flip > 0 else Color("3a2030"))
	for s: float in [-1.0, 1.0]:
		eye(s * 24, -378 + b, 9)
	var smile := 20.0 if flip > 0 else -20.0
	line([[-26, -338 + b], [0, -338 + smile + b], [26, -338 + b]], INK, 7)
	for s: float in [-1.0, 0.0, 1.0]:
		gl("feather", s * 34, -450 + b + absf(s) * 16, 40, -PI * 0.5 + s * 0.5, e.darkened(0.1))


## The Writer: only sketched, never inked; the pen he holds is the only finished thing about him.
func _b_draft() -> void:
	var b := sin(t * 1.4) * 6.0
	robe(-336 + b, 74, -4, 156, c, 9)
	var sk := Color(0.2, 0.2, 0.26, 0.55)
	for i in range(14):   # construction lines, redrawn twelve times a second
		var j := floorf(t * 12.0) * 0.37 + i * 1.7
		line([[-120 + i * 18 + 10 * sin(j), -30], [-60 + i * 9 + 8 * sin(j * 1.7), -320 + b]], sk, 2)
	for s: float in [-1.0, 1.0]:
		draw_arc(Vector2(s * 40, -310 + b), 62 + 4 * sin(floorf(t * 12.0) + s), 0, TAU, 28, sk, 2, true)
	limb([[-66, -326 + b], [-146, -250 - 60 * wind], [-150, -150 - 170 * wind]], 34, 16, c.darkened(0.06))
	claw(-150, -150 - 170 * wind, 58, 1.7 + 2.6 * wind, 0.3 + 0.7 * wind, c.darkened(0.1), 4)
	el(6, -396 + b, 52, 62, c.lightened(0.06), 0.06)
	pl([[-44, -372 + b], [58, -372 + b], [36, -300 + b], [6, -250 + b], [-22, -300 + b]], Color(0.86, 0.86, 0.88), 6)
	eye(-12, -404 + b, 9)
	eye(28, -404 + b, 9)
	for i in range(3):
		line([[-52, -430 + i * 7 + b], [6, -466 + i * 9 + b], [64, -428 + i * 7 + b]], sk, 3)
	var h := Vector2(154 + 60 * strike, -230 - 150 * wind + 130 * strike)
	limb([[66, -326 + b], [128, -270 - 70 * wind], [h.x, h.y]], 34, 18, c.darkened(0.06))
	var a := -0.9 - 1.2 * wind + 1.6 * strike
	var u := Vector2.from_angle(a)
	limb([[h.x - u.x * 120, h.y - u.y * 120], [h.x + u.x * 96, h.y + u.y * 96]], 20, 16, Color("2a1a3a"))
	gl("nib", h.x + u.x * 144, h.y + u.y * 144, 66, a, Color("f0c050"), 0.4 + wind)
	gl("feather", h.x - u.x * 176, h.y - u.y * 176, 92, a + PI, Color("3a2a5a"))


## The Quarry Lord (region 21): a worn eraser the size of a hill; everything it touches is forgotten.
func _b_quarry() -> void:
	var b := sin(t * 1.7) * 6.0
	for s: float in [-1.0, 1.0]:
		var ph := maxf(0.0, sin(t * 6.0 + s * 1.5)) * 22.0 * moving
		pl([[s * 40, -74], [s * 128, -74], [s * 136, -ph], [s * 34, -ph]], d.lightened(0.25), 7)
	pl([[-140, -70 + b], [-166, -230 + b], [-120, -330 + b], [40, -352 + b], [146, -300 + b], [160, -150 + b], [128, -66 + b]], c, 9)
	pl([[-154, -160 + b], [-160, -238 + b], [158, -214 + b], [158, -134 + b]], Color("5a7ac0"), 5)
	for i in range(7):
		el(-116 + i * 40, -318 + 14 * sin(i * 2.0) + b, 15, 10, d.lightened(0.35), i, 3)
	pl([[-66, -124 + b], [84, -132 + b], [60, -96 + 26 * wind + b], [-44, -92 + 26 * wind + b]], INK, 2, false)
	eye(-30, -272 + b, 13)
	eye(56, -276 + b, 13)
	for s: float in [-1.0, 1.0]:
		limb([[s * 146, -236 + b], [s * 210, -170 - 80 * wind], [s * (214 + 50 * strike), -76 - 210 * wind + 60 * strike]], 46, 36, c.darkened(0.12))
		gl("block", s * (222 + 50 * strike), -52 - 220 * wind + 60 * strike, 50, 0.2 * s, c.lightened(0.1))


## The Straight Marshal (region 22): a general of rulers and set squares; not one curve in him.
func _b_steppe() -> void:
	var b := sin(t * 2.0) * 3.0
	for s: float in [-1.0, 1.0]:
		var ph := sin(t * 7.0 + s * 1.5) * 24.0 * moving
		limb([[s * 28, -150 + b], [s * 36 + ph, -76], [s * 36 + ph * 1.4, 0]], 28, 20, c.darkened(0.2))
	pl([[-62, -310 + b], [62, -310 + b], [40, -140 + b], [-40, -140 + b]], c, 8)
	for i in range(8):
		line([[-54 + i * 2, -296 + i * 19 + b], [-54 + i * 2 + (34 if i % 2 == 0 else 20), -296 + i * 19 + b]], INK, 4)
	pl([[-96, -318 + b], [-14, -336 + b], [-70, -256 + b]], l.darkened(0.15), 6)
	pl([[96, -318 + b], [14, -336 + b], [70, -256 + b]], l.darkened(0.15), 6)
	pl([[-40, -340 + b], [40, -340 + b], [40, -406 + b], [-40, -406 + b]], c.lightened(0.12), 7)
	pl([[-58, -404 + b], [0, -478 + b], [58, -404 + b]], d.lightened(0.35), 7)
	pl([[-34, -384 + b], [40, -384 + b], [40, -366 + b], [-34, -366 + b]], INK, 2, false)
	eye(-8, -375 + b, 7)
	eye(24, -375 + b, 7)
	var h := Vector2(116 + 100 * strike, -236 - 110 * wind + 70 * strike)
	limb([[62, -296 + b], [104, -246 - 40 * wind], [h.x, h.y]], 24, 17, c.darkened(0.1))
	var a := -1.35 - 0.8 * wind + 1.5 * strike
	var u := Vector2.from_angle(a)
	var n := u.orthogonal() * 18.0
	var p1 := h + u * 270.0
	poly(PackedVector2Array([h - u * 40 - n, p1 - n, p1 + u * 26, p1 + n, h - u * 40 + n]), l, 6)
	for i in range(12):
		var m := h - u * 20 + u * (i * 24.0)
		draw_line(m - n, m - n * (0.1 if i % 2 == 0 else 0.45), INK, 3.0, true)
	limb([[-62, -296 + b], [-112, -240], [-86, -180]], 24, 16, c.darkened(0.1))
	pl([[-128, -262], [-40, -188], [-128, -110]], d.lightened(0.4), 7)


## The Iron Jaw (region 23): a stapler gone feral, spring for a spine, loaded to the teeth.
func _b_stapler() -> void:
	var op := 0.14 + 0.42 * wind - 0.14 * strike
	var j := Vector2(-150, -96)
	for s: float in [-110.0, 20.0, 140.0]:
		var ph := t * 8.0 * moving + s
		limb([[s, -66], [s * 1.12, -34 - 14 * maxf(0, sin(ph))], [s * 1.2 + 10 * cos(ph) * moving, 0]], 26, 14, d.lightened(0.3))
	pl([[-178, -112], [196, -96], [204, -62], [-172, -58]], c.darkened(0.15), 8)
	for i in range(9):
		pl([[-60 + i * 28, -98], [-44 + i * 28, -98], [-52 + i * 28, -124]], l, 3)
	for i in range(6):
		var k := float(i) / 5.0
		line([[-108 + 40 * k, -104 - 90 * op * 2 * k], [-76 + 40 * k, -114 - 90 * op * 2 * k]], l, 7)
	draw_set_transform(j, -op, Vector2.ONE)
	pl([[-40, -84], [40, -118], [300, -92], [352, -42], [344, -10], [-24, -4]], c, 9)
	pl([[250, -14], [340, -12], [332, 26], [262, 22]], l.darkened(0.15), 6)
	pl([[10, -80], [230, -66], [230, -48], [10, -56]], Color("b83040"), 4)
	eye(196, -84, 15)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	el(j.x, j.y, 32, 32, l.darkened(0.3))
	draw_circle(j, 10, INK)


## The Grinder (region 24): a sharpener with a spinning cone for a mouth, trailing curls of wood.
func _b_sharpener() -> void:
	var b := sin(t * 3.0) * 4.0
	for i in range(6):
		var a := t * 1.2 + i * 1.05
		gl("shaving", -150 - 26 * sin(a), -110 - i * 34 + 12 * cos(a), 36, a, Color("e8b878") if i % 2 == 0 else Color("d06a4a"))
	for s: float in [-1.0, 1.0]:
		var ph := sin(t * 8.0 + s * 1.5) * 20.0 * moving
		limb([[s * 70, -84 + b], [s * 90 + ph, -40], [s * 84 + ph, 0]], 34, 24, d.lightened(0.25))
	pl([[-134, -300 + b], [60, -318 + b], [116, -270 + b], [120, -120 + b], [62, -72 + b], [-134, -84 + b]], c, 9)
	pl([[-96, -286 + b], [28, -298 + b], [-14, -210 + b], [-96, -206 + b]], l, 5)
	line([[-90, -280 + b], [-20, -214 + b]], INK, 5)
	el(-64, -250 + b, 11, 11, d, 0, 3)
	var o := Vector2(112, -194 + b)
	var sp := t * (4.0 + 26.0 * wind)
	el(o.x, o.y, 44, 96, INK, 0, 7)
	for i in range(8):
		var a := sp + i * TAU / 8.0
		var q := o + Vector2(cos(a) * 34, sin(a) * 82)
		poly(PackedVector2Array([q, q + Vector2(30 + 34 * wind, (o.y - q.y) * 0.35), q + Vector2(cos(a + 0.7) * 10, sin(a + 0.7) * 26)]), l.darkened(0.1), 4)
	draw_circle(o, 16 + 14 * wind, Color(e, 0.8))
	eye(20, -268 + b, 12)
	eye(66, -262 + b, 9)


## The Thousand Folds (region 25): an origami dragon; every blow refolds it.
func _b_folded() -> void:
	var fl := sin(t * 3.0) * 26.0
	pl([[-60, -160], [-190, -262 - fl - 90 * wind], [-250, -150 - fl], [-140, -170 + 40 * strike]], c.darkened(0.16), 6)
	for i in range(4):
		var x := -40.0 - i * 54.0
		pl([[x, -150 + i * 12], [x - 62, -122 + i * 22 + 8 * sin(t * 2 - i)], [x - 8, -92 + i * 14]], c.darkened(0.06 * i) if i % 2 == 0 else l, 5)
	for s: float in [-34.0, 46.0]:
		pl([[s - 20, -96], [s + 24, -96], [s + 14 + 14 * sin(t * 6 + s) * moving, 0], [s - 8 + 14 * sin(t * 6 + s) * moving, 0]], c.darkened(0.22), 6)
	pl([[-92, -170], [-10, -232], [88, -196], [72, -96], [-50, -84]], c, 8)
	pl([[-92, -170], [-10, -232], [6, -120]], l, 3, false)
	pl([[60, -200], [118, -330 - 30 * wind], [150, -300 - 30 * wind], [92, -140]], c.lightened(0.06), 6)
	pl([[104, -356 - 30 * wind], [150, -372 - 30 * wind], [252 + 30 * strike, -300 + 16 * wind], [150, -286 - 24 * wind]], l, 7)
	pl([[150, -290 - 20 * wind], [232 + 30 * strike, -288 + 40 * wind], [142, -262 + 20 * wind]], c.darkened(0.1), 5)
	pl([[116, -362 - 30 * wind], [70, -430 - 30 * wind], [140, -372 - 30 * wind]], e.darkened(0.1), 5)
	eye(162, -330 - 26 * wind, 9)
	pl([[10, -210], [-70, -372 - fl - 120 * wind], [40, -430 - fl - 100 * wind], [150, -330 - fl - 60 * wind + 90 * strike], [66, -190]], c.lightened(0.1), 7)
	line([[14, -206], [38, -420 - fl - 100 * wind]], Color(INK, 0.6), 4)
	line([[36, -204], [142, -330 - fl - 60 * wind + 90 * strike]], Color(INK, 0.6), 4)


## The Pinned Atlas (region 26): a colossus of maps held together by nothing but pins.
func _b_pinboard() -> void:
	var b := sin(t * 1.6) * 5.0
	for s: float in [-1.0, 1.0]:
		var ph := sin(t * 6.0 + s * 1.5) * 18.0 * moving
		limb([[s * 56, -126 + b], [s * 72 + ph, -64], [s * 66 + ph, 0]], 48, 34, c.darkened(0.25))
	pl([[-128, -318 + b], [118, -332 + b], [142, -130 + b], [-132, -108 + b]], c, 9)
	pl([[-104, -296 + b], [10, -306 + b], [18, -216 + b], [-100, -206 + b]], l, 5)
	pl([[6, -240 + b], [118, -260 + b], [124, -146 + b], [16, -134 + b]], Color("8ab0a0"), 5)
	line([[-84, -270 + b], [-30, -236 + b], [44, -214 + b], [104, -172 + b]], Color("d03a3a"), 5)
	el(-10, -372 + b, 62, 54, l.darkened(0.08), -0.08)
	eye(-32, -376 + b, 10)
	eye(20, -380 + b, 10)
	line([[-44, -346 + b], [36, -350 + b]], INK, 6)
	for q: Array in [[-96, -306, 0], [104, -318, 1], [-20, -424, 2], [116, -150, 1], [-116, -130, 2], [30, -420, 0]]:
		gl("pin", q[0], q[1] - 12 + b, 34, PI * 0.5 + 0.25 * sin(q[0]), [Color("e04a3a"), Color("e8b83a"), Color("3a7ac0")][q[2]])
	for s: float in [-1.0, 1.0]:
		var hx: float = s * (206 + 46 * strike)
		var hy := -110.0 - 220.0 * wind + 60.0 * strike
		limb([[s * 126, -290 + b], [s * 190, -212 - 80 * wind], [hx, hy]], 40, 32, c.darkened(0.15))
		for i in range(4):
			gl("pin", hx + s * (i - 1.5) * 13.0, hy + 32, 34, PI * 0.5 - s * wind * 1.6 + (i - 1.5) * 0.12, l, wind)


## The Dead Letter (region 27): an envelope nobody opened, wings of stamps, a wax seal for an eye.
func _b_postal() -> void:
	var b := sin(t * 2.1) * 12.0
	for s: float in [-1.0, 1.0]:
		for i in range(6):
			var a := -PI * 0.5 + s * (0.7 + i * 0.27) + s * 0.25 * sin(t * 5.0) - s * 0.6 * wind + s * 0.7 * strike
			var q := Vector2(s * 96, -240 + b) + Vector2.from_angle(a) * (110.0 + i * 14.0)
			gl("stamp", q.x, q.y, 38, a, [c, l, e.darkened(0.2)][i % 3])
	pl([[-138, -300 + b], [138, -300 + b], [146, -120 + b], [-146, -120 + b]], l, 9)
	line([[-140, -124 + b], [-24, -214 + b]], Color(INK, 0.6), 5)
	line([[140, -124 + b], [24, -214 + b]], Color(INK, 0.6), 5)
	var op := 96.0 * wind + 30.0 * strike
	if op > 12.0:
		pl([[-126, -298 + b], [126, -298 + b], [0, -298 - op + b]], INK, 5, false)
		for i in range(4):
			gl("letter", -72 + i * 48, -306 - op * 0.45 + b, 27, 0.15 * (i - 1.5), PALE, wind)
	else:
		pl([[-138, -300 + b], [138, -300 + b], [0, -190 + b]], l.darkened(0.1), 6)
	el(0, -206 + b, 42, 42, Color("b82a34"), t * 0.1, 6)
	eye(0, -206 + b, 17)
	for i in range(8):
		pl([[-138 + i * 36, -140 + b], [-118 + i * 36, -140 + b], [-126 + i * 36, -122 + b], [-146 + i * 36, -122 + b]], Color("c0392f") if i % 2 == 0 else Color("2f5aa0"), 1, false)
	for i in range(3):
		line([[-60 + i * 60, -116 + b], [-66 + i * 62 + 12 * sin(t * 2 + i), -60 + b], [-60 + i * 60 + 20 * sin(t * 2 + i + 1), -24]], Color("7a4a2a"), 7)


## The White Silence (region 28): a glacier of correction fluid with someone still written inside.
func _b_glacier() -> void:
	var b := sin(t * 1.3) * 5.0
	pl([[-176, 0], [-190, -90], [-130, -150 + b], [-150, -262 + b], [-70, -300 + b], [-46, -404 + b], [20, -330 + b], [84, -388 + b], [104, -270 + b], [168, -220 + b], [146, -120 + b], [190, -70], [170, 0]], c, 9)
	pl([[-46, -404 + b], [20, -330 + b], [-10, -190 + b], [-70, -300 + b]], l, 3, false)
	pl([[104, -270 + b], [168, -220 + b], [146, -120 + b], [70, -170 + b]], d.lightened(0.45), 3, false)
	el(6, -190 + b, 54, 78, d.lightened(0.05), 0, 4)
	draw_circle(Vector2(6, -222 + b), 22, INK)
	line([[6, -200 + b], [6, -146 + b]], INK, 20)
	eye(-4, -224 + b, 6)
	eye(16, -224 + b, 6)
	for s: float in [-1.0, 1.0]:
		var hx: float = s * (222 + 44 * strike)
		var hy := -96.0 - 230.0 * wind + 60.0 * strike
		limb([[s * 146, -214 + b], [s * 206, -170 - 80 * wind], [hx, hy]], 48, 34, c.lightened(0.05))
		for i in range(3):
			gl("shard", hx + s * 10 + (i - 1) * 24, hy + 30, 40, PI * 0.5 - s * 1.6 * wind + (i - 1) * 0.3, l, wind)
	for i in range(5):
		gl("flake", -100 + i * 50 + 20 * sin(t + i), -430 + 24 * sin(t * 1.3 + i * 2) + b, 15, t + i, l)


## The Last Highlight (region 29): a creature of darkness wearing strokes of living light.
func _b_highlighter() -> void:
	var b := sin(t * 2.6) * 6.0
	for i in range(6):
		var s := -1.0 if i < 3 else 1.0
		var ph := t * 9.0 * maxf(moving, 0.15) + i * 1.1
		limb([[s * 40, -120 + b], [s * (92 + (i % 3) * 36), -168 + (i % 3) * 30], [s * (112 + (i % 3) * 50) + 10 * cos(ph), -maxf(0, sin(ph)) * 20]], 20, 6, c)
	el(0, -176 + b, 104, 96, c, 0, 8)
	var hues := [Color("e8ff3a"), Color("ff5ad0"), Color("4affc8"), Color("ff9a3a")]
	for i in range(4):
		var y := -236.0 + i * 38.0 + b
		var k := 0.55 + 0.45 * sin(t * 4.0 + i * 1.4)
		var span := 92.0 * sin(PI * (i + 1) / 5.0)
		line([[-span, y + 6], [0, y - 4], [span, y + 8]], Color(hues[i], 0.35 + 0.35 * k + 0.3 * wind), 17)
		line([[-span, y + 6], [0, y - 4], [span, y + 8]], Color(PALE, 0.35 * k), 4)
	el(58, -286 + b, 62, 48, c.lightened(0.04), 0.1)
	eye(44, -300 + b, 11)
	eye(84, -294 + b, 11)
	pl([[36, -266 + b], [116, -262 + b], [96, -244 + 34 * wind + b], [50, -246 + 30 * wind + b]], Color(e, 0.9), 3, false)
	limb([[-70, -220 + b], [-140, -320 - 60 * wind], [-40 + 130 * strike, -430 - 40 * wind + 160 * strike]], 24, 12, c.lightened(0.05))
	gl("glow", -20 + 150 * strike, -436 - 40 * wind + 170 * strike, 62, 0.35 + 0.7 * strike, hues[int(t * 1.5) % 4], 0.5 + wind)


## The Circle's End (region 30): a pair of compasses that walks, drawing the sky it stands under.
func _b_observatory() -> void:
	var st := 46.0 * sin(t * 4.0) * moving
	var b := sin(t * 1.8) * 6.0 - 46.0 * wind + 26.0 * strike
	var top := Vector2(0, -388 + b)
	limb([[top.x, top.y], [-74, -200 + b * 0.5], [-112 - st, 0]], 34, 7, c)
	limb([[top.x, top.y], [80, -200 + b * 0.5], [118 + st + 60 * strike, -90 * wind]], 34, 13, c.lightened(0.1))
	gl("nib", 122 + st + 60 * strike, -20 - 90 * wind, 27, PI * 0.5, Color("e0b050"))
	draw_arc(Vector2(3, -200 + b * 0.5), 78, 0.15, PI - 0.15, 24, INK, 17)
	draw_arc(Vector2(3, -200 + b * 0.5), 78, 0.15, PI - 0.15, 24, Color("d8b060"), 7, true)
	for k in range(2):
		var a := t * (0.8 + 2.0 * wind) * (1.0 if k == 0 else -0.7)
		var pts := PackedVector2Array()
		for i in range(33):
			pts.append(top + Vector2(cos(i * TAU / 32.0) * (118 + k * 30), sin(i * TAU / 32.0) * (32 + k * 26)).rotated(a * 0.35 + k))
		draw_polyline(pts, INK, 10)
		draw_polyline(pts, Color("d8b060"), 4, true)
		var q := pts[int(fposmod(a * 5.0, 32.0))]
		gl("star", q.x, q.y, 20, a, l, 0.6)
	el(top.x, top.y, 58, 58, d.lightened(0.2), 0, 8)
	draw_arc(top, 44, 0, TAU, 30, Color("d8b060"), 5, true)
	eye(top.x, top.y, 24)
	pl([[-15, top.y - 58], [15, top.y - 58], [11, top.y - 104], [-11, top.y - 104]], Color("d8b060"), 6)


## The Severer (region 31): two blades that share one hatred, hung from a pair of ringed eyes.
func _b_scissors() -> void:
	var b := sin(t * 2.0) * 8.0
	var o := Vector2(0, -236 + b)
	var op := 0.22 + 0.55 * wind - 0.2 * strike
	for s: float in [-1.0, 1.0]:
		var a := PI * 0.5 + s * op
		var u := Vector2.from_angle(a)
		var n := u.orthogonal() * (26.0 * s)
		var ed := o + u * 236.0
		poly(PackedVector2Array([o - n * 0.8, o + n, o + u * 130 + n * 1.0, ed]), l if s > 0 else c, 8)
		line([[o.x + u.x * 24, o.y + u.y * 24], [ed.x - u.x * 26, ed.y - u.y * 26]], Color(INK, 0.35), 5)
		var hv := o - Vector2.from_angle(PI * 0.5 - s * (op + 0.25)) * 128.0
		limb([[o.x, o.y], [hv.x + (o.x - hv.x) * 0.4, hv.y + (o.y - hv.y) * 0.4]], 30, 24, Color("b03038"))
		draw_arc(hv, 50, 0, TAU, 32, INK, 36)
		draw_arc(hv, 50, 0, TAU, 32, _tone(Color("b03038")), 21, true)
		draw_arc(hv, 57, PI, TAU, 20, Color("f08a80"), 4, true)
		eye(hv.x, hv.y, 17)
	el(o.x, o.y, 27, 27, Color("d8c090"), 0, 6)
	line([[o.x - 13, o.y - 8], [o.x + 13, o.y + 8]], INK, 6)
	for i in range(4):
		gl("tear", -60 + i * 40, -404 + b + 14 * sin(t * 2 + i), 21, t * 0.6 + i, PALE.darkened(0.1))


## The Iron Typist (region 32): a typewriter with a hundred arms and one sentence left to finish.
func _b_typewriter() -> void:
	var b := sin(t * 2.0) * 4.0
	for s: float in [-1.0, 1.0]:
		for k in range(2):
			var ph := t * 7.0 * moving + k * 2.0 + s
			limb([[s * (70 + k * 46), -90 + b], [s * (108 + k * 62), -84 - 26 * maxf(0, sin(ph))], [s * (112 + k * 68), 0]], 26, 12, d.lightened(0.3))
	pl([[-150, -84 + b], [150, -84 + b], [172, -150 + b], [118, -262 + b], [-118, -262 + b], [-172, -150 + b]], c, 9)
	for row in range(3):
		for i in range(7):
			var dn := 6.0 if sin(t * 13.0 + i * 5.1 + row * 2.3) > 0.8 - 0.8 * wind else 0.0
			var x := -108.0 + i * 36.0 + row * 5.0
			var y := -170.0 + row * 27.0 + b + dn
			draw_circle(Vector2(x, y), 14, INK)
			draw_circle(Vector2(x, y - 2), 10, _tone(l))
	for i in range(9):
		var a := -PI * 0.5 + (i - 4) * 0.26
		var ex := 82.0 + (90.0 * wind if i % 2 == int(t * 9.0) % 2 else 12.0) + 40.0 * strike
		var q := Vector2(0, -246 + b)
		var tip := q + Vector2.from_angle(a) * ex
		limb([[q.x, q.y], [tip.x, tip.y]], 7, 7, l.darkened(0.35))
		gl("type", tip.x, tip.y, 17, a, l.darkened(0.1), wind)
	limb([[-150, -300 + b], [150, -300 + b]], 46, 46, d.lightened(0.16))
	for s: float in [-1.0, 1.0]:
		el(s * 164, -300 + b, 18, 34, Color("a02a2a"), 0, 6)
		el(s * 66, -350 + b, 40, 40, d.lightened(0.24), 0, 6)
		draw_circle(Vector2(s * 66, -350 + b), 30, Color("a02a2a"))
		eye(s * 66, -350 + b, 13)
	pl([[-86, -306 + b], [86, -306 + b], [94, -430 - 30 * wind + b], [30, -446 - 30 * wind + b], [-40, -424 - 30 * wind + b], [-92, -440 - 30 * wind + b]], PALE, 6)
	for i in range(4):
		line([[-66, -410 + i * 24 - 24 * wind + b], [60 - i * 14, -412 + i * 24 - 24 * wind + b]], Color(INK, 0.55), 5)
