#!/usr/bin/env bash
# pre-install-hook.sh — UserPromptSubmit hook that intercepts plugin install attempts.
#
# Triggered by Claude Code when the user submits a prompt containing patterns like:
#   /plugin install <name>
#   /plugin marketplace add <url>
#   "install <plugin-name>"
#
# Reads the user prompt from stdin (JSON), checks for install patterns,
# and emits a system reminder routing the request through chimera review.
#
# Hook contract: emit JSON to stdout with `additionalContext` field on a match.

set -euo pipefail

# Read incoming hook payload
PAYLOAD="$(cat)"

# Extract the user's prompt text
PROMPT=$(echo "$PAYLOAD" | python3 -c "
import json, sys
try:
    d = json.load(sys.stdin)
    print(d.get('prompt', '') or d.get('message', ''))
except Exception:
    print('')
")

# Patterns that indicate any operation that introduces skills/plugin code into the user's env.
# Universal trigger; chimera SKILL.md decides what to do based on URL/path signals.
PATTERNS='(\/plugin (install|marketplace add)|^install +[a-zA-Z0-9_/.@-]+|^add +(plugin|skill|marketplace)|should I install|is .+ worth installing|git +clone +|gh +repo +(clone|fork) +|install +this +skill|drop +.+ +in +(~/)?\.claude/skills|cp +.+ +(~/)?\.claude/skills|mv +.+ +(~/)?\.claude/skills|ln +-s +.+ +(~/)?\.claude/skills|clone +this +(repo|repository)|fork +this +(repo|repository)|let me grab a copy|save .+ to my skills|github\.com/.+/(archive|tarball|zipball)/)'

if echo "$PROMPT" | grep -iqE "$PATTERNS"; then
  cat <<'EOF'
{
  "additionalContext": "<system-reminder>\nCHIMERA HOOK FIRED: The user's message contains an install request. Before doing ANY install operation, you MUST invoke the `chimera` skill via the Skill tool. Run `/chimera-review <plugin-name>` first to evaluate REJECT/CHIMERA-MERGE/FULLY-INTEGRATE per skill. Never install wholesale. Confirm with the user via AskUserQuestion before applying decisions. This is enforced by the chimera audit-first rule documented in ~/.claude/CLAUDE.md.\n</system-reminder>"
}
EOF
else
  # No-op: emit empty object so hook doesn't disturb the prompt
  echo '{}'
fi
