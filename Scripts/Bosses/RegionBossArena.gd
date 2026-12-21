class_name RegionBossArena
extends Node2D
## Where a region's guardian waits (the region's last room). Once the hero is well inside, the ways
## out close behind him with ink, the screen narrows to a stage, the boss rises and its name is
## written across the screen; when it falls, the ways open again. A beaten boss never returns.

const T := WorldPhysics.TILE

var room: Room
var boss: RegionBoss
var boss_id := ""
var tops: Array[Dictionary] = []
var _walls: Array[Rect2] = []
var _body: StaticBody2D
var _started := false
var _ended := false
var _seal_a := 0.0


## The arena of each region: its last room by order, not a shaft, with a wide floor.
static var _arena := {}


static func boss_for_room(data: Dictionary) -> String:
	if _arena.is_empty():
		var best := {}
		for r in RoomData.ROOMS:
			var reg := String(r.get("region", "city"))
			if String(r["id"]).ends_with("_shaft") or r.has("boss") or int(r["size"][0]) < 24:
				continue
			if not best.has(reg) or int(r.get("order", 0)) > int(best[reg].get("order", 0)):
				best[reg] = r
		for bid in RegionBoss.BOSSES:
			var reg := String(RegionBoss.BOSSES[bid]["region"])
			if best.has(reg):
				_arena[String(best[reg]["id"])] = bid
	return String(_arena.get(String(data["id"]), ""))


func _ready() -> void:
	z_index = 20
	var floor_y := 0.0
	var wide := 0.0
	for tp in tops:
		var w := float(tp["x1"]) - float(tp["x0"])
		if w > wide or (w >= wide * 0.8 and float(tp["y"]) > floor_y):
			wide = w
			floor_y = float(tp["y"])
	var spawn := room.spawn_position()
	boss = RegionBoss.new()
	boss.setup(boss_id)
	boss.floor_y = floor_y
	boss.ceil_y = T * 1.2
	boss.room_w = room.room_size.x
	var x := room.room_size.x - T * 5.0 if spawn.x < room.room_size.x * 0.5 else T * 5.0
	boss.position = Vector2(x, floor_y - 125.0 * RegionBoss.K - 4.0 if not boss.flies() else floor_y - T * 3.2)
	boss.defeated.connect(_on_defeated)
	room.add_child(boss)
	room.puzzle.register_enemy(boss)
	for l in room.links():
		_walls.append(room.opening_rect(l))


func _process(delta: float) -> void:
	if _ended:
		_seal_a = maxf(0.0, _seal_a - delta * 2.0)
		queue_redraw()
		return
	var p := get_tree().get_first_node_in_group("player") as PlayerController
	if p == null:
		return
	if not _started:
		for w in _walls:   # wait until the hero is clear of every way in
			if w.grow(T * 2.5).has_point(p.position):
				return
		_begin(p)
	_seal_a = minf(1.0, _seal_a + delta * 3.0)
	queue_redraw()


func _begin(p: PlayerController) -> void:
	_started = true
	_body = StaticBody2D.new()
	_body.collision_layer = WorldPhysics.LAYER_WORLD
	for w in _walls:
		_body.add_child(WorldObjects.rect_shape_node(w))
	add_child(_body)
	AudioManager.play("boss_sink")
	AudioManager.play_music("boss_calligrapher_1")
	p.controls_locked = 2.8
	p.velocity.x = 0.0
	if p.camera != null:
		p.camera.shake(10.0, 0.6)
		p.camera.focus = boss   # the view turns to it for the title, then holds both in frame
		p.camera.focus_weight = 0.75
	var layer := CanvasLayer.new()
	layer.layer = 25
	add_child(layer)
	var card := BossTitleCard.new()
	card.title = boss.display_name()
	card.epithet = boss.epithet()
	card.accent = RegionBoss.BOSSES[boss_id]["e"]
	layer.add_child(card)
	get_tree().create_timer(2.8).timeout.connect(func() -> void:
		if is_instance_valid(p) and p.camera != null:
			p.camera.focus_weight = 0.4
		if is_instance_valid(boss):
			boss.begin_fight())


func _on_defeated() -> void:
	_ended = true
	var p := get_tree().get_first_node_in_group("player") as PlayerController
	if p != null and p.camera != null:
		p.camera.focus = null
	if _body != null:
		_body.queue_free()
	var reg := String(RegionBoss.BOSSES[boss_id]["region"])
	AudioManager.play_music(String(RegionLook.MUSIC.get(reg, "city_of_margins")), true)


## Ink walls across the ways out while the fight lasts.
func _draw() -> void:
	if _seal_a <= 0.0:
		return
	var e: Color = RegionBoss.BOSSES[boss_id]["e"]
	var t := Time.get_ticks_msec() / 1000.0
	for w in _walls:
		draw_rect(w, Color(0.03, 0.02, 0.05, 0.92 * _seal_a))
		for i in range(int(w.size.y / 24.0) + 1):   # script running down the seal
			var y := w.position.y + fposmod(i * 24.0 + t * 40.0, w.size.y)
			draw_line(Vector2(w.position.x + 8.0, y), Vector2(w.end.x - 8.0, y + 6.0), Color(e, 0.35 * _seal_a), 3.0)
		draw_rect(w, Color(e, 0.8 * _seal_a), false, 4.0)
