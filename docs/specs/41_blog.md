# Blog — design spec

Source image: `Screens/41_Blog.png` (375 × 812 logical px, iPhone X frame).
Screen name: **Blog**. Code file: `lib/screens/blog_screen.dart`.

> Measurement note: vision input is unavailable on `opencode/big-pickle`. The image was read once with Windows OCR (text + word boxes) and sampled with `System.Drawing` for colours and bounds. Font metrics are inferred from OCR ink boxes.

## Global
- Background: pure white `#FFFFFF`. LTR. SafeArea; full page scrolls with `SingleChildScrollView`.
- Font: system sans-serif; no custom font identifiable → project default.
- Status bar (`9:41`) is OS-drawn and not rebuilt.

## Header
- Back chevron at left (~x29–40 / y68–91); use `ArrowBack.svg` 24 × 24, 48 × 48 hit target, `Semantics(label: 'Back')`.
- Title: `Blog`, centered, ink x169–205 / y73–92. Estimated 18 px, weight 600, `#000000`.
- No divider.

## Search field
- Rounded filled field x20–354 / y136–176 (height 40, radius ~20), fill `#F5F5F8`.
- Search icon at x37–55 / y147–165, estimated 18 px, `#000000`.
- Hint `Search topics`, ink x72–160 / y150–165, estimated 13 px, `#6B7280`.
- UI only: a `TextEditingController` and `FocusNode` are owned by the screen; no search/filter logic.

## Featured article
- Large image card x20–354 / y208–387 (width 334, height 179, radius ~12). Top gap from search field: 32 px.
- Text overlay in the lower-left (x36 start; title ink y324–342, date ink y353–371):
  - Title: `Wh?t&o do after donating blood`, estimated 14 px, weight 600, white.
  - Date: `@ 02 Aug 2021`, estimated 12 px, white with slight opacity.
- No exported asset exists → use a rounded placeholder with semantic label.

## Article list
Three horizontal rows. Thumbnail placeholders x20–160 (width 140), text column starts x165 (5 px gap).
- Row tops: y404, y540, y676. Row pitch: 136 px. Thumbnail height ≈136 px. Radius ~12.
- Row 1 title: `After your donation -` / `Give Blood` (two lines, ink y430–467). Date y485–503.
- Row 2 title: `Benifits of blood` / `donation` (two lines, ink y566–603). Date y621–639.
- Row 3 repeats row 1 title at y702–739; date y757–775.
- Title style: estimated 14 px, weight 600, `#000000`, line spacing ~1.2.
- Date style: estimated 12 px, colour `#6B7280`.
- No exported assets exist → use rounded placeholders with semantic labels.

## Interactions (UI only in Phase 1)
- Back chevron: reserved for navigation (wired in Phase 2).
- Search field: focusable only; no action.
- Featured card and rows: no visible button affordance; static UI, no tap action.

## Design inconsistencies / unclear
- `Wh?t&o` and `Benifits` are kept verbatim.
- `After your donation -` is kept with its trailing hyphen and line break.
- Dates (`@ 02 Aug 2021`) are kept verbatim.
- Image content cannot be reproduced without exported assets; placeholders are used and reported.
