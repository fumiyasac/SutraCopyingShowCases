package graph

import (
	"testing"
	"time"
)

func TestCursorRoundTrip(t *testing.T) {
	pub := time.Date(2027, 3, 28, 0, 0, 0, 0, time.UTC)
	s := EncodeCursor(pub, "story-rain")
	got, err := DecodeCursor(s)
	if err != nil {
		t.Fatalf("DecodeCursor: %v", err)
	}
	if !got.PublishedAt.Equal(pub) || got.ID != "story-rain" {
		t.Fatalf("round trip mismatch: %+v", got)
	}
}

func TestCursorRejectsGarbage(t *testing.T) {
	for _, bad := range []string{"", "not-base64!!!", "e30"} {
		if _, err := DecodeCursor(bad); err == nil {
			t.Errorf("DecodeCursor(%q) succeeded, wanted error", bad)
		}
	}
}
