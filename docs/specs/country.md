# Country

- **Code file:** `lib/screens/country_screen.dart` (+ `lib/screens/country/widgets/country_option_tile.dart`)
- **Source image:** `Screen/47_Country.png` (375 x 812 reference canvas)
- **Background:** `#FFFFFF` (`AppColors.background`).
- **Font:** DM Sans (`AppTextStyles.fontFamily`, registered as `assets/fonts/DMSans.ttf`). The design image does not name a font; the project's existing DM Sans is used, as decided in earlier sessions.
- **Layout rules:** `SafeArea`, `SingleChildScrollView` for the header/search/list area, pinned red Next button below it. Directional padding and alignment are used throughout. Horizontal page padding is 20 px. LTR text.
- **Extraction note:** The design image could not be opened directly by the model. Text and pixel coordinates were extracted read-only with Windows OCR (`Windows.Media.Ocr`) and `System.Drawing` pixel sampling at the exact 375 x 812 canvas; no visual re-opening was performed.

## Colors measured from the image

| Token | Hex | Use |
| --- | --- | --- |
| Page / radio inner | `#FFFFFF` | background, unselected radio fill |
| Primary red | `#FF4747` | selected radio, Next button fill (`AppColors.primary`) |
| Button bottom edge | `#FF3A3A` | 1 px darker bottom edge of Next button |
| Button top edge | `#FFFAFA` | 1 px lighter top edge of Next button |
| Search fill | `#F5F5F8` | search field background |
| Search edge | `#F4F4F8` | 1 px search field edge |
| Header divider | `#F4F4F7` | 1 px full-width line below the top bar (`AppColors.profileDivider`) |
| List divider | `#E2E2E2` | 1 px row separators, inset 20 px on both sides |
| Text | `#000000` | title and country names |
| Search text/hint | `#111111` (approximated from sampled `#2E2E2E` anti-aliased glyphs) | "Search" placeholder |

## Elements, top to bottom

| # | Element | Exact text / content | Position (reference px) | Style / geometry |
| --- | --- | --- | --- | --- |
| 1 | System status bar | `9:41` + indicators | y 17–29 | Drawn by the OS; `main.dart` already sets the dark-on-white overlay. Not recreated. |
| 2 | Top bar | — | y 44–116 (below status bar) | Height 72; white background. |
| 2a | Back button | Back chevron, no label | ink x 28–50, y 67–92; centre ≈ (39, 80) | `Icons.arrow_back_ios_new_rounded`, 20 px, `#000000`, inside a 48x48 tap target. `Semantics(label: 'Back')`. Callback defaults to empty; later navigation can pass `onBack`. |
| 2b | Screen title | `Country` | x 152–223, y 73–92 | Centred horizontally; 18 px, weight 600, `#000000`. |
| 2c | Top divider | — | y 116, full width | 1 px `#F4F4F7`. |
| 3 | Gap | — | y 117–134 | 18 px. |
| 4 | Search field | Hint `Search` | outer x 20–354, y 135–176 (334 x 41) | Fill `#F5F5F8`, 1 px `#F4F4F8` edge, radius 8. Magnifier icon 20 px `#111111` at x 36–56; hint starts x 72. `TextEditingController` in a `StatefulWidget`, disposed on dispose. `keyboardType: text`, `textInputAction: search`, `obscureText: false`, no autofill hints. No filtering logic in this phase. |
| 5 | Gap | — | y 177–190 | 14 px. |
| 6 | Country option 1 | Selected radio + `United States` | row y 191–247; radio x 20–35, y 212–228; text x 45–133, y 215–228 | Row height 57. Radio: red outer circle 16 px, white 12 px ring, red 10 px centre (`#FF4747`). Text 14 px, weight 400, `#000000`. |
| 7 | Divider | — | y 248, x 21–353 | 1 px `#E2E2E2`. |
| 8 | Country option 2 | Unselected radio + `Bangladesh` | row y 249–304; radio centre (27, 276); text x 45–120, y 272–285 | Radio: 16 px white circle with 1 px `#000000` border. Same text style. |
| 9 | Divider | — | y 305, x 21–353 | 1 px `#E2E2E2`. |
| 10 | Country option 3 | Unselected radio + `India` | row y 306–361; radio centre (27, 333); text x 45–74, y 330–341 | Same as row 2. |
| 11 | Divider | — | y 362, x 21–353 | 1 px `#E2E2E2`. |
| 12 | Country option 4 | Unselected radio + `Canada` | row y 363–418; radio centre (27, 390); text x 44–93, y 386–397 | Same as row 2. |
| 13 | Divider | — | y 419, x 21–353 | 1 px `#E2E2E2` (also after the last row). |
| 14 | Flexible whitespace | — | y 420–746 | Scrollable area expands; no extra content. |
| 15 | Next button | `Next` | x 21–353, y 748–792 | Full width minus 20 px margins, height 44, radius 8, fill `#FF4747`, 1 px `#FFFAFA` top edge and `#FF3A3A` bottom edge. Label 14 px, weight 500, white, centred. Minimum tap target 48x48 is satisfied by the 44 px button plus its surrounding padded area. `Semantics(button: true, label: 'Next')`. Callback defaults to empty; later navigation can pass `onNext`. |
| 16 | Bottom whitespace | — | y 793–812 | 20 px bottom padding. |

## Interaction kept UI-only

- Tapping a country row updates only the local selected index (`setState`) so the radio visual matches the design. No shared state, persistence, or backend.
- Back and Next callbacks are optional and default to `() {}`; navigation is wired in a later phase.
- The search field stores text in a controller but does not filter anything yet.

## Missing / unclear details and decisions made

- The selected radio contains a small decorative red/white ring pattern not present in the built-in radio widgets. Decision: recreate it with three nested circles (16/12/10 px) using the measured red and white; no asset invented.
- Search placeholder colour was not an exact flat value in the pixels (anti-aliased `#2E2E2E` darkest sample). Decision: use `#111111`, the project's existing primary text token.
- Search icon is a material magnifier shape; decision: `Icons.search_rounded` at 20 px (built-in, no new package).
- Status bar icons/time are system-rendered; not duplicated in the screen.
- `Screen/45_Donate Us.png` is not present in the repository; it is not part of this screen's spec.

## Design inconsistencies

- None observed in this screen. The list shows `United States` selected while the rest are unselected, with no visible confirmation marker beyond the radio state.
