const List<String> _monthNames = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Formats a date the way the design does: `02 Aug 1920`.
String formatProfileDate(DateTime date) {
  final String day = date.day.toString().padLeft(2, '0');
  return '$day ${_monthNames[date.month - 1]} ${date.year}';
}

const List<String> _monthNamesAr = <String>[
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

/// Localized `d MMM y` for request dates. [languageCode] is 'ar' or anything
/// else (English fallback).
String formatDateLocalized(DateTime date, String languageCode) {
  final List<String> months =
      languageCode == 'ar' ? _monthNamesAr : _monthNames;
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}
