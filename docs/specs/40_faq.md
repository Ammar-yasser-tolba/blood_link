# FAQ — design spec

Source image: `Screens/40_FAQ.png` (375 × 812 logical px, iPhone X frame).
Screen name: **FAQ**. Code file: `lib/screens/faq_screen.dart`.

> Measurement note: vision input is unavailable on `opencode/big-pickle`. The image was read once with Windows OCR (text + word boxes) and sampled with `System.Drawing` for divider positions and colours.

## Global
- Background: pure white `#FFFFFF`. LTR. SafeArea; entire list scrolls (`SingleChildScrollView`).
- Font: system sans-serif; no custom font identifiable → project default.
- Status bar (`9:41`) is OS-drawn and not rebuilt.

## Header
- Back chevron at left (~x29–40 / y68–91); use `ArrowBack.svg` 24 × 24, 48 × 48 hit target, `Semantics(label: 'Back')`.
- Title: `FAQ`, centered, ink x171–204 / y73–88. Estimated 18 px, weight 600, `#000000`.
- No divider under the header.
- First question starts y140 → ~36 px below the header area.

## FAQ entries
Five text-only entries. No cards, chevrons, plus/minus icons, or expansion state are visible.
- Horizontal text margin: 20 px (question ink starts x21, answer ink x20).
- Question: estimated 14 px, weight 600, `#000000`.
- Answer: estimated 12 px, weight 400, `#000000`, line spacing ~18 px (height ≈1.5).
- Gap from question ink to first answer ink: ~17 px.
- Gap from last answer ink to divider: ~17 px.
- Full-width 1 px divider `#E5E5E5` at y238, y357, y476, y595, y714 (x0–374). Entry pitch is 119 px.
- No divider after the fifth entry.

| # | Question (exact) | Answer lines (exact) |
| --- | --- | --- |
| 1 | `01. Sed ut perspiciatis unde omnis iste natus?` | `eos qui ratione voluptatem sequi nesciunt_ Neque porro` / `quisquam est, qui dolorem ipsum quie dolor sit amet` / `Consectetur, adipisci velit` |
| 2 | `02. Sed ut perspiciatis unde iste natus?` | `eos qui ratione voluptatem sequi nesciunt_ Neque porro` / `quisquam est, qui dolorem ipsum quie dolor sit amet` / `Consectetur, adipisci velit` |
| 3 | `03. Sed ut perspiciatis unde iste natus?` | `eos qui ratione voluptatem sequi nesciunt_ Nequa porro` / `quisquam est, qui dolorem ipsum quie dolor sit amet` / `Consectetur, adipisci velit` |
| 4 | `04. Sed ut perspiciatis unde iste natus?` | `eos qui ratione voluptatem sequi nesciunt_ Neque porro` / `quisquam est qui dolorem ipsum quie dolor sit amet` / `Consectetur, adipisci velit` |
| 5 | `05. Sed ut perspiciatis unde iste natus?` | `eos qui ratione voluptatem sequi nesciunt_ Neque porro` / `quisquam est qui dolorem ipsum quie dolor sit amet` / `consectetur, adipisci velit` |

## Interactions (UI only in Phase 1)
- Back chevron: reserved for navigation (wired in Phase 2).
- Entries: static text; no tap/expand affordance is visible. No action.

## Design inconsistencies (kept verbatim)
- Entry 1 includes `omnis`; entries 2–5 omit it.
- `nesciunt_` uses an underscore instead of punctuation.
- `quie dolor` instead of `qui dolor`.
- Entry 3 uses `Nequa porro` while others use `Neque porro`.
- Entries 4–5 omit the comma after `est`.
- Entry 5 starts its last line with lowercase `consectetur`.
- No exported image asset exists for screen 40; none is needed.
