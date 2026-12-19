class_name BossStateMachine
extends Node
## Named states with an optional duration. The controller reacts to timeouts.

signal state_changed(from: String, to: String)
signal timed_out(state: String)

var state := "none"
var time_left := 0.0
var elapsed := 0.0


func change(new_state: String, duration := -1.0) -> void:
	var old := state
	state = new_state
	time_left = duration
	elapsed = 0.0
	state_changed.emit(old, new_state)


func update(delta: float) -> void:
	elapsed += delta
	if time_left > 0.0:
		time_left -= delta
		if time_left <= 0.0:
			time_left = 0.0
			timed_out.emit(state)


func is_in(names: Array) -> bool:
	return names.has(state)
