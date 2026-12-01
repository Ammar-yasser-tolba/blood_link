import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/theme/bl_theme.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../l10n/app_strings.dart';
import '../../../auth/presentation/providers/user_provider.dart';
import '../../../notifications/data/services/app_prefs.dart';
import '../../../../core/widgets/bl/bl_card.dart';
import '../../../../core/widgets/bl/bl_field.dart';
import '../../../../core/widgets/bl/bl_top_bar.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/list_status_view.dart';

/// One announcement from the `announcements` collection (MoH campaigns,
/// app news). Read-only for users; admins (users.isAdmin == true) can
/// post new ones from this screen.
class Announcement {
  const Announcement({
    required this.id,
    required this.title,
    required this.body,
    this.titleAr = '',
    this.bodyAr = '',
    this.createdAt,
  });

  final String id;
  final String title;
  final String body;
  final String titleAr;
  final String bodyAr;
  final DateTime? createdAt;

  /// Locale-aware title (falls back to English when no Arabic stored).
  String titleFor(bool isAr) =>
      isAr && titleAr.isNotEmpty ? titleAr : title;

  /// Locale-aware body (falls back to English when no Arabic stored).
  String bodyFor(bool isAr) =>
      isAr && bodyAr.isNotEmpty ? bodyAr : body;

  factory Announcement.fromDoc(
      QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final Map<String, dynamic> m = doc.data();
    final Object? at = m['createdAt'];
    return Announcement(
      id: doc.id,
      title: (m['title'] as String?) ?? '',
      body: (m['body'] as String?) ?? '',
      titleAr: (m['titleAr'] as String?) ?? '',
      bodyAr: (m['bodyAr'] as String?) ?? '',
      createdAt: parseStoredDate(at),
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

  /// Admin-only post (Firestore rules require users/{uid}.isAdmin).
  /// Returns true on success.
  static Future<bool> create({
    required String title,
    required String body,
    String titleAr = '',
    String bodyAr = '',
  }) async {
    try {
      await FirebaseFirestore.instance
          .collection('announcements')
          .add(<String, dynamic>{
        'title': title.trim(),
        'body': body.trim(),
        'titleAr': titleAr.trim(),
        'bodyAr': bodyAr.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (e) {
      debugPrint('announcement create failed: $e');
      return false;
    }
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
  late Stream<List<Announcement>> _announcementsStream =
      AnnouncementService.stream();

  Set<String> _read = <String>{};

  /// Re-entry guard for the admin composer — a fast double-tap on the
  /// FAB used to stack two dialogs and could post duplicates.
  bool _composing = false;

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
    // Bound the persisted read-set: announcement ids are content hashes,
    // so the JSON stays small, but cap anyway against pathological growth.
    if (_read.length > 500) {
      _read.remove(_read.first);
    }
    AppPrefs.setRawString(
        _readKey, jsonEncode(_read.toList()));
  }

  void _open(Announcement a) {
    _markRead(a.id);
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final String languageCode =
        Localizations.localeOf(context).languageCode;
    final bool isAr = languageCode == 'ar';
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
                  a.titleFor(isAr),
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
                      a.bodyFor(isAr),
                      style: tt.bodyMedium?.copyWith(color: c.inkMuted),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                // Explicit close — barrier-tap-only dismissal is
                // undiscoverable and breaks keyboard/switch users.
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

  /// Admin-only composer: title/body in English and Arabic (Arabic
  /// fields optional — the app falls back to English per item).
  Future<void> _compose() async {
    if (_composing) return;
    _composing = true;
    try {
      await _composeDialog();
    } finally {
      _composing = false;
    }
  }

  Future<void> _composeDialog() async {
    final TextEditingController titleEn = TextEditingController();
    final TextEditingController titleAr = TextEditingController();
    final TextEditingController bodyEn = TextEditingController();
    final TextEditingController bodyAr = TextEditingController();
    final bool? sent = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        final BlColors dc = context.bl;
        // StatefulBuilder: the Post button's enabled state is evaluated
        // at build time — without a rebuild on every keystroke it stays
        // permanently disabled (fields start empty).
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setDlg) {
            return AlertDialog(
          backgroundColor: dc.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(BlTheme.radiusCard),
          ),
          title: Text(
            t(dialogContext, 'New announcement'),
            style: Theme.of(dialogContext)
                .textTheme
                .titleMedium
                ?.copyWith(color: dc.ink),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                BlTextField(
                  controller: titleEn,
                  hint: t(dialogContext, 'Title (English)'),
                  maxLength: 200,
                  onChanged: (_) => setDlg(() {}),
                ),
                const SizedBox(height: 8),
                BlTextField(
                  controller: titleAr,
                  hint: t(dialogContext, 'Title (Arabic)'),
                  maxLength: 200,
                ),
                const SizedBox(height: 8),
                BlTextField(
                  controller: bodyEn,
                  hint: t(dialogContext, 'Body (English)'),
                  maxLines: 4,
                  maxLength: 5000,
                  onChanged: (_) => setDlg(() {}),
                ),
                const SizedBox(height: 8),
                BlTextField(
                  controller: bodyAr,
                  hint: t(dialogContext, 'Body (Arabic)'),
                  maxLines: 4,
                  maxLength: 5000,
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(t(dialogContext, 'Cancel')),
            ),
            TextButton(
              onPressed: titleEn.text.trim().isEmpty ||
                      bodyEn.text.trim().isEmpty
                  ? null
                  : () => Navigator.of(dialogContext).pop(true),
              child: Text(t(dialogContext, 'Post')),
            ),
          ],
            );
          },
        );
      },
    );
    final bool ok = sent == true &&
        await AnnouncementService.create(
          title: titleEn.text,
          titleAr: titleAr.text,
          body: bodyEn.text,
          bodyAr: bodyAr.text,
        );
    titleEn.dispose();
    titleAr.dispose();
    bodyEn.dispose();
    bodyAr.dispose();
    // Dialog dismissed (Cancel / tap-outside) — no write was attempted,
    // so a failure snackbar would be a false alarm.
    if (sent != true) return;
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(t(
        context,
        ok
            ? 'Announcement posted'
            : 'Could not post the announcement. Try again.',
      )),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final String languageCode =
        Localizations.localeOf(context).languageCode;
    final bool isAr = languageCode == 'ar';
    final bool isAdmin =
        context.watch<UserProvider>().user.isAdmin;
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
                      onRetry: () => setState(() =>
                          _announcementsStream =
                              AnnouncementService.stream()),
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
                                    a.titleFor(isAr),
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
                                    a.bodyFor(isAr),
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
      // Admin-only composer — hidden for regular users (isAdmin is set
      // manually on the user doc in the Firebase console; rules enforce).
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: _compose,
              icon: const Icon(Icons.add_rounded),
              label: Text(t(context, 'New announcement')),
            )
          : null,
    );
  }
}
