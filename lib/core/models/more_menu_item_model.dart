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
