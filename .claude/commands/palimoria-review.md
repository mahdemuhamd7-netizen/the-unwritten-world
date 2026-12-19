---
description: Review PALIMORIA code and design for bugs and contradictions
argument-hint: [optional: file, feature or commit]
allowed-tools: Read, Bash, Glob, Grep, Skill
---

# /palimoria-review $ARGUMENTS

1. Load palimoria-quality-review.
2. Scope: $ARGUMENTS if given, otherwise the uncommitted changes plus the last commit.
3. Run the skill's check script, review the diff with its checklist (correctness, contradictions with
   CLAUDE.md and Docs/Reference, phones, dropped content).
4. Report in the skill's format, ranked by severity. Fix only if the owner asked for fixes.
