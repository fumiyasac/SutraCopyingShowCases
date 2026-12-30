// Command api is the Kanazawa Walk GraphQL server. It opens a MySQL
// connection, loads the SDL, and serves /graphql and /healthz on PORT
// (default 4001). It does not run migrations or seed; those are separate
// one-shot commands that compose runs before api starts.
package main

import (
	"context"
	"database/sql"
	"fmt"
	"log"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"

	_ "github.com/go-sql-driver/mysql"

	"github.com/kanazawawalk/backend/internal/clock"
	"github.com/kanazawawalk/backend/internal/graph"
	"github.com/kanazawawalk/backend/internal/httpx"
	"github.com/kanazawawalk/backend/internal/repo"
)

func main() {
	if err := run(); err != nil {
		log.Fatalf("api: %v", err)
	}
}

func run() error {
	dsn := os.Getenv("DB_DSN")
	if dsn == "" {
		return fmt.Errorf("DB_DSN is required")
	}
	sdlPath := envOr("SDL_PATH", "/app/graphql/schema.graphqls")
	sdl, err := os.ReadFile(sdlPath)
	if err != nil {
		return fmt.Errorf("read sdl: %w", err)
	}

	db, err := openDB(dsn)
	if err != nil {
		return err
	}
	defer db.Close()

	r := repo.New(db)
	clk := clock.New()
	resolver, err := graph.NewResolver(r, clk, string(sdl))
	if err != nil {
		return err
	}
	srv := &httpx.Server{Resolver: resolver, DB: db, Debug: envOr("APP_ENV", "dev") != "prod"}

	port := envOr("PORT", "4001")
	s := &http.Server{
		Addr:              ":" + port,
		Handler:           srv.Routes(),
		ReadHeaderTimeout: 5 * time.Second,
	}

	// Graceful shutdown. compose will send SIGTERM; give in-flight queries
	// a few seconds to drain.
	ctx, stop := signal.NotifyContext(context.Background(), syscall.SIGINT, syscall.SIGTERM)
	defer stop()
	go func() {
		log.Printf("api listening on :%s", port)
		if err := s.ListenAndServe(); err != nil && err != http.ErrServerClosed {
			log.Printf("listen: %v", err)
			stop()
		}
	}()
	<-ctx.Done()
	log.Println("api shutting down")
	shutdownCtx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	return s.Shutdown(shutdownCtx)
}

func openDB(dsn string) (*sql.DB, error) {
	db, err := sql.Open("mysql", dsn)
	if err != nil {
		return nil, fmt.Errorf("open mysql: %w", err)
	}
	db.SetMaxOpenConns(20)
	db.SetMaxIdleConns(5)
	db.SetConnMaxLifetime(5 * time.Minute)

	// Wait for the DB to become reachable. compose already waits on the
	// container healthcheck, but on a cold start the first ping often races.
	deadline := time.Now().Add(30 * time.Second)
	for {
		ctx, cancel := context.WithTimeout(context.Background(), 2*time.Second)
		err := db.PingContext(ctx)
		cancel()
		if err == nil {
			return db, nil
		}
		if time.Now().After(deadline) {
			return nil, fmt.Errorf("db ping timed out: %w", err)
		}
		time.Sleep(500 * time.Millisecond)
	}
}

func envOr(k, def string) string {
	if v := os.Getenv(k); v != "" {
		return v
	}
	return def
}
