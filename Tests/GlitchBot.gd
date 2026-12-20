extends Node
## Glitch sweep (runs in CI on every push): plays every room with a restless bot (runs both ways,
## jumps, short hops and swings) and watches for the glitches a player would hit:
##  - the hero falls or walks out of the room where there is no exit,
##  - the hero ends up inside rock (stuck in a wall or floor),
##  - the hero's position or speed becomes NaN or absurd,
##  - an enemy leaves its room, sinks into rock or is flung to absurd speed.
## Every finding prints "GLITCH: <room> <kind> <detail>"; the last line is
## "GLITCH RESULT: <n> issue(s)" and the process exits with 1 when n > 0.
## Usage: godot --headless --path . res://Tests/GlitchBot.tscn [-- rooms=a,b,c frames=300]

var frames_per_room := 300
var only: Array[String] = []
var issues := 0
var _seen := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("rooms="):
			for r in a.substr(6).split(","):
				only.append(r)
		elif a.begins_with("frames="):
			frames_per_room = int(a.substr(7))
	_run.call_deferred()


func _report(room: String, kind: String, detail: String) -> void:
	var key := room + "|" + kind
	if _seen.has(key):   # one line per room and kind is enough to find it
		return
	_seen[key] = true
	issues += 1
	print("GLITCH: ", room, " ", kind, " ", detail)


func _run() -> void:
	var main: Node = load("res://Scenes/Main.tscn").instantiate()
	add_child(main)
	await _frames(10)
	main.call("_new_game", true)
	await _frames(30)
	var ids: Array[String] = []
	for r in RoomData.ROOMS:
		var id := String(r["id"])
		if only.is_empty() or only.has(id):
			ids.append(id)
	for id in ids:
		await _play(main, id)
	print("GLITCH: swept ", ids.size(), " rooms")
	print("GLITCH RESULT: ", issues, " issue(s)")
	get_tree().quit(1 if issues > 0 else 0)


## One room: the bot's inputs are a fixed pattern seeded by the room name, so a failure repeats.
func _play(main: Node, id: String) -> void:
	main.call("enter_room", id)
	await _frames(4)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var dir := 1
	var stuck_frames := 0
	var enemy_stuck := {}
	for i in range(frames_per_room):
		if String(main.get("current_id")) != id:
			break   # the bot walked through an exit: that is a pass for this room
		var room := main.get("room") as Room
		var pl := main.get("player") as PlayerController
		if room == null or pl == null:
			await get_tree().physics_frame
			continue
		pl.invuln = 1.0   # the sweep is about the world, not about surviving it
		if i % 70 == 0:
			dir = -dir if rng.randf() < 0.5 else dir
		Input.action_release("move_left" if dir > 0 else "move_right")
		Input.action_press("move_right" if dir > 0 else "move_left")
		var jt := i % 37
		if jt == 0:
			Input.action_press("jump")
		elif jt == (6 if rng.randf() < 0.5 else 18):
			Input.action_release("jump")
		if i % 23 == 11:
			Input.action_press("attack")
		elif i % 23 == 13:
			Input.action_release("attack")
		await get_tree().physics_frame
		if String(main.get("current_id")) != id or not is_instance_valid(pl) or pl.dead:
			continue
		_check_player(id, room, pl)
		if _in_rock(pl, pl.global_position, PlayerController.HALF * 0.55):
			stuck_frames += 1
			if stuck_frames == 20:
				_report(id, "HERO_STUCK_IN_ROCK", "at %s" % [pl.position.round()])
		else:
			stuck_frames = 0
		if i % 5 == 0:
			_check_enemies(id, room, enemy_stuck)
	for a in ["move_left", "move_right", "jump", "attack"]:
		Input.action_release(a)


func _check_player(id: String, room: Room, pl: PlayerController) -> void:
	var p := pl.position
	if not (is_finite(p.x) and is_finite(p.y) and is_finite(pl.velocity.x) and is_finite(pl.velocity.y)):
		_report(id, "HERO_NAN", "position %s velocity %s" % [p, pl.velocity])
		return
	if pl.velocity.length() > 6000.0:
		_report(id, "HERO_FLUNG", "speed %d at %s" % [int(pl.velocity.length()), p.round()])
	var margin := 260.0   # past an exit the room changes within a frame or two
	if p.x < -margin or p.y < -margin or p.x > room.room_size.x + margin or p.y > room.room_size.y + margin:
		_report(id, "HERO_OUT_OF_ROOM", "at %s, room %s" % [p.round(), room.room_size])


func _check_enemies(id: String, room: Room, stuck: Dictionary) -> void:
	var bounds := Rect2(Vector2.ZERO, room.room_size).grow(120.0)
	for n in room.find_children("*", "", true, false):
		if not (n is Creature or n is LeadLetter or n is MarginMoth or n is PageWisp):
			continue
		var e := n as Node2D
		if not e.is_inside_tree() or e.is_queued_for_deletion():
			continue
		var p := e.position if e.get_parent() == room else room.to_local(e.global_position)
		var name := "%s(%s)" % [e.get_class() if e.get_script() == null else (e.get_script() as Script).get_global_name(), e.name]
		if not (is_finite(p.x) and is_finite(p.y)):
			_report(id, "ENEMY_NAN", name)
			continue
		if not bounds.has_point(p):
			_report(id, "ENEMY_OUT_OF_ROOM", "%s at %s" % [name, p.round()])
		if e is CharacterBody2D and (e as CharacterBody2D).velocity.length() > 4000.0:
			_report(id, "ENEMY_FLUNG", name)
		if _in_rock(e, e.global_position, Vector2(6, 6)):
			stuck[e] = int(stuck.get(e, 0)) + 1
			if int(stuck[e]) == 8:   # 8 checks = 40 frames inside rock
				_report(id, "ENEMY_IN_ROCK", "%s at %s" % [name, p.round()])
		else:
			stuck[e] = 0


## True when a small box around [param at] overlaps the room's rock.
func _in_rock(who: Node2D, at: Vector2, half: Vector2) -> bool:
	var q := PhysicsShapeQueryParameters2D.new()
	var shape := RectangleShape2D.new()
	shape.size = half * 2.0
	q.shape = shape
	q.transform = Transform2D(0.0, at)
	q.collision_mask = WorldPhysics.LAYER_WORLD
	q.collide_with_areas = false
	if who is CollisionObject2D:
		q.exclude = [(who as CollisionObject2D).get_rid()]
	return not who.get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty()


func _frames(n: int) -> void:
	for i in range(n):
		await get_tree().process_frame
