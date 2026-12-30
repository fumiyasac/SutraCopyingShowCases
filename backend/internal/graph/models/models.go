// Package models holds the backend's view of the GraphQL types. Field names
// mirror the SDL in graphql/schema.graphqls. These types are serialized
// straight to GraphQL responses, so JSON tags and nullability matter.
package models

import "time"

// DateTime is the SDL `DateTime` scalar: an RFC 3339 instant with an offset.
// We keep the parsed time.Time and serialize with RFC3339Nano in the resolver
// layer so the wire format is stable.
type DateTime = time.Time

type Category string

const (
	CategoryFood     Category = "FOOD"
	CategoryShopping Category = "SHOPPING"
	CategorySights   Category = "SIGHTS"
	CategoryStays    Category = "STAYS"
	CategoryEvents   Category = "EVENTS"
)

func (c Category) Valid() bool {
	switch c {
	case CategoryFood, CategoryShopping, CategorySights, CategoryStays, CategoryEvents:
		return true
	}
	return false
}

type TravelMode string

const (
	TravelModeWalk TravelMode = "WALK"
	TravelModeBus  TravelMode = "BUS"
)

type Photo struct {
	ID       string  `json:"id"`
	AssetKey string  `json:"assetKey"`
	Alt      string  `json:"alt"`
	Caption  *string `json:"caption"`
}

type Place struct {
	ID       string    `json:"id"`
	Category Category  `json:"category"`
	Title    string    `json:"title"`
	Area     string    `json:"area"`
	Summary  string    `json:"summary"`
	Notes    *string   `json:"notes"`
	IsSample bool      `json:"isSample"`
	Photos   []Photo   `json:"photos"`
	StartsAt *DateTime `json:"startsAt"`
	EndsAt   *DateTime `json:"endsAt"`
	// RelatedStories is populated by the resolver, not at load time, so N+1 is
	// only paid when the caller asks for it.
	RelatedStoryIDs []string `json:"-"`
}

type Paragraph struct {
	Position int    `json:"position"`
	Text     string `json:"text"`
	Photo    *Photo `json:"photo"`
}

type Story struct {
	ID          string      `json:"id"`
	Title       string      `json:"title"`
	Summary     string      `json:"summary"`
	PublishedAt DateTime    `json:"publishedAt"`
	Minutes     int         `json:"minutes"`
	Tags        []string    `json:"tags"`
	Cover       Photo       `json:"cover"`
	Body        []Paragraph `json:"body"`
	PlaceIDs    []string    `json:"-"`
	// Places is populated during HydrateStories so Story.places resolves
	// without an extra round-trip per story. Empty when the caller never
	// selected `places`.
	Places []Place `json:"-"`
}

type Stop struct {
	Position     int         `json:"position"`
	Place        Place       `json:"place"`
	StayMinutes  int         `json:"stayMinutes"`
	NextMinutes  int         `json:"nextMinutes"`
	NextMode     *TravelMode `json:"nextMode"`
}

type Itinerary struct {
	ID           string `json:"id"`
	Title        string `json:"title"`
	Summary      string `json:"summary"`
	Cover        Photo  `json:"cover"`
	TotalMinutes int    `json:"totalMinutes"`
	Stops        []Stop `json:"stops"`
}

type Home struct {
	Hero        Place       `json:"hero"`
	Picks       []Place     `json:"picks"`
	Stories     []Story     `json:"stories"`
	Itineraries []Itinerary `json:"itineraries"`
}

type StoryPage struct {
	Items      []Story `json:"items"`
	NextCursor *string `json:"nextCursor"`
}
