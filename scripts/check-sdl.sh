#!/bin/bash
# Verifies that graphql/schema.graphqls exists and declares the types and fields
# the spec requires. Structural only; strict validation lives in gqlgen / Apollo
# codegen once P1 wires them.
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

schema=graphql/schema.graphqls

if [ ! -f "$schema" ]; then
  echo "Missing $schema" >&2
  exit 1
fi

required=(
  "scalar DateTime"
  "enum Category { FOOD SHOPPING SIGHTS STAYS EVENTS }"
  "enum TravelMode { WALK BUS }"
  "type Photo "
  "type Place "
  "type Paragraph "
  "type Story "
  "type Stop "
  "type Itinerary "
  "type Home "
  "type StoryPage "
  "type Query "
  "home: Home!"
  "places(category: Category!): [Place!]!"
  "place(id: ID!): Place"
  "stories(query: String, ids: [ID!], first: Int! = 10, after: String): StoryPage!"
  "story(id: ID!): Story"
  "itineraries: [Itinerary!]!"
  "itinerary(id: ID!): Itinerary"
)

fail=0
for line in "${required[@]}"; do
  if ! grep -qF -- "$line" "$schema"; then
    echo "SDL missing fragment: $line" >&2
    fail=1
  fi
done

exit "$fail"
