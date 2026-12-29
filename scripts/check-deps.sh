#!/bin/bash
# Enforces the module dependency direction from spec §05.
# Feature modules must not import each other's tab feature, and no feature module
# may import GraphQLAPI. Vacuous until the feature modules exist; the structure is
# in place so adding one fails loud when it crosses a forbidden boundary.
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

fail=0

check_forbidden_import() {
  local module_glob="$1" forbidden="$2"
  local hits
  # shellcheck disable=SC2086
  if hits=$(grep -rln "^import ${forbidden}\$" iOSApplication/Sources/${module_glob} 2>/dev/null); then
    [ -n "$hits" ] || return 0
    echo "Forbidden import: ${module_glob} must not import ${forbidden}" >&2
    echo "$hits" >&2
    fail=1
  fi
}

# Tab features never import each other
for a in ExploreFeature StoriesFeature ItinerariesFeature; do
  for b in ExploreFeature StoriesFeature ItinerariesFeature; do
    [ "$a" = "$b" ] && continue
    check_forbidden_import "$a" "$b"
  done
done

# No feature module may import GraphQLAPI
for f in ExploreFeature StoriesFeature ItinerariesFeature PlaceFeature GalleryFeature AppFeature; do
  check_forbidden_import "$f" "GraphQLAPI"
done

exit "$fail"
