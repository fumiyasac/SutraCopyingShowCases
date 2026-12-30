package seed

import (
	"context"
	"database/sql"
	"os"
	"path/filepath"
	"runtime"
	"strings"
	"testing"
	"time"

	_ "github.com/go-sql-driver/mysql"
)

func migrationsDir() string {
	_, file, _, _ := runtime.Caller(0)
	return filepath.Join(filepath.Dir(file), "..", "migrations")
}

// TestSeedIsIdempotent verifies the spec promise: `make seed` twice ⇒
// identical row counts.
func TestSeedIsIdempotent(t *testing.T) {
	dsn := os.Getenv("TEST_DB_DSN")
	if dsn == "" {
		t.Skip("TEST_DB_DSN not set; `make test-api` provisions one")
	}
	if !strings.Contains(dsn, "multiStatements") {
		if strings.Contains(dsn, "?") {
			dsn += "&multiStatements=true"
		} else {
			dsn += "?multiStatements=true"
		}
	}
	db, err := sql.Open("mysql", dsn)
	if err != nil {
		t.Fatalf("open: %v", err)
	}
	defer db.Close()

	// Wait for DB.
	deadline := time.Now().Add(30 * time.Second)
	for {
		ctx, cancel := context.WithTimeout(context.Background(), 2*time.Second)
		err := db.PingContext(ctx)
		cancel()
		if err == nil {
			break
		}
		if time.Now().After(deadline) {
			t.Fatalf("db ping: %v", err)
		}
		time.Sleep(500 * time.Millisecond)
	}

	// Apply migrations.
	files, _ := filepath.Glob(filepath.Join(migrationsDir(), "*.sql"))
	for _, f := range files {
		b, _ := os.ReadFile(f)
		if _, err := db.Exec(string(b)); err != nil {
			t.Fatalf("migrate %s: %v", filepath.Base(f), err)
		}
	}

	fx, err := Load(filepath.Join(filepath.Dir(migrationsDir()), "..", "fixtures", "content.json"))
	if err != nil {
		t.Fatalf("load fixture: %v", err)
	}
	ctx := context.Background()
	if err := Apply(ctx, db, fx); err != nil {
		t.Fatalf("apply 1: %v", err)
	}
	counts1 := countAll(t, db)
	if err := Apply(ctx, db, fx); err != nil {
		t.Fatalf("apply 2: %v", err)
	}
	counts2 := countAll(t, db)
	for k, v1 := range counts1 {
		if v2 := counts2[k]; v1 != v2 {
			t.Errorf("%s: 1st run=%d, 2nd run=%d", k, v1, v2)
		}
	}
}

func countAll(t *testing.T, db *sql.DB) map[string]int {
	t.Helper()
	tables := []string{
		"photos", "places", "place_photos",
		"stories", "story_paragraphs", "story_tags", "story_places",
		"itineraries", "itinerary_stops", "home_slots",
	}
	out := map[string]int{}
	for _, tbl := range tables {
		var n int
		if err := db.QueryRow("SELECT COUNT(*) FROM " + tbl).Scan(&n); err != nil {
			t.Fatalf("count %s: %v", tbl, err)
		}
		out[tbl] = n
	}
	return out
}
