class_name Hurtbox2D
extends Area2D
## Something that can be hit. Forwards hits to its entity's take_hit(damage, from_pos, kind, source).

var entity: Node
var team := ""
var kind := "body"   ## "head" marks the blind calligrapher's weak point


func setup(p_entity: Node, p_team: String, size: Vector2, offset := Vector2.ZERO, p_kind := "body") -> void:
	entity = p_entity
	team = p_team
	kind = p_kind
	collision_layer = WorldPhysics.LAYER_HURTBOX
	collision_mask = 0
	monitoring = false
	monitorable = true
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	cs.position = offset
	add_child(cs)


func receive_hit(damage: float, from_pos: Vector2, attacker_team: String, source := "melee") -> bool:
	if attacker_team == team or entity == null or not is_instance_valid(entity):
		return false
	if entity.has_method("take_hit"):
		return entity.take_hit(damage, from_pos, kind, source)
	return false
