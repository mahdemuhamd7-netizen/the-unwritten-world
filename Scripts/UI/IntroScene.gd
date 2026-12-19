class_name IntroScene
extends Control
## The opening of a new journey: five painted moments that tell where the world came from, before
## the hero takes his first step. Drawn in the game itself from the game's own art, so it is sharp on
## every screen. The narration is typed out in the chosen language (Arabic or English).
## Tap to finish the line or go to the next moment; the skip diamond ends it at once.
##   1. The Writer's quill writes a city onto a blank page.
##   2. The quill stops mid-line; the last line is left unfinished, ink dripping.
##   3. Everything erased sinks below into dark water.
##   4. From the last drop on the nib, the hero is born and opens his eye.
##   5. He looks out over the city: the title.

signal finished

const LINES := [
	["في البدء، كتب الكاتب مدينة.", "In the beginning, the Writer wrote a city."],
	["ثم توقّف… وترك السطر الأخير بلا نهاية.", "Then he stopped... and left the last line unfinished."],
	["وكل ما مُحي منها نزل إلى الأسفل، وغرق في الحبر.", "And all that was erased sank below, and drowned in ink."],
	["ومن آخر قطرة بقيت في القلم… وُلد مِداد.", "And from the last drop left in the pen... Midad was born."],
	["ليُكمل ما لم يُكتب… أو ليتركه حرّاً.", "To finish what was never written... or to leave it free."],
]
const DURATION := [7.0, 6.5, 6.5, 6.5, 7.5]
const PARCH := Color(0.93, 0.88, 0.76)
const INK := Color(0.08, 0.07, 0.15)

var _i := 0
var _t := 0.0
var _far: Texture2D
var _title: Texture2D
var _hero: Array[Texture2D] = []
var _skip: Button
var _done := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_far = ArtLibrary.texture("Environment/CityOfMargins/bg_far.png")
	_title = ArtLibrary.texture("UI/title_bg.png")
	_hero = ArtLibrary.frames("Characters/Midad", "idle")
	var safe := UIStyle.safe_margins(get_viewport())
	_skip = Button.new()
	_skip.text = "Skip" if Lang.is_english() else "تخطٍّ"
	_skip.add_theme_font_size_override("font_size", 28)
	_skip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_skip.offset_left = -200 - safe.z
	_skip.offset_top = safe.y + 10
	_skip.offset_right = -24 - safe.z
	_skip.offset_bottom = safe.y + 80
	_skip.pressed.connect(_finish)
	add_child(_skip)
	AudioManager.play_music("city_of_margins")


func _gui_input(event: InputEvent) -> void:
	var tap: bool = (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed)
	if not tap:
		return
	var line := _line()
	if _t * 32.0 < line.length():
		_t = line.length() / 32.0 + 0.01      # finish typing the line
	else:
		_next()


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	if _t >= DURATION[_i]:
		_next()
	queue_redraw()


func _next() -> void:
	_i += 1
	_t = 0.0
	if _i >= LINES.size():
		_finish()
	else:
		AudioManager.play("write_0", 0.8, -8.0)


func _finish() -> void:
	if _done:
		return
	_done = true
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.6)
	tw.tween_callback(func() -> void:
		finished.emit()
		queue_free())


func _line() -> String:
	return String(LINES[mini(_i, LINES.size() - 1)][1 if Lang.is_english() else 0])


func _draw() -> void:
	var v := size
	var k := clampf(_t / DURATION[_i], 0.0, 1.0)
	match _i:
		0: _scene_writing(v, k)
		1: _scene_unfinished(v, k)
		2: _scene_sinking(v, k)
		3: _scene_birth(v, k)
		_: _scene_title(v, k)
	# fade in and out at the edges of each moment
	var edge := minf(_t / 0.8, (DURATION[_i] - _t) / 0.6)
	if edge < 1.0:
		draw_rect(Rect2(Vector2.ZERO, v), Color(0.02, 0.02, 0.05, 1.0 - clampf(edge, 0.0, 1.0)))
	_narration(v)


## A parchment page; the quill writes the city in ink, one stroke after another, left to right.
func _scene_writing(v: Vector2, k: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, v), PARCH)
	_paper_grain(v)
	var tip := _skyline(v, clampf(k * 1.2, 0.0, 1.0), INK)
	_quill(tip + Vector2(0, sin(_t * 14.0) * 3.0))


## Night falls on the page; the written city pales; the last line stops halfway and drips.
func _scene_unfinished(v: Vector2, k: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, v), PARCH.lerp(Color(0.06, 0.06, 0.14), clampf(k * 1.4, 0.0, 0.9)))
	_skyline(v, 1.0, INK.lerp(PARCH, clampf(k * 1.4, 0.0, 0.8)))
	var y := v.y * 0.72
	var x0 := v.x * 0.18
	var x1 := lerpf(x0, v.x * 0.56, clampf(k * 2.2, 0.0, 1.0))
	var pts := PackedVector2Array()
	for i in range(40):
		var x := lerpf(x0, x1, i / 39.0)
		pts.append(Vector2(x, y + sin(x * 0.05) * 6.0))
	draw_polyline(pts, Color(PARCH, 0.9) if k > 0.5 else INK, 6.0, true)
	if k > 0.45:   # a drop gathers at the end of the line and falls
		var f := clampf((k - 0.45) / 0.5, 0.0, 1.0)
		var d := Vector2(x1, y + 10.0 + f * f * v.y * 0.25)
		draw_circle(d, 9.0 + 3.0 * (1.0 - f), Color(0.15, 0.14, 0.3))
		draw_line(Vector2(x1, y), d, Color(0.15, 0.14, 0.3, 1.0 - f), 4.0, true)


## The written city as ink strokes: a ground line, then towers with pointed roofs and lit windows,
## the same shapes as the city's painted towers. Draws the first [param amount] (0..1) of the
## strokes and returns where the pen is now.
func _skyline(v: Vector2, amount: float, col: Color) -> Vector2:
	var strokes: Array[PackedVector2Array] = []
	var ground := v.y * 0.66
	strokes.append(PackedVector2Array([Vector2(v.x * 0.08, ground), Vector2(v.x * 0.92, ground)]))
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var x := v.x * 0.1
	while x < v.x * 0.86:
		var w := rng.randf_range(50, 95)
		var h := rng.randf_range(0.14, 0.4) * v.y
		var roof := w * rng.randf_range(0.6, 1.1)
		var l := x
		var r := x + w
		strokes.append(PackedVector2Array([Vector2(l, ground), Vector2(l, ground - h), Vector2(l - 8, ground - h),
			Vector2((l + r) * 0.5, ground - h - roof), Vector2(r + 8, ground - h), Vector2(r, ground - h), Vector2(r, ground)]))
		for wy in range(int(h / 70.0)):   # windows: short arched strokes
			var cy := ground - 40.0 - wy * 70.0
			strokes.append(PackedVector2Array([Vector2((l + r) * 0.5 - 8, cy + 12), Vector2((l + r) * 0.5 - 8, cy),
				Vector2((l + r) * 0.5, cy - 8), Vector2((l + r) * 0.5 + 8, cy), Vector2((l + r) * 0.5 + 8, cy + 12)]))
		x = r + rng.randf_range(14, 40)
	var total := 0.0
	for st in strokes:
		for i in range(st.size() - 1):
			total += st[i].distance_to(st[i + 1])
	var left := total * amount
	var pen := strokes[0][0]
	for st in strokes:
		if left <= 0.0:
			break
		var part := PackedVector2Array([st[0]])
		for i in range(st.size() - 1):
			var seg := st[i].distance_to(st[i + 1])
			if left >= seg:
				part.append(st[i + 1])
				left -= seg
			else:
				part.append(st[i].lerp(st[i + 1], left / seg))
				left = 0.0
				break
		draw_polyline(part, col, 5.0, true)
		pen = part[part.size() - 1]
	return pen


## Deep ink water: shapes of erased houses and letters sink slowly and fade.
func _scene_sinking(v: Vector2, k: float) -> void:
	for i in range(12):   # a cold gradient, darker downward
		var y0 := v.y * i / 12.0
		draw_rect(Rect2(0, y0, v.x, v.y / 12.0 + 1.0), Color(0.06, 0.14, 0.2).lerp(Color(0.01, 0.02, 0.05), i / 11.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in range(26):
		var x := rng.randf_range(0.05, 0.95) * v.x
		var sp := rng.randf_range(0.35, 1.0)
		var y := fmod(rng.randf() * v.y + (_t * 60.0 * sp), v.y * 1.2) - v.y * 0.1
		var a := 0.55 * (1.0 - y / v.y)
		var w := rng.randf_range(30, 90)
		if i % 3 == 0:   # a falling house: a box with a pointed roof
			draw_colored_polygon(PackedVector2Array([Vector2(x - w * 0.4, y), Vector2(x, y - w * 0.5), Vector2(x + w * 0.4, y),
				Vector2(x + w * 0.4, y + w * 0.6), Vector2(x - w * 0.4, y + w * 0.6)]), Color(0.55, 0.75, 0.8, a))
		else:            # a falling stroke of writing
			draw_arc(Vector2(x, y), w * 0.4, rng.randf() * TAU, rng.randf() * TAU + 2.0, 12, Color(0.75, 0.88, 0.9, a), 4.0, true)
	# light from above, fading as everything sinks
	draw_rect(Rect2(0, 0, v.x, v.y * 0.25), Color(0.7, 0.9, 1.0, 0.08 * (1.0 - k)))


## The nib in the dark; a drop falls, lands, rises into the hero, and his eye opens.
func _scene_birth(v: Vector2, k: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, v), Color(0.03, 0.03, 0.08))
	var c := Vector2(v.x * 0.5, v.y * 0.6)
	draw_circle(c + Vector2(0, 40), 260.0, Color(0.95, 0.75, 0.4, 0.05 + 0.08 * k))
	_quill(Vector2(c.x + 30, v.y * 0.12), 1.4)
	if k < 0.35:
		var f := k / 0.35
		draw_circle(Vector2(c.x, lerpf(v.y * 0.2, c.y + 120.0, f * f)), 14.0, Color(0.12, 0.11, 0.26))
	else:
		var g := clampf((k - 0.35) / 0.4, 0.0, 1.0)
		draw_circle(c + Vector2(0, 120), 160.0 * g, Color(0.12, 0.11, 0.26, 0.25 * (1.0 - g)))
		if not _hero.is_empty():
			var tex := _hero[int(_t * 8.0) % _hero.size()]
			var s := 1.2
			var sz := Vector2(tex.get_width(), tex.get_height()) * s
			draw_texture_rect(tex, Rect2(c.x - sz.x * 0.5, c.y + 150.0 - sz.y * (0.5 + 0.43 * g), sz.x, sz.y), false, Color(1, 1, 1, g))
		if k > 0.8:   # the eye opens: a bloom of light
			var e := (k - 0.8) / 0.2
			draw_circle(c + Vector2(28, -112), 90.0 * e, Color(1.0, 0.95, 0.8, 0.25 * (1.0 - e)))


## The title painting, slowly drifting, with the game's name.
func _scene_title(v: Vector2, k: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, v), Color(0.03, 0.04, 0.1))
	if _title != null:
		var s := maxf(v.x / _title.get_width(), v.y / _title.get_height()) * (1.06 + 0.04 * k)
		var sz := Vector2(_title.get_width(), _title.get_height()) * s
		draw_texture_rect(_title, Rect2((v - sz) * 0.5 + Vector2(-30.0 * k, 0), sz), false)
	draw_rect(Rect2(Vector2.ZERO, v), Color(0.02, 0.02, 0.06, 0.35))
	var font := get_theme_default_font()
	var a := clampf((k - 0.15) / 0.3, 0.0, 1.0)
	draw_string_outline(font, Vector2(0, v.y * 0.3), "THE UNWRITTEN WORLD", HORIZONTAL_ALIGNMENT_CENTER, v.x, 88, 12, Color(0.02, 0.02, 0.06, a))
	draw_string(font, Vector2(0, v.y * 0.3), "THE UNWRITTEN WORLD", HORIZONTAL_ALIGNMENT_CENTER, v.x, 88, Color(UIStyle.PALE, a))
	draw_string(font, Vector2(0, v.y * 0.3 + 70), "العالم غير المكتوب", HORIZONTAL_ALIGNMENT_CENTER, v.x, 46, Color(UIStyle.GOLD, a))


## The narration line at the bottom, typed out, on a soft dark band with a gold rule.
func _narration(v: Vector2) -> void:
	var line := _line()
	var n := mini(line.length(), int(_t * 32.0))
	var band := Rect2(0, v.y * 0.8, v.x, v.y * 0.2)
	draw_rect(band, Color(0.02, 0.02, 0.06, 0.55))
	draw_line(Vector2(v.x * 0.3, band.position.y), Vector2(v.x * 0.7, band.position.y), Color(UIStyle.GOLD, 0.6), 2.0)
	UIStyle.bead(self, Vector2(v.x * 0.5, band.position.y), 7.0)
	var font := get_theme_default_font()
	var text := line.substr(0, n)
	draw_string_outline(font, Vector2(0, band.position.y + band.size.y * 0.55), text, HORIZONTAL_ALIGNMENT_CENTER, v.x, 46, 10, Color(0.02, 0.02, 0.06))
	draw_string(font, Vector2(0, band.position.y + band.size.y * 0.55), text, HORIZONTAL_ALIGNMENT_CENTER, v.x, 46, UIStyle.PALE)
	for d in range(LINES.size()):   # which moment we are in
		var p := Vector2(v.x * 0.5 + (d - 2) * 28.0, v.y - 34.0)
		UIStyle.bead(self, p, 6.0 if d == _i else 4.0, UIStyle.GOLD if d == _i else Color(UIStyle.GOLD, 0.35))


func _paper_grain(v: Vector2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in range(140):
		var p := Vector2(rng.randf() * v.x, rng.randf() * v.y)
		draw_line(p, p + Vector2(rng.randf_range(10, 60), rng.randf_range(-2, 2)), Color(0.55, 0.45, 0.3, 0.06), 2.0)
	draw_rect(Rect2(Vector2.ZERO, v), Color(0.45, 0.33, 0.18, 0.08), false, 60.0)


## The Writer's quill: a long feather with a dark nib.
func _quill(tip: Vector2, s := 1.0) -> void:
	var dir := Vector2(0.45, -1.0).normalized()
	var n := dir.orthogonal()
	var end := tip + dir * 260.0 * s
	var vane := PackedVector2Array()
	for i in range(13):
		var t := i / 12.0
		vane.append(tip.lerp(end, 0.2 + 0.8 * t) + n * sin(t * PI) * 34.0 * s)
	for i in range(12, -1, -1):
		var t := i / 12.0
		vane.append(tip.lerp(end, 0.2 + 0.8 * t) - n * sin(t * PI) * 22.0 * s)
	draw_colored_polygon(vane, Color(0.96, 0.93, 0.85))
	var rim := vane.duplicate()
	rim.append(vane[0])
	draw_polyline(rim, INK, 3.0, true)
	draw_line(tip, end, Color(0.5, 0.42, 0.3), 3.0, true)
	draw_colored_polygon(PackedVector2Array([tip, tip + dir * 40.0 * s + n * 7.0 * s, tip + dir * 40.0 * s - n * 7.0 * s]), INK)
