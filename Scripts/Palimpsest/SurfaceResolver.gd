class_name SurfaceResolver
extends RefCounted
## Pure math of PALIMPSEST (GDD section 5). No scene access, so it is unit-testable.
## Mirrored 1:1 by tools/palimpsest_sim.py, which verifies the formulas and the test rooms.

## The basic link (CONTINUITY) and the optional ones found in hidden places (Dec 21, world bible):
## REBOUND to PAUSE map like the basic link, then change how the body leaves (SeamTraveler2D).
enum Kind { CONTINUITY, INVERSION, RECURRENCE, REBOUND, DASH, SPRING, FEATHER, PAUSE, ECHO, QUILL }

const EPS := 2.0                    ## exit margin in front of the destination seam
const FIT_TOL := 4.0                ## tolerance when checking that a body fits inside a seam
const MIN_FLOOR_ENTRY_SPEED := 200.0 ## standing on a floor seam never drops you through it


## Returns Vector2(w, h): half extent of the body along the seam tangent and along its normal.
static func extents_for(seam: SeamNode2D, half: Vector2) -> Vector2:
	if absf(seam.normal.x) > 0.5:
		return Vector2(half.y, half.x)
	return half


## Linear part M = F_B * D * F_A^T applied to a vector (velocity).
static func map_vector(v: Vector2, a: SeamNode2D, b: SeamNode2D, kind: int) -> Vector2:
	if kind == Kind.RECURRENCE:
		return v
	var lt := v.dot(a.tangent)
	var ln := v.dot(a.normal)
	if kind != Kind.INVERSION:   # every kind but Inversion mirrors along the seam like the basic link
		lt = -lt
	ln = -ln
	return b.tangent * lt + b.normal * ln


## Inversion re-anchors personal gravity so that seam B becomes the floor.
static func map_gravity(g: Vector2, a: SeamNode2D, b: SeamNode2D) -> Vector2:
	return (b.tangent * g.dot(a.tangent) + b.normal * g.dot(a.normal)).normalized()


## Position along the destination seam.
static func map_s(s: float, a: SeamNode2D, b: SeamNode2D, kind: int) -> float:
	var k := b.length / a.length
	if kind == Kind.INVERSION:
		return k * s
	return b.length - k * s


## Empty string when the link is valid, otherwise a reason in Arabic for the player.
static func validate(a: SeamNode2D, b: SeamNode2D, kind: int) -> String:
	if a == null or b == null:
		return "اختر درزين"
	if a == b:
		return "لا يمكن ربط الدرز بنفسه"
	if kind == Kind.RECURRENCE:
		if absf(a.length - b.length) > 0.5:
			return "الدوران يحتاج درزين بنفس الطول"
		if a.normal.dot(b.normal) > -0.99:
			return "الدوران يحتاج درزين متقابلين"
		return ""
	var k := b.length / a.length
	if k < 0.5 or k > 2.0:
		return "فرق الطول بين الدرزين كبير جداً"
	return ""


## Detects whether a body moving by `motion` this frame enters `seam`.
## Returns {} or {"s": position along the seam at contact, "tau": fraction of the frame used}.
static func crossing(seam: SeamNode2D, center: Vector2, vel: Vector2, motion: Vector2, half: Vector2, gravity_dir: Vector2) -> Dictionary:
	var e := extents_for(seam, half)
	var rel := center - seam.origin
	var d0 := rel.dot(seam.normal)
	var dn := motion.dot(seam.normal)
	if dn >= 0.0:
		return {}
	var floor_like := seam.normal.dot(gravity_dir) < -0.5
	if floor_like and vel.dot(seam.normal) > -MIN_FLOOR_ENTRY_SPEED:
		return {}
	if d0 < e.y - 1.0 or d0 + dn >= e.y:
		return {}
	var tau := clampf((d0 - e.y) / -dn, 0.0, 1.0)
	var s := rel.dot(seam.tangent) + motion.dot(seam.tangent) * tau
	if s < e.x - FIT_TOL or s > seam.length - e.x + FIT_TOL:
		return {}
	return {"s": s, "tau": tau}


## A body resting on a floor-like seam (used by "pulling" links the boss writes under the player).
static func resting_on(seam: SeamNode2D, center: Vector2, half: Vector2, gravity_dir: Vector2) -> Dictionary:
	if seam.normal.dot(gravity_dir) > -0.5:
		return {}
	var e := extents_for(seam, half)
	var rel := center - seam.origin
	var d0 := rel.dot(seam.normal)
	if absf(d0 - e.y) > 6.0:
		return {}
	var s := rel.dot(seam.tangent)
	if s < e.x - FIT_TOL or s > seam.length - e.x + FIT_TOL:
		return {}
	return {"s": s, "tau": 0.0}


## Destination centre of a body of half size `half` leaving seam b at position s2.
static func exit_center(b: SeamNode2D, s2: float, half: Vector2) -> Vector2:
	var e := extents_for(b, half)
	return b.origin + b.tangent * s2 + b.normal * (e.y + EPS)


static func fits(b: SeamNode2D, s2: float, half: Vector2) -> bool:
	var e := extents_for(b, half)
	return s2 >= e.x - FIT_TOL and s2 <= b.length - e.x + FIT_TOL
