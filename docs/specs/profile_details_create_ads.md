# Profile Details — Create Ads tab

- Source image: `Screen/18_User Profile.png` (375 x 982, 1x)
- Code: `lib/screens/profile_details.dart` (same screen as the About tab,
  `docs/specs/profile_details.md`)
- Screen class: `ProfileDetailsScreen`
- Font: not identifiable with certainty; project default font is used.

## Canvas

- Status bar is native (44 px in the image) and not part of Flutter UI.
- Top section background (status bar, top bar, profile header): `#FFFFFF`.
- Body background below the header: `#FCFCFD`.
- Page scrolls vertically inside `SafeArea`.
- Content width at 375: 335 px (20 px side gutters).

## Layout, top to bottom

### 1. Top bar

- Total height 72 including the bottom divider. Same as the About tab.
- Back chevron: 24 x 24 asset `assets/images/Icons/ArrowBack.svg`, `#111111`,
  left edge at x = 20, vertically centered.
- Centered title: `Profile Details`, 18 px, weight 600, `#111111`.
- Bottom divider: 1 px, `#F4F4F7`, full width.

### 2. Profile header (white)

- Gap after the top divider: 24.
- Centered circular avatar: 72 x 72. The design shows a photo; no avatar
  asset exists, so the shared `ProfileAvatar(size: 72)` placeholder is used.
- Gap: 16.
- Name: `Cameron Williamson`, 16 px, weight 700, `#111111`, centered,
  height 1.4.
- Gap: 8.
- Blood line: `A+ Blood`, 14 px, weight 400, `#111111`, centered,
  height 1.43.
- Gap: 12.
- Action buttons, centered as a row, gap 17:
  - `Chat Now`: 113 x 44, radius 6, filled `#FF4747`, white label,
    14 px, weight 500.
  - `Call`: 113 x 44, radius 6, white fill, 1 px border `#FF2D2D`,
    label `#FF2D2D`, 14 px, weight 500.
- Bottom white gap after the buttons: 24.

### 3. Create Ads tab header

- The tab header sits on the body background (`#FCFCFD`), not inside a
  white card.
- Width 335 (20 px page gutters), height 54.
- Two equal halves. Labels: `About` and `Create Ads`, 14 px, weight 600,
  `#111111`, centered.
- Active tab is `Create Ads`.
- Bottom rule: 1 px. The active half is `#FF2D2D`; the inactive half is
  `#F4F4F7`.

### 4. Ad card

- Gap below the tab rule: 18.
- Width 335, white fill, radius 12.
- Soft shadow: black at ~4% opacity, blur 16, offset (0, 6).
- Height ~108. Padding 16 left / 16 right / 20 top / 20 bottom.
- Left badge: 44 x 44 circle, very pale red fill `#FFEDED`, 1 px border
  `#FFDADA`, centered `B+` text, 14 px, weight 600, `#FF2D2D`.
  The reference also shows a small glyph in the badge; it is unclear, so the
  badge is kept as a text-only placeholder.
- Gap badge → text column: 16.
- Text column, left aligned:
  - Title: `Emergency B+ Blood Needed`, 14 px, weight 600, `#111111`,
    height 1.43, one line.
  - Gap: 8.
  - Meta row: hospital building glyph, 16 x 16, `#828282`; gap 6;
    `Hospital Name`, 12 px, weight 400, `#757575`, height 1.4.
  - Gap: 4.
  - Meta row: clock glyph, 16 x 16, `#828282`; gap 6;
    `12 Feb 2022`, 12 px, weight 400, `#757575`, height 1.4.

### 5. Rest of the page

- No About section and no social section on this tab.
- Empty body background below the card; bottom padding 20.
- The page does not show a bottom navigation bar.

## Tab behaviour

- `About` and `Create Ads` are two states of the same screen.
- Tapping a tab selects it locally; the content below switches.
- No tab animation is shown in the design, so no animation is required.

## Colors used

| Token | Hex |
|---|---|
| Primary red | `#FF4747` |
| Accent red (Call / underline / badge text) | `#FF2D2D` |
| Pale red badge fill | `#FFEDED` |
| Pale red badge border | `#FFDADA` |
| Body background | `#FCFCFD` |
| Card / header | `#FFFFFF` |
| Text | `#111111` |
| Muted meta text | `#757575` |
| Meta icons | `#828282` |
| Divider | `#F4F4F7` |

## Reuse

- `AuthTopBar` with `height: 71`, 1 px divider.
- `ProfileAvatar` placeholder for the missing photo.
- Shared action button, tab bar, detail row and social button from the About
  tab (`lib/widgets/profile_details_widgets.dart`).
- Colors, sizes and text styles live in the shared `lib/core` files.

## Design inconsistencies

- The tab header is inside the white details card on the About tab, but on the
  gray page background on the Create Ads tab. Kept as designed and reported.
- The profile is `A+ Blood`, while the ad asks for `B+` blood. Kept as designed.
- The tab is labelled `Create Ads`, but the card is a blood-request ad.
- No empty state / ad list is shown; only one ad exists in the design.

## Missing / unclear

- No avatar photo asset; shared placeholder used.
- The small glyph inside the `B+` badge is unclear; text-only badge kept.
- The hospital/clock glyphs do not match the design exactly; Material
  placeholders are used.
- No ads data source exists, so the card uses the design's sample content.
- Font family unknown; project default is used.
