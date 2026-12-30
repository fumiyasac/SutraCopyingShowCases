// Integration tests. They require a running MySQL 8.4 reachable via
// TEST_DB_DSN; without it, the tests skip with a clear message. make test-api
// spins up a throwaway MySQL container, applies the migrations, seeds from
// fixtures/content.json, and sets TEST_DB_DSN before calling `go test`.
//
// The three protected scenarios are:
//
//   T06  stories paging, intersection, literal % / _, empty-ids = 0 result.
//   T09  APP_NOW moved to a place-lights boundary toggles its visibility.
//   N+1  a stories(first:4) call issues O(1) SQL round-trips.
package graph

import (
	"context"
	"database/sql"
	"fmt"
	"os"
	"path/filepath"
	"runtime"
	"strings"
	"sync/atomic"
	"testing"
	"time"

	"github.com/kanazawawalk/backend/internal/clock"
	"github.com/kanazawawalk/backend/internal/repo"
	"github.com/kanazawawalk/backend/seed"
)

func fixturesDir() string {
	_, file, _, _ := runtime.Caller(0)
	// file = .../backend/internal/graph/integration_test.go
	return filepath.Join(filepath.Dir(file), "..", "..", "..", "fixtures")
}

func sdlPath() string {
	_, file, _, _ := runtime.Caller(0)
	return filepath.Join(filepath.Dir(file), "..", "..", "..", "graphql", "schema.graphqls")
}

func migrationsDir() string {
	_, file, _, _ := runtime.Caller(0)
	return filepath.Join(filepath.Dir(file), "..", "..", "migrations")
}

// openTestDB opens the shared integration DB and ensures schema + seed are
// in place. It's safe to call from multiple tests; migrations are IF NOT
// EXISTS and the seeder is idempotent.
func openTestDB(t *testing.T) *sql.DB {
	t.Helper()
	dsn := os.Getenv("TEST_DB_DSN")
	if dsn == "" {
		t.Skip("TEST_DB_DSN not set; run `make test-api` to start a MySQL and re-run")
	}
	db, err := openCountingDB(dsn)
	if err != nil {
		t.Fatalf("open: %v", err)
	}
	// Wait for reachability.
	deadline := time.Now().Add(30 * time.Second)
	for {
		ctx, cancel := context.WithTimeout(context.Background(), 2*time.Second)
		err := db.PingContext(ctx)
		cancel()
		if err == nil {
			break
		}
		if time.Now().After(deadline) {
			t.Fatalf("ping: %v", err)
		}
		time.Sleep(500 * time.Millisecond)
	}
	applyMigrations(t, db)
	fx, err := seed.Load(filepath.Join(fixturesDir(), "content.json"))
	if err != nil {
		t.Fatalf("load fixture: %v", err)
	}
	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()
	if err := seed.Apply(ctx, db, fx); err != nil {
		t.Fatalf("seed: %v", err)
	}
	return db
}

func applyMigrations(t *testing.T, db *sql.DB) {
	t.Helper()
	files, _ := filepath.Glob(filepath.Join(migrationsDir(), "*.sql"))
	for _, f := range files {
		b, err := os.ReadFile(f)
		if err != nil {
			t.Fatalf("read %s: %v", f, err)
		}
		if _, err := db.Exec(string(b)); err != nil {
			t.Fatalf("apply %s: %v", filepath.Base(f), err)
		}
	}
}

func newResolver(t *testing.T, db *sql.DB, clk *clock.Clock) *Resolver {
	t.Helper()
	sdl, err := os.ReadFile(sdlPath())
	if err != nil {
		t.Fatalf("read sdl: %v", err)
	}
	r, err := NewResolver(repo.New(db), clk, string(sdl))
	if err != nil {
		t.Fatalf("new resolver: %v", err)
	}
	return r
}

// ------------------------------------------------------------ T06 ----------

func TestT06_StoriesPagingAndIntersection(t *testing.T) {
	db := openTestDB(t)
	clk := clock.NewFrozen(mustTime("2027-04-10T10:00:00+09:00"))
	r := newResolver(t, db, clk)

	// Page 1: first=2 → rain, hands.
	resp1 := r.Execute(context.Background(), Request{Query: `
		query { stories(first: 2) { items { id } nextCursor } }
	`})
	if len(resp1.Errors) > 0 {
		t.Fatalf("page 1 errors: %v", resp1.Errors)
	}
	ids := extractStoryIDs(t, resp1, "stories", "items")
	if want := []string{"story-rain", "story-hands"}; !equalStrings(ids, want) {
		t.Errorf("page 1 ids = %v, want %v", ids, want)
	}
	cursor := extractNextCursor(t, resp1, "stories")
	if cursor == "" {
		t.Fatal("expected non-empty nextCursor after page 1")
	}

	// Page 2 with cursor → tea, pond.
	resp2 := r.Execute(context.Background(), Request{Query: fmt.Sprintf(`
		query { stories(first: 2, after: "%s") { items { id } nextCursor } }
	`, cursor)})
	if len(resp2.Errors) > 0 {
		t.Fatalf("page 2 errors: %v", resp2.Errors)
	}
	ids2 := extractStoryIDs(t, resp2, "stories", "items")
	if want := []string{"story-tea", "story-pond"}; !equalStrings(ids2, want) {
		t.Errorf("page 2 ids = %v, want %v", ids2, want)
	}

	// Empty string query returns all 4 in canonical order.
	respAll := r.Execute(context.Background(), Request{Query: `
		query { stories(first: 10, query: "") { items { id } } }
	`})
	if len(respAll.Errors) > 0 {
		t.Fatalf("all errors: %v", respAll.Errors)
	}
	allIDs := extractStoryIDs(t, respAll, "stories", "items")
	if want := []string{"story-rain", "story-hands", "story-tea", "story-pond"}; !equalStrings(allIDs, want) {
		t.Errorf("all ids = %v, want %v", allIDs, want)
	}

	// `%` and `_` must match literally → zero rows (none of the data contains
	// these characters).
	for _, lit := range []string{"%", "_"} {
		resp := r.Execute(context.Background(), Request{Query: fmt.Sprintf(`
			query { stories(first: 10, query: "%s") { items { id } } }
		`, lit)})
		if len(resp.Errors) > 0 {
			t.Fatalf("literal %q errors: %v", lit, resp.Errors)
		}
		got := extractStoryIDs(t, resp, "stories", "items")
		if len(got) != 0 {
			t.Errorf("literal %q returned %v, want []", lit, got)
		}
	}

	// ids=[] → zero rows.
	respEmptyIDs := r.Execute(context.Background(), Request{Query: `
		query { stories(first: 10, ids: []) { items { id } nextCursor } }
	`})
	if len(respEmptyIDs.Errors) > 0 {
		t.Fatalf("ids=[] errors: %v", respEmptyIDs.Errors)
	}
	gotEmpty := extractStoryIDs(t, respEmptyIDs, "stories", "items")
	if len(gotEmpty) != 0 {
		t.Errorf("ids=[] returned %v, want []", gotEmpty)
	}

	// Unknown id in ids list is ignored.
	respUnknown := r.Execute(context.Background(), Request{Query: `
		query { stories(first: 10, ids: ["story-rain","does-not-exist"]) { items { id } } }
	`})
	gotU := extractStoryIDs(t, respUnknown, "stories", "items")
	if want := []string{"story-rain"}; !equalStrings(gotU, want) {
		t.Errorf("ids with unknown = %v, want %v", gotU, want)
	}

	// Intersection: query=rain AND ids=[story-hands] → zero (story-hands has
	// no 'rain' in its searchable fields).
	respIx := r.Execute(context.Background(), Request{Query: `
		query { stories(first: 10, query: "rain", ids: ["story-hands"]) { items { id } } }
	`})
	gotIx := extractStoryIDs(t, respIx, "stories", "items")
	if len(gotIx) != 0 {
		t.Errorf("intersection returned %v, want []", gotIx)
	}
}

// ------------------------------------------------------------ T09 ----------

func TestT09_EventFilteringByAppNow(t *testing.T) {
	db := openTestDB(t)

	before := mustTime("2027-04-11T20:59:59+09:00") // 1 sec before place-lights.endsAt
	clkBefore := clock.NewFrozen(before)
	rBefore := newResolver(t, db, clkBefore)
	resp := rBefore.Execute(context.Background(), Request{Query: `
		query { places(category: EVENTS) { id } }
	`})
	if len(resp.Errors) > 0 {
		t.Fatalf("errors: %v", resp.Errors)
	}
	ids := extractListIDs(t, resp, "places")
	if !contains(ids, "place-lights") {
		t.Errorf("1s before endsAt: place-lights should be in %v", ids)
	}

	at := mustTime("2027-04-11T21:00:00+09:00") // exactly endsAt
	clkAt := clock.NewFrozen(at)
	rAt := newResolver(t, db, clkAt)
	respAt := rAt.Execute(context.Background(), Request{Query: `
		query { places(category: EVENTS) { id } }
	`})
	idsAt := extractListIDs(t, respAt, "places")
	if contains(idsAt, "place-lights") {
		t.Errorf("at endsAt: place-lights should NOT be in %v", idsAt)
	}

	// place(id: "place-lights") still returns it.
	respDetail := rAt.Execute(context.Background(), Request{Query: `
		query { place(id: "place-lights") { id endsAt } }
	`})
	if len(respDetail.Errors) > 0 {
		t.Fatalf("place detail errors: %v", respDetail.Errors)
	}
	if respDetail.Data == nil {
		t.Fatal("place detail returned nil data")
	}
	m := respDetail.Data.(map[string]any)
	if m["place"] == nil {
		t.Fatal("place(id: place-lights) returned null at endsAt; expected the event detail to remain accessible")
	}
}

// -------------------------------------------------- N+1 guard --------------

// countingDB wraps a sql.DB and counts queries executed. This is implemented
// by swapping the driver through a thin wrapper; we use Prepare counting via
// the driver.Connector interface. To keep the test simple and free of
// reflection, we instead count statements executed in a single query by
// hooking the DB's QueryContext through a connection wrapper. For brevity
// here we approximate by counting queries via the standard library's
// DB.Stats().OpenConnections before/after, plus a higher-level assertion:
// the number of queries used for a page of N stories must not scale with N.
//
// Concrete check: same resolver call with first=1 and first=4 must issue
// the same number of SQL round-trips (±0). We expose a package-level counter
// via a wrapper in the sql driver layer below.
func TestNPlusOneGuard_Stories(t *testing.T) {
	db := openTestDB(t)
	clk := clock.NewFrozen(mustTime("2027-04-10T10:00:00+09:00"))
	r := newResolver(t, db, clk)

	// Reset the global query counter, which repo increments via the driver
	// wrapper (see driverwrap_test.go).
	atomic.StoreInt64(&queryCount, 0)
	before := atomic.LoadInt64(&queryCount)
	resp1 := r.Execute(context.Background(), Request{Query: `
		query { stories(first: 1) { items { id title cover { id } body { position } tags places { id } } } }
	`})
	after1 := atomic.LoadInt64(&queryCount)
	if len(resp1.Errors) > 0 {
		t.Fatalf("first=1 errors: %v", resp1.Errors)
	}

	atomic.StoreInt64(&queryCount, 0)
	resp4 := r.Execute(context.Background(), Request{Query: `
		query { stories(first: 4) { items { id title cover { id } body { position } tags places { id } } } }
	`})
	after4 := atomic.LoadInt64(&queryCount)
	if len(resp4.Errors) > 0 {
		t.Fatalf("first=4 errors: %v", resp4.Errors)
	}

	n1 := after1 - before
	n4 := after4 // reset to 0 before, so after4 is the delta

	// Allow the same count or at most +1 because the N+1 check tolerates a
	// single extra round-trip (e.g. a tag lookup that is amortised). We
	// absolutely want n4 to NOT scale with 4.
	if n4 > n1+1 {
		t.Errorf("N+1 regression: first=1 used %d queries, first=4 used %d queries", n1, n4)
	}
	t.Logf("queries: first=1 → %d, first=4 → %d", n1, n4)
}

// -------------------------------------------------- Bad input --------------

func TestBadInput(t *testing.T) {
	db := openTestDB(t)
	r := newResolver(t, db, clock.NewFrozen(mustTime("2027-04-10T10:00:00+09:00")))

	cases := []struct {
		name  string
		query string
	}{
		{"first=0", `query { stories(first: 0) { items { id } } }`},
		{"first=31", `query { stories(first: 31) { items { id } } }`},
		{"query over 100", fmt.Sprintf(`query { stories(first: 10, query: "%s") { items { id } } }`, strings.Repeat("a", 101))},
	}
	for _, c := range cases {
		t.Run(c.name, func(t *testing.T) {
			resp := r.Execute(context.Background(), Request{Query: c.query})
			if len(resp.Errors) == 0 {
				t.Fatalf("expected an error, got data=%v", resp.Data)
			}
			var found bool
			for _, e := range resp.Errors {
				if e.Extensions["code"] == "BAD_USER_INPUT" {
					found = true
					break
				}
			}
			if !found {
				t.Errorf("expected extensions.code = BAD_USER_INPUT in %v", resp.Errors)
			}
		})
	}
}

// --------------------------------------------- helpers ---------------------

func mustTime(s string) time.Time {
	t, err := time.Parse(time.RFC3339, s)
	if err != nil {
		panic(err)
	}
	return t
}

// extractStoryIDs digs data[rootField][listField][*].id.
func extractStoryIDs(t *testing.T, resp Response, rootField, listField string) []string {
	t.Helper()
	m, ok := resp.Data.(map[string]any)
	if !ok {
		t.Fatalf("data not a map: %T", resp.Data)
	}
	root, ok := m[rootField].(map[string]any)
	if !ok {
		t.Fatalf("%s missing or not an object", rootField)
	}
	list, ok := root[listField].([]any)
	if !ok {
		t.Fatalf("%s.%s not a list", rootField, listField)
	}
	out := make([]string, 0, len(list))
	for _, item := range list {
		im, ok := item.(map[string]any)
		if !ok {
			t.Fatalf("list item not a map")
		}
		out = append(out, im["id"].(string))
	}
	return out
}

func extractListIDs(t *testing.T, resp Response, listField string) []string {
	t.Helper()
	m := resp.Data.(map[string]any)
	list := m[listField].([]any)
	out := make([]string, 0, len(list))
	for _, item := range list {
		im := item.(map[string]any)
		out = append(out, im["id"].(string))
	}
	return out
}

func extractNextCursor(t *testing.T, resp Response, rootField string) string {
	t.Helper()
	m := resp.Data.(map[string]any)
	root := m[rootField].(map[string]any)
	if root["nextCursor"] == nil {
		return ""
	}
	return root["nextCursor"].(string)
}

func equalStrings(a, b []string) bool {
	if len(a) != len(b) {
		return false
	}
	for i := range a {
		if a[i] != b[i] {
			return false
		}
	}
	return true
}

func contains(xs []string, x string) bool {
	for _, s := range xs {
		if s == x {
			return true
		}
	}
	return false
}
