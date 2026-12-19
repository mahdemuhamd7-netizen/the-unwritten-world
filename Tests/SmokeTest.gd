extends Node
## Cloud smoke test (runs in GitHub Actions): boots the real Main scene, starts a new journey,
## then enters every room of the world in turn and lets it run for a moment with the player
## holding right and jumping, so room building, the player, enemies, the boss, items, HUD and
## touch controls all execute. Any script error shows in the log; the workflow fails on it.

const FRAMES_PER_ROOM := 90


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var main: Node = load("res://Scenes/Main.tscn").instantiate()
	add_child(main)
	await _frames(10)
	main.call("_new_game", true)
	await _frames(30)
	var ids: Array = []
	for r in RoomData.ROOMS:
		ids.append(String(r["id"]))
	for id in ids:
		print("SMOKE: entering ", id)
		main.call("enter_room", id)
		await _frames(10)
		Input.action_press("move_right")
		for i in range(FRAMES_PER_ROOM):
			if i % 30 == 0:
				Input.action_press("jump")
			elif i % 30 == 8:
				Input.action_release("jump")
			if i % 20 == 10:
				Input.action_press("attack")
			elif i % 20 == 12:
				Input.action_release("attack")
			await get_tree().physics_frame
		Input.action_release("move_right")
	main.call("show_map")
	await _frames(10)
	main.call("show_menu")
	await _frames(10)
	print("SMOKE: visited ", ids.size(), " rooms")
	print("SMOKE RESULT: DONE")
	get_tree().quit(0)


func _frames(n: int) -> void:
	for i in range(n):
		await get_tree().process_frame
