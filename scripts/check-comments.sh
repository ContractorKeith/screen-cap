#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")/.."
BASELINE=.swiftlint-baseline.json
BASE_REF="${BASE_REF:-origin/main}"
status=0

files=$(git ls-files 'scripts/*.sh' Makefile '.github/workflows/*.yml' 'Casks/*.rb')
if hits=$(grep -nE '(^|[[:space:]])#([[:space:]]|$)' $files | grep -vE '^[^:]+:1:#!'); then
  echo "Comments are banned (see .agents/skills/delete-comment):"
  echo "$hits"
  status=1
fi

rules() { grep -o '"ruleIdentifier":"[a-z_]*"' || true; }

if [ -f "$BASELINE" ]; then
  if rules < "$BASELINE" | sort | uniq -c | grep -v '"no_comments"'; then
    echo "$BASELINE may only hold no_comments; fix the other violations, then make lint-baseline."
    status=1
  fi
  now=$(rules < "$BASELINE" | grep -c '"no_comments"' || true)
  if base=$(git show "$BASE_REF:$BASELINE" 2>/dev/null); then
    was=$(printf '%s' "$base" | rules | grep -c '"no_comments"' || true)
    if [ "$now" -gt "$was" ]; then
      echo "Comment ratchet: $BASELINE grew from $was to $now entries against $BASE_REF. Delete the new comments."
      status=1
    fi
  fi
  echo "Comment ratchet: $now baselined comments."
fi

exit $status
