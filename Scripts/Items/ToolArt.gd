class_name ToolArt
extends RefCounted
## The tools' shapes, drawn in code so the same drawing serves the world pickup, the tool button,
## the flying throw and the Tools page. Each tool is a painted icon (tools/make_items_v3.py): a real,
## worn object of the kingdom. The code shapes below are the fallback if an icon is missing.
## Tools: "nib" (عقب القلم الأخير), "bomb" (جمرة العرش), "snare" (خيط المسّاح).

const INK := Color(0.08, 0.07, 0.15)
const GOLD := Color(0.96, 0.77, 0.34)
const PARCH := Color(0.93, 0.88, 0.76)
const MAX_CHARGES := {"nib": 5, "bomb": 3, "snare": 3}
const ORDER := ["nib", "bomb", "snare"]
const ICONS := {"nib": "res://Assets/Art/Items/tool_stub.png", "bomb": "res://Assets/Art/Items/tool_ember.png",
	"snare": "res://Assets/Art/Items/tool_spool.png"}
## The stub is drawn along the diagonal (tip up-right), so a throw angle is measured from there.
const ICON_ANGLE := {"nib": -PI * 0.25}
static var _tex := {}


static func _icon(tool: String) -> Texture2D:
	if not _tex.has(tool):
		var path: String = ICONS.get(tool, "")
		_tex[tool] = load(path) if path != "" and ResourceLoader.exists(path) else null
	return _tex[tool]


static func draw(ci: CanvasItem, tool: String, c: Vector2, s: float, alpha := 1.0, rot := 0.0) -> void:
	var tex := _icon(tool)
	if tex != null:
		var size := 64.0 * s
		ci.draw_set_transform(c, rot - float(ICON_ANGLE.get(tool, 0.0)) if tool == "nib" else rot, Vector2.ONE)
		ci.draw_texture_rect(tex, Rect2(-size * 0.5, -size * 0.5, size, size), false, Color(1, 1, 1, alpha))
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	var dir := Vector2(cos(rot), sin(rot))
	var n := dir.orthogonal()
	match tool:
		"nib":   # a steel pen nib with a gold slit and breather hole, pointing along rot
			var tip := c + dir * 26.0 * s
			var back := c - dir * 22.0 * s
			var pts := PackedVector2Array([tip, c + n * 11.0 * s, back + n * 9.0 * s, back - n * 9.0 * s, c - n * 11.0 * s])
			ci.draw_colored_polygon(pts, Color(0.86, 0.89, 0.97, alpha))
			var rim := pts.duplicate()
			rim.append(pts[0])
			ci.draw_polyline(rim, Color(INK, alpha), 2.5 * maxf(s, 0.6), true)
			ci.draw_line(tip, c - dir * 4.0 * s, Color(GOLD, alpha), 2.0 * maxf(s, 0.6), true)
			ci.draw_circle(c - dir * 5.0 * s, 3.2 * s, Color(INK, alpha))
		"bomb":   # fallback: a coal with a burning crack
			ci.draw_circle(c, 17.0 * s, Color(INK, alpha))
			ci.draw_arc(c, 17.0 * s, 0.0, TAU, 28, Color(0.4, 0.42, 0.7, alpha), 2.0 * maxf(s, 0.6), true)
			ci.draw_circle(c + Vector2(-6, -6) * s, 4.5 * s, Color(0.75, 0.8, 1.0, 0.8 * alpha))
			ci.draw_rect(Rect2(c + Vector2(-6, -24) * s, Vector2(12, 8) * s), Color(GOLD, alpha))
			ci.draw_line(c + Vector2(0, -24) * s, c + Vector2(6, -33) * s, Color(PARCH, alpha), 2.5 * maxf(s, 0.6), true)
			ci.draw_circle(c + Vector2(7, -35) * s, 4.0 * s, Color(1.0, 0.6, 0.2, alpha))
		"snare":   # a coil of red thread with a gold hook
			for i in range(3):
				ci.draw_arc(c, (8.0 + i * 5.0) * s, 0.4 * i, TAU - 0.6 + 0.4 * i, 20, Color(0.82, 0.18, 0.2, alpha), 3.0 * maxf(s, 0.6), true)
			ci.draw_arc(c + Vector2(14, -14) * s, 6.0 * s, PI * 0.2, PI * 1.4, 10, Color(GOLD, alpha), 3.0 * maxf(s, 0.6), true)
		_:
			ci.draw_circle(c, 14.0 * s, Color(PARCH, alpha))


static func tool_name(tool: String) -> String:
	return Lang.t("tool_" + tool)
