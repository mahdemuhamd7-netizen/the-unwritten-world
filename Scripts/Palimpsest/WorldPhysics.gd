class_name WorldPhysics
extends RefCounted
## World-wide physical constants (GDD section 5). Pixels at 1080p reference, 1 tile = 96 px.

const TILE := 96.0
const GRAVITY_FALL := 3600.0      ## also used for any non-jump ascent: momentum keeps height, never adds it
const GRAVITY_RISE := 2200.0      ## only while the player's own jump is held
const TERMINAL := 2000.0
const TERMINAL_LOOP := 3200.0     ## inside a recurrence loop the world "does not know where it ends"
const LOOP_GRACE := 0.6           ## seconds the loop terminal speed stays after a recurrence pass
const INVERTED_GRAVITY_TIME := 12.0
const TRANSIT_COOLDOWN := 0.08
const MAX_TRANSITS_PER_SECOND := 8

const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const LAYER_ENEMIES := 4
const LAYER_HURTBOX := 8
const LAYER_TRIGGERS := 16
## Invisible walls across a room's openings: they stop enemies (never the hero), so every enemy
## stays in the room it lives in.
const LAYER_ENEMY_WALL := 32

const KIND_NAMES := ["اتصال", "انعكاس", "دوران"]
const KIND_COLORS := [Color(0.18, 0.38, 0.85), Color(0.82, 0.2, 0.2), Color(0.85, 0.62, 0.1)]


static func kind_from_name(name: String) -> int:
	match name:
		"continuity":
			return SurfaceResolver.Kind.CONTINUITY
		"inversion":
			return SurfaceResolver.Kind.INVERSION
		"recurrence":
			return SurfaceResolver.Kind.RECURRENCE
	return -1
