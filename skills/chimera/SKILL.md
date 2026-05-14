---
name: chimera
description: Use BEFORE installing any Claude Code plugin, skill, marketplace, or extension - including any "/plugin install" command, "install <plugin/skill>", "add <plugin>", "should I install X", "is this plugin worth it", "evaluate this plugin", "what overlaps with X", "audit my skills", or "clean up my plugins". Mandatory pre-install gate that audits the current skill stack, detects overlap with the candidate, and decides REJECT, CHIMERA-MERGE (combine with existing into one skill), or FULLY-INTEGRATE per skill. Never installs wholesale. Designed for both coders and non-coders. Slash commands /chimera-install, /chimera-audit, /chimera-review, /chimera-merge, /chimera-reject.
---

# Chimera — the skill-stack curator

Chimera prevents skill sprawl by gating every new install through three decisions: **REJECT**, **CHIMERA-MERGE**, or **FULLY-INTEGRATE**. It uses Claude Code itself as the curator of its own skill stack.

## Rules

- **Never wholesale-install** a plugin without per-skill evaluation. A 228-skill plugin is 228 separate decisions, not one.
- **Audit first**: read the current skill inventory before fetching anything new. The decision depends on what's already installed.
- **Document every decision**: REJECT entries must include a reason; CHIMERA outputs must include a `chimera-meta.md` explaining base, rationale, and additions; INTEGRATE entries note source and date.
- **Plain English, always**: every report and prompt is written for a non-coder. Never output raw JSON, scores, or jargon to the user — translate first.
- **Ask before applying**: list the proposed decisions, then use AskUserQuestion to confirm before any file is written or any plugin enabled.
- **Reversible**: every operation has a corresponding undo. Audit logs and backups are written before mutations.
- **Reference, don't duplicate**: when reading existing skills (e.g. `skill-optimizer`), borrow patterns; do not copy SKILL.md content into chimera files.

## The three decisions

### REJECT
The candidate skill is not added to the stack. Use when:
- Solves a problem the user does not have (vertical/niche: e.g. "Cisco IOS patterns" for a non-network user)
- Already covered by an installed skill that is more rigorous; the candidate adds nothing
- Trigger description is too vague to fire reliably (CSO violation)
- Quality bar fails: SKILL.md is prose-only with no decision logic, no examples, no red-flag table
- Vendor/platform-locked when user is not on that platform

Output: an entry in `~/.claude/skills/chimera/audit-log.md` with skill name, source, reason in plain English.

### CHIMERA-MERGE
Combine the candidate with an overlapping installed skill into a single, better skill. Use when:
- Overlap with an installed skill is high (>0.4 semantic similarity in description + workflow)
- Both sides have something the other lacks (different examples, different edge cases, different rigor on different axes)

Procedure:
1. Pick the more rigorous SKILL.md as **base**. "More rigorous" means: structured decision tree, red-flag table, multiple worked examples, explicit triggers, frontmatter quality.
2. Identify what `other` has that `base` lacks: extra examples, missing edge cases, stronger workflow steps, better trigger keywords, additional commands.
3. Write merged SKILL.md keeping `base` structure, layering in the unique-to-other pieces. Don't lose anything from base; add carefully from other.
4. Write `chimera-meta.md` with: `Base`, `Layered in from`, `Date built`, `Source audit`, `Trigger description rationale`.
5. File under `~/.claude/skills/chimera-skills/<name>/`.
6. Mark the original installed skill as superseded (note in audit log; do not delete — the chimera trigger description should pull traffic).

### FULLY-INTEGRATE
Install the candidate skill as-is. Use when:
- No installed skill overlaps (semantic similarity < 0.4)
- Candidate scores ≥3/5 on usefulness for THIS user's actual work
- Candidate is well-formed (passes the SKILL.md quality bar)

Output: copy/symlink the SKILL.md into `~/.claude/skills/<plugin>/<skill>/`, add an audit-log entry noting source.

## The decision algorithm

```
INPUT: candidate plugin URL or skill name

STEP 1 — AUDIT CURRENT
  Run scripts/audit-current.sh
  Output: list of {plugin, skill, description, file_size}
  Group by capability area.

STEP 2 — FETCH CANDIDATE
  Run scripts/fetch-candidate.sh <url>
  Output: list of candidate skills with descriptions and SKILL.md previews.

STEP 3 — SCORE EACH CANDIDATE SKILL on three axes
  a) USEFULNESS (1-5): does it solve a real, recurring problem for THIS user?
     Anchor in what the user actually does. Use session history if needed.
  b) OVERLAP (0-1): semantic similarity to closest installed skill.
     Compare description keywords, workflow steps, trigger phrases.
  c) ROBUSTNESS (1-5): rigor of the SKILL.md itself.
     +1 for decision tree, +1 for red-flag table, +1 for ≥2 worked examples,
     +1 for explicit triggers, +1 for clean frontmatter.

STEP 4 — DECIDE per skill
  IF usefulness < 2: REJECT (reason: "doesn't solve a problem you have")
  ELIF overlap > 0.6 AND robustness < installed: REJECT (reason: "redundant, weaker")
  ELIF overlap > 0.4: CHIMERA-MERGE with the closest installed
  ELSE IF usefulness >= 3: FULLY-INTEGRATE
  ELSE: REJECT (reason: "low value, nothing unique")

STEP 5 — REPORT
  Build a single audit doc per candidate plugin.
  Show counts (rejected/chimera/integrated), per-skill rationale.
  Save to ~/.claude/skills/chimera/examples/<plugin>-audit-<date>.md

STEP 6 — CONFIRM via AskUserQuestion
  Show counts in plain English: "I want to skip 30 skills, build 3 chimeras,
  and add 10 new skills. OK to apply?"

STEP 7 — APPLY
  - Rejected: noted in audit log only.
  - Chimera: merged SKILL.md written + chimera-meta.md.
  - Integrate: copied to ~/.claude/skills/<plugin-name>/<skill>/.
  - Update audit-log.md with the run summary.
```

## Slash commands

| Command | What it does | Who uses it |
|---|---|---|
| `/chimera-audit` | List the current skill stack with overlap groups | Anyone curious |
| `/chimera-review <plugin-url-or-name>` | Show decisions WITHOUT applying anything | Non-coders should always start here |
| `/chimera-install <plugin-url-or-name>` | Full pipeline: audit → review → confirm → apply | The main entry point |
| `/chimera-merge <skill-a> <skill-b>` | Manually build a chimera from two specific skills | Power users |
| `/chimera-reject <skill> <reason>` | Quick reject with reason logged | Power users |

The slash commands live at `~/.claude/commands/chimera-*.md`. Each is a thin wrapper that invokes this skill with the right starting parameter.

## Output structure

```
~/.claude/skills/
├── chimera/                          # this skill
│   ├── SKILL.md                      # you are here
│   ├── decision-tree.md              # full algorithm with examples
│   ├── audit-log.md                  # running ledger of all decisions
│   ├── templates/
│   │   ├── chimera-skill.md          # template for merged outputs
│   │   └── audit-report.md           # template for per-plugin audits
│   ├── scripts/
│   │   ├── audit-current.sh          # walk plugins/cache, list skills
│   │   ├── fetch-candidate.sh        # GH API → list skills + SKILL.mds
│   │   └── pre-install-hook.sh       # the UserPromptSubmit hook
│   └── examples/                     # past audit reports as worked examples
├── chimera-skills/                   # MERGED OUTPUTS LAND HERE
│   └── <name>/
│       ├── SKILL.md
│       └── chimera-meta.md
└── ...other skills...
```

## Audit log format

`~/.claude/skills/chimera/audit-log.md` is a markdown ledger, append-only. Each entry:

```markdown
## <plugin-or-skill-name> — <YYYY-MM-DD>

**Trigger:** what the user said or the slash command run
**Decision:** REJECT | CHIMERA-MERGE | FULLY-INTEGRATE | CLEANUP
**Reason:** plain-English explanation
**Action:** what files were written/modified, what was uninstalled
**Reversible by:** the exact command to undo
```

## Non-coder UX rules

- **Translate scores into sentences**: never "usefulness=2, overlap=0.7" — write "this overlaps a lot with something you already have, and is weaker."
- **Show counts up front**: "228 candidate skills → 30 rejected, 3 to merge, 10 to add. Continue?"
- **Default to read-only**: `/chimera-review` is the safe entry point; `/chimera-install` adds confirmation step.
- **Name what gets touched**: "I'll write 4 files in `~/.claude/skills/chimera-skills/` and uninstall the duplicate `superpowers@superpowers-marketplace`."
- **Never silent**: every mutation has a corresponding line in the audit log AND a user-visible confirmation message.

## Reused patterns (reference only — do not copy)

- `skill-optimizer` (`~/.claude/skills/skill-optimizer/SKILL.md`) — the 8-dimension scoring framework inspires our 3-axis score (USEFULNESS, OVERLAP, ROBUSTNESS).
- `skill-creator` (`~/.claude/plugins/cache/claude-plugins-official/skill-creator/`) — the eval/assertion harness pattern for validating chimeras.
- `fewer-permission-prompts` — the "scan + write to settings" hook pattern.
- Compound Engineering's `ce-plan` / `ce-code-review` — persona-agent + confidence gating for the decision step.
- Superpowers' SKILL.md frontmatter convention (`name`, `description`) — chimera outputs must conform.

## Triggers (explicit list for the description above)

This skill MUST fire when the user types or says any of:
- `/plugin install <anything>`
- `/plugin marketplace add <anything>`
- `install <plugin-name>`
- `add <plugin-name>`
- "should I install X"
- "is this plugin worth it"
- "evaluate this plugin"
- "what skills overlap with X"
- "audit my skills"
- "clean up my plugins"
- Any of the `/chimera-*` slash commands
- Mentions of new GitHub URLs that look like plugin/skill repos (contain `.claude-plugin/` or `skills/` or `marketplace.json`)

## Verification

To confirm chimera is installed correctly:
1. `ls ~/.claude/skills/chimera/SKILL.md` → file exists
2. `ls ~/.claude/commands/chimera-*.md` → 5 files
3. `grep -i "chimera" ~/.claude/CLAUDE.md` → audit-first rule present
4. `grep -i "chimera" ~/.claude/settings.json` → hook entry present
5. Type "should I install some-plugin?" → this skill should fire
