import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';

import 'package:flutter/material.dart';

import '../core/theme/bl_colors.dart';
import '../core/theme/bl_theme.dart';
import '../core/utils/date_formatter.dart';
import '../l10n/app_strings.dart';
import '../services/app_prefs.dart';
import '../widgets/bl/bl_card.dart';
import '../widgets/bl/bl_top_bar.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/list_status_view.dart';

/// One announcement from the `announcements` collection (MoH campaigns,
/// app news). Read-only for users; written by admins.
class Announcement {
  const Announcement({
    required this.id,
    required this.title,
    required this.body,
    this.createdAt,
  });

  final String id;
  final String title;
  final String body;
  final DateTime? createdAt;

  factory Announcement.fromDoc(
      QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final Map<String, dynamic> m = doc.data();
    final Object? at = m['createdAt'];
    return Announcement(
      id: doc.id,
      title: (m['title'] as String?) ?? '',
      body: (m['body'] as String?) ?? '',
      createdAt: at is Timestamp ? at.toDate() : null,
    );
  }
}

class AnnouncementService {
  AnnouncementService._();

  static Stream<List<Announcement>> stream() {
    return FirebaseFirestore.instance
        .collection('announcements')
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snap) => snap.docs
            .map(Announcement.fromDoc)
            .toList(growable: false));
  }
}

/// Announcements board (F11): newest first, unread items highlighted
/// until opened. Read state is kept in AppPrefs.
class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key});

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  static const String _readKey = 'announcements_read';

  /// Stable stream (perf round).
  late final _announcementsStream = AnnouncementService.stream();

  Set<String> _read = <String>{};

  @override
  void initState() {
    super.initState();
    final String? raw = AppPrefs.rawString(_readKey);
    if (raw != null) {
      try {
        _read = (jsonDecode(raw) as List).cast<String>().toSet();
      } catch (_) {}
    }
  }

  void _markRead(String id) {
    if (_read.contains(id)) return;
    setState(() => _read.add(id));
    AppPrefs.setRawString(
        _readKey, jsonEncode(_read.toList()));
  }

  void _open(Announcement a) {
    _markRead(a.id);
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final String languageCode =
        Localizations.localeOf(context).languageCode;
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
                  a.title,
                  style: tt.titleMedium?.copyWith(
                    color: c.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (a.createdAt != null) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(
                    formatDateLocalized(a.createdAt!, languageCode),
                    style: tt.bodySmall?.copyWith(color: c.hint),
                  ),
                ],
                const SizedBox(height: 12),
                Flexible(
                  child: SingleChildScrollView(
                    child: Text(
                      a.body,
                      style: tt.bodyMedium?.copyWith(color: c.inkMuted),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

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
            BlTopBar(title: t(context, 'Announcements')),
            Expanded(
              child: StreamBuilder<List<Announcement>>(
                stream: _announcementsStream,
                builder: (context, snap) {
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
                  final List<Announcement> items = snap.data!;
                  if (items.isEmpty) {
                    return EmptyStateView(
                      message: t(context,
                          'No announcements yet. Official news will appear here.'),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final Announcement a = items[i];
                      final bool unread = !_read.contains(a.id);
                      return BlCard(
                        color: unread ? c.primarySoft : null,
                        onTap: () => _open(a),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            if (unread)
                              Container(
                                width: 8,
                                height: 8,
                                margin: const EdgeInsets.only(top: 6),
                                decoration: BoxDecoration(
                                  color: c.crimson,
                                  shape: BoxShape.circle,
                                ),
                              )
                            else
                              const SizedBox(width: 8),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    a.title,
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
                                  const SizedBox(height: 4),
                                  Text(
                                    a.body,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(color: c.inkMuted),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (a.createdAt != null) ...<Widget>[
                                    const SizedBox(height: 4),
                                    Text(
                                      formatDateLocalized(
                                          a.createdAt!, languageCode),
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.copyWith(color: c.hint),
                                    ),
                                  ],
                                ],
                              ),
                            ),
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
