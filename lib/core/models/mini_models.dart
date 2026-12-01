import 'package:flutter/material.dart';

class MoreMenuItemModel {
  final IconData icon;
  final String title;
  final VoidCallback? onTap;

  const MoreMenuItemModel({
    required this.icon,
    required this.title,
    this.onTap,
  });
}

class DonorInfoRowModel {
  final IconData icon;
  final String label;
  final String value;

  const DonorInfoRowModel({
    required this.icon,
    required this.label,
    required this.value,
  });
}
