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
	@cd iOSApplication && xcodebuild test -scheme iOSApplication-Package \
	    -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=26.2' \
	    -skipMacroValidation \
	    -only-testing:SnapshotTests \
	    | tail -3

verify-live:
	@echo "L3 verify-live: deferred to P4 (requires Docker + Simulator together)"
	@exit 0

# ---------------------------------------------------------------------------
# Backend (lane B). The backend is a Go service that runs under docker
# compose. The source lives under backend/; see backend/README.md.
# ---------------------------------------------------------------------------

BACKEND_COMPOSE := docker compose -f backend/docker-compose.yml

# `dev` runs migrate+seed (one-shot, "init" profile) then the long-lived
# db + api. After bring-up, migrate/seed are gone from the compose state
# so the Docker Desktop "Start" button only sees db + api. The leading
# `down` removes stopped containers from a previous run so MySQL boots
# against a fresh /var/run/mysqld tmpfs (otherwise a SIGKILL-terminated
# db leaves a stale mysqld.sock.lock and refuses to start).
dev:
	@$(BACKEND_COMPOSE) --profile init down --remove-orphans >/dev/null 2>&1 || true
	@$(BACKEND_COMPOSE) --profile init up --build -d
	@echo "API will be at http://localhost:4001/graphql once healthy"
	@$(BACKEND_COMPOSE) ps

seed:
	@$(BACKEND_COMPOSE) --profile init run --rm seed

down:
	@$(BACKEND_COMPOSE) --profile init down

reset-db:
	@echo "!!! This will DELETE the backend DB volume. Type 'RESET' to confirm:"
	@read ANSWER; [ "$$ANSWER" = "RESET" ] || { echo "aborted"; exit 1; }
	@$(BACKEND_COMPOSE) --profile init down -v
	@$(BACKEND_COMPOSE) --profile init up --build -d
	@echo "DB volume recreated. API will come up shortly."

# test-api runs the Go unit and integration tests inside a one-shot container
# that reaches a throwaway MySQL service. It brings its own compose stack up
# under a distinct project name so it does not disturb a running `make dev`.
BACKEND_COMPOSE_TEST := docker compose -f backend/docker-compose.yml -f backend/docker-compose.test.yml
TEST_PROJECT := kanazawa-walk-test
test-api:
	@echo "== starting test MySQL =="
	@$(BACKEND_COMPOSE_TEST) -p $(TEST_PROJECT) up -d --wait db
	@echo "== running go test ./backend/... =="
	@docker build -q -f backend/Dockerfile --target test -t kanazawa-walk-backend-test .
	@docker run --rm --network $(TEST_PROJECT)_default \
	    -e TEST_DB_DSN='kanazawa:kanazawapw@tcp(db:3306)/kanazawa?parseTime=true&loc=UTC&charset=utf8mb4,utf8&collation=utf8mb4_0900_ai_ci' \
	    kanazawa-walk-backend-test go test ./... -count=1
	@echo "== tearing down test MySQL =="
	@$(BACKEND_COMPOSE_TEST) -p $(TEST_PROJECT) down -v

# graphql-codegen drives only the iOS Apollo codegen. The Go backend is
# hand-rolled on vektah/gqlparser; the SDL is the single contract.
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
