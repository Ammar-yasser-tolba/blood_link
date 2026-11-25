# Settings — design spec

Source image: `Screens/42_Settings.png` (375 × 812 logical px, iPhone X frame).
Screen name: **Settings**. Code file: `lib/screens/settings_screen.dart`.

> Measurement note: vision input is unavailable on `opencode/big-pickle`. The image was read once with Windows OCR (text + word boxes) and sampled with `System.Drawing` for colours, borders and icon positions. Font metrics are inferred from OCR ink boxes.

## Global
- Background: pure white `#FFFFFF`. LTR. SafeArea; page scrolls with `SingleChildScrollView`.
- Font: system sans-serif; no custom font identifiable → project default.
- Status bar (`9:41`) is OS-drawn and not rebuilt.

## Header
- Back chevron at left (~x29–40 / y68–91); use `ArrowBack.svg` 24 × 24, 48 × 48 hit target, `Semantics(label: 'Back')`.
- Title: `Settings`, centered, ink x151–224 / y73–92. Estimated 18 px, weight 600, `#000000`.
- No divider under the header.
- First row starts y136 → ~36 px below the header area.

## Settings rows
Nine rows, each 48 px tall with a 16 px pitch gap (row pitch 65 px). Full content width x20–354.
- Row tops: y136, 201, 266, 331, 396, 461, 526, 591, 656.
- 1 px divider `#E5E5E5` at the bottom of every row: y184, 249, 314, 379, 444, 509, 574, 639, 704.
- Left icon: circular 32 × 32 at x20–52, vertically centered. Each has a distinct pastel fill (sampled examples: `#FEF4DE`, `#E0F2FE`, `#E5E5FE`, `#FFE2E8`, `#E6E5FD`, `#FDE5FC`, `#FEE7E7`).
- Text starts x60 (8 px after icon), vertically centered. Estimated 14 px, weight 600, `#000000`.
- Small right-side accent icons appear on `Mood` and `notification Received` (~x335–348, red `#FF4747`). No exported assets exist → use built-in Material icons.
- No chevrons are visible on the other rows.

| # | Text (exact) | Suggested built-in icon (placeholder) |
| --- | --- | --- |
| 1 | `Language` | `Icons.language`, warm-yellow circle |
| 2 | `Country` | `Icons.public`, light-blue circle |
| 3 | `Mood` | `Icons.mood`, light-grey circle + red accent |
| 4 | `notification Received` | `Icons.notifications_none`, light-lavender circle + red accent |
| 5 | `Privacy Policy` | `Icons.lock_outline`, light-pink circle |
| 6 | `Rate US` | `Icons.star_border`, pale circle |
| 7 | `Share App` | `Icons.share`, lavender circle |
| 8 | `Delete Account` | `Icons.delete_outline`, pink circle |
| 9 | `Logout` | `Icons.logout`, pink circle |

## Interactions (UI only in Phase 1)
- Back chevron: reserved for navigation (wired in Phase 2).
- Rows: 48 × 48 tap targets with empty callbacks; destinations are not part of the supplied design set.

## Design inconsistencies / unclear
- `notification Received` keeps its lowercase first word and uppercase `Received`.
- `Rate US` keeps uppercase `US`.
- Icon artwork is approximated with Material icons because no exported assets exist for screen 42.
- Right-side accent icons on rows 3–4 are approximated as small red icons; exact glyphs cannot be identified from OCR/pixel sampling.
