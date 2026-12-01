import 'package:flutter/material.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../../../requests/data/services/blood_data_provider.dart';
import 'package:provider/provider.dart';
import 'tag_detail_screen.dart';
import '../../../../core/widgets/bl/bl_top_bar.dart';
import '../widgets/labeled_list_card.dart';
import '../../../../l10n/app_strings.dart';

/// Tags screen rebuilt from docs/specs/38_tags.md.
class TagsScreen extends StatelessWidget {
  final VoidCallback? onBack;

  const TagsScreen({super.key, this.onBack});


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
                title: t(context, 'Tags'),
                onBack: onBack ?? () {
                  Navigator.of(context).maybePop();
                },
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 24),
                    for (final item in context.watch<BloodDataProvider>().allTags) ...[
                      InkWell(
                        // Flow: tag row (38) -> Tag results (39).
                        onTap: () => AppNavigator.push(
                          context,
                          TagDetailScreen(tag: item.title),
                        ),
                        child: LabeledListCard(
                          title: item.title,
                          subtitle:
                              '${item.count} ${t(context, item.count == 1 ? 'Request' : 'Requests')}',
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
