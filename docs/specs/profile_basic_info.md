# Basic Information — Profile Setup step 2

- Source image: `Screen/11_Profile Information 2.png` (375 x 944, 1x)
- Code: `lib/screens/profile_basic_info.dart`
- Route: `AppRoutes.profileBasicInfo` (`/profile-basic-info`)
- Screen class: `ProfileBasicInfoScreen`

## Canvas

- Background: `#FFFFFF` (white).
- The iOS status bar in the image (9:41, signal, wifi, battery) is the native
  system bar, not part of the Flutter UI.
- Font: the design font cannot be identified with certainty from the image and
  the project has no custom font in `pubspec.yaml`; use the project default
  font. (Existing screens also use the default font.)
- All content is inside `SafeArea` + `SingleChildScrollView`.

## Layout, top to bottom

### 1. Top bar

- Height: 56 logical px.
- Back chevron: 24 x 24, `#111111`, left edge at x = 20, vertically centered.
  Tappable area 48 x 48. Uses `assets/images/Icons/ArrowBack.svg`.
- No title in the top bar.
- Bottom hairline: 1 px, `#F4F4F7`, full width.
- Reuse `AuthTopBar(dividerHeight: 1, dividerColor: AppColors.divider)`.

### 2. Page header

- Horizontal padding: 20 left / right.
- Top padding: 24; bottom padding: 24.
- Row, baseline aligned:
  - Left: `Profile Setup`, 24 px, weight 700, color `#111111`, height 1.2.
  - Right: `Skip`, 14 px, weight 400, color `#111111`.
- Gap below the row: 12.
- Subtitle, full width, 14 px, weight 400, height 1.43, color `#111111`:
  `It's Optional. You can fill it out later. Go to the next step by clicking the Skip button`
- Bottom divider: 1 px, `#F4F4F7`, full width.

### 3. Avatar + section title

- Gap after the header divider: 24.
- Centered circular avatar: 66 x 66, fill `#FFEDED`, no border.
- Inside the avatar: red glyph `#FF4747`, approximately 26 x 26.
  The exact glyph is a custom blood-bag/blood-drop illustration; no matching
  SVG exists in `assets/`. Placeholder used: `Icons.bloodtype_outlined`
  (see “Unclear / missing”).
- Gap: 12.
- Centered title: `Basic Information`, 16 px, weight 700, color `#111111`,
  height 1.4.
- Gap to first label: 24.

### 4. Form (horizontal padding 20)

Labels: 14 px, weight 400, color `#111111`, height 1.43.
Gap between a label and its control: 10.

#### Date of Birth

- Label: `Date of Birth`.
- Field: full width, height 40, radius 8, white fill, 1 px border `#E5E7EB`.
- Left padding 14, right padding 12.
- Hint: `Select date`, 14 px, color `#757575`.
- Trailing icon: calendar outline, 18 x 18, color `#828282`.
- Field is read-only; tapping it will open the date picker (wired in Phase 2).
- Gap below field: 8.
- Right-aligned helper: `Your age - 0`, 14 px, weight 400, color `#111111`.
  The number is the computed age from the selected date; `0` is the empty
  placeholder shown in the design.
- Gap after helper: 22.

#### Gender

- Label: `Gender`.
- Dropdown field: full width, height 44, radius 8, white fill, 1 px border
  `#E5E7EB`; left padding 14, right padding 8.
- Hint when empty: `Select gender`, 14 px, color `#757575`.
- Trailing icon: `Icons.arrow_drop_down`, 24 x 24, color `#828282`.
- Gap after: 18.

#### I Want to donate blood

- Label: `I Want to donate blood`.
- Dropdown field: same metrics as Gender.
- Selected value in the design: `Yes` (14 px, `#111111`). Options: `Yes`, `No`.
- Gap after: 18.

#### About yourself

- Label: `About yourself`.
- Text area: full width, height 144, radius 8, white fill, 1 px border
  `#E5E7EB`, padding 14.
- Hint: `Type about yourself`, 14 px, color `#757575`, aligned top-left.
- Multi-line, scrolls internally when the text is longer than the box.
- Gap after: 32.

### 5. Next button

- Full width (20 px page gutters), height 46, radius 8.
- Fill in the design: `#FFDADA` (disabled primary tint).
- Label: `Next`, 15 px, weight 600, white, centered.
- Bottom padding: 20.
- The design shows the disabled state because the form is empty. In Phase 2
  the button enables after the required choices are made; `Skip` is the
  bypass path described in the subtitle.

## Colors used

| Token | Hex |
|---|---|
| Primary red | `#FF4747` |
| Disabled primary | `#FFDADA` |
| Avatar wash | `#FFEDED` |
| Field border | `#E5E7EB` |
| Divider | `#F4F4F7` |
| Text | `#111111` |
| Placeholder | `#757575` |
| Muted icon | `#828282` |

## Design inconsistencies

- Subtitle says the step is optional, yet `Next` is shown disabled when empty.
  Assumption for Phase 2: Date of Birth + Gender are required for `Next`;
  `Skip` bypasses the step.
- `Your age - 0` is displayed even before a date is selected.
- The `Skip` action is black text, not the usual red link style.

## Unclear / missing

- The red glyph inside the 66 px avatar is a custom blood-bag/blood-drop
  illustration. No matching SVG exists in `assets/images/Icons/`. A Material
  placeholder (`Icons.bloodtype_outlined`) is used until the real asset is
  supplied.
- The font family is not identifiable with certainty; project default is used.
- The date-picker sheet, gender menu, and donate menu are not shown in the
  design; standard Material pickers/menus are used.
