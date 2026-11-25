# Screen specs

Full text specs for screens built in this session. The source images are opened
only once; later checks read these specs, never the images.

## Upload Your Image — Profile Setup step 3

- Source image: `Screen/13_Profile Information 3.png` (375 x 812, 1x)
- Code: `lib/screens/profile_photo.dart`
- Route: `AppRoutes.profilePhoto` (`/profile-photo`)
- Screen class: `ProfilePhotoScreen`

### Canvas

- Background: `#FFFFFF` (white), edge to edge.
- The iOS status bar in the image (9:41, signal, wifi, battery) is the native
  system bar, not Flutter UI.
- Font: not identifiable with certainty from the image; the project has no
  custom font in `pubspec.yaml`. Use the project default font (same as the
  earlier screens).
- Content sits inside `SafeArea`; the page scrolls when the viewport is short.
- The bottom action button stays pinned to the bottom of the safe area, with
  20 px side gutters and 20 px bottom padding.

### Layout, top to bottom

#### 1. Top bar

- Height: 56 logical px.
- Back chevron: 24 x 24 asset `assets/images/Icons/ArrowBack.svg`, `#111111`,
  left edge at x = 20, vertically centered. Tappable area 48 x 48.
- No title.
- Bottom hairline: 1 px, `#F4F4F7`, full width (y = 99 in the image).
- Reuse `AuthTopBar(dividerHeight: 1, dividerColor: AppColors.divider)`.

#### 2. Page header

- Horizontal padding: 20 left / right.
- Top padding: 24; bottom padding: 24.
- Row, baseline aligned:
  - Left: `Profile Setup`, 24 px, weight 700, color `#111111`, height 1.2.
  - Right: `Skip`, 14 px, weight 400, color `#111111`.
- Gap below the row: 12.
- Subtitle, full width, 14 px, weight 400, height 1.43, color `#111111`:
  `It's Optional. You can fill it out later. Go to the next step by clicking the Skip button`
  (wraps to two lines at 375 px width).
- Bottom divider: 1 px, `#F4F4F7`, full width (y = 228 in the image).
- Reuse `ProfileSetupHeader` via `ProfileStepScaffold`.

#### 3. Avatar + section title

- Gap after the header divider: 24.
- Centered circular avatar: 66 x 66, fill `#FFEDED`, no border.
- Inside the avatar: open-shoulder person outline, red `#FF4747`, line weight
  1.8, approximately 23 x 23.
- Gap: 12.
- Centered title: `Upload Your Image`, 16 px, weight 700, color `#111111`,
  height 1.4.
- Gap to the upload box: 24.

#### 4. Upload box

- Full width inside the 20 px gutters (335 px at 375 width).
- Height: 120.
- White fill, no shadow.
- 1 px dashed border, color `#E0E0E9`, dash length 7, gap 7, rounded corners
  radius 12. The dashes follow the rounded outline.
- The whole box is the tap target for choosing a photo.
- Contents centered horizontally and vertically:
  - Image glyph: outlined picture icon, 28 x 28, color `#757575`
    (`Icons.image_outlined`).
  - Gap: 14.
  - Label: `Upload your profile photo`, 14 px, weight 400, color `#111111`,
    height 1.43, centered.
- Gap below the box: 14.

#### 5. Helper text

- Left aligned at the 20 px gutter.
- `Upload upto 1MP`, 12 px, weight 400, color `#111111`, height 1.4.
- Keep the wording exactly as designed (`upto`, `1MP`).

#### 6. Home button

- Pinned to the bottom of the safe area.
- Full width inside the 20 px gutters, height 44, radius 8.
- Fill `#FFDADA` (disabled primary tint).
- Label: `Home`, 15 px, weight 600, white, centered.
- Bottom padding: 20.
- In the design the button is in the disabled state because no photo is chosen.
- Code keeps the pale disabled appearance and uses an empty callback; the
  destination screen is built out of order.
- The large empty area between the helper text and the button is intentional.

### Colors used

| Token | Hex |
|---|---|
| Primary red | `#FF4747` |
| Disabled primary | `#FFDADA` |
| Avatar wash | `#FFEDED` |
| Upload dashed border | `#E0E0E9` |
| Divider | `#F4F4F7` |
| Text | `#111111` |
| Upload icon | `#757575` |

### Reuse decisions

- `AuthTopBar`, `ProfileSetupHeader`, `ProfileAvatar`, `PrimaryButton` and
  `ProfileStepScaffold` are reused from `lib/widgets/`.
- `ProfileStepScaffold` gains an optional `pinActionToBottom` flag (default
  `false`) so this screen can pin `Home` while the two earlier profile steps
  keep their current layout.
- The dashed container becomes `DashedUploadBox` in
  `lib/widgets/profile_widgets.dart`, reusable for any future upload area.
- New measurements live in `lib/core/app_sizes.dart`; the dashed border color
  lives in `lib/core/app_colors.dart`.

### Design inconsistencies

- `Upload upto 1MP` is a typo; kept exactly as designed.
- `Skip` implies the photo step is optional, yet `Home` is shown disabled when
  no photo is selected. The design only shows the empty/disabled state.
- The screen has no visible indication of how to remove/replace a chosen photo.

### Pending connections

- `Skip` and `Home` are empty callbacks; the Home destination screen is built
  out of order.
- Photo picking is not wired: no image-picker service exists yet.

### Missing / unclear

- The exact font family cannot be identified; project default is used.
- The status-bar styling is native and not reproduced in Flutter.
