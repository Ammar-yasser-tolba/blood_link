# Logout (screen 51)

- Source: `Screen/51_Logout.png` (375 x 812 logical design pixels).
- Screen name: Logout — a Settings page visible behind a centred logout confirmation dialog.
- Font: DM Sans (project font at `assets/fonts/DMSans.ttf`); exact weight not measurable from the image.

## Background / overlay
- Full-page grey scrim above the Settings page: sampled `#8B8B8B` (white under ~45% black overlay).

## Settings page behind the dialog (top to bottom)
- Status bar `9:41` at x33-62, y17-27.
- Back arrow at x23-29, y69-77 (exact icon family not measurable).
- Centred title `Settings` at x156-219, y66-82, bold-looking, approximately 18-20 px.
- Dimmed list rows:
  - `Language` x61-119, y131-144 (approx 15 px).
  - `Country` x60-108, y196-210 (approx 15 px).
  - `Mood` x61-93, y258-268, with a trailing switch/control at x325-353, y258-273 (control type not fully identifiable).
  - `Share App` x60-121, y521-530 (approx 14 px).
  - `Delete Account` x61-151, y586-595 (approx 14 px).
  - `Logout` x61-102, y651-660 (approx 14 px).
- Thin dividers between rows; exact divider colour/thickness cannot be measured under the scrim. Keep simple 1 px dividers.
- Darkest text pixels under the scrim sample `#585858`.

## Confirmation dialog (foreground)
- White rounded panel x20-355, y310-502 (335 x 192); corner radius approximately 12-14 px.
- Title: `Logout`, centred, x161-214, y349-360; glyph height 12 px, approximately 18 px font, medium/semibold, near-black.
- Message: `Are you Sure, you want to logout?`, centred, x90-287, y395-405; glyph height 11-14 px, approximately 14 px font, dark grey. Keep exact wording/capitalization.
- Two side-by-side buttons, y425-468 (43 px tall in the design):
  - `Cancel`: x67-179 (112 px), white fill, 2 px `#FF4747` red border, red text, text x101-145 at y441-453, approximately 14 px.
  - `Logout`: x197-308 (111 px), solid `#FF4747` fill, white text, text x230-275 at y442-456, approximately 14 px.
- Gap between buttons 18 px; inset inside dialog 47 px each side; vertical message-to-button gap about 20 px; bottom inset 34 px.
- Implement button height >=48 px for accessibility without changing the visual layout otherwise.

## Behaviour / unknowns
- Dialog is visible over the Settings page by default.
- No logo, avatar or custom artwork is visible; no brand asset needed.
- Exact back-arrow icon, switch type, separator colour, elevation and exact text weights cannot be measured; use Material defaults and report as unclear.
