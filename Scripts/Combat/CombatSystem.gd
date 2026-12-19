class_name CombatSystem
extends RefCounted
## Instant hit queries. Every attack in the game resolves through strike().


## Hits every hurtbox (of another team) overlapping the rectangle once per entity.
## A weak point ("head") wins over the body when both are inside the rectangle.
## Returns the number of entities that accepted the hit.
static func strike(attacker: Node2D, center: Vector2, size: Vector2, team: String, damage: float, from_pos: Vector2, source := "melee") -> int:
	var space := attacker.get_world_2d().direct_space_state
	var params := PhysicsShapeQueryParameters2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	params.shape = shape
	params.transform = Transform2D(0.0, center)
	params.collision_mask = WorldPhysics.LAYER_HURTBOX
	params.collide_with_areas = true
	params.collide_with_bodies = false
	var results := space.intersect_shape(params, 16)
	var boxes: Array[Hurtbox2D] = []
	for r in results:
		var box := r["collider"] as Hurtbox2D
		if box != null and box.team != team:
			boxes.append(box)
	boxes.sort_custom(func(x: Hurtbox2D, y: Hurtbox2D) -> bool: return x.kind == "head" and y.kind != "head")
	var seen := {}
	var hits := 0
	for box in boxes:
		if box.entity == null or seen.has(box.entity.get_instance_id()):
			continue
		seen[box.entity.get_instance_id()] = true
		if box.receive_hit(damage, from_pos, team, source):
			hits += 1
	return hits


## Rectangle overlap test used for contact damage between bodies.
static func rects_touch(a_center: Vector2, a_half: Vector2, b_center: Vector2, b_half: Vector2) -> bool:
	return absf(a_center.x - b_center.x) < a_half.x + b_half.x and absf(a_center.y - b_center.y) < a_half.y + b_half.y
