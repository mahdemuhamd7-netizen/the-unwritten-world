class_name InkOrb
extends Node2D
## A slow ball of ink spat by shooter creatures. It glows before it can be dodged, bursts on walls,
## and a sword cut or parry pops it.

var vel := Vector2.ZERO
var tint := Color(0.9, 0.3, 0.3)
var _life := 4.0
var _t := 0.0


func _physics_process(delta: float) -> void:
	_t += delta
	_life -= delta
	var from := global_position
	position += vel * delta
	var q := PhysicsRayQueryParameters2D.create(from, global_position, WorldPhysics.LAYER_WORLD)
	if _life <= 0.0 or not get_world_2d().direct_space_state.intersect_ray(q).is_empty():
		_pop()
		return
	var p := get_tree().get_first_node_in_group("player") as PlayerController
	if p != null and not p.dead and p.global_position.distance_to(global_position) < 34.0:
		p.take_hit(1.0, global_position)
		_pop()
		return
	queue_redraw()


## Popped by anything that deals a hit to it (thrown tools, bursts).
func take_hit(_damage: float, _from_pos: Vector2, _kind := "body", _source := "melee") -> bool:
	_pop()
	return true


func _pop() -> void:
	InkFX.splash(get_parent(), position, position - vel.normalized() * 30.0, 8, tint.darkened(0.5), 260.0)
	queue_free()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 18.0 + sin(_t * 10.0) * 2.0, Color(tint, 0.25))
	draw_circle(Vector2.ZERO, 11.0, tint.darkened(0.55))
	draw_circle(Vector2(-3, -3), 4.0, tint.lightened(0.4))
