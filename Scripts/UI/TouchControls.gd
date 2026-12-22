class_name TouchControls
extends Control
## Floating virtual stick (left side) and touch buttons (right side). Multi-touch.
## Size, opacity and positions are adjustable and saved. Hidden while a gamepad is connected.
## Presses the same Input actions as keyboard and gamepad (see MobileInputManager).

const STICK_R := 120.0
## Each button is placed from a screen corner ("br" bottom-right, "tr" top-right), in pixels at
## a 1080-pixel-high screen, inside the safe area. So the layout holds on every phone shape:
## 16:9, 20:9 and 21:9 phones, notches and rounded corners, and 4:3 tablets.
## The right-hand cluster is a thumb arc around the jump button, the way most phone action games
## lay it out: jump biggest in the corner, sword just left of it, reading above the sword, the
## relation switch above jump. The map is a small diamond beside the pause diamond, top-right.
const DEFAULTS := {
	"jump": {"anchor": "br", "off": Vector2(-150, -145), "r": 104.0, "label": "قفز", "action": "jump"},
	"attack": {"anchor": "br", "off": Vector2(-360, -110), "r": 88.0, "label": "سيف", "action": "attack"},
	"read": {"anchor": "br", "off": Vector2(-325, -310), "r": 74.0, "label": "قراءة", "action": "read"},
	"cycle": {"anchor": "br", "off": Vector2(-140, -355), "r": 60.0, "label": "نوع", "action": "cycle_type"},
	"map": {"anchor": "tr", "off": Vector2(-172, 48), "r": 44.0, "label": "", "action": "map"},
	"bag": {"anchor": "tr", "off": Vector2(-280, 48), "r": 44.0, "label": "", "action": "inventory"},
	"tool": {"anchor": "br", "off": Vector2(-540, -108), "r": 64.0, "label": "", "action": "tool"},
}
const LAYOUT_KEY := "layout_v5"   # saved offsets from each button's corner (the old fraction layout is ignored)

var editing := false
var stick_finger := -1
var stick_origin := Vector2.ZERO
var stick_pos := Vector2.ZERO
var _finger_button := {}   # touch index -> button btn
var _tool_hold := {}       # touch index -> [seconds held, already switched]
var _edit_drag := {}       # touch index -> button btn
var _press_time := {}      # btn -> seconds since it was last pressed (for the press pulse)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	var want := bool(SettingsManager.get_value("show_touch_controls", true)) and not MobileInputManager.has_gamepad()
	if visible != want:
		visible = want
		if not want:
			_release_all()
	for k in _press_time.keys():
		_press_time[k] = float(_press_time[k]) + delta
	for idx in _tool_hold.keys():
		var h: Array = _tool_hold[idx]
		h[0] = float(h[0]) + delta
		if not bool(h[1]) and float(h[0]) > 0.4:
			h[1] = true
			GameState.next_tool()
			MobileInputManager.buzz(20)
	queue_redraw()


## Size factor: the player's own setting times the screen's height against 1080, so buttons keep
## the same physical share of the screen on tall tablets.
func ui_scale() -> float:
	return float(SettingsManager.get_value("button_scale", 1.0)) * clampf(size.y / 1080.0, 0.85, 1.35)


func _corner(anchor: String) -> Vector2:
	var m := UIStyle.safe_margins(get_viewport())
	if anchor == "tr":
		return Vector2(size.x - m.z, m.y)
	return Vector2(size.x - m.z, size.y - m.w)


func button_center(btn: String) -> Vector2:
	var info: Dictionary = DEFAULTS[btn]
	var layout: Dictionary = SettingsManager.get_value(LAYOUT_KEY, {})
	var off: Vector2 = info["off"] * ui_scale()
	if layout.has(btn):
		var v: Array = layout[btn]
		off = Vector2(float(v[0]), float(v[1]))
	var c := _corner(String(info["anchor"])) + off
	var r := button_radius(btn)
	var m := UIStyle.safe_margins(get_viewport())   # never off screen, whatever was saved
	return Vector2(clampf(c.x, m.x + r, size.x - m.z - r), clampf(c.y, m.y + r, size.y - m.w - r))


func button_radius(btn: String) -> float:
	return float(DEFAULTS[btn]["r"]) * ui_scale()


func _button_at(pos: Vector2) -> String:
	var best := ""
	var best_d := INF
	for btn in DEFAULTS.keys():
		if (btn == "map" and not GameState.has_map) or (btn == "tool" and GameState.tools_owned.is_empty()):
			continue
		var d := pos.distance_to(button_center(btn))
		if d <= button_radius(btn) * 1.2 and d < best_d:   # the nearest button wins where two touch areas overlap
			best = btn
			best_d = d
	return best


func _stick_rest() -> Vector2:
	var m := UIStyle.safe_margins(get_viewport())
	var s := ui_scale()
	return Vector2(m.x + (STICK_R + 110.0) * s, size.y - m.w - (STICK_R + 90.0) * s)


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
	if btn == "tool":   # tap = throw on release, hold = switch belt slot (handled in _process)
		_tool_hold[index] = [0.0, false]
		_press_time[btn] = 0.0
		get_viewport().set_input_as_handled()
		return
	if btn == "read":   # a toggle, so one finger is free to draw the link
		MobileInputManager.read_latched = not MobileInputManager.read_latched
		_press_time[btn] = 0.0
		get_viewport().set_input_as_handled()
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
		var layout: Dictionary = SettingsManager.get_value(LAYOUT_KEY, {}).duplicate()
		var off := button_center(btn) - _corner(String(DEFAULTS[btn]["anchor"]))
		layout[btn] = [off.x, off.y]
		SettingsManager.set_value(LAYOUT_KEY, layout)
		get_viewport().set_input_as_handled()
		return
	if _tool_hold.has(index):
		var h: Array = _tool_hold[index]
		_tool_hold.erase(index)
		if not bool(h[1]):
			var hero := get_tree().get_first_node_in_group("player")
			if hero != null:
				hero.call("use_tool")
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
		var layout: Dictionary = SettingsManager.data.get(LAYOUT_KEY, {})
		var off := pos - _corner(String(DEFAULTS[btn]["anchor"]))
		layout[btn] = [off.x, off.y]
		SettingsManager.data[LAYOUT_KEY] = layout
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
	SettingsManager.set_value(LAYOUT_KEY, {})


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
	var base := stick_origin if active else _stick_rest()
	var R := STICK_R * s
	draw_circle(base, R, Color(GLASS, alpha * (0.55 if active else 0.3)))
	draw_arc(base, R, 0.0, TAU, 48, Color(GOLD, alpha * (0.9 if active else 0.45)), 3.0)
	draw_arc(base, R * 0.62, 0.0, TAU, 40, Color(GOLD, alpha * 0.18), 2.0)
	var knob := stick_pos if active else base
	if active and knob.distance_to(base) > 8.0:
		var dir := (knob - base).normalized()
		draw_arc(base, R + 6.0, dir.angle() - 0.4, dir.angle() + 0.4, 12, Color(GOLD, minf(1.0, alpha + 0.4)), 6.0)
	var ka := 1.0 if active else 0.35   # at rest the knob is only a hint, so it never hides the hero
	draw_circle(knob, 46.0 * s, Color(GLASS, minf(1.0, alpha + 0.25) * ka))
	draw_arc(knob, 46.0 * s, 0.0, TAU, 40, Color(GOLD, minf(1.0, alpha + 0.3) * ka), 4.0)
	draw_circle(knob + Vector2(-12, -12) * s, 9.0 * s, Color(PALE, alpha * 0.5 * ka))
	var hero_screen := Vector2(-9999, -9999)
	var hero := get_tree().get_first_node_in_group("player") as Node2D
	if hero != null:
		hero_screen = hero.get_global_transform_with_canvas().origin
	for btn in DEFAULTS.keys():
		if (btn == "map" and not GameState.has_map) or (btn == "tool" and GameState.tools_owned.is_empty()):
			continue
		var c := button_center(btn)
		# the hero (or what he is looking at) must never hide behind a button: fade it right down
		var a_save := alpha
		if hero_screen.distance_to(c) < button_radius(btn) + 110.0:
			alpha = alpha * 0.3
		var pressed := _finger_button.values().has(btn)
		var r := button_radius(btn) * (0.92 if pressed else 1.0)
		var since := float(_press_time.get(btn, 9.0))
		if since < 0.35:   # a gold ring spreads out from a fresh press
			var k := since / 0.35
			draw_arc(c, r * (1.0 + 0.45 * k), 0.0, TAU, 40, Color(GOLD, (1.0 - k) * 0.7), 4.0)
		var rim := GOLD
		if btn == "cycle":
			rim = WorldPhysics.KIND_COLORS[SeamManager.current_kind].lightened(0.25)
		if btn == "read" and MobileInputManager.guide_read:   # wordless prompt: try the eye here
			var gp := fmod(Time.get_ticks_msec() / 1000.0, 1.2) / 1.2
			draw_arc(c, r * (1.05 + 0.5 * gp), 0.0, TAU, 40, Color(GOLD, (1.0 - gp) * 0.9), 5.0)
		var lit: bool = pressed or (btn == "read" and (bool(SeamManager.reading) or MobileInputManager.read_latched))
		if lit:
			draw_circle(c, r + 14.0, Color(rim, 0.22))
		var ra := minf(1.0, alpha + 0.35)
		if btn == "map" or btn == "bag":   # a diamond, matching the pause diamond beside it
			UIStyle.diamond(self, c, r, Color(GLASS, minf(1.0, alpha + 0.3)), Color(rim, ra), 3.0)
		else:   # a glass disc, a gold rim with an outer hairline ring, and four gold studs
			draw_circle(c + Vector2(0, 7.0 * s), r + 3.0 * s, Color(0, 0, 0, 0.28 * alpha))   # a soft shadow lifts it off bright rooms
			draw_circle(c, r, Color(GLASS, minf(1.0, alpha + (0.25 if lit else 0.1))))
			draw_circle(c - Vector2(0, r * 0.22), r * 0.72, Color(PALE, 0.05 * alpha))   # light pooled in the upper glass
			draw_arc(c, r - 4.0 * s, PI * 0.15, PI * 0.85, 20, Color(0, 0, 0, 0.3 * alpha), 6.0 * s)   # its lower inside in shade
			draw_arc(c, r, 0.0, TAU, 48, Color(rim, ra), 4.0 if not editing else 8.0)
			draw_arc(c, r + 7.0 * s, 0.0, TAU, 56, Color(rim, ra * 0.45), 1.5)
			draw_arc(c, r - 10.0 * s, 0.0, TAU, 48, Color(rim, ra * 0.3), 1.5)
			for q in range(4):
				var ang := q * PI / 2.0 + PI / 4.0
				UIStyle.bead(self, c + Vector2(cos(ang), sin(ang)) * (r + 1.0), 6.0 * s, Color(rim, ra))
			draw_arc(c, r - 16.0 * s, PI * 1.1, PI * 1.6, 12, Color(PALE, alpha * 0.35), 3.0)   # glass glint
		_glyph(btn, c, r, Color(rim.lerp(PALE, 0.5), minf(1.0, alpha + 0.45) if alpha >= a_save else alpha + 0.15))
		if btn == "read":   # the astrolabe ring: how much reading time is left
			var hero_ab: Node = hero.get("abilities") if hero != null else null
			var ratio := 1.0
			if hero_ab != null:
				ratio = float(hero_ab.get("budget")) / float(PlayerAbilities.MAX_BUDGET)
			UIStyle.astrolabe(self, c, r + 12.0 * s, ratio, Color(rim, minf(1.0, alpha + 0.35)))
		alpha = a_save
		# no words under the buttons: the glyphs say what they do
	if editing:
		draw_string(font, Vector2(0, size.y * 0.12), Lang.t("edit_help"), HORIZONTAL_ALIGNMENT_CENTER, size.x, 36, PALE)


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
				draw_arc(c + Vector2(cos(ang), sin(ang)) * 21 * k, 18 * k, 0.0, TAU, 20, col, w * 0.75, true)
		"tool":   # the active belt tool and its charges as gold pips round the lower rim
			var tool := GameState.active_tool()
			ToolArt.draw(self, tool, c + Vector2(0, -8) * k, 2.0 * k, col.a, -PI * 0.25 if tool == "nib" else 0.0)
			var left := int(GameState.tool_charges.get(tool, 0))
			var most := GameState.max_charges(tool)
			for i in range(most):
				var a := PI * 0.5 + (i - (most - 1) * 0.5) * 0.32
				var p := c + Vector2(cos(a), sin(a)) * r * 0.78
				draw_circle(p, 6.0 * k, Color(0.96, 0.77, 0.34, col.a) if i < left else Color(0.3, 0.28, 0.4, col.a * 0.8))
			if GameState.belt.count("") == 0:   # a small second diamond: there is another tool to hold for
				UIStyle.bead(self, c + Vector2(r * 0.72, -r * 0.72), 9.0 * k, Color(0.96, 0.77, 0.34, col.a))
		"bag":   # a satchel: its flap, its strap and the clasp
			var body := Rect2(c.x - 26 * k, c.y - 12 * k, 52 * k, 40 * k)
			draw_rect(body, col, false, w * 0.8)
			draw_polyline(PackedVector2Array([body.position, Vector2(c.x, c.y + 8 * k), Vector2(body.end.x, body.position.y)]), col, w * 0.8, true)
			draw_arc(Vector2(c.x, c.y - 12 * k), 18 * k, PI, TAU, 12, col, w * 0.6, true)
			draw_circle(Vector2(c.x, c.y + 8 * k), 4.0 * k, col)
		"map":   # a folded map
			var pts := PackedVector2Array([Vector2(c.x - 30 * k, c.y - 20 * k), Vector2(c.x - 10 * k, c.y - 28 * k), Vector2(c.x + 10 * k, c.y - 20 * k),
				Vector2(c.x + 30 * k, c.y - 28 * k), Vector2(c.x + 30 * k, c.y + 22 * k), Vector2(c.x + 10 * k, c.y + 30 * k),
				Vector2(c.x - 10 * k, c.y + 22 * k), Vector2(c.x - 30 * k, c.y + 30 * k), Vector2(c.x - 30 * k, c.y - 20 * k)])
			draw_polyline(pts, col, w * 0.8, true)
			draw_line(Vector2(c.x - 10 * k, c.y - 28 * k), Vector2(c.x - 10 * k, c.y + 22 * k), col, w * 0.6, true)
			draw_line(Vector2(c.x + 10 * k, c.y - 20 * k), Vector2(c.x + 10 * k, c.y + 30 * k), col, w * 0.6, true)
