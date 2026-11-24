# Hashtag Search Results Screen (screen 26)

## File
`lib/Screens/search_results_hashtag_screen.dart` — class `SearchResultsHashtagScreen`

## Layout
- White scaffold
- AppBar: left back arrow (Icons.arrow_back_ios, size 18, color #111111), centered title "#Oldman" (fontSize 18 fontWeight w600 color #111111), no elevation
- Thin horizontal divider under AppBar
- Body: ListView of result cards (scrollable)

## Result Cards (same style as search_screen.md)
- White card, rounded 12, border Color(0xFFE5E7EB) width 1, shadow blurRadius 4 offset(0,2) black12
- Margin horizontal 16, vertical 6, padding 12

### Card content
- Left: circular avatar 48×48, border red (#FF4747) 1.5px
  - Contains Image.asset('assets/images/Icons/blood_drop_icon.png')
- Right column:
  - Title text fontSize 14 fontWeight w600 color #111111
  - Row: hospital icon + "Hospital Name" fontSize 12 color #9CA3AF
  - Row: clock icon + "12 Feb 2022" fontSize 12 color #9CA3AF

### Sample data
1. Title: "Emergency B+ Blood Need for oldman"
2. Title: "Blood Needed for oldman (B+)"

## No bottom nav bar on this screen (back-navigation screen)
