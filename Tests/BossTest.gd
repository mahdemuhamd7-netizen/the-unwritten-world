extends Node
## Every region boss, met in his own arena: the ways out close, he makes his entrance, every one of
## his moves runs to its end (and some of them hurt a hero who stands still), a stagger, both roars
## and his death happen, the ways open again and he does not come back.
## Usage: godot --headless --fixed-fps 20 --path . res://Tests/BossTest.tscn [-- part=0/3]

var failures := 0
var m: Node


func _w(n: int) -> void:
	for i in range(n):
		await get_tree().physics_frame


func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("BOSS FAIL ", what)


func _until(cond: Callable, limit: int) -> bool:
	for i in range(limit):
		if cond.call():
			return true
		await get_tree().physics_frame
	return false


func _ready() -> void:
	var part := 0
	var parts := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("part="):
			part = int(a.substr(5).get_slice("/", 0))
			parts = int(a.get_slice("/", 1))
	await _w(3)
	m = load("res://Scenes/Main.tscn").instantiate()
	add_child(m)
	await _w(3)
	m.call("_new_game", true)
	await _w(5)
	var rooms := {}
	for r: Dictionary in RoomData.ROOMS:
		if r.has("boss") and r["boss"]["type"] != "blind_calligrapher":
			rooms[String(r["boss"]["type"])] = String(r["id"])
	_check(rooms.size() == BossCatalog.BOSSES.size(), "%d arenas for %d bosses" % [rooms.size(), BossCatalog.BOSSES.size()])
	var ids: Array = BossCatalog.BOSSES.keys()
	for i in range(ids.size()):
		if i % parts == part:
			await _fight(ids[i], rooms.get(ids[i], ""))
	print("BOSS RESULT: %d failure(s)" % failures)
	get_tree().quit(failures)


func _fight(id: String, room_id: String) -> void:
	m.enter_room(room_id)
	await _w(8)
	var b: GrandBoss = m.room.grand
	var p: PlayerController = m.player
	_check(b != null, id + " is not there")
	if b == null:
		return
	var floor_y := b.area.end.y - PlayerController.HALF.y - 2.0
	_check(b.state == "wait", id + " woke before the hero came in")
	p.position = Vector2(b.area.get_center().x - 260.0, floor_y)
	p.invuln = 1e9
	_check(await _until(func() -> bool: return b.state == "fight", 420), id + " never finished his entrance")
	_check(not b.gates[0]._shape.disabled, id + ": the way out stayed open")
	var moves := b.moves()
	_check(b.move == String(moves[0][0]), id + " did not open with his signature")
	for n in m.room.get_children():
		if n is Arena and not (n as Arena)._ledges.is_empty():
			await _ledge(id, (n as Arena)._ledges[0], p)
			break
	var hurts := 0
	var longest := 0.0
	var bodies := b is FoldBoss   # a boss with another body, and other blows, in every phase
	var tried := 0
	for ph: int in (range(1, b.phases() + 1) if bodies else [3]):   # else the fullest version of every move
		b.phase = ph
		if bodies:
			(b as FoldBoss).become(ph)
			(b as FoldBoss).paper.go(FoldBoss.FORMS[ph - 1]["form"], 0.01)
		for mv: Array in b.moves():
			tried += 1
			b._cut()
			b._clear_blows()
			await _w(16)
			b.position = Vector2(b.area.get_center().x + 300.0, b.rest_y())
			p.invuln = 0.0
			p.health.current = 99.0
			p.position = Vector2(b.area.get_center().x - 200.0, floor_y)
			var done := [false]
			var run := func() -> void:
				await b.use(String(mv[0]), mv[1])
				done[0] = true
			run.call()
			var t := 0
			while not done[0] and t < 1500:
				await get_tree().physics_frame
				t += 1
			longest = maxf(longest, t / 60.0)
			_check(done[0], "%s: %s (phase %d) never ended" % [id, mv[0], ph])
			_check(b.area.grow(6.0).encloses(Rect2(b.position - b.half * 0.98, b.half * 1.96)), "%s: %s left him outside at %s" % [id, mv[0], b.position])
			if p.health.current < 99.0:
				hurts += 1
	_check(hurts >= (3 if not bodies else 12), "%s: only %d of his moves touch a hero who stands still" % [id, hurts])
	p.invuln = 1e9
	b._cut()
	b._clear_blows()
	b.phase = 1
	if bodies:
		(b as FoldBoss).become(1)
	b.state = "fight"
	b._brain()
	var blows := 0
	var seen := {}
	while b.state != "dead" and blows < 200:
		if b.take_hit(1.0, b.position + Vector2(-200, 0)):
			blows += 1
		seen[b.state] = true
		await _w(3)
	_check(seen.has("stagger") and seen.has("roar") and b.phase == b.phases(), "%s: seen only %s" % [id, seen.keys()])
	_check(blows == int(b.hp_max), "%s took %d blows, not %d" % [id, blows, int(b.hp_max)])
	_check(GameState.bosses_defeated.has("boss_" + id), id + " is not remembered as beaten")
	var bid := b.get_instance_id()
	_check(await _until(func() -> bool: return not is_instance_id_valid(bid), 700), id + " never went away")
	_check(m.room.find_children("*", "InkGate", true, false).all(func(g: InkGate) -> bool: return g._shape.disabled), id + ": the way stayed shut")
	m.enter_room(room_id)
	await _w(5)
	_check(m.room.grand == null, id + " came back")
	print("BOSS %s: %d of %d moves reach a still hero, longest %.1f s, %d blows" % [id, hurts, tried, longest, blows])


## A ledge of his hall carries the hero, falls under him, and comes back.
func _ledge(id: String, g: Dictionary, p: PlayerController) -> void:
	var stand := float(g["at"].y) - PlayerController.HALF.y
	p.position = Vector2(g["at"].x, stand - 8.0)
	p.velocity = Vector2.ZERO
	await _until(func() -> bool:
		p.position.x = g["at"].x
		return false, 30)
	_check(absf(p.position.y - stand) < 4.0, id + ": the ledge does not carry the hero")
	_check(await _until(func() -> bool:
		p.position.x = g["at"].x   # his wind may drag him off; the ledge is what is tested here
		return float(g["gone"]) > 0.0, 200), id + ": the ledge never falls")
	await _w(40)
	_check(p.position.y > stand + 100.0, id + ": the hero hangs in the air where the ledge was")
	_check(await _until(func() -> bool: return float(g["gone"]) <= 0.0 and not (g["shape"] as CollisionShape2D).disabled, 260), id + ": the ledge never returns")
