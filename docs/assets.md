# Adopted photographs

All 20 photographs plus the two banner images are adopted (no placeholder
remains). They live in `iOSApplication/Sources/DesignSystem/Resources/
KanazawaWalk.xcassets/` and are referenced by `assetKey` throughout the
Fixture and Live code paths.

**Source.** Received from the user on 2026-12-29 under
`/Users/sakaifumiya/Downloads/KW-Xcode/KanazawaWalk.xcassets`, generated
by the user via the prompts in `docs/spec/KanazawaWalk-Assets.md`. Each
image is sRGB and sized to the listed ratio. Per the shipping note, two
real-place subjects (garden, street) are illustrative; verification against
current on-site conditions has not been done.

## Catalog

| assetKey | ratio | role(s) | alt text |
|---|---|---|---|
| garden-pond    | 4:3  | E01 hero, place-garden cover | A stone bridge crosses a still pond beneath green pines. |
| garden-pine    | 3:2  | place-garden gallery           | A wooden support rests beneath a spreading pine branch. |
| garden-water   | 3:2  | place-garden gallery, story-pond inline | A maple leaf floats among ripples on the pond. |
| tea-street     | 3:2  | place-street cover, story-rain inline | Wooden lattice façades line a quiet stone street. |
| food-bowl      | 3:2  | place-bowl cover                | Slices of fish and scallions cover a bowl of rice. |
| food-sweet     | 3:2  | place-sweet cover, story-tea inline | A flower-shaped sweet sits beside a wooden pick. |
| shop-gold      | 3:2  | place-gold cover                | A thin sheet of gold leaf curls above a lacquer tray. |
| shop-pottery   | 3:2  | place-pottery cover, story-hands inline | Painted porcelain dishes sit on a wooden shelf. |
| stay-townhouse | 3:2  | place-townhouse cover           | A low table faces a small courtyard through open screens. |
| stay-modern    | 3:2  | place-modern cover              | A paper lamp hangs beside a neatly made bed. |
| event-lights   | 3:2  | place-lights cover              | Warm paper lights reflect in a dark canal. |
| event-craft    | 3:2  | place-fair cover                | Ceramics and folded cloth are arranged beneath a canvas awning. |
| story-rain     | 3:2  | story-rain cover                | A dry strip of stone runs beside wet paving. |
| story-tea      | 3:2  | story-tea cover                 | A little green tea remains in a handmade bowl. |
| story-hands    | 3:2  | story-hands cover               | A fine brush lies beside a partly painted plate. |
| story-pond     | 3:2  | story-pond cover                | Pine branches appear upside down in the water. |
| plan-a         | 16:9 | plan-a cover                    | A tea bowl stands by a lattice window overlooking a lane. |
| plan-b         | 16:9 | plan-b cover                    | A painted dish and gold leaf sit by a garden window. |
| banner-stories | 2:1  | E01 Stories banner              | An indigo notebook lies beside a garden window. |
| banner-plans   | 2:1  | E01 Itineraries banner          | A curved path leads to a wooden garden gate. |

## Replacement rules (spec §07)

- Replacing a photo must preserve its `assetKey`, ratio, and the focus
  coordinates in `docs/spec/KanazawaWalk-Assets.json`.
- Alt text is fixed in `fixtures/content.json` and in the Live GraphQL
  response — update both together.
- Banners (`banner-stories`, `banner-plans`) are decorative;
  `KWCoverImage` sets `accessibilityHidden` on them.

## App icon

A Kotoji-style two-legged stone lantern stands by the water in front of a
morning sun. Original vector artwork; no photo or third-party material is used.
Colors follow the Figma foundations: `paper` ground, `ink` lantern,
`categoryFood` sun, `categorySights` water, and `vermilion` only for the small
lantern window. Ripples use `surface` in Light and `moss` in Dark. The Tinted
version is grayscale.

- Editable sources: `docs/app-icon/AppIcon-{light,dark,tinted}.svg`.
- Bundled output: `AppIcon.appiconset` in the App target, one 1024 × 1024
  opaque sRGB PNG per appearance (Any / Dark / Tinted). iOS applies the mask.
- To change the icon, edit the SVG, export at 1024 × 1024 and overwrite the PNG
  with the same name.
