import 'package:flutter/material.dart';

import '../core/app_dimens.dart';
import '../core/app_text_styles.dart';
import '../navigation/app_navigator.dart';
import '../screens/tag_detail_screen.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/labeled_list_card.dart';

/// Tags screen rebuilt from docs/specs/38_tags.md.
class TagsScreen extends StatelessWidget {
  final VoidCallback? onBack;

  const TagsScreen({super.key, this.onBack});

  static const List<_TagItem> _items = [
    _TagItem(title: '#01d Man', subtitle: '26 glooc Request'),
    _TagItem(title: '#Maternal mother', subtitle: '26 glooc Request'),
    _TagItem(title: '#Accident', subtitle: '26 glooc Request'),
    _TagItem(title: '#BabY', subtitle: '26 glooc Request'),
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
                title: 'Tags',
                titleStyle: AppTextStyles.listSectionTitle.copyWith(
                  color: Colors.black,
                ),
                showDivider: false,
                onBack: onBack ?? () {
                  Navigator.of(context).maybePop();
                },
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimens.screenPadding,
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 36),
                    for (final item in _items) ...[
                      InkWell(
                        // Flow: tag row (38) -> Tag results (39).
                        onTap: () => AppNavigator.push(
                          context,
                          TagDetailScreen(tag: item.title),
                        ),
                        child: LabeledListCard(
                          title: item.title,
                          subtitle: item.subtitle,
                        ),
                      ),
                      const SizedBox(height: AppDimens.conversationGap),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TagItem {
  final String title;
  final String subtitle;

  const _TagItem({required this.title, required this.subtitle});
}
