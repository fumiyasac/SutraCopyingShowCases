// Package repo wraps the MySQL queries behind a small API. The rules the SDL
// implies (ordering, cursor paging, event filtering, batched child lookups)
// live here so the resolvers stay thin.
//
// SQL uses bind variables for everything the caller supplies. The one place we
// build SQL dynamically is the ids IN (...) clause, where we emit the right
// number of placeholders and still bind each id as a parameter.
package repo

import (
	"context"
	"database/sql"
	"fmt"
	"strings"
	"time"

	"github.com/kanazawawalk/backend/internal/graph/models"
)

type Repo struct {
	db *sql.DB
}

func New(db *sql.DB) *Repo { return &Repo{db: db} }

// -------------------------------------------------------------------- photos

// PhotosByIDs fetches the given photos in one query. The map lets the caller
// hydrate them in whatever order the owning aggregate requires.
func (r *Repo) PhotosByIDs(ctx context.Context, ids []string) (map[string]models.Photo, error) {
	out := map[string]models.Photo{}
	if len(ids) == 0 {
		return out, nil
	}
	ph, args := placeholders(ids)
	q := "SELECT id, asset_key, alt, caption FROM photos WHERE id IN (" + ph + ")"
	rows, err := r.db.QueryContext(ctx, q, args...)
	if err != nil {
		return nil, fmt.Errorf("PhotosByIDs: %w", err)
	}
	defer rows.Close()
	for rows.Next() {
		var p models.Photo
		var caption sql.NullString
		if err := rows.Scan(&p.ID, &p.AssetKey, &p.Alt, &caption); err != nil {
			return nil, err
		}
		if caption.Valid {
			s := caption.String
			p.Caption = &s
		}
		out[p.ID] = p
	}
	return out, rows.Err()
}

// -------------------------------------------------------------------- places

// placeRow is a shallow Place row without its photos.
type placeRow struct {
	ID       string
	Category string
	Title    string
	Area     string
	Summary  string
	Notes    sql.NullString
	IsSample bool
	StartsAt sql.NullTime
	EndsAt   sql.NullTime
}

func (r *Repo) placesByIDs(ctx context.Context, ids []string) ([]placeRow, error) {
	if len(ids) == 0 {
		return nil, nil
	}
	ph, args := placeholders(ids)
	q := `SELECT id, category, title, area, summary, notes, is_sample, starts_at, ends_at
	        FROM places WHERE id IN (` + ph + `)`
	rows, err := r.db.QueryContext(ctx, q, args...)
	if err != nil {
		return nil, fmt.Errorf("placesByIDs: %w", err)
	}
	defer rows.Close()
	var out []placeRow
	for rows.Next() {
		var p placeRow
		if err := rows.Scan(&p.ID, &p.Category, &p.Title, &p.Area, &p.Summary, &p.Notes, &p.IsSample, &p.StartsAt, &p.EndsAt); err != nil {
			return nil, err
		}
		out = append(out, p)
	}
	return out, rows.Err()
}

// PlaceByID returns nil, nil when the id is not found (distinct from error).
func (r *Repo) PlaceByID(ctx context.Context, id string) (*models.Place, error) {
	rows, err := r.placesByIDs(ctx, []string{id})
	if err != nil {
		return nil, err
	}
	if len(rows) == 0 {
		return nil, nil
	}
	places, err := r.hydratePlaces(ctx, rows)
	if err != nil {
		return nil, err
	}
	p := places[0]
	return &p, nil
}

// PlacesByCategory returns all non-event places in a category, or all events
// with ends_at > now when category == EVENTS. Non-event ordering is title ASC
// then id ASC (deterministic for the UI). Events order by starts_at ASC.
func (r *Repo) PlacesByCategory(ctx context.Context, cat models.Category, now time.Time) ([]models.Place, error) {
	var q string
	var args []any
	if cat == models.CategoryEvents {
		q = `SELECT id, category, title, area, summary, notes, is_sample, starts_at, ends_at
		       FROM places
		      WHERE category = ? AND (ends_at IS NULL OR ends_at > ?)
		      ORDER BY starts_at ASC, id ASC`
		args = []any{string(cat), now.UTC()}
	} else {
		q = `SELECT id, category, title, area, summary, notes, is_sample, starts_at, ends_at
		       FROM places WHERE category = ? ORDER BY title ASC, id ASC`
		args = []any{string(cat)}
	}
	rows, err := r.db.QueryContext(ctx, q, args...)
	if err != nil {
		return nil, fmt.Errorf("PlacesByCategory: %w", err)
	}
	defer rows.Close()
	var prs []placeRow
	for rows.Next() {
		var p placeRow
		if err := rows.Scan(&p.ID, &p.Category, &p.Title, &p.Area, &p.Summary, &p.Notes, &p.IsSample, &p.StartsAt, &p.EndsAt); err != nil {
			return nil, err
		}
		prs = append(prs, p)
	}
	if err := rows.Err(); err != nil {
		return nil, err
	}
	return r.hydratePlaces(ctx, prs)
}

// PlacesByIDs preserves the caller's order and skips unknown ids. Used for
// home.picks and for hydrating itinerary stops in one round.
func (r *Repo) PlacesByIDs(ctx context.Context, ids []string) ([]models.Place, error) {
	rows, err := r.placesByIDs(ctx, dedup(ids))
	if err != nil {
		return nil, err
	}
	hyd, err := r.hydratePlaces(ctx, rows)
	if err != nil {
		return nil, err
	}
	byID := map[string]models.Place{}
	for _, p := range hyd {
		byID[p.ID] = p
	}
	var out []models.Place
	for _, id := range ids {
		if p, ok := byID[id]; ok {
			out = append(out, p)
		}
	}
	return out, nil
}

// hydratePlaces does a single batched round-trip for photos and related
// stories so the Place list is O(1) queries, not O(n).
func (r *Repo) hydratePlaces(ctx context.Context, prs []placeRow) ([]models.Place, error) {
	if len(prs) == 0 {
		return nil, nil
	}
	ids := make([]string, len(prs))
	for i, p := range prs {
		ids[i] = p.ID
	}
	photos, err := r.photosForPlaces(ctx, ids)
	if err != nil {
		return nil, err
	}
	rel, err := r.relatedStoryIDsForPlaces(ctx, ids)
	if err != nil {
		return nil, err
	}
	out := make([]models.Place, len(prs))
	for i, pr := range prs {
		p := models.Place{
			ID:       pr.ID,
			Category: models.Category(pr.Category),
			Title:    pr.Title,
			Area:     pr.Area,
			Summary:  pr.Summary,
			IsSample: pr.IsSample,
			Photos:   photos[pr.ID],
			RelatedStoryIDs: rel[pr.ID],
		}
		if pr.Notes.Valid {
			s := pr.Notes.String
			p.Notes = &s
		}
		if pr.StartsAt.Valid {
			t := pr.StartsAt.Time
			p.StartsAt = &t
		}
		if pr.EndsAt.Valid {
			t := pr.EndsAt.Time
			p.EndsAt = &t
		}
		out[i] = p
	}
	return out, nil
}

func (r *Repo) photosForPlaces(ctx context.Context, placeIDs []string) (map[string][]models.Photo, error) {
	out := map[string][]models.Photo{}
	if len(placeIDs) == 0 {
		return out, nil
	}
	ph, args := placeholders(placeIDs)
	q := `SELECT pp.place_id, ph.id, ph.asset_key, ph.alt, ph.caption
	        FROM place_photos pp JOIN photos ph ON ph.id = pp.photo_id
	       WHERE pp.place_id IN (` + ph + `)
	       ORDER BY pp.place_id, pp.position ASC`
	rows, err := r.db.QueryContext(ctx, q, args...)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	for rows.Next() {
		var placeID string
		var p models.Photo
		var caption sql.NullString
		if err := rows.Scan(&placeID, &p.ID, &p.AssetKey, &p.Alt, &caption); err != nil {
			return nil, err
		}
		if caption.Valid {
			s := caption.String
			p.Caption = &s
		}
		out[placeID] = append(out[placeID], p)
	}
	return out, rows.Err()
}

func (r *Repo) relatedStoryIDsForPlaces(ctx context.Context, placeIDs []string) (map[string][]string, error) {
	out := map[string][]string{}
	if len(placeIDs) == 0 {
		return out, nil
	}
	ph, args := placeholders(placeIDs)
	// Direction: stories that mention a place via story_places.
	q := `SELECT sp.place_id, sp.story_id FROM story_places sp
	       WHERE sp.place_id IN (` + ph + `)
	       ORDER BY sp.place_id, sp.position ASC`
	rows, err := r.db.QueryContext(ctx, q, args...)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	for rows.Next() {
		var placeID, storyID string
		if err := rows.Scan(&placeID, &storyID); err != nil {
			return nil, err
		}
		out[placeID] = append(out[placeID], storyID)
	}
	return out, rows.Err()
}

// ------------------------------------------------------------------- stories

// StoriesFilter captures everything the `stories` query can ask for.
// LikePattern is already Normalized+Escaped; empty means "no text filter".
// IDs == nil means "all stories"; IDs != nil && len(IDs)==0 means "no match".
type StoriesFilter struct {
	LikePattern string
	IDs         []string
	First       int
	AfterPub    *time.Time
	AfterID     *string
}

// StoryRow is the shallow projection the list query returns.
type StoryRow struct {
	ID          string
	Title       string
	Summary     string
	PublishedAt time.Time
	Minutes     int
	CoverID     string
}

// ListStories enforces the ordering, cursor, pagination and
// filter-intersection rules from §06. It returns `First` or fewer rows and
// does NOT fetch children (paragraphs, tags, places). The resolver batches
// those for the exact page it ships.
func (r *Repo) ListStories(ctx context.Context, f StoriesFilter) ([]StoryRow, error) {
	if f.IDs != nil && len(f.IDs) == 0 {
		return nil, nil
	}
	var where []string
	var args []any

	if f.LikePattern != "" {
		// Title / summary / tag match. Tags are a separate table so we EXISTS.
		where = append(where,
			`(s.title LIKE ? ESCAPE '\\' OR s.summary LIKE ? ESCAPE '\\'
			  OR EXISTS (SELECT 1 FROM story_tags st WHERE st.story_id = s.id AND st.tag LIKE ? ESCAPE '\\'))`)
		args = append(args, f.LikePattern, f.LikePattern, f.LikePattern)
	}
	if f.IDs != nil {
		ids := dedup(f.IDs)
		if len(ids) > 200 {
			ids = ids[:200]
		}
		ph, a := placeholders(ids)
		where = append(where, "s.id IN ("+ph+")")
		args = append(args, a...)
	}
	// Cursor: strict `<` on the composite sort key.
	// (publishedAt DESC, id ASC): a row is "after" the cursor if
	//   publishedAt < cursor.publishedAt
	// OR publishedAt = cursor.publishedAt AND id > cursor.id
	if f.AfterPub != nil && f.AfterID != nil {
		where = append(where, "(s.published_at < ? OR (s.published_at = ? AND s.id > ?))")
		args = append(args, f.AfterPub.UTC(), f.AfterPub.UTC(), *f.AfterID)
	}

	q := `SELECT s.id, s.title, s.summary, s.published_at, s.minutes, s.cover_photo_id
	        FROM stories s`
	if len(where) > 0 {
		q += " WHERE " + strings.Join(where, " AND ")
	}
	q += " ORDER BY s.published_at DESC, s.id ASC LIMIT ?"
	args = append(args, f.First)

	rows, err := r.db.QueryContext(ctx, q, args...)
	if err != nil {
		return nil, fmt.Errorf("ListStories: %w", err)
	}
	defer rows.Close()
	var out []StoryRow
	for rows.Next() {
		var s StoryRow
		if err := rows.Scan(&s.ID, &s.Title, &s.Summary, &s.PublishedAt, &s.Minutes, &s.CoverID); err != nil {
			return nil, err
		}
		out = append(out, s)
	}
	return out, rows.Err()
}

// HydrateStories batches the four child loads for the given page.
func (r *Repo) HydrateStories(ctx context.Context, rows []StoryRow) ([]models.Story, error) {
	if len(rows) == 0 {
		return nil, nil
	}
	ids := make([]string, len(rows))
	coverIDs := make([]string, 0, len(rows))
	for i, s := range rows {
		ids[i] = s.ID
		coverIDs = append(coverIDs, s.CoverID)
	}
	// Covers + paragraph photos together to keep this O(1).
	bodies, paraPhotoIDs, err := r.paragraphsForStories(ctx, ids)
	if err != nil {
		return nil, err
	}
	tags, err := r.tagsForStories(ctx, ids)
	if err != nil {
		return nil, err
	}
	placeIDs, err := r.placeIDsForStories(ctx, ids)
	if err != nil {
		return nil, err
	}
	allPhotoIDs := append([]string{}, coverIDs...)
	allPhotoIDs = append(allPhotoIDs, paraPhotoIDs...)
	photos, err := r.PhotosByIDs(ctx, dedup(allPhotoIDs))
	if err != nil {
		return nil, err
	}

	// Pre-resolve every Place these stories link to in a single batch; without
	// this the Story.places resolver would issue one lookup per story.
	allPlaceIDs := []string{}
	for _, pids := range placeIDs {
		allPlaceIDs = append(allPlaceIDs, pids...)
	}
	placesByID := map[string]models.Place{}
	if ps, err := r.PlacesByIDs(ctx, dedup(allPlaceIDs)); err != nil {
		return nil, err
	} else {
		for _, p := range ps {
			placesByID[p.ID] = p
		}
	}

	out := make([]models.Story, len(rows))
	for i, s := range rows {
		story := models.Story{
			ID:          s.ID,
			Title:       s.Title,
			Summary:     s.Summary,
			PublishedAt: s.PublishedAt,
			Minutes:     s.Minutes,
			Tags:        tags[s.ID],
			Cover:       photos[s.CoverID],
			PlaceIDs:    placeIDs[s.ID],
		}
		for _, par := range bodies[s.ID] {
			p := models.Paragraph{Position: par.Position, Text: par.Text}
			if par.PhotoID != nil {
				ph := photos[*par.PhotoID]
				p.Photo = &ph
			}
			story.Body = append(story.Body, p)
		}
		for _, pid := range placeIDs[s.ID] {
			if p, ok := placesByID[pid]; ok {
				story.Places = append(story.Places, p)
			}
		}
		out[i] = story
	}
	return out, nil
}

type paraRow struct {
	Position int
	Text     string
	PhotoID  *string
}

func (r *Repo) paragraphsForStories(ctx context.Context, storyIDs []string) (map[string][]paraRow, []string, error) {
	out := map[string][]paraRow{}
	if len(storyIDs) == 0 {
		return out, nil, nil
	}
	ph, args := placeholders(storyIDs)
	q := `SELECT story_id, position, body_text, photo_id FROM story_paragraphs
	       WHERE story_id IN (` + ph + `) ORDER BY story_id, position`
	rows, err := r.db.QueryContext(ctx, q, args...)
	if err != nil {
		return nil, nil, err
	}
	defer rows.Close()
	var photoIDs []string
	for rows.Next() {
		var sid string
		var p paraRow
		var photoID sql.NullString
		if err := rows.Scan(&sid, &p.Position, &p.Text, &photoID); err != nil {
			return nil, nil, err
		}
		if photoID.Valid {
			s := photoID.String
			p.PhotoID = &s
			photoIDs = append(photoIDs, s)
		}
		out[sid] = append(out[sid], p)
	}
	return out, photoIDs, rows.Err()
}

func (r *Repo) tagsForStories(ctx context.Context, storyIDs []string) (map[string][]string, error) {
	out := map[string][]string{}
	if len(storyIDs) == 0 {
		return out, nil
	}
	ph, args := placeholders(storyIDs)
	q := `SELECT story_id, tag FROM story_tags WHERE story_id IN (` + ph + `) ORDER BY story_id, position`
	rows, err := r.db.QueryContext(ctx, q, args...)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	for rows.Next() {
		var sid, tag string
		if err := rows.Scan(&sid, &tag); err != nil {
			return nil, err
		}
		out[sid] = append(out[sid], tag)
	}
	return out, rows.Err()
}

func (r *Repo) placeIDsForStories(ctx context.Context, storyIDs []string) (map[string][]string, error) {
	out := map[string][]string{}
	if len(storyIDs) == 0 {
		return out, nil
	}
	ph, args := placeholders(storyIDs)
	q := `SELECT story_id, place_id FROM story_places WHERE story_id IN (` + ph + `) ORDER BY story_id, position`
	rows, err := r.db.QueryContext(ctx, q, args...)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	for rows.Next() {
		var sid, pid string
		if err := rows.Scan(&sid, &pid); err != nil {
			return nil, err
		}
		out[sid] = append(out[sid], pid)
	}
	return out, rows.Err()
}

// StoriesByIDs is used to hydrate relatedStories (Place.relatedStories) and
// home.stories. Unknown ids are dropped and the caller's order is preserved.
func (r *Repo) StoriesByIDs(ctx context.Context, ids []string) ([]models.Story, error) {
	ids = dedup(ids)
	if len(ids) == 0 {
		return nil, nil
	}
	ph, args := placeholders(ids)
	q := `SELECT id, title, summary, published_at, minutes, cover_photo_id FROM stories
	       WHERE id IN (` + ph + `) ORDER BY published_at DESC, id ASC`
	rows, err := r.db.QueryContext(ctx, q, args...)
	if err != nil {
		return nil, fmt.Errorf("StoriesByIDs: %w", err)
	}
	defer rows.Close()
	var srs []StoryRow
	for rows.Next() {
		var s StoryRow
		if err := rows.Scan(&s.ID, &s.Title, &s.Summary, &s.PublishedAt, &s.Minutes, &s.CoverID); err != nil {
			return nil, err
		}
		srs = append(srs, s)
	}
	if err := rows.Err(); err != nil {
		return nil, err
	}
	return r.HydrateStories(ctx, srs)
}

// --------------------------------------------------------------- itineraries

type stopRow struct {
	ItineraryID string
	Position    int
	PlaceID     string
	StayMinutes int
	NextMinutes int
	NextMode    sql.NullString
}

func (r *Repo) Itineraries(ctx context.Context) ([]models.Itinerary, error) {
	return r.itinerariesWhere(ctx, "", nil)
}

func (r *Repo) ItineraryByID(ctx context.Context, id string) (*models.Itinerary, error) {
	its, err := r.itinerariesWhere(ctx, "WHERE id = ?", []any{id})
	if err != nil {
		return nil, err
	}
	if len(its) == 0 {
		return nil, nil
	}
	return &its[0], nil
}

func (r *Repo) ItinerariesByIDs(ctx context.Context, ids []string) ([]models.Itinerary, error) {
	ids = dedup(ids)
	if len(ids) == 0 {
		return nil, nil
	}
	ph, args := placeholders(ids)
	its, err := r.itinerariesWhere(ctx, "WHERE id IN ("+ph+")", args)
	if err != nil {
		return nil, err
	}
	// Preserve caller order.
	byID := map[string]models.Itinerary{}
	for _, it := range its {
		byID[it.ID] = it
	}
	out := make([]models.Itinerary, 0, len(ids))
	for _, id := range ids {
		if it, ok := byID[id]; ok {
			out = append(out, it)
		}
	}
	return out, nil
}

func (r *Repo) itinerariesWhere(ctx context.Context, whereClause string, args []any) ([]models.Itinerary, error) {
	q := "SELECT id, title, summary, cover_photo_id FROM itineraries " + whereClause + " ORDER BY id ASC"
	rows, err := r.db.QueryContext(ctx, q, args...)
	if err != nil {
		return nil, fmt.Errorf("itineraries: %w", err)
	}
	type base struct {
		ID, Title, Summary, Cover string
	}
	var bases []base
	for rows.Next() {
		var b base
		if err := rows.Scan(&b.ID, &b.Title, &b.Summary, &b.Cover); err != nil {
			rows.Close()
			return nil, err
		}
		bases = append(bases, b)
	}
	rows.Close()
	if err := rows.Err(); err != nil {
		return nil, err
	}
	if len(bases) == 0 {
		return nil, nil
	}
	ids := make([]string, len(bases))
	coverIDs := make([]string, 0, len(bases))
	for i, b := range bases {
		ids[i] = b.ID
		coverIDs = append(coverIDs, b.Cover)
	}

	stops, placeIDs, err := r.stopsForItineraries(ctx, ids)
	if err != nil {
		return nil, err
	}
	photos, err := r.PhotosByIDs(ctx, dedup(coverIDs))
	if err != nil {
		return nil, err
	}
	placesList, err := r.PlacesByIDs(ctx, placeIDs)
	if err != nil {
		return nil, err
	}
	placeByID := map[string]models.Place{}
	for _, p := range placesList {
		placeByID[p.ID] = p
	}

	out := make([]models.Itinerary, 0, len(bases))
	for _, b := range bases {
		it := models.Itinerary{
			ID: b.ID, Title: b.Title, Summary: b.Summary, Cover: photos[b.Cover],
		}
		total := 0
		for _, s := range stops[b.ID] {
			total += s.StayMinutes + s.NextMinutes
			stp := models.Stop{
				Position: s.Position, Place: placeByID[s.PlaceID],
				StayMinutes: s.StayMinutes, NextMinutes: s.NextMinutes,
			}
			if s.NextMode.Valid {
				m := models.TravelMode(s.NextMode.String)
				stp.NextMode = &m
			}
			it.Stops = append(it.Stops, stp)
		}
		it.TotalMinutes = total
		out = append(out, it)
	}
	return out, nil
}

func (r *Repo) stopsForItineraries(ctx context.Context, ids []string) (map[string][]stopRow, []string, error) {
	out := map[string][]stopRow{}
	if len(ids) == 0 {
		return out, nil, nil
	}
	ph, args := placeholders(ids)
	q := `SELECT itinerary_id, position, place_id, stay_minutes, next_minutes, next_mode
	        FROM itinerary_stops WHERE itinerary_id IN (` + ph + `)
	       ORDER BY itinerary_id, position ASC`
	rows, err := r.db.QueryContext(ctx, q, args...)
	if err != nil {
		return nil, nil, err
	}
	defer rows.Close()
	var placeIDs []string
	for rows.Next() {
		var s stopRow
		if err := rows.Scan(&s.ItineraryID, &s.Position, &s.PlaceID, &s.StayMinutes, &s.NextMinutes, &s.NextMode); err != nil {
			return nil, nil, err
		}
		out[s.ItineraryID] = append(out[s.ItineraryID], s)
		placeIDs = append(placeIDs, s.PlaceID)
	}
	return out, placeIDs, rows.Err()
}

// ----------------------------------------------------------------- home_slots

// HomeRefs returns the raw ids for each home slot in position order.
func (r *Repo) HomeRefs(ctx context.Context) (hero string, picks, stories, itineraries []string, err error) {
	q := `SELECT slot, position, ref_id FROM home_slots ORDER BY slot, position`
	rows, err := r.db.QueryContext(ctx, q)
	if err != nil {
		return "", nil, nil, nil, err
	}
	defer rows.Close()
	for rows.Next() {
		var slot, ref string
		var pos int
		if err := rows.Scan(&slot, &pos, &ref); err != nil {
			return "", nil, nil, nil, err
		}
		switch slot {
		case "HERO":
			hero = ref
		case "PICK":
			picks = append(picks, ref)
		case "STORY":
			stories = append(stories, ref)
		case "ITINERARY":
			itineraries = append(itineraries, ref)
		}
	}
	return hero, picks, stories, itineraries, rows.Err()
}

// ------------------------------------------------------------------- helpers

func placeholders(args []string) (string, []any) {
	parts := make([]string, len(args))
	a := make([]any, len(args))
	for i, s := range args {
		parts[i] = "?"
		a[i] = s
	}
	return strings.Join(parts, ","), a
}

func dedup(xs []string) []string {
	seen := map[string]bool{}
	out := make([]string, 0, len(xs))
	for _, s := range xs {
		if !seen[s] {
			seen[s] = true
			out = append(out, s)
		}
	}
	return out
}
