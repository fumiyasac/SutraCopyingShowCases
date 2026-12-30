// Package httpx wires the GraphQL resolver to HTTP. It is intentionally small:
// one handler for POST /graphql, one handler for GET /healthz, and a logging
// middleware. CORS is permissive in debug only.
package httpx

import (
	"context"
	"database/sql"
	"encoding/json"
	"log"
	"net/http"
	"time"

	"github.com/kanazawawalk/backend/internal/graph"
)

type Server struct {
	Resolver *graph.Resolver
	DB       *sql.DB
	Debug    bool
}

func (s *Server) Routes() http.Handler {
	mux := http.NewServeMux()
	mux.HandleFunc("GET /healthz", s.healthz)
	mux.HandleFunc("POST /graphql", s.graphql)
	// Allow CORS preflight in debug so iOS Simulator / local browsers can hit
	// the API without a reverse proxy.
	mux.HandleFunc("OPTIONS /graphql", func(w http.ResponseWriter, r *http.Request) {
		s.cors(w)
		w.WriteHeader(http.StatusNoContent)
	})
	// GET /graphql returns a GraphiQL playground in debug so you can
	// explore the schema in a browser. POST /graphql keeps the JSON API.
	if s.Debug {
		mux.HandleFunc("GET /graphql", s.graphiql)
	}
	return s.logging(mux)
}

// healthz pings the DB. It returns 200 only when the DB is reachable because
// the compose depends_on wiring uses this as the API healthcheck gate.
func (s *Server) healthz(w http.ResponseWriter, r *http.Request) {
	ctx, cancel := context.WithTimeout(r.Context(), 2*time.Second)
	defer cancel()
	if err := s.DB.PingContext(ctx); err != nil {
		http.Error(w, "db unreachable", http.StatusServiceUnavailable)
		return
	}
	w.Header().Set("Content-Type", "application/json")
	_, _ = w.Write([]byte(`{"status":"ok"}`))
}

func (s *Server) graphql(w http.ResponseWriter, r *http.Request) {
	s.cors(w)
	var req graph.Request
	dec := json.NewDecoder(r.Body)
	if err := dec.Decode(&req); err != nil {
		http.Error(w, "invalid json", http.StatusBadRequest)
		return
	}
	resp := s.Resolver.Execute(r.Context(), req)
	w.Header().Set("Content-Type", "application/json")
	_ = json.NewEncoder(w).Encode(resp)
}

// graphiql serves a minimal, dependency-free GraphiQL page that points at
// POST /graphql on the same origin. Debug-only.
func (s *Server) graphiql(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "text/html; charset=utf-8")
	_, _ = w.Write([]byte(graphiqlHTML))
}

const graphiqlHTML = `<!doctype html>
<html>
  <head>
    <meta charset="utf-8" />
    <title>Kanazawa Walk — GraphiQL</title>
    <link rel="stylesheet" href="https://unpkg.com/graphiql@3/graphiql.min.css" />
    <style>html, body, #root { height: 100%; margin: 0; }</style>
  </head>
  <body>
    <div id="root">Loading GraphiQL…</div>
    <script
      crossorigin
      src="https://unpkg.com/react@18/umd/react.production.min.js"
    ></script>
    <script
      crossorigin
      src="https://unpkg.com/react-dom@18/umd/react-dom.production.min.js"
    ></script>
    <script
      crossorigin
      src="https://unpkg.com/graphiql@3/graphiql.min.js"
    ></script>
    <script>
      const fetcher = GraphiQL.createFetcher({ url: "/graphql" });
      const root = ReactDOM.createRoot(document.getElementById("root"));
      root.render(React.createElement(GraphiQL, {
        fetcher,
        defaultEditorToolsVisibility: true,
        defaultQuery: ` + "`" + `# Welcome to Kanazawa Walk's GraphiQL.
# A few queries to try:

{
  home {
    hero { id title area }
    picks { id title }
    stories { id title minutes }
    itineraries { id title totalMinutes stops { position } }
  }
}

# Pagination (first=2, then feed nextCursor back in as after:)
# {
#   stories(first: 2) { items { id title publishedAt } nextCursor }
# }

# Search; 'rain' matches only story-rain.
# {
#   stories(query: "rain", first: 10) { items { id title tags } }
# }

# Events filtered by APP_NOW on the server.
# {
#   places(category: EVENTS) { id title startsAt endsAt }
# }
` + "`" + `
      }));
    </script>
  </body>
</html>`

func (s *Server) cors(w http.ResponseWriter) {
	if !s.Debug {
		return
	}
	w.Header().Set("Access-Control-Allow-Origin", "*")
	w.Header().Set("Access-Control-Allow-Headers", "content-type")
	w.Header().Set("Access-Control-Allow-Methods", "POST, OPTIONS")
}

type statusRec struct {
	http.ResponseWriter
	code int
}

func (s *statusRec) WriteHeader(c int) { s.code = c; s.ResponseWriter.WriteHeader(c) }

func (s *Server) logging(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		start := time.Now()
		rec := &statusRec{ResponseWriter: w, code: 200}
		next.ServeHTTP(rec, r)
		log.Printf("%s %s %d %s", r.Method, r.URL.Path, rec.code, time.Since(start))
	})
}
