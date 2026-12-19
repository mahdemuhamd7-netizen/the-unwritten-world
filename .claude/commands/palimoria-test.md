---
description: Test a PALIMORIA feature for real — local checks, cloud build, smoke test and screenshots
argument-hint: [feature to test, or empty for everything]
allowed-tools: Read, Bash, Glob, Grep, Skill
---

# /palimoria-test $ARGUMENTS

1. Load palimoria-quality-review.
2. Run `bash .claude/skills/palimoria-quality-review/scripts/check_all.sh`.
3. If there are unpushed commits, push to main; poll `gh run list` and read `gh run view <id> --log`
   for SCRIPT ERROR, Parse Error, SMOKE RESULT: DONE, APK checks and triangulation warnings.
4. Fetch the screenshots branch and look at the shots that show $ARGUMENTS (add one if missing).
5. Report: Checked / Found / Fixed / Not verified — only what really ran.
