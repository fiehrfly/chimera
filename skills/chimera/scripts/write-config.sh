#!/usr/bin/env bash
# write-config.sh — Update a single chimera config value atomically.
#
# Usage:
#   write-config.sh github=on                       # accepts on/off, true/false, yes/no
#   write-config.sh reddit=off
#   write-config.sh web=true
#   write-config.sh project_context=off
#   write-config.sh wizard_completed=true
#   write-config.sh reddit_subs=ClaudeAI,LocalLLaMA # comma-separated → array
#   write-config.sh reset                           # restore defaults from template
#
# Atomic: writes to a temp file then renames.
# Validates JSON before swapping.

set -eu

CONFIG="${CHIMERA_CONFIG:-$HOME/.claude/skills/chimera/config.json}"
TEMPLATE="$HOME/.claude/skills/chimera/scripts/config.default.json"

normalize_bool() {
  case "$1" in
    on|true|yes|1) echo "true" ;;
    off|false|no|0) echo "false" ;;
    *) echo "INVALID" ;;
  esac
}

if [ "${1:-}" = "reset" ]; then
  # Reset to defaults — uses an inline default if template not present
  python3 -c "
import json
d = {
  'version': '0.2.0',
  'external_sources': {
    'github_enabled': True,
    'reddit_enabled': False,
    'reddit_subreddits': ['ClaudeAI', 'Anthropic', 'LocalLLaMA'],
    'web_enabled': False
  },
  'project_context': {
    'enabled': True,
    'scope': 'auto-on-each-review',
    'scan_paths': ['CLAUDE.md','AGENTS.md','GEMINI.md','.cursorrules','package.json','pyproject.toml','Cargo.toml','go.mod','pubspec.yaml','Gemfile','Dockerfile']
  },
  'triggers': {
    'trigger_on_plugin_install': True,
    'trigger_on_skill_install': True,
    'trigger_on_clones': True,
    'ambiguous_clone_behavior': 'ask'
  },
  'cache': {'reputation_ttl_minutes': 1440, 'project_context_ttl_minutes': 60},
  'wizard_completed': False
}
print(json.dumps(d, indent=2))
" > "$CONFIG.tmp" && mv "$CONFIG.tmp" "$CONFIG"
  echo "OK: config reset to defaults at $CONFIG"
  exit 0
fi

ARG="${1:?Usage: write-config.sh KEY=VALUE  (or reset)}"

KEY="${ARG%%=*}"
VALUE="${ARG#*=}"

if [ "$KEY" = "$ARG" ]; then
  echo "ERROR: missing '=' in argument. Use KEY=VALUE." >&2
  exit 2
fi

# Make sure config exists; create with defaults if not
if [ ! -f "$CONFIG" ]; then
  "$0" reset
fi

# Map convenience keys to dotted paths
case "$KEY" in
  github)        DOTTED="external_sources.github_enabled";  TYPE=bool ;;
  reddit)        DOTTED="external_sources.reddit_enabled";  TYPE=bool ;;
  web)           DOTTED="external_sources.web_enabled";     TYPE=bool ;;
  project_context|context) DOTTED="project_context.enabled"; TYPE=bool ;;
  reddit_subs|reddit_subreddits) DOTTED="external_sources.reddit_subreddits"; TYPE=array ;;
  wizard_completed) DOTTED="wizard_completed";              TYPE=bool ;;
  trigger_on_clones)            DOTTED="triggers.trigger_on_clones";            TYPE=bool ;;
  trigger_on_plugin_install)    DOTTED="triggers.trigger_on_plugin_install";    TYPE=bool ;;
  trigger_on_skill_install)     DOTTED="triggers.trigger_on_skill_install";     TYPE=bool ;;
  ambiguous_clone_behavior)     DOTTED="triggers.ambiguous_clone_behavior";     TYPE=auto ;;
  *)             DOTTED="$KEY";                              TYPE=auto ;;
esac

# Convert value
case "$TYPE" in
  bool)
    NORM=$(normalize_bool "$VALUE")
    [ "$NORM" = "INVALID" ] && { echo "ERROR: invalid bool '$VALUE'. Use on/off." >&2; exit 3; }
    JSONVAL="$NORM"
    ;;
  array)
    # comma-separated → JSON array
    JSONVAL=$(python3 -c "import json,sys; print(json.dumps([s.strip() for s in '$VALUE'.split(',') if s.strip()]))")
    ;;
  auto)
    # Try to parse as JSON; fall back to string
    JSONVAL=$(python3 -c "
import json,sys
try: print(json.dumps(json.loads('$VALUE')))
except: print(json.dumps('$VALUE'))
")
    ;;
esac

# Atomic update
python3 -c "
import json, sys
d = json.load(open('$CONFIG'))
keys = '$DOTTED'.split('.')
ref = d
for k in keys[:-1]:
    ref = ref.setdefault(k, {})
ref[keys[-1]] = json.loads('$JSONVAL')
with open('$CONFIG.tmp', 'w') as f:
    json.dump(d, f, indent=2)
" && mv "$CONFIG.tmp" "$CONFIG"

echo "OK: $DOTTED = $JSONVAL"
