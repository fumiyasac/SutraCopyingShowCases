#!/bin/bash
# Prints a stable key for the current product-code state, committed or not.
# Prints nothing if the product tree matches the base branch (no real diff to review).
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

base_ref="${REVIEW_BASE:-origin/main}"
if ! git rev-parse --verify --quiet "$base_ref" >/dev/null; then
  base_ref="main"
fi
base=$(git merge-base HEAD "$base_ref" 2>/dev/null || git rev-parse HEAD)

index=$(mktemp)
trap 'rm -f "$index"' EXIT
cp "$(git rev-parse --git-path index)" "$index"
GIT_INDEX_FILE="$index" git add -A
tree=$(GIT_INDEX_FILE="$index" git write-tree)

product_paths=(iOSApplication backend graphql fixtures)

product() {
  git ls-tree -r "$1" -- "${product_paths[@]}" 2>/dev/null || true
}

current=$(product "$tree")
baseline=$(product "$base^{tree}")

[ "$current" = "$baseline" ] && exit 0
printf '%s' "$current" | git hash-object --stdin
