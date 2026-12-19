# Region palettes and layer recipes

Values are starting points; screenshots decide.

| Region | Sky / far | Mid | Gameplay stone | Accent light | Fog |
|---|---|---|---|---|---|
| City of Margins | `#1b1838` → `#3b2f6e`, moon ivory | blue towers, lantern strings | indigo-purple cobbles `#3a2c5e`, ivory edge cap | gold `#f5c457` lanterns | cold blue `#6fa3c8` |
| Drowned Ink Archive | same layers tinted `(0.55, 0.78, 0.82)` | shelves (to paint) | walls tinted `(0.52, 0.78, 0.84)` | candle gold, teal glints | deep teal |
| Lead Press | coal `#20160f` → copper haze | gears, type cases | soot iron with copper rivets | furnace orange | smoke grey |
| Blooming Margin Garden | dawn mint `#cfe3c8` | ink vines, leaf pages | pale stone with moss ink | soft yellow | mint mist |
| Inverted Tower | silver sky below | upside-down balconies | grey marble | moonlight white | silver |

## Layer recipe (per region)
- **Far:** big soft silhouettes, 15–25% contrast, blurred, tinted to fog.
- **Mid:** recognisable architecture of the region, 40% contrast, slight blur.
- **Fog band:** drifting additive band between mid and gameplay.
- **Gameplay:** tiles + edge cap; seams and gates drawn on top.
- **Near:** a few dark hanging shapes in front, 85% opacity, never over the hero's path.

## Built region layers
- Drowned Ink Archive: own layers from tools/make_art_archive.py at 2× (3776×2304), drawn at half
  scale by Room._art_scale. Far: arched bookcases fading into teal, light shafts, faint caustics.
  Mid: bookcases with muted spines, chains with warm lamps, ink lake with a still bright line.
  Near: a few chains and drifting pages.
