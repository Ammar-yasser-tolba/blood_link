import 'package:flutter/material.dart';

import '../core/app_dimens.dart';
import '../core/app_text_styles.dart';
import '../navigation/app_navigator.dart';
import '../services/blood_data_provider.dart';
import 'package:provider/provider.dart';
import '../screens/post_details_screen.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/tag_detail_card.dart';
import '../l10n/app_strings.dart';

/// Tag detail screen rebuilt from docs/specs/39_tag.md.
class TagDetailScreen extends StatelessWidget {
  final VoidCallback? onBack;

  /// The tag this results list belongs to (shown in the top bar).
  final String tag;

  const TagDetailScreen({super.key, this.onBack, this.tag = '#Oldman'});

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
                title: tag,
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
                    for (final request in context
                        .watch<BloodDataProvider>()
                        .requestsByTag(tag)) ...[
                      InkWell(
                        // Flow: request card (39) -> Post Details (16).
                        onTap: () => AppNavigator.push(
                          context,
                          PostDetailsScreen(request: request),
                        ),
                        child: TagDetailCard(
                          title: request.title,
                          hospital: request.hospitalName ?? '',
                          date: request.dateLabel(
                                Localizations.localeOf(context)
                                    .languageCode,
                              ) ??
                              '',
                        ),
                      ),
                      const SizedBox(height: AppDimens.tagDetailCardGap),
                    ],
                    if (context.watch<BloodDataProvider>().requestsByTag(tag).isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 24),
                        child: Center(
                          child: Text(t(context, 'Sorry nothing found')),
                        ),
                      ),
                    const SizedBox(height: AppDimens.xl),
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
