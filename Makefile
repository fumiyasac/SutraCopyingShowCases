SHELL := /bin/bash

PACKAGE := iOSApplication
PROJECT := iOSApplication/App/SutraCopyingShowCases.xcodeproj
SCHEME  := SutraCopyingShowCases
DEST    := generic/platform=iOS Simulator
DD      := artifacts/derived-data

.PHONY: help verify-fast verify verify-ui verify-live \
        check-english check-deps build clean \
        dev seed down reset-db test-api graphql-codegen

help:
	@echo "Kanazawa Walk make targets:"
	@echo "  verify-fast     Fast L0 check (hooks + CI gate)"
	@echo "  verify          Full L1: build + unit tests"
	@echo "  verify-ui       L2: Fixture-configured XCUITest (P3+)"
	@echo "  verify-live     L3: Docker + Simulator E2E (P4+)"
	@echo "  build           xcodebuild on the SutraCopyingShowCases scheme"
	@echo "  dev / seed / down / reset-db / test-api / graphql-codegen (P1+ backend)"

verify-fast: check-english check-deps check-sdl check-content
	@echo "L0 OK"

check-english:
	@scripts/check-english.sh

check-deps:
	@scripts/check-deps.sh

check-sdl:
	@scripts/check-sdl.sh

check-content:
	@scripts/check-content.sh

build:
	@mkdir -p $(DD)
	@xcodebuild -scheme $(SCHEME) -project $(PROJECT) \
	    -destination '$(DEST)' -configuration Debug \
	    -derivedDataPath $(DD) build \
	    | tail -5

verify: verify-fast build
	@echo "L1: unit tests deferred until test target is wired in P0/P1"

verify-ui:
	@echo "L2 verify-ui: deferred to P3 (requires Fixture scheme + XCUITest)"
	@exit 0

verify-live:
	@echo "L3 verify-live: deferred to P4 (requires Docker + Simulator together)"
	@exit 0

# ---------------------------------------------------------------------------
# Backend (P1+). These targets are placeholders; the compose file, migrations
# and gqlgen config are introduced in P1 / lane B.
# ---------------------------------------------------------------------------

dev:
	@echo "dev: backend compose not yet available (P1)"
	@exit 0

seed:
	@echo "seed: not yet available (P1)"
	@exit 0

down:
	@echo "down: not yet available (P1)"
	@exit 0

reset-db:
	@echo "reset-db: destructive - requires human confirmation and P1 compose"
	@exit 1

test-api:
	@echo "test-api: not yet available (P1)"
	@exit 0

graphql-codegen:
	@if [ ! -x iOSApplication/apollo-ios-cli ]; then \
	  echo "apollo-ios-cli missing — fetching"; \
	  swift package --disable-sandbox --package-path iOSApplication \
	    --allow-writing-to-package-directory \
	    --allow-network-connections all \
	    apollo-cli-install; \
	fi
	cd iOSApplication && ./apollo-ios-cli generate

clean:
	@rm -rf $(DD) artifacts/baseline/DerivedData* artifacts/verify-fast.log
