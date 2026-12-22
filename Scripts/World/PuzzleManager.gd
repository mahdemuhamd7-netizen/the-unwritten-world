class_name PuzzleManager
extends Node
## Room rules: switches open doors, the goal needs (optionally) every enemy defeated.

var room_id := ""
var doors := {}
var enemies_alive := 0
var goal_requires_clear := false
var completed := false


func register_door(d: Door) -> void:
	doors[d.door_id] = d


func register_switch(s: Switch) -> void:
	s.triggered.connect(_on_switch)


func _on_switch(opens: String) -> void:
	if doors.has(opens) and is_instance_valid(doors[opens]):
		doors[opens].open()
		doors.erase(opens)


func register_enemy(e: Node) -> void:
	enemies_alive += 1
	e.connect("defeated", _on_enemy_gone, CONNECT_ONE_SHOT)


## An enemy taken out of the room without being fought (the region's guardian fights alone).
func unregister_enemy(e: Node) -> void:
	if e.is_connected("defeated", _on_enemy_gone):
		e.disconnect("defeated", _on_enemy_gone)
		enemies_alive -= 1


func _on_enemy_gone() -> void:
	enemies_alive -= 1
	if enemies_alive <= 0 and not completed:
		EventBus.enemies_cleared.emit()
		if goal_requires_clear:
			pass   # no words on screen: the world shows it


func reach_goal() -> void:
	if completed:
		return
	if goal_requires_clear and enemies_alive > 0:
		pass   # no words on screen: the world shows it
		return
	completed = true
	AudioManager.play("goal")
	EventBus.room_completed.emit(room_id)
