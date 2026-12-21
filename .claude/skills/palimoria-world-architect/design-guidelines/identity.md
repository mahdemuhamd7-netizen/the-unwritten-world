# Visual identity

The original art is the reference: Docs/ArtDirection/reference_key_art.png (hero, mood),
reference_sheet_1.png and reference_sheet_2.png, ui_reference.png, and the logo (thin gold line-art
gothic arch with a star and a quill, "PALIMORIA" in gold serif on dark navy). Look at them before
designing anything visual. Detailed rules live in Docs/ArtDirection/ART_BIBLE.md and
palimoria-art-direction; this page is the short version a designer needs.

## The five pillars
1. **Ink on parchment at night.** Dark indigo stone and sky, ivory paper, saffron and gold light.
   Every region changes the dominant palette (owner: every region a completely different palette),
   but the hand stays the same: ink outline, flat fills, one hard shade, a rim light.
2. **The world is the book.** Buildings, creatures and props are made of writing tools and the
   things books are made of: paper, ink, type, thread, wax, glass inkwells, quills, seals, gears of
   the press. A design that could live in any fantasy game is not finished yet.
3. **Silhouette before detail.** Every character, creature and boss must read as a solid black shape
   at the size it is seen on a phone (about 64 px tall for small enemies, 130 px for the hero).
   One or two exaggerated features; no two creatures in one region with the same outline.
4. **Gameplay layer clearest.** Surfaces the player can stand on have the ivory edge cap and full
   contrast; backgrounds sit back in value and fog; foreground shapes stay sparse and never cover the
   hero's path.
5. **No words in the world.** Signs, shops and lore are drawings, glyphs and objects. Text only in
   menus, shop, item cards, the boss name card and the intro.

## The hero is locked
Midad: large round ink-drop head with one hooked tip, one glowing ivory eye, no mouth; ivory tattered
cloak with gold thread; saffron scarf; quill-blade sword in a dark scabbard at the back hip, drawn only
to strike (Docs/Reference/hero.md). New designs must contrast with him in value so he is always the
clearest thing on screen: no new character with an ink-drop head, one eye and an ivory cloak.

## Colour rules for new designs
- Pick the region's dominant temperature first, then one accent light that guides the eye.
- Enemies: 3–5 flat colours plus an eye/telegraph colour that is unique inside their region.
- Relation colours are reserved: continuity blue `#2e61d9`, inversion red `#d13333`, recurrence gold
  `#d99e1a`. Do not use them as a creature's main colour; players read them as rules.
- Check that a new palette is not already taken in Docs/Design/db/regions.yaml (`palette`).

## Ready to become a 2D asset
A design is only useful if it can be drawn and animated here. For every visual design, write:
- **Construction:** the shapes it is built from (circles, wedges, ribbons), so it can be code-drawn
  (tools/make_art_v2.py Paint engine, Scripts/Enemies/Creature.gd `_draw`) or painted in layers.
- **Parts that move separately** (head, limbs, cloth, tail) and their pivot points.
- **Frame list** with counts per animation, anticipation → action → follow-through.
- **Sizes:** canvas, feet anchor and in-game height, matching the existing sheets (hero canvas
  352×336 units at K = 1.5, feet at (176, 314)).
- **Layer split** for environments: far, mid, fog band, gameplay, near.
Do not promise art the pipeline cannot make; say when a design needs a human illustrator.
