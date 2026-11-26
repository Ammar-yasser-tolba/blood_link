import 'package:flutter/material.dart';

import '../core/utils/debouncer.dart';

import '../core/app_colors.dart';
import '../core/app_dimens.dart';
import '../core/app_text_styles.dart';
import '../navigation/app_navigator.dart';
import '../services/content_service.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/blog_cards.dart';
import 'blog_article_screen.dart';
import '../l10n/app_strings.dart';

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
  final FocusNode _searchFocus = FocusNode();
  String _query = '';
  final Debouncer _debouncer = Debouncer();

  @override
  void dispose() {
    _debouncer.dispose();
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: RefreshIndicator(
          // Articles are bundled demo content; pull still gives feedback.
          onRefresh: () =>
              Future<void>.delayed(const Duration(milliseconds: 300)),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AuthTopBar(
                title: t(context, 'Blog'),
                titleStyle: AppTextStyles.listSectionTitle.copyWith(
                  color: Colors.black,
                ),
                showDivider: false,
                onBack: widget.onBack ?? () {
                  Navigator.of(context).maybePop();
                },
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimens.screenPadding,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 36),
                    _SearchField(
                      controller: _searchController,
                      focusNode: _searchFocus,
                      onChanged: (String value) => _debouncer.run(() {
                        if (mounted) setState(() => _query = value);
                      }),
                      onSubmitted: (String value) {
                        _debouncer.cancel();
                        setState(() => _query = value);
                      },
                    ),
                    const SizedBox(height: 32),
                    for (final article
                        in ContentService.searchArticles(_query)) ...[
                      if (article.featured)
                        BlogFeaturedCard(
                          title: article.title,
                          date: article.date,
                          onTap: () => AppNavigator.push(
                            context,
                            BlogArticleScreen(article: article),
                          ),
                        )
                      else
                        BlogArticleRow(
                          title: article.title,
                          date: article.date,
                          onTap: () => AppNavigator.push(
                            context,
                            BlogArticleScreen(article: article),
                          ),
                        ),
                      const SizedBox(height: 16),
                    ],
                    const SizedBox(height: AppDimens.xl),
                  ],
                ),
              ),
            ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  const _SearchField({
    required this.controller,
    required this.focusNode,
    this.onChanged,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: AppDimens.blogSearchHeight,
      decoration: BoxDecoration(
        color: AppColors.chatBubbleIncoming,
        borderRadius: BorderRadius.circular(AppDimens.blogSearchRadius),
      ),
      child: Row(
        children: [
          const SizedBox(width: 17),
          const Icon(
            Icons.search,
            size: AppDimens.blogSearchIconSize,
            color: Colors.black,
          ),
          const SizedBox(width: 17),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              textInputAction: TextInputAction.search,
              keyboardType: TextInputType.text,
              decoration: InputDecoration(
                hintText: t(context, 'Search topics'),
                hintStyle: AppTextStyles.listSubtitle,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
              style: AppTextStyles.listTitle,
              onChanged: onChanged,
              onSubmitted: onSubmitted,
            ),
          ),
          const SizedBox(width: 17),
        ],
      ),
    );
  }
}
