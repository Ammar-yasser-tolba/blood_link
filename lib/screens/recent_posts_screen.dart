import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_spacing.dart';
import '../l10n/app_strings.dart';
import '../models/blood_request_model.dart';
import '../navigation/app_navigator.dart';
import '../services/blood_data_provider.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/blood_request_card.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/list_status_view.dart';
import '../widgets/paged_list_view.dart';
import 'post_details_screen.dart';

/// "View more" behind the Home Recent Post section: every visible request,
/// newest first, as full [BloodRequestCard] rows with pull-to-refresh.
class RecentPostsScreen extends StatefulWidget {
  const RecentPostsScreen({super.key});

  @override
  State<RecentPostsScreen> createState() => _RecentPostsScreenState();
}

class _RecentPostsScreenState extends State<RecentPostsScreen> {
  int _refreshKey = 0;

  @override
  Widget build(BuildContext context) {
    final BloodDataProvider data = context.watch<BloodDataProvider>();
    final List<BloodRequestModel> posts = data.visibleRequests;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            AuthTopBar(title: t(context, 'Recent Post')),
            Expanded(
              child: ListStatusView(
                loading: data.isLoading,
                error: data.hasError,
                onRetry: data.retry,
                child: posts.isEmpty
                    ? EmptyStateView(
                        message: t(
                          context,
                          'No blood requests yet. Be the first to create one!',
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: () async {
                          setState(() => _refreshKey++);
                          data.retry();
                        await Future<void>.delayed(const Duration(milliseconds: 300));
                        },
                        child: PagedListView(
                          resetKey: _refreshKey,
                          padding: const EdgeInsets.all(
                            AppSpacing.screenPadding,
                          ),
                          itemCount: posts.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (BuildContext context, int index) {
                            final BloodRequestModel post = posts[index];
                            return BloodRequestCard(
                              request: post,
                              onTap: () => AppNavigator.push(
                                context,
                                PostDetailsScreen(request: post),
                              ),
                            );
                          },
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
