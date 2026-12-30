// Package graph holds the HTTP-facing GraphQL layer. This file is the opaque
// cursor used by `stories`. The SDL calls the cursor "an opaque string"; we
// pick base64(JSON) because it is easy to debug and still unparseable by the
// client.
//
// Keys match the sort key: (publishedAt DESC, id ASC). A valid cursor says
// "give me rows strictly before this (publishedAt, id)".
package graph

import (
	"encoding/base64"
	"encoding/json"
	"fmt"
	"time"
)

type Cursor struct {
	PublishedAt time.Time `json:"p"`
	ID          string    `json:"i"`
}

func EncodeCursor(publishedAt time.Time, id string) string {
	b, _ := json.Marshal(Cursor{PublishedAt: publishedAt.UTC(), ID: id})
	return base64.RawURLEncoding.EncodeToString(b)
}

func DecodeCursor(s string) (Cursor, error) {
	var c Cursor
	b, err := base64.RawURLEncoding.DecodeString(s)
	if err != nil {
		return c, fmt.Errorf("invalid cursor: %w", err)
	}
	if err := json.Unmarshal(b, &c); err != nil {
		return c, fmt.Errorf("invalid cursor: %w", err)
	}
	if c.ID == "" || c.PublishedAt.IsZero() {
		return c, fmt.Errorf("invalid cursor: missing fields")
	}
	return c, nil
}
