import 'package:flutter/material.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/theme/bl_theme.dart';
import '../../data/services/content_service.dart';
import '../../../../l10n/app_strings.dart';
import '../../../../core/widgets/bl/bl_top_bar.dart';
import '../widgets/blog_cards.dart';

/// Blog article page opened from a Blog (41) row.
///
/// Shows the article title, date and demo body text in the same style as the
/// rest of the app.
class BlogArticleScreen extends StatelessWidget {
  const BlogArticleScreen({super.key, required this.article});

  final BlogArticle article;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BlTopBar(
              title: t(context, 'Blog'),
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // T4: branded cover at the top of every article.
                    ClipRRect(
                      borderRadius: BorderRadius.circular(BlTheme.radiusCard),
                      child: AspectRatio(
                        aspectRatio: 16 / 10,
                        child: BlogCoverImage(asset: article.imageAsset),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      t(context, article.title),
                      style: tt.titleLarge?.copyWith(
                        color: c.ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      t(context, article.date),
                      style: tt.bodySmall?.copyWith(color: c.hint),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      Localizations.localeOf(context).languageCode == 'ar' &&
                              article.bodyAr.isNotEmpty
                          ? article.bodyAr
                          : article.body,
                      style: tt.bodyMedium?.copyWith(
                        color: c.ink,
                        height: 1.6,
                      ),
                    ),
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
