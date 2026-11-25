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

  const DirectoryListingModel({
    required this.title,
    required this.imageAsset,
    required this.firstRowIcon,
    required this.firstRowText,
    required this.secondRowIcon,
    required this.secondRowText,
    required this.actionLabel,
    this.phone,
  });
}
