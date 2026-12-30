// Package graph serves the GraphQL API described by ../../graphql/schema.graphqls.
//
// gqlgen is normally the generator of choice (spec §06 names it). This lane
// deliberately uses a hand-rolled executor so the backend has no generated
// code to vendor or regenerate. gqlparser/v2 (which gqlgen also uses) still
// validates incoming queries against the SDL, so unknown fields, wrong
// argument types, and malformed selection sets fail with proper GraphQL
// errors. Resolvers walk the selection set and build a plain map response.
package graph

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"sort"
	"time"

	"github.com/vektah/gqlparser/v2"
	"github.com/vektah/gqlparser/v2/ast"
	"github.com/vektah/gqlparser/v2/gqlerror"
	"github.com/vektah/gqlparser/v2/parser"
	"github.com/vektah/gqlparser/v2/validator"

	"github.com/kanazawawalk/backend/internal/clock"
	"github.com/kanazawawalk/backend/internal/graph/models"
	"github.com/kanazawawalk/backend/internal/repo"
	"github.com/kanazawawalk/backend/internal/search"
)

const (
	// Spec §06: stories.first ∈ [1, 30].
	MinFirst = 1
	MaxFirst = 30
	// A coarse upper bound to protect the server from unbounded relatedStories
	// nesting (spec §06 "query complexity limit"). This is intentionally
	// simple; a more precise algorithm can replace it later.
	MaxDepth = 10
)

var ErrBadInput = errors.New("BAD_USER_INPUT")

type Resolver struct {
	Repo   *repo.Repo
	Clock  *clock.Clock
	schema *ast.Schema
}

// NewResolver parses the SDL once and keeps it; every incoming query is
// validated against this schema.
func NewResolver(r *repo.Repo, clk *clock.Clock, sdl string) (*Resolver, error) {
	schema, err := gqlparser.LoadSchema(&ast.Source{Name: "schema.graphqls", Input: sdl})
	if err != nil {
		return nil, fmt.Errorf("load schema: %w", err)
	}
	return &Resolver{Repo: r, Clock: clk, schema: schema}, nil
}

// Request is the POST /graphql body.
type Request struct {
	Query         string                 `json:"query"`
	OperationName string                 `json:"operationName"`
	Variables     map[string]interface{} `json:"variables"`
}

// Response mirrors the GraphQL over HTTP spec just enough for our clients.
type Response struct {
	Data   interface{}     `json:"data,omitempty"`
	Errors gqlerror.List   `json:"errors,omitempty"`
}

// Execute parses, validates and runs the query. It never returns a non-nil
// error — all failures are reported inside Response.Errors so the HTTP layer
// can always answer 200 for a well-formed GraphQL document.
func (r *Resolver) Execute(ctx context.Context, req Request) Response {
	if req.Query == "" {
		return errResponse(gqlerror.Errorf("query is empty"))
	}
	doc, parseErr := parser.ParseQuery(&ast.Source{Name: "query", Input: req.Query})
	if parseErr != nil {
		if g, ok := parseErr.(*gqlerror.Error); ok {
			return errResponse(g)
		}
		return errResponse(gqlerror.Errorf("%v", parseErr))
	}
	// Run the standard validator (type checking, required args, unknown fields…)
	if errs := validator.Validate(r.schema, doc); len(errs) > 0 {
		return Response{Errors: errs}
	}
	op := findOperation(doc, req.OperationName)
	if op == nil {
		return errResponse(gqlerror.Errorf("no operation to execute"))
	}
	if op.Operation != ast.Query {
		return errResponse(gqlerror.Errorf("only queries are supported"))
	}
	if depth(op.SelectionSet) > MaxDepth {
		return errResponse(withCode(gqlerror.Errorf("query too deep"), "QUERY_TOO_DEEP"))
	}
	data, errs := r.resolveSelectionSet(ctx, op.SelectionSet, req.Variables, &rootValue{})
	return Response{Data: data, Errors: errs}
}

func findOperation(doc *ast.QueryDocument, name string) *ast.OperationDefinition {
	for _, op := range doc.Operations {
		if name == "" || op.Name == name {
			return op
		}
	}
	return nil
}

// depth is a cheap selection-depth counter. Fragments are expanded shallowly
// because the validator has already expanded types; we only care about
// nested object fields.
func depth(sel ast.SelectionSet) int {
	best := 0
	for _, s := range sel {
		switch v := s.(type) {
		case *ast.Field:
			d := 1 + depth(v.SelectionSet)
			if d > best {
				best = d
			}
		case *ast.InlineFragment:
			d := depth(v.SelectionSet)
			if d > best {
				best = d
			}
		case *ast.FragmentSpread:
			if v.Definition != nil {
				d := depth(v.Definition.SelectionSet)
				if d > best {
					best = d
				}
			}
		}
	}
	return best
}

// rootValue is the implicit parent of every top-level Query field. It carries
// nothing; it's just a marker so resolveSelectionSet can be recursive.
type rootValue struct{}

// resolveSelectionSet walks the selection set and dispatches each field by
// type and name. Every entry adds to a map keyed by alias-or-name so GraphQL
// aliases work out of the box.
func (r *Resolver) resolveSelectionSet(ctx context.Context, sel ast.SelectionSet, vars map[string]any, parent any) (map[string]any, gqlerror.List) {
	out := map[string]any{}
	var errs gqlerror.List
	for _, s := range sel {
		switch v := s.(type) {
		case *ast.Field:
			key := v.Alias
			if key == "" {
				key = v.Name
			}
			val, es := r.resolveField(ctx, v, vars, parent)
			errs = append(errs, es...)
			out[key] = val
		case *ast.InlineFragment:
			if v.TypeCondition == "" || typeMatches(parent, v.TypeCondition) {
				inner, es := r.resolveSelectionSet(ctx, v.SelectionSet, vars, parent)
				errs = append(errs, es...)
				for k, val := range inner {
					out[k] = val
				}
			}
		case *ast.FragmentSpread:
			if v.Definition != nil && (v.Definition.TypeCondition == "" || typeMatches(parent, v.Definition.TypeCondition)) {
				inner, es := r.resolveSelectionSet(ctx, v.Definition.SelectionSet, vars, parent)
				errs = append(errs, es...)
				for k, val := range inner {
					out[k] = val
				}
			}
		}
	}
	return out, errs
}

// typeMatches is intentionally lax — our schema has no unions or interfaces,
// so a fragment either matches the current type exactly or we would have
// failed validation. We always accept.
func typeMatches(_ any, _ string) bool { return true }

// resolveField is the big switch. It handles both top-level Query fields and
// field access on the known object types.
func (r *Resolver) resolveField(ctx context.Context, f *ast.Field, vars map[string]any, parent any) (any, gqlerror.List) {
	switch p := parent.(type) {
	case *rootValue:
		return r.resolveRoot(ctx, f, vars)
	case models.Home:
		return r.resolveHomeField(ctx, f, vars, p)
	case models.Place:
		return r.resolvePlaceField(ctx, f, vars, p)
	case models.Story:
		return r.resolveStoryField(ctx, f, vars, p)
	case models.Photo:
		return r.resolvePhotoField(f, p), nil
	case models.Paragraph:
		return r.resolveParagraphField(ctx, f, vars, p)
	case models.Itinerary:
		return r.resolveItineraryField(ctx, f, vars, p)
	case models.Stop:
		return r.resolveStopField(ctx, f, vars, p)
	case models.StoryPage:
		return r.resolveStoryPageField(ctx, f, vars, p)
	}
	return nil, gqlerror.List{gqlerror.Errorf("unexpected parent type %T for field %s", parent, f.Name)}
}

// ------------------------------------------------------------------ root ---

func (r *Resolver) resolveRoot(ctx context.Context, f *ast.Field, vars map[string]any) (any, gqlerror.List) {
	switch f.Name {
	case "home":
		h, err := r.Home(ctx)
		if err != nil {
			return nil, gqlerror.List{gqlerror.Errorf("home: %v", err)}
		}
		return r.resolveSelectionSet(ctx, f.SelectionSet, vars, h)

	case "places":
		catArg, err := coerceStringArg(f, vars, "category")
		if err != nil {
			return nil, gqlerror.List{err}
		}
		cat := models.Category(catArg)
		if !cat.Valid() {
			return nil, gqlerror.List{withCode(gqlerror.Errorf("unknown category %q", catArg), "BAD_USER_INPUT")}
		}
		list, err2 := r.Repo.PlacesByCategory(ctx, cat, r.Clock.Now())
		if err2 != nil {
			return nil, gqlerror.List{gqlerror.Errorf("places: %v", err2)}
		}
		return r.resolveList(ctx, f, vars, placeAnySlice(list))

	case "place":
		id, err := coerceStringArg(f, vars, "id")
		if err != nil {
			return nil, gqlerror.List{err}
		}
		p, err2 := r.Repo.PlaceByID(ctx, id)
		if err2 != nil {
			return nil, gqlerror.List{gqlerror.Errorf("place: %v", err2)}
		}
		if p == nil {
			return nil, nil
		}
		return r.resolveSelectionSet(ctx, f.SelectionSet, vars, *p)

	case "stories":
		page, gerr := r.Stories(ctx, f, vars)
		if gerr != nil {
			return nil, gqlerror.List{gerr}
		}
		return r.resolveSelectionSet(ctx, f.SelectionSet, vars, page)

	case "story":
		id, err := coerceStringArg(f, vars, "id")
		if err != nil {
			return nil, gqlerror.List{err}
		}
		list, err2 := r.Repo.StoriesByIDs(ctx, []string{id})
		if err2 != nil {
			return nil, gqlerror.List{gqlerror.Errorf("story: %v", err2)}
		}
		if len(list) == 0 {
			return nil, nil
		}
		return r.resolveSelectionSet(ctx, f.SelectionSet, vars, list[0])

	case "itineraries":
		list, err := r.Repo.Itineraries(ctx)
		if err != nil {
			return nil, gqlerror.List{gqlerror.Errorf("itineraries: %v", err)}
		}
		return r.resolveList(ctx, f, vars, itinAnySlice(list))

	case "itinerary":
		id, err := coerceStringArg(f, vars, "id")
		if err != nil {
			return nil, gqlerror.List{err}
		}
		it, err2 := r.Repo.ItineraryByID(ctx, id)
		if err2 != nil {
			return nil, gqlerror.List{gqlerror.Errorf("itinerary: %v", err2)}
		}
		if it == nil {
			return nil, nil
		}
		return r.resolveSelectionSet(ctx, f.SelectionSet, vars, *it)
	}
	return nil, gqlerror.List{gqlerror.Errorf("unknown query field %q", f.Name)}
}

// Home fetches the four slots. picks and events respect the event filter.
func (r *Resolver) Home(ctx context.Context) (models.Home, error) {
	var h models.Home
	hero, picks, storyIDs, itinIDs, err := r.Repo.HomeRefs(ctx)
	if err != nil {
		return h, err
	}
	if hero != "" {
		p, err := r.Repo.PlaceByID(ctx, hero)
		if err != nil {
			return h, err
		}
		if p != nil {
			h.Hero = *p
		}
	}
	allPicks, err := r.Repo.PlacesByIDs(ctx, picks)
	if err != nil {
		return h, err
	}
	// Spec §06: events with ends_at <= now drop out of home.picks.
	now := r.Clock.Now()
	for _, p := range allPicks {
		if p.Category == models.CategoryEvents && p.EndsAt != nil && !p.EndsAt.After(now) {
			continue
		}
		h.Picks = append(h.Picks, p)
	}
	// Stories: newest first (home_slots carries explicit order).
	stories, err := r.Repo.StoriesByIDs(ctx, storyIDs)
	if err != nil {
		return h, err
	}
	// Re-sort by publishedAt desc then id asc so home honours the global rule,
	// but preserve the home_slots pick set.
	sort.Slice(stories, func(i, j int) bool {
		if !stories[i].PublishedAt.Equal(stories[j].PublishedAt) {
			return stories[i].PublishedAt.After(stories[j].PublishedAt)
		}
		return stories[i].ID < stories[j].ID
	})
	h.Stories = stories
	its, err := r.Repo.ItinerariesByIDs(ctx, itinIDs)
	if err != nil {
		return h, err
	}
	h.Itineraries = its
	return h, nil
}

// Stories implements the paginated search. The repo stays dumb; the rules
// (normalization, cap, cursor decode, intersection semantics) live here.
func (r *Resolver) Stories(ctx context.Context, f *ast.Field, vars map[string]any) (models.StoryPage, *gqlerror.Error) {
	var page models.StoryPage

	qRaw, _ := optionalString(f, vars, "query")
	ids, hasIDs, idsErr := optionalIDList(f, vars, "ids")
	if idsErr != nil {
		return page, idsErr
	}
	// `stories.first` is Int! = 10 per SDL.
	firstRaw, err := coerceIntArg(f, vars, "first")
	if err != nil {
		return page, err
	}
	after, _ := optionalString(f, vars, "after")

	// --- input validation --------------------------------------------------
	if len(qRaw) > search.MaxQueryLen {
		return page, withCode(gqlerror.Errorf("query longer than %d characters", search.MaxQueryLen), "BAD_USER_INPUT")
	}
	if firstRaw < MinFirst || firstRaw > MaxFirst {
		return page, withCode(gqlerror.Errorf("first must be between %d and %d", MinFirst, MaxFirst), "BAD_USER_INPUT")
	}

	// --- filter assembly ---------------------------------------------------
	filter := repo.StoriesFilter{First: firstRaw + 1} // +1 to detect "more pages"
	normalized := search.Normalize(qRaw)
	if normalized != "" {
		filter.LikePattern = search.LikePattern(normalized)
	}
	if hasIDs {
		// Preserve nil vs [] semantics: nil = all, [] = none.
		filter.IDs = ids
	}
	if after != "" {
		c, err := DecodeCursor(after)
		if err != nil {
			return page, withCode(gqlerror.Errorf("invalid cursor"), "BAD_USER_INPUT")
		}
		p := c.PublishedAt
		id := c.ID
		filter.AfterPub = &p
		filter.AfterID = &id
	}

	rows, err2 := r.Repo.ListStories(ctx, filter)
	if err2 != nil {
		return page, gqlerror.Errorf("stories: %v", err2)
	}

	// Determine next cursor.
	if len(rows) > firstRaw {
		last := rows[firstRaw-1]
		c := EncodeCursor(last.PublishedAt, last.ID)
		page.NextCursor = &c
		rows = rows[:firstRaw]
	}

	stories, err3 := r.Repo.HydrateStories(ctx, rows)
	if err3 != nil {
		return page, gqlerror.Errorf("stories hydrate: %v", err3)
	}
	page.Items = stories
	return page, nil
}

// --------------------------------------------------------------- Home type

func (r *Resolver) resolveHomeField(ctx context.Context, f *ast.Field, vars map[string]any, h models.Home) (any, gqlerror.List) {
	switch f.Name {
	case "hero":
		return r.resolveSelectionSet(ctx, f.SelectionSet, vars, h.Hero)
	case "picks":
		return r.resolveList(ctx, f, vars, placeAnySlice(h.Picks))
	case "stories":
		return r.resolveList(ctx, f, vars, storyAnySlice(h.Stories))
	case "itineraries":
		return r.resolveList(ctx, f, vars, itinAnySlice(h.Itineraries))
	case "__typename":
		return "Home", nil
	}
	return nil, gqlerror.List{gqlerror.Errorf("Home.%s", f.Name)}
}

// -------------------------------------------------------------- Place type

func (r *Resolver) resolvePlaceField(ctx context.Context, f *ast.Field, vars map[string]any, p models.Place) (any, gqlerror.List) {
	switch f.Name {
	case "id":
		return p.ID, nil
	case "category":
		return string(p.Category), nil
	case "title":
		return p.Title, nil
	case "area":
		return p.Area, nil
	case "summary":
		return p.Summary, nil
	case "notes":
		if p.Notes == nil {
			return nil, nil
		}
		return *p.Notes, nil
	case "isSample":
		return p.IsSample, nil
	case "photos":
		return r.resolveList(ctx, f, vars, photoAnySlice(p.Photos))
	case "startsAt":
		s := formatDateTime(p.StartsAt)
		if s == nil {
			return nil, nil
		}
		return *s, nil
	case "endsAt":
		s := formatDateTime(p.EndsAt)
		if s == nil {
			return nil, nil
		}
		return *s, nil
	case "relatedStories":
		list, err := r.Repo.StoriesByIDs(ctx, p.RelatedStoryIDs)
		if err != nil {
			return nil, gqlerror.List{gqlerror.Errorf("relatedStories: %v", err)}
		}
		return r.resolveList(ctx, f, vars, storyAnySlice(list))
	case "__typename":
		return "Place", nil
	}
	return nil, gqlerror.List{gqlerror.Errorf("Place.%s unknown", f.Name)}
}

// -------------------------------------------------------------- Story type

func (r *Resolver) resolveStoryField(ctx context.Context, f *ast.Field, vars map[string]any, s models.Story) (any, gqlerror.List) {
	switch f.Name {
	case "id":
		return s.ID, nil
	case "title":
		return s.Title, nil
	case "summary":
		return s.Summary, nil
	case "publishedAt":
		return s.PublishedAt.UTC().Format(time.RFC3339), nil
	case "minutes":
		return s.Minutes, nil
	case "tags":
		return s.Tags, nil
	case "cover":
		return r.resolveSelectionSet(ctx, f.SelectionSet, vars, s.Cover)
	case "body":
		return r.resolveList(ctx, f, vars, paragraphAnySlice(s.Body))
	case "places":
		// HydrateStories pre-fetches these in one batched round, so the
		// resolver never issues a per-story place lookup.
		return r.resolveList(ctx, f, vars, placeAnySlice(s.Places))
	case "__typename":
		return "Story", nil
	}
	return nil, gqlerror.List{gqlerror.Errorf("Story.%s unknown", f.Name)}
}

// -------------------------------------------------------------- Photo type

func (r *Resolver) resolvePhotoField(f *ast.Field, p models.Photo) any {
	switch f.Name {
	case "id":
		return p.ID
	case "assetKey":
		return p.AssetKey
	case "alt":
		return p.Alt
	case "caption":
		if p.Caption == nil {
			return nil
		}
		return *p.Caption
	case "__typename":
		return "Photo"
	}
	return nil
}

// ---------------------------------------------------------- Paragraph type

func (r *Resolver) resolveParagraphField(ctx context.Context, f *ast.Field, vars map[string]any, p models.Paragraph) (any, gqlerror.List) {
	switch f.Name {
	case "position":
		return p.Position, nil
	case "text":
		return p.Text, nil
	case "photo":
		if p.Photo == nil {
			return nil, nil
		}
		return r.resolveSelectionSet(ctx, f.SelectionSet, vars, *p.Photo)
	case "__typename":
		return "Paragraph", nil
	}
	return nil, gqlerror.List{gqlerror.Errorf("Paragraph.%s unknown", f.Name)}
}

// ---------------------------------------------------------- Itinerary type

func (r *Resolver) resolveItineraryField(ctx context.Context, f *ast.Field, vars map[string]any, it models.Itinerary) (any, gqlerror.List) {
	switch f.Name {
	case "id":
		return it.ID, nil
	case "title":
		return it.Title, nil
	case "summary":
		return it.Summary, nil
	case "cover":
		return r.resolveSelectionSet(ctx, f.SelectionSet, vars, it.Cover)
	case "totalMinutes":
		return it.TotalMinutes, nil
	case "stops":
		return r.resolveList(ctx, f, vars, stopAnySlice(it.Stops))
	case "__typename":
		return "Itinerary", nil
	}
	return nil, gqlerror.List{gqlerror.Errorf("Itinerary.%s unknown", f.Name)}
}

// -------------------------------------------------------------- Stop type

func (r *Resolver) resolveStopField(ctx context.Context, f *ast.Field, vars map[string]any, s models.Stop) (any, gqlerror.List) {
	switch f.Name {
	case "position":
		return s.Position, nil
	case "place":
		return r.resolveSelectionSet(ctx, f.SelectionSet, vars, s.Place)
	case "stayMinutes":
		return s.StayMinutes, nil
	case "nextMinutes":
		return s.NextMinutes, nil
	case "nextMode":
		if s.NextMode == nil {
			return nil, nil
		}
		return string(*s.NextMode), nil
	case "__typename":
		return "Stop", nil
	}
	return nil, gqlerror.List{gqlerror.Errorf("Stop.%s unknown", f.Name)}
}

// ---------------------------------------------------------- StoryPage type

func (r *Resolver) resolveStoryPageField(ctx context.Context, f *ast.Field, vars map[string]any, sp models.StoryPage) (any, gqlerror.List) {
	switch f.Name {
	case "items":
		return r.resolveList(ctx, f, vars, storyAnySlice(sp.Items))
	case "nextCursor":
		if sp.NextCursor == nil {
			return nil, nil
		}
		return *sp.NextCursor, nil
	case "__typename":
		return "StoryPage", nil
	}
	return nil, gqlerror.List{gqlerror.Errorf("StoryPage.%s unknown", f.Name)}
}

// -------------------------------------------------------------- list helper

// resolveList walks each element through the field's SelectionSet. It is the
// only place that enforces "each element must materialize or fail", so a bad
// element bubbles up as an error list entry rather than crashing the server.
func (r *Resolver) resolveList(ctx context.Context, f *ast.Field, vars map[string]any, parents []any) (any, gqlerror.List) {
	var errs gqlerror.List
	out := make([]any, 0, len(parents))
	for _, p := range parents {
		v, es := r.resolveSelectionSet(ctx, f.SelectionSet, vars, p)
		errs = append(errs, es...)
		out = append(out, v)
	}
	return out, errs
}

// ---------------------------------------------------------------- helpers --

func formatDateTime(t *time.Time) *string {
	if t == nil {
		return nil
	}
	// Preserve the stored UTC instant. Clients know how to localize.
	s := t.UTC().Format(time.RFC3339)
	return &s
}

func errResponse(errs ...*gqlerror.Error) Response {
	return Response{Errors: errs}
}

func withCode(err *gqlerror.Error, code string) *gqlerror.Error {
	if err.Extensions == nil {
		err.Extensions = map[string]interface{}{}
	}
	err.Extensions["code"] = code
	return err
}

// --- argument coercion ------------------------------------------------------

func coerceStringArg(f *ast.Field, vars map[string]any, name string) (string, *gqlerror.Error) {
	v, ok := rawArg(f, vars, name)
	if !ok {
		return "", gqlerror.Errorf("missing required argument %s", name)
	}
	s, ok := v.(string)
	if !ok {
		return "", gqlerror.Errorf("%s must be a string", name)
	}
	return s, nil
}

func coerceIntArg(f *ast.Field, vars map[string]any, name string) (int, *gqlerror.Error) {
	v, ok := rawArg(f, vars, name)
	if !ok {
		// Use the default from the SDL (`first: Int! = 10`). The validator
		// usually applies it, but if the caller omits the argument the value
		// won't be in the AST. We fall through to the SDL default.
		return 10, nil
	}
	switch n := v.(type) {
	case int:
		return n, nil
	case int64:
		return int(n), nil
	case float64:
		return int(n), nil
	case json.Number:
		i, err := n.Int64()
		if err != nil {
			return 0, gqlerror.Errorf("%s must be an int", name)
		}
		return int(i), nil
	}
	return 0, gqlerror.Errorf("%s must be an int", name)
}

func optionalString(f *ast.Field, vars map[string]any, name string) (string, bool) {
	v, ok := rawArg(f, vars, name)
	if !ok || v == nil {
		return "", false
	}
	if s, ok := v.(string); ok {
		return s, true
	}
	return "", false
}

func optionalIDList(f *ast.Field, vars map[string]any, name string) ([]string, bool, *gqlerror.Error) {
	a := f.Arguments.ForName(name)
	if a == nil {
		return nil, false, nil
	}
	v, err := a.Value.Value(vars)
	if err != nil {
		return nil, false, gqlerror.Errorf("%s: %v", name, err)
	}
	if v == nil {
		return nil, false, nil
	}
	list, ok := v.([]any)
	if !ok {
		return nil, false, gqlerror.Errorf("%s must be a list", name)
	}
	out := make([]string, 0, len(list))
	for _, x := range list {
		s, ok := x.(string)
		if !ok {
			return nil, false, gqlerror.Errorf("%s elements must be IDs", name)
		}
		out = append(out, s)
	}
	return out, true, nil
}

func rawArg(f *ast.Field, vars map[string]any, name string) (any, bool) {
	a := f.Arguments.ForName(name)
	if a == nil {
		return nil, false
	}
	v, err := a.Value.Value(vars)
	if err != nil {
		return nil, false
	}
	return v, v != nil
}

// --- type → []any adapters --------------------------------------------------

func placeAnySlice(xs []models.Place) []any {
	out := make([]any, len(xs))
	for i, v := range xs {
		out[i] = v
	}
	return out
}
func storyAnySlice(xs []models.Story) []any {
	out := make([]any, len(xs))
	for i, v := range xs {
		out[i] = v
	}
	return out
}
func itinAnySlice(xs []models.Itinerary) []any {
	out := make([]any, len(xs))
	for i, v := range xs {
		out[i] = v
	}
	return out
}
func photoAnySlice(xs []models.Photo) []any {
	out := make([]any, len(xs))
	for i, v := range xs {
		out[i] = v
	}
	return out
}
func paragraphAnySlice(xs []models.Paragraph) []any {
	out := make([]any, len(xs))
	for i, v := range xs {
		out[i] = v
	}
	return out
}
func stopAnySlice(xs []models.Stop) []any {
	out := make([]any, len(xs))
	for i, v := range xs {
		out[i] = v
	}
	return out
}
