// Command seed loads /app/fixtures/content.json into the DB. It is
// idempotent: a second run leaves row counts unchanged (child tables are
// replaced, parents are upserted).
package main

import (
	"context"
	"database/sql"
	"fmt"
	"log"
	"os"
	"time"

	_ "github.com/go-sql-driver/mysql"

	"github.com/kanazawawalk/backend/seed"
)

func main() {
	if err := run(); err != nil {
		log.Fatalf("seed: %v", err)
	}
}

func run() error {
	dsn := os.Getenv("DB_DSN")
	if dsn == "" {
		return fmt.Errorf("DB_DSN is required")
	}
	fixturePath := envOr("FIXTURE_PATH", "/app/fixtures/content.json")
	fx, err := seed.Load(fixturePath)
	if err != nil {
		return fmt.Errorf("load: %w", err)
	}
	db, err := sql.Open("mysql", dsn)
	if err != nil {
		return err
	}
	defer db.Close()

	// Wait for DB.
	deadline := time.Now().Add(60 * time.Second)
	for {
		ctx, cancel := context.WithTimeout(context.Background(), 2*time.Second)
		err := db.PingContext(ctx)
		cancel()
		if err == nil {
			break
		}
		if time.Now().After(deadline) {
			return fmt.Errorf("db ping timeout: %w", err)
		}
		time.Sleep(500 * time.Millisecond)
	}
	ctx, cancel := context.WithTimeout(context.Background(), 60*time.Second)
	defer cancel()
	if err := seed.Apply(ctx, db, fx); err != nil {
		return err
	}
	log.Printf("seed ok: %d photos, %d places, %d stories, %d itineraries",
		len(fx.Photos), len(fx.Places), len(fx.Stories), len(fx.Itineraries))
	return nil
}

func envOr(k, def string) string {
	if v := os.Getenv(k); v != "" {
		return v
	}
	return def
}
