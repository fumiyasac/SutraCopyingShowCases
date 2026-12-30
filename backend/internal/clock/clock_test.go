package clock

import (
	"testing"
	"time"
)

func TestFrozenClock(t *testing.T) {
	ref := time.Date(2027, 4, 10, 10, 0, 0, 0, time.FixedZone("JST", 9*3600))
	c := NewFrozen(ref)
	if !c.Now().Equal(ref) {
		t.Fatalf("Now()=%v, want %v", c.Now(), ref)
	}
	// Advance and check.
	later := ref.Add(48 * time.Hour)
	c.Freeze(later)
	if !c.Now().Equal(later) {
		t.Fatalf("after Freeze: Now()=%v, want %v", c.Now(), later)
	}
}

func TestWallClockFallback(t *testing.T) {
	// A fresh Clock without APP_NOW should return a time within a second of
	// wall-clock Now. We can't fully control the env here without flakiness,
	// so we just check it's not the zero value and is recent.
	t.Setenv("APP_NOW", "")
	c := New()
	n := c.Now()
	if n.IsZero() {
		t.Fatal("Now() returned zero time")
	}
	if time.Since(n) > time.Minute {
		t.Fatalf("Now() looks stale: %v", n)
	}
}

func TestAppNowFromEnv(t *testing.T) {
	t.Setenv("APP_NOW", "2027-04-10T10:00:00+09:00")
	c := New()
	want, _ := time.Parse(time.RFC3339, "2027-04-10T10:00:00+09:00")
	if !c.Now().Equal(want) {
		t.Fatalf("Now()=%v, want %v", c.Now(), want)
	}
}
