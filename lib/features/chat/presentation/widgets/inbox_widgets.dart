import 'package:flutter/material.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/theme/bl_theme.dart';
import '../../../../l10n/app_strings.dart';
import '../../../../features/account/presentation/widgets/profile_widgets.dart';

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
    this.height = 48,
    this.radius = BlTheme.radiusField,
    this.iconColor = Colors.transparent,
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
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final Color iconColor = widget.iconColor == Colors.transparent
        ? c.hint
        : widget.iconColor;
    final OutlineInputBorder border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(widget.radius),
      borderSide: widget.borderColor == null
          ? BorderSide.none
          : BorderSide(color: widget.borderColor!, width: 1),
    );

    // minHeight, not fixed height: at large font scales a fixed 48px
    // box clipped the field's text.
    return Container(
      constraints: BoxConstraints(minHeight: widget.height),
      decoration: BoxDecoration(
        color: c.field,
        borderRadius: BorderRadius.circular(widget.radius),
        border: Border.all(color: c.fieldBorder),
      ),
      child: TextField(
        controller: _controller,
        focusNode: _focusNode,
        keyboardType: TextInputType.text,
        textInputAction: TextInputAction.search,
        autofillHints: widget.autofillHints,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        style: tt.bodyMedium?.copyWith(color: c.ink),
        cursorColor: c.crimson,
        decoration: InputDecoration(
          hintText: widget.hintText,
          hintStyle: widget.hintStyle ??
              tt.bodyMedium?.copyWith(color: c.hint),
          isCollapsed: true,
          filled: false,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
          prefixIcon: Icon(
            Icons.search_rounded,
            size: 22,
            color: iconColor,
          ),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 44,
            minHeight: 24,
          ),
          border: border,
          enabledBorder: border,
          focusedBorder: border.copyWith(
            borderSide: BorderSide(color: c.crimson),
          ),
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

  /// T7: the current user blocked this counterpart — the row renders
  /// greyed out.
  final bool blocked;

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
    this.blocked = false,
  });

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      // Announce the WHOLE row — name alone left screen-reader users
      // with no idea what the conversation was about or how recent.
      label: '$name. $message. $timestamp',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              avatar ?? ProfileAvatar(size: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: tt.titleSmall?.copyWith(
                              color: blocked ? c.hint : c.ink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (showBlueDot) ...<Widget>[
                          const SizedBox(width: 6),
                          Semantics(
                            label: blueDotSemanticLabel,
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: c.crimson,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(width: 8),
                        // Flexible: a long name + timestamp used to
                        // overflow the row on narrow screens.
                        Flexible(
                          child: Text(
                            timestamp,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                tt.labelSmall?.copyWith(color: c.hint),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      message,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tt.bodySmall?.copyWith(
                        color: blocked ? c.divider : c.hint,
                      ),
                    ),
                  ],
                ),
              ),
              if (onDelete != null)
                IconButton(
                  onPressed: onDelete,
                  icon: Icon(
                    Icons.delete_outline,
                    size: 20,
                    color: c.hint,
                  ),
                  tooltip: t(context, 'Delete conversation'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
