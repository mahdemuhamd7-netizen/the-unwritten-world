class_name BackgroundPages
extends Node2D
## PLACEHOLDER distant layer: faded pages with old lines of script (the palimpsest showing through).

var area := Vector2(3000, 1500)


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	draw_rect(Rect2(Vector2(-2000, -2000), area + Vector2(4000, 4000)), Color(0.93, 0.89, 0.8))
	var y := -400.0
	while y < area.y + 400.0:
		var x := -600.0 + rng.randf_range(0.0, 200.0)
		while x < area.x + 600.0:
			var w := rng.randf_range(60.0, 240.0)
			draw_line(Vector2(x, y), Vector2(x + w, y + rng.randf_range(-3.0, 3.0)), Color(0.55, 0.45, 0.35, 0.12), 3.0)
			x += w + rng.randf_range(20.0, 60.0)
		y += 56.0
