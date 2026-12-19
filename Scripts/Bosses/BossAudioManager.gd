class_name BossAudioManager
extends Node
## Distinct cue for every telegraph; drone pitch follows the phase; a heartbeat in the dark phase.

var _beat := 0.0
var phase := 1


func start() -> void:
	AudioManager.play_music("boss_calligrapher_1")


func telegraph(attack_id: String) -> void:
	AudioManager.play("boss_" + {"reed_sweep": "sweep", "dot_slam": "slam", "repeated_line": "drop", "grasp": "grasp", "sink": "sink"}.get(attack_id, "write"))


func on_phase(p: int) -> void:
	phase = p
	AudioManager.play("boss_phase")
	if p == 2:
		AudioManager.play_music("boss_calligrapher_2", true)
	elif p == 3:
		AudioManager.stop_music(1.5)   # the dark phase: only the heartbeat and the ink


func _process(delta: float) -> void:
	if phase == 3:
		_beat -= delta
		if _beat <= 0.0:
			_beat = 0.85
			AudioManager.play("heartbeat")


func finish() -> void:
	phase = 0
	AudioManager.stop_music(0.5)
	AudioManager.play("boss_dead")
