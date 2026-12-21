extends Node
## A short reel of the hero's motion and the creatures' attack tells, for the owner to watch.
## Usage: godot --path . --write-movie out.avi --fixed-fps 30 res://Tests/AnimReel.tscn

var main: Node


func _ready() -> void:
	SettingsManager.set_value("show_touch_controls", false)
	_run.call_deferred()


func _f(n: int) -> void:
	for i in range(n):
		await get_tree().physics_frame


func _press(a: String, frames: int) -> void:
	Input.action_press(a)
	await _f(frames)
	Input.action_release(a)


func _player() -> PlayerController:
	return get_tree().get_first_node_in_group("player") as PlayerController


func _creature(kind: String) -> Creature:
	var out: Array = []
	_all(main, out)
	for c in out:
		if (c as Creature).kind == kind:
			return c
	return null


func _all(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Creature:
			out.append(c)
		_all(c, out)


func _run() -> void:
	await _f(3)
	main = load("res://Scenes/Main.tscn").instantiate()
	add_child(main)
	await _f(10)
	main.call("_new_game", true)
	main.call("enter_room", "garden_2")
	await _f(40)
	var p := _player()
	p.invuln = 999.0
	# run, a held jump with its float at the top, a landing, a sharp turn, a swing
	Input.action_press("move_right")
	await _f(40)
	Input.action_press("jump")
	await _f(30)
	Input.action_release("jump")
	await _f(30)
	Input.action_release("move_right")
	await _f(20)
	await _press("move_left", 6)
	await _f(10)
	await _press("attack", 3)
	await _f(14)
	await _press("attack", 3)
	await _f(25)
	Input.action_press("move_left")
	await _f(20)
	await _press("jump", 25)
	await _f(30)
	Input.action_release("move_left")
	await _f(30)
	# the attack tells, one creature after another
	for c in [["bindery_2", "needle_darter"], ["bindery_1", "stitch_spider"], ["garden_2", "bloom_spitter"], ["garden_1", "seed_moth"]]:
		main.call("enter_room", String(c[0]))
		await _f(15)
		p = _player()
		p.invuln = 999.0
		var cr := _creature(String(c[1]))
		if cr == null:
			continue
		cr.cool = 0.0
		var side := -1.0 if cr.global_position.x > 600.0 else 1.0
		p.global_position = cr.global_position + Vector2(side * 330.0, 0.0 if cr.flies() else -10.0)
		p.reset_physics_interpolation()
		var seen := 0
		for i in range(240):
			await get_tree().physics_frame
			if cr.state == Creature.S.WINDUP:
				seen += 1
			if seen > 0 and cr.state == Creature.S.IDLE:
				break
		await _f(20)
	get_tree().quit()
