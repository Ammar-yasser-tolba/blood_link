import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_dimens.dart';
import '../core/app_text_styles.dart';
import '../services/content_service.dart';
import '../widgets/auth_widgets.dart';
import '../l10n/app_strings.dart';

/// FAQ screen rebuilt from docs/specs/40_faq.md.
class FaqScreen extends StatelessWidget {
  final VoidCallback? onBack;

  const FaqScreen({super.key, this.onBack});

  /// FAQ entries come from [ContentService].
  static List<FaqEntry> get _items => ContentService.faqItems;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AuthTopBar(
                title: t(context, 'FAQ'),
                titleStyle: AppTextStyles.listSectionTitle.copyWith(
                  color: Colors.black,
                ),
                showDivider: false,
                onBack: onBack ?? () {
                  Navigator.of(context).maybePop();
                },
              ),
              const SizedBox(height: 36),
              for (int i = 0; i < _items.length; i++) ...[
                // FAQ entries expand inline; the flow has no screen after 40.
                _FaqEntry(item: _items[i]),
                if (i < _items.length - 1)
                  const Divider(
                    height: 1,
                    thickness: 1,
                    color: AppColors.fieldBorder,
                  ),
              ],
              const SizedBox(height: AppDimens.xl),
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppDimens.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(item.question, style: AppTextStyles.listTitle),
          const SizedBox(height: 12),
          Text(item.answer, style: AppTextStyles.faqAnswer),
          const SizedBox(height: 17),
        ],
      ),
    );
  }
}
