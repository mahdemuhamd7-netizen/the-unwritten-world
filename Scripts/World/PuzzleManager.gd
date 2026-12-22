class_name PuzzleManager
extends Node
## Room rules: switches open doors; reaching the far side of a puzzle room marks it completed.

var room_id := ""
var doors := {}
var enemies_alive := 0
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


func _on_enemy_gone() -> void:
	enemies_alive -= 1
	if enemies_alive <= 0 and not completed:
		EventBus.enemies_cleared.emit()


func reach_goal() -> void:
	if completed:
		return
	completed = true
	EventBus.room_completed.emit(room_id)
