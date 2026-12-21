class_name InkGate
extends StaticBody2D
## The ink that shuts an opening of the arena while its boss lives. shut() grows it out of the
## frame, open() lets it run back into the floor.

var rect := Rect2()
var col := Color.RED
var _k := 0.0
var _to := 0.0
var _t := 0.0
var _shape: CollisionShape2D


func setup(r: Rect2, p_col: Color) -> void:
	rect = r
	col = p_col
	collision_layer = WorldPhysics.LAYER_WORLD
	collision_mask = 0
	_shape = WorldObjects.rect_shape_node(r)
	_shape.disabled = true
	add_child(_shape)
	z_index = 2


func shut() -> void:
	_to = 1.0
	_shape.set_deferred("disabled", false)
	AudioManager.play("door", 1.2)


func open() -> void:
	_to = 0.0
	_shape.set_deferred("disabled", true)
	InkFX.splash(get_parent(), rect.get_center(), rect.get_center(), 22, Color(0.05, 0.04, 0.1), 420.0)
	AudioManager.play("door", 0.8)


func _process(delta: float) -> void:
	_t += delta
	_k = move_toward(_k, _to, delta * 3.0)
	visible = _k > 0.0
	if visible:
		queue_redraw()


func _draw() -> void:
	var c := rect.get_center().x
	for i in range(5):   # stems from below and above that cross in the middle
		var y := rect.position.y + rect.size.y * (0.1 + 0.2 * i)
		var side := 1.0 if i % 2 == 0 else -1.0
		var from := Vector2(c + side * rect.size.x * 0.75, y + 40.0)
		var tip := from.lerp(Vector2(c - side * rect.size.x * 0.65, y - 46.0), _k)
		var mid := (from + tip) * 0.5 + Vector2(0, 14.0 * sin(_t * 1.8 + i))
		draw_polyline(PackedVector2Array([from, mid, tip]), Color(0.03, 0.02, 0.055), 30.0 * _k + 1.0)
		draw_polyline(PackedVector2Array([from, mid, tip]), Color(col.darkened(0.55), 1.0), 13.0 * _k + 1.0, true)
		draw_polyline(PackedVector2Array([from, mid, tip]), Color(col, 0.5 + 0.3 * sin(_t * 3.0 + i)), 3.0, true)
		BossGlyph.draw(self, "thorn", mid, 20.0 * _k + 1.0, side * 0.9 + i, col.darkened(0.3), 0.3)
