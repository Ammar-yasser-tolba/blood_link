# Create Request

Source: `Screen/23_Create Request.png` (375 x 1208).
The image could not be displayed to this model, so the text was recovered with
Windows OCR and the geometry/colors with pixel analysis. Anything not recoverable
is marked as unclear below; no asset or value was invented.

## Overall

- Background: pure white `#FFFFFF`.
- The screenshot's `9:41` status bar is OS chrome, not an app element; the app
  uses `SafeArea`.
- Single vertical form, no cards or tinted panels. Page gutter: 20 px on both
  sides. Form fields span x=20..354 (335 px wide).
- Font family: unknown in the design (no custom font asset in the project);
  use the project default (Roboto). Label/hint glyph heights suggest ~12 px;
  title ~18 px; button label ~15 px.
- All controls are UI-only in this phase: empty callbacks, no validation,
  no navigation, no shared state.

## Top bar

- White bar, content area ~60 px tall ending in a 1 px full-width divider at
  y=116, color `#F4F4F7` (`AppColors.divider`).
- Centered title `Create Request`, exact black `#000000`, ~18 px, bold/semibold
  (glyph bounds x=121..253, y=74..90).
- Leading back chevron at x=30..40, y=69..90: thin left arrow, built-in
  `Icons.arrow_back_ios_new`-style glyph (~20 px). Minimum 48 x 48 tap target.
  Action: back (will be wired in Phase 2).

## Form (top to bottom)

Shared: label 12 px `#000000`, left-aligned at x=20; label-to-field gap ~10 px;
field horizontal inset 20 px, 1 px border `#E5E5E5`, 6 px corner radius, white
fill; hint text 12 px `#9B9999` starting at x=33 (13 px inner padding); gaps
between one field's bottom and the next label are 25-28 px. Dropdowns are 44 px
tall and show a small filled down caret at x=328..337. Text fields are 40 px
tall. Multiline box is 140 px tall.

| # | Label (exact text) | Control | Hint (exact text) | Pixel bounds |
|---|---|---|---|---|
| 1 | `post Title` | text field, 40 h | `Type title` | label y=141..151; field y=164..203 |
| 2 | `Select Group` | dropdown, 44 h, caret | `Blood group` | label y=228..239; field y=252..295 |
| 3 | `Amount of Request Blood` | text field, 40 h | `Type how much` | label y=320..331; field y=344..383 |
| 4 | `Date` | dropdown, 44 h, caret | `Select Date` | label y=409..418; field y=432..475 |
| 5 | `Hospital Name` | text field, 40 h | `Select Date` | label y=501..511; field y=524..563 |
| 6 | `Why do you need blood?` | multiline text area, 140 h | `Type why` | label y=588..602; field y=612..751 |
| 7 | `Contact person Name` | text field, 40 h | `Type name` | label y=777..787; field y=800..839 |
| 8 | `Mobile number` | text field, 40 h, phone keyboard | `Type mobile number` | label y=865..875; field y=888..927 |
| 9 | `Country` | dropdown, 44 h, caret | `Select country` | label y=955..963; field y=976..1019 |
| 10 | `City` | dropdown, 44 h, caret | `Select city` | label y=1047..1055; field y=1068..1111 |

- `post Title` keeps the design's lowercase first word exactly.
- The Hospital Name field's hint really reads `Select Date` in the design; keep
  it (listed as a design inconsistency).
- No visible validation messages, required markers, icons inside text fields or
  helper text below them in this design.

## Bottom action

- Gap after the last dropdown: ~33 px.
- Full-width red button x=20..354, y=1144..1187 (44 px tall), radius ~6 px,
  fill `#FF4747` (`AppColors.primary`), centered white label `Get Started`
  (~15 px, semibold). Empty callback in Phase 1.
- ~20 px bottom padding; wrapped in `SingleChildScrollView` so it never
  overflows with the keyboard open.

## Unclear / recovered by inference

- Exact font family/weight and anti-aliased hint color were not readable;
  `#9B9999` and 12 px are the closest matches from pixel sampling.
- The back icon is a generic left chevron in the screenshot; the project's
  existing `ArrowBack.svg` is used for consistency unless stated otherwise.
- Dropdown item lists are not shown in the design; the project's existing
  placeholder option lists are reused, with `onChanged` empty.
- `Get Started` has no visible destination; it stays an empty callback.
