# The world of PALIMORIA

## The story in one breath
The Writer wrote a city, then stopped mid-line. Everything erased sank below and drowned in ink.
From the last drop left in the pen, Midad was born, to finish what was never written, or to leave it
free. Two endings: **Finish** (the Writer's hand returns and the world is sealed as written) and
**Free** (the last line is left open and the world keeps rewriting itself).

## Scale target
~60 hours to 100%: 20 regions forming one connected world (no separate levels: areas flow into
each other), about 260 handmade areas, 20 bosses, 12+ enemy families, side
stories per region, plus repeatable content (New Game+ with remixed bosses, a boss hall, a generated
endless archive, timed platform trials). Main story alone: about 15 hours.

## Regions
Status: **built**, or **approved** (the owner approved every region on 2026-12-19 and asked for
more; regions 17–20 were added that day).

| # | Region | Status | Mood | Teaches / gate | Enemy family | Boss |
|---|---|---|---|---|---|---|
| 1 | City of Margins (مدينة الحواف) | built, 11 rooms | night indigo, gold lanterns | Continuity, Inversion, Recurrence | margin moths | the Blind Calligrapher |
| 2 | Drowned Ink Archive (أرشيف الحبر الغارق) | built 7 of 12 | deep teal, still ink, shelves | relations in new places | page wisps | Keeper of the Index |
| 3 | Lead Press (مطبعة الرصاص) | built: 8 areas, enemy, art, music + boss (ability next) | copper and coal, gears, lead type | Repetition relation | crawling lead letters | the Mother Press |
| 4 | Blooming Margin Garden (حديقة الهوامش المزهرة) | skeleton built: 7 areas, 3 creatures, own walls/layers/music + boss (ability next) | pale green, ink that grows leaves | Strike-through dash | ink thorns | the Erasing Gardener |
| 5 | Inverted Tower (البرج المقلوب) | skeleton built: 7 areas, 3 creatures, own walls/layers/music + boss (ability next) | silver, sky below | permanent inversion, wall walking | comma guards | the Twin Wardens |
| 6 | Bindery of Threads (مخيط الكعوب) | skeleton built: 7 areas, 3 creatures, own walls/layers/music + boss (ability next) | red thread, needles, spines | thread swing | stitch spiders | the Seamstress of Spines |
| 7 | Ash Index (فهرس الرماد) | skeleton built: 7 areas, 3 creatures, own walls/layers/music + boss (ability next) | burnt pages, embers | fire-proof ink upgrade | cinder notes | the Burner of Names |
| 8 | Glass Inkwells (محابر الزجاج) | skeleton built: 7 areas, 3 creatures, own walls/layers/music + boss (ability next) | glass, reflections | mirror seams | reflection twins | the Prism Scribe |
| 9 | Footnote Caverns (كهوف الحواشي) | skeleton built: 7 areas, 3 creatures, own walls/layers/music + boss (ability next) | tiny cramped tunnels | shrink to footnote size | footnote mites | the Asterisk |
| 10 | Seal Vaults (خزائن الأختام) | skeleton built: 7 areas, 3 creatures, own walls/layers/music + boss (ability next) | wax, locks, keys | seal breaking | wax golems | the Keymaster |
| 11 | Wind Scriptorium (صومعة الريح) | skeleton built: 7 areas, 3 creatures, own walls/layers/music + boss (ability next) | open sky, loose pages | page gliding | kite scribes | the Storm Copyist |
| 12 | Palimpsest Sea (بحر الطِّرس) | skeleton built: 7 areas, 3 creatures, own walls/layers/music + boss (ability next) | layered water of old text | swimming through text | ink eels | the Leviathan of Drafts |
| 13 | Clockwork Calendar (التقويم المسنّن) | skeleton built: 7 areas, 3 creatures, own walls/layers/music + boss (ability next) | brass dates, ticking | time-stopped seams | date wheels | the Hour Binder |
| 14 | Edge of the Page (حافة الورقة) | skeleton built: 7 areas, 3 creatures, own walls/layers/music + boss (ability next) | white void, torn edge | free writing relation | blank ones | the Torn Margin |
| 15 | The Writer's Desk (مكتب الكاتب) | skeleton built: 7 areas, 3 creatures, own walls/layers/music + boss (ability next) | giant candle, inkpot, quill | all relations combined | stray strokes | the Writer's Hand |
| 16 | The Lost Concordance (الفهرس المفقود) | skeleton built: 7 areas, 3 creatures, own walls/layers/music + boss (ability next) | gold and dust, endless cross-references | warp between linked words | index hounds | the Concordant |
| 17 | Gutter of Spilled Ink (مجرى الحبر المسكوب) | skeleton built: 7 areas, 3 creatures, own walls/layers/music + boss (ability next) | black rivers, ink rain | ink-swimming current | spill leeches | the Blot |
| 18 | Garden of Calligraphy (حديقة الخط) | skeleton built: 7 areas, 3 creatures, own walls/layers/music + boss (ability next) | flowing letters as trees and bridges | ride a stroke of calligraphy | knot serpents | the Master of the Reed |
| 19 | Theatre of Stories (مسرح الحكايات) | skeleton built: 7 areas, 3 creatures, own walls/layers/music + boss (ability next) | paper stage, shadow puppets | swap with your shadow | puppet players | the Narrator |
| 20 | The First Draft (المسودة الأولى) | skeleton built: 7 areas, 3 creatures, own walls/layers/music + boss (ability next) | pencil lines on white | ending choice | scribbles | the Writer |

## World layout (built)
Main line east: City → Archive → Press → Ash Index (hub) → Seal Vaults (hub) → Clockwork Calendar →
Lost Concordance (hub) → Theatre of Stories → First Draft. Branches climb from hubs through shafts:
Ash hub ↑ Garden (west) ↑ Wind (west) ↑ Bindery (east) ↑ Footnote (east);
Seal hub ↑ Tower (east) ↑ Glass (east) ↑ Edge (west) ↑ Gutter (east);
Concordance hub ↑ Sea (east) ↑ Calligraphy (east) ↑ Desk (west).
The world is open (Dec 22): `under_<boss room>` passages run beneath every boss's hall, so no region
waits behind a fight; `<low>_<high>_climb` shafts make rings (Press–Garden, Clock–Tower,
Concordance–Glass, Theatre–Sea, Garden–Footnote). Only the Calligrapher must fall first, and at the
end of a branch (scissors, pinboard, steppe, draft) the last room stays behind its boss.
Tests/OpenWays climbs through all of them with the real hero.
Areas are built in tools/make_rooms.py from tested templates (gate, hall, pit, climb, seam, invert,
boss, rest, hub). Creatures: Scripts/Enemies/Creature.gd (KINDS).

## Region recipe (each region)
12–16 rooms, one shop or traveller, 2 original lines, 3 heart shards, 1 ink vessel, 1+ lecterns per
three rooms, a mini-boss and a boss, one gate back into an earlier region, one side story with a
character, music in its own maqam, its own painted layers (until then: a tint of the city layers).

## Characters met so far
- **The Cartographer (رسّامة الخرائط):** a tall robe patched with maps, head a rolled scroll, quill
  staff with a lantern. Sells the map. Lines in Scripts/UI/Lang.gd DIALOGUE.
- **The Blind Calligrapher:** a towering hooded scribe who hunts by the sound of footsteps.
