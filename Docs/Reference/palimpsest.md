# PALIMPSEST: rewriting the relations between surfaces

The core system. A **seam** is a stitched line on a surface (floor, wall, ceiling). While *reading*
(time slows to 0.2×, budget 6 real seconds) the hero drags from one seam to another to write a
**link** of the current relation. Each link costs one ink; ink resets per room.

| Relation | Arabic | Colour | What crossing the link does |
|---|---|---|---|
| Continuity | اتصال | blue `#2e61d9` | You leave through one seam and come out of the other, keeping speed and direction relative to the surface |
| Inversion | انعكاس | red `#d13333` | As continuity, and gravity flips; an anchor flips it back |
| Recurrence | دوران | gold `#d99e1a` | What leaves returns through the same side; falls speed up each loop (breaks brittle floors) |
| *(planned)* Repetition | تكرار | — | A copy of you repeats your last few seconds of movement |
| *(planned)* Free writing | الكتابة الحرة | — | Draw a short temporary surface |

## Rules that keep it fair
- Seams are always visible as a breathing gold stitch; red = sealed or blocked.
- Links act on bodies and projectiles; moths eat links (they seek a seam and chew for 2 s).
- Rooms with a `goal` give exactly the ink the puzzle needs; other rooms add the ink vessels found.
- The math lives in Scripts/Palimpsest/ (SurfaceResolver, SeamGraph, SeamTraveler2D) and is tested
  by Tests/ (run in CI) and tools/palimpsest_sim.py.

## Touch input
Tap the eye to start reading (MobileInputManager.read_latched), drag seam to seam with one finger;
reading ends after a link is written, when the budget runs out, or on a second tap. Keyboard/mouse:
hold read. Gamepad: hold the right shoulder, aim with the right stick, press attack on each seam.
The first seam rooms carry `"guide": [A, B]`: the eye pulses near the seams and a ghost fingertip draws
the arc while reading (Scripts/World/LinkGuide.gd).
