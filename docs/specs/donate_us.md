# Donate Us

- **Code file:** `lib/screens/donate_us_screen.dart`
- **Source image:** `Screen/45_Donate Us.png` (375 x 812 reference canvas)
- **Background:** `#FFFFFF` (`AppColors.background`). The screen content is a white column; the only large fill is the donation card in `#FF4747` (`AppColors.primary`).
- **Font:** DM Sans (`AppTextStyles.fontFamily`, registered in `pubspec.yaml` as `assets/fonts/DMSans.ttf`). This is the project's existing design font; no new font asset was needed.
- **Layout rules:** `SafeArea` + `SingleChildScrollView`; horizontal padding 20 for header/card, 32 for donor cards. No device-specific fixed width. Text is LTR; directional padding/alignment used where relevant.

## Elements, top to bottom

| # | Element | Exact text / content | Position (reference px) | Style / geometry |
| --- | --- | --- | --- | --- |
| 1 | System status bar | `9:41` and standard indicators | y 17–29 | Not drawn by the screen; `main.dart` already sets a dark-on-white overlay. |
| 2 | Back button | Back chevron, no label | icon ink near x 30–42, y 74–92 | `assets/images/Icons/ArrowBack.svg` (24x24, `#111111`) inside a 48x48 tap target. `Semantics(label: 'Back')`. Empty callback in Phase 1 (navigation wired in Phase 2). |
| 3 | Screen title | `Donate Us` | x 144–231, y 74–88 (centered) | 20px, weight 700, color `#000000`. |
| 4 | Gap | — | title bottom 88 → card top 140 | ~52 px (`SizedBox(height: 48)` plus normal line box). |
| 5 | Donation info card | See children below | x 20–354, y 140–294 (335 x 154) | Fill `#FF4747`; radius ~12; horizontal margin 20. Content padding: start 16, top 14, end 16, bottom 14. |
| 5a | Card illustration | White rounded tile with a red blood drop | x 36–98, y 154–212 (~62 x 58) | White surface, radius ~16; reuse `BloodDrop` with `color: AppColors.primary`, ~30x34. Placeholder: the original artwork asset is not in the repository. |
| 5b | Card body line 1 | `You can help us by donating if you want to` | x 108–337, y 156–168 | 14px, weight 400, `#FFFFFF`, line height ~20. |
| 5c | Card body line 2 | `help our activities` | x 108–208, y 172–184 | Same style as 5b. |
| 5d | Card contact heading | `For donate pleas contact us:` | x 109–280, y 214–227 | 14px, weight 400, `#FFFFFF`. The spelling `pleas` is kept exactly as designed (design inconsistency, see below). |
| 5e | Email row | `@` icon + `Info@mail.com` | icon x 108–124; text x 133–213, y 237–251 | 14px, weight 400, `#FFFFFF`; `@` rendered with `Icons.alternate_email` at 16px. |
| 5f | Phone row | `+88123456789` | x 156–173 (OCR box; centered in card), y 264–273 | 14px, weight 400, `#FFFFFF`. |
| 6 | Gap | — | card bottom 294 → section title top 345 | ~51 px (`SizedBox(height: 44)` + line box). |
| 7 | Section title | `See who helped us` | x 20–134, y 345–358 | 16px, weight 700, `#000000`, start aligned. |
| 8 | Gap | — | title bottom 358 → first card top 375 | ~17 px (`SizedBox(height: 14)`). |
| 9 | Donor card 1 | avatar + `Ronald Richards` + `Call : +88123 456 79` | card x 32–342, y 375–462 | 1px top/bottom border `#E5E5E5` (`AppColors.fieldBorder`), no side borders, white fill. Horizontal margin 32. Height 87. |
| 9a | Donor avatar | photo placeholder | x 32–92, y 391–446 (~60 x 56) | Rounded/circular placeholder, background `#F6F6F6`, `Icons.person` in `#384257`. Original photo assets are not in the repository. |
| 9b | Donor name | `Ronald Richards` | x 129–236, y 400–412 | 16px, weight 600, `#000000`, centered in the text column. |
| 9c | Donor phone | `Call : +88123 456 79` | x 104–225, y 428–439 | 14px, weight 400, `#384257` (`AppColors.navInactiveIcon`), start aligned in the text column. |
| 9d | Gap between donor cards | — | card 1 bottom 462 → card 2 top 479 | 17 px (`SizedBox(height: 16)`). |
| 10 | Donor card 2 | avatar + `Theresa Webb` + `Call : +88123 456 79` | x 32–342, y 479–566 | Same geometry/style as card 1. |
| 11 | Donor card 3 | avatar + `Kathryn Murphy` + `Call : +88123 456 79` | x 32–342, y 583–670 | Same geometry/style as card 1. |
| 12 | Donor card 4 | avatar + `Marvin McKinney` + `Call : +88123 456 79` | x 32–342, y 687–774 | Same geometry/style as card 1. |
| 13 | Bottom whitespace | — | y 774–812 | No bottom navigation or button is visible on this screen. |

## Reuse decisions

- `BloodDrop` from `lib/widgets/blood_drop.dart` for the card illustration placeholder.
- `AppColors.primary`, `AppColors.background`, `AppColors.fieldBorder`, `AppColors.navInactiveIcon` from `lib/core/app_colors.dart`.
- `AppTextStyles` for DM Sans typography tokens; new donate-specific tokens are added there rather than in a new style file.
- No new package, no asset creation, no backend code, no state management added.

## Missing / unclear details and decisions made

- Donor avatars are photographs in the design; no matching assets exist. Decision: circular/rounded placeholder with `Icons.person` and `#F6F6F6` background.
- The white tile + red drop inside the donation card is artwork with no matching asset. Decision: reuse `BloodDrop` on a white rounded tile.
- The email prefix glyph was OCR'd as `@`; decision: use `Icons.alternate_email` (Material built-in) at 16px.
- Status bar icons/time are system-rendered; not duplicated in the screen.

## Design inconsistencies (kept as designed)

- `For donate pleas contact us:` — `pleas` appears to be a typo for `please`; kept exactly.
- Phone formatting differs between the card (`+88123456789`) and donor rows (`Call : +88123 456 79`); kept exactly.
- Card body uses a capital `Info@mail.com` while the prefix `@` is a separate glyph.

## Text extraction note

The design image could not be opened directly by the model. Text and coordinates were extracted read-only with Windows OCR (`Windows.Media.Ocr`) and pixel sampling (`System.Drawing`) at the exact image dimensions; cropped/upscaled OCR was used to confirm `Info@mail.com`, `+88123456789`, and `Call : +88123 456 79`. No interpretation beyond the extracted pixels was added.
