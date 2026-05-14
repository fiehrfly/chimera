#!/usr/bin/env bash
# fetch-reputation.sh — Fetch community signal for a candidate plugin/skill repo.
#
# Reads chimera config to decide which sources to query (GitHub always; Reddit + web are opt-in).
# Caches results to ~/.claude/skills/chimera/cache/reputation-<slug>.json with TTL.
#
# Usage:
#   fetch-reputation.sh <owner/repo>                         # respects config toggles
#   fetch-reputation.sh <owner/repo> --skip-reddit --skip-web
#   fetch-reputation.sh <owner/repo> --json                  # machine output
#
# Reads only. Never modifies anything outside the cache dir.

set -eu

REPO="${1:?Usage: fetch-reputation.sh <owner/repo> [--skip-reddit --skip-web --json]}"
shift || true

SKIP_REDDIT=0
SKIP_WEB=0
FORMAT="markdown"
for arg in "$@"; do
  case "$arg" in
    --skip-reddit) SKIP_REDDIT=1 ;;
    --skip-web) SKIP_WEB=1 ;;
    --json) FORMAT="json" ;;
  esac
done

CACHE_DIR="$HOME/.claude/skills/chimera/cache"
mkdir -p "$CACHE_DIR"
SLUG="${REPO//\//-}"
CACHE_FILE="$CACHE_DIR/reputation-$SLUG.json"

CONFIG_SCRIPT="$HOME/.claude/skills/chimera/scripts/read-config.sh"

# Read toggles from config (default ON for github, OFF for others if config missing)
GITHUB_ON=1
REDDIT_ON=0
WEB_ON=0
SUBREDDITS='["ClaudeAI","Anthropic","LocalLLaMA"]'
TTL_MIN=1440

if [ -f "$HOME/.claude/skills/chimera/config.json" ] && [ -x "$CONFIG_SCRIPT" ]; then
  [ "$("$CONFIG_SCRIPT" github_enabled 2>/dev/null)" = "True" ] && GITHUB_ON=1 || true
  [ "$("$CONFIG_SCRIPT" github_enabled 2>/dev/null)" = "False" ] && GITHUB_ON=0
  [ "$("$CONFIG_SCRIPT" reddit_enabled 2>/dev/null)" = "True" ] && REDDIT_ON=1
  [ "$("$CONFIG_SCRIPT" web_enabled 2>/dev/null)" = "True" ] && WEB_ON=1
  SUBREDDITS=$("$CONFIG_SCRIPT" reddit_subreddits 2>/dev/null || echo "$SUBREDDITS")
  TTL_MIN=$("$CONFIG_SCRIPT" reputation_ttl_minutes 2>/dev/null || echo 1440)
fi

# Per-call overrides
[ "$SKIP_REDDIT" = "1" ] && REDDIT_ON=0
[ "$SKIP_WEB" = "1" ] && WEB_ON=0

# Cache check (TTL)
if [ -f "$CACHE_FILE" ]; then
  AGE_SEC=$(( $(date +%s) - $(stat -f %m "$CACHE_FILE" 2>/dev/null || stat -c %Y "$CACHE_FILE") ))
  TTL_SEC=$(( TTL_MIN * 60 ))
  if [ "$AGE_SEC" -lt "$TTL_SEC" ]; then
    if [ "$FORMAT" = "json" ]; then
      cat "$CACHE_FILE"
    else
      python3 -c "
import json
d = json.load(open('$CACHE_FILE'))
print(f'# Reputation: $REPO (cached)')
print()
gh = d.get('github', {})
if gh:
    print(f'GitHub: {gh.get(\"stars\",\"?\")} stars, {gh.get(\"forks\",\"?\")} forks, last push {gh.get(\"pushed_at\",\"?\")[:10]}, {gh.get(\"contributors_count\",\"?\")} contributors')
red = d.get('reddit', {})
if red and red.get('posts'):
    print(f'Reddit: {len(red[\"posts\"])} mentions found across {\", \".join(red.get(\"subreddits\",[]))}')
elif d.get('reddit_enabled') is False:
    print('Reddit: skipped (opt-in)')
print(f'\nCached at: {d[\"fetched_at\"]}')
"
    fi
    exit 0
  fi
fi

# === GitHub fetch ===
GH_DATA="{}"
if [ "$GITHUB_ON" = "1" ]; then
  REPO_JSON=$(curl -sS "https://api.github.com/repos/$REPO" 2>/dev/null || echo "{}")
  CONTRIB_COUNT=$(curl -sS "https://api.github.com/repos/$REPO/contributors?per_page=100" 2>/dev/null | python3 -c "import json,sys; d=json.load(sys.stdin); print(len(d) if isinstance(d,list) else 0)" 2>/dev/null || echo 0)
  GH_DATA=$(python3 -c "
import json
try:
    r = json.loads('''$REPO_JSON''')
except:
    r = {}
out = {
  'stars': r.get('stargazers_count', 0),
  'forks': r.get('forks_count', 0),
  'open_issues': r.get('open_issues_count', 0),
  'pushed_at': r.get('pushed_at', ''),
  'created_at': r.get('created_at', ''),
  'archived': r.get('archived', False),
  'license': (r.get('license') or {}).get('spdx_id'),
  'description': r.get('description', ''),
  'contributors_count': $CONTRIB_COUNT,
}
print(json.dumps(out))
" 2>/dev/null || echo "{}")
fi

# === Reddit fetch ===
RED_DATA='{"enabled": false, "posts": [], "subreddits": []}'
if [ "$REDDIT_ON" = "1" ]; then
  REPO_NAME=$(echo "$REPO" | awk -F/ '{print $2}')
  POSTS_JSON="[]"
  SUBS_LIST=$(python3 -c "import json; print('\n'.join(json.loads('''$SUBREDDITS''')))")
  for sub in $SUBS_LIST; do
    SUB_RES=$(curl -sS -A "chimera-skill-curator/0.2" "https://www.reddit.com/r/$sub/search.json?q=$REPO_NAME&restrict_sr=1&limit=5" 2>/dev/null || echo "{}")
    POSTS_JSON=$(python3 -c "
import json
try:
    acc = json.loads('''$POSTS_JSON''')
    new = json.loads('''$SUB_RES''').get('data',{}).get('children',[])
    for c in new:
        d = c.get('data',{})
        acc.append({'subreddit':'$sub','title':d.get('title',''),'score':d.get('score',0),'url':'https://reddit.com'+d.get('permalink',''),'created_utc':d.get('created_utc',0)})
    print(json.dumps(acc))
except Exception:
    print('$POSTS_JSON')
" 2>/dev/null || echo "$POSTS_JSON")
  done
  RED_DATA=$(python3 -c "
import json
print(json.dumps({'enabled': True, 'posts': json.loads('''$POSTS_JSON'''), 'subreddits': json.loads('''$SUBREDDITS''')}))
")
fi

# === Web placeholder ===
# Web search requires the WebSearch tool from the host agent; from a shell script we can only note the toggle.
WEB_DATA=$(python3 -c "
import json
print(json.dumps({'enabled': $([ \"$WEB_ON\" = \"1\" ] && echo True || echo False), 'note': 'Web search requires the host agent to call WebSearch with the candidate name; this script only signals the toggle state.'}))
")

# === Combine + cache ===
RESULT=$(python3 -c "
import json
out = {
  'repo': '$REPO',
  'fetched_at': '$(date -u +%Y-%m-%dT%H:%M:%SZ)',
  'github_enabled': $([ \"$GITHUB_ON\" = \"1\" ] && echo True || echo False),
  'reddit_enabled': $([ \"$REDDIT_ON\" = \"1\" ] && echo True || echo False),
  'web_enabled': $([ \"$WEB_ON\" = \"1\" ] && echo True || echo False),
  'github': json.loads('''$GH_DATA'''),
  'reddit': json.loads('''$RED_DATA'''),
  'web': json.loads('''$WEB_DATA''')
}
print(json.dumps(out, indent=2))
")

echo "$RESULT" > "$CACHE_FILE"

if [ "$FORMAT" = "json" ]; then
  echo "$RESULT"
else
  python3 -c "
import json
d = json.loads('''$RESULT''')
print(f'# Reputation: $REPO')
print()
if d['github_enabled']:
    g = d.get('github', {})
    if g:
        archived = ' (ARCHIVED)' if g.get('archived') else ''
        print(f'GitHub{archived}: {g.get(\"stars\",\"?\")} stars, {g.get(\"forks\",\"?\")} forks, {g.get(\"contributors_count\",\"?\")} contributors')
        print(f'  Last push: {g.get(\"pushed_at\",\"\")[:10]}')
        print(f'  Created: {g.get(\"created_at\",\"\")[:10]}')
        print(f'  Open issues: {g.get(\"open_issues\",\"?\")}')
        print(f'  License: {g.get(\"license\") or \"unspecified\"}')
        if g.get('description'): print(f'  Description: {g[\"description\"]}')
else:
    print('GitHub: disabled (run /chimera-config github=on to enable)')
print()
if d['reddit_enabled']:
    r = d.get('reddit', {})
    posts = r.get('posts', [])
    print(f'Reddit: {len(posts)} posts found across {\", \".join(r.get(\"subreddits\",[]))}')
    for p in posts[:5]:
        print(f'  [r/{p[\"subreddit\"]}] {p[\"title\"][:80]} (score: {p[\"score\"]})')
else:
    print('Reddit: disabled (opt-in via /chimera-config reddit=on)')
print()
if not d['web_enabled']:
    print('Web search: disabled (opt-in via /chimera-config web=on)')
print()
print(f'Cached to: $CACHE_FILE (TTL $TTL_MIN min)')
"
fi
