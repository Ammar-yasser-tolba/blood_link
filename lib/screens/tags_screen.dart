import 'package:flutter/material.dart';

import '../core/app_dimens.dart';
import '../core/app_text_styles.dart';
import '../navigation/app_navigator.dart';
import '../services/blood_data_service.dart';
import '../screens/tag_detail_screen.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/labeled_list_card.dart';
import '../l10n/app_strings.dart';

/// Tags screen rebuilt from docs/specs/38_tags.md.
class TagsScreen extends StatelessWidget {
  final VoidCallback? onBack;

  const TagsScreen({super.key, this.onBack});

  static List<({String title, String subtitle})> get _items =>
      BloodDataService.allTags;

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
                title: t(context, 'Tags'),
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

