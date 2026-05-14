#!/usr/bin/env bash
# read-config.sh — Read chimera config values.
#
# Usage:
#   read-config.sh                          # print full config (JSON)
#   read-config.sh github_enabled           # print value of a single dotted key
#   read-config.sh reddit_subreddits        # arrays come back JSON-encoded
#   read-config.sh wizard_completed
#
# Returns 1 if config.json is missing (caller should run setup wizard).
# Reads only — never modifies.

set -eu

CONFIG="${CHIMERA_CONFIG:-$HOME/.claude/skills/chimera/config.json}"

if [ ! -f "$CONFIG" ]; then
  echo "MISSING: $CONFIG" >&2
  exit 1
fi

KEY="${1:-}"

if [ -z "$KEY" ]; then
  cat "$CONFIG"
  exit 0
fi

# Map flat keys to dotted paths in config.json
case "$KEY" in
  github_enabled|reddit_enabled|web_enabled)
    python3 -c "import json,sys; d=json.load(open('$CONFIG')); v=d['external_sources']['$KEY']; print(json.dumps(v) if isinstance(v,(list,dict)) else v)"
    ;;
  reddit_subreddits)
    python3 -c "import json,sys; print(json.dumps(json.load(open('$CONFIG'))['external_sources']['reddit_subreddits']))"
    ;;
  project_context_enabled|project_context.enabled)
    python3 -c "import json,sys; print(json.load(open('$CONFIG'))['project_context']['enabled'])"
    ;;
  scan_paths|project_context.scan_paths)
    python3 -c "import json,sys; print(json.dumps(json.load(open('$CONFIG'))['project_context']['scan_paths']))"
    ;;
  reputation_ttl_minutes|project_context_ttl_minutes)
    python3 -c "import json,sys; print(json.load(open('$CONFIG'))['cache']['$KEY'])"
    ;;
  wizard_completed|version)
    python3 -c "import json,sys; print(json.load(open('$CONFIG'))['$KEY'])"
    ;;
  *)
    # Generic dotted-path read (e.g. cache.reputation_ttl_minutes)
    python3 -c "
import json,sys
d=json.load(open('$CONFIG'))
keys='$KEY'.split('.')
v=d
for k in keys:
    v=v[k]
print(json.dumps(v) if isinstance(v,(list,dict)) else v)
"
    ;;
esac
