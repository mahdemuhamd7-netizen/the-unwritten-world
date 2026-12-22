class_name WorldObjects
extends RefCounted
## Small helpers shared by the room builder.


static func rect_shape_node(rect: Rect2) -> CollisionShape2D:
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = rect.size
	cs.shape = r
	cs.position = rect.get_center()
	return cs


static func area_for(rect: Rect2, mask: int) -> Area2D:
	var a := Area2D.new()
	a.collision_layer = 0
	a.collision_mask = mask
	a.add_child(rect_shape_node(rect))
	return a


## The part of the world on screen, in [param n]'s own space.
static func view_rect(n: CanvasItem) -> Rect2:
	return (n.get_viewport_transform() * n.get_global_transform()).affine_inverse() * n.get_viewport_rect()
