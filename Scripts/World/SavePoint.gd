class_name SavePoint
extends Area2D
## A hidden place that keeps the journey: nothing is drawn and nothing is asked. Walking through it
## restores health and tools, saves, and makes it the place the hero returns to. It works again once
## he has left it. (Entering any room saves too: Main._physics_process.) Room data: "lecterns".

var _used := false


func setup(pos: Vector2) -> void:
	position = pos
	collision_layer = 0
	collision_mask = WorldPhysics.LAYER_PLAYER
	add_child(WorldObjects.rect_shape_node(Rect2(-90, -260, 180, 260)))
	body_exited.connect(func(_b: Node) -> void: _used = false)


func _physics_process(_delta: float) -> void:
	if _used:
		return
	for b in get_overlapping_bodies():
		var p := b as PlayerController
		if p != null and not p.dead and p.is_on_floor():   # never a point in mid air
			_used = true
			p.health.heal(999.0)
			p.spawn_point = p.global_position
			GameState.refill_tools()
			EventBus.rested.emit(p.position)   # Main saves
