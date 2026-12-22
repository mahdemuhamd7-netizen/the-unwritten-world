class_name BossShow
extends Node2D
## The staging around a region boss, drawn over the arena: the two bars of his entrance, the rings of
## his roar, the light that tears him open, the dark of some second phases, and the gold rain after.

var boss: GrandBoss
var dark := 0.0
var beams := false
var gold := 0.0
var _dark := 0.0
var _bars := 0.0
var _bars_to := 0.0
var _t := 0.0
var _rings: Array = []       ## [centre, age]
var _layer: CanvasLayer
var _frame: Control
var _veil: Sprite2D


func _ready() -> void:
	top_level = true
	z_index = 60
	_layer = CanvasLayer.new()
	_layer.layer = 8        # over the world, under the health and the buttons
	add_child(_layer)
	_frame = Control.new()
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frame.draw.connect(_draw_bars)
	_layer.add_child(_frame)
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0.02, 0))
	g.set_color(1, Color(0, 0, 0.02, 1))
	g.add_point(0.16, Color(0, 0, 0.02, 0.0))
	g.add_point(0.42, Color(0, 0, 0.02, 0.8))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	_veil = Sprite2D.new()   # a pool of light that goes with the hero
	_veil.texture = tex
	_veil.scale = Vector2(20, 20)
	_veil.top_level = true
	_veil.z_index = 52       # under every sign of danger, which burn through it
	_veil.visible = false
	add_child(_veil)


func bars(on: bool) -> void:
	_bars_to = 1.0 if on else 0.0


func ring(at: Vector2, delay := 0.0) -> void:
	_rings.append([at, -delay])


func _process(delta: float) -> void:
	_t += delta
	_bars = move_toward(_bars, _bars_to, delta * 3.2)
	_dark = move_toward(_dark, dark, delta * 0.8)
	_veil.visible = _dark > 0.01
	_veil.modulate.a = _dark
	_veil.global_position = boss.hero_pos()
	for r: Array in _rings:
		r[1] += delta
	_rings = _rings.filter(func(r: Array) -> bool: return float(r[1]) < 0.75)
	if gold > 0.0:
		gold -= delta
	_frame.visible = _bars > 0.0
	_frame.queue_redraw()
	queue_redraw()


func _draw_bars() -> void:
	var h := _frame.size.y * 0.085 * smoothstep(0.0, 1.0, _bars)
	for y: float in [0.0, _frame.size.y - h]:
		_frame.draw_rect(Rect2(0, y, _frame.size.x, h), Color(0.012, 0.01, 0.025))
	for i in range(24):   # a torn inner edge, not a ruler's
		var x := _frame.size.x * i / 23.0
		_frame.draw_circle(Vector2(x, h), 10.0 + 6.0 * sin(i * 2.3), Color(0.012, 0.01, 0.025, _bars))
		_frame.draw_circle(Vector2(x, _frame.size.y - h), 10.0 + 6.0 * sin(i * 1.7), Color(0.012, 0.01, 0.025, _bars))


func _draw() -> void:
	var e := Color(String(boss.spec["e"]))
	for r: Array in _rings:
		var k := clampf(float(r[1]) / 0.75, 0.0, 1.0)
		if k <= 0.0:
			continue
		var o := 1.0 - pow(1.0 - k, 2.5)
		for i in range(3):
			draw_arc(r[0], (180.0 + i * 130.0) * 0.5 + 1100.0 * o * (1.0 - i * 0.16), 0, TAU, 64, Color(e.lightened(0.4), (1.0 - k) * (0.6 - i * 0.16)), 22.0 * (1.0 - k) + 2.0, true)
	if beams:
		for i in range(11):
			var u := Vector2.from_angle(i * TAU / 11.0 + sin(_t * 0.7 + i * 1.9) * 0.4)
			var n := u.orthogonal()
			var w := 26.0 + 20.0 * sin(_t * 9.0 + i)
			draw_polygon(PackedVector2Array([boss.position, boss.position + u * 900.0 + n * w * 2.4, boss.position + u * 900.0 - n * w * 2.4]),
				PackedColorArray([Color(1, 0.97, 0.85, 0.75), Color(e, 0.0), Color(e, 0.0)]))
	if gold > 0.0:
		for i in range(60):
			var x := boss.area.position.x + fposmod(i * 173.0 + 40.0 * sin(_t + i), boss.area.size.x)
			var y := boss.area.position.y + fposmod(i * 97.0 + _t * (120.0 + (i % 7) * 26.0), boss.area.size.y)
			var a := minf(1.0, gold) * minf(1.0, 3.5 - gold)
			draw_circle(Vector2(x, y), 9.0, Color(1.0, 0.8, 0.3, 0.14 * a))
			draw_circle(Vector2(x, y), 3.5, Color(1.0, 0.88, 0.5, a))
