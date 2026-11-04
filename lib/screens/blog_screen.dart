import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_dimens.dart';
import '../core/app_text_styles.dart';
import '../navigation/app_flow.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/blog_cards.dart';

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

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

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
                title: 'Blog',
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
                    ),
                    const SizedBox(height: 32),
                    const BlogFeaturedCard(
                      title: 'Wh?t&o do after donating blood',
                      date: '@ 02 Aug 2021',
                    ),
                    const SizedBox(height: 16),
                    InkWell(
                      onTap: () => AppFlow.goNext(
                        context,
                        currentIndex: AppFlow.blogIndex,
                      ),
                      child: const BlogArticleRow(
                        title: 'After your donation -\nGive Blood',
                        date: '@ 02 Aug 2021',
                      ),
                    ),
                    InkWell(
                      onTap: () => AppFlow.goNext(
                        context,
                        currentIndex: AppFlow.blogIndex,
                      ),
                      child: const BlogArticleRow(
                        title: 'Benifits of blood\ndonating',
                        date: '@ 02 Aug 2021',
                      ),
                    ),
                    InkWell(
                      onTap: () => AppFlow.goNext(
                        context,
                        currentIndex: AppFlow.blogIndex,
                      ),
                      child: const BlogArticleRow(
                        title: 'After your donation -\nGive Blood',
                        date: '@ 02 Aug 2021',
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

class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;

  const _SearchField({required this.controller, required this.focusNode});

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
              decoration: const InputDecoration(
                hintText: 'Search topics',
                hintStyle: AppTextStyles.listSubtitle,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
              style: AppTextStyles.listTitle,
            ),
          ),
          const SizedBox(width: 17),
        ],
      ),
    );
  }
}
