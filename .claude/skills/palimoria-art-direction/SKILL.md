---
name: palimoria-art-direction
description: Visual identity of PALIMORIA — region looks, palettes, buildings and structures, painted backgrounds and parallax layers, lighting and fog, ink-and-parchment line rules, asset organisation under Assets/Art, and judging whether any picture fits the game. Use it whenever art, a region's look, a background, an environment tile, a boss or enemy look, a trailer frame or a "make it look like Silksong quality" request is involved, even if the owner only says رسم, شكل, ألوان, خلفية, إضاءة or حسّن الشكل. For the hero himself use palimoria-character-design instead.
---

# PALIMORIA art direction

Hand-drawn ink on parchment under a night sky: dark indigo stone, ivory paper, saffron and gold
light. Quality bar: the layering, readability and restraint of the best hand-drawn metroidvanias —
never their characters, creatures, UI or signature shapes.

## Read first
- Docs/ArtDirection/ART_BIBLE.md (line, palette, layers) and reference_key_art.png.
- Docs/Reference/world.md for the region's mood row; `references/regions.md` here for palettes
  and layer recipes per region.

## Rules that make the game read on a phone
1. **Gameplay layer clearest.** Collision surfaces get the edge cap and full contrast; backgrounds are
   lower contrast and tinted toward the region fog colour; foreground silhouettes stay sparse.
2. **Value contrast first.** The hero (dark head, ivory cloak) must separate from every background in
   value, not just hue. Test by shrinking a screenshot to 50%.
3. **One dominant temperature per region**, warm light as accents and guides (lanterns, candles).
4. **Ink line:** outline thicker on the shadow side, inner contour lighter; flat fills with one hard
   shade and a rim light. No soft gradients on characters.
5. **Words never appear in the world** (shop signs are drawings, not text).

## How art is produced here
- Code-drawn masters in tools/make_art_v2.py (Paint engine) and tools/make_art_v3.py (environment,
  boss), supersampled and saved at K = 1.5. Region looks without their own layers yet are a tint of
  the city layers (Room.REGION_TINT / REGION_WALL).
- Image-generation connectors (Higgsfield) can make concept sheets; generated pictures can't be
  downloaded into this workspace, so they serve as references, not game assets.
- Be honest about the ceiling: code-drawn characters can't match a professional illustrator. Offer
  the pipeline, integration and atmosphere around commissioned art when the owner wants that level.

## Workflow for a new region look
1. Write the palette and three layer descriptions (far, mid, near) into `references/regions.md`.
2. Add the tint/wall colours in Scripts/World/Room.gd, or new layers in make_art_v3.py.
3. Push and look at the CI screenshots (screenshots branch) at 1920×1080 and 2400×1080.
4. Compare against the region row and the readability rules above before calling it done.

## Asset organisation
Assets/Art/{Characters,Enemies,Bosses,Environment/<Region>,Items,UI,FX}; frames named
`<anim>_<i>.png`; never hand-edit generated frames, change the generator.
