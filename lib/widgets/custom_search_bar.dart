import 'package:flutter/material.dart';

class CustomSearchBar extends StatelessWidget {
  final String query;
  final VoidCallback? onTap;

  const CustomSearchBar({
    super.key,
    required this.query,
    this.onTap,
  });

  static const Color _searchBgColor = Color(0xFFF5F5F8);
  static const Color _searchIconColor = Color(0xFF6E6B6B);
  static const Color _textColor = Color(0xFF111111);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _searchBgColor,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              const Icon(
                Icons.search,
                size: 20,
                color: _searchIconColor,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  query,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                    color: _textColor,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
