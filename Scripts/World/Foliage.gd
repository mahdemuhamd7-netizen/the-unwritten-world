class_name Foliage
extends Node2D
## Living set dressing along every walkable top: tufts that sway in the air of the room, part around
## the hero as he walks through them, and are cut by the sword (the cut stems fly off and the tuft
## stays short). Each region grows its own kind, in its own colours (RegionLook.FOLIAGE).

const GROUP := "foliage"
const SWAY_GROUP := "sway"   ## everything that a landing or a sword swing pushes (gust())
const STIFF := 90.0          ## spring that pulls a tuft back upright
const DAMP := 9.0            ## how fast the wobble dies

var region := "city"
var tops: Array[Dictionary] = []    ## {y, x0, x1} open walkable faces, filled by TerrainArt
var _tufts: Array[Dictionary] = []
var _flying: Array[Dictionary] = []
var _t := 0.0
var _player: Node2D
var _kind := "grass"
var _dark := Color(0.1, 0.08, 0.16)
var _light := Color(0.55, 0.45, 0.75)


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(SWAY_GROUP)
	z_index = 2
	var look: Array = RegionLook.FOLIAGE.get(region, RegionLook.FOLIAGE["city"])
	_kind = String(look[0])
	_dark = Color(String(look[1]))
	_light = Color(String(look[2]))


## Plants tufts along the open tops. Called once the room's rock is known.
func grow() -> void:
	for f in tops:
		var x := float(f["x0"]) + 14.0
		while x < float(f["x1"]) - 14.0:
			var h := fposmod(sin(x * 7.13 + float(f["y"]) * 0.37) * 43758.5453, 1.0)
			if h > 0.28:
				var blades: Array[Dictionary] = []
				var n := 3 + int(h * 5.0)
				for i in range(n):
					var hb := fposmod(h * 91.7 + i * 13.37, 1.0)
					blades.append({"dx": (float(i) - n * 0.5) * 5.0, "len": 22.0 + hb * 34.0 * (1.2 if _kind == "reeds" else 1.0),
						"lean": (hb - 0.5) * 0.6, "cut": 1.0, "shade": hb})
				_tufts.append({"pos": Vector2(x, float(f["y"]) + 2.0), "blades": blades, "bend": 0.0, "vel": 0.0, "phase": h * TAU})
			x += 18.0 + h * 46.0
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
	var pp := to_local(_player.global_position) if _player != null else Vector2(-1e9, -1e9)
	for tf in _tufts:
		var p: Vector2 = tf["pos"]
		var target := 0.0
		var dx := p.x - pp.x
		if absf(dx) < 70.0 and pp.y < p.y + 10.0 and pp.y > p.y - 160.0:
			target = signf(dx) * (1.0 - absf(dx) / 70.0) * 0.9   # parted by the hero's body
		# a spring, not a lerp: a tuft overshoots and wobbles back when the hero passes or a gust hits
		var b := float(tf["bend"])
		var v := float(tf["vel"]) + ((target - b) * STIFF - float(tf["vel"]) * DAMP) * delta
		tf["vel"] = v
		tf["bend"] = clampf(b + v * delta, -1.3, 1.3)
	for fl in _flying:
		fl["vel"] = (fl["vel"] as Vector2) + Vector2(0, 900.0) * delta
		fl["pos"] = (fl["pos"] as Vector2) + (fl["vel"] as Vector2) * delta
		fl["rot"] = float(fl["rot"]) + float(fl["spin"]) * delta
		fl["life"] = float(fl["life"]) - delta
	_flying = _flying.filter(func(fl: Dictionary) -> bool: return float(fl["life"]) > 0.0)
	queue_redraw()


## A push of air from [param at] (global), e.g. a heavy landing or a sword swing: tufts within
## [param radius] are flung away from it and spring back.
func gust(at: Vector2, radius: float, strength: float) -> void:
	var c := to_local(at)
	for tf in _tufts:
		var p: Vector2 = tf["pos"]
		var d := p.distance_to(c)
		if d < radius and absf(p.y - c.y) < radius * 0.8:
			var k := 1.0 - d / radius
			tf["vel"] = float(tf["vel"]) + signf(p.x - c.x + 0.01) * strength * k


## A sword cut through [param rect] (global): every blade inside is cut down and its top flies off.
func cut(rect: Rect2) -> int:
	var local := Rect2(to_local(rect.position), rect.size)
	var n := 0
	for tf in _tufts:
		var p: Vector2 = tf["pos"]
		if not local.grow(10.0).has_point(p - Vector2(0, 18)):
			continue
		for b in tf["blades"]:
			if float(b["cut"]) > 0.4:
				var top := p + Vector2(float(b["dx"]), -float(b["len"]) * 0.7)
				_flying.append({"pos": top, "vel": Vector2(randf_range(-160, 160), randf_range(-420, -200)),
					"rot": 0.0, "spin": randf_range(-14, 14), "len": float(b["len"]) * 0.55, "life": 0.9, "shade": float(b["shade"])})
				b["cut"] = 0.3
				n += 1
	return n


func _blade_color(shade: float) -> Color:
	return _dark.lerp(_light, 0.25 + shade * 0.6)


var _batch: MeshBatch   ## every blade of the room in one mesh, refilled each frame (was 600 to 2900 draw calls)


func _draw() -> void:
	if _batch == null:
		_batch = MeshBatch.new(self)
	_batch.begin()
	for tf in _tufts:
		var p: Vector2 = tf["pos"]
		var sway := sin(_t * 1.6 + float(tf["phase"])) * 0.12 + sin(_t * 3.1 + float(tf["phase"]) * 1.7) * 0.04
		for b in tf["blades"]:
			var length := float(b["len"]) * float(b["cut"])
			var ang := float(b["lean"]) + sway + float(tf["bend"])
			var base := p + Vector2(float(b["dx"]), 0)
			var col := _blade_color(float(b["shade"]))
			match _kind:
				"crystals":
					var tip := base + Vector2(sin(ang * 0.3), -cos(ang * 0.3)) * length * 0.8
					_batch.convex(PackedVector2Array([base + Vector2(-5, 0), tip, base + Vector2(5, 0)]), col)
					_batch.line(base, tip, Color(1, 1, 1, 0.35), 1.5, true)
				"paper":
					var tip2 := base + Vector2(sin(ang), -cos(ang)) * length
					var side := Vector2(cos(ang), sin(ang)) * 6.0
					_batch.poly(PackedVector2Array([base - side * 0.4, tip2 - side, tip2 + side * 0.6, base + side * 0.4]), col)
					_batch.line(base, tip2, _dark, 1.5, true)
				_:
					_draw_blade(base, length, ang, col)
	for fl in _flying:
		var a := clampf(float(fl["life"]) / 0.9, 0.0, 1.0)
		var d := Vector2(sin(float(fl["rot"])), -cos(float(fl["rot"]))) * float(fl["len"])
		_batch.line(fl["pos"] as Vector2 - d * 0.5, fl["pos"] as Vector2 + d * 0.5, Color(_blade_color(float(fl["shade"])), a), 3.0, true)
	_batch.flush(true)


## One tapered curved blade: three segments that bend more toward the tip.
func _draw_blade(base: Vector2, length: float, ang: float, col: Color) -> void:
	var pts := PackedVector2Array([base])
	var p := base
	for i in range(1, 4):
		var a := ang * (float(i) / 3.0) * 1.4
		p += Vector2(sin(a), -cos(a)) * length / 3.0
		pts.append(p)
	for i in range(3):
		_batch.line(pts[i], pts[i + 1], col, 4.0 - i * 1.2, true)
