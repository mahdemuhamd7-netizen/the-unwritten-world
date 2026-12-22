extends Node
## Climbs out of every passage under a boss's hall and every shaft between regions, with the real hero
## and the real change of rooms: from the last ledge, up the well, onto the floor above.
## Usage: godot --headless --fixed-fps 60 --path . res://Tests/OpenWays.tscn  (-- part=0/4)

var m: Node
var bad := 0
var n := 0


func _ready() -> void:
	m = load("res://Scenes/Main.tscn").instantiate()
	add_child(m)
	for i in range(3):
		await get_tree().physics_frame
	m.call("_new_game", true)
	m.hud.visible = false
	var part := 0   # "part=2/4" climbs every fourth room only
	var parts := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("part="):
			part = int(a.substr(5).get_slice("/", 0))
			parts = int(a.get_slice("/", 1))
	var at := -1
	for r: Dictionary in RoomData.ROOMS:
		if not (String(r["id"]).begins_with("under_") or String(r["id"]).ends_with("_climb")):
			continue
		at += 1
		if at % parts != part:
			continue
		for l: Dictionary in r["links"]:
			if l["side"] == "top":
				await _climb(String(r["id"]), l)
	print("WAYS %d climbed" % n)
	print("RESULT: ", "PASS" if bad == 0 and n > 50 / parts else "FAIL")
	get_tree().quit(0 if bad == 0 else 1)


func _climb(id: String, l: Dictionary) -> void:
	n += 1
	var up := RoomData.get_room(String(l["to"]))
	var hole := 0
	for k: Dictionary in up["links"]:
		if k["to"] == id:
			hole = int(k["at"])
	var high := int(up["size"][1])
	var left := false   # on which side of the opening is the step in the well?
	for s: Array in up["solids"]:
		if s[1] == high - 1 and s[0] <= hole - 1 and hole - 1 < s[0] + s[2]:
			left = not _solid(up, hole - 1, high - 2)
	var way := "move_left" if left else "move_right"
	m.enter_room(id)
	m.room.visible = false
	for i in range(3):
		await get_tree().physics_frame
	var p: PlayerController = m.player
	p.position = Vector2((float(l["at"]) + (0.5 if left else 2.5)) * 96.0, 96.0 - PlayerController.HALF.y - 1.0)
	var good := false
	for i in range(60 * 5):
		await get_tree().physics_frame
		p = m.player
		p.invuln = 1.0
		if m.current_id == up["id"]:
			Input.action_press(way)
			if p.is_on_floor() and absf(p.position.y + PlayerController.HALF.y - (high - 3) * 96.0) < 6.0:
				good = true
				break
		if i % 40 == 0:
			Input.action_press("jump")
		elif i % 40 == 36:
			Input.action_release("jump")
	Input.action_release("jump")
	Input.action_release(way)
	if not good:
		bad += 1
		print("FAIL %s -> %s: at %s in %s" % [id, up["id"], m.player.position / 96.0, m.current_id])


func _solid(r: Dictionary, x: int, y: int) -> bool:
	for s: Array in r["solids"]:
		if s[0] <= x and x < s[0] + s[2] and s[1] <= y and y < s[1] + s[3]:
			return true
	return false
