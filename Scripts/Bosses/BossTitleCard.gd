class_name BossTitleCard
extends Control
## The boss's entrance on screen: black bars close in like a stage, its name is written large in
## the middle with a stroke of its colour under it, then its epithet, and all of it fades away as
## the fight begins (about 2.8 s).

var title := ""
var epithet := ""
var accent := Color(1.0, 0.8, 0.35)
var _t := 0.0
const LIFE := 3.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	_t += delta
	if _t > LIFE:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var s := size
	var bars := clampf(_t / 0.4, 0.0, 1.0) * clampf((LIFE - _t) / 0.5, 0.0, 1.0)
	var bh := s.y * 0.13 * bars
	draw_rect(Rect2(0, 0, s.x, bh), Color(0, 0, 0, 0.95))
	draw_rect(Rect2(0, s.y - bh, s.x, bh), Color(0, 0, 0, 0.95))
	var a := clampf((_t - 0.5) / 0.4, 0.0, 1.0) * clampf((LIFE - 0.2 - _t) / 0.5, 0.0, 1.0)
	if a <= 0.0:
		return
	var font := get_theme_default_font()
	var cy := s.y * 0.42
	draw_rect(Rect2(0, cy - 110, s.x, 220), Color(0, 0, 0, 0.45 * a))
	var stroke := clampf((_t - 0.6) / 0.6, 0.0, 1.0)   # the underline is drawn out from the middle
	var half_w := s.x * 0.28 * stroke
	draw_line(Vector2(s.x * 0.5 - half_w, cy + 34), Vector2(s.x * 0.5 + half_w, cy + 34), Color(accent, a), 6.0)
	draw_circle(Vector2(s.x * 0.5 - half_w, cy + 34), 7.0, Color(accent, a))
	draw_circle(Vector2(s.x * 0.5 + half_w, cy + 34), 7.0, Color(accent, a))
	draw_string_outline(font, Vector2(0, cy), title, HORIZONTAL_ALIGNMENT_CENTER, s.x, 96, 14, Color(0, 0, 0, a))
	draw_string(font, Vector2(0, cy), title, HORIZONTAL_ALIGNMENT_CENTER, s.x, 96, Color(1.0, 0.96, 0.86, a))
	var b := clampf((_t - 1.1) / 0.4, 0.0, 1.0) * clampf((LIFE - 0.2 - _t) / 0.5, 0.0, 1.0)
	draw_string(font, Vector2(0, cy + 96), epithet, HORIZONTAL_ALIGNMENT_CENTER, s.x, 40, Color(accent.lerp(Color.WHITE, 0.4), b))
