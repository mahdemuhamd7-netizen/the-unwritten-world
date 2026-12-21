# Creatures and bosses

## The stationery rule
The owner wants every enemy and boss to come from the world's story: pens, paper, ink, type, thread,
wax, seals, erasers, rulers, inkwells, bindings, calendars of the scriptorium. Animal words in old
names (moth, spider, crab, hound, bat) describe how a thing moves, not what it is: a "stitch spider"
is a knot of thread and needles that scuttles. Design the object first, then give it life.

## A good enemy
- **One verb, one telegraph.** It does one thing clearly, and shows it before doing it (stop,
  shiver, eye flare). Five behaviours exist in code today (walker, charger, hopper, flyer, shooter in
  Scripts/Enemies/Creature.gd); a new kind should add a verb or a PALIMPSEST reaction, not only a body.
- **A relation hook.** How does it interact with seams and links? (The margin moth eats links; what
  does this one do?) At least one creature per region should.
- **A role in the room.** Guard, harasser, area denier, swarm, ambusher, carrier of a key.
- **Fair numbers.** Normal enemies die in 2–4 hits; contact damage 0.5–1 mask; never unavoidable.
- **Three or more kinds per region** (owner), each with a different silhouette and verb.

## A good boss
The owner asked for very hard bosses, far apart, each fight unique, every attack telegraphed.
- **A question the fight asks.** Each boss tests one skill the region taught (the Blind Calligrapher
  tests moving quietly: it hunts footsteps). Write the question first.
- **Arena as a weapon.** The arena has seams, hazards or parts the boss changes, and the player can
  turn PALIMPSEST against the boss (send its projectiles through a link, flip it, loop its falling
  shelves back).
- **Phases that change the rules**, not just speed: new space, new verb, new weak point.
- **Telegraph table.** Every attack: windup look, sound cue, how long, how to avoid it, how to punish.
- **No repeats.** With many bosses planned, compare verbs, arena mechanics and the question against
  every boss in bosses.yaml before finishing. Two bosses may share a material only if their
  question and arena differ.
- **Reward that changes play.** A relation, ability, tool, item or route, plus golden ink.
- **Name card and a line.** The boss name card is allowed text; lore lines only if the player talks.
- Boss code framework: Scripts/Bosses/ (state machine, phases, attacks, telegraph layer, arena,
  rewards). Check what it supports before designing an attack it cannot express.

## Mini-bosses
One per region: a stronger version of the region's idea in a small arena, often guarding the ability.
They can reuse a family's body only with a new verb or a new arena rule.

## Spreading many bosses
If the owner's count of 90 is confirmed: main bosses per region, mini-bosses, optional hidden
bosses, and remixed New Game+ fights. Keep them far apart on the map (owner) and track each in
bosses.yaml with its region and room so spacing can be checked.
