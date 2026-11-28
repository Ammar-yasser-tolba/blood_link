import 'package:flutter/material.dart';

/// Rounded search bar shown on the results screens.
///
/// Default mode is the original tap-only display (tapping calls [onTap]).
/// When [controller] is provided it becomes a real editable field with the
/// exact same look, driving live-as-you-type results via [onChanged].
class CustomSearchBar extends StatelessWidget {
  final String query;
  final VoidCallback? onTap;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  const CustomSearchBar({
    super.key,
    required this.query,
    this.onTap,
    this.controller,
    this.onChanged,
    this.onSubmitted,
  });

  static const Color _searchBgColor = Color(0xFFF5F5F8);
  static const Color _searchIconColor = Color(0xFF6E6B6B);
  static const Color _textColor = Color(0xFF111111);

  @override
  Widget build(BuildContext context) {
    final Widget field = controller == null
        ? Row(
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
          )
        : Row(
            children: [
              const Icon(
                Icons.search,
                size: 20,
                color: _searchIconColor,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: controller,
                  onChanged: onChanged,
                  onSubmitted: onSubmitted,
                  textInputAction: TextInputAction.search,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                    color: _textColor,
                  ),
                  decoration: const InputDecoration(
                    isCollapsed: true,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    hintText: '',
                  ),
                ),
              ),
            ],
          );

    return Material(
      color: _searchBgColor,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: controller == null ? onTap : null,
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Center(child: field),
        ),
      ),
    );
  }
}
