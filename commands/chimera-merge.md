---
description: Manually build a chimera by merging two specific skills into one best-of-both
---

Invoke the `chimera` skill in manual-merge mode for: $ARGUMENTS

The arguments are two skill identifiers (paths or `plugin:skill` references). Examples:
- `/chimera-merge superpowers:test-driven-development affaan-m/everything-claude-code:tdd-workflow`
- `/chimera-merge ~/.claude/skills/skill-a/SKILL.md ~/.claude/skills/skill-b/SKILL.md`

Procedure:
1. Resolve both skill paths and read their SKILL.md files
2. Apply the chimera-merge construction from `~/.claude/skills/chimera/SKILL.md`:
   - Pick base (more rigorous)
   - Identify what other has that base lacks
   - Write merged SKILL.md keeping base structure, layering in the unique-to-other pieces
3. Use AskUserQuestion to confirm: "Base is X (reasons: ...). Other adds: Y. Proceed?"
4. On confirm:
   - Write merged SKILL.md to `~/.claude/skills/chimera-skills/<merged-name>/SKILL.md`
   - Write `chimera-meta.md` with base + additions documented
   - Append entry to audit log
5. Suggest the merged skill's trigger description back to the user with a sentence on why those keywords win

Do NOT touch the original skills. This is purely additive.
