class_name BossHazard
extends Node2D
## One blow of a region boss that lives in the arena by itself. Every kind first shows where it will
## fall (tell seconds, harmless), then is live, then fades (harmless). Positions are room pixels.
##   pillar  a column from the ceiling at x         spike  teeth out of the floor at x
##   wave    a crest running along the floor        slash  a cut from a to b (also flat beams)
##   mine    a sign that closes, then bursts        wall   a curtain crossing the room with a gap
##   hand    a clock hand swinging from the ceiling with a gap    arc  a sword crescent

const GROUP := "boss_hazard"
const FADE := 0.2
const PALE := Color(1.0, 0.97, 0.88)

var kind := "pillar"
var tell := 0.6
var live := 0.25
var size := Vector2(110, 160)
var a := Vector2.ZERO
var b := Vector2.ZERO
var vel := Vector2.ZERO
var gap := Vector2.ZERO      ## wall, hand: the safe heights above the floor, from x to y
var face := 1.0
var glyph := "drop"
var col := Color.RED         ## his eye colour: everything that hurts carries it
var ink := Color(0.05, 0.04, 0.1)
var area := Rect2()          ## the inside of the arena
var t := 0.0
var _rot := 0.0
var _seed := 0.0
var _landed := false


static func add(boss: Node2D, p_kind: String, at: Vector2, opts := {}) -> BossHazard:
	var h := BossHazard.new()
	h.kind = p_kind
	h.position = at
	for k: String in opts:
		h.set(k, opts[k])
	h.area = boss.get("area")
	h.glyph = String(boss.get("spec")["glyph"])
	h.col = Color(String(boss.get("spec")["e"]))
	h.ink = Color(String(boss.get("spec")["d"]))
	boss.get_parent().add_child(h)
	return h


func _ready() -> void:
	add_to_group(GROUP)
	z_index = 53   # the hero (55) is always drawn over it
	_seed = randf() * 100.0
	_rot = randf() * TAU


func is_live() -> bool:
	return t >= tell and t < tell + live


## Ends it early without a last blow.
func dispel() -> void:
	t = maxf(t, tell + live)


func _physics_process(delta: float) -> void:
	t += delta
	queue_redraw()
	if t >= tell + live + FADE:
		queue_free()
		return
	if not is_live():
		return
	if not _landed:
		_landed = true
		_land()
	position += vel * delta
	if kind == "wave" and not area.grow(40.0).has_point(position + Vector2(0, -40)):
		dispel()
	if kind == "wall" and (position.x < area.position.x - 60.0 or position.x > area.end.x + 60.0):
		dispel()
	if kind == "hand":
		_rot = lerpf(a.x, a.y, (t - tell) / live)
	var p := get_tree().get_first_node_in_group("player") as PlayerController
	if p != null and touches(p.position, PlayerController.HALF - Vector2(8, 8)):
		p.take_hit(1.0, Vector2(position.x if kind != "slash" else p.global_position.x - (b - a).x * 0.01, p.global_position.y))


func _land() -> void:
	match kind:
		"pillar":
			InkFX.splash(get_parent(), Vector2(position.x, area.end.y - 10.0), Vector2(position.x, area.end.y - 10.0), 9, ink.lightened(0.2), 620.0)
		"mine":
			InkFX.splash(get_parent(), position, position, 9, col.darkened(0.3), 560.0)
		"spike":
			InkFX.scraps(get_parent(), Vector2(position.x, area.end.y - 20.0), 2, ink.lightened(0.5))


## Does the live shape touch a body of half extents [param half] centred on [param c]?
func touches(c: Vector2, half: Vector2) -> bool:
	var up := area.end.y - c.y   # height of his middle above the floor
	match kind:
		"pillar":
			return absf(c.x - position.x) < size.x * 0.42 + half.x
		"spike":
			return absf(c.x - position.x) < size.x * 0.36 + half.x and up - half.y < size.y * 0.8
		"wave":
			return absf(c.x - position.x) < size.x * 0.34 + half.x and up - half.y < size.y * 0.8
		"slash":
			var q := Geometry2D.get_closest_point_to_segment(c, a, b)
			return absf(q.x - c.x) < half.x + size.y * 0.35 and absf(q.y - c.y) < half.y + size.y * 0.35
		"mine":
			var n := Vector2(clampf(position.x, c.x - half.x, c.x + half.x), clampf(position.y, c.y - half.y, c.y + half.y))
			return n.distance_to(position) < size.x * 0.85
		"wall":
			return absf(c.x - position.x) < size.x * 0.38 + half.x and not (up - half.y >= gap.x and up + half.y <= gap.y)
		"hand":
			var x := position.x + tan(_rot) * (c.y - position.y)
			return absf(c.x - x) < half.x + 16.0 and not (up - half.y >= gap.x and up + half.y <= gap.y)
		"arc":
			return absf(c.x - position.x) < size.x * 0.5 + half.x and absf(c.y - position.y) < size.y * 0.5 + half.y
	return false


# --- drawing ---------------------------------------------------------------------------------------

func _draw() -> void:
	var k := clampf(t / maxf(tell, 0.01), 0.0, 1.0)
	var on := t >= tell
	var out := clampf((t - tell - live) / FADE, 0.0, 1.0)
	call("_d_" + kind, k, on, out)


## A stroke of ink from p to q, thickest in the middle, with a burning core.
func _stroke(p: Vector2, q: Vector2, w: float, fade: float) -> void:
	var u := (q - p).normalized()
	var n := u.orthogonal()
	var edge := PackedVector2Array()
	var back := PackedVector2Array()
	for i in range(13):
		var s := float(i) / 12.0
		var ww := w * (0.25 + 0.75 * sin(PI * clampf(s, 0.04, 0.96))) * (1.0 + 0.22 * sin(_seed + i * 2.3 + t * 30.0)) * (1.0 - fade)
		edge.append(p.lerp(q, s) + n * ww)
		back.append(p.lerp(q, s) - n * ww)
	back.reverse()
	var pts := edge + back
	if w * (1.0 - fade) < 2.0:
		return
	draw_line(p, q, Color(col, 0.16 * (1.0 - fade)), w * 4.2)
	draw_line(p, q, Color(col, 0.2 * (1.0 - fade)), w * 3.0)
	draw_colored_polygon(pts, Color(ink, 1.0 - fade))
	draw_line(p, q, Color(col, 1.0 - fade), w * 0.9 * (1.0 - fade) + 1.0, true)
	draw_line(p, q, Color(PALE, 1.0 - fade), w * 0.4 * (1.0 - fade) + 1.0, true)


func _d_slash(k: float, on: bool, out: float) -> void:
	var o := -position
	if not on:   # the pen lines the cut up first
		var m := (a + b) * 0.5
		draw_line(m.lerp(a, k) + o, m.lerp(b, k) + o, Color(ink, 0.5), 7.0)
		draw_line(m.lerp(a, k) + o, m.lerp(b, k) + o, Color(col.lightened(0.3), 0.35 + 0.6 * k), 2.0 + 2.0 * k, true)
		for e in [a, b]:
			BossGlyph.draw(self, glyph, e + o, 14.0 + 12.0 * k, (b - a).angle(), col, k, 0.5 + 0.5 * k)
		return
	_stroke(a + o, b + o, size.y * 0.5, out)


func _d_pillar(k: float, on: bool, out: float) -> void:
	var top := area.position.y - position.y
	var bot := area.end.y - position.y
	var w := size.x * 0.5
	if not on:
		draw_rect(Rect2(-w, top, w * 2.0, bot - top), Color(col, 0.05 + 0.09 * k))
		for s: float in [-w, w]:
			for i in range(10):   # dashes sliding down
				var y := top + fposmod(i * 90.0 + t * 260.0, bot - top)
				draw_line(Vector2(s, y), Vector2(s, minf(y + 34.0, bot)), Color(col.lightened(0.2), 0.3 + 0.4 * k), 3.0)
		draw_line(Vector2(-w * k, bot - 4), Vector2(w * k, bot - 4), Color(col, 0.9), 7.0)
		BossGlyph.draw(self, glyph, Vector2(sin(t * 60.0) * 4.0 * k, top + 34.0 + 22.0 * k), w * 0.75, PI * 0.5, col.lerp(ink, 0.35), k)
		return
	var f := clampf((t - tell) / 0.09, 0.0, 1.0)
	_stroke(Vector2(0, top - 60), Vector2(0, lerpf(top, bot + 40.0, f)), w * 1.1, out)
	BossGlyph.draw(self, glyph, Vector2(0, lerpf(top, bot - 26.0, f)), w * 0.9, PI * 0.5, col.lightened(0.2), 1.0 - out, 1.0 - out)


func _d_spike(k: float, on: bool, out: float) -> void:
	var w := size.x * 0.5
	var y0 := area.end.y - position.y
	if not on:
		draw_line(Vector2(-w * k, y0 - 3), Vector2(w * k, y0 - 3), Color(ink, 0.9), 12.0)
		draw_line(Vector2(-w * k, y0 - 4), Vector2(w * k, y0 - 4), Color(col, 0.5 + 0.5 * k), 5.0)
		for i in range(4):
			var x := sin(_seed + i * 2.1) * w * 0.8
			draw_circle(Vector2(x, y0 - fposmod(t * 90.0 + i * 17.0, 50.0) * k), 5.0, Color(col, 0.7 * k))
		return
	var h := size.y * minf((t - tell) / 0.06, 1.0) * (1.0 - out)
	if h < 3.0:
		return
	for i in range(3):
		var x := (i - 1) * w * 0.62
		var hh := h * (1.0 if i == 1 else 0.68)
		var lean := (i - 1) * 16.0 + 6.0 * sin(_seed + i)
		var pts := PackedVector2Array([Vector2(x - w * 0.36, y0 + 6), Vector2(x - w * 0.16 + lean * 0.4, y0 - hh * 0.5), Vector2(x + lean, y0 - hh), Vector2(x + w * 0.2 + lean * 0.4, y0 - hh * 0.42), Vector2(x + w * 0.36, y0 + 6)])
		var ring := pts.duplicate()
		ring.append(pts[0])
		draw_polyline(ring, Color(col, 0.35), 20.0)
		draw_polyline(ring, BossGlyph.INK, 11.0)
		draw_colored_polygon(pts, ink.lerp(col, 0.32))
		draw_line(pts[0], pts[2], Color(PALE, 0.9), 3.0, true)


func _d_wave(k: float, on: bool, out: float) -> void:
	if not on:
		return
	var h := size.y * (1.0 - out)
	var w := size.x * 0.5
	var y0 := area.end.y - position.y
	var d := signf(vel.x)
	if h < 4.0:
		return
	var pts := PackedVector2Array([Vector2(-w * 2.2 * d, y0 + 4), Vector2(-w * 0.9 * d, y0 - h * 0.35), Vector2(-w * 0.1 * d, y0 - h * 0.95), Vector2(w * 0.75 * d, y0 - h * (1.06 + 0.05 * sin(t * 24.0))),
		Vector2(w * 0.35 * d, y0 - h * 0.66), Vector2(w * 0.5 * d, y0 - h * 0.3), Vector2(w * d, y0 + 4)])
	var ring := pts.duplicate()
	ring.append(pts[0])
	draw_polyline(ring, Color(col, 0.3), 22.0)
	draw_polyline(ring, BossGlyph.INK, 11.0)
	draw_colored_polygon(pts, ink.lerp(col, 0.3))
	draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3]]), Color(PALE, 0.95), 4.0, true)
	BossGlyph.draw(self, glyph, Vector2(-w * 0.2 * d, y0 - h * 0.36), h * 0.22, t * 9.0 * d, col, 0.6)


func _d_mine(k: float, on: bool, out: float) -> void:
	var r := size.x
	if not on:
		draw_circle(Vector2.ZERO, r, Color(col, 0.05 + 0.1 * k))
		draw_arc(Vector2.ZERO, r, 0, TAU, 40, Color(col.lightened(0.2), 0.3 + 0.5 * k), 3.0, true)
		draw_arc(Vector2.ZERO, r * (1.9 - 0.9 * k), _rot, _rot + TAU * 0.8, 40, Color(PALE, 0.8 * k), 3.0, true)
		BossGlyph.draw(self, glyph, Vector2.ZERO, r * (0.22 + 0.16 * k), _rot + t * (2.0 + 10.0 * k), col, k)
		return
	var g := clampf((t - tell) / 0.08, 0.3, 1.0)
	for i in range(10):
		var u := Vector2.from_angle(_rot + i * TAU / 10.0)
		var ln := r * g * (1.15 if i % 2 == 0 else 0.8)
		draw_colored_polygon(PackedVector2Array([u.orthogonal() * r * 0.2, u * ln, -u.orthogonal() * r * 0.2]), Color(ink.lerp(col, 0.55), 1.0 - out))
	draw_circle(Vector2.ZERO, r * 0.62 * g * (1.0 - out * 0.5), Color(col, 1.0 - out))
	draw_circle(Vector2.ZERO, r * 0.4 * g * (1.0 - out), Color(PALE, 1.0 - out))
	draw_arc(Vector2.ZERO, r * (1.0 + 0.7 * out), 0, TAU, 40, Color(col, 0.7 * (1.0 - out)), 6.0, true)


## The curtain of torn ink, cut open at the gap; [param lean] is how far it slants per pixel up.
func _curtain(lean: float, w: float, alpha: float) -> void:
	var y0 := area.end.y - position.y
	var y1 := area.position.y - position.y
	for part in [[y0, y0 - gap.x], [y0 - gap.y, y1]]:
		var from: float = part[0]
		var to: float = part[1]
		if from - to < 6.0:
			continue
		var l := PackedVector2Array()
		var r := PackedVector2Array()
		var n := maxi(2, int((from - to) / 46.0))
		for i in range(n + 1):
			var y := lerpf(from, to, float(i) / n)
			var x := (y - 0.0) * lean
			var j := w * (0.42 + 0.2 * (1.0 if i % 2 == 0 else -0.6) + 0.08 * sin(t * 13.0 + i * 1.9))
			l.append(Vector2(x - j, y))
			r.append(Vector2(x + j, y))
		var mid := PackedVector2Array([Vector2(from * lean, from), Vector2(to * lean, to)])
		r.reverse()
		var pts := l + r
		var ring := pts.duplicate()
		ring.append(pts[0])
		draw_line(mid[0], mid[1], Color(col, 0.16 * alpha), w * 2.4)
		draw_polyline(ring, Color(BossGlyph.INK, alpha), 10.0)
		draw_colored_polygon(pts, Color(ink.lerp(col, 0.16), alpha))
		draw_line(mid[0], mid[1], Color(col, alpha), w * 0.22, true)
		draw_line(mid[0], mid[1], Color(PALE, 0.9 * alpha), w * 0.08, true)
	for y: float in [y0 - gap.x, y0 - gap.y]:   # the lips of the gap shine: that is the way through
		if y < y0 - 8.0:
			BossGlyph.draw(self, glyph, Vector2(y * lean, y), w * 0.42, t * 4.0, col, 1.0, alpha)


func _d_wall(k: float, on: bool, out: float) -> void:
	_curtain(0.0, size.x, (0.25 + 0.35 * absf(sin(k * 9.0))) * k if not on else 1.0 - out)


func _d_hand(k: float, on: bool, out: float) -> void:
	var ang: float = a.x if not on else _rot
	_curtain(tan(ang), 46.0, (0.2 + 0.3 * absf(sin(k * 9.0))) * k if not on else 1.0 - out)
	BossGlyph.draw(self, "gear", Vector2.ZERO, 54.0, t * 2.0, col.lerp(ink, 0.4), k)


func _d_arc(k: float, on: bool, out: float) -> void:
	if not on:
		return
	var f := clampf((t - tell) / 0.1, 0.0, 1.0)
	var r := size * Vector2(0.62, 0.62)
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in range(15):
		var s := float(i) / 14.0
		var an := lerpf(-1.75, lerpf(-1.4, 1.35, f), s)
		var th := sin(PI * s) * 0.42 * (1.0 - out)
		var c := Vector2(-size.x * 0.22 * face, 0)
		outer.append(c + Vector2(cos(an) * face, sin(an)) * r)
		inner.append(c + Vector2(cos(an) * face, sin(an)) * r * (1.0 - th))
	inner.reverse()
	var pts := outer + inner
	if out > 0.95 or f <= 0.0:
		return
	draw_polyline(outer, Color(col, 0.35 * (1.0 - out)), 26.0)
	draw_polyline(outer, Color(ink, 1.0 - out), 12.0)
	if not Geometry2D.triangulate_polygon(pts).is_empty():
		draw_colored_polygon(pts, Color(PALE, 1.0 - out))
	draw_polyline(outer, Color(col, 1.0 - out), 5.0, true)
