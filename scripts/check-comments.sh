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

count() { grep -o '"ruleIdentifier":"[a-z_]*"' | sort | uniq -c; }

if [ -f "$BASELINE" ]; then
  if count < "$BASELINE" | grep -v '"no_comments"'; then
    echo "$BASELINE may only hold no_comments; fix the other violations, then make lint-baseline."
    status=1
  fi
  now=$(grep -o '"ruleIdentifier":"no_comments"' "$BASELINE" | wc -l | tr -d ' ')
  if base=$(git show "$BASE_REF:$BASELINE" 2>/dev/null); then
    was=$(printf '%s' "$base" | grep -o '"ruleIdentifier":"no_comments"' | wc -l | tr -d ' ')
    if [ "$now" -gt "$was" ]; then
      echo "Comment ratchet: $BASELINE grew from $was to $now entries against $BASE_REF. Delete the new comments."
      status=1
    fi
  fi
  echo "Comment ratchet: $now baselined comments."
fi

exit $status
