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
