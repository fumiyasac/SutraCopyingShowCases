// Package seed loads fixtures/content.json into Go structs. The JSON shape is
// the frozen contract shared with the iOS Fixture and with scripts/check-content.py,
// so field names here mirror the JSON exactly. Keep this file in sync with
// fixtures/content.json; validation lives in Validate() and must agree with
// scripts/check-content.py.
package seed

import (
	"encoding/json"
	"fmt"
	"io"
	"os"
	"sort"
	"strings"
	"time"
)

type Fixture struct {
	Version     int             `json:"version"`
	Now         string          `json:"now"`
	Photos      []FixturePhoto  `json:"photos"`
	Places      []FixturePlace  `json:"places"`
	Stories     []FixtureStory  `json:"stories"`
	Itineraries []FixtureItin   `json:"itineraries"`
	Home        FixtureHome     `json:"home"`
}

type FixturePhoto struct {
	ID       string  `json:"id"`
	AssetKey string  `json:"assetKey"`
	Alt      string  `json:"alt"`
	Caption  *string `json:"caption"`
}

type FixturePlace struct {
	ID              string   `json:"id"`
	Category        string   `json:"category"`
	Title           string   `json:"title"`
	Area            string   `json:"area"`
	Summary         string   `json:"summary"`
	Notes           *string  `json:"notes"`
	IsSample        bool     `json:"isSample"`
	PhotoIDs        []string `json:"photoIDs"`
	StartsAt        *string  `json:"startsAt"`
	EndsAt          *string  `json:"endsAt"`
	RelatedStoryIDs []string `json:"relatedStoryIDs"`
}

type FixtureParagraph struct {
	Position int     `json:"position"`
	Text     string  `json:"text"`
	PhotoID  *string `json:"photoID"`
}

type FixtureStory struct {
	ID           string             `json:"id"`
	Title        string             `json:"title"`
	Summary      string             `json:"summary"`
	PublishedAt  string             `json:"publishedAt"`
	Minutes      int                `json:"minutes"`
	Tags         []string           `json:"tags"`
	CoverPhotoID string             `json:"coverPhotoID"`
	Body         []FixtureParagraph `json:"body"`
	PlaceIDs     []string           `json:"placeIDs"`
}

type FixtureStop struct {
	Position    int     `json:"position"`
	PlaceID     string  `json:"placeID"`
	StayMinutes int     `json:"stayMinutes"`
	NextMinutes int     `json:"nextMinutes"`
	NextMode    *string `json:"nextMode"`
}

type FixtureItin struct {
	ID           string        `json:"id"`
	Title        string        `json:"title"`
	Summary      string        `json:"summary"`
	CoverPhotoID string        `json:"coverPhotoID"`
	Stops        []FixtureStop `json:"stops"`
}

type FixtureHome struct {
	HeroPlaceID   string   `json:"heroPlaceID"`
	PickPlaceIDs  []string `json:"pickPlaceIDs"`
	StoryIDs      []string `json:"storyIDs"`
	ItineraryIDs  []string `json:"itineraryIDs"`
}

// Load reads and decodes the fixture from path. It performs structural
// validation: every referenced ID must exist, categories must be known, and
// events must carry startsAt/endsAt. The checks mirror scripts/check-content.py
// so a passing fixture there is a passing fixture here.
func Load(path string) (*Fixture, error) {
	f, err := os.Open(path)
	if err != nil {
		return nil, fmt.Errorf("open fixture: %w", err)
	}
	defer f.Close()
	return Decode(f)
}

func Decode(r io.Reader) (*Fixture, error) {
	dec := json.NewDecoder(r)
	dec.DisallowUnknownFields()
	var fx Fixture
	if err := dec.Decode(&fx); err != nil {
		return nil, fmt.Errorf("decode fixture: %w", err)
	}
	if err := fx.Validate(); err != nil {
		return nil, err
	}
	return &fx, nil
}

// Validate fails fast on contract violations. Any error here would also fail
// scripts/check-content.py; keep them in lockstep.
func (fx *Fixture) Validate() error {
	if fx.Version != 1 {
		return fmt.Errorf("unsupported fixture version %d", fx.Version)
	}
	if _, err := time.Parse(time.RFC3339, fx.Now); err != nil {
		return fmt.Errorf("invalid fixture.now: %w", err)
	}

	photoIDs := map[string]bool{}
	for _, p := range fx.Photos {
		if photoIDs[p.ID] {
			return fmt.Errorf("duplicate photo id %q", p.ID)
		}
		photoIDs[p.ID] = true
	}

	placeIDs := map[string]bool{}
	for _, p := range fx.Places {
		if placeIDs[p.ID] {
			return fmt.Errorf("duplicate place id %q", p.ID)
		}
		placeIDs[p.ID] = true
		switch p.Category {
		case "FOOD", "SHOPPING", "SIGHTS", "STAYS", "EVENTS":
		default:
			return fmt.Errorf("place %s: unknown category %q", p.ID, p.Category)
		}
		if p.Category == "EVENTS" {
			if p.StartsAt == nil || p.EndsAt == nil {
				return fmt.Errorf("place %s: EVENTS needs startsAt and endsAt", p.ID)
			}
			s, err := time.Parse(time.RFC3339, *p.StartsAt)
			if err != nil {
				return fmt.Errorf("place %s: startsAt: %w", p.ID, err)
			}
			e, err := time.Parse(time.RFC3339, *p.EndsAt)
			if err != nil {
				return fmt.Errorf("place %s: endsAt: %w", p.ID, err)
			}
			if !e.After(s) {
				return fmt.Errorf("place %s: endsAt must be strictly after startsAt", p.ID)
			}
		} else if p.StartsAt != nil || p.EndsAt != nil {
			return fmt.Errorf("place %s: non-event must have null startsAt/endsAt", p.ID)
		}
		for _, pid := range p.PhotoIDs {
			if !photoIDs[pid] {
				return fmt.Errorf("place %s: unknown photo %s", p.ID, pid)
			}
		}
	}

	storyIDs := map[string]bool{}
	for _, s := range fx.Stories {
		if storyIDs[s.ID] {
			return fmt.Errorf("duplicate story id %q", s.ID)
		}
		storyIDs[s.ID] = true
		if _, err := time.Parse(time.RFC3339, s.PublishedAt); err != nil {
			return fmt.Errorf("story %s: publishedAt: %w", s.ID, err)
		}
		if !photoIDs[s.CoverPhotoID] {
			return fmt.Errorf("story %s: unknown cover %s", s.ID, s.CoverPhotoID)
		}
		for _, par := range s.Body {
			if par.PhotoID != nil && !photoIDs[*par.PhotoID] {
				return fmt.Errorf("story %s: paragraph photo %s not found", s.ID, *par.PhotoID)
			}
		}
		for _, pid := range s.PlaceIDs {
			if !placeIDs[pid] {
				return fmt.Errorf("story %s: unknown place %s", s.ID, pid)
			}
		}
		// Enforce the §06 rule: only story-rain may contain the substring "rain"
		// in title, summary or tags.
		if s.ID != "story-rain" {
			hay := strings.ToLower(s.Title + " " + s.Summary + " " + strings.Join(s.Tags, " "))
			if strings.Contains(hay, "rain") {
				return fmt.Errorf("story %s: 'rain' only allowed in story-rain metadata", s.ID)
			}
		}
	}

	// Place.relatedStoryIDs
	for _, p := range fx.Places {
		for _, sid := range p.RelatedStoryIDs {
			if !storyIDs[sid] {
				return fmt.Errorf("place %s: unknown related story %s", p.ID, sid)
			}
		}
	}

	// Itineraries: monotonically increasing positions starting at 1, last stop
	// has nextMinutes=0 and nextMode=nil.
	itinIDs := map[string]bool{}
	for _, it := range fx.Itineraries {
		if itinIDs[it.ID] {
			return fmt.Errorf("duplicate itinerary id %q", it.ID)
		}
		itinIDs[it.ID] = true
		if !photoIDs[it.CoverPhotoID] {
			return fmt.Errorf("itinerary %s: unknown cover %s", it.ID, it.CoverPhotoID)
		}
		if len(it.Stops) == 0 {
			return fmt.Errorf("itinerary %s: no stops", it.ID)
		}
		sorted := append([]FixtureStop(nil), it.Stops...)
		sort.Slice(sorted, func(i, j int) bool { return sorted[i].Position < sorted[j].Position })
		for i, st := range sorted {
			if st.Position != i+1 {
				return fmt.Errorf("itinerary %s: stops must be 1..N contiguous", it.ID)
			}
			if !placeIDs[st.PlaceID] {
				return fmt.Errorf("itinerary %s: unknown place %s", it.ID, st.PlaceID)
			}
			last := i == len(sorted)-1
			if last {
				if st.NextMinutes != 0 || st.NextMode != nil {
					return fmt.Errorf("itinerary %s: last stop must have nextMinutes=0 and nextMode=null", it.ID)
				}
			} else {
				if st.NextMode == nil {
					return fmt.Errorf("itinerary %s stop %d: nextMode required", it.ID, st.Position)
				}
				switch *st.NextMode {
				case "WALK", "BUS":
				default:
					return fmt.Errorf("itinerary %s: unknown travel mode %s", it.ID, *st.NextMode)
				}
			}
		}
	}

	// Home references.
	if !placeIDs[fx.Home.HeroPlaceID] {
		return fmt.Errorf("home.hero: unknown place %s", fx.Home.HeroPlaceID)
	}
	for _, pid := range fx.Home.PickPlaceIDs {
		if !placeIDs[pid] {
			return fmt.Errorf("home.picks: unknown place %s", pid)
		}
	}
	for _, sid := range fx.Home.StoryIDs {
		if !storyIDs[sid] {
			return fmt.Errorf("home.stories: unknown story %s", sid)
		}
	}
	for _, iid := range fx.Home.ItineraryIDs {
		if !itinIDs[iid] {
			return fmt.Errorf("home.itineraries: unknown itinerary %s", iid)
		}
	}
	return nil
}

// WordCount counts words in a story's body text. Minutes = ceil(words/200).
// We recompute it during seed so the DB matches the fixture even if someone
// hand-edits minutes.
func (s FixtureStory) WordCount() int {
	n := 0
	for _, p := range s.Body {
		n += len(strings.Fields(p.Text))
	}
	return n
}

func (s FixtureStory) ComputedMinutes() int {
	w := s.WordCount()
	m := (w + 199) / 200
	if m < 1 {
		m = 1
	}
	return m
}
