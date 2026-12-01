import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../l10n/app_strings.dart';
import '../../data/models/donation_record.dart';
import '../../data/services/donation_service.dart';
import '../../data/services/health_log_service.dart';
import '../../../auth/presentation/providers/user_provider.dart';
import '../widgets/health_log_dialog.dart';
import '../../../../core/widgets/bl/bl_card.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../../../../core/widgets/bl/bl_top_bar.dart';
import '../../../donors/presentation/widgets/blood_drop.dart';
import 'certificate_screen.dart';
import '../../../community/presentation/widgets/empty_state_view.dart';
import '../../../community/presentation/widgets/list_status_view.dart';

/// "My donations" (More menu): the user's completed donation history
/// plus the 90-day eligibility countdown computed from the latest record.
class MyDonationsScreen extends StatefulWidget {
  const MyDonationsScreen({super.key});

  @override
  State<MyDonationsScreen> createState() => _MyDonationsScreenState();

  /// Latest non-null donation timestamp — records with a missing or
  /// malformed createdAt must not masquerade as "just donated" (0 days
  /// left) while an older in-window record still applies.
  static DateTime? _latestDonationDate(List<DonationRecord> donations) {
    DateTime? latest;
    for (final DonationRecord d in donations) {
      final DateTime? c = d.createdAt;
      if (c != null && (latest == null || c.isAfter(latest))) {
        latest = c;
      }
    }
    return latest;
  }

  /// Days until the donor may give again (90-day rule). 0 = eligible now.
  static int daysUntilEligible(DateTime? lastDonation) {
    if (lastDonation == null) return 0;
    final int elapsed = DateTime.now().difference(lastDonation).inDays;
    final int left = 90 - elapsed;
    return left < 0 ? 0 : left;
  }

  /// T13: plain-text export of the donation history for the share sheet.
  static void _shareHistory(BuildContext context,
      List<DonationRecord> donations, String languageCode) {
    final String name =
        context.read<UserProvider>().user.name.trim();
    final List<String> lines = <String>[
      'Blood Link — ${t(context, 'My donation history')}',
      if (name.isNotEmpty) '${t(context, 'Name')}: $name',
      '${t(context, 'Donations completed')}: ${donations.length}',
      '',
    ];
    for (final DonationRecord r in donations) {
      final List<String> parts = <String>[
        if (r.createdAt != null)
          formatDateLocalized(r.createdAt!, languageCode),
        if ((r.hospitalName ?? '').isNotEmpty) r.hospitalName!,
        if ((r.bloodType ?? '').isNotEmpty) r.bloodType!,
        if (r.requestTitle.isNotEmpty) r.requestTitle,
      ];
      lines.add('• ${parts.join(' · ')}');
    }
    SharePlus.instance.share(ShareParams(text: lines.join('\n')));
  }
}

class _MyDonationsScreenState extends State<MyDonationsScreen>
    with WidgetsBindingObserver {
  /// Recreated on retry — a fresh stream resubscribes to Firestore.
  late Stream<List<DonationRecord>> _donationsStream =
      DonationService.donationsStream();

  /// The 90-day countdown is wall-clock math, not stream data — rebuild
  /// hourly and on app resume so "days left" actually decreases while
  /// the screen sits open (the donations stream only re-emits on writes).
  Timer? _dayTicker;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _dayTicker = Timer.periodic(const Duration(hours: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _dayTicker?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final String languageCode =
        Localizations.localeOf(context).languageCode;
    final BlColors c = context.bl;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BlTopBar(title: t(context, 'My donations')),
            Expanded(
              child: StreamBuilder<List<DonationRecord>>(
                stream: _donationsStream,
                builder: (BuildContext context,
                    AsyncSnapshot<List<DonationRecord>> snap) {
                  if (snap.hasError) {
                    return ListStatusView(
                      error: true,
                      onRetry: () => setState(() => _donationsStream =
                          DonationService.donationsStream()),
                      child: const SizedBox(height: 120),
                    );
                  }
                  if (!snap.hasData) {
                    return const ListStatusView(
                      loading: true,
                      child: SizedBox(height: 120),
                    );
                  }
                  final List<DonationRecord> donations = snap.data!;
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    children: <Widget>[
                      _EligibilityCard(
                        donations: donations,
                        daysLeft: MyDonationsScreen.daysUntilEligible(
                            MyDonationsScreen._latestDonationDate(
                                donations)),
                      ),
                      const SizedBox(height: 16),
                      if (donations.isEmpty)
                        EmptyStateView(
                          message: t(context, 'No donations yet'),
                        )
                      else ...<Widget>[
                        // T13: export the history as formatted text.
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TextButton.icon(
                            onPressed: () => MyDonationsScreen._shareHistory(
                                context, donations, languageCode),
                            icon: Icon(Icons.ios_share,
                                size: 16, color: c.crimson),
                            label: Text(
                              t(context, 'Share donation history'),
                              style: Theme.of(context)
                                  .textTheme
                                  .labelLarge
                                  ?.copyWith(
                                    color: c.crimson,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        for (int i = 0; i < donations.length; i++) ...<Widget>[
                          if (i > 0) const SizedBox(height: 12),
                          _DonationCard(
                            key: ValueKey<String>(
                                donations[i].requestId),
                            record: donations[i],
                            languageCode: languageCode,
                          ),
                        ],
                      ],
                    ],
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

/// 90-day eligibility countdown driven by the newest donation record.
class _EligibilityCard extends StatelessWidget {
  const _EligibilityCard({required this.donations, required this.daysLeft});

  final List<DonationRecord> donations;
  final int daysLeft;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;

    final String message;
    if (donations.isEmpty) {
      message = t(context, 'No completed donations yet.');
    } else if (daysLeft <= 0) {
      message = t(context, 'You are eligible to donate again.');
    } else {
      message =
          '${t(context, 'You can donate again in')} $daysLeft ${t(context, daysLeft == 1 ? 'day' : 'days')}';
    }

    return BlCard(
      child: Row(
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: c.primarySoft,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.favorite_border,
                size: 20, color: c.crimson),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: tt.bodyMedium?.copyWith(
                color: c.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One past donation: blood drop, request title, hospital · group · date.
class _DonationCard extends StatefulWidget {
  const _DonationCard(
      {super.key, required this.record, required this.languageCode});

  final DonationRecord record;
  final String languageCode;

  @override
  State<_DonationCard> createState() => _DonationCardState();
}

class _DonationCardState extends State<_DonationCard> {
  /// Stable stream (perf round): the card rebuilds with the list, so a
  /// per-build stream used to resubscribe on every parent emission.
  late final _healthLogStream =
      HealthLogService.forDonationStream(widget.record.requestId);

  @override
  Widget build(BuildContext context) {
    final DonationRecord record = widget.record;
    final String languageCode = widget.languageCode;
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;

    final List<String> meta = <String>[
      if ((record.hospitalName ?? '').isNotEmpty) record.hospitalName!,
      if ((record.bloodType ?? '').isNotEmpty) record.bloodType!,
      if (record.createdAt != null)
        formatDateLocalized(record.createdAt!, languageCode),
    ];

    return BlCard(
      padding: const EdgeInsets.all(14),
      onTap: () => AppNavigator.push(
        context,
        CertificateScreen(record: record),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: c.primarySoft,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: BloodDrop(
                width: 18,
                height: 24,
                color: c.crimson,
                label: record.bloodType,
                labelStyle: tt.labelSmall?.copyWith(
                  color: c.onPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  record.requestTitle.isEmpty
                      ? t(context, 'Blood request')
                      : record.requestTitle,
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
                    meta.join(' · '),
                    style: tt.bodySmall?.copyWith(color: c.hint),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                // T6: optional health note — shown inline once logged,
                // otherwise a small action opens the log dialog.
                StreamBuilder<HealthLog?>(
                  stream: _healthLogStream,
                  builder: (BuildContext context,
                      AsyncSnapshot<HealthLog?> snap) {
                    final HealthLog? log = snap.data;
                    if (log != null) {
                      final List<String> parts = <String>[
                        if (log.hemoglobin != null)
                          'Hb ${log.hemoglobin}',
                        if (log.systolic != null && log.diastolic != null)
                          'BP ${log.systolic}/${log.diastolic}',
                      ];
                      if (parts.isEmpty) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          children: <Widget>[
                            Icon(Icons.monitor_heart_outlined,
                                size: 14, color: c.badgeOpenFg),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                parts.join(' · '),
                                style: tt.bodySmall?.copyWith(
                                  color: c.badgeOpenFg,
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      );
                    }
                    return Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        onPressed: () => HealthLogDialog.show(context,
                            requestId: record.requestId),
                        icon: Icon(Icons.add,
                            size: 14, color: c.crimson),
                        label: Text(
                          t(context, 'Log health values'),
                          style: tt.labelSmall?.copyWith(
                            color: c.crimson,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(0, 32),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
