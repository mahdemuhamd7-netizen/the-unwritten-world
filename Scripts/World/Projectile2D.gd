class_name Projectile2D
extends Node2D
## Ink ball / ink drop. Travels through relations with the same rules as everything else.
## A projectile that passes through a relation the player wrote becomes "returned" and changes sides.

var velocity := Vector2.ZERO
var radius := 12.0
var team := "enemy"
var damage := 1.0
var life := 6.0
var color := Color(0.1, 0.1, 0.15)
var returned := false
var traveler := SeamTraveler2D.new()
var _shape := CircleShape2D.new()


func _ready() -> void:
	z_index = 58
	_shape.radius = radius


func _physics_process(delta: float) -> void:
	life -= delta
	traveler.tick(delta)
	if life <= 0.0:
		queue_free()
		return
	var t := traveler.step(self, global_position, velocity, Vector2(radius, radius), delta)
	if not t.is_empty():
		global_position = t["pos"]
		reset_physics_interpolation()   # a seam crossing is a jump, not a slide
		velocity = t["vel"]
		var link: SeamLink = t["link"]
		if link.owner_tag == "player" and team != "player":
			returned = true
			team = "player"
			color = Color(0.2, 0.35, 0.9)
		if traveler.recurrence_passes > 3:
			queue_free()
			return
	else:
		global_position += velocity * delta
	queue_redraw()
	var space := get_world_2d().direct_space_state
	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = _shape
	params.transform = Transform2D(0.0, global_position)
	# switches
	params.collision_mask = WorldPhysics.LAYER_TRIGGERS
	params.collide_with_areas = true
	params.collide_with_bodies = false
	for r in space.intersect_shape(params, 4):
		var area: Object = r["collider"]
		if area.has_method("trigger"):
			area.trigger()
			queue_free()
			return
	# creatures
	var source := "returned" if returned else "projectile"
	if CombatSystem.strike(self, global_position, Vector2(radius, radius) * 2.0, team, damage, global_position - velocity.normalized() * 10.0, source) > 0:
		queue_free()
		return
	# walls
	params.collision_mask = WorldPhysics.LAYER_WORLD
	params.collide_with_areas = false
	params.collide_with_bodies = true
	if not space.intersect_shape(params, 1).is_empty():
		queue_free()


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, color)
	draw_circle(-velocity.normalized() * radius, radius * 0.6, Color(color, 0.4))
