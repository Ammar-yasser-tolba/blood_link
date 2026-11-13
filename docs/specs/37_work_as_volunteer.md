# Work as volunteer — design spec

Source image: `Screens/37_Work as volunteer.png` (375 × 812 logical px, iPhone X frame).
Screen name: **Work as volunteer**.
Code file: `lib/screens/work_as_volunteer_screen.dart`.

> Measurement note: this model cannot receive image pixels directly. The source image was read once with Windows OCR (text + word boxes) and sampled with `System.Drawing` (colours, edges, radii). All values below are measured from the 375×812 screenshot; where a font metric cannot be measured, the closest project token is used and marked approximate.

## Global
- Background: pure white `#FFFFFF`.
- Layout direction: LTR.
- Font: system sans-serif (SF Pro in the iOS capture). No custom brand font is identifiable → use the project default (Roboto on Android / system on iOS).
- SafeArea top/bottom; whole content scrolls (`SingleChildScrollView`) so nothing clips with the keyboard open.
- Horizontal screen padding: 20 px.
- Status bar: OS-drawn only (`9:41`, signal/Wi-Fi/battery). Not rebuilt.

## Header
- Back control: left-pointing chevron, visual 12 × 24 px, bounding box x29–40 / y68–91. Use existing `ArrowBack.svg` 24 × 24 with a 48 × 48 hit target and `Semantics(label: 'Back')`.
- Title: `Work as volunteer`, centered horizontally, measured ink box x110–264 / y73–88. Estimated 18 px, weight 600, colour `#000000`.
- No divider under the header.

## Hero card (red)
- Box: x20–354, y136–263 → width 335, height 128, corner radius ~14, fill `#FF4747`. 20 px side margins.
- Text block starts at x44 (24 px inside the card).
- Line 1: `If you wish, you can join` — ink box x45–194 / y164–179.
- Line 2: `with us as volunteer` — ink box x44–174 / y184–195.
- Text colour `#FFFFFF`; estimated 14 px, weight 400; line gap ~5 px (baseline spacing ~20 px).
- Button: white rounded rectangle x44–137 / y208–239 → 94 × 32, radius ~8.
  - Label `Join Now`, ink box x66–114 / y220–228, estimated 12 px weight 600, colour `#111111`, centered.
  - Tap target meets 48 px via an inflated hit area / minimum-size wrapper.
- Exported illustration: `assets/images/photos/Smiling Blood Donation Team Against Globe_37.png`.
  - Placed on the right of the red card, best fit x215–335 / y160–248 → ~120 × 88 px, aspect ratio 1465:1074 (~1.364).
  - Use `Image.asset` with `BoxFit.contain`, `semanticLabel`, and `errorBuilder`; no redrawing, no shapes. Keep the responsive width (≈32% of a 375 px screen) and derive height from `AspectRatio`.
  - Visible subject pixels measure x225–329 / y155–241; the asset's own red background blends into the card.

## Supporting copy
- Top gap after red card: 54 px (card bottom y263 → first ink y317).
- Left margin: 20 px. Ink box x20–333 / y317–348.
- Text, exact:
  - `They are all working as our volunteers. They work`
  - `hard to make It a success.`
- Colour `#000000`, estimated 14 px, weight 400, line spacing ~20 px.

## Volunteer rows
Three bordered cards, full content width x20–354 (width 335), white fill, 1 px border `#E5E5E5`, radius ~14.
- Row 1: y371–458 (height 87).
- Row 2: y475–562 (height 87), gap 17 px from row 1.
- Row 3: y579–666 (height 87), gap 17 px from row 2.
- Each row: avatar 56 × 56 circle at x36–92 (16 px inside the card), vertically centered. The designs show personal photos; no exported assets exist → neutral circular placeholder (`#F5F5F7` fill, `#9CA3AF` person icon) for all three.
- Text column starts at x104 (~138 px wide), vertically centered:
  - Name: estimated 16 px, weight 600, `#000000`, centered in the text column.
  - Role: estimated 12 px, weight 400, `#656C7D`, centered, ~13 px below the name.
- Row 1: `Guy Hawkins` (ink x128–213 / y398–413), `Acts asa blood collector` (ink x104–239 / y426–436).
- Row 2: `Kristin Watson` (ink x129–225 / y502–514), `Acts asa social activity` (ink x104–231 / y530–542).
- Row 3: `Albert Flores` (ink x128–212 / y606–618), `Acts asa news collector` (ink x104–236 / y634–644).
- Rows are visually static in this stage; if tappable later, give them a 48 px+ target.

## Interactions (UI only in Phase 1)
- Back chevron: reserved for navigation (wired in Phase 2).
- `Join Now`: empty callback in Phase 1; later submits the volunteer application (needs backend).
- Volunteer rows: no action visible; empty callbacks if made tappable.

## Design inconsistencies (kept as designed)
- `Acts asa …` on all three roles (missing space) — kept verbatim.
- `hard to make It a success.` — capital `It` kept verbatim.

## Missing / unclear
- Exact font family not identifiable → project default used.
- Exact font weights/sizes are estimated from OCR ink boxes (18/14/12/16 px); the project's existing text tokens are the closest match.
- The three volunteer photos have no exported assets → placeholders used.
- Illustration placement is derived by template-matching the exported PNG against the screenshot (±2 px); its red background blends into the card.
