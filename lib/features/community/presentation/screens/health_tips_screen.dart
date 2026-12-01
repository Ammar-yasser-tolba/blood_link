import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/theme/bl_theme.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../l10n/app_strings.dart';
import '../../../requests/data/services/blood_data_service.dart';
import '../../../../core/widgets/bl/bl_card.dart';
import '../../../../core/widgets/bl/bl_field.dart';
import '../../../../core/widgets/bl/bl_top_bar.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/list_status_view.dart';

/// One health tip article from the `health_tips` collection. Docs carry
/// both languages (`title`/`body` English, `titleAr`/`bodyAr` Arabic)
/// so the hub stays fully localized.
class HealthTip {
  const HealthTip({
    required this.id,
    required this.title,
    required this.titleAr,
    required this.body,
    required this.bodyAr,
    this.category,
    this.createdAt,
  });

  final String id;
  final String title;
  final String titleAr;
  final String body;
  final String bodyAr;
  final String? category;
  final DateTime? createdAt;

  factory HealthTip.fromDoc(
      QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final Map<String, dynamic> m = doc.data();
    final Object? at = m['createdAt'];
    return HealthTip(
      id: doc.id,
      title: (m['title'] as String?) ?? '',
      titleAr: (m['titleAr'] as String?) ?? '',
      body: (m['body'] as String?) ?? '',
      bodyAr: (m['bodyAr'] as String?) ?? '',
      category: m['category'] as String?,
      createdAt: parseStoredDate(at),
    );
  }
}

class HealthTipsScreen extends StatefulWidget {
  const HealthTipsScreen({super.key});

  @override
  State<HealthTipsScreen> createState() => _HealthTipsScreenState();
}

class _HealthTipsScreenState extends State<HealthTipsScreen> {
  final TextEditingController _search = TextEditingController();
  String _query = '';

  /// Recreated on retry — a fresh stream resubscribes to Firestore.
  late Stream<List<HealthTip>> _tipsStream = _buildTipsStream();

  static Stream<List<HealthTip>> _buildTipsStream() =>
      FirebaseFirestore.instance
          .collection('health_tips')
          .orderBy('createdAt', descending: true)
          .limit(100)
          .snapshots()
          .map((QuerySnapshot<Map<String, dynamic>> snap) =>
              snap.docs.map(HealthTip.fromDoc).toList(growable: false));

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(HealthTip tip, String q, bool isAr) {
    if (q.isEmpty) return true;
    // Search BOTH locales — a tip with only English content must still be
    // findable from the Arabic UI (and vice versa).
    final String hay = BloodDataService.normalizeArabic(
        '${tip.titleAr} ${tip.bodyAr} ${tip.title} ${tip.body} ${tip.category ?? ''}');
    return hay.contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final bool isAr =
        Localizations.localeOf(context).languageCode == 'ar';
    final String languageCode =
        Localizations.localeOf(context).languageCode;
    final String q = BloodDataService.normalizeArabic(_query);

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BlTopBar(title: t(context, 'Health Tips')),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: BlTextField(
                hint: t(context, 'Search health tips'),
                controller: _search,
                onChanged: (String v) => setState(() => _query = v),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: StreamBuilder<List<HealthTip>>(
                stream: _tipsStream,
                builder: (context, snap) {
                  if (snap.hasError) {
                    return ListStatusView(
                      error: true,
                      onRetry: () => setState(
                          () => _tipsStream = _buildTipsStream()),
                      child: const SizedBox(height: 120),
                    );
                  }
                  if (!snap.hasData) {
                    return const ListStatusView(
                      loading: true,
                      child: SizedBox(height: 120),
                    );
                  }
                  final List<HealthTip> tips = snap.data!
                      .where((HealthTip tip) => _matches(tip, q, isAr))
                      .toList(growable: false);
                  if (tips.isEmpty) {
                    return EmptyStateView(
                      message: q.isEmpty
                          ? t(context,
                              'No health tips yet. Articles will appear here.')
                          : t(context, 'No results found'),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    itemCount: tips.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final HealthTip tip = tips[i];
                      final String title =
                          isAr && tip.titleAr.isNotEmpty
                              ? tip.titleAr
                              : tip.title;
                      final String body = isAr && tip.bodyAr.isNotEmpty
                          ? tip.bodyAr
                          : tip.body;
                      return BlCard(
                        onTap: () => _openTip(context, tip, isAr),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            if ((tip.category ?? '').isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Text(
                                  tip.category!,
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: c.crimson,
                                        fontWeight: FontWeight.w800,
                                      ),
                                ),
                              ),
                            Text(
                              title,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(
                                    color: c.ink,
                                    fontWeight: FontWeight.w800,
                                  ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              body,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: c.inkMuted),
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (tip.createdAt != null) ...<Widget>[
                              const SizedBox(height: 6),
                              Text(
                                formatDateLocalized(
                                    tip.createdAt!, languageCode),
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(color: c.hint),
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

  void _openTip(BuildContext context, HealthTip tip, bool isAr) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final String title = isAr && tip.titleAr.isNotEmpty
        ? tip.titleAr
        : tip.title;
    final String body = isAr && tip.bodyAr.isNotEmpty
        ? tip.bodyAr
        : tip.body;
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => Dialog(
        backgroundColor: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BlTheme.radiusCard),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  title,
                  style: tt.titleMedium?.copyWith(
                    color: c.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: SingleChildScrollView(
                    child: Text(
                      body,
                      style: tt.bodyMedium?.copyWith(color: c.inkMuted),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: Text(t(dialogContext, 'Close')),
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
