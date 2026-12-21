# Interface kit

Visual reference: Docs/ArtDirection/ui_reference.png (gold filigree, diamonds, dark indigo glass).

## Building blocks (Scripts/UI/UIStyle.gd)
- Colours: INDIGO `#120f2b`, INDIGO_LIGHT, GOLD `#f5c457`, GOLD_DIM, PALE `#fff2d6`, MUTED.
- `UIStyle.theme()`: one Theme for every Control (set on the window in Main).
- `box(bg, border, width, radius, pad)`: StyleBoxFlat.
- Drawing helpers on any CanvasItem: `diamond`, `bead`, `gauge` (bar with pointed end and spur),
  `ornate_frame` (corner flourishes). Prefer these over new art so everything shares one hand.
- `safe_margins(viewport)`: notch-safe margins; every screen edge element is offset by them.
- Controls that fill the screen use `set_anchors_and_offsets_preset(PRESET_FULL_RECT)`
  (plain `set_anchors_preset` left them at size zero once).

## HUD (Scripts/UI/HudDraw.gd, HUD.gd)
Portrait in a gold diamond with an ink-count badge; health as ink heads shaped like the hero's head;
ink gauge in the colour of the chosen relation; reading meter; three relation diamonds; golden ink
counter; pause and map as gold diamonds top-right; no boss gauge, only his name
for three seconds. The context button (shop at the cartographer) is a gold-edged pill with a diamond icon.

## Touch (Scripts/UI/TouchControls.gd)
Corner-anchored thumb arc, no labels: jump (biggest, corner), sword left of it, eye above the sword
(a toggle), relation switch above jump; floating stick on the left 42%. Buttons fade to 30% when the
hero is behind them. Layout key `layout_v4`; players can drag and resize in settings.

## Languages (Scripts/UI/Lang.gd)
Every visible string goes through `Lang.t(key)` with Arabic and English; dialogue lines through
`Lang.lines(key)`; item names through ItemCatalog.info. Setting `language` = "ar" | "en".

## Rules
- No words during play beyond the allowed list in CLAUDE.md.
- Test on 16:9, 20:9 and 4:3 (CI screenshots at 1920×1080, 2400×1080, 1600×1200).
