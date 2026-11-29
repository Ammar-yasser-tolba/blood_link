import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/bl_colors.dart';
import '../core/utils/date_formatter.dart';
import '../l10n/app_strings.dart';
import '../models/blood_request_model.dart';
import '../services/blood_data_provider.dart';
import '../widgets/bl/bl_card.dart';
import '../widgets/bl/bl_chips.dart';
import '../widgets/bl/bl_top_bar.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/list_status_view.dart';
import 'post_details_screen.dart';
import '../navigation/app_navigator.dart';

/// "My pledges" (F9): every request the user pledged to, with the live
/// request status (open / fulfilled / closed) resolved from the shared
/// requests stream and the pledge date from the pledge_index mirror.
class MyPledgesScreen extends StatefulWidget {
  const MyPledgesScreen({super.key});

  @override
  State<MyPledgesScreen> createState() => _MyPledgesScreenState();
}

class _MyPledgesScreenState extends State<MyPledgesScreen> {
  /// Bumped on retry — a new key makes the StreamBuilder resubscribe.
  int _retryKey = 0;

  /// `where(userId) + orderBy(createdAt)` needs a composite index; query
  /// by userId only and sort client-side so the screen works with or
  /// without the index deployed.
  static Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
      _indexStream() {
    final String? uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>>.value(
          const []);
    }
    return FirebaseFirestore.instance
        .collection('pledge_index')
        .where('userId', isEqualTo: uid)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snap) {
      final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs =
          snap.docs.toList(growable: true);
      docs.sort((a, b) {
        final DateTime? x = _ts(a.data()['createdAt']);
        final DateTime? y = _ts(b.data()['createdAt']);
        if (x == null && y == null) return 0;
        if (x == null) return 1;
        if (y == null) return -1;
        return y.compareTo(x);
      });
      return docs;
    });
  }

  static DateTime? _ts(Object? v) => v is Timestamp ? v.toDate() : null;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final String languageCode =
        Localizations.localeOf(context).languageCode;
    // Watch the provider so status changes rebuild rows live.
    context.watch<BloodDataProvider>();
    final Map<String, BloodRequestModel> byId = <String, BloodRequestModel>{
      for (final BloodRequestModel r
          in context.read<BloodDataProvider>().allRequests)
        if (r.id != null) r.id!: r,
    };

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BlTopBar(title: t(context, 'My pledges')),
            Expanded(
              child: StreamBuilder<
                  List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
                key: ValueKey<int>(_retryKey),
                stream: _indexStream(),
                builder: (context, snap) {
                  if (snap.hasError) {
                    return ListStatusView(
                      error: true,
                      onRetry: () =>
                          setState(() => _retryKey++),
                      child: const SizedBox(height: 120),
                    );
                  }
                  if (!snap.hasData) {
                    return const ListStatusView(
                      loading: true,
                      child: SizedBox(height: 120),
                    );
                  }
                  final docs = snap.data!;
                  if (docs.isEmpty) {
                    return EmptyStateView(
                      message: t(context,
                          'No pledges yet. Pledge to a request and it will show here.'),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    itemCount: docs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final Map<String, dynamic> m = docs[i].data();
                      final String requestId =
                          (m['requestId'] as String?) ?? '';
                      final BloodRequestModel? request = byId[requestId];
                      final Object? at = m['createdAt'];
                      final DateTime? pledgedAt =
                          at is Timestamp ? at.toDate() : null;
                      return _PledgeRow(
                        request: request,
                        pledgedAt: pledgedAt,
                        languageCode: languageCode,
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

class _PledgeRow extends StatelessWidget {
  const _PledgeRow({
    required this.request,
    required this.pledgedAt,
    required this.languageCode,
  });

  final BloodRequestModel? request;
  final DateTime? pledgedAt;
  final String languageCode;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final BloodRequestModel? r = request;
    final String title = r == null
        ? t(context, 'Request no longer available')
        : (r.title.isEmpty ? t(context, 'Blood request') : r.title);
    final String meta = <String>[
      if (r != null) r.bloodType,
      if (r?.hospitalName?.isNotEmpty ?? false) r!.hospitalName!,
      if (r?.city?.isNotEmpty ?? false) r!.city!,
      if (pledgedAt != null)
        '${t(context, 'Pledged on')} ${formatDateLocalized(pledgedAt!, languageCode)}',
    ].join(' · ');

    return BlCard(
      onTap: r == null
          ? null
          : () => AppNavigator.push(
              context, PostDetailsScreen(request: r)),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: tt.titleSmall?.copyWith(
                    color: c.ink,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (meta.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(
                    meta,
                    style: tt.bodySmall?.copyWith(color: c.hint),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          _statusChip(r),
        ],
      ),
    );
  }

  Widget _statusChip(BloodRequestModel? r) {
    if (r == null) {
      return BlStatusChip(status: BlStatus.closed);
    }
    switch (r.status) {
      case 'fulfilled':
        return const BlStatusChip(status: BlStatus.fulfilled);
      case 'closed':
        return const BlStatusChip(status: BlStatus.closed);
      default:
        return const BlStatusChip(status: BlStatus.open);
    }
  }
}
