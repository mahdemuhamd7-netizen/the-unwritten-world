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

const KIND_KEYS := ["continuity", "inversion", "recurrence", "rebound", "dash", "spring", "feather", "pause", "echo", "quill"]
const KIND_NAMES := ["اتصال", "انعكاس", "دوران", "ارتداد", "اندفاع", "وثبة", "ريشة", "وقفة", "تكرار", "كتابة حرة"]
const KIND_COLORS := [Color(0.18, 0.38, 0.85), Color(0.82, 0.2, 0.2), Color(0.85, 0.62, 0.1), Color(0.2, 0.72, 0.62),
	Color(0.92, 0.42, 0.12), Color(0.55, 0.82, 0.25), Color(0.82, 0.8, 0.92), Color(0.58, 0.36, 0.86),
	Color(0.55, 0.5, 0.62), Color(0.95, 0.88, 0.62)]
## How the optional kinds change the way a body leaves the seam.
const REBOUND_BOOST := 1.35
const REBOUND_MIN := 1100.0
const DASH_BOOST := 2.0
const SPRING_SPEED := 2600.0
const FEATHER_TIME := 2.5
const FEATHER_TERMINAL := 260.0
const PAUSE_TIME := 1.6
const ECHO_TIME := 3.0      ## REPETITION: how much of the past the ink copy does again
const QUILL_TIME := 4.0     ## FREE WRITING: how long the written ledge holds
const MOMENTUM_TIME := 0.55   ## after a dash or a rebound the air barely slows the body


static func kind_from_name(name: String) -> int:
	match name:
		"continuity":
			return SurfaceResolver.Kind.CONTINUITY
		"inversion":
			return SurfaceResolver.Kind.INVERSION
		"recurrence":
			return SurfaceResolver.Kind.RECURRENCE
		"rebound":
			return SurfaceResolver.Kind.REBOUND
		"dash":
			return SurfaceResolver.Kind.DASH
		"spring":
			return SurfaceResolver.Kind.SPRING
		"feather":
			return SurfaceResolver.Kind.FEATHER
		"pause":
			return SurfaceResolver.Kind.PAUSE
		"echo":
			return SurfaceResolver.Kind.ECHO
		"quill":
			return SurfaceResolver.Kind.QUILL
	return -1
