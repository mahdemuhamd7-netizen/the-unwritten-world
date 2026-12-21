# Originality and duplicates

Two kinds of copying hurt PALIMORIA: copying other games, and copying itself. Both are checked
before a design is shown to the owner.

## Not copying other games
- Hollow Knight, Silksong and every other game are a quality bar, never a source: no characters,
  creatures, bosses, UI, signature shapes, named mechanics or recognisable arenas from them
  (CLAUDE.md locked decision). "Like X but recoloured" is a copy.
- Borrowing a genre convention is fine (double jump, wall cling, parry, benches as save points are
  shared vocabulary); give it PALIMORIA's own reason and look: saving happens at a lectern, health is
  ink heads, currency is golden ink drops.
- Test: if a player who knows the other game would name it on sight, redesign the silhouette or the
  signature move.

## Not copying itself
A design is new only if it changes at least one of these, and the change is visible in play:
1. **Verb**: what it does or lets the player do.
2. **Counterplay**: how the player beats it, survives it or uses it.
3. **Read**: how the player sees what it is about to do (telegraph, seam style, glyph).
4. **Silhouette**: its outline at phone size.
5. **Role in the space**: where it lives and how it shapes the route (guards a ledge, floods a pit,
   rides a thread, holds a seam).
Colour, size, HP, damage, speed and name do not count. A red, bigger, faster copy of a flyer is the
same flyer.

## The check, every time
1. Search by function first: `find_similar.py` compares verbs, shape, material and story tags with
   every database entry and every creature kind in the registry.
2. Read the top matches yourself; the score is a hint, not a verdict.
3. Score bands: 0.6+ near-duplicate (redesign or merge), 0.4–0.6 related (allowed if the difference
   is stated in `notes`), under 0.4 distinct.
4. A deliberate echo is allowed (a later, corrupted version of an early enemy; a boss that returns
   in New Game+), but it says so in `notes` and adds a new verb.

## Ways to make a duplicate new (instead of repainting it)
- Give it a relation to PALIMPSEST: it eats links, rides seams, flips with inversion, is reborn by
  recurrence, copies the hero like repetition.
- Change who acts: the environment does the attack (a press that stamps, a page that folds) and
  the creature only triggers it.
- Change the space: it lives on ceilings, inside text water, between two seams, only in shadow.
- Change the counterplay: it can only be hurt from behind, only while reading, only with a tool.
- Pair it: two weak verbs that combine (a spool that lays thread another enemy walks on).

## Known self-overlaps to resolve (scan of 2026-12-20)
Docs/Design/overlaps.md holds the full, current list. Headline ones:
- Seven flyers share the winged body and the hover-and-swoop behaviour across regions (seed_moth,
  vane_bird, dagger_bat, quill_hawk, gutter_gull, curtain_bat, sketch_bird): pairs score 0.83–0.92.
- Orb-bodied shooters (sky_eye, prism_mote, bubble_reader, void_mouth) score 0.83–0.89 with each
  other; the page wisp and tear_fly score 1.00.
- Palimpsest Sea and Gutter of Spilled Ink both teach swimming (regions score 0.47, "related"):
  the Gutter's current needs its own rule.
- Mirror seams (Glass), Repetition (Press) and the shadow swap (Theatre) all play with a copy of
  the hero. The tags don't catch it (different verbs), which is why the scores are a hint and the
  reading is yours: each needs a clearly different rule.
