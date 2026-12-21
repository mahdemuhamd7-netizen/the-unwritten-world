extends Node
## A reel of the region guardians: the entrance, then each attack's warning and blow, for a few
## bosses (all of them with "-- all"). The hero cannot be hurt and keeps moving. Usage:
##   godot --path . --write-movie out.avi --fixed-fps 30 res://Tests/BossReel.tscn
## Without a movie it prints the arena of every boss and checks each one can be entered.

const SHOW := ["mother_press", "erasing_gardener", "burner_of_names", "writers_hand"]
var main: Node


func _ready() -> void:
	SettingsManager.set_value("show_touch_controls", false)
	_run.call_deferred()


func _f(n: int) -> void:
	for i in range(n):
		await get_tree().physics_frame


func _run() -> void:
	await _f(3)
	main = load("res://Scenes/Main.tscn").instantiate()
	add_child(main)
	await _f(5)
	main.call("_new_game", true)
	var arenas := {}
	for r in RoomData.ROOMS:
		var b := RegionBossArena.boss_for_room(r)
		if b != "":
			arenas[b] = String(r["id"])
	print("ARENAS %d %s" % [arenas.size(), arenas])
	var list: Array = RegionBoss.BOSSES.keys() if OS.get_cmdline_user_args().has("all") else SHOW
	for bid in list:
		if not arenas.has(bid):
			print("NO ARENA ", bid)
			continue
		main.call("enter_room", String(arenas[bid]))
		await _f(5)
		var p := get_tree().get_first_node_in_group("player") as PlayerController
		p.invuln = 9999.0
		var room: Room = main.get("room")
		p.global_position = room.to_global(Vector2(room.room_size.x * 0.5, room.spawn_position().y))
		p.reset_physics_interpolation()
		await _f(150)   # the entrance and the title card
		var boss := get_tree().get_first_node_in_group("boss") as RegionBoss
		print("BOSS %s %s" % [bid, "ok" if boss != null else "MISSING"])
		if boss == null:
			continue
		var moves := ["move_left", "move_right"]
		for i in range(9):   # several attacks, the hero dodging about
			Input.action_press(moves[i % 2])
			await _f(40)
			Input.action_release(moves[i % 2])
			if i == 4:
				boss.health.damage(boss.health.current * 0.5)   # on to its second phase
				boss._next_phase()
			await _f(30)
			p.invuln = 9999.0
		boss.health.damage(boss.health.current)   # and its fall
		await _f(90)
		print("BEATEN ", bid, " ", GameState.bosses_defeated.has(bid))
	get_tree().quit()
