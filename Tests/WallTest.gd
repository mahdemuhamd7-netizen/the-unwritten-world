extends Node
## No seals and no save button: every way out is open or behind a wall the sword breaks, the boss's
## wall only cracks once he falls, broken walls stay broken, and passing a hidden save point saves.
## Usage: godot --headless --fixed-fps 60 --path . res://Tests/WallTest.tscn

var failures := 0
var m: Node


func _w(n: int) -> void:
	for i in range(n):
		await get_tree().physics_frame


func _check(ok: bool, what: String) -> void:
	print("WALL %s %s" % ["ok" if ok else "FAIL", what])
	if not ok:
		failures += 1


## Real sword blows until the wall is gone. Returns how many it took (-1: it still stands).
func _hack(w: BreakWall, blows: int) -> int:
	var p: PlayerController = m.player
	p.invuln = 99.0
	for i in range(blows):
		if not is_instance_valid(w):
			return i
		var inside := 1.0 if w.rect.position.x < 10.0 else -1.0   # stand on the room's side of it
		p.global_position = Vector2(w.rect.get_center().x + inside * 92.0, w.rect.end.y - PlayerController.HALF.y - 2.0)
		p.velocity = Vector2.ZERO
		p.facing = -int(inside)
		await _w(2)
		Input.action_press("attack")
		await _w(2)
		Input.action_release("attack")
		await _w(40)
	return blows if not is_instance_valid(w) else -1


func _ready() -> void:
	await _w(3)
	m = load("res://Scenes/Main.tscn").instantiate()
	add_child(m)
	await _w(3)
	m.call("_new_game", true)
	await _w(20)
	var walled := {}
	for r in RoomData.ROOMS:
		for l in r["links"]:
			if l.get("wall", false):
				walled[String(r["id"])] = l
			if l.has("sealed"):
				_check(false, "%s still has a seal" % r["id"])
	_check(walled.size() > 10, "%d breakable walls in the world" % walled.size())
	var tried := 0
	for id in walled:
		if id == "boss_calligrapher" or tried >= 5:
			continue
		tried += 1
		m.enter_room(id)
		await _w(20)
		_check(m.room.walls.size() == 1, "%s has one wall" % id)
		var n: int = await _hack(m.room.walls[0], 6)
		_check(n == BreakWall.HITS, "%s wall fell after %d blows" % [id, n])
		m.enter_room(id)
		await _w(10)
		_check(m.room.walls.is_empty(), "%s stays open" % id)
	m.enter_room("enemies")
	await _w(20)
	_check(m.room.walls.size() == 1 and m.room.walls[0].solid, "the way to the tower waits for the relation")
	m.enter_room("boss_calligrapher")
	await _w(20)
	var bw: BreakWall = m.room.walls[0]
	_check(bw.solid, "the boss's wall is solid")
	m.room.boss._die()
	await _w(5)
	_check(not bw.solid, "it cracks when he falls")
	_check(await _hack(bw, 6) == BreakWall.HITS, "and then breaks")
	for r in RoomData.ROOMS:
		if not (r.get("lecterns", []) as Array).is_empty() and String(r["id"]) != "movement":
			m.enter_room(String(r["id"]))
			await _w(30)
			var sp: SavePoint = m.room.find_children("*", "SavePoint", true, false)[0]
			var p: PlayerController = m.player
			p.global_position = sp.global_position + Vector2(0, -900)   # away first: he may enter standing on it
			await _w(4)
			p.health.damage(1.0)
			var hurt := p.health.current
			p.global_position = sp.global_position - Vector2(0, PlayerController.HALF.y + 2.0)
			p.velocity = Vector2.ZERO
			await _w(12)
			_check(p.health.current > hurt, "%s: passing restores his health" % r["id"])
			_check(GameState.last_room == r["id"] and GameState.last_pos.distance_to(p.position) < 40.0, "and saves there")
			break
	print("WALL RESULT: %d failure(s)" % failures)
	get_tree().quit(failures)
