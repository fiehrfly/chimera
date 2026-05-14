#!/usr/bin/env bash
# apply-ecc-integrations.sh
# Fetches the 10 chimera-approved ECC skills from GitHub and installs them
# under ~/.claude/skills/ecc-<slug>/. Each install gets a chimera-meta.md
# documenting source, date, and audit reference.
#
# The 10 skills were selected by the chimera audit at:
#   ~/.claude/skills/chimera/examples/ecc-audit-2026-05-14.md
#
# REVIEW BEFORE RUNNING. Each fetched SKILL.md is an instruction file that
# Claude will load into context every session.
#
# Usage:  bash ~/.claude/skills/chimera/scripts/apply-ecc-integrations.sh
# Undo:   rm -rf ~/.claude/skills/ecc-*

set -eu

REPO="affaan-m/everything-claude-code"
DATE=$(date -u +%Y-%m-%d)
AUDIT_REF="~/.claude/skills/chimera/examples/ecc-audit-${DATE}.md"

SKILLS="
autonomous-agent-harness
continuous-agent-loop
deep-research
eval-harness
agentic-engineering
knowledge-ops
mcp-server-patterns
production-audit
agent-architecture-audit
plan-orchestrate
"

echo "Chimera: applying 10 ECC integrations from $REPO"
echo

for s in $SKILLS; do
  dest="$HOME/.claude/skills/ecc-$s"
  mkdir -p "$dest"
  url="https://raw.githubusercontent.com/$REPO/main/skills/$s/SKILL.md"

  if curl -sS -f -o "$dest/SKILL.md" "$url"; then
    size=$(wc -c < "$dest/SKILL.md" | tr -d ' ')
    printf '  %-32s %s bytes  ✔\n' "$s" "$size"

    # Write chimera-meta.md
    cat > "$dest/chimera-meta.md" <<EOF
# chimera-meta: ecc-$s

**Decision:** FULLY INTEGRATE
**Date applied:** $DATE
**Source repo:** https://github.com/$REPO
**Source path:** skills/$s/SKILL.md
**Source URL:** $url
**Audit reference:** $AUDIT_REF

## Why integrated as-is (not chimera)

Per the chimera audit, this skill has no meaningful overlap with any installed skill. It was scored:
- USEFULNESS: ≥3
- OVERLAP: <0.4 with closest installed counterpart
- ROBUSTNESS: ≥3 (passes the SKILL.md quality bar)

No merge was needed.

## Reversibility

\`\`\`
rm -rf $dest
\`\`\`

## Source content notice

The SKILL.md in this directory is a verbatim copy from the upstream ECC repo at the time of integration. It has NOT been edited. Any future updates require re-fetching from the upstream URL or running the chimera install pipeline again.
EOF

  else
    printf '  %-32s  FAILED to fetch from %s\n' "$s" "$url"
  fi
done

echo
echo "Done. Run \`ls ~/.claude/skills/ecc-*/SKILL.md\` to verify."
echo "To undo: rm -rf ~/.claude/skills/ecc-*"
