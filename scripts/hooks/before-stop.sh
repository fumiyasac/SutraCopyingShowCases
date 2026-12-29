#!/bin/bash
# Stop hook. Exit 2 sends the agent back to work once; the second stop is allowed
# so this cannot loop forever. The final safety net is CI.
set -u

input=$(cat)
if [ "$(jq -r '.stop_hook_active // false' <<<"$input" 2>/dev/null)" = "true" ]; then
  exit 0
fi

cd "${CLAUDE_PROJECT_DIR:-.}" || exit 2
mkdir -p artifacts/reviews

key=$(scripts/review-key.sh 2>/dev/null) || {
  echo "scripts/review-key.sh failed" >&2
  exit 2
}
[ -z "$key" ] && exit 0

if ! make verify-fast >artifacts/verify-fast.log 2>&1; then
  {
    echo "make verify-fast failed. Full log: artifacts/verify-fast.log"
    tail -40 artifacts/verify-fast.log
  } >&2
  exit 2
fi

if [ ! -s "artifacts/reviews/$key.md" ]; then
  echo "No review for this diff. Run the review-changes skill and save it to artifacts/reviews/$key.md" >&2
  exit 2
fi

exit 0
