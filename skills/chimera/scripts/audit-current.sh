#!/usr/bin/env bash
# audit-current.sh — Walk ~/.claude/plugins/cache/ and ~/.claude/skills/, list every SKILL.md,
# group by capability area, surface duplicates and overlap hotspots.
#
# Usage: audit-current.sh [--json | --markdown]   (default: markdown)
#
# Reads only. Never modifies anything. macOS bash 3.2 compatible.

set -eu

CLAUDE_DIR="${CLAUDE_DIR:-$HOME/.claude}"
PLUGINS_DIR="$CLAUDE_DIR/plugins/cache"
SKILLS_DIR="$CLAUDE_DIR/skills"
FORMAT="${1:-markdown}"

# Collect all SKILL.md paths into a temp file (one per line)
TMPLIST=$(mktemp)
trap 'rm -f "$TMPLIST" "$TMPLIST.plugins" "$TMPLIST.names" "$TMPLIST.areas"' EXIT

find "$PLUGINS_DIR" "$SKILLS_DIR" -type f -name 'SKILL.md' 2>/dev/null | sort > "$TMPLIST"
TOTAL=$(wc -l < "$TMPLIST" | tr -d ' ')

# Helper: derive plugin id from a SKILL.md path
plugin_id() {
  local f="$1"
  local rel="${f#$CLAUDE_DIR/}"
  case "$rel" in
    plugins/cache/*)
      # plugins/cache/<marketplace>/<plugin>/<version>/skills/<name>/SKILL.md
      printf '%s' "$rel" | awk -F/ '{print $4"@"$3}'
      ;;
    *)
      printf 'user-skills'
      ;;
  esac
}

# Helper: derive capability area from skill name
area_of() {
  local n="$1"
  case "$n" in
    *brainstorm*|*ideate*) printf 'brainstorming' ;;
    *plan*) printf 'planning' ;;
    *test*|*tdd*) printf 'testing' ;;
    *debug*) printf 'debugging' ;;
    *review*) printf 'code-review' ;;
    *frontend*|*ui-*|*ui_*|ui|*design*) printf 'frontend-design' ;;
    *skill*|*plugin*|chimera*) printf 'skill-management' ;;
    *docx*|*pptx*|*xlsx*|*pdf*|*doc-co*) printf 'document-creation' ;;
    *git*|*commit*|*worktree*|*branch*) printf 'git-workflow' ;;
    *agent*|*subagent*|*parallel*|*orchest*) printf 'agent-orchestration' ;;
    *) printf 'other' ;;
  esac
}

emit_markdown() {
  echo "# Chimera audit — current skill stack"
  echo
  echo "Date: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "Total SKILL.md files: $TOTAL"
  echo

  # === By plugin ===
  echo "## By plugin"
  echo
  while IFS= read -r f; do
    plugin_id "$f"
    echo
  done < "$TMPLIST" | sort | uniq -c | sort -rn > "$TMPLIST.plugins"
  echo "| Plugin / Source | Skill count |"
  echo "|---|---|"
  awk '{count=$1; $1=""; sub(/^ /,""); print "| "$0" | "count" |"}' "$TMPLIST.plugins"
  echo

  # === Exact-name duplicates ===
  echo "## Exact-name duplicates"
  echo
  echo "Skills appearing under multiple plugin namespaces:"
  echo
  while IFS= read -r f; do
    name=$(basename "$(dirname "$f")")
    echo "$name|$f"
  done < "$TMPLIST" > "$TMPLIST.names"

  awk -F'|' '{print $1}' "$TMPLIST.names" | sort | uniq -c | awk '$1 > 1 {print $2}' | while read -r dup; do
    count=$(awk -F'|' -v n="$dup" '$1 == n' "$TMPLIST.names" | wc -l | tr -d ' ')
    echo "- **$dup** ($count copies)"
    awk -F'|' -v n="$dup" '$1 == n {print "  - "$2}' "$TMPLIST.names"
  done
  echo

  # === Capability areas ===
  echo "## Capability-area groupings"
  echo
  echo "(Heuristic: skill name keywords map to capability areas. Cross-check with descriptions for accuracy.)"
  echo
  while IFS= read -r f; do
    name=$(basename "$(dirname "$f")")
    area_of "$name"
    echo "|$name"
  done < "$TMPLIST" > "$TMPLIST.areas"

  for a in brainstorming planning testing debugging code-review frontend-design skill-management document-creation git-workflow agent-orchestration other; do
    skills=$(grep "^$a|" "$TMPLIST.areas" 2>/dev/null | awk -F'|' '{print $2}' | sort -u | paste -sd, -)
    [ -z "$skills" ] && continue
    count=$(grep -c "^$a|" "$TMPLIST.areas" 2>/dev/null || echo 0)
    echo "- **$a** ($count): $skills"
  done
}

case "$FORMAT" in
  --json|json)
    printf '{"total":%d,"date":"%s","files":[' "$TOTAL" "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    first=1
    while IFS= read -r f; do
      [ $first -eq 0 ] && printf ','
      first=0
      printf '"%s"' "$f"
    done < "$TMPLIST"
    printf ']}\n'
    ;;
  *)
    emit_markdown
    ;;
esac
