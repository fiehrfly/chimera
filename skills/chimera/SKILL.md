---
name: chimera
description: Use BEFORE any operation that introduces skills/plugin code — "/plugin install", "/plugin marketplace add", "install <plugin/skill>", "add <plugin>", "should I install X", "git clone <repo>", "gh repo clone", "gh repo fork", "install this skill", direct cp/mv into ~/.claude/skills/, downloading github archives. Also fires on "evaluate this plugin", "what overlaps with X", "audit my skills", "clean up my plugins". Configuration triggers: "turn off Reddit search", "stop checking GitHub", "let chimera search the web", "what are my chimera settings", "/chimera-config", "set up chimera". Mandatory pre-install gate that audits the current skill stack, optionally pulls external community signal (GitHub stars/forks, Reddit, web), reads the current project context (CLAUDE.md/AGENTS.md/package.json), and decides REJECT, CHIMERA-MERGE, or FULLY-INTEGRATE per candidate skill. Never installs wholesale. Smart suppression: ignores cloning unrelated repos like the linux kernel. Designed for both coders and non-coders. Slash commands /chimera-install, /chimera-audit, /chimera-review, /chimera-merge, /chimera-reject, /chimera-config.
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

## External grounding layer (v0.2.0)

Before scoring a candidate, chimera optionally enriches the decision with external community signal. Three sources, all with separate toggles:

| Source | Default | What it adds |
|---|---|---|
| GitHub | **on** | Stars, forks, last-pushed, contributors count, archived flag, license |
| Reddit | off (opt-in) | Recent post titles + scores from configured subreddits (default: r/ClaudeAI, r/Anthropic, r/LocalLLaMA) |
| Web search | off (opt-in) | General web mentions of the plugin name |

Toggle via `/chimera-config <source>=on|off` or natural language ("turn off Reddit search", "let chimera check the web"). Read with `/chimera-config` (no args).

These signals feed the existing **ROBUSTNESS** axis — they don't introduce new axes. A candidate gets a +1 robustness boost for high stars + recent activity + positive Reddit sentiment, or a -1 penalty for archived/abandoned/negative-community-signal.

Implementation: `scripts/fetch-reputation.sh <owner/repo>` — cached 24h to `cache/reputation-<slug>.json`.

## Project context layer (v0.2.0)

Before scoring a candidate, chimera scans the current working directory for AI-config and tech-stack files, so it can bias decisions toward the user's actual project.

Default scan paths (configurable):
- AI config: `CLAUDE.md`, `AGENTS.md`, `GEMINI.md`, `.cursorrules`, `.codex/config.toml`
- Tech stack manifests: `package.json`, `pyproject.toml`, `Cargo.toml`, `go.mod`, `pubspec.yaml`, `Gemfile`, `Dockerfile`, `*.csproj`, `pom.xml`, `build.gradle`, `CMakeLists.txt`, `composer.json`
- Monorepo signals: `pnpm-workspace.yaml`, `nx.json`, `lerna.json`, `turbo.json`
- Claude plugin signals: `.claude-plugin/`, `skills/SKILL.md`

Default ON (local-only, no network, no privacy concern). Disable via `/chimera-config project_context=off` or "stop scanning my project".

These signals feed the existing **USEFULNESS** axis: a TypeScript-specific skill scores higher if the project is TypeScript, lower if Python, near zero if there's no tech-stack signal at all.

Implementation: `scripts/fetch-project-context.sh [path]` — cached 60min to `cache/project-context-<sha>.json`.

## Setup wizard (v0.2.0)

If `~/.claude/skills/chimera/config.json` is missing OR `wizard_completed: false`, fire the setup wizard via AskUserQuestion. Asks 4 things, then writes config + sets `wizard_completed: true`:

1. Allow chimera to check **GitHub** for plugin stars/forks/recency? (Recommended on)
2. Allow chimera to check **Reddit** for plugin discussions? (Off by default)
3. Allow chimera to do general **web searches** for plugin reviews? (Off by default)
4. Should chimera intercept **`git clone` and `gh repo clone`** too, or only `/plugin install`? (Recommended: intercept clones with smart suppression)

Re-run anytime via `/chimera-config setup` or "set up chimera again".

## Configuration (v0.2.0)

State lives in `~/.claude/skills/chimera/config.json`. Read with `read-config.sh`, write with `write-config.sh`. Two surfaces for users:

### Slash command `/chimera-config`

```
/chimera-config                       # show current state in plain English
/chimera-config setup                 # re-run the first-run wizard
/chimera-config github=on             # toggle GitHub
/chimera-config reddit=off            # toggle Reddit
/chimera-config web=on                # toggle web search
/chimera-config project_context=off   # disable project scan
/chimera-config trigger_on_clones=off # don't intercept git clone
/chimera-config ambiguous_clone_behavior=never   # never ask on unclear clones
/chimera-config reddit_subs=ClaudeAI,LocalLLaMA  # update subreddit list
```

### Natural language

Chimera fires on toggle phrases like:
- "turn off Reddit search" / "stop checking Reddit"
- "let chimera search the web" / "enable web search for chimera"
- "stop scanning my project" / "disable project context"
- "what are my chimera settings"

When fired, identifies the toggle, calls `write-config.sh`, confirms in plain English.

## Trigger surface (v0.2.0 expanded)

Chimera + the `UserPromptSubmit` hook fire on EVERY operation that could introduce skills/plugin code into the user's environment, not just `/plugin install`. Categories:

**Plugin/skill installation:** `/plugin install`, `/plugin marketplace add`, "install <plugin>", "add <plugin>", "should I install X"

**Skill installation (direct):** "install this skill", "drop this in `~/.claude/skills/`", `cp/mv/ln -s` into `~/.claude/skills/`, "save this SKILL.md to my skills"

**Repo duplication:** `git clone`, `gh repo clone`, `gh repo fork`, "clone this repo", "fork this repo", "let me grab a copy", `curl -L github.com/.../archive/...`, `wget` of github archives

**Smart suppression — silent no-op when:**
- The URL/repo is clearly unrelated to Claude (no `claude`/`skill`/`plugin`/`marketplace.json` signals, no `SKILL.md` files in the repo)
- Examples that should be silent: `git clone https://github.com/torvalds/linux`, `git clone https://github.com/kubernetes/kubernetes`

**Ask-the-user when ambiguous** (per `ambiguous_clone_behavior` config; default "ask"):
- The repo isn't obviously Claude-related but isn't obviously unrelated either
- Use AskUserQuestion: "This looks like it might be a Claude Code skill/plugin repo. Want chimera to review it before you use it?"

**Clone-aware review flow:**
1. Hook fires → chimera SKILL.md activates
2. Sniff the URL: does it contain `claude`, `skill`, `plugin`?
3. If clearly Claude-related → run `/chimera-review <owner/repo>` immediately
4. If clearly unrelated → silent, no user-visible noise
5. If ambiguous → AskUserQuestion, then route based on answer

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

STEP 3b — MANIFEST SCHEMA SANITY (any candidate with .claude-plugin/)
  Validate the candidate's plugin.json against the Claude Code plugin
  schema before scoring:
  - REJECT-OR-FIX if plugin.json declares a top-level `agents` field
    (not in the schema; produces "Validation errors: agents: Invalid input"
    and silently loads zero skills). Agents under agents/ auto-discover.
  - WARN if `commands`/`skills` are declared as arrays with >1 entry
    or as anything other than a string / single-element array.
  - Diff candidate plugin.json against a known-good reference plugin
    (e.g. superpowers — any well-formed `.claude-plugin/plugin.json`
    will do). Surface any unrecognized top-level fields.
  - After install, verify with `claude plugin details <slug>@<marketplace>`:
    the reported skill count must equal the count under skills/. If zero
    or wrong, the manifest is broken even when `claude plugin list` says enabled.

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
