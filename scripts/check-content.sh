#!/bin/bash
# Validates fixtures/content.json against the spec §06 rules.
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"
python3 scripts/check-content.py fixtures/content.json docs/spec/KanazawaWalk-Assets.json
