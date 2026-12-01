import 'package:flutter/material.dart';

class DirectoryListingModel {
  final String title;
  final String imageAsset;
  final IconData firstRowIcon;
  final String firstRowText;
  final IconData secondRowIcon;
  final String secondRowText;
  final String actionLabel;
  final String? phone;

  /// Egyptian governorate this entry belongs to (null = nationwide).
  final String? governorate;

  /// Coordinates for the "open in Maps" action; null falls back to a
  /// name + governorate search.
  final double? latitude;
  final double? longitude;

  /// Working hours for the "Open now" indicator (Blood Banks directory).
  /// [opensAtMinute]/[closesAtMinute] are minutes since midnight;
  /// [openWeekdays] uses DateTime.weekday (1=Mon..7=Sun), null = every day.
  /// All null = no schedule (treated as always reachable, e.g. hotlines).
  final int? opensAtMinute;
  final int? closesAtMinute;
  final List<int>? openWeekdays;

  const DirectoryListingModel({
    required this.title,
    required this.imageAsset,
    required this.firstRowIcon,
    required this.firstRowText,
    required this.secondRowIcon,
    required this.secondRowText,
    required this.actionLabel,
    this.phone,
    this.governorate,
    this.latitude,
    this.longitude,
    this.opensAtMinute,
    this.closesAtMinute,
    this.openWeekdays,
  });

  /// True when the entry publishes working hours.
  bool get hasHours => opensAtMinute != null && closesAtMinute != null;

  /// "HH:mm – HH:mm" label for the hours row.
  String get hoursLabel {
    if (!hasHours) return '';
    String fmt(int m) =>
        '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
    return '${fmt(opensAtMinute!)} – ${fmt(closesAtMinute!)}';
  }
}
