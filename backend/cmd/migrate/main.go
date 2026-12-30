// Command migrate applies every SQL file under /app/migrations in filename
// order. It uses MySQL multiStatements=true so each file can contain any
// number of CREATE / ALTER statements separated by semicolons. The command
// is idempotent because migration SQL uses IF NOT EXISTS; re-running it on
// a populated DB is a no-op.
package main

import (
	"context"
	"database/sql"
	"fmt"
	"log"
	"os"
	"path/filepath"
	"sort"
	"strings"
	"time"

	_ "github.com/go-sql-driver/mysql"
)

func main() {
	if err := run(); err != nil {
		log.Fatalf("migrate: %v", err)
	}
}

func run() error {
	dsn := os.Getenv("DB_DSN")
	if dsn == "" {
		return fmt.Errorf("DB_DSN is required")
	}
	// multiStatements is needed to run files with multiple statements.
	if !strings.Contains(dsn, "multiStatements") {
		if strings.Contains(dsn, "?") {
			dsn += "&multiStatements=true"
		} else {
			dsn += "?multiStatements=true"
		}
	}

	dir := envOr("MIGRATIONS_DIR", "/app/migrations")
	files, err := filepath.Glob(filepath.Join(dir, "*.sql"))
	if err != nil {
		return err
	}
	sort.Strings(files)
	if len(files) == 0 {
		return fmt.Errorf("no migrations found in %s", dir)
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

	for _, f := range files {
		b, err := os.ReadFile(f)
		if err != nil {
			return err
		}
		log.Printf("applying %s", filepath.Base(f))
		if _, err := db.Exec(string(b)); err != nil {
			return fmt.Errorf("%s: %w", filepath.Base(f), err)
		}
	}
	log.Println("migrations ok")
	return nil
}

func envOr(k, def string) string {
	if v := os.Getenv(k); v != "" {
		return v
	}
	return def
}
