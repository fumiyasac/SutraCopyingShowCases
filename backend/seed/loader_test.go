package seed

import (
	"path/filepath"
	"runtime"
	"testing"
)

// fixturePath resolves fixtures/content.json from any test working directory.
func fixturePath(t *testing.T) string {
	t.Helper()
	_, file, _, _ := runtime.Caller(0)
	// file = .../backend/seed/loader_test.go → ../../fixtures/content.json
	return filepath.Join(filepath.Dir(file), "..", "..", "fixtures", "content.json")
}

func TestLoadRealFixturePasses(t *testing.T) {
	fx, err := Load(fixturePath(t))
	if err != nil {
		t.Fatalf("Load real fixture: %v", err)
	}
	if len(fx.Places) != 10 {
		t.Errorf("places: got %d, want 10", len(fx.Places))
	}
	if len(fx.Stories) != 4 {
		t.Errorf("stories: got %d, want 4", len(fx.Stories))
	}
	if len(fx.Itineraries) != 2 {
		t.Errorf("itineraries: got %d, want 2", len(fx.Itineraries))
	}
}

func TestComputedMinutesMatchesFixture(t *testing.T) {
	// The fixture carries minutes explicitly; our ComputedMinutes should agree,
	// otherwise the seeder would silently diverge from the Fixture.
	fx, err := Load(fixturePath(t))
	if err != nil {
		t.Fatalf("Load: %v", err)
	}
	for _, s := range fx.Stories {
		if got := s.ComputedMinutes(); got != s.Minutes {
			t.Errorf("story %s: ComputedMinutes=%d, fixture.minutes=%d (words=%d)",
				s.ID, got, s.Minutes, s.WordCount())
		}
	}
}
