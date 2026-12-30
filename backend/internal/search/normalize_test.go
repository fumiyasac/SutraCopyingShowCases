package search

import "testing"

func TestNormalize(t *testing.T) {
	cases := []struct {
		in, want string
	}{
		{"", ""},
		{"   ", ""},
		{"Rain", "rain"},
		{"  rain  ", "rain"},
		{"After  the   Rain", "after the rain"},
		{"RAIN\tstreet", "rain street"},
		// 100 char cap: the spec says 100 codepoints max.
		{strings_repeat("a", 150), strings_repeat("a", 100)},
	}
	for _, c := range cases {
		got := Normalize(c.in)
		if got != c.want {
			t.Errorf("Normalize(%q) = %q, want %q", c.in, got, c.want)
		}
	}
}

func TestLikeEscape(t *testing.T) {
	cases := []struct {
		in, want string
	}{
		{"", ""},
		{"rain", "rain"},
		{"50%", `50\%`},
		{"a_b", `a\_b`},
		{`a\b`, `a\\b`},
		{"%_%", `\%\_\%`},
	}
	for _, c := range cases {
		if got := LikeEscape(c.in); got != c.want {
			t.Errorf("LikeEscape(%q) = %q, want %q", c.in, got, c.want)
		}
	}
}

func strings_repeat(s string, n int) string {
	out := make([]byte, 0, len(s)*n)
	for i := 0; i < n; i++ {
		out = append(out, s...)
	}
	return string(out)
}
