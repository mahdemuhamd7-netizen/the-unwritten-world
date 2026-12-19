extends Node
## Plays a scripted run of the demo for the trailer, recorded by Godot's movie maker in CI:
##   godot --write-movie trailer.avi --fixed-fps 30 --resolution 1920x1080 res://Tests/TrailerCapture.tscn
## Each clip prints "CLIP <name> <first frame> <last frame>" so the edit can cut them apart.
## No touch buttons on screen; the hero is driven through the same input actions a player uses.

var main: Node
var _frame := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # keep counting frames while the shop pauses the game
	SettingsManager.set_value("show_touch_controls", false)
	SettingsManager.set_value("language", "en")
	_run.call_deferred()


func _process(_delta: float) -> void:
	_frame += 1


func _wait(n: int) -> void:
	for i in range(n):
		await get_tree().process_frame


func _clip_start(name: String) -> int:
	print("CLIP_START ", name, " ", _frame)
	return _frame


func _clip_end(name: String, start: int) -> void:
	print("CLIP ", name, " ", start, " ", _frame)


## Runs one way for [param frames], jumping every [param every] frames (held for a full jump).
func _run_and_jump(dir: String, frames: int, every := 0, attack_every := 0) -> void:
	Input.action_press(dir)
	for f in range(frames):
		if every > 0 and f % every == 4:
			Input.action_press("jump")
		if every > 0 and f % every == 16:
			Input.action_release("jump")
		if attack_every > 0 and f % attack_every == 0:
			Input.action_press("attack")
		if attack_every > 0 and f % attack_every == 2:
			Input.action_release("attack")
		await get_tree().process_frame
	Input.action_release(dir)
	Input.action_release("jump")
	Input.action_release("attack")


func _run() -> void:
	await _wait(5)
	main = load("res://Scenes/Main.tscn").instantiate()
	add_child(main)
	await _wait(10)
	# 1. the story: the quill writes the city, then the hero is born
	var layer := CanvasLayer.new()
	layer.layer = 60
	add_child(layer)
	var intro := IntroScene.new()
	layer.add_child(intro)
	var s := _clip_start("intro_city")
	await _wait(170)
	_clip_end("intro_city", s)
	intro.set("_i", 3)
	intro.set("_t", 0.0)
	s = _clip_start("intro_birth")
	await _wait(190)
	_clip_end("intro_birth", s)
	layer.queue_free()
	main.call("_new_game", true)
	for t in ["nib", "bomb", "snare"]:
		GameState.give_tool(t)
	await _wait(30)
	# 2. running and jumping through the City of Margins
	s = _clip_start("city_run")
	await _run_and_jump("move_right", 170, 34)
	_clip_end("city_run", s)
	# 3. writing a relation: read, link two seams, walk through the wall
	main.call("enter_room", "puzzle_1", Vector2(3.0 * 96.0, 7.0 * 96.0))
	await _wait(20)
	s = _clip_start("seam_link")
	await _run_and_jump("move_right", 40)
	MobileInputManager.read_latched = true
	await _wait(25)
	var room: Node = main.get("room")
	var seams: Dictionary = room.get("seams_by_id")
	if seams.has("A") and seams.has("B"):
		SeamManager.write_link(seams["A"], seams["B"], 0, "player")
	MobileInputManager.read_latched = false
	await _wait(10)
	await _run_and_jump("move_right", 120)
	_clip_end("seam_link", s)
	# 4. the sword against the margin moths
	main.call("enter_room", "enemies", Vector2(8.0 * 96.0, 7.0 * 96.0))
	await _wait(15)
	s = _clip_start("moths")
	GameState.belt_active = 1   # ink bomb into the pair of moths
	(main.get("player") as Node).call("use_tool")
	await _wait(30)
	await _run_and_jump("move_right", 130, 0, 9)
	_clip_end("moths", s)
	# 5. the Drowned Ink Archive: the page storm
	main.call("enter_room", "page_storm", Vector2(9.0 * 96.0, 8.0 * 96.0))
	await _wait(15)
	s = _clip_start("page_storm")
	GameState.belt_active = 0   # nib darts at the pages
	for k in range(3):
		(main.get("player") as Node).call("use_tool")
		await _wait(14)
	await _run_and_jump("move_right", 50, 40, 8)
	await _run_and_jump("move_left", 70, 35, 8)
	_clip_end("page_storm", s)
	# 6. climbing the archive's stacks
	main.call("enter_room", "archive_stacks", Vector2(4.0 * 96.0, 10.0 * 96.0))
	await _wait(15)
	s = _clip_start("archive_climb")
	await _run_and_jump("move_right", 170, 30)
	_clip_end("archive_climb", s)
	# 7. the Blind Calligrapher
	main.call("enter_room", "boss_calligrapher")
	await _wait(60)
	s = _clip_start("boss")
	await _run_and_jump("move_right", 90, 45, 10)
	await _run_and_jump("move_left", 60, 30, 10)
	await _run_and_jump("move_right", 60, 0, 8)
	_clip_end("boss", s)
	# 8. the cartographer's shop
	GameState.coins = 24
	main.call("enter_room", "first_line_gallery", Vector2(11.5 * 96.0, 4.0 * 96.0))
	await _wait(20)
	s = _clip_start("cartographer")
	await _run_and_jump("move_right", 20)
	await _wait(25)
	var hud: Node = main.get("hud")
	hud.call("_open_shop")
	await _wait(110)
	hud.call("_close_shop")
	_clip_end("cartographer", s)
	# 9. the title
	main.call("show_menu")
	s = _clip_start("title")
	await _wait(120)
	_clip_end("title", s)
	print("TRAILER CAPTURE DONE")
	get_tree().quit(0)
