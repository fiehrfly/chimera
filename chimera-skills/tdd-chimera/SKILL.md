---
name: tdd-chimera
description: Use when implementing any feature, fixing bugs, refactoring, or making behavior changes - before writing implementation code. Enforces strict test-driven development (RED-GREEN-REFACTOR) with the iron law NO PRODUCTION CODE WITHOUT A FAILING TEST FIRST, plus explicit 80%+ coverage targets across unit/integration/E2E tests, Playwright as the default E2E driver, and git checkpoint commits validating each TDD stage. Triggers on "write a test", "TDD", "test-driven", "add tests for", "build feature X", "fix bug Y", "refactor Z", "add API endpoint", "create component", "add coverage". Chimera of superpowers:test-driven-development (base) + ECC:tdd-workflow.
---

# Test-Driven Development — chimera

Chimera output. Base = `superpowers:test-driven-development`. Layered in additions from `ECC:tdd-workflow`. See `chimera-meta.md` for audit trail.

## Overview

Write the test first. Watch it fail. Write minimal code to pass.

**Core principle:** If you didn't watch the test fail, you don't know if it tests the right thing.

**Violating the letter of the rules is violating the spirit of the rules.**

## When to Use

**Always:**
- New features
- Bug fixes
- Refactoring
- Behavior changes
- API endpoints <!-- chimera: from ECC -->
- New components <!-- chimera: from ECC -->

**Exceptions (ask your human partner):**
- Throwaway prototypes
- Generated code
- Configuration files

Thinking "skip TDD just this once"? Stop. That's rationalization.

## The Iron Law

```
NO PRODUCTION CODE WITHOUT A FAILING TEST FIRST
```

Write code before the test? Delete it. Start over.

**No exceptions:**
- Don't keep it as "reference"
- Don't "adapt" it while writing tests
- Don't look at it
- Delete means delete

Implement fresh from tests. Period.

## Coverage Requirements <!-- chimera: from ECC -->

- **Minimum 80% coverage** across unit + integration + E2E tests combined
- All edge cases covered
- Error scenarios tested
- Boundary conditions verified

## Test Types <!-- chimera: from ECC -->

### Unit
- Individual functions and utilities
- Component logic
- Pure functions
- Helpers

### Integration
- API endpoints
- Database operations
- Service interactions
- External API calls

### E2E (Playwright is the default driver)
- Critical user flows end-to-end
- Browser automation
- UI interactions

## Red-Green-Refactor

```
RED → verify fails correctly → GREEN → verify passes → REFACTOR → stay green → next
```

### RED — Write Failing Test

Write one minimal test showing what should happen.

<Good>
```typescript
test('retries failed operations 3 times', async () => {
  let attempts = 0;
  const operation = () => {
    attempts++;
    if (attempts < 3) throw new Error('fail');
    return 'success';
  };
  const result = await retryOperation(operation);
  expect(result).toBe('success');
  expect(attempts).toBe(3);
});
```
Clear name, tests real behavior, one thing.
</Good>

<Bad>
```typescript
test('retry works', async () => {
  const mock = jest.fn()
    .mockRejectedValueOnce(new Error())
    .mockRejectedValueOnce(new Error())
    .mockResolvedValueOnce('success');
  await retryOperation(mock);
  expect(mock).toHaveBeenCalledTimes(3);
});
```
Vague name, tests mock not code.
</Bad>

**Requirements:**
- One behavior
- Clear name
- Real code (no mocks unless unavoidable)

### Verify RED — Watch It Fail

**MANDATORY. Never skip.**

```bash
npm test path/to/test.test.ts
```

Confirm:
- Test fails (not errors)
- Failure message is expected
- Fails because feature missing (not typos)

A test that was only written but not compiled and executed does not count as RED. <!-- chimera: from ECC -->

Two valid RED paths: <!-- chimera: from ECC -->
- **Runtime RED**: test compiles, executes, fails on the intended business-logic bug
- **Compile-time RED**: new test references buggy code that doesn't compile yet; the compile failure IS the intended RED signal

The failure must NOT be caused by unrelated syntax errors, broken test setup, missing dependencies, or unrelated regressions. Do not edit production code until RED state is confirmed.

**Test passes?** You're testing existing behavior. Fix test.
**Test errors (not asserts)?** Fix error, re-run until it fails correctly.

### Git Checkpoint after RED <!-- chimera: from ECC -->

If the repository is under Git:
- Commit with a message describing the stage and the exact evidence captured ("RED: failing test for X, validated runtime/compile-time")
- Verify the commit is reachable from the current `HEAD` on the active branch
- Count only commits on the current active branch for the current task — do not treat unrelated branches as valid checkpoint evidence
- Do not squash or rewrite checkpoint commits until the workflow is complete

### GREEN — Minimal Code

Write simplest code to pass the test.

<Good>
```typescript
async function retryOperation<T>(fn: () => Promise<T>): Promise<T> {
  for (let i = 0; i < 3; i++) {
    try { return await fn(); }
    catch (e) { if (i === 2) throw e; }
  }
  throw new Error('unreachable');
}
```
Just enough to pass.
</Good>

<Bad>
```typescript
async function retryOperation<T>(
  fn: () => Promise<T>,
  options?: { maxRetries?: number; backoff?: 'linear' | 'exponential'; onRetry?: (attempt: number) => void; }
): Promise<T> { /* YAGNI */ }
```
Over-engineered.
</Bad>

Don't add features, refactor other code, or "improve" beyond the test.

### Verify GREEN — Watch It Pass

**MANDATORY.**

```bash
npm test path/to/test.test.ts
```

Confirm:
- Test passes
- Other tests still pass
- Output pristine (no errors, warnings)

**Test fails?** Fix code, not test.
**Other tests fail?** Fix now.

### Git Checkpoint after GREEN <!-- chimera: from ECC -->

- Commit with message "GREEN: minimal fix applied, all tests passing"
- Same reachability/active-branch rules as the RED checkpoint

### REFACTOR — Clean Up

After green only:
- Remove duplication
- Improve names
- Extract helpers

Keep tests green. Don't add behavior.

Optional refactor checkpoint commit if changes are non-trivial. <!-- chimera: from ECC -->

### Repeat

Next failing test for next feature.

## Compact Workflow Variant <!-- chimera: from ECC -->

The preferred compact commit cadence is:
1. One commit for failing test added and RED validated
2. One commit for minimal fix applied and GREEN validated
3. One optional commit for refactor complete

Separate evidence-only commits are not required if the test commit clearly corresponds to RED and the fix commit clearly corresponds to GREEN.

## Good Tests

| Quality | Good | Bad |
|---|---|---|
| **Minimal** | One thing. "and" in name? Split it. | `test('validates email and domain and whitespace')` |
| **Clear** | Name describes behavior | `test('test1')` |
| **Shows intent** | Demonstrates desired API | Obscures what code should do |

## Why Order Matters

**"I'll write tests after to verify it works"** — Tests written after code pass immediately. Passing immediately proves nothing: might test wrong thing, test implementation rather than behavior, miss edge cases. Test-first forces you to see the test fail, proving it actually tests something.

**"I already manually tested all the edge cases"** — Manual is ad-hoc. No record. Can't re-run. Easy to forget under pressure. Automated tests run the same way every time.

**"Deleting X hours of work is wasteful"** — Sunk cost fallacy. The "waste" is keeping code you can't trust.

**"TDD is dogmatic, being pragmatic means adapting"** — TDD IS pragmatic: finds bugs before commit (faster than debugging after), prevents regressions, documents behavior, enables refactoring.

**"Tests after achieve the same goals - it's spirit not ritual"** — No. Tests-after answer "What does this do?" Tests-first answer "What should this do?" Tests-after are biased by your implementation. 30 minutes of tests after ≠ TDD.

## Common Rationalizations

| Excuse | Reality |
|---|---|
| "Too simple to test" | Simple code breaks. Test takes 30 seconds. |
| "I'll test after" | Tests passing immediately prove nothing. |
| "Already manually tested" | Ad-hoc ≠ systematic. No record, can't re-run. |
| "Deleting X hours is wasteful" | Sunk cost fallacy. Keeping unverified code is technical debt. |
| "Keep as reference, write tests first" | You'll adapt it. That's testing after. Delete means delete. |
| "Need to explore first" | Fine. Throw away exploration, start with TDD. |
| "Test hard = design unclear" | Listen to test. Hard to test = hard to use. |
| "TDD will slow me down" | TDD faster than debugging. Pragmatic = test-first. |
| "Manual test faster" | Manual doesn't prove edge cases. You'll re-test every change. |
| "Existing code has no tests" | You're improving it. Add tests for existing code. |
| "Coverage doesn't matter, this is small" <!-- chimera: from ECC --> | If coverage drops below 80%, regressions go uncaught. Set the bar at install. |

## Red Flags — STOP and Start Over

- Code before test
- Test after implementation
- Test passes immediately
- Can't explain why test failed
- Tests added "later"
- Rationalizing "just this once"
- "Already manually tested it"
- "Keep as reference" or "adapt existing code"
- "Already spent X hours, deleting is wasteful"
- "TDD is dogmatic, I'm being pragmatic"
- "This is different because..."
- Skipped Verify RED step <!-- chimera: from ECC -->
- No checkpoint commit between RED and GREEN <!-- chimera: from ECC -->

**All of these mean: Delete code. Start over with TDD.**

## Example: Bug Fix

**Bug:** Empty email accepted.

**RED**
```typescript
test('rejects empty email', async () => {
  const result = await submitForm({ email: '' });
  expect(result.error).toBe('Email required');
});
```

**Verify RED**
```bash
$ npm test
FAIL: expected 'Email required', got undefined
```

**Checkpoint**
```bash
git commit -am "RED: failing test for empty email rejection"
```

**GREEN**
```typescript
function submitForm(data: FormData) {
  if (!data.email?.trim()) return { error: 'Email required' };
  // ...
}
```

**Verify GREEN**
```bash
$ npm test
PASS
```

**Checkpoint**
```bash
git commit -am "GREEN: reject empty email in submitForm"
```

**REFACTOR**
Extract validation for multiple fields if needed. Optional commit.

## Verification Checklist

Before marking work complete:

- [ ] Every new function/method has a test
- [ ] Watched each test fail before implementing
- [ ] Each test failed for expected reason (feature missing, not typo)
- [ ] Wrote minimal code to pass each test
- [ ] All tests pass
- [ ] Output pristine (no errors, warnings)
- [ ] Tests use real code (mocks only if unavoidable)
- [ ] Edge cases and errors covered
- [ ] Coverage ≥ 80% across unit + integration + E2E <!-- chimera: from ECC -->
- [ ] Git checkpoint commit after RED, after GREEN, optional after REFACTOR <!-- chimera: from ECC -->

Can't check all boxes? You skipped TDD. Start over.

## When Stuck

| Problem | Solution |
|---|---|
| Don't know how to test | Write wished-for API. Write assertion first. Ask your human partner. |
| Test too complicated | Design too complicated. Simplify interface. |
| Must mock everything | Code too coupled. Use dependency injection. |
| Test setup huge | Extract helpers. Still complex? Simplify design. |

## Debugging Integration

Bug found? Write failing test reproducing it. Follow TDD cycle. Test proves fix and prevents regression. Never fix bugs without a test.

## Final Rule

```
Production code → test exists and failed first → checkpoint commit
Otherwise → not TDD
```

No exceptions without your human partner's permission.
