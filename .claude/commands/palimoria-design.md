---
description: Design a PALIMORIA region, character, enemy, boss, item or ability before building it
argument-hint: [what to design]
allowed-tools: Read, Write, Edit, Glob, Grep, Skill, Agent
---

# /palimoria-design $ARGUMENTS

1. Load palimoria-world-architect first: refresh the registry, read the design database and check
   the idea for duplicates. Then classify the request: region or story → palimoria-worldbuilding + palimoria-art-direction;
   character/enemy/boss look → palimoria-character-design; item/ability → palimoria-items-abilities.
   Load only those skills.
2. Read CLAUDE.md locked decisions and the matching Docs/Reference file. If the request conflicts
   with a locked decision, stop and ask the owner (in Iraqi Arabic) before designing.
3. Produce the design document the skill describes (Docs/World/... or Docs/Reference/...), marking
   anything new as a proposal for the owner's approval.
4. Record decisions with palimoria-game-director's decision log.
5. Reply to the owner in Iraqi Arabic: the design in a few lines and what you need him to approve.
   Building is a separate step (/palimoria-build).
