class_name BossPhaseManager
extends Node
## Phases change behaviour and the arena, not only speed or damage (GDD section 7).

signal phase_changed(phase: int)

var thresholds: Array[float] = [0.6, 0.25]   ## health ratio that starts phase 2, phase 3
var phase := 1


func check(ratio: float) -> bool:
	var p := 1
	for t in thresholds:
		if ratio < t:
			p += 1
	if p > phase:
		phase = p
		phase_changed.emit(phase)
		EventBus.boss_phase_changed.emit(phase)
		return true
	return false
