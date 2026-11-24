# Search Screen (screens 27 & 28)

## File
`lib/Screens/search_screen.dart` — class `SearchScreen`

## States
1. **Typing/Results** (screen 27): search bar has text "B+ Blood", results list shown
2. **No Result** (screen 28): search bar has text "B++ Blood", empty-state shown

## Layout
- White scaffold
- AppBar: centered "Search" title (fontSize 18, fontWeight w600, color #111111), no back arrow, no elevation
- Thin horizontal divider under AppBar

## Search Bar
- Rounded rectangle, fill #F5F5F5, borderRadius 12, margin horizontal 16, vertical 12
- Left icon: `Icons.search`, color #9CA3AF, size 20
- Hint text: "Search…" color #9CA3AF
- Typed text: color #111111

## Result Label
- Text: `Search Result for "B+ Blood"` — normal weight before quotes, **bold** inside quotes (use RichText)
- fontSize 14, color #111111, padding left 16, bottom 8

## Result Card (request type)
- White card, rounded 12, border Color(0xFFE5E7EB) width 1, slight shadow (blurRadius 4, offset 0,2, color black12)
- Margin horizontal 16, vertical 6
- Padding 12 all
- Left: circular avatar 48×48, border red (#FF4747) 1.5px, contains Image.asset('assets/images/Icons/blood_drop_icon.png') — red drop with "B+" text
- Right column:
  - Title: fontSize 14, fontWeight w600, color #111111
  - Row: hospital icon (Image.asset 'assets/images/Icons/HospitalIcon.svg' or Icons.local_hospital) size 14, red; "Hospital Name" fontSize 12 color #9CA3AF, gap 4
  - Row: clock icon `Icons.access_time` size 14, color #FF4747; "12 Feb 2022" fontSize 12 color #9CA3AF

## Result Card (donor type — Cameron Williamson)
- Same card style
- Left: same circular blood drop avatar
- Right: "Cameron Williamson" fontSize 14 fontWeight w600
- Row: `Icons.phone` size 14 color #FF4747; "+88 01818 121212" fontSize 12 color #9CA3AF

## Empty State (screen 28)
- Centered column in remaining space
- Illustration: Image.asset('assets/images/Icons/no_result_illustration.png') width 160
- Text: "Sorry nothing found" fontSize 14 color #9CA3AF, marginTop 16

## Bottom Nav Bar
- 3 items: Home (Icons.home_outlined), Search (active — red circle bg with Icons.search white), More (Icons.grid_view)
- Active label "Search" in #FF4747, inactive labels #9CA3AF
- Background white, elevation 8
