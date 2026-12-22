class_name Arena
extends Node2D
## The hall one boss of regions 21-32 is fought in (Dec 22, the owner: the arena must fit the fight).
## A painted frame made of his own matter stands behind the play (tools/make_arenas.py), pieces hang
## or turn in it and are thrown about by his roars and landings, and where he owns the ground there
## are ledges: they carry the hero for a while, tremble, fall, and come back.

const T := 96.0
const RISE := 196.0      ## a ledge's top above the floor: an easy jump
const HOLD := 2.4        ## seconds it carries him
const GONE := 3.5        ## seconds until it is back
## ledges: x in tiles. hang: x in tiles, how far the piece hangs down (px), its size.
## wheel: x tiles, y px, size, turns per second. Pivots are those of tools/make_arenas.py.
const SETS := {
	"quarry": {"ledges": [5.2, 16.8], "hang": [[4.9, 150, 0.9], [17.4, 210, 0.7]], "pivot": Vector2(115, 12)},
	"steppe": {"hang": [[7.0, 170, 0.8], [11.5, 90, 1.0], [16.0, 220, 0.7]], "pivot": Vector2(45, 10)},
	"stapler": {"ledges": [6.6, 14.4], "hang": [[8.6, 90, 0.7], [12.6, 60, 0.8]], "pivot": Vector2(55, 10)},
	"sharpener": {"ledges": [5.4, 15.6], "wheel": [[10.5, 520, 1.15, 0.03]], "wheel_pivot": Vector2(310, 310)},
	"folded": {"ledges": [5.0, 11.5, 18.0], "hang": [[6.2, 230, 0.7], [8.8, 140, 0.55], [14.6, 180, 0.6], [16.9, 270, 0.75]], "pivot": Vector2(105, 20)},
	"pinboard": {"ledges": [6.0, 16.0], "hang": [[7.2, 170, 0.6], [14.9, 210, 0.7]], "pivot": Vector2(75, 12)},
	"postal": {"ledges": [6.2, 16.8], "hang": [[7.6, 160, 0.7], [15.6, 230, 0.8]], "pivot": Vector2(100, 10)},
	"glacier": {"hang": [[6.4, 30, 0.8], [9.4, 0, 0.6], [15.3, 20, 0.9]], "pivot": Vector2(50, 8)},
	"highlighter": {"marks": true},
	"observatory": {"wheel": [[11.5, 560, 0.86, 0.012]], "wheel_pivot": Vector2(450, 450)},
	"scissors": {"hang": [[5.6, 0, 1.1], [7.4, 0, 0.8], [12.7, 0, 0.75], [14.6, 0, 1.15]], "pivot": Vector2(45, 8)},
	"typewriter": {"ledges": [6.0, 11.0, 16.0], "wheel": [[4.4, 330, 0.8, 0.09], [17.6, 330, 0.8, -0.09]], "wheel_pivot": Vector2(150, 150)},
}

var region := ""
var room_size := Vector2.ZERO
var floor_y := 960.0
var _spec := {}
var _pics := {}
var _hang: Array[Dictionary] = []     ## {top, len, size, ang, vel, phase}
var _ledges: Array[Dictionary] = []   ## {at, shape, used, gone, back}
var _front := Node2D.new()            ## the ledges, in front of the frame
var _shake := 0.0
var _t := 0.0


static func has(data: Dictionary) -> bool:
	return data.has("boss") and SETS.has(String(data["boss"]["type"]))


func _ready() -> void:
	z_index = -4   # where the architecture of other rooms stands
	add_to_group(Foliage.SWAY_GROUP)
	_spec = SETS[region]
	for h: Array in _spec.get("hang", []):
		_hang.append({"top": Vector2(float(h[0]) * T, T), "len": float(h[1]), "size": float(h[2]), "ang": 0.0, "vel": 0.0, "phase": float(h[0])})
	_front.z_index = 5
	_front.draw.connect(_draw_ledges)
	add_child(_front)
	for x: float in _spec.get("ledges", []):
		var body := StaticBody2D.new()
		body.collision_layer = WorldPhysics.LAYER_WORLD
		body.collision_mask = 0
		body.position = Vector2(x * T, floor_y - RISE + 8.0)
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = Vector2(220, 16)
		shape.shape = box
		shape.one_way_collision = true   # he jumps up through it
		body.add_child(shape)
		add_child(body)
		_ledges.append({"at": Vector2(x * T, floor_y - RISE), "shape": shape, "used": 0.0, "gone": 0.0, "back": 1.0})


func _pic(piece: String) -> Texture2D:
	if not _pics.has(piece):   # held here: a picture let go of after the draw call shows as a white sheet
		_pics[piece] = load("res://Assets/Art/Arenas/%s.png" % (region + piece))
	return _pics[piece]


## His roar and his weight go through the whole hall.
func gust(at: Vector2, radius: float, strength: float) -> void:
	_shake = minf(1.0, _shake + strength * 0.4)
	for h in _hang:
		var d := absf((h["top"] as Vector2).x - at.x)
		if d < radius:
			h["vel"] = float(h["vel"]) + signf((h["top"] as Vector2).x - at.x + 0.01) * strength * 0.55 * (1.0 - d / radius)


func _process(delta: float) -> void:
	_t += delta
	_shake = move_toward(_shake, 0.0, delta * 1.4)
	for h in _hang:
		var pull := (sin(_t * 0.8 + float(h["phase"])) * 0.05 - float(h["ang"])) * 900.0 / (float(h["len"]) + 160.0)
		h["vel"] = float(h["vel"]) + (pull - float(h["vel"]) * 0.8) * delta
		h["ang"] = clampf(float(h["ang"]) + float(h["vel"]) * delta, -1.0, 1.0)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _ledges.is_empty():
		return
	var p := get_tree().get_first_node_in_group("player") as PlayerController
	for g in _ledges:
		var at: Vector2 = g["at"]
		if float(g["gone"]) > 0.0:
			g["gone"] = float(g["gone"]) - delta
			g["back"] = 0.0
			if float(g["gone"]) <= 0.0:
				(g["shape"] as CollisionShape2D).set_deferred("disabled", false)
			continue
		g["back"] = minf(1.0, float(g["back"]) + delta * 3.0)
		var on := p != null and p.is_on_floor() and absf(p.position.x - at.x) < 140.0 and absf(p.position.y + PlayerController.HALF.y - at.y) < 10.0
		g["used"] = float(g["used"]) + delta if on else maxf(0.0, float(g["used"]) - delta * 0.7)
		if float(g["used"]) > HOLD:
			g["used"] = 0.0
			g["gone"] = GONE
			(g["shape"] as CollisionShape2D).set_deferred("disabled", true)
			AudioManager.play("brittle", 0.8)
			InkFX.scraps(get_parent(), at + Vector2(0, 20), 9, Color(String(BossCatalog.BOSSES[region]["l"])))
	_front.queue_redraw()


func _draw() -> void:
	var jolt := Vector2(sin(_t * 71.0), sin(_t * 57.0)) * 5.0 * _shake
	for q: Array in _spec.get("wheel", []):   # they turn, and race while he roars
		_put("_wheel", Vector2(float(q[0]) * T, float(q[1])) + jolt, _t * TAU * float(q[3]) + _shake * 0.3, float(q[2]), _spec["wheel_pivot"], 0.5)
	if _spec.get("marks", false):
		_draw_marks()
	draw_texture_rect(_pic(""), Rect2(jolt, room_size), false)
	for h in _hang:
		var top: Vector2 = h["top"]
		var end := top + Vector2.DOWN.rotated(-float(h["ang"])) * float(h["len"])
		if float(h["len"]) > 1.0:
			draw_line(top, end, Architecture.INK, 7.0, true)
			draw_line(top, end, Color(0.45, 0.4, 0.42), 2.0, true)
		_put("_hang", end, -float(h["ang"]), float(h["size"]), _spec["pivot"])
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _put(piece: String, at: Vector2, rot: float, size: float, pivot: Vector2, alpha := 1.0) -> void:
	draw_set_transform(at, rot, Vector2(size, size))
	draw_texture(_pic(piece), -pivot, Color(1, 1, 1, alpha))
	draw_set_transform_matrix(Transform2D.IDENTITY)


## What the last highlighter wrote on the dark still breathes, line after line.
func _draw_marks() -> void:
	var inks := [Color("d8ff3a"), Color("ff4fc4"), Color("3affc0"), Color("ff8a2a")]
	for i in range(7):
		var y := 250.0 + i * 92.0
		var x0 := room_size.x * (0.27 + 0.05 * sin(i * 2.7))
		var x1 := room_size.x * (0.73 + 0.06 * sin(i * 1.9))
		var k := 0.10 + 0.10 * maxf(0.0, sin(_t * 1.1 - i * 0.8)) + 0.3 * _shake
		draw_line(Vector2(x0, y), Vector2(x1, y - 14.0 * sin(i)), Color(inks[i % 4], k), 44.0)
		draw_line(Vector2(x0 + 10, y - 9), Vector2(x1 - 30, y - 9 - 14.0 * sin(i)), Color(inks[i % 4], k), 20.0)


func _draw_ledges() -> void:
	var pic := _pic("_ledge") if not _ledges.is_empty() else null
	var pivot := Vector2(130, 13) if region != "typewriter" and region != "pinboard" else (Vector2(110, 15) if region == "typewriter" else Vector2(130, 25))
	for g in _ledges:
		if float(g["gone"]) > GONE - 0.5:   # falling
			var k := (GONE - float(g["gone"])) / 0.5
			_front.draw_set_transform((g["at"] as Vector2) + Vector2(0, 260.0 * k * k), 0.25 * k)
			_front.draw_texture(pic, -pivot, Color(1, 1, 1, 1.0 - k))
		elif float(g["gone"]) <= 0.0:
			var u := float(g["used"]) / HOLD
			var tremble := Vector2(sin(_t * 60.0), sin(_t * 47.0)) * 5.0 * maxf(0.0, u - 0.45) + Vector2(0, 8.0 * u)
			_front.draw_set_transform((g["at"] as Vector2) + tremble)
			_front.draw_texture(pic, -pivot, Color(1, 1, 1, float(g["back"])))
	_front.draw_set_transform_matrix(Transform2D.IDENTITY)
