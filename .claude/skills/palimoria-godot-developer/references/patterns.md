# House patterns

## A new enemy
Node with `signal defeated`, a `Hurtbox2D` (`setup(self, "enemy", size)`), a HealthComponent,
`take_hit(damage, from_pos, kind, source) -> bool`, optional `on_parried(from)`, contact damage via
`CombatSystem.rects_touch(... ) → player.take_hit(0.5, global_position)`, coins on death with
`InkCoin.spill(get_parent(), position, n)`. Spawn it in Room.build from `"enemies"` type and
`puzzle.register_enemy(node)`. See Scripts/Enemies/PageWisp.gd (small, code-drawn).

## A context interaction (rest, shop, talk)
An Area2D on the object emits an EventBus signal on enter/exit; HUD shows a `_prompt_button(text,
glyph)` and calls a method on the object. See Lectern.gd + HUD rest button, Vendor.gd + shop.

## A saved flag or counter
Add the var to GameState, to `save_game`, `load_game` and `reset_progress`; emit a signal on change.

## A wordless teacher
Room data `"guide": [seamA, seamB]` → LinkGuide pulses the eye and draws a ghost fingertip.

## Screen-sized controls
`set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)`; offsets from `UIStyle.safe_margins`.

## Recording or checking visuals in CI
Tests/Screenshots.gd `_shot(name)`; Tests/TrailerCapture.gd for movie-maker footage
(commit message with `[trailer]`).
