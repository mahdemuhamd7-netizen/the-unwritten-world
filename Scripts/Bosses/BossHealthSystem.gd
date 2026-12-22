class_name BossHealthSystem
extends Node

signal depleted

var health := HealthComponent.new()


func setup(maximum: float) -> void:
	health.died.connect(func() -> void: depleted.emit())
	health.setup(maximum)


func apply(amount: float) -> void:
	health.damage(amount)


func ratio() -> float:
	return health.ratio()
