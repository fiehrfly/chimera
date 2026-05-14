---
description: Quick-reject a skill from being installed, with reason logged
---

Invoke the `chimera` skill in reject mode for: $ARGUMENTS

The arguments are: `<skill-identifier> <reason>`. Examples:
- `/chimera-reject affaan-m/everything-claude-code:cisco-ios-patterns vendor-locked-no-cisco-gear`
- `/chimera-reject some-plugin:weak-skill no-decision-tree-prose-only`

Procedure:
1. Append a REJECT entry to `~/.claude/skills/chimera/audit-log.md` with skill, source, reason, date
2. If the skill is part of a plugin already installed: do NOT uninstall the whole plugin. Just record the reject and (if the user wants) help them disable the specific skill via the skill-creator slash commands.
3. Confirm to the user in one sentence: "Logged. <skill> won't be installed. Reason: <reason>."
