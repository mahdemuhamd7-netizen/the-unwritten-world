# Items, abilities and economy

## Hero numbers (Scripts/Player/PlayerTuning.gd)
Run 330 px/s · jump height 250 px (2.6 tiles) · 5 masks (10 half-points) · sword 1 damage,
0.28 s cooldown · pogo 1050 · 1 s invulnerability after a hit · parry window 0.18 s after a swing.
One tile = 96 px. A gap is comfortable at ≤3 tiles, a step at ≤2 tiles.

## Collectibles in the world (Scripts/Items/ItemCatalog.gd, Arabic and English names)
| Kind | Effect | Placed so far |
|---|---|---|
| line (سطر أصلي) | Lore; counts toward the ending | 4 |
| heart_shard (شظية قلب الرَّق) | 4 shards = one more mask | 6 |
| ink_vessel (قارورة الحبر) | +1 ink outside puzzle rooms | 2 |
| quill (ريشة الهامش) | ×1.5 sword damage | 1 |
| seal_recurrence / seal_inversion | Unlock a relation | 1 / boss reward |

## Golden ink (currency)
Moth drops 3, wisp 2, boss 40, caches 5–10 (`"coins"` in room data, saved once taken).
Shop: the Cartographer in the First Line Gallery sells the map for 20. Without the map, the map
button is hidden and the map can't open.

## Enemies
| Enemy | HP | Damage | Behaviour | Parry reaction |
|---|---|---|---|---|
| Margin moth | 3 | 0.5 | patrols, eats links, curls and rolls; flipped = takes double | turned over, open for 1.6 s |
| Page wisp | 2 | 0.5 | hovers, swoops within 7 tiles, recoils after a touch | flung away, stunned 1.4 s |
| Blind Calligrapher (boss) | 30 | — | three phases, follows footsteps, weak point on the head | — |
| Region bosses (31) | 26–60 | 1 a blow | three phases (60%, 28%); eight blows stagger; data in Scripts/Bosses/BossCatalog.gd | hero 5 hearts |

## Balance rules
- A new ability must open at least one old locked route (backtracking) and one new route.
- Damage upgrades stack multiplicatively at most ×2 total before the last region.
- A room that needs an ability has a visible gate in that ability's colour.
- Prices: each region's shop item costs roughly the gold of that region's enemies plus its caches.

## Tools (الأدوات): the player's own loadout
The owner wants the player to build his own way of playing, so tools are a **custom loadout**:
every tool found joins the satchel, and the player chooses which go into the **2 belt slots**
(a third slot is a later upgrade). Charges refill at the hidden save points.

| Question | Answer |
|---|---|
| Verb | Use the active belt tool; hold the tool button to switch to the other slot |
| Read | The tool button shows the active tool's glyph and its charges as gold pips |
| Gate | Ink bomb breaks cracked floors/walls (secrets and shortcuts); nib dart trips far switches |
| Combat | Nib for range (wisps), bomb for groups, snare to open an enemy (moth turns over) |
| Touch | One extra button left of the sword; tap = use, hold 0.4 s = next slot |
| Words | None in play; the belt is set in the pause menu "Tools" page (Arabic + English) |

| Tool | Arabic | Effect | Charges | Found |
|---|---|---|---|---|
| Nib dart | سن القلم | straight throw 1100 px/s, 1 damage, pierces nothing | 5 | City of Margins, start |
| Ink bomb | قنبلة الحبر | lobbed, bursts on impact or after 1.1 s, radius 170 px, 2 damage, breaks brittle | 3 | Drowned Ink Archive gate |
| Thread snare | شَرَك الخيط | short throw, binds the first enemy hit: it reacts as if parried (moth turns over, wisp stunned) | 3 | First Line Gallery |
