---
description: Full pipeline — audit current, review candidate, ask for confirmation, then apply decisions (REJECT/CHIMERA/INTEGRATE)
---

Invoke the `chimera` skill in install mode for: $ARGUMENTS

The argument is a GitHub repo URL or plugin name.

Procedure:
1. **First-run check**: if `~/.claude/skills/chimera/config.json` is missing or `wizard_completed` is false, route to `/chimera-config setup` first.
2. If `/chimera-review` was already run in this session for the same argument, reuse the audit report; otherwise run the full review pipeline first (which now includes project-context and reputation layers per v0.2.0).
2. Show the user a single AskUserQuestion with the proposed counts (e.g. "Skip 30, merge into 3 chimeras, add 10 new — proceed?") and choices: "Apply all", "Apply only chimeras + integrate", "Apply only chimeras", "Cancel".
3. Based on the answer:
   - For each REJECT decision: append entry to `~/.claude/skills/chimera/audit-log.md`
   - For each CHIMERA decision:
     - Build merged SKILL.md per the template at `~/.claude/skills/chimera/templates/chimera-skill.md`
     - Write `chimera-meta.md` with base, layered-in details, date, source audit
     - File under `~/.claude/skills/chimera-skills/<merged-name>/`
   - For each FULLY-INTEGRATE decision: copy SKILL.md and supporting files into `~/.claude/skills/<plugin-slug>/<skill>/`
4. Update `~/.claude/skills/chimera/audit-log.md` with a single run-summary entry
5. Print plain-English confirmation: counts of files written, plugins added, dupes skipped

If the argument is a marketplace URL (not yet registered), do NOT register it first. Tell the user: "I won't register the marketplace until you've reviewed what's inside. Run `/chimera-review <url>` first." Then exit.
