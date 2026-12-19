---
name: palimoria-ui-ux
description: PALIMORIA's interface on phones — HUD, health heads and gauges, touch controls and their layout, main menu, pause and settings, map, inventory, ability tree, shop and dialogue boxes, intro and cutscene text, Arabic/English text, safe areas and every screen shape. Use it for any change to what the player sees or presses outside the game world, or reports like "the buttons are in the wrong place", "doesn't fit my screen", "make the UI nicer", even if the owner only says الواجهة, الأزرار, التحكم, القائمة, الخريطة, or واجهة المخزون. Pair it with palimoria-art-direction for looks.
---

# PALIMORIA UI and UX

Phone first, landscape, one thumb on each side. Gold filigree on dark indigo glass (reference:
Docs/ArtDirection/ui_reference.png). Read Docs/Reference/ui.md for the kit, the touch layout and the
language system before changing anything.

## Principles
1. **The world stays visible.** Nothing covers the hero or the path ahead; context buttons appear
   only when relevant (rest, shop); touch buttons fade when the hero is behind them.
2. **No words in play.** Glyphs and shapes instead of labels; text only in menus, shop, item cards,
   boss name, intro.
3. **Every string in two languages** through `Lang.t` / `Lang.lines` / ItemCatalog English names.
4. **Every screen shape.** Anchor to corners and centres, offset by `UIStyle.safe_margins`, size by
   the viewport height; full-screen controls use `set_anchors_and_offsets_preset`.
5. **Drawn with the shared helpers** (`diamond`, `bead`, `gauge`, `ornate_frame`, `box`) so all
   screens share one hand.

## Workflow
1. Sketch the screen in words: what's on it, what the thumb does, what happens on each tap.
2. Build in Scripts/UI (HUD.gd for panels, HudDraw.gd for drawn gauges, TouchControls.gd for buttons).
3. Add a shot to Tests/Screenshots.gd that opens the screen in both languages.
4. Push; fetch the `screenshots` branch; look at 1920×1080, 2400×1080 and 1600×1200 before reporting.

## Example
"Make an inventory screen": a PanelContainer framed with `ornate_frame`, tabs as gold diamonds,
a 5-column grid of item slots drawn with `diamond`, item card text from ItemCatalog.info (both
languages), opened from the pause menu, screenshots in ar and en.
