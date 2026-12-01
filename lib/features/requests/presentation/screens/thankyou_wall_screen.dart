import 'package:flutter/material.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../l10n/app_strings.dart';
import '../../data/services/thankyou_service.dart';
import '../../../../core/widgets/bl/bl_card.dart';
import '../../../../core/widgets/bl/bl_top_bar.dart';
import '../../../community/presentation/widgets/empty_state_view.dart';
import '../../../community/presentation/widgets/list_status_view.dart';

/// Thank-you Wall: recent notes left by request owners for their
/// pledgers. Read-only, live from the `thank_yous` collection.
class ThankYouWallScreen extends StatefulWidget {
  const ThankYouWallScreen({super.key});

  @override
  State<ThankYouWallScreen> createState() => _ThankYouWallScreenState();
}

class _ThankYouWallScreenState extends State<ThankYouWallScreen> {
  /// Stable stream (perf round).
  late Stream<List<ThankYou>> _wallStream = ThankYouService.wallStream();

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final String languageCode =
        Localizations.localeOf(context).languageCode;
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BlTopBar(title: t(context, 'Thank-you Wall')),
            Expanded(
              child: StreamBuilder<List<ThankYou>>(
                stream: _wallStream,
                builder: (context, snap) {
                  if (snap.hasError) {
                    return ListStatusView(
                      error: true,
                      onRetry: () => setState(
                          () => _wallStream = ThankYouService.wallStream()),
                      child: const SizedBox(height: 120),
                    );
                  }
                  if (!snap.hasData) {
                    return const ListStatusView(
                      loading: true,
                      child: SizedBox(height: 120),
                    );
                  }
                  final List<ThankYou> notes = snap.data!;
                  if (notes.isEmpty) {
                    return EmptyStateView(
                      message: t(context,
                          'No thank-you notes yet. They appear here when request owners thank their donors.'),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    itemCount: notes.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final ThankYou n = notes[i];
                      final String when = n.createdAt == null
                          ? ''
                          : formatDateLocalized(
                              n.createdAt!, languageCode);
                      return BlCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Icon(Icons.favorite,
                                    size: 18, color: c.crimson),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    n.donorName.isEmpty
                                        ? t(context, 'Deleted user')
                                        : n.donorName,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(
                                          color: c.ink,
                                          fontWeight: FontWeight.w800,
                                        ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (when.isNotEmpty)
                                  Text(
                                    when,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(color: c.hint),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '“${n.message}”',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(color: c.inkMuted),
                            ),
                            if (n.requestTitle.isNotEmpty) ...<Widget>[
                              const SizedBox(height: 8),
                              Text(
                                '${t(context, 'Request')}: ${n.requestTitle}',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(color: c.hint),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
