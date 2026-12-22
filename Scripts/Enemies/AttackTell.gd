class_name AttackTell
extends RefCounted
## Shared attack warnings for the early creatures (the later ones draw theirs in Creature): a ring
## where a leap will land, a dashed line along a coming swoop, and the glint at the instant of
## release. Drawn by the creature itself, after its body, with no transform set.

const INK := Color(0.05, 0.035, 0.07)


static func landing(ci: CanvasItem, at: Vector2, k: float, hot: Color, t: float) -> void:
	var pale := hot.lerp(Color(1, 0.97, 0.88), 0.55)
	var rad := lerpf(150.0, 52.0, k)
	var ring := PackedVector2Array()
	for i in range(33):
		var a := i * TAU / 32.0
		ring.append(at + Vector2(cos(a) * rad, sin(a) * rad * 0.32))
	ci.draw_colored_polygon(ring.slice(0, 32), Color(hot, 0.12 + 0.18 * k))
	ci.draw_polyline(ring, Color(INK, 0.8), 10.0)
	ci.draw_polyline(ring, Color(pale, 0.45 + 0.55 * k), 4.5)
	var bob := sin(t * 9.0) * 5.0
	ci.draw_colored_polygon(PackedVector2Array([at + Vector2(-18, -70 + bob), at + Vector2(18, -70 + bob), at + Vector2(0, -38 + bob)]), Color(INK, 0.85))
	ci.draw_colored_polygon(PackedVector2Array([at + Vector2(-12, -66 + bob), at + Vector2(12, -66 + bob), at + Vector2(0, -44 + bob)]), Color(pale, 0.5 + 0.5 * k))


static func line(ci: CanvasItem, dir: Vector2, reach: float, hot: Color, t: float) -> void:
	var pale := hot.lerp(Color(1, 0.97, 0.88), 0.55)
	var steps := int(reach / 34.0)
	for i in range(steps):
		var a0 := dir * (40.0 + i * 34.0)
		var a1 := dir * (58.0 + i * 34.0)
		ci.draw_line(a0, a1, Color(INK, 0.7), 11.0)
		ci.draw_line(a0, a1, Color(pale, 0.5 + 0.4 * sin(t * 18.0)), 5.0)


static func glint(ci: CanvasItem, at: Vector2, g: float, hot: Color) -> void:
	var pale := hot.lerp(Color(1, 0.97, 0.88), 0.55)
	var sz := 10.0 + 40.0 * sin(minf(g * 1.4, 1.0) * PI)
	var star := PackedVector2Array()
	for i in range(8):
		var ang := i * PI * 0.25
		star.append(at + Vector2(cos(ang), sin(ang)) * (sz if i % 2 == 0 else sz * 0.18))
	ci.draw_colored_polygon(star, Color(1, 0.98, 0.9, 1.0 - g))
	ci.draw_arc(at, 20.0 + g * 70.0, 0.0, TAU, 28, Color(pale, 0.8 * (1.0 - g)), 4.0 * (1.0 - g) + 1.0)
