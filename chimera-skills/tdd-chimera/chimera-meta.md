# chimera-meta: tdd-chimera

**Date built:** 2026-05-14
**Source audit:** [`~/.claude/skills/chimera/examples/ecc-audit-2026-05-14.md`](../../chimera/examples/ecc-audit-2026-05-14.md)

## Base

- **Skill:** `superpowers:test-driven-development`
- **Path:** `~/.claude/plugins/cache/claude-plugins-official/superpowers/5.1.0/skills/test-driven-development/SKILL.md`
- **Why chosen:** More rigorous structurally — Iron Law framing, explicit RED-GREEN-REFACTOR phases with mandatory verification gates, Red Flags table with 13 stop conditions, Common Rationalizations table with 11 excuses, dedicated "Why Order Matters" prose section, verification checklist, debugging integration, final rule. Score on chimera ROBUSTNESS axis: 5/5 (decision tree, red-flag table, ≥2 examples, explicit triggers, clean frontmatter).

## Layered in from

- **Skill:** `ECC:tdd-workflow`
- **Path:** `https://raw.githubusercontent.com/affaan-m/everything-claude-code/main/skills/tdd-workflow/SKILL.md`
- **Specific additions inserted:**
  - **Coverage requirements section** — explicit 80%+ coverage target across unit/integration/E2E
  - **Test Types section** — taxonomy of unit / integration / E2E (Playwright as default driver)
  - **API endpoints + components** added to "When to Use Always" list
  - **Two-path RED definition** (runtime RED OR compile-time RED) with the rule that the failure must be caused by the intended business-logic bug, not unrelated syntax errors or setup
  - **Git checkpoint protocol** — commit messages, reachability rules, single-branch evidence rule, no-squash rule, after RED + after GREEN + optional after REFACTOR
  - **Compact Workflow Variant** — the 2-or-3 commit cadence
  - **Two new Red Flags** — "Skipped Verify RED step", "No checkpoint commit between RED and GREEN"
  - **Verification checklist additions** — coverage ≥80% and checkpoint commit boxes

## What was NOT taken from ECC

- ECC's `When to Activate` section — superpowers' `When to Use` already covered this with stronger framing
- ECC's `Core Principles` numbering structure — superpowers' Iron Law + Red-Green-Refactor framing is sharper
- The `origin: ECC` frontmatter field — non-standard
- The phrase "AI agents must follow this skill exactly" if it appeared in ECC — superpowers uses "human partner" language deliberately and that voice is preserved

## Trigger description rationale

Front-loaded keywords: "implementing any feature, fixing bugs, refactoring" (covers superpowers' core triggers) + "before writing implementation code" (the iron law) + "80%+ coverage targets across unit/integration/E2E tests, Playwright as the default E2E driver" (ECC's distinctive content) + "git checkpoint commits" (ECC's distinctive content). Includes both natural-language triggers ("write a test", "TDD") and contextual ones ("build feature X", "fix bug Y", "add API endpoint"). Identified as a chimera so future maintainers know its provenance.

## Conflict resolutions

- **"human partner" vs "user" voice**: kept superpowers' "human partner" framing throughout; ECC's "agent" / "AI agent" language was dropped where it conflicted
- **Mock policy**: superpowers' "real code (no mocks unless unavoidable)" wins over ECC's silence on mocks
- **Anti-patterns**: kept the superpowers reference to `@testing-anti-patterns.md` as a sibling file (note: that file lives in superpowers' skill dir, not in this chimera dir; if the chimera is shipped standalone, copy that file too)

## How to verify this chimera

1. `cat ~/.claude/skills/chimera-skills/tdd-chimera/SKILL.md | head -3` → frontmatter present
2. Trigger test: type "let's TDD a new feature" — this skill should fire instead of `superpowers:test-driven-development`
3. Compare output of a TDD task using both: chimera should produce coverage targets + checkpoint commits without the user asking
