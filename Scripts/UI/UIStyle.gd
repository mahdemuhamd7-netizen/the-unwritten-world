class_name UIStyle
extends RefCounted
## The game's interface look (art direction: indigo night, gold trim, pale parchment text) and the
## screen-safety helpers every screen uses so nothing sits under a notch, a rounded corner or the
## edge of an unusually wide or tall phone.

const INDIGO := Color(0.07, 0.06, 0.17)
const INDIGO_LIGHT := Color(0.14, 0.12, 0.3)
const GOLD := Color(0.96, 0.77, 0.34)
const GOLD_DIM := Color(0.62, 0.48, 0.22)
const PALE := Color(1.0, 0.95, 0.84)
const MUTED := Color(0.74, 0.7, 0.86)

static var _theme: Theme


static func box(bg: Color, border: Color, width := 3, radius := 18, pad := Vector2(26, 14)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad.x
	sb.content_margin_right = pad.x
	sb.content_margin_top = pad.y
	sb.content_margin_bottom = pad.y
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 8
	sb.anti_aliasing = true
	return sb


## One theme for every Control in the game (set on the window in Main).
static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font_size = 30
	t.set_stylebox("normal", "Button", box(Color(INDIGO, 0.92), GOLD_DIM, 2))
	t.set_stylebox("hover", "Button", box(Color(INDIGO_LIGHT, 0.95), GOLD, 2))
	t.set_stylebox("pressed", "Button", box(Color(0.22, 0.17, 0.36, 0.98), GOLD, 3))
	t.set_stylebox("focus", "Button", box(Color(0, 0, 0, 0), GOLD, 3))
	t.set_stylebox("disabled", "Button", box(Color(INDIGO, 0.5), Color(GOLD_DIM, 0.4), 2))
	t.set_color("font_color", "Button", PALE)
	t.set_color("font_hover_color", "Button", Color(1, 0.98, 0.9))
	t.set_color("font_pressed_color", "Button", GOLD)
	t.set_color("font_focus_color", "Button", PALE)
	t.set_color("font_outline_color", "Button", Color(0, 0, 0, 0.6))
	t.set_constant("outline_size", "Button", 4)
	t.set_stylebox("panel", "PanelContainer", box(Color(INDIGO, 0.94), GOLD, 3, 26, Vector2(36, 28)))
	t.set_stylebox("panel", "Panel", box(Color(INDIGO, 0.94), GOLD, 3, 26, Vector2(36, 28)))
	t.set_color("font_color", "Label", PALE)
	t.set_color("font_outline_color", "Label", Color(0.02, 0.02, 0.08, 0.9))
	t.set_constant("outline_size", "Label", 6)
	t.set_stylebox("panel", "ScrollContainer", StyleBoxEmpty.new())
	_theme = t
	return t


## Margins (left, top, right, bottom) in viewport pixels that keep content clear of notches and
## rounded corners: the system safe area where the phone reports one, never less than a small edge.
static func safe_margins(vp: Viewport) -> Vector4:
	var view := vp.get_visible_rect().size
	var m := Vector4(24, 18, 24, 18)
	if not OS.has_feature("mobile"):
		return m
	var screen := Vector2(DisplayServer.screen_get_size())
	var safe := DisplayServer.get_display_safe_area()
	if screen.x <= 0.0 or screen.y <= 0.0 or safe.size.x <= 0:
		return m
	var k := view / screen
	m.x = maxf(m.x, safe.position.x * k.x)
	m.y = maxf(m.y, safe.position.y * k.y)
	m.z = maxf(m.z, (screen.x - safe.end.x) * k.x)
	m.w = maxf(m.w, (screen.y - safe.end.y) * k.y)
	return m
