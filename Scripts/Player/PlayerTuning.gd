class_name PlayerTuning
extends Resource
## Every movement and combat number for مِداد (GDD section 3). Tweak here, never in code.

@export var run_speed := 330.0
@export var ground_accel := 2400.0
@export var ground_friction := 3000.0
@export var air_accel := 2000.0
@export var jump_height := 250.0
@export var gravity_rise := WorldPhysics.GRAVITY_RISE
@export var gravity_fall := WorldPhysics.GRAVITY_FALL
@export var coyote_time := 0.1
@export var jump_buffer := 0.12
@export var jump_cut := 0.45
@export var max_health := 5.0
@export var attack_damage := 1.0
@export var attack_cooldown := 0.28
@export var pogo_velocity := 1050.0
@export var invulnerability := 1.0


func jump_velocity() -> float:
	return sqrt(2.0 * gravity_rise * jump_height)
