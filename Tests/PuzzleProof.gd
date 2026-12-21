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
	print("RESULT: ", "PASS" if _fails == 0 else "FAIL (%d)" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
