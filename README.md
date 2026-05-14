# Chimera

**A pre-install gate for Claude Code plugins and skills.** Stops you from accidentally installing 228 skills you don't need.

For coders and non-coders. Works with any Claude Code plugin or skill marketplace.

---

## The problem

You see a cool plugin. You install it. You don't realise it ships 228 skills, 18 of which overlap with skills you already have. Your skill list now has duplicates. Your context budget shrinks. The wrong skill keeps firing for the right job. Multiply by every plugin you've added.

Real example: before chimera was installed on the author's machine, the stack already had:
- 14 Superpowers skills duplicated byte-for-byte (official + marketplace)
- 18 document skills tripled across 3 plugin namespaces
- `skill-creator` existing in 5 places

That's ~48 duplicate skill instances loaded every session. None of it intentional.

## What Chimera does

Before any plugin or skill installs, Chimera makes one of three decisions per skill:

- **REJECT** — solves a problem you don't have, or weaker than what you've got. Logged with a reason. Not installed.
- **CHIMERA-MERGE** — overlaps with something you have but adds value. Builds a single best-of-both skill, taking the more rigorous one as the base and layering in the additions. Files it under `~/.claude/skills/chimera-skills/<name>/` with a `chimera-meta.md` documenting what came from where.
- **FULLY INTEGRATE** — no overlap, distinct value. Installs as-is.

## 30-second quickstart

```bash
# In Claude Code:
/plugin marketplace add https://github.com/fiehrfly/chimera
/plugin install chimera@chimera
```

Then, any time you find a new plugin you want to try:

```
/chimera-review <plugin-url-or-name>
```

That gives you a plain-English report of what would be installed, what would be merged, and what would be skipped — *without applying anything*. When you're satisfied:

```
/chimera-install <plugin-url-or-name>
```

You'll be asked to confirm before any file is written.

## Slash commands

| Command | What it does |
|---|---|
| `/chimera-audit` | Show your current skill stack with overlap groups. Read-only. |
| `/chimera-review <plugin>` | Propose REJECT/CHIMERA/INTEGRATE decisions. Read-only. |
| `/chimera-install <plugin>` | Run review + ask permission + apply decisions. |
| `/chimera-merge <skill-a> <skill-b>` | Manually merge two specific skills into a chimera. |
| `/chimera-reject <skill> <reason>` | Quick-reject a skill with reason logged. |

## How a "chimera" output works

When chimera merges two overlapping skills, it produces:

```
~/.claude/skills/chimera-skills/<name>/
├── SKILL.md          # the merged skill, self-contained, replaces both originals
└── chimera-meta.md   # the audit trail
```

`chimera-meta.md` documents:
- **Base:** which skill, which file, why it was chosen as the more rigorous side
- **Layered in from:** which skill, which file, the specific additions inserted
- **Conflict resolutions:** how voice/style/policy mismatches were resolved
- **How to verify** the chimera fires correctly

This means six months from now, when you wonder why your TDD skill mentions Playwright + git checkpoints, you can read the meta file and see exactly what got combined and why.

## Worked example: ECC audit

The first real test case was [`affaan-m/everything-claude-code`](https://github.com/affaan-m/everything-claude-code) — a 228-skill plugin. The full audit is at [`skills/chimera/examples/ecc-audit-2026-05-14.md`](./skills/chimera/examples/ecc-audit-2026-05-14.md).

Headline result:
- 30 skills REJECTED (vendor-locked: cisco-ios, android-clean-architecture; industry-niche: customs-trade-compliance, energy-procurement; redundant: cost-tracking, language-specific TDD variants, etc.)
- 2 skills CHIMERA-MERGED (TDD + systematic-debugging — outputs in [`chimera-skills/`](./chimera-skills/))
- 10 skills FULLY INTEGRATED (autonomous-agent-harness, deep-research, eval-harness, mcp-server-patterns, production-audit, etc.)
- 186 skills DEFERRED for finer cross-check before deciding

So 12 skills installed instead of 228. About 95% reduction in skill-stack noise; access preserved to the genuinely valuable contributions.

## What's in this repo

```
chimera/
├── .claude-plugin/         # marketplace.json + plugin.json
├── skills/chimera/         # the chimera meta-skill
│   ├── SKILL.md
│   ├── decision-tree.md    # the algorithm in detail
│   ├── audit-log.md        # template for your local log
│   ├── templates/          # output formats for chimeras + audit reports
│   ├── scripts/            # audit-current.sh, fetch-candidate.sh, hook
│   └── examples/           # the ECC audit (worked example)
├── chimera-skills/         # example chimera outputs (TDD, debugging)
├── commands/               # slash command files (chimera-*)
├── hooks/                  # UserPromptSubmit hook
├── README.md               # you are here
├── LICENSE                 # MIT
└── CHANGELOG.md
```

## How the decision is made (for the curious)

Each candidate skill gets three scores:

- **USEFULNESS (1–5)** — does this solve a problem you actually have?
- **OVERLAP (0–1)** — semantic similarity with the closest installed skill
- **ROBUSTNESS (1–5)** — quality of the SKILL.md itself (decision tree, examples, red-flag table, clean frontmatter)

```
IF usefulness < 2:                                  REJECT
ELIF overlap > 0.6 AND robustness < installed:      REJECT
ELIF overlap > 0.4:                                 CHIMERA-MERGE
ELIF usefulness >= 3:                               FULLY INTEGRATE
ELSE:                                               REJECT
```

Full algorithm + tie-breakers + chimera construction protocol live in [`skills/chimera/decision-tree.md`](./skills/chimera/decision-tree.md).

## For non-coders

You don't need to understand the scoring. You just need to know:

1. When you find a plugin you want, **don't run `/plugin install`**. Run `/chimera-review` first.
2. Read the plain-English report. It tells you what's worth keeping.
3. If it looks good, run `/chimera-install`. You'll be asked to confirm before anything happens.
4. If something gets installed and you regret it, the chimera audit log tells you exactly how to undo it.

The hook installed by this plugin will also catch you if you forget step 1 — it intercepts `/plugin install` patterns and routes you through review first.

## For coders / contributors

The chimera methodology is intentionally extensible:

- Add new failure patterns to `skills/chimera/decision-tree.md`
- Add new tie-breakers for chimera base selection
- Build language-specific `chimera-fetch-*.sh` scripts for non-GitHub sources (npm, PyPI plugin lists)
- Submit a `chimera-meta.md` for an interesting merge you've built — chimera-skills are tracked, not just code

PRs welcome. The skill itself follows the [Superpowers SKILL.md philosophy](https://github.com/obra/superpowers) — decision trees over prose, red-flag tables over warnings.

## Origins

Built in a single Claude Code session on 2026-05-14, triggered by the user trying to install a 228-skill plugin and the assistant pushing back. The full session transcript including the methodology design + first audit + initial release lives in the audit log under `examples/`.

Inspired by:
- [`skill-optimizer`](https://github.com/anthropics/claude-plugins-official) — 8-dimension scoring framework for installed skills (post-hoc audit, complement to chimera's pre-install gate)
- [`obra/superpowers`](https://github.com/obra/superpowers) — SKILL.md design philosophy (decision trees, red-flag tables, "human partner" voice)
- Compound Engineering's persona-agent + confidence gating pattern

## License

MIT — see [LICENSE](./LICENSE).

## Status

`v0.1.0` — first release. Tested locally; battle-testing in progress. Bug reports and counterexamples (cases where the methodology made the wrong call) very welcome.
