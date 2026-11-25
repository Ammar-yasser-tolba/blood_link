# Tag detail — design spec

Source image: `Screens/39_Tag.png` (375 × 812 logical px, iPhone X frame).
Screen name: **Tag** (detail view for `#01dman`). Code file: `lib/screens/tag_detail_screen.dart`.

> Measurement note: vision input is unavailable on `opencode/big-pickle`. The image was read once with Windows OCR (text + word boxes) and sampled with `System.Drawing` for colours, borders and icon bounds.

## Global
- Background: pure white `#FFFFFF`. LTR. SafeArea; content scrolls with `SingleChildScrollView`.
- Font: system sans-serif; no custom font identifiable → project default.
- Status bar (`9:41`) is OS-drawn and not rebuilt.

## Header
- Back chevron at left (~x29–40 / y68–91); use `ArrowBack.svg` 24 × 24, 48 × 48 hit target, `Semantics(label: 'Back')`.
- Title: `#01dman`, centered, ink x147–228 / y73–88. Estimated 18 px, weight 600, `#000000`.
- No divider.

## Detail cards
Two bordered cards, x20–354 (width 335), white fill, 1 px border `#E5E5E5`, radius ~12.
- Card 1: y136–239 (height 104). Card 2: y252–355 (height 104). Gap: 12 px.
- Each card uses a left icon column and a text column:
  - Large red heart at x39–72 (≈34 × 34), vertically aligned with the title row (y156–188). No exported asset exists → use filled `Icons.favorite` in `#FF4747`.
  - Text column starts x89 (17 px after the heart).
  - Title: estimated 14 px, weight 600, `#000000`.
  - Two metadata rows below, each with a small red icon at x89–103 (~14 px) and text starting x113:
    - Row 1 icon resembles a hospital/location marker → no exported asset; use `Icons.local_hospital` in `#FF4747`, 14 px.
    - Row 2 icon resembles a calendar → use `Icons.calendar_today` in `#FF4747`, 14 px.
    - Metadata text: estimated 12 px, colour approx `#6B7280`.

| # | Title (exact) | Row 1 text | Row 2 text |
| --- | --- | --- | --- |
| 1 | `Emergency Blood Need for oldman` | `Hospital Name` | `@ 12Feb2022` |
| 2 | `Blood Needed for oldman (B*)` | `Hospital Name` | `@ 12Feb2022` |

Vertical ink positions card 1: title y156–171, row 1 y185–197, row 2 y208–222. Card 2 repeats at y271–286, y301–313, y324–338.

## Interactions (UI only in Phase 1)
- Back chevron: reserved for navigation (wired in Phase 2).
- Cards: no visible button/chevron; static UI. No tap action.

## Design inconsistencies / unclear
- Header `#01dman` has no space and lowercase `m`; Tags screen showed `#01d Man`. Kept verbatim per design.
- `@ 12Feb2022` kept verbatim (no space before year).
- Small red icons are approximated with built-in Material icons; no exported asset exists for screen 39.
- Large red heart is drawn with a built-in icon placeholder, not an exported illustration.
