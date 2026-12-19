# The hero: Midad (مِداد)

Current, approved spec. It supersedes the weapon and frame-count rows of
Docs/ArtDirection/Phase01_Character/CHARACTER_BIBLE.md (changed at the owner's request on 2026-12-19).
The key art Docs/ArtDirection/reference_key_art.png is the final word on silhouette and colour.

## Locked identity (change only with the owner's approval)
| Part | Spec |
|---|---|
| Head | Large round ink drop, glossy indigo-black `#181a30`, rim light `#9aa6ff`, one hooked tip curling back |
| Eye | One round glowing ivory eye `#fbf8ef`, glow `#fff4d6`. No mouth, nose, brows, horns, mask |
| Body and legs | Thin dark ink body, thin legs, small pointed boots |
| Cloak | Ivory `#f2e6c6` (shade `#a88c62`), ends mid-calf in sharp tattered points, faint script strokes |
| Scarf | Saffron `#f2bd4e` (shade `#b8781e`), wraps the neck once, two long tails that trail the motion |
| Arms | Ivory sleeve to the elbow, ink forearm, round ink hand, all outlined in ink so they read over the cloak; the back arm swings against the stride |
| Weapon | Quill-blade: long, slightly curved single-edged blade, gold ink groove, nib-shaped gold guard, gold wire on the grip, gold pommel, short saffron tassel |
| Scabbard | Dark lacquered `#3a2f52`, gold mouth/band/chape, at the back hip slanting down and back; the sword is always in it except during a strike |

## Frames (Assets/Art/Characters/Midad, drawn at K = 1.5)
Canvas 352×336 units (528×504 px); feet at (176, 314). Every frame shares canvas, anchor and light
(key light from the upper front).

| Animation | Frames | fps | Notes |
|---|---|---|---|
| idle | 12 | 10 | breathing, scarf sway, blink at frame 9 |
| look | 16 | 10 | after 3.5 s standing: glance back over each shoulder (pose `look` -1..1) |
| run | 12 | 19 | two strides, arms swing against legs |
| jump | 6 | 18 | crouch, push, rise, tuck |
| fall | 6 | 12 | cloak and scarf lifted |
| land | 5 | 28 | squash, rebound, settle |
| attack | 9 | 35 | frame 0 hand on hilt (the draw), wind-up, cut, follow-through, recover; lasts 0.26 s |
| attack_down | 6 | 23 | draw, then blade straight down |
| read | 8 | 10 | eye glows |
| hurt | 5 | 20 | white flash frames |
| death | 10 | 12 | kneel, then the ink evaporates |

## Pose parameters (tools/make_art_v2.py `midad(pose, seed)`)
`arm`, `blade` (present = sword drawn), `grip` (hand on the sheathed hilt), `sheath_arm`, `back_arm`,
`stride`, `tuck`, `wave`, `wave_amp`, `flow`, `swing`, `lean`, `bob`, `squash`, `eye`, `look`,
`head_dx`, `head_dy`, `hurt`, `glow`. Animations are listed in tools/make_art_v3.py `make_midad_v3()`.
Render: `cd tools && python3 -c "import make_art_v3 as a, make_art_v2 as v2; v2.OUT_K=1.5; a.make_midad_v3()"`
(about 7 minutes). Frame rates live in Scripts/Player/PlayerVisual.gd `FPS`.

## In-game behaviour tied to the art
- The swing locks facing for its whole length (PlayerController.swing_lock) and the slash arc is drawn
  on the side it began (PlayerVisual._slash_flip).
- Contact shadow: soft ink ellipse on the ground below, shrinking and fading with height.
- Parry: gold star spark where the blows met, 0.07 s freeze.
