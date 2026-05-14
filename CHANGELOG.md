# Changelog

## 0.2.0 — 2026-05-14

### Added
- **External grounding layer** — community signal feeds the ROBUSTNESS axis
  - GitHub stars/forks/last-pushed/contributors/license/archived (default ON, no auth)
  - Reddit search across configurable subs (default OFF, opt-in; defaults to r/ClaudeAI, r/Anthropic, r/LocalLLaMA)
  - Web search (default OFF, opt-in; uses host agent's WebSearch tool)
- **Project context layer** — local cwd scan feeds the USEFULNESS axis (default ON, local-only)
  - Detects: AI config files (CLAUDE.md, AGENTS.md, GEMINI.md, .cursorrules), tech stack manifests (package.json, pyproject.toml, Cargo.toml, go.mod, etc.), monorepo signals, container/CI signals, Claude plugin signals (.claude-plugin/, skills/SKILL.md)
  - Borrows file-pattern detection from Compound Engineering's `ce-repo-research-analyst` Phase 0
- **First-run setup wizard** via AskUserQuestion — 4 questions, written to config.json on completion
- **`/chimera-config`** slash command — view, edit, re-run wizard
- **Natural-language toggles** — "turn off Reddit search", "stop intercepting clones", "what are my chimera settings"
- **`config.json`** at `~/.claude/skills/chimera/config.json` — single source of truth for all toggles
- **Cache directory** at `~/.claude/skills/chimera/cache/` with TTL (24h reputation, 60min project context)
- **Expanded trigger surface** — hook now fires on `git clone`, `gh repo clone`, `gh repo fork`, direct skill installs (cp/mv/ln -s into ~/.claude/skills/), github archive downloads. Smart suppression for clearly non-Claude repos (won't bother you when cloning the linux kernel). Ambiguous-clone behavior is configurable (`ask`/`always`/`never`).
- **README Prerequisites section** — install Claude Code on Mac/Windows/Linux with official-doc links
- **README Configuration section** — full `/chimera-config` reference + natural-language equivalents
- **Four new scripts**: `read-config.sh`, `write-config.sh`, `fetch-project-context.sh`, `fetch-reputation.sh`

### Changed
- USEFULNESS scoring now incorporates project FIT (multiplier from 0.2 to 1.0 based on stack match)
- ROBUSTNESS scoring now incorporates community REPUTATION (±1 boost or penalty)
- Hook regex (`pre-install-hook.sh`) extended with clone + skill-install patterns
- CLAUDE.md rule extended to cover the full trigger surface
- All `/chimera-*` commands updated to wire in the new layers

### Backwards compatibility
- Decision rules (REJECT/CHIMERA-MERGE/FULLY-INTEGRATE) unchanged
- v0.1.0 audits remain valid; v0.2.0 just makes the inputs more grounded
- All v0.1.0 slash commands work the same way

## 0.1.0 — 2026-05-14

Initial release.

- The `chimera` skill — pre-install gate that audits, decides, and applies
- Slash commands: `/chimera-audit`, `/chimera-review`, `/chimera-install`, `/chimera-merge`, `/chimera-reject`
- `UserPromptSubmit` hook intercepting `/plugin install` patterns
- Two example chimera outputs:
  - `tdd-chimera` — superpowers test-driven-development + ECC tdd-workflow
  - `systematic-debugging-chimera` — superpowers systematic-debugging + ECC agent-introspection-debugging
- Worked example: ECC audit (228 candidate skills → 12 curated)
- Decision tree, templates, audit log convention
