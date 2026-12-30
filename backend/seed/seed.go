package seed

import (
	"context"
	"database/sql"
	"fmt"
	"strings"
	"time"
)

// Apply writes fx into db idempotently. Rows are upserted with
// INSERT ... ON DUPLICATE KEY UPDATE and child tables are replaced
// in-transaction (DELETE + INSERT) so a second run yields identical row
// counts. The caller passes a context so long-running seeds can be aborted.
//
// Timezone handling: fixture datetimes carry +09:00; we convert to UTC here
// and the DB column is DATETIME(3).
func Apply(ctx context.Context, db *sql.DB, fx *Fixture) error {
	tx, err := db.BeginTx(ctx, nil)
	if err != nil {
		return fmt.Errorf("begin: %w", err)
	}
	defer func() { _ = tx.Rollback() }()

	// Order matters because of FKs: photos → places → place_photos →
	// stories → story_* → itineraries → itinerary_stops → home_slots.
	if err := upsertPhotos(ctx, tx, fx.Photos); err != nil {
		return err
	}
	if err := upsertPlaces(ctx, tx, fx.Places); err != nil {
		return err
	}
	if err := replacePlacePhotos(ctx, tx, fx.Places); err != nil {
		return err
	}
	if err := upsertStories(ctx, tx, fx.Stories); err != nil {
		return err
	}
	if err := replaceStoryChildren(ctx, tx, fx.Stories); err != nil {
		return err
	}
	if err := upsertItineraries(ctx, tx, fx.Itineraries); err != nil {
		return err
	}
	if err := replaceItineraryStops(ctx, tx, fx.Itineraries); err != nil {
		return err
	}
	if err := replaceHomeSlots(ctx, tx, fx.Home); err != nil {
		return err
	}

	if err := tx.Commit(); err != nil {
		return fmt.Errorf("commit: %w", err)
	}
	return nil
}

func upsertPhotos(ctx context.Context, tx *sql.Tx, ps []FixturePhoto) error {
	const q = `INSERT INTO photos (id, asset_key, alt, caption) VALUES (?, ?, ?, ?)
	           ON DUPLICATE KEY UPDATE asset_key=VALUES(asset_key), alt=VALUES(alt), caption=VALUES(caption)`
	for _, p := range ps {
		if _, err := tx.ExecContext(ctx, q, p.ID, p.AssetKey, p.Alt, p.Caption); err != nil {
			return fmt.Errorf("upsert photo %s: %w", p.ID, err)
		}
	}
	return nil
}

func upsertPlaces(ctx context.Context, tx *sql.Tx, ps []FixturePlace) error {
	const q = `INSERT INTO places (id, category, title, area, summary, notes, is_sample, starts_at, ends_at)
	           VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
	           ON DUPLICATE KEY UPDATE category=VALUES(category), title=VALUES(title), area=VALUES(area),
	             summary=VALUES(summary), notes=VALUES(notes), is_sample=VALUES(is_sample),
	             starts_at=VALUES(starts_at), ends_at=VALUES(ends_at)`
	for _, p := range ps {
		starts, err := parseRFC3339UTC(p.StartsAt)
		if err != nil {
			return fmt.Errorf("place %s startsAt: %w", p.ID, err)
		}
		ends, err := parseRFC3339UTC(p.EndsAt)
		if err != nil {
			return fmt.Errorf("place %s endsAt: %w", p.ID, err)
		}
		if _, err := tx.ExecContext(ctx, q, p.ID, p.Category, p.Title, p.Area, p.Summary, p.Notes, p.IsSample, starts, ends); err != nil {
			return fmt.Errorf("upsert place %s: %w", p.ID, err)
		}
	}
	return nil
}

// replacePlacePhotos deletes and re-inserts the ordered join. For a 10-place
// fixture this is trivial; the DELETE guarantees idempotency even if the
// fixture reorders a Place's photos.
func replacePlacePhotos(ctx context.Context, tx *sql.Tx, ps []FixturePlace) error {
	if len(ps) == 0 {
		return nil
	}
	ids := idsOf(ps, func(p FixturePlace) string { return p.ID })
	if err := deleteWhereIn(ctx, tx, "place_photos", "place_id", ids); err != nil {
		return err
	}
	const q = `INSERT INTO place_photos (place_id, position, photo_id) VALUES (?, ?, ?)`
	for _, p := range ps {
		for i, photoID := range p.PhotoIDs {
			if _, err := tx.ExecContext(ctx, q, p.ID, i, photoID); err != nil {
				return fmt.Errorf("place_photos (%s, %d): %w", p.ID, i, err)
			}
		}
	}
	return nil
}

func upsertStories(ctx context.Context, tx *sql.Tx, ss []FixtureStory) error {
	const q = `INSERT INTO stories (id, title, summary, published_at, minutes, cover_photo_id)
	           VALUES (?, ?, ?, ?, ?, ?)
	           ON DUPLICATE KEY UPDATE title=VALUES(title), summary=VALUES(summary),
	             published_at=VALUES(published_at), minutes=VALUES(minutes), cover_photo_id=VALUES(cover_photo_id)`
	for _, s := range ss {
		pub, err := parseRFC3339UTC(&s.PublishedAt)
		if err != nil {
			return fmt.Errorf("story %s publishedAt: %w", s.ID, err)
		}
		// Recompute minutes from body (spec §06). The fixture already carries
		// the right value, but recomputing closes the gap if someone forgets.
		minutes := s.ComputedMinutes()
		if _, err := tx.ExecContext(ctx, q, s.ID, s.Title, s.Summary, pub, minutes, s.CoverPhotoID); err != nil {
			return fmt.Errorf("upsert story %s: %w", s.ID, err)
		}
	}
	return nil
}

func replaceStoryChildren(ctx context.Context, tx *sql.Tx, ss []FixtureStory) error {
	ids := idsOf(ss, func(s FixtureStory) string { return s.ID })
	if err := deleteWhereIn(ctx, tx, "story_paragraphs", "story_id", ids); err != nil {
		return err
	}
	if err := deleteWhereIn(ctx, tx, "story_tags", "story_id", ids); err != nil {
		return err
	}
	if err := deleteWhereIn(ctx, tx, "story_places", "story_id", ids); err != nil {
		return err
	}
	for _, s := range ss {
		for _, par := range s.Body {
			if _, err := tx.ExecContext(ctx,
				`INSERT INTO story_paragraphs (story_id, position, body_text, photo_id) VALUES (?, ?, ?, ?)`,
				s.ID, par.Position, par.Text, par.PhotoID); err != nil {
				return fmt.Errorf("paragraph %s/%d: %w", s.ID, par.Position, err)
			}
		}
		for i, tag := range s.Tags {
			if _, err := tx.ExecContext(ctx,
				`INSERT INTO story_tags (story_id, position, tag) VALUES (?, ?, ?)`,
				s.ID, i, tag); err != nil {
				return fmt.Errorf("tag %s/%d: %w", s.ID, i, err)
			}
		}
		for i, pid := range s.PlaceIDs {
			if _, err := tx.ExecContext(ctx,
				`INSERT INTO story_places (story_id, place_id, position) VALUES (?, ?, ?)`,
				s.ID, pid, i); err != nil {
				return fmt.Errorf("story_places %s/%s: %w", s.ID, pid, err)
			}
		}
	}
	return nil
}

func upsertItineraries(ctx context.Context, tx *sql.Tx, its []FixtureItin) error {
	const q = `INSERT INTO itineraries (id, title, summary, cover_photo_id) VALUES (?, ?, ?, ?)
	           ON DUPLICATE KEY UPDATE title=VALUES(title), summary=VALUES(summary), cover_photo_id=VALUES(cover_photo_id)`
	for _, it := range its {
		if _, err := tx.ExecContext(ctx, q, it.ID, it.Title, it.Summary, it.CoverPhotoID); err != nil {
			return fmt.Errorf("upsert itinerary %s: %w", it.ID, err)
		}
	}
	return nil
}

func replaceItineraryStops(ctx context.Context, tx *sql.Tx, its []FixtureItin) error {
	ids := idsOf(its, func(it FixtureItin) string { return it.ID })
	if err := deleteWhereIn(ctx, tx, "itinerary_stops", "itinerary_id", ids); err != nil {
		return err
	}
	for _, it := range its {
		for _, s := range it.Stops {
			if _, err := tx.ExecContext(ctx,
				`INSERT INTO itinerary_stops (itinerary_id, position, place_id, stay_minutes, next_minutes, next_mode)
				 VALUES (?, ?, ?, ?, ?, ?)`,
				it.ID, s.Position, s.PlaceID, s.StayMinutes, s.NextMinutes, s.NextMode); err != nil {
				return fmt.Errorf("itin stop %s/%d: %w", it.ID, s.Position, err)
			}
		}
	}
	return nil
}

func replaceHomeSlots(ctx context.Context, tx *sql.Tx, h FixtureHome) error {
	if _, err := tx.ExecContext(ctx, `DELETE FROM home_slots`); err != nil {
		return err
	}
	const q = `INSERT INTO home_slots (slot, position, ref_id) VALUES (?, ?, ?)`
	if _, err := tx.ExecContext(ctx, q, "HERO", 0, h.HeroPlaceID); err != nil {
		return err
	}
	for i, pid := range h.PickPlaceIDs {
		if _, err := tx.ExecContext(ctx, q, "PICK", i, pid); err != nil {
			return err
		}
	}
	for i, sid := range h.StoryIDs {
		if _, err := tx.ExecContext(ctx, q, "STORY", i, sid); err != nil {
			return err
		}
	}
	for i, iid := range h.ItineraryIDs {
		if _, err := tx.ExecContext(ctx, q, "ITINERARY", i, iid); err != nil {
			return err
		}
	}
	return nil
}

func parseRFC3339UTC(s *string) (*time.Time, error) {
	if s == nil {
		return nil, nil
	}
	t, err := time.Parse(time.RFC3339, *s)
	if err != nil {
		return nil, err
	}
	u := t.UTC()
	return &u, nil
}

// deleteWhereIn runs a batched DELETE with the given ids as placeholders. It
// is only called with small (< 200) id lists, so a single statement is fine.
func deleteWhereIn(ctx context.Context, tx *sql.Tx, table, column string, ids []string) error {
	if len(ids) == 0 {
		return nil
	}
	ph := strings.Repeat("?,", len(ids))
	ph = ph[:len(ph)-1]
	args := make([]any, len(ids))
	for i, id := range ids {
		args[i] = id
	}
	q := "DELETE FROM " + table + " WHERE " + column + " IN (" + ph + ")"
	if _, err := tx.ExecContext(ctx, q, args...); err != nil {
		return fmt.Errorf("delete %s: %w", table, err)
	}
	return nil
}

func idsOf[T any](xs []T, f func(T) string) []string {
	out := make([]string, len(xs))
	for i, x := range xs {
		out[i] = f(x)
	}
	return out
}
