# Region guardians, second design (Dec 22)

The owner (Dec 22): the bosses looked alike in their powers and their bodies; he wants guardians
that differ at the root, with 4 phases for the lighter ones up to 9 for the strongest. Regions
1 to 20 here; regions 21 to 32 are the other session's.

Skills used: metroidvania-2d-artist (silhouette first, one or two exaggerated features, bodies that
hide limbs so they animate cheaply), palimoria-art-forge (painted volume, grain and ink contour in
the props' style, art from the project's own world), brainstorming (one idea per guardian from its
region and its story before drawing), godot-optimization (parts drawn as a few textures, no new
per-frame polygons). Bodies: `tools/make_boss_bodies.py`. Rig and phases: `RegionBoss.RIG`,
`RegionBoss.PHASES`, `RegionBoss.STAGE_FX`.

Each phase starts with a stagger and a roar. What a phase can change: **faster** (the whole fight
quickens), **double** (its own attack comes twice), **minions** (its region's creatures join),
**walls** (the arena closes in a step), **dark** (the room goes dark but for the guardian, the hero
and the warnings), **rage** (it glows and barely rests between blows), **storm** (its region's
weather falls on the arena all phase long), **sig** (its own attack every time).

| Guardian | Region | The idea | Body (silhouette) | Moving parts | Phases | What changes, phase by phase |
|---|---|---|---|---|---|---|
| Keeper of the Index | Archive | the librarian who is his own shelves | a tall bookcase walking on ladder legs, a reading lamp for a head | a ladder arm that reaches for you | 4 | faster · minions · double |
| Mother Press | Press | the first press, printing what cannot be erased | a square iron frame, glowing type in its bed | the platen and screw, coming down as it gathers | 4 | double · faster · walls |
| Erasing Gardener | Garden | she plucks words before they bloom | hunched, flowered robe, wide straw hat | eraser-shears that snip | 4 | storm · faster · rage |
| Twin Wardens | Tower | one above, one below | two slim armoured wardens joined head to head by a chain | the pair turns over as phases pass | 5 | double · faster · dark · rage |
| Seamstress of Spines | Bindery | she sews open books shut | a high pincushion on four needle legs, spools for eyes | body bobbing on the legs | 5 | minions · double · walls · rage |
| Burner of Names | Ash | he burned names until they were forgotten | a tall candle melting down, names scorched on it | its flame, which grows with each phase | 5 | storm · faster · dark · rage |
| Prism Scribe | Glass | he writes in light and breaks it into colours | a floating triangular prism, glass shards beneath | the prism turns | 5 | double · faster · dark · sig |
| The Asterisk | Footnote | the footnote that outgrew the text | a six-armed star with footnotes along each arm | spins, faster each phase | 6 | faster · minions · double · rage · sig |
| Keymaster | Seal Vaults | the key to every vault, opening none | a broad lacquered jailer, a key-ring for a head, keys at his belt | a great padlock held as a shield | 6 | double · walls · faster · minions · rage |
| Storm Copyist | Wind | copying with the wind, which keeps nothing | a kite of stitched pages with paper tails, a scribe's hood at its top | flutters and banks | 6 | storm · faster · double · dark · rage |
| Leviathan of Drafts | Sea | it swallowed every draft thrown in the sea | a serpent's neck rising in an arch over coils, a fin of paper | rears and sinks | 6 | storm · minions · faster · double · rage |
| Hour Binder | Clock | he binds the hours so time never passes | a tall clock case on bowed legs, a face for a chest | pendulum swinging, two hands turning | 7 | faster · double · walls · dark · faster · rage |
| Torn Margin | Edge | the edge where nothing begins | half a figure, torn down its middle, scraps floating off | drifts and sways | 7 | double · storm · faster · dark · walls · sig |
| Writer's Hand | Desk | the hand that wrote the world, tired | a giant hand gripping its quill, a velvet cuff | writes in the air | 7 | faster · double · minions · walls · rage · sig |
| The Concordant | Concordance | he pairs every word with its twin and erases the lonely | a column holding a great balance | the beam tilts toward you, pans swinging | 7 | double · faster · walls · dark · rage · sig |
| The Blot | Gutter | every spilled drop became this | a wide mound of glossy ink, many small green eyes, tendrils | wobbles and swells | 8 | minions · storm · faster · double · walls · dark · rage |
| Master of the Reed | Calligraphy | he taught the Writer the first letter | a slender old master, topknot, long sleeves and beard | a reed pen taller than he is | 8 | double · faster · walls · storm · dark · rage · sig |
| The Narrator | Theatre | he tells the story as he wants it | a puppeteer's wide cloak, a glowing eye in a dark hood | a crossbar above with strings and two puppets | 8 | minions · double · dark · faster · walls · rage · sig |
| The Writer | First Draft | the one who wrote you | a tall gaunt figure only in pencil, head bowed | breathes; pencil lines redraw | 9 | double · faster · walls · dark · minions · storm · rage · sig |
