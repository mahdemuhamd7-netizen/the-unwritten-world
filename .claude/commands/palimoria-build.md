---
description: Implement a PALIMORIA feature in Godot, test it and ship it to the phone build
argument-hint: [feature or fix]
allowed-tools: Read, Write, Edit, Bash, Glob, Grep, Skill, Agent
---

# /palimoria-build $ARGUMENTS

1. Analyse first: read Docs/Reference/tech.md and every script the feature touches; find callers
   with grep. If the feature has no design yet, run /palimoria-design first.
2. Load palimoria-godot-developer, plus palimoria-items-abilities (abilities/items),
   palimoria-ui-ux (screens), palimoria-worldbuilding (rooms) only when the feature needs them.
3. Implement. Edit generated data through its generator.
4. Load palimoria-quality-review and run its checks; push to main; read the cloud build; look at the
   screenshots of the feature.
5. Reply in Iraqi Arabic: what changed, what was tested and how, what is not verified, the APK link.
