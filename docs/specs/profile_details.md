# Profile Details — User Profile

- Source image: `Screen/17_User Profile.png` (375 x 982, 1x)
- Code: `lib/screens/profile_details.dart`
- Screen class: `ProfileDetailsScreen`
- Font: not identifiable with certainty; project default font is used.

## Canvas

- Status bar is native (44 px in the image) and not part of Flutter UI.
- Top section background: `#FFFFFF`.
- Body background below the action buttons: `#FCFCFD`.
- Page scrolls vertically inside `SafeArea`.
- Content width at 375: 335 px (20 px side gutters).

## Layout, top to bottom

### 1. Top bar

- Total height 72 including the bottom divider.
- Back chevron: 24 x 24 asset `assets/images/Icons/ArrowBack.svg`,
  `#111111`, left edge at x = 20, vertically centered.
- Centered title: `Profile Details`, 18 px, weight 600, `#111111`.
- Bottom divider: 1 px, `#F4F4F7`, full width.
- Reuse `AuthTopBar` with a new optional height parameter (default stays 56
  for the existing screens).

### 2. Profile header (white)

- Gap after the top divider: 24.
- Centered circular avatar: 72 x 72, photo in the design. No avatar asset
  exists, so reuse the shared `ProfileAvatar(size: 72)` placeholder.
- Gap: 16.
- Name: `Cameron Williamson`, 16 px, weight 700, `#111111`, centered,
  height 1.4.
- Gap: 8.
- Blood line: `A+ Blood`, 14 px, weight 400, `#111111`, centered,
  height 1.43.
- Gap: 12.

#### Action buttons

- Centered row, gap 17.
- Both buttons: 113 x 44, radius 6, label 14 px, weight 500.
- `Chat Now`: filled `#FF4747`, white label, no border.
- `Call`: white fill, 1 px border `#FF2D2D`, label `#FF2D2D`.
- Empty callbacks in this phase.
- Bottom gap before the body background: 24.

### 3. Body background

- Starts after the action buttons, color `#FCFCFD`, full width.
- Top padding: 0; the card starts immediately at the body top.

### 4. Details card

- Width 335 (20 px side gutters), white fill, radius 12.
- Soft shadow: black at ~4% opacity, blur 16, offset (0, 6).
- Card height ~388 (top y = 360, bottom y = 748 in the image).

#### Tabs

- Height 54, two equal halves.
- Labels: `About` and `Create Ads`, 14 px, weight 600, `#111111`,
  centered.
- Bottom border: 1 px `#F4F4F7` across the full card width.
- Active tab `About`: 1 px `#FF2D2D` underline across its half.
- `Create Ads` has no content in the design.

#### Detail rows

- Gap below the tab border: 32.
- Six rows, each 49 high.
- Divider between rows: 1 px `#F4F4F7`, inset 20 left / 21 right from the
  card edge.
- Row horizontal padding: 18 left / 20 right.
- Leading icon: 24 x 24 pale red circle `#FFDADA`, glyph `#FF2D2D`,
  approx. 14-16 px.
- Gap icon → label: 11.
- Label: 14 px, weight 400, `#111111`.
- Value: 14 px, weight 400, `#111111`, right aligned.
- Bottom padding inside card after the last row: 4.

Rows and exact values:

| Icon (Material placeholder) | Label | Value |
|---|---|---|
| `Icons.person_outline` | `Age` | `30` |
| `Icons.location_on_outlined` | `Gender` | `Male` |
| `Icons.play_arrow_outlined` | `City` | `Dhaka` |
| `Icons.public` | `Country` | `Bangladesh` |
| `Icons.phone_outlined` | `Mobile` | `Bangladesh` |
| `Icons.email_outlined` | `Email` | `Bangladesh` |

### 5. About section

- Gap below the card: 24.
- Heading: `About User`, 16 px, weight 700, `#111111`.
- Gap: 8.
- Paragraph, 14 px, weight 400, height 1.43, muted gray (`#757575` used as
  the shared placeholder; exact gray is affected by antialiasing), left
  aligned, exact text:
  `libero tempore, cum soluta nobis est eligendi optio`
  `cumque nihil impedit quo minus id quod maxime placeat`
  `facere possimus`
- Gap: 24.

### 6. Social section

- Heading: `Social Media`, 16 px, weight 700, `#111111`.
- Gap: 16.
- Left-aligned row of four buttons, not stretched across the page.
- Each button: 48 x 48, white fill, radius 8, 1 px brand-colored border.
- Gap: 12.
- Icon: approx. 20 x 20, brand-colored.
- Buttons and order: Facebook, Twitter, Telegram, LinkedIn.
- Bottom padding: 20.

## Colors used

| Token | Hex |
|---|---|
| Primary red | `#FF4747` |
| Accent red (icons / Call / underline) | `#FF2D2D` |
| Pale red icon circle | `#FFDADA` |
| Body background | `#FCFCFD` |
| Card / top section | `#FFFFFF` |
| Text | `#111111` |
| Muted paragraph | `#757575` |
| Divider | `#F4F4F7` |
| Facebook | `#1877F2` |
| Twitter | `#1DA1F2` |
| Telegram | `#0088CC` |
| LinkedIn | `#0077B5` |

## Reuse

- `AuthTopBar` (extended with optional height).
- `ProfileAvatar` (placeholder for the missing photo).
- New shared widgets in `profile_widgets.dart`: compact action button,
  profile tab bar, detail row, social icon button.
- Colors/sizes/text styles go into the shared core files.

## Design inconsistencies

- `Mobile` and `Email` both show `Bangladesh` instead of a phone/email.
  Kept exactly as designed and reported.
- The `City` glyph is a play/send-like triangle, not a typical city icon.
- `Create Ads` is a tab on a personal profile with no content shown.
- Paragraph starts lowercase and is lorem ipsum.

## Missing / unclear

- No avatar photo asset; shared placeholder is used.
- No brand SVG assets for Twitter, Telegram, or LinkedIn; Material
  placeholders are used. Facebook uses a Material brand icon.
- Exact muted paragraph gray is unclear because of antialiasing; shared
  `#757575` is used.
- Font family unknown; project default is used.
