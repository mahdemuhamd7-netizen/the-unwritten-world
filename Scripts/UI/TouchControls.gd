class_name TouchControls
extends Control
## Floating virtual stick (left side) and touch buttons (right side). Multi-touch.
## Size, opacity and positions are adjustable and saved. Hidden while a gamepad is connected.
## Presses the same Input actions as keyboard and gamepad (see MobileInputManager).

const STICK_R := 120.0
const DEFAULTS := {
	"jump": {"pos": Vector2(0.9, 0.8), "r": 105.0, "label": "قفز", "action": "jump"},
	"attack": {"pos": Vector2(0.77, 0.87), "r": 82.0, "label": "ضرب", "action": "attack"},
	"read": {"pos": Vector2(0.79, 0.63), "r": 82.0, "label": "قراءة", "action": "read"},
	"cycle": {"pos": Vector2(0.93, 0.55), "r": 58.0, "label": "نوع", "action": "cycle_type"},
	"map": {"pos": Vector2(0.93, 0.33), "r": 50.0, "label": "خريطة", "action": "map"},
}

var editing := false
var stick_finger := -1
var stick_origin := Vector2.ZERO
var stick_pos := Vector2.ZERO
var _finger_button := {}   # touch index -> button btn
var _edit_drag := {}       # touch index -> button btn


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	var want := bool(SettingsManager.get_value("show_touch_controls", true)) and not MobileInputManager.has_gamepad()
	if visible != want:
		visible = want
		if not want:
			_release_all()
	queue_redraw()


func ui_scale() -> float:
	return float(SettingsManager.get_value("button_scale", 1.0))


func button_center(btn: String) -> Vector2:
	var layout: Dictionary = SettingsManager.get_value("layout", {})
	var p: Vector2 = DEFAULTS[btn]["pos"]
	if layout.has(btn):
		var v: Array = layout[btn]
		p = Vector2(float(v[0]), float(v[1]))
	return p * size


func button_radius(btn: String) -> float:
	return float(DEFAULTS[btn]["r"]) * ui_scale()


func _button_at(pos: Vector2) -> String:
	for btn in DEFAULTS.keys():
		if pos.distance_to(button_center(btn)) <= button_radius(btn) * 1.15:
			return btn
	return ""


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			_press(t.index, t.position)
		else:
			_release(t.index)
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		_drag(d.index, d.position)


func _press(index: int, pos: Vector2) -> void:
	var btn := _button_at(pos)
	if editing:
		if btn != "":
			_edit_drag[index] = btn
			get_viewport().set_input_as_handled()
		return
	if get_tree().paused:
		return
	if btn != "":
		_finger_button[index] = btn
		Input.action_press(DEFAULTS[btn]["action"])
		get_viewport().set_input_as_handled()
		return
	if pos.x < size.x * 0.42 and stick_finger == -1 and not SeamManager.reading:
		stick_finger = index
		stick_origin = pos
		stick_pos = pos
		get_viewport().set_input_as_handled()


func _release(index: int) -> void:
	if _edit_drag.has(index):
		var btn: String = _edit_drag[index]
		_edit_drag.erase(index)
		var layout: Dictionary = SettingsManager.get_value("layout", {}).duplicate()
		var c := button_center(btn) / size
		layout[btn] = [c.x, c.y]
		SettingsManager.set_value("layout", layout)
		get_viewport().set_input_as_handled()
		return
	if _finger_button.has(index):
		Input.action_release(DEFAULTS[_finger_button[index]]["action"])
		_finger_button.erase(index)
		get_viewport().set_input_as_handled()
	if index == stick_finger:
		stick_finger = -1
		_set_axis("move_left", "move_right", 0.0)
		_set_axis("move_up", "move_down", 0.0)
		get_viewport().set_input_as_handled()


func _drag(index: int, pos: Vector2) -> void:
	if _edit_drag.has(index):
		var btn: String = _edit_drag[index]
		var layout: Dictionary = SettingsManager.data.get("layout", {})
		var n := Vector2(clampf(pos.x / size.x, 0.05, 0.95), clampf(pos.y / size.y, 0.08, 0.95))
		layout[btn] = [n.x, n.y]
		SettingsManager.data["layout"] = layout
		get_viewport().set_input_as_handled()
		return
	if index == stick_finger:
		stick_pos = pos
		var v := (stick_pos - stick_origin) / (STICK_R * ui_scale())
		if v.length() > 1.0:
			# the base follows the thumb so the stick never "sticks"
			stick_origin = stick_pos - v.normalized() * STICK_R * ui_scale()
			v = v.normalized()
		_set_axis("move_left", "move_right", v.x)
		_set_axis("move_up", "move_down", v.y)
		get_viewport().set_input_as_handled()


func _set_axis(neg: String, pos: String, value: float) -> void:
	if value < -0.2:
		Input.action_press(neg, minf(1.0, -value * 1.25))
		Input.action_release(pos)
	elif value > 0.2:
		Input.action_press(pos, minf(1.0, value * 1.25))
		Input.action_release(neg)
	else:
		Input.action_release(neg)
		Input.action_release(pos)


func _release_all() -> void:
	for idx in _finger_button.keys():
		Input.action_release(DEFAULTS[_finger_button[idx]]["action"])
	_finger_button.clear()
	stick_finger = -1
	_set_axis("move_left", "move_right", 0.0)
	_set_axis("move_up", "move_down", 0.0)


func reset_layout() -> void:
	SettingsManager.set_value("layout", {})


## Look matches the art direction: dark indigo glass discs, a gold rim, pale gold glyphs drawn in
## code (so they stay sharp at any button size), and a quick shrink-and-glow when pressed.
const GLASS := Color(0.08, 0.07, 0.19)
const GOLD := Color(0.96, 0.77, 0.34)
const PALE := Color(1.0, 0.95, 0.82)


func _draw() -> void:
	var alpha := float(SettingsManager.get_value("button_opacity", 0.55))
	var font := get_theme_default_font()
	var s := ui_scale()
	# stick: a faint ring where the thumb landed, a gold-rimmed knob, and a pointer toward the push
	var active := stick_finger != -1
	var base := stick_origin if active else Vector2(size.x * 0.13, size.y * 0.75)
	var R := STICK_R * s
	draw_circle(base, R, Color(GLASS, alpha * (0.55 if active else 0.3)))
	draw_arc(base, R, 0.0, TAU, 48, Color(GOLD, alpha * (0.9 if active else 0.45)), 3.0)
	draw_arc(base, R * 0.62, 0.0, TAU, 40, Color(GOLD, alpha * 0.18), 2.0)
	var knob := stick_pos if active else base
	if active and knob.distance_to(base) > 8.0:
		var dir := (knob - base).normalized()
		draw_arc(base, R + 6.0, dir.angle() - 0.4, dir.angle() + 0.4, 12, Color(GOLD, minf(1.0, alpha + 0.4)), 6.0)
	draw_circle(knob, 46.0 * s, Color(GLASS, minf(1.0, alpha + 0.25)))
	draw_arc(knob, 46.0 * s, 0.0, TAU, 40, Color(GOLD, minf(1.0, alpha + 0.3)), 4.0)
	draw_circle(knob + Vector2(-12, -12) * s, 9.0 * s, Color(PALE, alpha * 0.5))
	for btn in DEFAULTS.keys():
		var c := button_center(btn)
		var pressed := _finger_button.values().has(btn)
		var r := button_radius(btn) * (0.92 if pressed else 1.0)
		var rim := GOLD
		if btn == "cycle":
			rim = WorldPhysics.KIND_COLORS[SeamManager.current_kind].lightened(0.25)
		var lit: bool = pressed or (btn == "read" and bool(SeamManager.reading))
		if lit:
			draw_circle(c, r + 14.0, Color(rim, 0.22))
		draw_circle(c, r, Color(GLASS, minf(1.0, alpha + (0.25 if lit else 0.1))))
		draw_arc(c, r, 0.0, TAU, 48, Color(rim, minf(1.0, alpha + 0.35)), 5.0 if not editing else 8.0)
		draw_arc(c, r - 9.0, PI * 1.1, PI * 1.6, 12, Color(PALE, alpha * 0.35), 3.0)   # glass glint
		_glyph(btn, c, r, Color(rim.lerp(PALE, 0.5), minf(1.0, alpha + 0.45)))
		var label: String = DEFAULTS[btn]["label"]
		draw_string(font, c + Vector2(-r, r + 26.0 * s), label, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, int(20.0 * s), Color(PALE, minf(1.0, alpha + 0.2)))
	if editing:
		draw_string(font, Vector2(0, size.y * 0.12), "اسحب الأزرار إلى المكان الذي يريحك، ثم اضغط إنهاء", HORIZONTAL_ALIGNMENT_CENTER, size.x, 36, PALE)


## A simple line glyph per button, drawn at the button's size.
func _glyph(btn: String, c: Vector2, r: float, col: Color) -> void:
	var k := r / 100.0
	var w := maxf(3.0, 7.0 * k)
	match btn:
		"jump":   # two rising chevrons
			for i in range(2):
				var y := c.y + (14.0 - i * 26.0) * k
				draw_polyline(PackedVector2Array([Vector2(c.x - 30 * k, y + 14 * k), Vector2(c.x, y - 16 * k), Vector2(c.x + 30 * k, y + 14 * k)]), col, w, true)
		"attack":   # a sword: blade, star guard, grip
			var a := Vector2(c.x - 30 * k, c.y + 30 * k)
			var b := Vector2(c.x + 34 * k, c.y - 34 * k)
			draw_line(a.lerp(b, 0.28), b, col, w, true)
			var g := a.lerp(b, 0.28)
			var n := (b - a).normalized().orthogonal()
			draw_line(g + n * 16 * k, g - n * 16 * k, col, w, true)
			draw_line(a, g, col, w * 1.3, true)
		"read":   # an eye: the hero's single eye
			draw_arc(c + Vector2(0, 22 * k), 40 * k, PI * 1.18, PI * 1.82, 16, col, w, true)
			draw_arc(c - Vector2(0, 22 * k), 40 * k, PI * 0.18, PI * 0.82, 16, col, w, true)
			draw_circle(c, 11 * k, col)
		"cycle":   # three linked rings: the three relations
			for i in range(3):
				var ang := -PI / 2.0 + i * TAU / 3.0
				draw_arc(c + Vector2(cos(ang), sin(ang)) * 16 * k, 14 * k, 0.0, TAU, 16, col, w * 0.7, true)
		"map":   # a folded map
			var pts := PackedVector2Array([Vector2(c.x - 30 * k, c.y - 20 * k), Vector2(c.x - 10 * k, c.y - 28 * k), Vector2(c.x + 10 * k, c.y - 20 * k),
				Vector2(c.x + 30 * k, c.y - 28 * k), Vector2(c.x + 30 * k, c.y + 22 * k), Vector2(c.x + 10 * k, c.y + 30 * k),
				Vector2(c.x - 10 * k, c.y + 22 * k), Vector2(c.x - 30 * k, c.y + 30 * k), Vector2(c.x - 30 * k, c.y - 20 * k)])
			draw_polyline(pts, col, w * 0.8, true)
			draw_line(Vector2(c.x - 10 * k, c.y - 28 * k), Vector2(c.x - 10 * k, c.y + 22 * k), col, w * 0.6, true)
			draw_line(Vector2(c.x + 10 * k, c.y - 20 * k), Vector2(c.x + 10 * k, c.y + 30 * k), col, w * 0.6, true)
