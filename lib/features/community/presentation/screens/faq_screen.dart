import 'package:flutter/material.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../data/services/content_service.dart';
import '../../../../core/widgets/bl/bl_top_bar.dart';
import '../../../../l10n/app_strings.dart';

/// FAQ screen rebuilt from docs/specs/40_faq.md.
class FaqScreen extends StatelessWidget {
  final VoidCallback? onBack;

  const FaqScreen({super.key, this.onBack});

  /// FAQ entries come from [ContentService].
  static List<FaqEntry> get _items => ContentService.faqItems;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BlTopBar(
                title: t(context, 'FAQ'),
                onBack: onBack ?? () {
                  Navigator.of(context).maybePop();
                },
              ),
              const SizedBox(height: 24),
              for (int i = 0; i < _items.length; i++) ...[
                // FAQ entries expand inline; the flow has no screen after 40.
                _FaqEntry(item: _items[i]),
                if (i < _items.length - 1)
                  Divider(height: 1, thickness: 1, color: c.divider),
              ],
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

class _FaqEntry extends StatelessWidget {
  final FaqEntry item;

  const _FaqEntry({required this.item});

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            t(context, item.question),
            style: tt.titleSmall?.copyWith(
              color: c.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            t(context, item.answer),
            style: tt.bodyMedium?.copyWith(color: c.inkMuted, height: 1.5),
          ),
        ],
      ),
    );
  }
}
