#!/usr/bin/env bash
# fetch-project-context.sh — Scan a directory for AI-config files and tech-stack signals.
#
# Borrows the file-pattern detection algorithm from ce-repo-research-analyst Phase 0
# (see ~/.claude/plugins/cache/compound-engineering-plugin/.../agents/ce-repo-research-analyst.agent.md).
#
# Usage:
#   fetch-project-context.sh           # scan cwd
#   fetch-project-context.sh /path     # scan specific path
#   fetch-project-context.sh --json    # machine output
#
# Output (default markdown): primary language + frameworks + monorepo y/n + AI-config files present.
# Cached to ~/.claude/skills/chimera/cache/project-context-<sha>.json with TTL.
#
# Reads only. Never modifies.

set -eu

SCAN_PATH="${1:-$(pwd)}"
FORMAT="markdown"
case "${1:-}" in --json) FORMAT="json"; SCAN_PATH="$(pwd)" ;; esac

CACHE_DIR="$HOME/.claude/skills/chimera/cache"
mkdir -p "$CACHE_DIR"

# Cache key: hash of the scan path
PATH_HASH=$(printf '%s' "$SCAN_PATH" | shasum | awk '{print substr($1,1,12)}')
CACHE_FILE="$CACHE_DIR/project-context-$PATH_HASH.json"

# TTL check (60 minutes default)
TTL_MIN=60
if [ -f "$HOME/.claude/skills/chimera/config.json" ]; then
  TTL_MIN=$("$HOME/.claude/skills/chimera/scripts/read-config.sh" project_context_ttl_minutes 2>/dev/null || echo 60)
fi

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
print('# Project context (cached)')
print(f'\nPath: {d[\"path\"]}')
print(f'Primary language: {d[\"primary_language\"]}')
print(f'Frameworks: {\", \".join(d[\"frameworks\"]) or \"(none detected)\"}')
print(f'Monorepo: {d[\"monorepo\"]}')
print(f'AI config files: {\", \".join(d[\"ai_config_files\"]) or \"(none)\"}')
print(f'\nCached at: {d[\"scanned_at\"]}')
"
    fi
    exit 0
  fi
fi

# === Detection logic (referenced from ce-repo-research-analyst Phase 0) ===
detect() {
  local lang="unknown" frameworks="" monorepo="False" ai_files=""

  cd "$SCAN_PATH" 2>/dev/null || { echo "Cannot cd to $SCAN_PATH" >&2; exit 1; }

  # AI config files
  for f in CLAUDE.md AGENTS.md GEMINI.md .cursorrules .codex/config.toml; do
    [ -e "$f" ] && ai_files="$ai_files $f"
  done

  # Claude plugin signals (this IS a Claude Code plugin repo)
  [ -d .claude-plugin ] && ai_files="$ai_files .claude-plugin/"
  [ -d skills ] && find skills -maxdepth 3 -name SKILL.md 2>/dev/null | head -1 | grep -q . && ai_files="$ai_files skills/"

  # Primary language detection (manifest-based)
  if [ -f package.json ]; then
    lang="JavaScript/TypeScript"
    grep -q '"typescript"' package.json 2>/dev/null && lang="TypeScript"
    grep -qE '"(react|next)"' package.json 2>/dev/null && frameworks="$frameworks React"
    grep -q '"vue"' package.json 2>/dev/null && frameworks="$frameworks Vue"
    grep -q '"svelte"' package.json 2>/dev/null && frameworks="$frameworks Svelte"
    grep -q '"express"' package.json 2>/dev/null && frameworks="$frameworks Express"
    grep -q '"fastify"' package.json 2>/dev/null && frameworks="$frameworks Fastify"
  elif [ -f pyproject.toml ] || [ -f requirements.txt ] || [ -f setup.py ]; then
    lang="Python"
    grep -qE "(django|Django)" pyproject.toml requirements.txt 2>/dev/null && frameworks="$frameworks Django"
    grep -qE "(fastapi|FastAPI)" pyproject.toml requirements.txt 2>/dev/null && frameworks="$frameworks FastAPI"
    grep -qE "(flask|Flask)" pyproject.toml requirements.txt 2>/dev/null && frameworks="$frameworks Flask"
    grep -qE "(torch|tensorflow|jax)" pyproject.toml requirements.txt 2>/dev/null && frameworks="$frameworks ML"
  elif [ -f Cargo.toml ]; then
    lang="Rust"
    grep -qE "(actix|axum|rocket|warp)" Cargo.toml 2>/dev/null && frameworks="$frameworks web-framework"
  elif [ -f go.mod ]; then
    lang="Go"
    grep -qE "(gin-gonic|echo|fiber)" go.mod 2>/dev/null && frameworks="$frameworks web-framework"
  elif [ -f Gemfile ]; then
    lang="Ruby"
    grep -qE "(rails|sinatra)" Gemfile 2>/dev/null && frameworks="$frameworks Rails"
  elif [ -f pubspec.yaml ]; then
    lang="Dart/Flutter"
    grep -q "flutter:" pubspec.yaml 2>/dev/null && frameworks="$frameworks Flutter"
  elif [ -f composer.json ]; then
    lang="PHP"
  elif [ -f pom.xml ] || [ -f build.gradle ] || [ -f build.gradle.kts ]; then
    lang="Java/Kotlin"
  elif find . -maxdepth 2 -name "*.csproj" 2>/dev/null | head -1 | grep -q .; then
    lang="C#/.NET"
  elif [ -f CMakeLists.txt ] || find . -maxdepth 2 -name "*.cpp" 2>/dev/null | head -1 | grep -q .; then
    lang="C/C++"
  fi

  # Monorepo signals
  for f in pnpm-workspace.yaml nx.json lerna.json turbo.json; do
    [ -f "$f" ] && monorepo="True"
  done
  [ -d packages ] && [ -f package.json ] && monorepo="True"

  # Container/infra signals — add to frameworks
  [ -f Dockerfile ] && frameworks="$frameworks Docker"
  [ -f docker-compose.yml ] || [ -f docker-compose.yaml ] && frameworks="$frameworks docker-compose"
  [ -d .github/workflows ] && frameworks="$frameworks GitHub-Actions"

  python3 -c "
import json
d = {
  'path': '$SCAN_PATH',
  'primary_language': '$lang',
  'frameworks': sorted(set('$frameworks'.split())),
  'monorepo': $monorepo,
  'ai_config_files': '$ai_files'.split(),
  'scanned_at': '$(date -u +%Y-%m-%dT%H:%M:%SZ)'
}
print(json.dumps(d, indent=2))
"
}

DATA=$(detect)
echo "$DATA" > "$CACHE_FILE"

if [ "$FORMAT" = "json" ]; then
  echo "$DATA"
else
  python3 -c "
import json
d = json.loads('''$DATA''')
print('# Project context')
print(f'\nPath: {d[\"path\"]}')
print(f'Primary language: {d[\"primary_language\"]}')
print(f'Frameworks: {\", \".join(d[\"frameworks\"]) or \"(none detected)\"}')
print(f'Monorepo: {d[\"monorepo\"]}')
print(f'AI config files: {\", \".join(d[\"ai_config_files\"]) or \"(none)\"}')
print(f'\nScanned at: {d[\"scanned_at\"]}')
print(f'Cached to: $CACHE_FILE')
"
fi
