// Package search mirrors the Swift SearchTerm normalization used by the iOS
// client. The server has to normalize the same way so that a caller-issued
// `stories.query` matches the LIKE pattern the DB is indexed on.
//
// Order of operations (from spec §05 and §06):
//   1. NFC normalization
//   2. Trim leading and trailing whitespace
//   3. Collapse runs of internal whitespace to a single space
//   4. Lowercase (unicode-aware)
//   5. Cap at 100 codepoints
//
// The LIKE helpers escape %, _ and \ so these characters match literally.
package search

import (
	"strings"
	"unicode"

	"golang.org/x/text/unicode/norm"
)

const MaxQueryLen = 100

// Normalize applies the shared SearchTerm pipeline. The output is safe to pass
// to Prepare and to compare for equality with another normalized value.
func Normalize(s string) string {
	if s == "" {
		return ""
	}
	s = norm.NFC.String(s)
	s = strings.TrimFunc(s, unicode.IsSpace)
	if s == "" {
		return ""
	}
	var b strings.Builder
	b.Grow(len(s))
	prevSpace := false
	for _, r := range s {
		if unicode.IsSpace(r) {
			if !prevSpace {
				b.WriteRune(' ')
				prevSpace = true
			}
			continue
		}
		prevSpace = false
		b.WriteRune(unicode.ToLower(r))
	}
	out := b.String()
	// Cap at 100 codepoints, not bytes.
	if runes := []rune(out); len(runes) > MaxQueryLen {
		out = string(runes[:MaxQueryLen])
	}
	return out
}

// LikeEscape escapes characters that MySQL treats as LIKE metacharacters so
// they match literally. The escape character is backslash, which matches the
// `ESCAPE '\\'` clause the repo uses.
//
// Spec §06: "%", "_" and the escape character are literal in `stories.query`.
func LikeEscape(s string) string {
	var b strings.Builder
	b.Grow(len(s))
	for _, r := range s {
		switch r {
		case '\\', '%', '_':
			b.WriteRune('\\')
		}
		b.WriteRune(r)
	}
	return b.String()
}

// LikePattern wraps the escaped query in % … % so the DB does a case- and
// accent-insensitive partial match (we rely on utf8mb4_0900_ai_ci).
func LikePattern(normalized string) string {
	return "%" + LikeEscape(normalized) + "%"
}
