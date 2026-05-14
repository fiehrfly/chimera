#!/usr/bin/env bash
# fetch-candidate.sh — Fetch a candidate plugin's skills from GitHub and emit a list.
#
# Usage: fetch-candidate.sh <owner/repo> [skills-path]
#   - <owner/repo>: GitHub repo (e.g. "affaan-m/everything-claude-code")
#   - [skills-path]: optional path inside repo where skills live (default: "skills")
#
# Output: a markdown list of skills with name, description (from frontmatter), size.
# Saves a JSON manifest to /tmp/chimera-candidate-<slug>.json for downstream tools.
#
# Requires: curl, python3 (for JSON parsing).

set -euo pipefail

REPO="${1:?Usage: fetch-candidate.sh <owner/repo> [skills-path]}"
SKILLS_PATH="${2:-skills}"
SLUG="${REPO//\//-}"
MANIFEST="/tmp/chimera-candidate-$SLUG.json"

API="https://api.github.com/repos/$REPO/contents/$SKILLS_PATH"

echo "# Candidate fetch: $REPO"
echo
echo "Fetched at: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo "Source: $API"
echo

# Get list of skill directories (paginate; cap at 1000 entries)
PAGE=1
ENTRIES="[]"
while :; do
  PAGE_DATA=$(curl -sS "$API?per_page=100&page=$PAGE")
  COUNT=$(echo "$PAGE_DATA" | python3 -c 'import json,sys; d=json.load(sys.stdin); print(len(d) if isinstance(d,list) else 0)')
  if [[ "$COUNT" == "0" ]]; then break; fi
  ENTRIES=$(python3 -c "
import json,sys
acc = json.loads('''$ENTRIES''')
new = json.loads('''$PAGE_DATA''')
acc.extend(new)
print(json.dumps(acc))
")
  if (( COUNT < 100 )); then break; fi
  PAGE=$((PAGE+1))
  if (( PAGE > 10 )); then break; fi
done

echo "$ENTRIES" > "$MANIFEST"

TOTAL=$(echo "$ENTRIES" | python3 -c 'import json,sys; d=json.load(sys.stdin); print(sum(1 for x in d if x.get("type")=="dir"))')
echo "Total candidate skills: $TOTAL"
echo
echo "| Skill name | Path |"
echo "|---|---|"

echo "$ENTRIES" | python3 -c "
import json, sys
for x in json.load(sys.stdin):
    if x.get('type') == 'dir':
        print(f\"| {x['name']} | {x['path']} |\")
"

echo
echo "Manifest saved to: $MANIFEST"
echo
echo "To fetch a single SKILL.md, use:"
echo "  curl -sS \"https://raw.githubusercontent.com/$REPO/main/$SKILLS_PATH/<skill-name>/SKILL.md\""
