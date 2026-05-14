---
description: Audit the current Claude Code skill stack — list all installed skills, group by capability, surface overlaps and duplicates
---

Invoke the `chimera` skill in audit mode.

Run `~/.claude/skills/chimera/scripts/audit-current.sh` and produce a plain-English report:

1. Total skill count, broken down by plugin
2. Capability-area groupings (TDD, debugging, brainstorming, code review, frontend, document creation, agent orchestration, etc.) — show which skills compete in each area
3. Exact-name duplicates table — same skill name across multiple plugin namespaces
4. Top 5 overlap hotspots — capability areas with the most redundancy
5. Skills that haven't been used in the last 30 days based on session history (if available)

Also include (v0.2.0):
6. **Your project context** — call `~/.claude/skills/chimera/scripts/fetch-project-context.sh` and surface the detected stack in plain English ("Looks like a TypeScript monorepo with Docker"). Skip if `project_context.enabled = false` in `~/.claude/skills/chimera/config.json`.
7. **Your current chimera settings** — one line summary: which external sources are on/off, which trigger surfaces are intercepted. Direct user to `/chimera-config` for changes.

Format as a single markdown report, written for a non-coder. No raw JSON. End with a short "What you can do" section listing the slash commands the user can run next (`/chimera-review`, `/chimera-merge`, `/chimera-reject`, `/chimera-config`).

Do NOT modify any files. This is read-only.
