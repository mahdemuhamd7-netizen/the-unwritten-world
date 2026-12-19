---
name: palimoria-items-abilities
description: Weapons, tools, collectibles, abilities, relations, upgrades, the inventory, the ability tree, the shop economy (golden ink) and balance in PALIMORIA. Use it when designing or changing any item, ability, upgrade, price, drop, damage number, parry or combat feel, or a new PALIMPSEST relation such as Repetition, even if the owner only says قدرة, سلاح, ايتم, عناصر, مخزون, شجرة القدرات, متجر, or "make it stronger". Pair it with palimoria-godot-developer when the design gets built.
---

# PALIMORIA items and abilities

Every item and ability should change how the player reads or rewrites the world, or open a route —
not just raise a number.

## Read first
Docs/Reference/items-abilities.md (numbers, items, enemies, balance rules) and
Docs/Reference/palimpsest.md (relations). Items are registered in Scripts/Items/ItemCatalog.gd
(Arabic + English names), placed in tools/make_rooms.py `PLACE`, saved through GameState.collect.

## Designing an ability
Answer these before building:
1. **Verb:** what new action does the player get? (e.g. Repetition: a copy repeats your last 3 s.)
2. **Read:** how does the world show where it matters? (gate colour, seam style, glyph)
3. **Gate:** which earlier locked route does it open? Which new route needs it?
4. **Combat use:** how does it help against at least one enemy family?
5. **Touch:** which button/gesture, without adding clutter to the thumb arc?
6. **Words:** none during play — the first use is taught by the room (a LinkGuide-style hint).
Write the answers as a short table in Docs/Reference/items-abilities.md, then hand the build to
palimoria-godot-developer.

## Designing an item
Kind, effect, where it sits (region + room + why there), art (sprite in tools/make_items.py or
code-drawn), names in Arabic and English, and whether it's saved once (id in `collected`).

## Balance checks
- Hero: 5 masks, 1 damage, 0.28 s cooldown, parry 0.18 s. Moth 3 HP, wisp 2 HP, boss 30.
- Kill time for a normal enemy stays 2–4 hits; a boss phase 8–12 hits without upgrades.
- Damage multipliers ×2 at most before the last region.
- Prices ≈ the gold the region gives (enemy drops + caches).
State the numbers you changed and why in the commit message.

## Example
Owner: "ضيف قدرة اندفاع". You: verb = strike-through dash (horizontal, erases projectiles), read =
struck-through red seams, gate = the Garden's thorn walls and a ledge in the Archive stacks, combat =
passes through wisps, touch = swipe right on the sword button, taught by a room with one thorn wall.
