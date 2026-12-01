import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../l10n/app_strings.dart';
import '../../../requests/data/models/blood_request_model.dart';
import '../../../auth/presentation/models/user_model.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../../../auth/presentation/providers/user_provider.dart';
import '../../../requests/data/services/blood_data_provider.dart';
import '../../../notifications/data/services/notification_service.dart';
import '../../../../core/widgets/bl/bl_directory.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/list_status_view.dart';
import '../widgets/paged_list_view.dart';
import '../../../requests/presentation/screens/post_details_screen.dart';
import '../../../account/presentation/screens/profile_setup/profile_setup_step1_screen.dart';

/// Tag results screen (flow 26/39): every request carrying [tag], newest
/// first, as request cards.
class TagDetailScreen extends StatefulWidget {
  final VoidCallback? onBack;

  /// The tag this results list belongs to (shown in the top bar).
  final String tag;

  /// Required — a demo default ('#Oldman') used to leak unrelated
  /// results to any caller that forgot the argument.
  const TagDetailScreen({super.key, this.onBack, required this.tag});

  @override
  State<TagDetailScreen> createState() => _TagDetailScreenState();
}

class _TagDetailScreenState extends State<TagDetailScreen> {
  /// Stable stream (perf round).
  late final _unreadCountStream = NotificationService.unreadCountStream();
  int _refreshKey = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.bl;
    final BloodDataProvider data = context.watch<BloodDataProvider>();
    final UserModel user = context.watch<UserProvider>().user;
    final List<BloodRequestModel> items =
        data.requestsByTag(widget.tag);
    final String languageCode =
        Localizations.localeOf(context).languageCode;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            StreamBuilder<int>(
              stream: _unreadCountStream,
              initialData: 0,
              builder: (context, snapshot) => BlDirectoryHeader(
                title: widget.tag,
                user: user,
                badgeCount: snapshot.data ?? 0,
                onBack: widget.onBack,
                onAvatarTap: () => AppNavigator.push(
                  context,
                  const ProfileSetupStep1Screen(isEdit: true),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(
                '${items.length} ${t(context, 'results for')} ${widget.tag}',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: c.hint),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Expanded(
              child: ListStatusView(
                loading: data.isLoading,
                error: data.hasError,
                onRetry: data.retry,
                child: RefreshIndicator(
                  onRefresh: () async {
                    setState(() => _refreshKey++);
                    data.retry();
                    await Future<void>.delayed(
                        const Duration(milliseconds: 300));
                  },
                  child: items.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          children: <Widget>[
                            const SizedBox(height: 60),
                            EmptyStateView(
                              message: t(context, 'Nothing found'),
                            ),
                          ],
                        )
                      : PagedListView(
                          resetKey: _refreshKey,
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(
                              16, 12, 16, 24),
                          itemCount: items.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final BloodRequestModel request =
                                items[index];
                            // Flow: request card -> Post Details (16).
                            return BlRequestCard(
                              request: request,
                              languageCode: languageCode,
                              onTap: () => AppNavigator.push(
                                context,
                                PostDetailsScreen(request: request),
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
