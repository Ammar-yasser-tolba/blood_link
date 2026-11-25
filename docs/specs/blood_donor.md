# Blood Donar — donor list

- Source image: `Screen/19_Blood Donar.png` (385 x 826 at 1x)
- Code: `lib/screens/blood_donor.dart`
- Screen class: `BloodDonorScreen`
- Font: not identifiable with certainty; project default font is used.
- Title spelling in the design is `Blood Donar` (kept exactly; see design
  inconsistencies).

## Canvas

- Status bar is native (about 44 px in the image) and is not part of Flutter UI.
- Background: `#FFFFFF` for the whole screen.
- Content is inside `SafeArea`.
- Horizontal page gutter: 20 px (content width 345 at 385).
- The donor list scrolls vertically under a floating filter chip.

## Layout, top to bottom

### 1. Top bar

- Total height 72 including the 1 px bottom divider.
- Back chevron: 24 x 24, `#111111`, left edge at x = 20, vertically centered.
  Tap target at least 48 x 48, semantics label `Back`.
- Centered title: `Blood Donar`, 18 px, weight 600, `#111111`.
- Bottom divider: 1 px, `#F4F4F7`, full width.
- Reuse the existing `AuthTopBar` with `height: 71`, `dividerHeight: 1`.

### 2. Place selector

- Top padding: 20 below the top-bar divider.
- Bottom padding: 18 before the first card.
- Left/right padding: 20.
- Row, vertically centered:
  - `Select place`: 16 px, weight 500, `#111111`.
  - Gap 8.
  - Red map-pin icon, 18 px, `#FF4747`.
  - Gap 6.
  - `Dhaka`: 16 px, weight 500, `#FF4747`.
- The whole row is one tap target (minimum 48 px high) that will open a
  location picker later. Empty callback in this phase.
- Semantics: `Select place, current Dhaka`.

### 3. Donor list

- Full-width scroll view below the place selector.
- Card side gutters: 20.
- First card starts immediately after the selector (no extra top gap).
- Gap between cards: 16.
- Bottom content padding: 88 so the last card can scroll above the floating
  filter chip.
- Visible cards: 7 named cards, plus the top of an 8th card at the bottom edge
  of the image.

#### Donor card

- White fill, 1 px border `#E5E7EB`, corner radius 8.
- Minimum height 70; horizontal padding 16; vertical padding 12.
- Row, vertically centered:
  - Blood-group avatar: 46 x 46 circle, fill `#FFEDED`.
    - Inside: red outlined blood drop, about 24 x 28, stroke `#FF4747`.
    - Blood group text inside the drop: `B+`, about 9 px, weight 700,
      `#FF4747`.
    - The exact drop/blood-bag artwork is not available as an asset; it is
      recreated with a custom-painted drop outline plus text. Listed as a
      missing asset.
  - Gap 14.
  - Text column, start-aligned:
    - Name: 14 px, weight 500, `#111111`.
    - Gap 6.
    - Phone row: red outlined phone icon 16 px `#FF4747`, gap 6, number
      13 px, weight 400, `#111111`.
- The card is tappable (ripple only) and will open the selected donor's profile
  later. Empty callback in this phase.

#### Donor names and numbers (top to bottom)

1. `Cameron Williamson` — `+88 01818 121212` — `B+`
2. `Jenny Wilson` — `+88 01818 121212` — `B+`
3. `Robert Fox` — `+88 01818 121212` — `B+`
4. `Ronald Richards` — `+88 01818 121212` — `B+`
5. `Dianne Russell` — `+88 01818 121212` — `B+`
6. `Courtney Henry` — `+88 01818 121212` — `B+`
7. `Arlene` — `+88 01818 121212` — `B+`
   - The rest of this name is hidden behind the floating filter chip in the
     design. Only `Arlene` is shown; the hidden surname is listed as unclear.
8. Placeholder card, only the top edge is visible in the design. Use
   `Donor name` / `+88 01818 121212` / `B+` as sample content and list it as a
   placeholder.

### 4. Floating blood-group filter

- White pill, height 36, horizontal padding 14, radius 18.
- 1 px border `#FF4747`.
- Soft shadow: black at about 4-8% opacity, blur 12, offset (0, 4).
- Contents: `B+ Blood` 14 px, weight 500, `#FF4747`; gap 6; red chevron-down
  icon 18 px `#FF4747`.
- Horizontally centered, floating above the list.
- Bottom offset: 32 above the bottom safe area.
- Tappable; will open a blood-group filter later. Empty callback in this
  phase.
- Semantics: `Filter by blood group, B+ Blood`.

## States / behavior in this phase

- Static sample list, no loading, empty, or error state connected.
- Back arrow pops the route; it is a no-op when the screen is the root route.
- No bottom navigation bar in the design.
- Screen must not overflow with large text: cards grow vertically, the list
  scrolls, and the filter chip stays inside `SafeArea`.

## Design inconsistencies

- Title says `Blood Donar` instead of `Blood Donor` (kept as designed).
- All sample donors show the same `B+` group and the same phone number
  `+88 01818 121212` (kept as designed).
- The seventh donor's surname is covered by the filter chip; the eighth card
  is cut off at the bottom of the image.
