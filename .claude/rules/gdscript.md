---
paths:
  - "Scripts/**/*.gd"
  - "Systems/**/*.gd"
  - "Tests/**/*.gd"
---

# GDScript in PALIMORIA
- Typed code; type loop variables over literal arrays; no `:=` from untyped elements.
- On-screen strings through `Lang.t`; no hint text during play.
- Full-screen Controls: `set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)`.
- Polygons must be simple; `SeamNode2D.midpoint()` is global.
- Run `python3 tools/gd_lint.py` before committing; details in Docs/Reference/tech.md.
