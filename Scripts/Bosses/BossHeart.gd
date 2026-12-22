class_name BossHeart
extends Node2D
## A drop of life knocked out of a boss when he is thrown off his feet (Dec 22, the owner: hard, not
## impossible). It leaps out, hangs a moment, then finds the hero: striking back is what heals.

const PIC := preload("res://Assets/Art/UI/mask_full.png")
var velocity := Vector2.ZERO
var _t := 0.0


static func drop(boss: Node2D) -> void:
	var h := BossHeart.new()
	h.position = boss.position
	h.velocity = Vector2(randf_range(-160.0, 160.0), -520.0)
	h.z_index = 56
	boss.get_parent().add_child(h)


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	var p := get_tree().get_first_node_in_group("player") as PlayerController
	if p == null or p.dead:
		return
	if _t < 0.7:
		velocity = velocity.move_toward(Vector2.ZERO, 900.0 * delta)
		position += velocity * delta
		return
	position = position.move_toward(p.position, (260.0 + 900.0 * (_t - 0.7)) * delta)
	if position.distance_to(p.position) < 30.0:
		p.health.heal(1.0)
		AudioManager.play("cycle", 1.5)
		InkFX.splash(get_parent(), position, position, 10, Color(1.0, 0.9, 0.7), 380.0)
		queue_free()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 42.0 + 4.0 * sin(_t * 7.0), Color(1.0, 0.9, 0.65, 0.16))
	var s := Vector2(52, 52) * minf(1.0, _t * 5.0)
	draw_texture_rect(PIC, Rect2(-s * 0.5, s), false)
