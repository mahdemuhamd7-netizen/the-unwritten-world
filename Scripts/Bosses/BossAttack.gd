class_name BossAttack
extends Resource
## One boss attack as data. New attacks are new .tres files, not new code paths in the controller.

@export var id := ""
@export var display_name := ""
@export var telegraph := 0.7     ## every attack has a visible and audible warning (fairness rule)
@export var active := 0.2
@export var recover := 0.6
@export var damage := 1.0
@export var min_phase := 1
@export var weight := 1.0
@export var min_range := 0.0     ## horizontal distance in tiles to the last heard position
@export var max_range := 99.0
