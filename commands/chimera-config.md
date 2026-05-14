---
description: View or update chimera configuration — toggle external sources (GitHub/Reddit/web), project context scan, trigger surface. First-run setup wizard if config missing.
---

Invoke the `chimera` skill in config mode with arguments: $ARGUMENTS

Behavior depends on the argument:

## No arguments — show current config in plain English
1. Read `~/.claude/skills/chimera/config.json` via `read-config.sh`
2. Print a clean summary like:

```
Chimera v0.2.0 settings:

External sources
  GitHub:        ON   (plugin stars, forks, last-push)
  Reddit:        OFF  (opt-in; would search r/ClaudeAI, r/Anthropic, r/LocalLLaMA)
  Web search:    OFF  (opt-in)

Project context
  Auto-scan:     ON   (cwd, every review)

Trigger surface
  /plugin install: intercepted
  Skill installs:  intercepted
  git clone:       intercepted (with smart suppression for non-Claude repos)
  Ambiguous clones: ask the user

Cache
  Reputation TTL:       24 hours
  Project context TTL:  60 minutes

To change: /chimera-config <key>=<value>
Examples:  /chimera-config reddit=on   /chimera-config trigger_on_clones=off
Re-run setup: /chimera-config setup
```

If `config.json` is missing OR `wizard_completed` is false, run the setup wizard instead (next section).

## `setup` — first-run wizard

Use AskUserQuestion to ask 4 questions:
1. "Allow chimera to check **GitHub** for plugin stars/forks/recency? (Recommended on — public data, no auth needed)"
2. "Allow chimera to check **Reddit** for plugin discussions? (Off by default — pulls a few public posts via Reddit search API, no auth required)"
3. "Allow chimera to do general **web searches** for plugin reviews? (Off by default — uses your existing web tools)"
4. "Should chimera intercept **`git clone` and `gh repo clone`** too, or only `/plugin install`? (Recommended: intercept clones with smart suppression for unrelated repos like the linux kernel)"

For each, write the toggle via `write-config.sh`. After all 4, set `wizard_completed=true`. Confirm in plain English: "Chimera setup complete. You can change any of these later with `/chimera-config <key>=<value>` or just by saying 'turn off X' / 'enable Y'."

## `<key>=<value>` — toggle a single setting

Pass the argument directly to `~/.claude/skills/chimera/scripts/write-config.sh`. Confirm the change in plain English (not raw JSON output).

Accepted keys: `github`, `reddit`, `web`, `project_context`, `trigger_on_clones`, `trigger_on_plugin_install`, `trigger_on_skill_install`, `ambiguous_clone_behavior`, `reddit_subs`, `wizard_completed`.

Accepted values for booleans: `on`/`off`, `true`/`false`, `yes`/`no`. Arrays accept comma-separated.

## Natural-language form

This skill ALSO fires when the user says things like:
- "turn off Reddit search" → write `reddit=off`
- "let chimera check the web" → write `web=on`
- "stop scanning my project" → write `project_context=off`
- "what are my chimera settings" → show config (same as no-arg)
- "set up chimera again" → re-run wizard

Translate the natural language to a write-config call, run it, confirm in plain English.

## Safety rules

- Never silently re-run the wizard if it's already been completed unless the user explicitly asks
- Never enable Reddit or web search without an explicit opt-in (either via wizard or natural language)
- Always confirm the change in plain English before exiting
- For arrays (like `reddit_subs`), show the new list back to the user
