class_name SeamLink
extends RefCounted
## A relation written between two seams. Bidirectional: travelling B -> A uses the same rule.

var a: SeamNode2D
var b: SeamNode2D
var kind := 0
var owner_tag := "player"   ## "player" uses ink, "boss" does not
var cycles := 0             ## recurrence passes made by the player
var max_cycles := 6
var pull := false           ## boss "grasp": drags bodies standing on it through
var pending := 0.0          ## telegraph time before it becomes active (fairness rule)
var age := 0.0


func _init(p_a: SeamNode2D, p_b: SeamNode2D, p_kind: int, p_owner: String) -> void:
	a = p_a
	b = p_b
	kind = p_kind
	owner_tag = p_owner


func is_active() -> bool:
	return pending <= 0.0


func involves(seam: SeamNode2D) -> bool:
	return seam == a or seam == b


func other(seam: SeamNode2D) -> SeamNode2D:
	return b if seam == a else a
