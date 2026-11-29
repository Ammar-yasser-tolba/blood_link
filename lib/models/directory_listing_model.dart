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
  });
}
