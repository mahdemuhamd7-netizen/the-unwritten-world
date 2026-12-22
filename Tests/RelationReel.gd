extends Node
## A short reel of the two relations from the bible: Repetition (the ink copy cuts again where you
## cut) and Free Writing (a ledge written under your feet). Usage:
##   godot --path . --write-movie out.avi --fixed-fps 30 res://Tests/RelationReel.tscn

var main: Node


func _ready() -> void:
	SettingsManager.set_value("show_touch_controls", false)
	_run.call_deferred()


func _f(n: int) -> void:
	for i in range(n):
		await get_tree().physics_frame


func _pass(kind: int, cut: bool) -> void:
	GameState.unlocked_kinds = [SurfaceResolver.Kind.CONTINUITY, kind]
	main.call("enter_room", "puzzle_2", Vector2(3.5 * 96.0, 13.0 * 96.0))
	await _f(30)
	var seams: Dictionary = main.get("room").get("seams_by_id")
	SeamManager.write_link(seams["A"], seams["B"], kind, "player")
	var p := main.get("player") as Node2D
	p.set("controls_locked", 0.0)
	if cut:   # a few cuts on the way to the seam: the copy will make them again
		Input.action_press("move_right")
		for i in range(4):
			Input.action_press("attack")
			await _f(3)
			Input.action_release("attack")
			await _f(9)
		Input.action_release("move_right")
	p.global_position = Vector2(5.5 * 96.0, 12.0 * 96.0)
	p.set("velocity", Vector2(0, 900))
	await _f(150)


func _run() -> void:
	await _f(3)
	main = load("res://Scenes/Main.tscn").instantiate()
	add_child(main)
	await _f(5)
	main.call("_new_game", true)
	await _f(20)
	await _pass(SurfaceResolver.Kind.ECHO, true)
	await _pass(SurfaceResolver.Kind.QUILL, false)
	print("RELATION REEL DONE")
	get_tree().quit()
