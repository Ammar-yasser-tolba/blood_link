import 'package:flutter/material.dart';

import '../../../../core/utils/debouncer.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../l10n/app_strings.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../../data/services/content_service.dart';
import '../../../../core/widgets/bl/bl_field.dart';
import '../../../../core/widgets/bl/bl_top_bar.dart';
import '../widgets/blog_cards.dart';
import 'blog_article_screen.dart';

/// Blog screen rebuilt from docs/specs/41_blog.md.
///
/// UI only: the search field owns its controller/focus node but performs no
/// search or filtering.
class BlogScreen extends StatefulWidget {
  final VoidCallback? onBack;

  const BlogScreen({super.key, this.onBack});

  @override
  State<BlogScreen> createState() => _BlogScreenState();
}

class _BlogScreenState extends State<BlogScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  final Debouncer _debouncer = Debouncer();

  @override
  void dispose() {
    _debouncer.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: RefreshIndicator(
          // Articles are bundled demo content; pull still gives feedback.
          onRefresh: () =>
              Future<void>.delayed(const Duration(milliseconds: 300)),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: <Widget>[
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    BlTopBar(
                      title: t(context, 'Blog'),
                      showDivider: false,
                      onBack: widget.onBack ??
                          () {
                            Navigator.of(context).maybePop();
                          },
                    ),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 20,
                      ),
                      child: BlSearchBar(
                        controller: _searchController,
                        hint: t(context, 'Search topics'),
                        onChanged: (String value) => _debouncer.run(() {
                          if (mounted) setState(() => _query = value);
                        }),
                        onSubmitted: (String value) {
                          _debouncer.cancel();
                          setState(() => _query = value);
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
              SliverPadding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 20,
                ),
                sliver: Builder(
                  builder: (context) {
                    // Computed ONCE per build — it was previously invoked
                    // twice (delegate + childCount) per frame.
                    final List<BlogArticle> results =
                        ContentService.searchArticles(_query);
                    return SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final article = results[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: article.featured
                            ? BlogFeaturedCard(
                                title: t(context, article.title),
                                date: t(context, article.date),
                                imageAsset: article.imageAsset,
                                onTap: () => AppNavigator.push(
                                  context,
                                  BlogArticleScreen(article: article),
                                ),
                              )
                            : BlogArticleRow(
                                title: t(context, article.title),
                                date: t(context, article.date),
                                imageAsset: article.imageAsset,
                                onTap: () => AppNavigator.push(
                                  context,
                                  BlogArticleScreen(article: article),
                                ),
                              ),
                      );
                    },
                    childCount: results.length,
                  ),
                    );
                  },
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ),
        ),
      ),
    );
  }
}
