// Package clock centralises "what time is it" so tests can freeze it and
// compose can override it with APP_NOW.
//
// Spec §06: if APP_NOW is set, every event filter uses that instant. If it is
// empty, the server uses the real wall clock. The compose and Fixture defaults
// are 2027-04-10T10:00:00+09:00 so demos do not break when the seeded events
// pass by in real time.
package clock

import (
	"os"
	"sync"
	"time"
)

type Clock struct {
	mu     sync.RWMutex
	frozen *time.Time
}

// New returns a Clock that reads APP_NOW once at construction. A missing or
// unparseable APP_NOW falls back to the real wall clock, which is deliberate:
// a typo in an env var should not silently stop time.
func New() *Clock {
	c := &Clock{}
	if v := os.Getenv("APP_NOW"); v != "" {
		if t, err := time.Parse(time.RFC3339, v); err == nil {
			c.frozen = &t
		}
	}
	return c
}

// NewFrozen builds a clock stuck at t. Used in tests.
func NewFrozen(t time.Time) *Clock {
	return &Clock{frozen: &t}
}

// Now returns the clock's current instant in UTC. Storage is UTC (spec §06).
func (c *Clock) Now() time.Time {
	c.mu.RLock()
	defer c.mu.RUnlock()
	if c.frozen != nil {
		return c.frozen.UTC()
	}
	return time.Now().UTC()
}

// Freeze sets the clock to t. Tests use this when they need to advance time
// inside the same process (T09 variants).
func (c *Clock) Freeze(t time.Time) {
	c.mu.Lock()
	defer c.mu.Unlock()
	u := t.UTC()
	c.frozen = &u
}
