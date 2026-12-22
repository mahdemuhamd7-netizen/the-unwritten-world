class_name Inkwell
extends Node2D
## The great inkwell behind the boss. Three strikes spill it and stop his writing for 10 s.

var arena: BossArenaController
var rect := Rect2()
var hits := 0
var _cd := 0.0
var _flash := 0.0


func _ready() -> void:
	z_index = 45
	var hb := Hurtbox2D.new()
	hb.setup(self, "boss", rect.size, rect.get_center())   # boss team: his own attacks never hit it
	add_child(hb)


func _process(delta: float) -> void:
	_cd = maxf(_cd - delta, 0.0)
	_flash = maxf(_flash - delta, 0.0)
	queue_redraw()


func take_hit(_damage: float, _from_pos: Vector2, _kind := "body", _source := "melee") -> bool:
	if _cd > 0.0 or arena.writing_disabled > 0.0:
		return false
	_cd = 0.3
	_flash = 0.15
	hits += 1
	AudioManager.play("clang", 0.8 + hits * 0.15)
	if hits >= 3:
		hits = 0
		arena.inkwell_struck()
	return true


func _draw() -> void:
	# the great inkwell: a carved stone plinth carrying a heavy bronze bowl of the boss's ink. When
	# struck three times it spills and goes dull; each strike leaves a glowing crack in the bronze.
	var spilled := arena != null and arena.writing_disabled > 0.0
	var flash := _flash > 0.0
	var base := rect.position + Vector2(rect.size.x * 0.5, rect.size.y)
	var w := rect.size.x
	var stone := Color(0.16, 0.14, 0.2)
	var plinth := PackedVector2Array([base + Vector2(-w * 0.42, 0), base + Vector2(w * 0.42, 0), base + Vector2(w * 0.32, -rect.size.y * 0.42), base + Vector2(-w * 0.32, -rect.size.y * 0.42)])
	draw_colored_polygon(plinth, stone)
	draw_colored_polygon(PackedVector2Array([base + Vector2(w * 0.05, 0), base + Vector2(w * 0.42, 0), base + Vector2(w * 0.32, -rect.size.y * 0.42), base + Vector2(w * 0.08, -rect.size.y * 0.42)]), Color(0.06, 0.05, 0.09))
	draw_rect(Rect2(base + Vector2(-w * 0.46, -10), Vector2(w * 0.92, 10)), Color(0.22, 0.19, 0.26))
	draw_rect(Rect2(base + Vector2(-w * 0.36, -rect.size.y * 0.42 - 8), Vector2(w * 0.72, 10)), Color(0.24, 0.21, 0.28))
	var ring := plinth.duplicate()
	ring.append(plinth[0])
	draw_polyline(ring, Color(0.03, 0.02, 0.05), 3.0, true)
	# the bronze bowl, sitting on the plinth, its rim level with the top of the inkwell's space
	var top := base + Vector2(0, -rect.size.y * 0.42 - 8)
	var h := rect.size.y * 0.5
	var rc := top + Vector2(0, -h)
	var bowl := PackedVector2Array()
	for i in range(17):
		var a := PI * float(i) / 16.0
		bowl.append(rc + Vector2(cos(a) * w * 0.36, sin(a) * h))
	var bronze := Color(0.42, 0.28, 0.12) if not flash else Color(1, 0.95, 0.8)
	draw_colored_polygon(bowl, bronze.darkened(0.45 if spilled else 0.0))
	draw_colored_polygon(PackedVector2Array([rc + Vector2(-w * 0.34, 4), rc + Vector2(-w * 0.16, 4), rc + Vector2(-w * 0.1, h * 0.8), rc + Vector2(-w * 0.22, h * 0.62)]), Color(0.72, 0.52, 0.26, 0.45))   # lit flank
	draw_polyline(bowl, Color(0.05, 0.03, 0.02), 3.0, true)
	draw_rect(Rect2(rc + Vector2(-w * 0.4, -6), Vector2(w * 0.8, 10)), Color(0.55, 0.38, 0.16) if not spilled else Color(0.3, 0.22, 0.12))
	var bc := rc
	if spilled:   # the ink runs down the plinth
		draw_colored_polygon(PackedVector2Array([rc + Vector2(w * 0.3, 2), rc + Vector2(w * 0.36, h * 1.6), rc + Vector2(w * 0.2, h * 1.7), rc + Vector2(w * 0.16, 4)]), Color(0.05, 0.05, 0.12, 0.9))
	else:   # deep ink with a cold glow while he writes
		draw_rect(Rect2(rc + Vector2(-w * 0.34, -10), Vector2(w * 0.68, 6)), Color(0.12, 0.2, 0.6))
		draw_circle(rc + Vector2(0, -8), w * 0.12, Color(0.3, 0.45, 1.0, 0.18))
	for i in range(hits):   # each strike: a glowing crack in the bronze
		var p := bc + Vector2(-w * 0.2 + i * w * 0.2, h * 0.45)
		draw_polyline(PackedVector2Array([p + Vector2(-6, -12), p + Vector2(2, -2), p + Vector2(-3, 6), p + Vector2(5, 14)]), Color(1.0, 0.55, 0.2), 3.0, true)
