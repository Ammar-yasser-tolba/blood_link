import 'package:flutter/material.dart';

import '../core/app_dimens.dart';
import '../core/app_text_styles.dart';
import '../navigation/app_navigator.dart';
import '../models/blood_request_model.dart';
import '../services/blood_data_provider.dart';
import 'package:provider/provider.dart';
import '../screens/post_details_screen.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/list_status_view.dart';
import '../widgets/paged_list_view.dart';
import '../widgets/tag_detail_card.dart';
import '../l10n/app_strings.dart';

/// Tag detail screen rebuilt from docs/specs/39_tag.md.
class TagDetailScreen extends StatefulWidget {
  final VoidCallback? onBack;

  /// The tag this results list belongs to (shown in the top bar).
  final String tag;

  const TagDetailScreen({super.key, this.onBack, this.tag = '#Oldman'});

  @override
  State<TagDetailScreen> createState() => _TagDetailScreenState();
}

class _TagDetailScreenState extends State<TagDetailScreen> {
  int _refreshKey = 0;

  @override
  Widget build(BuildContext context) {
    final BloodDataProvider data = context.watch<BloodDataProvider>();
    final List<BloodRequestModel> items =
        data.requestsByTag(widget.tag);
    final bool loading = data.isLoading;
    final bool error = data.hasError;
    final bool empty = !loading && !error && items.isEmpty;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            setState(() => _refreshKey++);
            data.retry();
            await Future<void>.delayed(const Duration(milliseconds: 300));
          },
          child: PagedListView(
            resetKey: _refreshKey,
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: empty || loading || error ? 1 : items.length + 1,
            itemBuilder: (BuildContext context, int index) {
              if (index == 0) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AuthTopBar(
                      title: widget.tag,
                      titleStyle: AppTextStyles.listSectionTitle
                          .copyWith(color: Colors.black),
                      showDivider: false,
                      onBack: widget.onBack ??
                          () {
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
                          if (loading)
                            const ListStatusView(
                              loading: true,
                              child: SizedBox(height: 120),
                            )
                          else if (error)
                            ListStatusView(
                              error: true,
                              onRetry: data.retry,
                              child: const SizedBox(height: 120),
                            )
                          else if (empty)
                            Padding(
                              padding: const EdgeInsets.only(top: 24),
                              child: Center(
                                child: Text(
                                    t(context, 'Sorry nothing found')),
                              ),
                            ),
                          const SizedBox(height: AppDimens.xl),
                        ],
                      ),
                    ),
                  ],
                );
              }
              final request = items[index - 1];
              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimens.screenPadding,
                ),
                child: Column(
                  children: [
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
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
