# Abilities, weapons, tools, items, systems and puzzles

Details and numbers live in Docs/Reference/items-abilities.md and palimoria-items-abilities; this
page is how to judge a new one.

## Every ability answers six questions
1. **Verb:** what new action does the player get?
2. **Read:** how does the world show where it matters (gate colour, seam style, glyph)?
3. **Gate:** which old locked route does it open, which new route needs it?
4. **Combat:** how does it help against at least one enemy family?
5. **Touch:** which button or gesture, without crowding the thumb arc (one thumb each side)?
6. **No words:** how does the first room teach it without text (LinkGuide style)?

## Movement abilities the owner asked for
Double jump, dash, wall cling, grapple, short flight, and more. Each needs one home region and one
PALIMPSEST-flavoured reason (the dash is the Garden's strike-through that erases projectiles; a
grapple could be the Bindery's thread). Before adding one, check abilities.yaml and every region's
`traversal` so the same movement is not taught twice under two names.

## Relations (the core)
Continuity, Inversion, Recurrence are built; Repetition and Free writing are planned. A new relation
must be explainable in one sentence about two surfaces, be visible (colour + seam style), and keep the
fairness rules in Docs/Reference/palimpsest.md.

## Weapons and tools
The quill-blade sword is locked (hero.md). Tools are a custom loadout: 2 belt slots (a third later),
charges refill at lecterns. A new tool needs a verb no other tool has, a gate use, a combat use and a
place to be found. Damage multipliers stay ×2 at most before the last region.

## Items and collectibles
Every item says: kind, effect, where it sits and why there, how it looks (sprite or code-drawn), its
Arabic and English names, and whether it is saved once. Collectibles reward exploration: lines (lore
and the secret ending), heart shards (4 = one more mask), ink vessels, upgrades, keys.

## Systems
Death drops the golden ink where you fell; die again before reaching it and it is lost (decision
log). Saving only at lecterns. The map is bought. When designing a system, write: the player-facing
rule in one sentence, the state it saves (GameState), the UI it needs (no words in play), the touch
input, and how it interacts with existing systems (economy, death, loadout, map).

## Puzzles and challenges
Puzzles are PALIMPSEST problems in a room: a goal, the ink it needs (rooms with a goal give exactly
that), one idea per room, a fair first attempt. Challenge rooms (optional, hard) test execution and
reward with something worth it. Write the intended solution and one wrong path the room tolerates.
