# Inbox screen specs

## Implemented in this branch

# Inbox screen — full text spec

Source: `Screen/22_Inbox.png` (375 x 812 px, 1x, RGBA). **This session's model
cannot view images**, so text, layout, sizes and colors were recovered with
Windows OCR (5x upscaling + word bounding boxes, per-region crops) and Python/PIL
pixel analysis. All strings below are the OCR-confirmed design strings; apparent
typos are kept. Anything not certain is marked explicitly as **unclear**.

## Global

- Background: solid `#FFFFFF` everywhere (status bar area too; no gradients).
- Font: no custom font in `pubspec.yaml` → Flutter default (Roboto on Android).
  No font file is identifiable in the design.
- Layout direction: LTR. No Arabic text.
- Page padding: 20 px left/right (`AppSizes.pagePadding`).
- Device status bar (not drawn by the app): time `9:41`, ~14 px; icons at right.
- SafeArea + SingleChildScrollView; tap targets ≥ 48 x 48.

## Top bar

- Back arrow: 24 x 24 at left x ~28–38, y ~72–88, dark `#191C1F`-ish near-black;
  shared `AuthTopBar`, semantics label "Back", tap target ≥ 48 x 48.
- Title: `Inbox`, centered horizontally; ~18 px, weight 600, `#000000`
  (matches `AppTextStyles.notificationTopBarTitle` / `topBarTitle`).
- Bar content height ~71 px above a ~1–3 px full-width hairline at y ~88–91,
  color `#EBEBEB`-ish (`#F4F4F7` `AppColors.divider` used in the app).

## Search field

- Rounded rectangle at x20–354, y ~136–175 (h ~39, radius ~8–10).
- Fill `#F5F5F8`, no visible border.
- Leading magnifier icon ~18 px, `#747475`-ish gray (built-in `Icons.search`).
- Placeholder: `Search name` (exact string), ~14 px, gray hint `#9CA3AF`-ish.
- Text input, single line, no label. Keeps `TextEditingController`, no logic.

## Chat list (3 rows visible in design; no section labels, no dividers)

Row structure (left → right, top → bottom):

- Circular avatar ~50 x 50 at x20; photo in design. **Missing asset** → reuse
  project `ProfileAvatar` placeholder (pale-red circle + person outline).
- Text column starts x92 (~18 px gap after avatar).
- Top line: **name** `#000000`, ~14 px, weight 500–600; **timestamp** right-
  aligned to x ~354, ending right edge, ~11 px, gray `#858585`-ish.
- Second line: **message** `saepe eveniet ut et voluptates`, ~12 px,
  `#717887`, single line in design.
- Rows have no separators; vertical gap ~13 px between rows; row padding ~12–16.
- Message is lorem-ipsum sample text in the design; kept verbatim.

### Row 1 (y ~216–257)
- Name: `Chat with admin`
- Message: `saepe eveniet ut et voluptates`
- Timestamp: `Yesterday` (OCR read `Yeasterday`; visible spelling is
  **unclear**, closest match `Yesterday`; kept as `Yesterday`).
- Avatar: photo in design; red `#FF4747` accent inside; **missing asset** →
  placeholder.

### Row 2 (y ~296–353)
- Name: `Jenny Wilson`
- **After the name**, ~16 px solid circle fill `#08A9E6` (blue). **Purpose
  unclear** (possible online dot or verified badge; no glyph inside).
  Kept as a plain blue-dot placeholder, no action.
- Message: `saepe eveniet ut et voluptates`
- Timestamp: `12:42 AM`
- Avatar: photo in design; **missing asset** → placeholder.

### Row 3 (y ~384–436)
- Name: `Robert Fox`
- Message: `saepe eveniet ut et voluptates`
- Timestamp: `12:42 AM` (OCR of this row truncated the leading `12:`, consistent
  with rows 1–2; **unclear** in the raw image).
- Avatar: photo in design; **missing asset** → placeholder.

## Interactions (UI only)

- Back arrow returns via the shared top-bar behaviour (`maybePop`).
- Chat row tappable; empty callback in this phase. **Destination (chat thread)
  screen not built** → pending connection.
- Search field editable; no filtering logic in this phase.
- No bottom navigation, no floating button, no unread badges in the design.
- No validation, no backend, no state changes.

## Recovered-but-unclear items

1. This session's model cannot render images; everything above is OCR + pixel
   recovery, not a direct visual read.
2. Blue `#08A9E6` ~16 px dot after `Jenny Wilson` — purpose unknown.
3. Row-1 timestamp spelling `Yesterday` vs OCR `Yeasterday`.
4. Row-3 timestamp `12:42 AM` partially truncated in OCR; inferred consistent.
5. Avatar photos are raster in the design; project has no matching assets →
   placeholder avatars (never invent assets).
6. Search-field placeholder `Search name` (unusual wording; kept exactly).
7. Exact hint/timestamp grays approximated (`#9CA3AF`, `#858585`, `#747475`);
   hairline `#EBEBEB` approximated with app `#F4F4F7`.


## Earlier inbox design notes (remote branch)

# Inbox — design spec

Source image: `Screens/35_Inbox.png` (375 × 812 logical px, iPhone X frame).
Screen name: **Inbox**.
Code file: `lib/screens/inbox_screen.dart`.

## Global
- Background: pure white `#FFFFFF`.
- Layout direction: LTR.
- Font: system sans-serif in the image (SF Pro on iOS). No custom brand font is identifiable; use the Flutter project default (Roboto on Android).
- SafeArea at top/bottom. Header stays pinned; the list area scrolls.
- Horizontal screen padding: 20 px.

## Status bar
- System status bar only (time `9:41`, signal / Wi-Fi / battery). Not rebuilt; the OS draws it.

## Header
- Height: ~56 px content + divider.
- Back control: left-pointing chevron, 24 × 24, stroke `#111111`, 2 px stroke, at left edge with ~8 px outer padding + 12 px hit padding. Tapping pops the current route. Icon-only → needs a Semantics/tooltip label ("Back").
- Title: `Inbox`, centered horizontally, ~20 px, weight 700, color `#111111`.
- Bottom divider: full width, 3 px tall, solid `#E5E7EB` (existing `DividerTopPages.svg`).

## Search field
- Top gap after header divider: 18 px.
- Full width inside 20 px side padding; height 48 px (design measures ~44 px; raised to 48 px to meet the minimum tap target).
- Fill: `#F3F4F6`; no border; fully rounded (radius 22).
- Leading search icon: magnifier, 20 × 20, color `#9CA3AF`, 16 px from left edge.
- Hint text: `Search name`, ~15 px, weight 400, color `#9CA3AF`.
- No visible focus ring in the design; keep the same fill when focused.
- Keyboard: text, action = search. UI only, no filtering logic.

## Conversation list
- Top gap after search: 12 px.
- Three rows, each: vertical padding 13 px, horizontal padding 20 px; avatar 50 × 50, gap 16 px to text block.
- Row divider: 1 px, `#E5E7EB`, starts at the text block left edge (86 px from screen left) and runs to the 20 px right margin. Divider appears after every row, including the last one.
- Text block:
  - Name: ~16 px, weight 600, color `#111111`, single line, ellipsis.
  - Unread badge (only row 2): circle 18 × 18, fill `#FF4747`, text `1` white ~11 px weight 600, 8 px after the name.
  - Time: top-right aligned with the name, ~12 px, weight 400, color `#9CA3AF`, 8 px gap before it.
  - Message preview: 4 px below the name row, ~13 px, weight 400, color `#6B7280`, single line, ellipsis.

### Row 1 — Chat with admin
- Avatar: 50 × 50 circle, light pink fill `#FDE8E8`, centered red blood-drop icon ~26 px, color `#FF4747`. No photo asset exists → this is the intended brand avatar.
- Name: `Chat with admin`.
- Time: `Yeasterday` (spelling kept exactly as in the design; see inconsistencies).
- Message: `saepe eveniet ut et voluptates`.
- No unread badge.

### Row 2 — Jenny Wilson
- Avatar: circular photo of a smiling person (white shirt, colorful background). Asset is missing → use a neutral circular placeholder (`#F5F5F7` fill + person icon `#9CA3AF`).
- Name: `Jenny Wilson`.
- Unread badge: `1`.
- Time: `12:42 AM`.
- Message: `saepe eveniet ut et voluptates`.

### Row 3 — Robert Fox
- Avatar: circular photo of a man in a white shirt on a dark background. Asset is missing → same neutral placeholder as row 2.
- Name: `Robert Fox`.
- Time: `12:42 AM`.
- Message: `saepe eveniet ut et voluptates`.
- No unread badge.

## Interactions (UI only)
- Back chevron: pop.
- Search field: accepts text, no filtering.
- Each conversation row: tappable (48 px+ target via the full 76 px row), empty callback — no chat screen exists yet.

## Missing / unclear
- Jenny Wilson and Robert Fox avatar photos: no assets in the project. Placeholder used.
- Exact font: not identifiable beyond "system sans"; project default used.
- Exact search-field fill could be `#F3F4F6` or `#F5F5F7`; chose `#F3F4F6` (slightly cooler/greyer than the design's white).
- Badge size is small in the image (≈18 px); approximate.
- Header title size is between 18 and 20 px; chose 20 / w700.

## Design inconsistencies
- `Yeasterday` should be `Yesterday` — kept as designed.
- Message preview is Latin lorem ipsum (`saepe eveniet ut et voluptates`) while the app is English — kept as designed.
