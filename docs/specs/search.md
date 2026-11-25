# Search screen — `Screen/24_Search.png` (375 x 994 logical px)

**Recovery note:** the design image could not be displayed to this model. Text and
geometry were recovered with Windows OCR and raw pixel/colour analysis only; the
image was never re-opened visually. Uncertain items are flagged below and in the
final report. Nothing was guessed beyond the recovered pixel evidence.

## Overall

- Background: `#FFFFFF` white. No gradients.
- Font: no identifiable custom font in the design; Flutter's default font is
  used (project has no font asset). Weights: section titles semibold, body
  medium/regular, card titles semibold.
- Page gutter: 20 px on both sides (content x = 20..354).
- The whole body is scrollable; a bottom navigation bar sits at the bottom of
  the viewport. Use `SafeArea` + `SingleChildScrollView` so keyboard/Tall
  content cannot clip anything.
- Status bar belongs to the OS (design shows `9:41` at x≈21, y≈17); do not
  redraw it.

## Top to bottom

1. **Top bar** (y≈40..116)
   - Centred title `Search`, exact black `#000000`, ~16 px, semibold; OCR bbox
     x=158..217, y=73..88.
   - No back arrow and no action icons in the design.
   - Full-width 1 px hairline divider at y=116, colour `#F4F4F7`.

2. **Search field** (x=20..354, y=136..183; 334 x 47)
   - Fill `#F5F5F8`, hairline border `#F4F4F8`, radius ≈8.
   - Leading magnifier icon (outline) ≈18 px, colour gray `#757C8B`, bbox
     x=37..52, y=151..168 (OCR read it as `Q`).
   - Hint text `Search Blood`, gray (design hint family `#9CA3AF`), ~13 px,
     bbox x=68..152, y=155..166.
   - No clear/trailing icon is visible.

3. **Section title `Blood Group`** (x=20, y=222..235; ~16 px semibold, black).

4. **Blood-group drops — 2 rows x 4** (first row y=252..307, second row
   y=324..379; each 72 x 55; x = 19, 107, 195, 283; 16 px horizontal gaps,
   17 px vertical gap)
   - White fill, 1 px red border ≈`#FF4747` (sampled `#FF4545`), small radius
     (≈8).
   - Inside each chip: a **filled red blood drop** 26 x 36, colour `#FF4747`,
     with white group text knocked out (same artwork family as the app's
     existing `BloodGroupDrop`).
   - Recovered labels: row 1 `A+`, `B+`, `AB+`, `O+`; row 2 `A-`, `B-`, `AB-`,
     `O-`. **Uncertain:** the tiny white labels (≈10 px tall) could not be OCR'd
     directly; they were decoded from raw pixel shapes. Row-2 labels 3 and 4
     are especially ambiguous. Keep these labels pending confirmation.

5. **Section title `Best Tags`** (x=20, y=418..431; ~16 px semibold, black).

6. **Three pill tags** (y=448..481; 33 px high, pill radius ≈16)
   - Fill pale red `#FFF0F0`, text red `#FF4747`, ~12 px.
   - `#Baby` — x≈24..82 (58 px wide)
   - `#01dman` — x≈98..172 (74 px). **Unclear:** OCR literally reads
     `#01dman`; it may be a typo of `#oldman` (the request cards use
     `oldman`). Keep the literal OCR reading until confirmed.
   - `#Urgents` — x≈189..266 (77 px)
   - 16 px gap between pills.

7. **Section title `Recent Blood Request`** (x=20, y=520..533; ~16 px semibold,
   black).

8. **Request card 1** (x=20..354, y=550..653; 334 x 103)
   - White fill, 1 px border `#E5E5E5`, radius ≈8. No shadow.
   - Filled red blood-drop avatar with white `B+`, bbox x=36..75, y=566..605
     (40 x 40).
   - Title `Emergency B+ Blood Need for oldman`, black, ~13 px semibold,
     x=89..334, y=570..583.
   - Metadata row 1: small **red** outlined hospital/medical icon at
     x≈89..103, y=599..610, then `Hospital Name`, slate gray (~`#717887`),
     ~11 px, x=113..195, y=599..610.
   - Metadata row 2: small **red** calendar icon at x≈89..103, y=622..636
     (OCR read it as `C)`), then `12 Feb 2022`, slate gray, ~11 px,
     x=113..176, y=625..635.

9. **Request card 2** (x=20..354, y=666..769; 334 x 103)
   - Same styling, avatar, hospital icon/date icon as card 1.
   - Title `Blood Needed for oldman (B+)` (OCR of the larger crop recovered
     the `B+`), black ~13 px semibold, x=89..282, y=686..699.
   - Metadata: `Hospital Name`, `12 Feb 2022`.

10. **Section title `Recent Blood Donor`** (x=20, y=808..821; ~16 px semibold,
    black).

11. **Donor card** (x=20..354, y=838..915; 334 x 77)
    - White fill, 1 px border `#E5E5E5`, radius ≈8.
    - Filled red blood-drop avatar with white `B+`, bbox x=36..75, y=854..893
      (40 x 40).
    - Name `Cameron Williamson`, black ~13 px semibold, x=88..225, y=858..871.
    - Phone row: small red phone icon at x≈89..103, y=887..896, then
      `+8801818121212`, red `#FF4747`, ~11 px, x=113..206, y=887..896.

12. **Bottom navigation bar** (y≈925..994; white, subtle light top divider /
    shadow around y=920)
    - Three equal-width items centred near x=64, x=187, x=311.
    - **Home**: outline house icon ≈22 px, gray `#757C8B`, bbox x=48..74,
      y=935..957; label `Home`, gray, ~10 px, y=969..978.
    - **Search** (active): filled magnifier ≈22 px, red `#FF4747`, bbox
      x=166..192, y=936..958; label `Search`, red `#FF4747`, ~10 px,
      y=969..978.
    - **More**: 2x2 rounded-square grid icon ≈22 px, gray `#747B8A`, bbox
      x=296..320, y=935..957; label `More`, gray, ~10 px, y=969..978.
    - Every item gets a tap target of at least 48 x 48 and a semantics label.

## Behaviour in this UI-only phase

- Search field owns its `TextEditingController`, `FocusNode`, keyboard type
  `text`, input action `search`, and autofill hint; no logic/validation.
- All chips, tags, cards and nav items use the shared empty/gesture callbacks
  until the navigation + action-map phases.
- No backend, Firebase, state management changes or new packages.
