import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_dimens.dart';
import '../core/app_text_styles.dart';
import '../navigation/app_flow.dart';
import '../widgets/auth_widgets.dart';

/// FAQ screen rebuilt from docs/specs/40_faq.md.
class FaqScreen extends StatelessWidget {
  final VoidCallback? onBack;

  const FaqScreen({super.key, this.onBack});

  static const List<_FaqItem> _items = [
    _FaqItem(
      question: '01. Sed ut perspiciatis unde omnis iste natus?',
      answer: 'eos qui ratione voluptatem sequi nesciunt_ Neque porro\n'
          'quisquam est, qui dolorem ipsum quie dolor sit amet\n'
          'Consectetur, adipisci velit',
    ),
    _FaqItem(
      question: '02. Sed ut perspiciatis unde iste natus?',
      answer: 'eos qui ratione voluptatem sequi nesciunt_ Neque porro\n'
          'quisquam est, qui dolorem ipsum quie dolor sit amet\n'
          'Consectetur, adipisci velit',
    ),
    _FaqItem(
      question: '03. Sed ut perspiciatis unde iste natus?',
      answer: 'eos qui ratione voluptatem sequi nesciunt_ Nequa porro\n'
          'quisquam est, qui dolorem ipsum quie dolor sit amet\n'
          'Consectetur, adipisci velit',
    ),
    _FaqItem(
      question: '04. Sed ut perspiciatis unde iste natus?',
      answer: 'eos qui ratione voluptatem sequi nesciunt_ Neque porro\n'
          'quisquam est qui dolorem ipsum quie dolor sit amet\n'
          'Consectetur, adipisci velit',
    ),
    _FaqItem(
      question: '05. Sed ut perspiciatis unde iste natus?',
      answer: 'eos qui ratione voluptatem sequi nesciunt_ Neque porro\n'
          'quisquam est qui dolorem ipsum quie dolor sit amet\n'
          'consectetur, adipisci velit',
    ),
  ];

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
                title: 'FAQ',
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
                InkWell(
                  onTap: () => AppFlow.goNext(
                    context,
                    currentIndex: AppFlow.faqIndex,
                  ),
                  child: _FaqEntry(item: _items[i]),
                ),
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

class _FaqItem {
  final String question;
  final String answer;

  const _FaqItem({required this.question, required this.answer});
}

class _FaqEntry extends StatelessWidget {
  final _FaqItem item;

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
