extends Node
## Proves the opening puzzles open with the basic relation alone (Dec 21, the owner: the main path
## needs only the basic link; the other relations are optional finds). Drives the hero with the
## same input actions a player uses, writes the one link the room asks for, and checks the goal.
## Usage: godot --path . res://Tests/PuzzleProof.tscn   (prints PROOF <room> PASS/FAIL, then RESULT)

var main: Node
var _fails := 0


func _ready() -> void:
	SettingsManager.set_value("show_touch_controls", false)
	_run.call_deferred()


func _wait(n: int) -> void:
	for i in range(n):
		await get_tree().physics_frame


func _hold(action: String, frames: int, jump_at := -1, jump_len := 14) -> void:
	Input.action_press(action)
	for f in range(frames):
		if f == jump_at:
			Input.action_press("jump")
		if f == jump_at + jump_len:
			Input.action_release("jump")
		await get_tree().physics_frame
	Input.action_release(action)
	Input.action_release("jump")


func _link(a: String, b: String) -> bool:
	var seams: Dictionary = main.get("room").get("seams_by_id")
	if not (seams.has(a) and seams.has(b)):
		return false
	return SeamManager.write_link(seams[a], seams[b], SurfaceResolver.Kind.CONTINUITY, "player") != null


func _player() -> Node2D:
	return main.get("player") as Node2D


## Drops the hero into floor seam A of puzzle_2 (a tall room) with a link of [param kind] to floor seam B and
## measures what happens after the exit: highest rise above B (tiles), fastest fall, frames hovering.
func _exit_run(kind: int) -> Dictionary:
	GameState.unlocked_kinds = [SurfaceResolver.Kind.CONTINUITY]
	if kind != SurfaceResolver.Kind.CONTINUITY:
		GameState.unlocked_kinds.append(kind)
	main.call("enter_room", "puzzle_2", Vector2(5.5 * 96.0, 12.0 * 96.0))   # in the air above seam A
	await _wait(2)
	var seams: Dictionary = main.get("room").get("seams_by_id")
	var link := SeamManager.write_link(seams["A"], seams["B"], kind, "player")
	var p := _player()
	p.set("velocity", Vector2(0, 900))
	var crossed := false
	var top := INF
	var fall := 0.0
	var still := 0
	var echoes := 0
	var on_ink := 0
	var last_y := p.global_position.y
	for f in range(240):
		await get_tree().physics_frame
		for n in main.get("room").get_children():
			if n is InkEcho:
				echoes += 1
			elif n is InkLedge and (p as CharacterBody2D).is_on_floor() and absf(p.global_position.y - (n as Node2D).global_position.y) < 80.0:
				on_ink += 1
		var pos := p.global_position
		if not crossed and pos.x > 13.0 * 96.0:
			crossed = true
		if crossed:
			top = minf(top, pos.y)
			fall = maxf(fall, (p.get("velocity") as Vector2).y)
			if absf(pos.y - last_y) < 0.5 and not (p as CharacterBody2D).is_on_floor():
				still += 1
		last_y = pos.y
	var rise := (11.0 * 96.0 - top) / 96.0 if crossed else 0.0
	return {"linked": link != null, "rise": rise, "fall": fall, "still": still, "echo": echoes, "on_ink": on_ink}


func _report(room: String, ok: bool, why: String) -> void:
	print("PROOF ", room, " ", "PASS" if ok else "FAIL", " ", why)
	if not ok:
		_fails += 1


func _run() -> void:
	await _wait(5)
	main = load("res://Scenes/Main.tscn").instantiate()
	add_child(main)
	await _wait(20)
	main.call("_new_game", true)
	await _wait(30)
	# puzzle 3: spikes across the floor; drop into the floor seam before them, rise from the one after
	main.call("enter_room", "puzzle_3", Vector2(2.0 * 96.0, 7.5 * 96.0))
	await _wait(30)
	var linked := _link("A", "B")
	var best := 0.0
	Input.action_press("move_right")
	for f in range(360):
		if f % 50 == 10:
			Input.action_press("jump")
		if f % 50 == 24:
			Input.action_release("jump")
		await get_tree().physics_frame
		best = maxf(best, _player().global_position.x)
	Input.action_release("move_right")
	Input.action_release("jump")
	_report("puzzle_3", linked and best > 21.0 * 96.0, "linked=%s furthest_x=%.0f" % [linked, best / 96.0])
	# puzzle 4: a floor seam on brittle vellum and a ceiling seam above it: each fall comes back faster
	main.call("enter_room", "puzzle_4", Vector2(2.0 * 96.0, 3.5 * 96.0))
	await _wait(30)
	linked = _link("A", "B")
	var deepest := 0.0
	Input.action_press("move_right")
	var holding := true
	for f in range(600):
		if f == 260:   # the well has spun the hero up: scrape the link and drop onto the vellum
			for l in SeamManager.graph.links.duplicate():
				SeamManager.remove_link(l, "player_scrape")
		if holding and _player().global_position.x > 7.3 * 96.0:
			Input.action_release("move_right")
			holding = false
		await get_tree().physics_frame
		deepest = maxf(deepest, _player().global_position.y)
		if OS.get_environment("PROOF_DEBUG") != "" and f % 20 == 0:
			print("  p4 f=", f, " pos=", _player().global_position / 96.0, " vel=", _player().get("velocity"))
	Input.action_release("move_right")
	_report("puzzle_4", linked and deepest > 11.0 * 96.0, "linked=%s deepest_y=%.0f" % [linked, deepest / 96.0])
	# the optional exit-kinds, each against the basic link on the same two floor seams
	var base := await _exit_run(SurfaceResolver.Kind.CONTINUITY)
	print("  basic: ", base)
	var r := await _exit_run(SurfaceResolver.Kind.DASH)
	_report("dash", r["rise"] > base["rise"] * 2.0, "rise %.1f vs basic %.1f tiles" % [r["rise"], base["rise"]])
	r = await _exit_run(SurfaceResolver.Kind.SPRING)
	_report("spring", r["rise"] > base["rise"] + 2.0, "rise %.1f vs basic %.1f tiles" % [r["rise"], base["rise"]])
	r = await _exit_run(SurfaceResolver.Kind.REBOUND)
	_report("rebound", r["rise"] > base["rise"], "rise %.1f vs basic %.1f tiles" % [r["rise"], base["rise"]])
	r = await _exit_run(SurfaceResolver.Kind.FEATHER)
	_report("feather", r["fall"] <= WorldPhysics.FEATHER_TERMINAL + 1.0, "fastest fall after exit %.0f" % r["fall"])
	r = await _exit_run(SurfaceResolver.Kind.PAUSE)
	_report("pause", r["still"] >= 60, "frames held still in the air %d" % r["still"])
	r = await _exit_run(SurfaceResolver.Kind.ECHO)
	_report("echo", r["echo"] >= 60 and base["echo"] == 0, "frames an ink copy was out %d" % r["echo"])
	r = await _exit_run(SurfaceResolver.Kind.QUILL)
	_report("quill", r["on_ink"] >= 20, "frames stood on written ink %d (basic %d)" % [r["on_ink"], base["on_ink"]])
	print("RESULT: ", "PASS" if _fails == 0 else "FAIL (%d)" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
