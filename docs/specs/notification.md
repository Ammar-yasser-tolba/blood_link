# Notification screen — full text spec

Source: `Screen/21_Notification.png` (375 x 812 px, 1x). Recovered via Windows OCR on
5x crops plus pixel/color analysis because this session's model cannot view images.
All strings below are the OCR-confirmed design strings, including apparent typos;
keep them exactly as written. Unknown items are marked explicitly.

## Global

- Background: solid `#FFFFFF` on every pixel of the page.
- Font: no custom font in `pubspec.yaml` → Flutter default (Roboto on Android).
- Layout direction: LTR. No Arabic text.
- Device status bar (not drawn by the app): time `9:41` at x21–49, y17–28,
  black, ~14 px bold; status icons at x285–354, y17–28.

## Top bar

- Back arrow: 24 x 24 asset `assets/images/Icons/ArrowBack.svg`, centered at
  x29–38 / y73–87 (tap target >= 48 x 48, semantics label "Back").
- Title: `Notification`, centered horizontally at x137–237, glyph y73–87;
  18 px, weight 600, color `#000000` (matches `AppTextStyles.topBarTitle`).
- Bar content height 71 px above a 1 px full-width divider at y116,
  divider color `#F4F4F7` (matches `AppColors.divider`).

## Section labels

- `Today`: left x20, glyph y140–150, 14 px, weight 500, color `#757575`.
- `Yesterday`: left x20, glyph y390–400, same style.
- Gap from the divider (y116) to the `Today` glyph top: 24 px.
- Gap from the `Yesterday` glyph bottom to the next item: 24 px.

## Notification rows (all left-aligned)

Each row: circular icon badge at left x20–75 (56 x 56), text column starts
x92–93 (17–18 px gap after the badge). Row separators are 1 px `#E5E5E5`,
inset x20–354 (335 px wide). Divider rows are at y261, y365, y511, y639.
Vertical gap between a row's last text and its divider: ~16–20 px.
Gap between consecutive rows inside a group: ~17 px.

### Row 1 — Today (badge circle y174–229)
- Badge fill `#2CC485` (green), 56 px circle, white glyph inside.
  The exact glyph is **unclear** (it looks like a symmetric outlined mark with
  three small cut-outs); use a semantic placeholder icon and list as missing.
- Title: `Blood Camp`, 14 px, weight 500, `#000000`, glyph y181–191.
- Subtitle: `Dhaka Center create donation nere you!`, 12 px, `#717887`,
  glyph y205–215. (`nere` is in the design; keep it.)
- Time: `12:42 AM`, 11 px, `#9CA3AF`, glyph y233–241, left-aligned under subtitle.

### Row 2 — Today (badge circle y278–333)
- Badge fill `#F45152` (red), white glyph inside. Exact glyph is **unclear**
  (a diagonal white stroke); use a semantic placeholder and list as missing.
- Title: `Blood Request`, 14 px, weight 500, `#000000`, glyph y285–295.
- Subtitle: `Mohmd Search O- Blood`, 12 px, `#717887`, glyph y309–319.
  (`Mohmd` and `O-` are OCR-confirmed design text; keep them.)
- Time: `12:42 AM`, 11 px, `#9CA3AF`, glyph y337–345.

### Row 3 — Yesterday (badge circle y424–479)
- Badge fill `#1778F2` (Facebook blue), white Facebook `f` glyph (identified
  from the pixel shape; Flutter `Icons.facebook` is a close built-in match).
- Title: `Facebook live`, 14 px, weight 500, `#000000`, glyph y431–441.
- Subtitle: `Dhaka blood will live roday @ 9 PM`, 12 px, `#717887`,
  glyph y455–465. (`roday` is in the design; keep it.)
- Time: `12:42 AM`, 11 px, `#9CA3AF`, glyph y483–491.

### Row 4 — Yesterday (badge circle y528–583)
- Badge fill `#F45152`, white chat-bubble glyph with a small centre tail
  (identified from the pixel shape; `Icons.chat_bubble_outline` is a close match).
- Title: `Message request`, 14 px, weight 500, `#000000`, glyph y538–548.
- Subtitle: `Message recive From Dimen. For reply`, 12 px, `#717887`,
  glyph y559–569. (`recive` and `Dimen.` are OCR-confirmed design text; keep them.)
- Inline link: `click here`, 12 px, `#717887`, glyph y577–587, directly under
  the subtitle at x92; tappable (semantics label "click here").
- Time: `12:42 AM`, 11 px, `#9CA3AF`, glyph y611–619.

## Bottom

- Remaining area from y639 to y812 is empty white. No bottom navigation bar,
  no floating button, no unread badges and no cards with backgrounds.

## Interactions (UI only)

- Back arrow returns via the existing shared top-bar behaviour.
- Each row and the inline `click here` link are tappable but keep empty
  callbacks in this UI-only phase.
- No text fields, no keyboard, no validation, no backend state.
