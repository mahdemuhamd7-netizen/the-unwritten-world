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
	var c := Color(0.12, 0.12, 0.3) if _flash <= 0.0 else Color(1, 1, 1)
	if arena != null and arena.writing_disabled > 0.0:
		c = Color(0.3, 0.3, 0.35)
	draw_rect(Rect2(rect.position + Vector2(10, 20), rect.size - Vector2(20, 20)), c)
	draw_rect(Rect2(rect.get_center() + Vector2(-30, -rect.size.y * 0.5), Vector2(60, 24)), c.darkened(0.3))
	for i in range(hits):
		draw_circle(rect.position + Vector2(30 + i * 30, -16), 8, Color(0.85, 0.2, 0.2))
