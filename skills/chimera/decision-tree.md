# Chimera decision tree (full algorithm)

Reference document expanded from `SKILL.md`. The skill itself is the entry point; this file is loaded when more detail is needed.

## The three-axis score

Each candidate skill gets three scores:

### USEFULNESS (1–5)
Does this solve a recurring problem the user actually has?

| Score | Meaning | Example |
|---|---|---|
| 1 | Solves a problem the user does not have at all | "Cisco IOS networking patterns" for a non-network engineer |
| 2 | Solves an extremely rare problem | "COBOL refactoring" for a JS developer |
| 3 | Useful occasionally | "Django patterns" for a user who writes Python sometimes |
| 4 | Useful most weeks | "TDD workflow" for an active developer |
| 5 | Used multiple times per week | "brainstorming" for someone planning features daily |

Anchor in **observable user behavior**: what's in their session history, what plugins they already chose, what they say they do. When in doubt, ask via AskUserQuestion: "Do you regularly do X?"

### OVERLAP (0–1)
Semantic similarity with the closest installed skill.

| Range | Meaning |
|---|---|
| 0.0–0.2 | No meaningful overlap |
| 0.2–0.4 | Tangentially related (same domain, different specific job) |
| 0.4–0.6 | Strong functional overlap, different framings |
| 0.6–0.8 | Mostly the same job, different wording |
| 0.8–1.0 | Same job; one is just a copy or reskin |

Compute by comparing: trigger keywords in the description, top 3 workflow steps, named outputs, edge cases handled. A simple proxy: count shared meaningful nouns/verbs in descriptions; weight known-domain words more heavily.

### ROBUSTNESS (1–5)
Quality of the SKILL.md itself.

| +1 each for | |
|---|---|
| Has a structured decision tree (not just prose) | |
| Has a red-flag / "STOP if you think X" table | |
| Has ≥2 worked examples | |
| Has explicit trigger keyword list | |
| Has clean, parseable frontmatter (`name`, `description` both present and well-formed) | |

Score = sum of those (capped at 5). A SKILL.md that's 100 lines of prose with no examples and no decision tree is a 1; the kind of skill superpowers ships is a 4 or 5.

## The decision rules (full)

```
INPUT: candidate (a single skill from a candidate plugin)

# Hard rejects (stop early)
IF usefulness == 1 OR usefulness == 2:
  RETURN REJECT(reason="solves a problem you don't have")

IF candidate.description.is_vague:           # CSO failure
  RETURN REJECT(reason="trigger description too vague — won't fire reliably")

IF robustness <= 2 AND no installed counterpart with overlap > 0.4:
  RETURN REJECT(reason="quality bar too low and adds nothing unique")

# Overlap-based decision
closest = find_closest_installed(candidate)
overlap = similarity(candidate, closest)

IF overlap >= 0.85:
  # Effectively a duplicate
  IF robustness(candidate) > robustness(closest):
    RETURN CHIMERA(base=candidate, other=closest, mode="replace")
  ELSE:
    RETURN REJECT(reason="duplicate of <closest>, weaker")

IF overlap >= 0.4:
  # Real merge candidate
  IF robustness(candidate) > robustness(closest):
    RETURN CHIMERA(base=candidate, other=closest)
  ELSE:
    RETURN CHIMERA(base=closest, other=candidate)

# Distinct enough
IF usefulness >= 3 AND robustness >= 3:
  RETURN FULLY_INTEGRATE
ELSE:
  RETURN REJECT(reason="distinct but doesn't clear the value bar")
```

## Picking the chimera base

Tie-breakers when both skills have similar robustness scores:

1. **Higher robustness** wins (compare the +1 checklist count)
2. **More installed users** wins (proxy: marketplace stars, plugin install count) — better-tested
3. **Cleaner trigger description** wins (front-loaded keywords, explicit triggers, fewer "etc." escape hatches)
4. **Already in user's preferred plugin** wins (e.g. if user has Superpowers, prefer Superpowers as base for the same-area skill)
5. **Newer last-updated** wins, but only as a final tiebreaker — recent ≠ better

## Chimera construction protocol

1. **Take base SKILL.md verbatim as the skeleton.** Do not paraphrase or "improve" it.
2. **Identify additive material from `other`** — list the specific lines/sections that base lacks. Be ruthless about what is actually new vs. just-worded-differently.
3. **Insert additive material at the right slot** in base's structure. Don't tack it onto the end. If it's an example, put it with the other examples. If it's a decision rule, insert it in the decision tree at the right precedence level.
4. **Mark insertions** with an HTML comment for traceability: `<!-- chimera: from <other> -->`. These don't render but help future maintainers.
5. **Update the description frontmatter** to merge trigger keywords from both. Re-sort by specificity.
6. **Write `chimera-meta.md`** alongside SKILL.md. Required fields:
   - `Base:` source path + reason chosen
   - `Layered in from:` source path + bullet list of additions
   - `Date built:`
   - `Source audit:` link to the audit report in `~/.claude/skills/chimera/examples/`
   - `Trigger description rationale:` why these specific keywords

## When to defer (not decide)

If a candidate skill might overlap with two installed skills (not just one), and the overlap with each is in the 0.3–0.5 grey zone, defer rather than force a binary chimera. Mark in the audit report as "deferred — needs cross-check vs. <skill-A> and <skill-B>". Better to leave one out than build a confusing 3-way merge.

## When to RE-CHIMERA an existing chimera

If a new candidate skill matches an existing chimera output: re-run the algorithm with the chimera as the installed side. The resulting chimera-meta.md should chain — `Base: existing chimera, Layered in from: new candidate`.
