import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_dimens.dart';
import '../core/app_text_styles.dart';
import '../services/content_service.dart';
import '../widgets/auth_widgets.dart';
import '../l10n/app_strings.dart';

/// Blog article page opened from a Blog (41) row.
///
/// Shows the article title, date and demo body text in the same style as the
/// rest of the app.
class BlogArticleScreen extends StatelessWidget {
  const BlogArticleScreen({super.key, required this.article});

  final BlogArticle article;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthTopBar(
              title: t(context, 'Blog'),
              titleStyle: AppTextStyles.listSectionTitle.copyWith(
                color: Colors.black,
              ),
              showDivider: true,
              dividerColor: AppColors.divider,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimens.screenPadding,
                  vertical: 24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(article.title, style: AppTextStyles.screenTitle),
                    const SizedBox(height: 8),
                    Text(article.date, style: AppTextStyles.listSubtitle),
                    const SizedBox(height: 20),
                    Text(article.body, style: AppTextStyles.body),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
