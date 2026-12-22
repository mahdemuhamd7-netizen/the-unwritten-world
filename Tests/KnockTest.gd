extends Node
## Real sword blows on one walker of each build and on the boss: the struck body and the hero must
## both step back a little. Usage: godot --headless --fixed-fps 60 --path . res://Tests/KnockTest.tscn

var failures := 0
var m: Node
func _w(n: int) -> void:
	for i in range(n): await get_tree().physics_frame


func _hit(e: Node2D, half_x: float, half_y: float, tag: String) -> void:
	var p: PlayerController = m.player
	p.invuln = 99.0
	p.global_position = e.global_position + Vector2(-(half_x + 78.0), half_y - PlayerController.HALF.y - 2.0)
	p.velocity = Vector2.ZERO
	p.facing = 1
	await _w(3)
	p.global_position.x = e.global_position.x - (half_x + 78.0)
	p.facing = 1
	var ex := e.global_position.x
	var px := p.global_position.x
	Input.action_press("attack")
	await _w(2)
	Input.action_release("attack")
	var low := 1e9
	var far := -1e9
	for i in range(24):
		await _w(1)
		if is_instance_valid(e): far = maxf(far, e.global_position.x - ex)
		low = minf(low, p.global_position.x - px)
	var ok := low < -8.0 and low > -90.0 and (far > 5.0 or e is BossController)   # his robe does not budge
	if not ok:
		failures += 1
	print("KNOCK %s %s: enemy %+.0f px, hero %+.0f px" % ["ok" if ok else "FAIL", tag, far, low])


func _ready() -> void:
	await _w(3)
	m = load("res://Scenes/Main.tscn").instantiate()
	add_child(m)
	await _w(3)
	for room in ["steppe_1", "typewriter_1", "sea_1", "calligraphy_1", "city_1", "letter", "moth"]:
		var id: String = room
		if room == "letter" or room == "moth":
			for r in RoomData.ROOMS:
				if (r.get("enemies", []) as Array).any(func(e: Dictionary) -> bool: return e["type"] == room): id = r["id"]
		if RoomData.get_room(id).is_empty(): continue
		m.enter_room(id)
		await _w(40)
		for e in m.room.get_children():
			if (e is Creature and not (e as Creature).flies()) :
				await _hit(e, Creature.HALF.x * e.size, Creature.HALF.y * e.size, id + " " + e.kind)
				break
			elif e is LeadLetter or e is MarginMoth:
				await _hit(e, e.HALF.x, e.HALF.y, id + " " + room)
				break
	m.enter_room("boss_calligrapher")
	await _w(130)
	var b: BossController = m.room.boss
	b.fsm.change("recover", 9.0)
	await _hit(b, 110.0, 200.0, "boss body")
	await _w(20)
	print("KNOCK RESULT: %d failure(s)" % failures)
	get_tree().quit(failures)
