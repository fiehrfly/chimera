# Chimera audit log

Append-only ledger of all chimera decisions made on this machine. Each entry includes trigger, decision, reason, action, and undo.

When chimera makes its first decision, the entry is appended above this notice. The format below is the canonical template.

---

## <plugin-or-skill-name> — <YYYY-MM-DD>  *(template)*

**Trigger:** what the user said or the slash command run
**Decision:** REJECT | CHIMERA-MERGE | FULLY-INTEGRATE | CLEANUP

### REJECT: <skill-name>
- **Reason:** plain-English explanation
- **Action:** logged here only; nothing was installed
- **Reversible by:** re-run `/chimera-install <plugin>` and choose Apply

### CHIMERA-MERGE: <output-name>
- **Base:** <installed-skill-name> at `<path>` — why chosen
- **Layered in from:** <candidate-skill-name> at `<path>` — what was added
- **Output:** `~/.claude/skills/chimera-skills/<name>/`
- **Reversible by:** `rm -rf ~/.claude/skills/chimera-skills/<name>/`

### FULLY INTEGRATE: <skill-name>
- **Source:** <repo or path>
- **Action:** copied to `~/.claude/skills/<plugin>/<skill>/`
- **Reversible by:** `rm -rf ~/.claude/skills/<plugin>/<skill>/`

---

For a worked example showing all three decision types in a single audit (228 candidate ECC skills → 12 curated), see [`examples/ecc-audit-2026-05-14.md`](./examples/ecc-audit-2026-05-14.md) — the audit run when chimera was first built.
