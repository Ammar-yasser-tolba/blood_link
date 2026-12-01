import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/theme/bl_colors.dart';
import '../../l10n/app_strings.dart';

/// Themed top bar: back arrow (RTL-aware), optional centered title,
/// optional [actions] on the end edge, optional bottom divider.
class BlTopBar extends StatefulWidget {
  const BlTopBar({
    super.key,
    this.title,
    this.showBack = true,
    this.onBack,
    this.actions,
    this.showDivider = true,
    this.height = 56,
  });

  final String? title;
  final bool showBack;
  final VoidCallback? onBack;
  final List<Widget>? actions;
  final bool showDivider;
  final double height;

  @override
  State<BlTopBar> createState() => _BlTopBarState();
}

class _BlTopBarState extends State<BlTopBar> {
  /// Measured width of the actions cluster — the centered title used a
  /// FIXED 56px side padding, so 3+ action icons overlapped the title on
  /// narrow screens. The padding now grows with the real actions width.
  final GlobalKey _actionsKey = GlobalKey();
  double _actionsWidth = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  @override
  void didUpdateWidget(BlTopBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.actions != widget.actions) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    }
  }

  void _measure() {
    if (!mounted) return;
    final RenderBox? box =
        _actionsKey.currentContext?.findRenderObject() as RenderBox?;
    final double w = box?.size.width ?? 0;
    if ((w - _actionsWidth).abs() > 0.5) {
      setState(() => _actionsWidth = w);
    }
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final bool rtl = Directionality.of(context) == TextDirection.rtl;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SizedBox(
          height: widget.height,
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              if (widget.showBack)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(start: 8),
                    child: Semantics(
                      button: true,
                      label: t(context, 'Back'),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(24),
                        onTap: widget.onBack ??
                            () => Navigator.of(context).maybePop(),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Transform.scale(
                            scaleX: rtl ? -1 : 1,
                            alignment: Alignment.center,
                            child: SvgPicture.asset(
                              'assets/images/Icons/ArrowBack.svg',
                              width: 22,
                              height: 22,
                              fit: BoxFit.contain,
                              colorFilter: ColorFilter.mode(
                                c.ink,
                                BlendMode.srcIn,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (widget.title != null)
                Padding(
                  // Side padding = max(back-button zone, measured
                  // actions width + gap) so the title never runs under
                  // either cluster.
                  padding: EdgeInsets.symmetric(
                    horizontal: _actionsWidth > 0
                        ? (_actionsWidth + 20).clamp(56.0, 200.0)
                        : 56,
                  ),
                  child: Text(
                    widget.title!,
                    style: tt.titleLarge?.copyWith(color: c.ink),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                ),
              if (widget.actions != null && widget.actions!.isNotEmpty)
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: Row(
                      key: _actionsKey,
                      mainAxisSize: MainAxisSize.min,
                      children: widget.actions!,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (widget.showDivider)
          Container(height: 1, color: c.divider),
      ],
    );
  }
}
