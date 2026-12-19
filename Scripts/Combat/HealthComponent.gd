class_name HealthComponent
extends RefCounted

signal changed(current: float, maximum: float)
signal died

var maximum := 5.0
var current := 5.0


func setup(p_max: float) -> void:
	maximum = p_max
	current = p_max
	changed.emit(current, maximum)


## Raise the maximum (an upgrade); the gained part is filled straight away.
func raise_max(p_max: float) -> void:
	if p_max <= maximum:
		return
	current += p_max - maximum
	maximum = p_max
	changed.emit(current, maximum)


func damage(amount: float) -> void:
	if current <= 0.0 or amount <= 0.0:
		return
	current = maxf(0.0, current - amount)
	changed.emit(current, maximum)
	if current <= 0.0:
		died.emit()


func heal(amount: float) -> void:
	if current <= 0.0:
		return
	current = minf(maximum, current + amount)
	changed.emit(current, maximum)


func is_dead() -> bool:
	return current <= 0.0


func ratio() -> float:
	return current / maximum if maximum > 0.0 else 0.0
