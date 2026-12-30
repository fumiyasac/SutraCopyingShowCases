# Kanazawa Walk — Backend (lane B)

Go + MySQL 8.4 LTS GraphQL server for the Kanazawa Walk iOS app. The SDL in
`../graphql/schema.graphqls` is the frozen contract; this service implements
it.

## Quick start

From the repository root:

```sh
cp backend/.env.example backend/.env    # optional; defaults are fine
make dev                                 # compose up db + migrate + seed + api.
                                         # migrate/seed are one-shot init
                                         # containers behind the "init" profile;
                                         # after bring-up the compose state the
                                         # Docker Desktop GUI sees is just
                                         # db + api, so its Stop / Start buttons
                                         # work.
make seed                                # (optional) re-run the seeder
curl http://localhost:4001/healthz
curl -X POST http://localhost:4001/graphql \
     -H 'content-type: application/json' \
     -d '{"query":"{ stories(first:2){ items { id title } } }"}'
make down                                # stop everything, keep the volume
```

Delete the DB volume and start over:

```sh
make reset-db          # prompts for a typed RESET confirmation
```

Run the Go tests (spins up a throwaway MySQL in a parallel compose project):

```sh
make test-api
```

## Layout

```
backend/
  cmd/api          HTTP + /graphql + /healthz
  cmd/migrate      One-shot migrator (applies migrations/*.sql in order)
  cmd/seed         One-shot seeder (reads /app/fixtures/content.json)
  internal/graph   GraphQL resolver, cursor codec, executor
  internal/repo    MySQL repository, batched child loaders
  internal/clock   APP_NOW-aware Clock
  internal/search  SearchTerm normalization shared with iOS
  internal/httpx   HTTP server + middleware
  migrations/      Idempotent SQL (IF NOT EXISTS)
  seed/            Fixture loader + idempotent upsert
  Dockerfile       Multi-stage: runtime + test
  docker-compose.yml
```

## Design notes

- **gqlgen deliberately skipped.** The spec recommends gqlgen; this lane uses
  a hand-rolled executor on top of `github.com/vektah/gqlparser/v2` (the same
  parser gqlgen uses under the hood). Trade-off: 10x less generated code to
  review, and no codegen step to run on every schema change. Validation,
  argument coercion, and selection-set walking happen in
  `internal/graph/resolver.go`.
- **Everything is bind-variable SQL.** The one dynamic string construction is
  the `IN (...)` placeholder expansion, and each slot is still a bound
  parameter.
- **APP_NOW** is read once at API start. The compose default is
  `2027-04-10T10:00:00+09:00` so place-lights is active and place-fair is in
  the future — matches the Fixture and locks T09.
- **Idempotency.** Migrations use `IF NOT EXISTS`. The seeder upserts parents
  and replaces (DELETE+INSERT) ordered child tables inside a single
  transaction. Running `make seed` twice must leave row counts unchanged;
  `backend/seed/idempotency_test.go` enforces this.
- **N+1.** Every list query batches its child loads: `stories(first:N)` fires
  O(1) queries regardless of N. `backend/internal/graph/integration_test.go`
  (`TestNPlusOneGuard_Stories`) asserts this by wrapping the mysql driver in
  a counting wrapper.
- **Cursor** encodes `(publishedAt, id)` as base64 JSON. Decode failures
  return `BAD_USER_INPUT`.
- **Event filter.** `places(category: EVENTS)` and `home.picks` drop rows
  whose `ends_at <= clock.Now()`. `place(id:)` always returns the row, so the
  "This event has ended." UI copy still renders.

## Environment variables

| Name | Default | Purpose |
|---|---|---|
| `DB_DSN` | — (required) | MySQL DSN. compose injects it. |
| `PORT` | `4001` | HTTP bind port. |
| `SDL_PATH` | `/app/graphql/schema.graphqls` | Path to the SDL copied into the image. |
| `APP_NOW` | unset in the binary / `2027-04-10T10:00:00+09:00` in compose | If set, freezes the server clock for event filtering. |
| `APP_ENV` | `dev` | `prod` disables CORS. |

## Known gaps

- `make dev` does not currently open a browser or sample query. The output
  tells you to curl `:4001/healthz`.
- The `scripts/check-content.py` invariants are duplicated in
  `backend/seed/loader.go#Validate`. The two should stay in sync; a future
  change can lift the invariants into shared metadata.
- The N+1 guard tolerates +1 round-trip between `first=1` and `first=4` so
  per-request bookkeeping (schema reload, etc.) does not flake it.
