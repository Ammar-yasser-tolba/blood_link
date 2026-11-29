import 'package:flutter/material.dart';

import '../core/theme/bl_colors.dart';
import '../core/utils/date_formatter.dart';
import '../l10n/app_strings.dart';
import '../models/donation_record.dart';
import '../services/donation_service.dart';
import '../widgets/bl/bl_card.dart';
import '../navigation/app_navigator.dart';
import '../widgets/bl/bl_top_bar.dart';
import '../widgets/blood_drop.dart';
import 'certificate_screen.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/list_status_view.dart';

/// "My donations" (More menu): the user's completed donation history
/// plus the 90-day eligibility countdown computed from the latest record.
class MyDonationsScreen extends StatelessWidget {
  const MyDonationsScreen({super.key});

  /// Days until the donor may give again (90-day rule). 0 = eligible now.
  static int daysUntilEligible(DateTime? lastDonation) {
    if (lastDonation == null) return 0;
    final int elapsed = DateTime.now().difference(lastDonation).inDays;
    final int left = 90 - elapsed;
    return left < 0 ? 0 : left;
  }

  @override
  Widget build(BuildContext context) {
    final String languageCode =
        Localizations.localeOf(context).languageCode;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BlTopBar(title: t(context, 'My donations')),
            Expanded(
              child: StreamBuilder<List<DonationRecord>>(
                stream: DonationService.donationsStream(),
                builder: (BuildContext context,
                    AsyncSnapshot<List<DonationRecord>> snap) {
                  if (snap.hasError) {
                    return ListStatusView(
                      error: true,
                      onRetry: () {},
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
                        daysLeft: daysUntilEligible(
                            donations.isEmpty
                                ? null
                                : donations.first.createdAt),
                      ),
                      const SizedBox(height: 16),
                      if (donations.isEmpty)
                        EmptyStateView(
                          message: t(context, 'No donations yet'),
                        )
                      else
                        for (int i = 0; i < donations.length; i++) ...<Widget>[
                          if (i > 0) const SizedBox(height: 12),
                          _DonationCard(
                            record: donations[i],
                            languageCode: languageCode,
                          ),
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
class _DonationCard extends StatelessWidget {
  const _DonationCard({required this.record, required this.languageCode});

  final DonationRecord record;
  final String languageCode;

  @override
  Widget build(BuildContext context) {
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
              ],
            ),
          ),
        ],
      ),
    );
  }
}
