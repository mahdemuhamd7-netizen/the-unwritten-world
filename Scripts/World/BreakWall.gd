class_name BreakWall
extends StaticBody2D
## A thin wall of the region's own stone across a passage, in place of a seal. The cracks and the
## light behind them say that it gives way: three blows of the sword (or one bomb) bring it down for
## good. SOLID walls have no cracks and only throw sparks: the boss's stays solid until he falls
## (crack()), and the one that waits for a relation is simply not built any more once he has it.

signal broken

const HITS := 3
const INK := Color(0.035, 0.025, 0.06)

var rect := Rect2()
var solid := false
var tex: Texture2D
var tint := Color.WHITE
var _hits := 0
var _shake := 0.0
var _t := 0.0


func setup(r: Rect2, p_solid: bool) -> void:
	rect = r
	solid = p_solid
	collision_layer = WorldPhysics.LAYER_WORLD
	collision_mask = 0
	add_child(WorldObjects.rect_shape_node(r))
	add_to_group(Foliage.GROUP)   # the sword calls cut() on this group
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	z_index = 1


## The boss has fallen: the stone splits and can now be broken.
func crack() -> void:
	if not solid:
		return
	solid = false
	_shake = 0.5
	_chips(10)
	AudioManager.play("brittle", 0.6)


## Counts nothing as cut grass (returns 0): the stone has its own sound and sparks.
func cut(blade: Rect2) -> int:
	if not solid and blade.grow(14.0).intersects(Rect2(to_global(rect.position), rect.size)):
		_hits += 1
		_shake = 0.22
		_chips(6)
		AudioManager.play("brittle", 1.1, -5.0)
		if _hits >= HITS:
			collapse()
	return 0


func collapse() -> void:
	if is_queued_for_deletion():
		return
	_chips(26)
	InkFX.splash(get_parent(), rect.get_center(), rect.get_center(), 24, Color(0.62, 0.58, 0.55, 0.8), 380.0)
	InkFX.hit_stop(get_tree(), 0.08)
	AudioManager.play("brittle", 0.75)
	var p := get_tree().get_first_node_in_group("player") as PlayerController
	if p != null and p.camera != null:
		p.camera.shake(12.0, 0.25)
	broken.emit()
	queue_free()


func _chips(n: int) -> void:
	for i in range(3):
		var at := rect.position + rect.size * Vector2(0.5, (float(i) + 0.5) / 3.0)
		InkFX.scraps(get_parent(), at, maxi(1, n / 3), Color(0.42, 0.38, 0.45) * tint)


func _process(delta: float) -> void:
	_t += delta
	_shake = maxf(0.0, _shake - delta)
	queue_redraw()


func _draw() -> void:
	var off := Vector2(sin(_t * 90.0), cos(_t * 71.0)) * 14.0 * _shake
	var r := Rect2(rect.position + off, rect.size)
	if tex != null:
		draw_texture_rect_region(tex, r, Rect2(rect.position, rect.size), tint)
	else:
		draw_rect(r, Color(0.36, 0.3, 0.38) * tint)
	draw_rect(r, INK, false, 5.0)
	if solid:
		return
	var glow := 0.45 + 0.2 * sin(_t * 1.7)
	var along := Vector2.DOWN if r.size.y > r.size.x else Vector2.RIGHT
	var length := maxf(r.size.x, r.size.y)
	var width := minf(r.size.x, r.size.y)
	var across := along.orthogonal().abs()
	for k in range(2 + _hits):   # each blow opens another crack from edge to edge
		var pts := PackedVector2Array()
		var a := length * fposmod(0.21 + k * 0.37, 1.0)
		for i in range(6):
			var t := float(i) / 5.0
			pts.append(r.position + across * width * t + along * clampf(a + sin(i * 2.3 + k * 1.9) * 34.0 + (t - 0.5) * 70.0 * (1.0 if k % 2 == 0 else -1.0), 0.0, length))
		draw_polyline(pts, INK, 6.0 + _hits * 2.0, true)
		draw_polyline(pts, Color(1.0, 0.85, 0.55, glow), 1.5 + _hits, true)   # light from the other side
