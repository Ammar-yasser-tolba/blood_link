import 'package:cloud_firestore/cloud_firestore.dart';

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

/// Parses a stored date in ANY of the shapes legacy docs used:
/// Firestore [Timestamp], ISO-8601 [String], epoch millis [int], or an
/// already-parsed [DateTime]. Returns null for anything else — the old
/// `x is Timestamp ? x.toDate() : null` pattern silently dropped
/// ISO-string dates on older documents.
DateTime? parseStoredDate(Object? v) {
  if (v is Timestamp) return v.toDate();
  if (v is DateTime) return v;
  if (v is String) return DateTime.tryParse(v);
  if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);
  if (v is num) return DateTime.fromMillisecondsSinceEpoch(v.toInt());
  return null;
}

/// Localized `d MMM y` for request dates. [languageCode] is 'ar' or anything
/// else (English fallback).
String formatDateLocalized(DateTime date, String languageCode) {
  final List<String> months =
      languageCode == 'ar' ? _monthNamesAr : _monthNames;
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}
