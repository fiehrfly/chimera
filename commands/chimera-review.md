---
description: Review a candidate plugin/skill and propose REJECT/CHIMERA-MERGE/FULLY-INTEGRATE decisions WITHOUT applying anything
---

Invoke the `chimera` skill in review mode for: $ARGUMENTS

The argument is either a GitHub repo URL (e.g. `affaan-m/everything-claude-code` or `https://github.com/...`), a marketplace name, or a single skill name.

Procedure:
1. Run `~/.claude/skills/chimera/scripts/audit-current.sh` (cache for the session)
2. Run `~/.claude/skills/chimera/scripts/fetch-candidate.sh <argument>` to pull the candidate's skills
3. For each candidate skill, score and decide per the algorithm in `~/.claude/skills/chimera/SKILL.md`
4. Produce an audit report using the template at `~/.claude/skills/chimera/templates/audit-report.md`
5. Save the report to `~/.claude/skills/chimera/examples/<plugin-slug>-audit-<YYYY-MM-DD>.md`
6. Print a plain-English summary to the user with counts and top decisions

CRITICAL: Do NOT apply anything. Do NOT install. Do NOT write to chimera-skills/. This is review-only. End with: "Run `/chimera-install <argument>` to apply these decisions."
