---
name: systematic-debugging-chimera
description: Use when encountering any bug, test failure, or unexpected behavior, before proposing fixes - including human-code bugs, agent-loop failures, repeated retries with no progress, context-overflow degradation, file-state mismatches, ECONNREFUSED/timeout/429 errors, and any "the agent is stuck" situation. Mandates root-cause investigation BEFORE any fix attempt and emits a structured Failure Capture → Diagnosis → Recovery → Report cycle. Triggers on "bug", "test fails", "broken", "doesn't work", "weird behavior", "unexpected", "the agent is looping", "ran out of tool calls", "stuck", "broken pipeline", "ECONNREFUSED", "429". Chimera of superpowers:systematic-debugging (base) + ECC:agent-introspection-debugging.
---

# Systematic Debugging — chimera

Chimera output. Base = `superpowers:systematic-debugging`. Layered in additions from `ECC:agent-introspection-debugging`. See `chimera-meta.md` for audit trail.

## Overview

Random fixes waste time and create new bugs. Quick patches mask underlying issues.

**Core principle:** ALWAYS find root cause before attempting fixes. Symptom fixes are failure.

**Violating the letter of this process is violating the spirit of debugging.**

## The Iron Law

```
NO FIXES WITHOUT ROOT CAUSE INVESTIGATION FIRST
```

If you haven't completed Phase 1, you cannot propose fixes.

## When to Use

Use for ANY technical issue:
- Test failures
- Bugs in production
- Unexpected behavior
- Performance problems
- Build failures
- Integration issues
- **Agent-loop failures**: agent run failing repeatedly, consuming tokens without progress, looping on the same tools, drifting away from intended task <!-- chimera: from ECC -->

**Use this ESPECIALLY when:**
- Under time pressure (emergencies make guessing tempting)
- "Just one quick fix" seems obvious
- You've already tried multiple fixes
- Previous fix didn't work
- You don't fully understand the issue
- Tool failures look "probably recoverable" with diagnosis <!-- chimera: from ECC -->

**Don't skip when:**
- Issue seems simple (simple bugs have root causes too)
- You're in a hurry (rushing guarantees rework)
- Manager wants it fixed NOW (systematic is faster than thrashing)

## The Four Phases

You MUST complete each phase before proceeding to the next.

### Phase 1: Failure Capture <!-- chimera: from ECC reframing -->

Before trying to recover, record the failure precisely.

#### Read Error Messages Carefully
- Don't skip past errors or warnings
- They often contain the exact solution
- Read stack traces completely
- Note line numbers, file paths, error codes

#### Reproduce Consistently
- Can you trigger it reliably?
- What are the exact steps?
- Does it happen every time?
- If not reproducible → gather more data, don't guess

#### Check Recent Changes
- What changed that could cause this?
- Git diff, recent commits
- New dependencies, config changes
- Environmental differences

#### Capture Template (mandatory for agent-loop failures) <!-- chimera: from ECC -->

```markdown
## Failure Capture
- Session / task:
- Goal in progress:
- Error:
- Last successful step:
- Last failed tool / command:
- Repeated pattern seen:
- Environment assumptions to verify:
- Context-pressure signals (repeated prompts, oversized logs, duplicated plans, runaway notes):
```

#### Gather Evidence in Multi-Component Systems

**WHEN system has multiple components (CI → build → signing, API → service → database):**

**BEFORE proposing fixes, add diagnostic instrumentation:**

```
For EACH component boundary:
  - Log what data enters component
  - Log what data exits component
  - Verify environment/config propagation
  - Check state at each layer

Run once to gather evidence showing WHERE it breaks.
THEN analyze evidence to identify failing component.
THEN investigate that specific component.
```

**Example (multi-layer system):**

```bash
# Layer 1: Workflow
echo "=== Secrets available in workflow: ==="
echo "IDENTITY: ${IDENTITY:+SET}${IDENTITY:-UNSET}"

# Layer 2: Build script
echo "=== Env vars in build script: ==="
env | grep IDENTITY || echo "IDENTITY not in environment"

# Layer 3: Signing script
echo "=== Keychain state: ==="
security list-keychains
security find-identity -v

# Layer 4: Actual signing
codesign --sign "$IDENTITY" --verbose=4 "$APP"
```

**This reveals:** Which layer fails (secrets → workflow ✓, workflow → build ✗)

#### Trace Data Flow

**WHEN error is deep in call stack:**

See `root-cause-tracing.md` for the complete backward tracing technique.

**Quick version:**
- Where does bad value originate?
- What called this with bad value?
- Keep tracing up until you find the source
- Fix at source, not at symptom

### Phase 2: Pattern Analysis (Root-Cause Diagnosis)

**Find the pattern before fixing.**

#### Match against known patterns <!-- chimera: from ECC -->

| Pattern | Likely Cause | Check |
|---|---|---|
| Maximum tool calls / repeated same command | loop or no-exit observer path | inspect last N tool calls for repetition |
| Context overflow / degraded reasoning | unbounded notes, repeated plans, oversized logs | inspect recent context for duplication and low-signal bulk |
| `ECONNREFUSED` / timeout | service unavailable or wrong port | verify service health, URL, and port assumptions |
| `429` / quota exhaustion | retry storm or missing backoff | count repeated calls and inspect retry spacing |
| File missing after write / stale diff | race, wrong cwd, or branch drift | re-check path, cwd, git status, and actual file existence |
| Tests still failing after "fix" | wrong hypothesis | isolate the exact failing test and re-derive the bug |

#### Find Working Examples
- Locate similar working code in same codebase
- What works that's similar to what's broken?

#### Compare Against References
- If implementing pattern, read reference implementation COMPLETELY
- Don't skim — read every line
- Understand the pattern fully before applying

#### Identify Differences
- What's different between working and broken?
- List every difference, however small
- Don't assume "that can't matter"

#### Understand Dependencies
- What other components does this need?
- What settings, config, environment?
- What assumptions does it make?

#### Diagnosis questions <!-- chimera: from ECC -->
- Is this a logic failure, state failure, environment failure, or policy failure?
- Did the agent lose the real objective and start optimizing the wrong subtask?
- Is the failure deterministic or transient?
- What is the smallest reversible action that would validate the diagnosis?

### Phase 3: Hypothesis and Testing

**Scientific method.**

1. **Form Single Hypothesis**
   - State clearly: "I think X is the root cause because Y"
   - Write it down
   - Be specific, not vague

2. **Test Minimally**
   - Make the SMALLEST possible change to test hypothesis
   - One variable at a time
   - Don't fix multiple things at once

3. **Verify Before Continuing**
   - Did it work? Yes → Phase 4
   - Didn't work? Form NEW hypothesis
   - DON'T add more fixes on top

4. **When You Don't Know**
   - Say "I don't understand X"
   - Don't pretend to know
   - Ask for help
   - Research more

### Phase 4: Implementation (Contained Recovery + Test) <!-- chimera: from ECC reframing -->

**Fix the root cause, not the symptom.**

#### Safe recovery actions <!-- chimera: from ECC -->
- Stop repeated retries and restate the hypothesis
- Trim low-signal context and keep only the active goal, blockers, and evidence
- Re-check the actual filesystem / branch / process state
- Narrow the task to one failing command, one file, or one test
- Switch from speculative reasoning to direct observation
- Escalate to a human when the failure is high-risk or externally blocked

Do not claim unsupported auto-healing actions like "reset agent state" or "update harness config" unless you are actually doing them through real tools in the current environment.

#### Standard fix loop

1. **Create Failing Test Case**
   - Simplest possible reproduction
   - Automated test if possible
   - One-off test script if no framework
   - MUST have before fixing
   - Use `superpowers:test-driven-development` (or `tdd-chimera` if installed) for proper failing tests

2. **Implement Single Fix**
   - Address the root cause identified
   - ONE change at a time
   - No "while I'm here" improvements
   - No bundled refactoring

3. **Verify Fix**
   - Test passes now?
   - No other tests broken?
   - Issue actually resolved?

4. **If Fix Doesn't Work**
   - STOP
   - Count: How many fixes have you tried?
   - If < 3: Return to Phase 1, re-analyze with new information
   - **If ≥ 3: STOP and question the architecture**
   - DON'T attempt Fix #4 without architectural discussion

5. **If 3+ Fixes Failed: Question Architecture**

   **Pattern indicating architectural problem:**
   - Each fix reveals new shared state/coupling/problem in different place
   - Fixes require "massive refactoring" to implement
   - Each fix creates new symptoms elsewhere

   **STOP and question fundamentals:**
   - Is this pattern fundamentally sound?
   - Are we "sticking with it through sheer inertia"?
   - Should we refactor architecture vs. continue fixing symptoms?

   **Discuss with your human partner before attempting more fixes.**

   This is NOT a failed hypothesis — this is a wrong architecture.

#### Recovery Action Checklist (mandatory for agent-loop failures) <!-- chimera: from ECC -->

```markdown
## Recovery Action
- Diagnosis chosen:
- Smallest action taken:
- Why this is safe:
- What evidence would prove the fix worked:
```

### Phase 5: Introspection Report (mandatory for agent-loop failures) <!-- chimera: from ECC -->

End with a report that makes the recovery legible to the next agent or human.

```markdown
## Agent Self-Debug Report
- Session / task:
- Failure:
- Root cause:
- Recovery action:
- Result: success | partial | blocked
- Token / time burn risk:
- Follow-up needed:
- Preventive change to encode later:
```

For human-code bugs (not agent failures), Phase 5 is optional but recommended for incidents that cost >1 hour.

## Red Flags — STOP and Follow Process

If you catch yourself thinking:
- "Quick fix for now, investigate later"
- "Just try changing X and see if it works"
- "Add multiple changes, run tests"
- "Skip the test, I'll manually verify"
- "It's probably X, let me fix that"
- "I don't fully understand but this might work"
- "Pattern says X but I'll adapt it differently"
- "Here are the main problems: [lists fixes without investigation]"
- Proposing solutions before tracing data flow
- **"One more fix attempt" (when already tried 2+)**
- **Each fix reveals new problem in different place**
- "Let me retry the same tool call" (after 2+ retries) <!-- chimera: from ECC -->
- "I'll just reset the agent / clear context" without diagnosis <!-- chimera: from ECC -->

**ALL of these mean: STOP. Return to Phase 1.**

**If 3+ fixes failed:** Question the architecture (see Phase 4.5).

## Your human partner's Signals You're Doing It Wrong

**Watch for these redirections:**
- "Is that not happening?" — You assumed without verifying
- "Will it show us...?" — You should have added evidence gathering
- "Stop guessing" — You're proposing fixes without understanding
- "Ultrathink this" — Question fundamentals, not just symptoms
- "We're stuck?" (frustrated) — Your approach isn't working

**When you see these:** STOP. Return to Phase 1.

## Common Rationalizations

| Excuse | Reality |
|---|---|
| "Issue is simple, don't need process" | Simple issues have root causes too. Process is fast for simple bugs. |
| "Emergency, no time for process" | Systematic debugging is FASTER than guess-and-check thrashing. |
| "Just try this first, then investigate" | First fix sets the pattern. Do it right from the start. |
| "I'll write test after confirming fix works" | Untested fixes don't stick. Test first proves it. |
| "Multiple fixes at once saves time" | Can't isolate what worked. Causes new bugs. |
| "Reference too long, I'll adapt the pattern" | Partial understanding guarantees bugs. Read it completely. |
| "I see the problem, let me fix it" | Seeing symptoms ≠ understanding root cause. |
| "One more fix attempt" (after 2+ failures) | 3+ failures = architectural problem. Question pattern, don't fix again. |
| "Just retry, it might work this time" <!-- chimera: from ECC --> | Retries without diagnosis = retry storm. Stop, capture state, diagnose. |

## Quick Reference

| Phase | Key Activities | Success Criteria |
|---|---|---|
| **1. Capture** | Read errors, reproduce, check changes, gather evidence, fill capture template | Have facts not assumptions |
| **2. Diagnose** | Match against pattern table, find working examples, identify differences | Identify likely root cause |
| **3. Hypothesis** | Form theory, test minimally | Confirmed or new hypothesis |
| **4. Recovery** | Create test, fix root cause, verify | Bug resolved, tests pass |
| **5. Report** (agent failures) | Self-debug report | Next agent/human can pick up |

## When Process Reveals "No Root Cause"

If systematic investigation reveals issue is truly environmental, timing-dependent, or external:
1. You've completed the process
2. Document what you investigated
3. Implement appropriate handling (retry, timeout, error message)
4. Add monitoring/logging for future investigation

**But:** 95% of "no root cause" cases are incomplete investigation.

## Supporting Techniques

These techniques are part of systematic debugging and available alongside this skill:

- **`root-cause-tracing.md`** — Trace bugs backward through call stack to find original trigger (in superpowers/skills/systematic-debugging/)
- **`defense-in-depth.md`** — Add validation at multiple layers after finding root cause
- **`condition-based-waiting.md`** — Replace arbitrary timeouts with condition polling

**Related skills:**
- **superpowers:test-driven-development** (or `tdd-chimera`) — For creating failing test case (Phase 4, Step 1)
- **superpowers:verification-before-completion** — Verify fix worked before claiming success

## Real-World Impact

From debugging sessions:
- Systematic approach: 15–30 minutes to fix
- Random fixes approach: 2–3 hours of thrashing
- First-time fix rate: 95% vs 40%
- New bugs introduced: Near zero vs common
