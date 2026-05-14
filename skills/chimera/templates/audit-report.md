# Chimera audit: <candidate-plugin-or-skill>

**Date:** <YYYY-MM-DD>
**Source:** <repo URL or marketplace>
**Triggered by:** <slash command or user message>
**Reviewer model:** <e.g. claude-opus-4-7>

## Summary

| Decision | Count |
|---|---|
| REJECT | <n> |
| CHIMERA-MERGE | <n> |
| FULLY INTEGRATE | <n> |
| **Total skills evaluated** | <n> |
| Deferred for later review | <n> |

## REJECT decisions

| Skill | Reason | Source path |
|---|---|---|
| <skill-name> | <plain-English reason> | <path or URL> |

## CHIMERA-MERGE decisions

For each:

### <chimera-output-name>
- **Base:** <installed-skill-name> at `<path>` — <one-line: why this is the more rigorous side>
- **Other:** <candidate-skill-name> at `<path>` — <one-line: what this brings>
- **Layered in from other:** <bullet list of specific additions>
- **Output:** `~/.claude/skills/chimera-skills/<name>/`

## FULLY INTEGRATE decisions

| Skill | Why no overlap | Usefulness score | Robustness score |
|---|---|---|---|
| <skill-name> | <one-line> | <1-5> | <1-5> |

## Deferred (not evaluated)

Skills that need a finer cross-check before deciding (e.g. against another installed plugin):

- <skill-name> — needs comparison with <other-installed>

## Application plan

If the user approves:
1. Write <n> chimera SKILL.md files to `~/.claude/skills/chimera-skills/`
2. Copy <n> SKILL.md files into `~/.claude/skills/<plugin-slug>/`
3. Append <n> REJECT entries to `~/.claude/skills/chimera/audit-log.md`
4. Single run-summary entry in audit-log.md

## Reversibility

| Action | Undo |
|---|---|
| Chimera written to `<path>` | `rm -rf <path>` |
| Skill copied to `<path>` | `rm -rf <path>` |
| REJECT logged | none — log is append-only history |
