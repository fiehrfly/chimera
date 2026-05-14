# Chimera

**A pre-install gate for Claude Code plugins and skills.** Stops you from accidentally installing 228 skills you don't need.

For coders and non-coders. Works with any Claude Code plugin or skill marketplace.

---

## What's new in v0.2.0

- **External grounding**: chimera can now check GitHub stars/forks/recency for any candidate plugin (default on, no auth). Optional Reddit and web search behind opt-in toggles.
- **Project context**: chimera scans your current working directory for `CLAUDE.md`, `AGENTS.md`, `package.json`, etc. and biases decisions toward your actual stack — a Python skill scores lower in a TypeScript project.
- **First-run setup wizard**: 4 quick questions on first invocation. Re-run anytime with `/chimera-config setup`.
- **`/chimera-config`** slash command + natural-language toggles ("turn off Reddit search", "stop intercepting clones").
- **Expanded trigger surface**: chimera now intercepts not just `/plugin install` but also `git clone`, `gh repo clone`, `gh repo fork`, and direct skill-file placement. Smart suppression for clearly unrelated repos (won't bother you when you `git clone` the linux kernel).
- **Mac/Windows/Linux prerequisites** in this README — install Claude Code from scratch if you haven't yet.

---

## Prerequisites

Chimera is a Claude Code plugin, so you need Claude Code itself. Install via the official path for your OS, then follow the chimera quickstart below.

### macOS

Easiest:

```bash
brew install --cask claude-code
```

Or via npm (requires Node.js 18+):

```bash
brew install node    # if you don't have Node yet
npm install -g @anthropic-ai/claude-code
```

Verify: `claude --version`

Official docs: https://docs.anthropic.com/en/docs/claude-code/setup

### Windows

Recommended path: **WSL2 + npm** (gives you a Linux shell where Claude Code's hooks/scripts run reliably).

1. Install WSL2: https://learn.microsoft.com/en-us/windows/wsl/install (open PowerShell as admin: `wsl --install`)
2. Inside WSL: install Node.js 18+ via your distro's package manager (e.g. `sudo apt install nodejs npm`) or [nvm](https://github.com/nvm-sh/nvm)
3. `npm install -g @anthropic-ai/claude-code`
4. Verify: `claude --version`

Native Windows path (no WSL) also works but some plugin hooks may need adjustment:

```powershell
# install Node.js 18+ from https://nodejs.org/
npm install -g @anthropic-ai/claude-code
```

Official docs: https://docs.anthropic.com/en/docs/claude-code/setup

### Linux

```bash
# Install Node.js 18+ first
sudo apt install nodejs npm     # Debian/Ubuntu
# OR
sudo dnf install nodejs npm     # Fedora
# OR via nvm: https://github.com/nvm-sh/nvm

npm install -g @anthropic-ai/claude-code
```

Verify: `claude --version`

Official docs: https://docs.anthropic.com/en/docs/claude-code/setup

### After Claude Code is installed

You'll need to authenticate on first run (`claude` in any terminal — opens a browser). Then proceed to the chimera quickstart below.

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
| `/chimera-audit` | Show your current skill stack with overlap groups + your project context. Read-only. |
| `/chimera-review <plugin>` | Propose REJECT/CHIMERA/INTEGRATE decisions, including community reputation and project fit. Read-only. |
| `/chimera-install <plugin>` | Run review + ask permission + apply decisions. |
| `/chimera-merge <skill-a> <skill-b>` | Manually merge two specific skills into a chimera. |
| `/chimera-reject <skill> <reason>` | Quick-reject a skill with reason logged. |
| `/chimera-config` | View / change chimera settings. Run `setup` to re-run the first-run wizard. |

## Configuration (v0.2.0)

Chimera has three new layers that each have a toggle.

**External grounding** — community signal about candidate plugins:
- **GitHub** (default ON) — stars, forks, last-pushed, contributor count, license, archived flag
- **Reddit** (opt-in) — recent posts in `r/ClaudeAI`, `r/Anthropic`, `r/LocalLLaMA` (configurable subs)
- **Web search** (opt-in) — general web mentions

**Project context** (default ON, local-only) — scans your current working directory for AI config files (`CLAUDE.md`, `AGENTS.md`, `.cursorrules`) and tech stack manifests (`package.json`, `pyproject.toml`, `go.mod`, etc.) so chimera can favour skills that match your actual project.

**Trigger surface** — what chimera intercepts:
- `/plugin install` and `/plugin marketplace add` (always on)
- Skill installs — `cp/mv/ln -s` into `~/.claude/skills/`, "install this skill" (default on)
- `git clone`, `gh repo clone`, `gh repo fork`, github archive downloads (default on, with smart suppression for clearly unrelated repos)

### How to change settings

```
/chimera-config                       # show current state in plain English
/chimera-config setup                 # re-run the first-run wizard
/chimera-config github=on             # toggle GitHub
/chimera-config reddit=off            # toggle Reddit
/chimera-config web=on                # toggle web search
/chimera-config project_context=off   # disable project scan
/chimera-config trigger_on_clones=off # don't intercept git clone
/chimera-config ambiguous_clone_behavior=never  # never ask on unclear clones
/chimera-config reddit_subs=ClaudeAI,LocalLLaMA # update subreddit list
```

Or just say it in plain English: "turn off Reddit search", "stop intercepting clones", "let chimera search the web", "what are my chimera settings".

### First-run wizard

The first time you invoke any `/chimera-*` command, chimera asks 4 questions to set up your toggles. Answers are saved to `~/.claude/skills/chimera/config.json`. Re-run anytime with `/chimera-config setup`.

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

- **USEFULNESS (1–5)** — does this solve a problem you actually have? *(v0.2.0: now multiplied by FIT — how well the skill matches your detected project stack)*
- **OVERLAP (0–1)** — semantic similarity with the closest installed skill
- **ROBUSTNESS (1–5)** — quality of the SKILL.md itself (decision tree, examples, red-flag table, clean frontmatter). *(v0.2.0: now adjusted ±1 by REPUTATION — high stars + recent activity boost; archived/abandoned penalises)*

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

Built in a single Claude Code session on 2026-05-14, triggered by the long list of skills and plugins and the assistant pushing back. The full session transcript including the methodology design + first audit + initial release lives in the audit log under `examples/`.

Inspired by:
- [`skill-optimizer`](https://github.com/anthropics/claude-plugins-official) — 8-dimension scoring framework for installed skills (post-hoc audit, complement to chimera's pre-install gate)
- [`obra/superpowers`](https://github.com/obra/superpowers) — SKILL.md design philosophy (decision trees, red-flag tables, "human partner" voice)
- Compound Engineering's persona-agent + confidence gating pattern

## License

MIT — see [LICENSE](./LICENSE).

## Status

`v0.1.0` — first release. Tested locally; battle-testing in progress. Bug reports and counterexamples (cases where the methodology made the wrong call) very welcome.
