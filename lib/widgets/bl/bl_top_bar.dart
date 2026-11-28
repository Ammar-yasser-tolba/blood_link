import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/theme/bl_colors.dart';
import '../../l10n/app_strings.dart';

/// Themed top bar: back arrow (RTL-aware), optional centered title,
/// optional [actions] on the end edge, optional bottom divider.
class BlTopBar extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final bool rtl = Directionality.of(context) == TextDirection.rtl;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SizedBox(
          height: height,
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              if (showBack)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(start: 8),
                    child: Semantics(
                      button: true,
                      label: t(context, 'Back'),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(24),
                        onTap: onBack ??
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
              if (title != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 56),
                  child: Text(
                    title!,
                    style: tt.titleLarge?.copyWith(color: c.ink),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                ),
              if (actions != null && actions!.isNotEmpty)
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: actions!,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (showDivider)
          Container(height: 1, color: c.divider),
      ],
    );
  }
}
