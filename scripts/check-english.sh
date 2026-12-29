#!/bin/bash
# Fails if a Swift string literal in the app source contains Japanese characters.
# Used by L0 as the "英語漏れ" check (spec §08). Comments are allowed to be Japanese.
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

# Hiragana (3040-309F), katakana (30A0-30FF), CJK unified (4E00-9FFF).
pattern='"[^"]*[ぁ-んァ-ヶ一-龯][^"]*"'

targets=(iOSApplication/Sources iOSApplication/App/SutraCopyingShowCases)

if hits=$(grep -rnE "$pattern" "${targets[@]}" --include='*.swift' 2>/dev/null); then
  echo "Non-English string literal(s) found. App copy must be English (spec §04)." >&2
  echo "$hits" >&2
  exit 1
fi

exit 0
