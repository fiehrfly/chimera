# chimera-meta: systematic-debugging-chimera

**Date built:** 2026-05-14
**Source audit:** [`~/.claude/skills/chimera/examples/ecc-audit-2026-05-14.md`](../../chimera/examples/ecc-audit-2026-05-14.md)

## Base

- **Skill:** `superpowers:systematic-debugging`
- **Path:** `~/.claude/plugins/cache/claude-plugins-official/superpowers/5.1.0/skills/systematic-debugging/SKILL.md`
- **Why chosen:** More rigorous structurally — Iron Law framing, 4-phase workflow with mandatory completion gates, explicit Red Flags table (15 stop conditions), Common Rationalizations table, "your human partner's signals" section reading social cues, multi-component evidence-gathering example, supporting-techniques file index, real-world impact stats. Score: 5/5 on chimera ROBUSTNESS axis.

## Layered in from

- **Skill:** `ECC:agent-introspection-debugging`
- **Path:** `https://raw.githubusercontent.com/affaan-m/everything-claude-code/main/skills/agent-introspection-debugging/SKILL.md`
- **Specific additions inserted:**
  - **Agent-loop failures** added to "When to Use" — covers tool-call exhaustion, retry-without-progress, context drift
  - **Failure Capture template** as a mandatory artifact for agent-loop failures
  - **Pattern table** in Phase 2 — 6 named patterns (max-tool-calls, context-overflow, ECONNREFUSED, 429, file-missing, tests-still-failing) with Likely Cause + Check columns. This is ECC's most distinctive contribution — a quick lookup that often shortcuts diagnosis.
  - **Diagnosis questions** in Phase 2 — logic vs state vs environment vs policy framing
  - **Safe recovery actions** list in Phase 4 (stop retries, trim context, re-check filesystem/branch, narrow task, escalate)
  - **Recovery Action Checklist** template
  - **Phase 5: Introspection Report** — added a fifth phase for agent-failure cases with a structured self-debug report template; optional for human-code bugs
  - **Two new Red Flags** — "Let me retry the same tool call" and "I'll just reset the agent / clear context"
  - **One new Rationalization** — "Just retry, it might work this time"

## What was NOT taken from ECC

- ECC's framing as a separate skill from regular debugging — merged into one. Trying to debug "agent failures" separately from "code bugs" creates a context-switch overhead the user doesn't need.
- ECC's `Scope Boundaries` section — superpowers' "When to Use" + "Don't skip when" already does this work
- ECC's `origin: ECC` frontmatter field
- The standalone "Recovery Heuristics" section ECC ends with — its content was consolidated into the Pattern table and Safe Recovery Actions list

## Trigger description rationale

Front-loaded with both classes of failures: human-code bugs ("bug", "test fails", "broken") + agent-loop failures ("the agent is looping", "ran out of tool calls", "stuck") + specific error strings ("ECONNREFUSED", "429"). One trigger description handles both contexts so we don't need two skills competing for the same situation.

## Conflict resolutions

- **"4 phases" vs "4-phase loop"**: kept superpowers' phase numbering. Added a 5th phase (introspection report) marked as ECC-derived rather than renumbering.
- **"agent" vs "your human partner"**: kept superpowers' voice for sections that address the assistant; ECC's "agent" wording is preserved only in the agent-failure-specific subsections where it's contextually clearer.
- **Recovery actions framing**: ECC's "contained recovery" idea is layered into Phase 4 as "safe recovery actions" — both terms are used so neither base style nor ECC vocabulary is lost.

## How to verify this chimera

1. `cat ~/.claude/skills/chimera-skills/systematic-debugging-chimera/SKILL.md | head -3` → frontmatter present
2. Trigger test (human-code bug): "I'm getting ECONNREFUSED when calling the API" → fires this chimera, surfaces the pattern table immediately
3. Trigger test (agent failure): "the agent is looping on the same tool" → fires this chimera, demands Failure Capture template before recovery
4. Compare to `superpowers:systematic-debugging` alone: chimera adds the agent-failure framing without losing the rigorous root-cause requirement
