extends Node
## A close look at the hero in motion (run, jump, turn, stand), the camera pulled in: to judge his
## animation and the scarf. Usage: godot --path . --write-movie out.avi --fixed-fps 30 res://Tests/ScarfReel.tscn

func _ready() -> void:
	SettingsManager.set_value("show_touch_controls", false)
	_run.call_deferred()


func _f(n: int) -> void:
	for i in range(n):
		await get_tree().physics_frame


func _run() -> void:
	await _f(3)
	var main: Node = load("res://Scenes/Main.tscn").instantiate()
	add_child(main)
	await _f(5)
	main.call("_new_game", true)
	await _f(20)
	main.call("enter_room", "movement", Vector2(3.0 * 96.0, 9.0 * 96.0))
	await _f(10)
	var p := main.get("player") as PlayerController
	p.controls_locked = 0.0
	await _f(30)
	Input.action_press("move_right")
	await _f(45)
	Input.action_press("jump")
	await _f(16)
	Input.action_release("jump")
	await _f(30)
	Input.action_release("move_right")
	Input.action_press("move_left")   # a sharp turn
	await _f(25)
	Input.action_release("move_left")
	await _f(40)   # standing: the scarf settles
	Input.action_press("attack")
	await _f(3)
	Input.action_release("attack")
	await _f(30)
	print("SCARF REEL DONE")
	get_tree().quit()


func _process(_d: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam != null:
		cam.zoom = Vector2(2.2, 2.2)
