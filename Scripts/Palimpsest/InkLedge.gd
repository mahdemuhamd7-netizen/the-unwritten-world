class_name InkLedge
extends StaticBody2D
## FREE WRITING (الكتابة الحرة, the edge region's relation, Docs/Design/db/abilities.yaml): leaving
## the seam, the pen writes a short ledge of wet ink under your feet. It holds for a few seconds,
## and only from above, then dries to nothing. Cross a gap the room left unwritten.

const WIDTH := 3.0 * WorldPhysics.TILE
const LIFE := WorldPhysics.QUILL_TIME
var tint := Color(0.9, 0.9, 1.0)
var _t := 0.0
var _seed := 0


func _ready() -> void:
	collision_layer = WorldPhysics.LAYER_WORLD
	collision_mask = 0
	z_index = 3
	_seed = randi()
	var cs := WorldObjects.rect_shape_node(Rect2(Vector2(-WIDTH * 0.5, -10.0), Vector2(WIDTH, 20.0)))
	cs.one_way_collision = true
	add_child(cs)
	AudioManager.play("tell_hop", 1.3, -6.0)


func _physics_process(delta: float) -> void:
	_t += delta
	if _t > LIFE:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var grow := clampf(_t / 0.18, 0.0, 1.0)   # written out from the middle in a stroke
	var dry := clampf((LIFE - _t) / 1.0, 0.0, 1.0)   # the last second it pales and flickers before it goes
	var a := dry * (1.0 if dry >= 1.0 else 0.6 + 0.4 * sin(_t * 50.0))
	var w := WIDTH * 0.5 * grow
	var pts := PackedVector2Array()
	for i in range(13):
		var x := -w + 2.0 * w * i / 12.0
		pts.append(Vector2(x, -8.0 + sin(i * 1.7 + _seed) * 2.5))
	for i in range(12, -1, -1):
		var x := -w + 2.0 * w * i / 12.0
		pts.append(Vector2(x, 10.0 + sin(i * 2.3 + _seed) * 3.0 - (6.0 if i == 0 or i == 12 else 0.0)))
	draw_colored_polygon(pts, Color(0.03, 0.02, 0.06, 0.95 * a))
	draw_polyline(pts.slice(0, 13), Color(tint, 0.85 * a), 3.0)
	for i in range(4):   # drips off its underside
		var x := -w * 0.75 + w * 0.5 * i
		var d := fposmod(_t * 1.3 + i * 0.27, 1.0)
		draw_circle(Vector2(x, 12.0 + 40.0 * d), 4.0 * (1.0 - d), Color(0.03, 0.02, 0.06, 0.8 * a))
