# Quality gate: six criteria

Score every design 1–5 on each criterion before showing it. Any score under 3 means rework first.
Write the scores and one line of evidence each into the design's review (`templates/design-review.md`
or the bottom of the sheet). Be honest; a gate that always passes protects nothing.

| Criterion | 5 looks like | Fails when |
|---|---|---|
| **Originality** | A new verb or counterplay; `find_similar.py` top match under 0.4, or a deliberate echo with a stated difference | Same verb + body as an existing entry; a recolour; recognisable from another game |
| **Visual identity** | Made of the world's materials; ink-on-parchment hand; silhouette unique in its region; palette fits the region and avoids relation colours | Generic fantasy; looks like it belongs to another game; competes with the hero's look |
| **Gameplay purpose** | Changes what the player does or where they can go; has a gate, a combat use or a route role | Only bigger numbers; decoration presented as a mechanic |
| **Lore consistency** | Explains itself through the Writer's unfinished book; fits its region's history; no contradiction with Docs/Reference or the decision log | Contradicts a document; invents facts that clash with existing lore |
| **Technical feasibility** | Expressible with the existing systems (Creature behaviours, Boss framework, make_rooms templates, Paint engine) or with a named, sized addition; fits phone performance | Needs systems that don't exist without saying so; art the pipeline can't make |
| **Player readability** | Readable at phone size; telegraphs and gates visible; taught without words; touch-friendly | Hidden tells; needs reading text; two fingers at once; clutters the thumb arc |

## Also check before approving
- Locked decisions in CLAUDE.md untouched (or the owner's approval is recorded).
- Database entry written and `check_db.py` passes.
- Systems it touches listed (economy, save data, map, gates, boss order, touch layout).
- What the owner must approve is stated in one line.
