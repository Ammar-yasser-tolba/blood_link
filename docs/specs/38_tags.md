# Tags — design spec

Source image: `Screens/38_Tags.png` (375 × 812 logical px, iPhone X frame).
Screen name: **Tags**. Code file: `lib/screens/tags_screen.dart`.

> Measurement note: vision input is unavailable on `opencode/big-pickle`. The image was read once with Windows OCR (text + word boxes) and sampled with `System.Drawing` for colours and borders. Font metrics are inferred from OCR ink boxes.

## Global
- Background: pure white `#FFFFFF`. LTR. SafeArea; list scrolls with `SingleChildScrollView`.
- Font: system sans-serif; no custom font identifiable → project default.
- Status bar (`9:41`) is OS-drawn and not rebuilt.

## Header
- Back chevron at left, same position/style as other screens (visible ~x29–40 / y68–91). Use `ArrowBack.svg` 24 × 24, 48 × 48 hit target, `Semantics(label: 'Back')`.
- Title: `Tags`, centered, ink x167–207 / y74–92. Estimated 18 px, weight 600, `#000000`.
- No divider under the header.
- First card begins y136 → ~36 px below the header area.

## Tag cards
Four bordered cards, full content width x20–354 (width 335), white fill, 1 px border `#E5E5E5`, radius ~12.
- Heights: 72 px. Tops: y136, y224, y312, y400. Gaps: 16 px. Bottoms: y207, y295, y383, y471.
- Text column starts x36 (16 px inside the card).
- Title: estimated 14 px, weight 600, `#000000`, ink starts ~20 px below the card top.
- Subtitle: estimated 12 px, weight 400, colour approx `#6B7280`, ink ~13 px below the title ink.
- No icons, avatars, chevrons, or other decorations are visible.

| # | Title (exact) | Subtitle (exact) |
| --- | --- | --- |
| 1 | `#01d Man` | `26 glooc Request` |
| 2 | `#Maternal mother` | `26 glooc Request` |
| 3 | `#Accident` | `26 glooc Request` |
| 4 | `#BabY` | `26 glooc Request` |

## Interactions (UI only in Phase 1)
- Back chevron: reserved for navigation (wired in Phase 2).
- Cards: no visible affordance (no chevron/button). Treated as static UI in this stage; no tap action.

## Design inconsistencies / unclear
- `#01d Man` is kept verbatim; `01d` may be OCR of a stylised word, but no visual confirmation is available.
- `26 glooc Request` is kept verbatim (`glooc` appears to be a typo).
- `#BabY` mixed capitalisation kept verbatim.
- No exported image asset exists for screen 38; no placeholder image is needed.
