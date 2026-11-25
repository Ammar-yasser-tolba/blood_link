# Delete Account (screen 50)

- Source: `Screen/50_Delete Account.png` (375 x 812 logical design pixels).
- Screen name: Delete Account — a Settings page visible behind a centred confirmation dialog.
- Font: DM Sans (project font at `assets/fonts/DMSans.ttf`); exact font weight not measurable from the image.

## Background / overlay
- Entire page behind the dialog is dimmed by a grey scrim: sampled `#8B8B8B` (white under ~45% black overlay).
- No separate background colour is visible outside the scrim.

## Settings page behind the dialog (top to bottom)
- Status bar: `9:41` at x34, y18-27, dark text on the scrim.
- Back arrow at x23-29, y69-77 (outlined arrow, exact icon style not measurable).
- Centred title `Settings` at x156-219, y66-82; bold-looking, approximately 18-20 px.
- Thin divider rows / list rows follow, all dimmed by the scrim:
  - `Language` label at x61-118, y131-144 (approx 15 px).
  - `Country` label at x60-108, y196-210 (approx 15 px).
  - `Mood` label at x61-93, y258-268; a trailing switch/control is visible at x325-353, y258-273 (control type not fully clear; treat as a generic trailing control).
  - `Share App` label at x60-121, y521-530 (approx 14 px).
  - `Delete Account` label at x61-152, y586-595 (approx 14 px).
  - `Logout` label at x61-102, y651-660 (approx 14 px).
- Row separators are barely visible under the scrim; exact colour/thickness cannot be measured reliably. Keep simple thin dividers.
- Text colour under scrim is dark grey; sampled darkest text pixels `#585858`.

## Confirmation dialog (foreground)
- White rounded panel: x20-355, y310-502 (width 335, height 192); corner radius approximately 12-14 px; shadow not measurable.
- Title: `Delete Account`, centred, x129-245, y349-360; glyph height 12 px, approximately 16 px font, medium/semibold, dark near-black.
- Message: `Are you Sure, you want to delete account?`, centred, x63-313, y395-405; glyph height 11 px, approximately 13-14 px font, dark grey. Exactly one line in the design; preserve this wording and capitalization.
- Two side-by-side buttons, both at y425-468 (height 43 px), with x ranges:
  - `Yes`: x67-179 (width 112), white fill, 2 px `#FF4747` red border, red text (`#FF2D2D` sampled), text x112-134 at y442-452, approximately 14 px.
  - `No`: x197-308 (width 111), solid `#FF4747` fill, white text, text x244-261 at y442-452, approximately 14 px.
- Horizontal gap between buttons: 18 px; left/right inset inside dialog: 47 px; vertical gap from message to buttons: about 20 px; bottom inset: 34 px.
- Tap targets are at least 43 px high in the design; implement at >=48 px logical height without changing the visual proportions beyond safe spacing.

## Behaviour / unknowns
- Dialog is shown over the Settings page. No icon artwork, avatar, or brand logo is visible.
- Exact checkmark/back-arrow icon family, separator colour, dialog elevation, exact text weights, and trailing Mood control type are not identifiable from the measured image; use Material icons and keep the layout neutral.
- Design inconsistency: the destructive action `Yes` is the outlined button while `No` is the solid red button; keep exactly as designed and report it.
