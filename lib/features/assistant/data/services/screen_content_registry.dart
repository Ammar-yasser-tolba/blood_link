import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import 'package:blood_link/features/account/presentation/providers/locale_provider.dart';
import 'package:blood_link/features/auth/presentation/providers/user_provider.dart';
import 'package:blood_link/features/chat/data/services/chat_service.dart';
import 'package:blood_link/features/community/data/services/content_service.dart';
import 'package:blood_link/features/donors/data/services/directory_service.dart';
import 'package:blood_link/features/notifications/data/services/notification_service.dart';
import 'package:blood_link/features/requests/data/models/blood_request_model.dart';
import 'package:blood_link/features/requests/data/models/donation_record.dart';
import 'package:blood_link/features/requests/data/services/blood_data_provider.dart';
import 'package:blood_link/features/requests/data/services/donation_service.dart';
import 'package:blood_link/features/requests/data/services/leaderboard_service.dart';
import 'package:blood_link/features/requests/data/services/pledge_service.dart';
import 'package:blood_link/features/requests/data/services/watch_service.dart';
import 'package:blood_link/l10n/app_strings.dart';

/// One screen's spoken description: a Future so describers may await a
/// stream's first emission (notifications, inbox, donations…).
typedef ScreenDescriber = Future<String> Function(BuildContext context);

/// Content-aware "Read this screen" registry for the accessibility
/// assistant. Each entry returns the FULL spoken text: localized screen
/// title first, then the visible items in order (truncated per item),
/// then an "and N more" tail when the list is longer than what was read.
///
/// Two kinds of describers:
///  - built-ins below, keyed by route name (`runtimeType.toString()`),
///    pulling from providers/services — no screen code changes needed;
///  - per-screen registrations via [register]/[unregister] for screens
///    whose visible data lives in widget state (e.g. ChatScreen).
class ScreenContentRegistry {
  ScreenContentRegistry._();

  /// Per screen name, a STACK of describers: two instances of the same
  /// screen (e.g. stacked ChatScreens) each register their own, and the
  /// topmost (last registered) wins. [unregister] removes by identity so
  /// disposing the lower instance can't kill the upper one's describer.
  static final Map<String, List<ScreenDescriber>> _custom =
      <String, List<ScreenDescriber>>{};

  /// Screens register their own describer (widget-state data). Called
  /// from the screen's State initState; pair with [unregister] in
  /// dispose, passing the SAME describer instance.
  static void register(String screenName, ScreenDescriber describer) {
    _custom.putIfAbsent(screenName, () => <ScreenDescriber>[])
        .add(describer);
  }

  /// Removes [describer] from [screenName]'s stack. When omitted, clears
  /// all describers for that screen (legacy single-instance callers).
  static void unregister(String screenName, [ScreenDescriber? describer]) {
    final List<ScreenDescriber>? list = _custom[screenName];
    if (list == null) return;
    if (describer == null) {
      _custom.remove(screenName);
      return;
    }
    list.remove(describer);
    if (list.isEmpty) _custom.remove(screenName);
  }

  /// Max items read aloud per list before the "and more" tail.
  static const int maxItems = 8;

  /// Per-item character cap — keeps one long body from eating the budget.
  static const int itemMaxChars = 120;

  /// Whole-description character cap (~60-90 s of speech at the sheet's
  /// 0.45 speech rate).
  static const int totalMaxChars = 2200;

  /// Builds the spoken text for [screenName], or null when neither a
  /// custom nor a built-in describer exists (caller falls back to the
  /// generic summary).
  static Future<String?> describe(
      BuildContext context, String? screenName) async {
    if (screenName == null) return null;
    // Topmost registered describer wins (last in the stack).
    final List<ScreenDescriber>? custom = _custom[screenName];
    final ScreenDescriber? d = (custom == null || custom.isEmpty)
        ? _builtins[screenName]
        : custom.last;
    if (d == null) return null;
    try {
      final String text = await d(context);
      return text.trim().isEmpty ? null : text;
    } catch (_) {
      return null;
    }
  }

  // ---------- helpers ----------

  /// `t()` outside build(): reads the locale WITHOUT watch so async
  /// describers never mark the tree dirty; falls back to the English key.
  static String _tr(BuildContext context, String key) {
    try {
      final Locale locale =
          Provider.of<LocaleProvider>(context, listen: false).locale;
      return AppStrings.translate(locale, key);
    } catch (_) {
      return key;
    }
  }

  static String _clip(String s, [int max = itemMaxChars]) {
    final String clean = s.trim();
    if (clean.length <= max) return clean;
    return '${clean.substring(0, max).trimRight()}…';
  }

  /// Joins non-empty parts with '. ' for natural speech pauses.
  static String _join(Iterable<String> parts) =>
      parts.where((String p) => p.trim().isNotEmpty).join('. ');

  /// "Title. item1. item2. … and N more — scroll for more."
  /// [title] overrides [titleKey] (e.g. a conversation's real name).
  static String assemble(
    BuildContext context, {
    String? titleKey,
    String? title,
    required List<String> items,
    int totalCount = -1,
  }) {
    final List<String> parts = <String>[
      title ?? (titleKey == null ? '' : _tr(context, titleKey)),
    ];
    parts.addAll(items.take(maxItems).map(_clip));
    final int remaining =
        totalCount >= 0 ? totalCount : items.length;
    final int unread = remaining - items.length.clamp(0, maxItems);
    if (unread > 0) {
      parts.add(
          '$unread ${_tr(context, 'more items')} — '
          '${_tr(context, 'scroll for more')}');
    }
    String out = _join(parts);
    if (out.length > totalMaxChars) {
      out = '${out.substring(0, totalMaxChars).trimRight()}… '
          '${_tr(context, 'scroll for more')}';
    }
    return out;
  }

  static Future<List<T>> _first<T>(
      Stream<List<T>> stream, Duration timeout) async {
    try {
      return await stream.first.timeout(timeout);
    } catch (_) {
      return <T>[];
    }
  }

  // ---------- built-in describers ----------

  static BloodRequestModel? _requestById(
      BloodDataProvider data, String id) {
    for (final BloodRequestModel r in data.allRequests) {
      if (r.id == id) return r;
    }
    return null;
  }

  static String _requestLine(BloodRequestModel r) =>
      _join(<String>[
        r.title,
        if ((r.bloodType).isNotEmpty) r.bloodType,
        if ((r.city ?? '').isNotEmpty) r.city!,
      ]);

  static final Map<String, ScreenDescriber> _builtins =
      <String, ScreenDescriber>{
    'HomeScreen': (BuildContext ctx) async {
      final BloodDataProvider data = ctx.read<BloodDataProvider>();
      final List<String> items = <String>[
        for (final BloodRequestModel r
            in data.visibleRequests.take(6))
          _requestLine(r),
      ];
      return assemble(ctx,
          titleKey: 'Home',
          items: items,
          totalCount: data.visibleRequests.length);
    },
    'SearchScreen': (BuildContext ctx) async {
      final BloodDataProvider data = ctx.read<BloodDataProvider>();
      return assemble(ctx,
          titleKey: 'Search',
          items: <String>[
            '${data.openRequestsCount} ${_tr(ctx, 'open requests')}',
            '${data.availableDonorsCount} ${_tr(ctx, 'Available Donors')}',
          ]);
    },
    'BloodRequestScreen': (BuildContext ctx) async {
      final BloodDataProvider data = ctx.read<BloodDataProvider>();
      return assemble(ctx,
          titleKey: 'Blood Requests',
          items: <String>[
            for (final BloodRequestModel r
                in data.visibleRequests.take(10))
              _requestLine(r),
          ],
          totalCount: data.visibleRequests.length);
    },
    'BloodDonorScreen': (BuildContext ctx) async {
      final BloodDataProvider data = ctx.read<BloodDataProvider>();
      final List<String> items = <String>[
        for (final d in data.donors.where((d) => d.available).take(8))
          _join(<String>[
            d.name,
            d.bloodGroup,
            if ((d.city ?? '').isNotEmpty) d.city!,
          ]),
      ];
      final int total = data.donors.where((d) => d.available).length;
      return assemble(ctx,
          titleKey: 'Available Donors', items: items, totalCount: total);
    },
    'BloodBanksScreen': (BuildContext ctx) async {
      final List<String> items = <String>[
        for (final b in DirectoryService.bloodBanksFor(null).take(10))
          b.title,
      ];
      return assemble(ctx,
          titleKey: 'Blood banks',
          items: items,
          totalCount:
              DirectoryService.bloodBanksFor(null).length);
    },
    'MyDonationsScreen': (BuildContext ctx) async {
      final List<DonationRecord> donations = await _first(
          DonationService.donationsStream(), const Duration(seconds: 4));
      if (!ctx.mounted) return '';
      return assemble(ctx,
          titleKey: 'My donations',
          items: <String>[
            for (final d in donations.take(8))
              _join(<String>[
                d.requestTitle,
                if ((d.bloodType ?? '').isNotEmpty) d.bloodType!,
              ]),
          ],
          totalCount: donations.length);
    },
    'MyPledgesScreen': (BuildContext ctx) async {
      final docs = await _first(
          PledgeService.myPledgesIndexStream(), const Duration(seconds: 4));
      if (!ctx.mounted) return '';
      final BloodDataProvider data = ctx.read<BloodDataProvider>();
      final List<String> items = <String>[];
      for (final doc in docs.take(8)) {
        final String? requestId = doc.data()['requestId'] as String?;
        final BloodRequestModel? r = requestId == null
            ? null
            : _requestById(data, requestId);
        items.add(r != null ? _requestLine(r) : '');
      }
      return assemble(ctx,
          titleKey: 'My pledges', items: items, totalCount: docs.length);
    },
    'InboxScreen': (BuildContext ctx) async {
      final List<ChatConversation> convos = await _first(
          ChatService.conversationsStream(), const Duration(seconds: 4));
      if (!ctx.mounted) return '';
      return assemble(ctx,
          titleKey: 'Inbox',
          items: <String>[
            for (final cv in convos.take(8))
              _join(<String>[
                cv.name,
                cv.lastMessage,
              ]),
          ],
          totalCount: convos.length);
    },
    'NotificationScreen': (BuildContext ctx) async {
      final List<AppNotification> notes = await _first(
          NotificationService.notificationsStream(),
          const Duration(seconds: 4));
      if (!ctx.mounted) return '';
      return assemble(ctx,
          titleKey: 'Notifications',
          items: <String>[
            for (final n in notes.take(8))
              _join(<String>[n.title, n.subtitle]),
          ],
          totalCount: notes.length);
    },
    'ProfileDetailsScreen': (BuildContext ctx) async {
      final user = ctx.read<UserProvider>().user;
      return assemble(ctx,
          titleKey: 'Profile',
          items: <String>[
            _join(<String>[
              user.name,
              if ((user.bloodGroup ?? '').isNotEmpty)
                user.bloodGroup!,
              if ((user.city ?? '').isNotEmpty) user.city!,
            ]),
          ]);
    },
    'MoreScreen': (BuildContext ctx) async =>
        assemble(ctx, titleKey: 'More', items: const <String>[]),
    'SettingsScreen': (BuildContext ctx) async =>
        assemble(ctx, titleKey: 'Settings', items: const <String>[]),
    'HealthTipsScreen': (BuildContext ctx) async {
      final bool isAr =
          Localizations.localeOf(ctx).languageCode == 'ar';
      try {
        final snap = await FirebaseFirestore.instance
            .collection('health_tips')
            .orderBy('createdAt', descending: true)
            .limit(10)
            .get()
            .timeout(const Duration(seconds: 4));
        if (!ctx.mounted) return '';
        final List<String> items = <String>[
          for (final d in snap.docs)
            (isAr && (d.data()['titleAr'] as String? ?? '').isNotEmpty
                    ? d.data()['titleAr'] as String
                    : d.data()['title'] as String? ??
                ''),
        ];
        return assemble(ctx,
            titleKey: 'Health Tips', items: items,
            totalCount: snap.docs.length);
      } catch (_) {
        if (!ctx.mounted) return '';
        return assemble(ctx, titleKey: 'Health Tips',
            items: const <String>[]);
      }
    },
    'AnnouncementsScreen': (BuildContext ctx) async {
      final bool isAr =
          Localizations.localeOf(ctx).languageCode == 'ar';
      try {
        final snap = await FirebaseFirestore.instance
            .collection('announcements')
            .orderBy('createdAt', descending: true)
            .limit(10)
            .get()
            .timeout(const Duration(seconds: 4));
        if (!ctx.mounted) return '';
        final List<String> items = <String>[
          for (final d in snap.docs)
            (isAr && (d.data()['titleAr'] as String? ?? '').isNotEmpty
                    ? d.data()['titleAr'] as String
                    : d.data()['title'] as String? ??
                ''),
        ];
        return assemble(ctx,
            titleKey: 'Announcements', items: items,
            totalCount: snap.docs.length);
      } catch (_) {
        if (!ctx.mounted) return '';
        return assemble(ctx, titleKey: 'Announcements',
            items: const <String>[]);
      }
    },
    'EmergencyScreen': (BuildContext ctx) async =>
        assemble(ctx, titleKey: 'Emergency', items: const <String>[]),
    'LeaderboardScreen': (BuildContext ctx) async {
      final List<LeaderboardEntry> board = await _first(
          LeaderboardService.monthlyStream(),
          const Duration(seconds: 4));
      if (!ctx.mounted) return '';
      // Honor the same showOnLeaderboard opt-out the screen applies —
      // speaking opted-out names aloud leaks exactly what they hid.
      final List<LeaderboardEntry> visible = board
          .where((LeaderboardEntry e) => e.showOnLeaderboard)
          .toList(growable: false);
      return assemble(ctx,
          titleKey: 'Leaderboard',
          items: <String>[
            for (int i = 0; i < visible.length && i < 8; i++)
              '${i + 1}. ${visible[i].name} — ${visible[i].count}',
          ],
          totalCount: visible.length);
    },
    'BlogScreen': (BuildContext ctx) async => assemble(
        ctx,
        titleKey: 'Blog',
        items: <String>[
          for (final a in ContentService.blogArticles.take(8))
            _tr(ctx, a.title),
        ],
        totalCount: ContentService.blogArticles.length),
    'RecentPostsScreen': (BuildContext ctx) async => assemble(
        ctx,
        titleKey: 'Recent Post',
        items: <String>[
          for (final r in ctx.read<BloodDataProvider>().visibleRequests
              .take(8))
            _requestLine(r),
        ],
        totalCount:
            ctx.read<BloodDataProvider>().visibleRequests.length),
    'BlogArticleScreen': (BuildContext ctx) async =>
        assemble(ctx, titleKey: 'Blog', items: const <String>[]),
    'CampaignsScreen': (BuildContext ctx) async {
      final List<BloodRequestModel> campaigns = ctx
          .read<BloodDataProvider>()
          .visibleRequests
          .where((BloodRequestModel r) => r.isCampaign)
          .toList(growable: false);
      return assemble(ctx,
          titleKey: 'Campaigns',
          items: <String>[
            for (final r in campaigns.take(8)) _requestLine(r),
          ],
          totalCount: campaigns.length);
    },
    'WatchlistScreen': (BuildContext ctx) async {
      final watches = await _first(WatchService.myWatchesStream(),
          const Duration(seconds: 4));
      if (!ctx.mounted) return '';
      return assemble(ctx,
          titleKey: 'Watchlist',
          items: <String>[
            for (final w in watches.take(8))
              _join(<String>[
                if ((w.bloodGroup ?? '').isNotEmpty) w.bloodGroup!,
                if ((w.governorate ?? '').isNotEmpty) w.governorate!,
              ]),
          ],
          totalCount: watches.length);
    },
  };
}
