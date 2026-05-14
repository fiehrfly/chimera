---
description: Review a candidate plugin/skill and propose REJECT/CHIMERA-MERGE/FULLY-INTEGRATE decisions WITHOUT applying anything
---

Invoke the `chimera` skill in review mode for: $ARGUMENTS

The argument is either a GitHub repo URL (e.g. `affaan-m/everything-claude-code` or `https://github.com/...`), a marketplace name, or a single skill name.

Procedure:
1. **First-run check**: if `~/.claude/skills/chimera/config.json` is missing or `wizard_completed` is false, route to `/chimera-config setup` first.
2. Run `~/.claude/skills/chimera/scripts/audit-current.sh` (cache for the session)
3. Run `~/.claude/skills/chimera/scripts/fetch-candidate.sh <argument>` to pull the candidate's skills
4. **(v0.2.0)** Run `~/.claude/skills/chimera/scripts/fetch-project-context.sh` to detect the user's current stack (skip if `project_context.enabled = false`)
5. **(v0.2.0)** Run `~/.claude/skills/chimera/scripts/fetch-reputation.sh <owner/repo>` to gather GitHub/Reddit/web signal per config toggles
6. For each candidate skill, score and decide per the algorithm in `~/.claude/skills/chimera/SKILL.md` (including FIT and REPUTATION sub-signals from `~/.claude/skills/chimera/decision-tree.md`)
7. Produce an audit report using the template at `~/.claude/skills/chimera/templates/audit-report.md`. Include a **Reputation block** (if external sources enabled) and a **Project context fit block** (if project context enabled) at the top of the report.
8. Save the report to `~/.claude/skills/chimera/examples/<plugin-slug>-audit-<YYYY-MM-DD>.md`
9. Print a plain-English summary to the user with counts and top decisions, and brief headlines from the new layers ("popular plugin: 1,200 stars", "your project: TypeScript — favoured TypeScript-relevant skills")

CRITICAL: Do NOT apply anything. Do NOT install. Do NOT write to chimera-skills/. This is review-only. End with: "Run `/chimera-install <argument>` to apply these decisions."
