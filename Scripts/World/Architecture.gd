class_name Architecture
extends Node2D
## The kingdom the Writer wrote, standing behind the play: every room is set inside built stone, not
## an empty cave. A back wall of the region's masonry carries a rhythm of buttressed columns with
## pointed arches between them; some arches hold a lit window (warm lamplight that breathes), some a
## hanging banner in the region's colour, some a chained lantern. Tall rooms get a second storey of
## arches and a gallery rail. Everything is drawn once, sunk toward the fog colour so the gameplay
## layer stays the clearest thing on screen (art bible: depth layers). Seeded by the room id, so a
## room always looks the same.

const INK := Color(0.035, 0.025, 0.06)
const LAMP := Color(1.0, 0.81, 0.48)
const T := 96.0

var room_size := Vector2.ZERO
var region := "city"
var seed_text := ""
var solids: Array[Rect2] = []
var _stone := Color(0.2, 0.18, 0.3)
var _banner := Color(0.5, 0.2, 0.25)
var _glows: Array[Vector2] = []
var _glow_node: Node2D


func _ready() -> void:
	z_index = -4   # behind the rock (0) and every creature, in front of the painted parallax
	var look: Array = RegionLook.FOLIAGE.get(region, RegionLook.FOLIAGE["city"])
	var dark := Color(String(look[1]))
	var light := Color(String(look[2]))
	_stone = dark.lerp(light, 0.22).lerp(Color(0.16, 0.17, 0.24), 0.45)
	_banner = light.lerp(Color(0.55, 0.12, 0.16), 0.55).darkened(0.25)
	_glow_node = Node2D.new()
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow_node.material = mat
	_glow_node.draw.connect(_draw_glows)
	add_child(_glow_node)
	var tw := _glow_node.create_tween().set_loops()
	tw.tween_property(_glow_node, "modulate:a", 0.75, 1.7).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_glow_node, "modulate:a", 1.0, 2.3).set_trans(Tween.TRANS_SINE)


func _rng() -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash(seed_text)
	return r


## The floor the architecture stands on: the lowest open top that spans the room's middle.
func _floor_y() -> float:
	var best := room_size.y
	for r in solids:
		if r.size.x > room_size.x * 0.3 and r.position.y > room_size.y * 0.45:
			best = minf(best, r.position.y)
	return best


func _draw() -> void:
	if room_size == Vector2.ZERO:
		return
	var r := _rng()
	var floor_y := _floor_y()
	var top := T * 1.0
	var bay := T * r.randf_range(5.0, 7.0)   # one arch bay
	var n := int(ceil(room_size.x / bay)) + 1
	var wall := Color(_stone, 0.55)
	var deep := Color(_stone.darkened(0.45), 0.6)
	var high := room_size.y > T * 18.0
	var storeys: Array[Vector2] = [Vector2(top, floor_y)]
	if high:   # tall rooms are a hall of two storeys with a gallery between
		var mid := lerpf(top, floor_y, 0.48)
		storeys = [Vector2(top, mid), Vector2(mid, floor_y)]
	for s in storeys:
		var y0 := s.x
		var y1 := s.y
		var h := y1 - y0
		# the back wall of the storey, with faint courses of masonry
		draw_rect(Rect2(0, y0, room_size.x, h), wall)
		var course := T * 0.55
		var y := y0 + course
		var row := 0
		while y < y1:
			draw_line(Vector2(0, y), Vector2(room_size.x, y), Color(INK, 0.12), 2.0)
			var off := (row % 2) * T * 0.6
			var x := off
			while x < room_size.x:
				draw_line(Vector2(x, y - course), Vector2(x, y), Color(INK, 0.08), 2.0)
				x += T * 1.2
			y += course
			row += 1
		for i in range(n):
			var cx := i * bay
			_column(cx, y0, y1, r)
			if i < n - 1:
				_arch(cx + T * 0.45, cx + bay - T * 0.45, y0, y1, r)
		if s != storeys[storeys.size() - 1]:   # the gallery rail between storeys
			draw_rect(Rect2(0, y1 - T * 0.18, room_size.x, T * 0.36), Color(_stone.darkened(0.2), 0.7))
			var x2 := 0.0
			while x2 < room_size.x:
				draw_rect(Rect2(x2, y1 - T * 0.7, T * 0.1, T * 0.55), Color(_stone.darkened(0.25), 0.6))
				x2 += T * 0.45
	# deep shadow pooled at the floor and under the ceiling, so the wall sits back in the dark
	draw_rect(Rect2(0, floor_y - T * 1.2, room_size.x, T * 1.2), Color(INK, 0.25))
	draw_rect(Rect2(0, top, room_size.x, T * 0.8), Color(INK, 0.3))
	_glow_node.queue_redraw()


func _column(cx: float, y0: float, y1: float, r: RandomNumberGenerator) -> void:
	var w := T * 0.9
	var base := Color(_stone.darkened(0.2), 0.8)
	draw_rect(Rect2(cx - w * 0.5, y0, w, y1 - y0), base)
	draw_rect(Rect2(cx - w * 0.5, y0, w * 0.22, y1 - y0), Color(_stone.lightened(0.08), 0.35))   # lit edge
	draw_rect(Rect2(cx + w * 0.28, y0, w * 0.22, y1 - y0), Color(INK, 0.3))                      # shadow edge
	# plinth and capital
	draw_rect(Rect2(cx - w * 0.7, y1 - T * 0.5, w * 1.4, T * 0.5), Color(_stone.darkened(0.3), 0.85))
	draw_rect(Rect2(cx - w * 0.7, y0 + T * 0.2, w * 1.4, T * 0.3), Color(_stone.darkened(0.3), 0.85))
	# a few cracks
	for k in range(2):
		var y := r.randf_range(y0 + T, y1 - T)
		draw_polyline(PackedVector2Array([Vector2(cx - w * 0.3, y), Vector2(cx - w * 0.05, y + 18), Vector2(cx + w * 0.1, y + 10)]), Color(INK, 0.35), 2.0, true)


func _arch(x0: float, x1: float, y0: float, y1: float, r: RandomNumberGenerator) -> void:
	var w := x1 - x0
	var spring := y0 + (y1 - y0) * 0.35   # where the arch springs from the columns
	# the pointed opening: two arcs meeting at a peak
	var pts := PackedVector2Array()
	var peak := Vector2((x0 + x1) * 0.5, y0 + T * 0.7)
	for k in range(9):
		var t := float(k) / 8.0
		pts.append(Vector2(x0, spring).lerp(Vector2(x0 + w * 0.12, peak.y + T * 0.6), t * t).lerp(peak, t * t * t))
	for k in range(9):
		var t := 1.0 - float(k) / 8.0
		pts.append(Vector2(x1, spring).lerp(Vector2(x1 - w * 0.12, peak.y + T * 0.6), t * t).lerp(peak, t * t * t))
	pts.append(Vector2(x1, y1))
	pts.append(Vector2(x0, y1))
	draw_colored_polygon(pts, Color(INK, 0.32))
	var rim := pts.slice(0, 18)
	draw_polyline(rim, Color(_stone.lightened(0.1), 0.4), 5.0, true)
	var what := r.randf()
	var cx := (x0 + x1) * 0.5
	if what < 0.45:   # a tall lit window with tracery
		var wy0 := peak.y + T * 0.9
		var wy1 := spring + (y1 - spring) * 0.35
		var ww := w * 0.28
		var win := PackedVector2Array([Vector2(cx - ww, wy1), Vector2(cx - ww, wy0 + ww), Vector2(cx, wy0), Vector2(cx + ww, wy0 + ww), Vector2(cx + ww, wy1)])
		draw_colored_polygon(win, Color(LAMP.darkened(0.35), 0.55))
		draw_line(Vector2(cx, wy0), Vector2(cx, wy1), Color(INK, 0.7), 4.0)
		draw_line(Vector2(cx - ww, (wy0 + wy1) * 0.5), Vector2(cx + ww, (wy0 + wy1) * 0.5), Color(INK, 0.7), 4.0)
		draw_polyline(win + PackedVector2Array([win[0]]), Color(INK, 0.8), 4.0, true)
		_glows.append(Vector2(cx, (wy0 + wy1) * 0.5))
	elif what < 0.75:   # a hanging banner, torn at the foot
		var bw := w * 0.26
		var by0 := peak.y + T * 0.8
		var by1 := by0 + (y1 - by0) * r.randf_range(0.35, 0.55)
		draw_line(Vector2(cx - bw * 0.7, by0), Vector2(cx + bw * 0.7, by0), Color(INK, 0.8), 5.0)
		var ban := PackedVector2Array([Vector2(cx - bw * 0.5, by0), Vector2(cx + bw * 0.5, by0), Vector2(cx + bw * 0.5, by1),
			Vector2(cx + bw * 0.15, by1 - T * 0.35), Vector2(cx - bw * 0.1, by1 - T * 0.1), Vector2(cx - bw * 0.5, by1 - T * 0.4)])
		draw_colored_polygon(ban, Color(_banner, 0.8))
		draw_line(Vector2(cx - bw * 0.35, by0 + T * 0.2), Vector2(cx - bw * 0.35, by1 - T * 0.5), Color(LAMP, 0.35), 3.0)
		# the Writer's mark on every banner: a quill nib
		var m := Vector2(cx, by0 + (by1 - by0) * 0.4)
		draw_colored_polygon(PackedVector2Array([m + Vector2(0, -T * 0.35), m + Vector2(T * 0.14, 0), m + Vector2(0, T * 0.3), m + Vector2(-T * 0.14, 0)]), Color(LAMP, 0.55))
	else:   # a lantern on a chain
		var ly := spring + r.randf_range(0.0, T * 1.5)
		var y := peak.y + T * 0.6
		while y < ly - 8.0:
			draw_arc(Vector2(cx, y), 5.0, 0, TAU, 8, Color(INK, 0.7), 2.0)
			y += 12.0
		draw_rect(Rect2(cx - 14, ly, 28, 36), Color(INK, 0.85))
		draw_rect(Rect2(cx - 9, ly + 6, 18, 24), Color(LAMP, 0.85))
		_glows.append(Vector2(cx, ly + 18))


func _draw_glows() -> void:
	for g in _glows:
		for k in range(4):
			_glow_node.draw_circle(g, 30.0 + k * 34.0, Color(LAMP, 0.07 - k * 0.012))
