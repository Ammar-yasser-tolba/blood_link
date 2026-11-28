import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_sizes.dart';
import '../core/app_text_styles.dart';
import '../l10n/app_strings.dart';
import 'profile_widgets.dart';

/// Rounded search field at the top of the Inbox screen.
///
/// UI only: holds a [TextEditingController], no filtering logic.
class InboxSearchField extends StatefulWidget {
  final String hintText;

  /// Optional overrides for designs with a taller/differently tinted field.
  /// Defaults reproduce the original Inbox field exactly.
  final double height;
  final double radius;
  final Color iconColor;
  final TextStyle? hintStyle;
  final Color? borderColor;
  final Iterable<String>? autofillHints;

  /// Called with the typed text on every keystroke (live search).
  final ValueChanged<String>? onChanged;

  /// Called with the typed text when the user submits the search.
  final ValueChanged<String>? onSubmitted;

  /// Prefills the field (e.g. when returning to Search with the query kept).
  final String? initialQuery;

  const InboxSearchField({
    super.key,
    this.hintText = 'Search name',
    this.height = AppSizes.inboxSearchHeight,
    this.radius = AppSizes.inboxSearchRadius,
    this.iconColor = AppColors.hint,
    this.hintStyle,
    this.borderColor,
    this.autofillHints = const [AutofillHints.name],
    this.onChanged,
    this.onSubmitted,
    this.initialQuery,
  });

  @override
  State<InboxSearchField> createState() => _InboxSearchFieldState();
}

class _InboxSearchFieldState extends State<InboxSearchField> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    if (widget.initialQuery != null) {
      _controller.text = widget.initialQuery!;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(widget.radius),
      borderSide: widget.borderColor == null
          ? BorderSide.none
          : BorderSide(color: widget.borderColor!, width: 1),
    );

    return SizedBox(
      height: widget.height,
      child: TextField(
        controller: _controller,
        focusNode: _focusNode,
        keyboardType: TextInputType.text,
        textInputAction: TextInputAction.search,
        autofillHints: widget.autofillHints,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        style: AppTextStyles.body,
        decoration: InputDecoration(
          hintText: widget.hintText,
          hintStyle: widget.hintStyle ?? AppTextStyles.inboxSearchHint,
          filled: true,
          fillColor: AppColors.inboxSearchBackground,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSizes.inboxSearchHorizontalPadding,
            vertical: 10,
          ),
          prefixIcon: Icon(
            Icons.search,
            size: AppSizes.inboxSearchIconSize,
            color: widget.iconColor,
          ),
          prefixIconConstraints: BoxConstraints(
            minWidth: AppSizes.inboxSearchIconSize + AppSizes.inboxSearchIconGap,
            minHeight: widget.height,
          ),
          border: border,
          enabledBorder: border,
          focusedBorder: border,
        ),
      ),
    );
  }
}

/// One tappable chat row: avatar + name (+ optional blue dot) + timestamp +
/// message preview. Empty callbacks only in this UI-only phase.
class InboxChatRow extends StatelessWidget {
  final String name;
  final String message;
  final String timestamp;
  final bool showBlueDot;
  final VoidCallback onTap;

  /// Semantic label for the small blue dot; meaning unclear in the design.
  final String blueDotSemanticLabel;

  /// Optional avatar widget; defaults to the app's [ProfileAvatar].
  final Widget? avatar;

  /// When set, a trailing delete action is shown (inbox delete flow).
  final VoidCallback? onDelete;

  const InboxChatRow({
    super.key,
    required this.name,
    required this.message,
    required this.timestamp,
    required this.onTap,
    this.showBlueDot = false,
    this.blueDotSemanticLabel = 'unknown badge',
    this.avatar,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: name,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.pagePadding,
            vertical: AppSizes.inboxRowVerticalPadding,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              avatar ??
                  ProfileAvatar(size: AppSizes.inboxAvatarSize),
              const SizedBox(width: AppSizes.inboxTextGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.notificationTitle,
                          ),
                        ),
                        if (showBlueDot) ...[
                          const SizedBox(width: AppSizes.inboxBadgeGap),
                          Semantics(
                            label: blueDotSemanticLabel,
                            child: Container(
                              width: AppSizes.inboxBadgeSize,
                              height: AppSizes.inboxBadgeSize,
                              decoration: const BoxDecoration(
                                color: AppColors.inboxBadgeBlue,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(width: AppSizes.inboxTitleTimestampGap),
                        Text(timestamp, style: AppTextStyles.inboxTime),
                      ],
                    ),
                    const SizedBox(height: AppSizes.inboxNameMessageGap),
                    Text(
                      message,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.notificationSubtitle,
                    ),
                  ],
                ),
              ),
              if (onDelete != null)
                IconButton(
                  onPressed: onDelete,
                  icon: const Icon(
                    Icons.delete_outline,
                    size: 20,
                    color: Color(0xFF8A8A8E),
                  ),
                  tooltip: t(context, 'Delete conversation'),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
