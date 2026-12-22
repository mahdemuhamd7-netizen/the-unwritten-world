class_name HangingRoots
extends Node2D
## Roots and threads of ink hanging under every open ceiling. They sway in the room's air, part
## around the hero's body when he walks or jumps through them, and are flung aside by a landing or a
## sword swing (gust), then swing back on a spring. TerrainArt fills [member roots] once.

const INK := Color(0.035, 0.025, 0.06)
const STIFF := 38.0
const DAMP := 4.5

var roots: Array[Dictionary] = []   ## {top, len, w, curl, side, bead, phase, off, vel}
var _t := 0.0
var _skip := false
var _player: Node2D


func _ready() -> void:
	add_to_group(Foliage.SWAY_GROUP)


func add_root(top: Vector2, h: float, h2: float) -> void:
	roots.append({"top": top, "len": 14.0 + h * 58.0, "w": 2.5 + h2 * 3.5, "curl": (h2 - 0.5) * 22.0,
		"side": h2 > 0.7, "bead": h > 0.86, "phase": h * TAU, "off": 0.0, "vel": 0.0})


func gust(at: Vector2, radius: float, strength: float) -> void:
	var c := to_local(at)
	for r in roots:
		var mid: Vector2 = (r["top"] as Vector2) + Vector2(0, float(r["len"]) * 0.6)
		var d := mid.distance_to(c)
		if d < radius:
			r["vel"] = float(r["vel"]) + signf(mid.x - c.x + 0.01) * strength * 0.6 * (1.0 - d / radius)


func _process(delta: float) -> void:
	if roots.is_empty():
		return
	_t += delta
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
	var pp := to_local(_player.global_position) if _player != null else Vector2(-1e9, -1e9)
	var stirred := false
	for r in roots:
		var top: Vector2 = r["top"]
		var length := float(r["len"])
		var target := 0.0
		# the hero's body (about 60 wide, 130 tall around his centre) pushes the hanging part aside
		var tip_x := top.x + float(r["off"])
		if pp.y - 70.0 < top.y + length and pp.y + 70.0 > top.y and absf(pp.x - tip_x) < 40.0:
			target = signf(tip_x - pp.x + 0.01) * (40.0 - absf(pp.x - tip_x) + 14.0)
		var o := float(r["off"])
		var v := float(r["vel"]) + ((target - o) * STIFF - float(r["vel"]) * DAMP) * delta
		r["vel"] = v
		r["off"] = clampf(o + v * delta, -60.0, 60.0)
		stirred = stirred or absf(v) > 4.0
	_skip = not _skip
	if stirred or not _skip:   # the slow sway of the air needs only every second frame
		queue_redraw()


var _batch: MeshBatch   ## all roots in one mesh, refilled each frame (was 600 to 1100 draw calls)


func _draw() -> void:
	if _batch == null:
		_batch = MeshBatch.new(self)
	_batch.begin()
	for r in roots:
		var top: Vector2 = r["top"]
		var length := float(r["len"])
		var w := float(r["w"])
		var wind := sin(_t * 1.3 + float(r["phase"])) * 3.0 + sin(_t * 2.9 + float(r["phase"]) * 1.7) * 1.2
		var bend := float(r["curl"]) + float(r["off"]) + wind
		var left := PackedVector2Array()
		var right := PackedVector2Array()
		var tip := top
		for i in range(9):
			var t := float(i) / 8.0
			var c := Vector2(top.x + bend * t * t, top.y - 2.0 + length * t * (1.0 - 0.08 * absf(bend) / 60.0))
			var half := w * (1.0 - t) + 0.6
			left.append(c + Vector2(-half, 0))
			right.append(c + Vector2(half, 0))
			tip = c
		_batch.strip(left, right, INK)
		if bool(r["side"]):   # a short side root
			var base := Vector2(top.x + bend * 0.16, top.y + length * 0.4)
			var s := signf(float(r["curl"]) + 0.1)
			_batch.polyline(PackedVector2Array([base, base + Vector2(s * 9.0 + bend * 0.1, 8.0), base + Vector2(s * 12.0 + bend * 0.2, 18.0)]), INK, 2.0, true)
		if bool(r["bead"]):   # a bead of ink about to fall
			_batch.disc(tip + Vector2(0, 6.0), 3.0, Color(INK, 0.9), 16)
	_batch.flush(true)
