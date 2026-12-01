import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/theme/bl_theme.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../l10n/app_strings.dart';
import '../../data/models/blood_request_model.dart';
import '../../data/models/pledge_model.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../../../auth/presentation/providers/user_provider.dart';
import '../../../notifications/data/services/app_prefs.dart';
import '../../data/services/blood_data_service.dart';
import '../../data/services/blood_data_provider.dart';
import '../../../notifications/data/services/notification_service.dart';
import '../../data/services/pledge_service.dart';
import '../../data/services/rating_service.dart';
import '../../data/services/thankyou_service.dart';
import '../../../auth/data/services/user_service.dart';
import '../../data/services/watch_service.dart';
import '../../domain/widgets/donation_quiz_dialog.dart';
import '../widgets/user_report_dialog.dart';
import '../../../../core/widgets/bl/bl_button.dart';
import '../../../../core/widgets/bl/bl_card.dart';
import '../../../../core/widgets/bl/bl_chips.dart';
import '../../../../core/widgets/bl/bl_top_bar.dart';
import '../../../donors/presentation/widgets/blood_drop.dart';
import '../../../account/presentation/widgets/user_avatar.dart';
import '../../../chat/presentation/screens/chat_screen.dart';
import '../screens/create_request.dart';
import '../../../account/presentation/screens/settings/widgets/confirmation_dialog.dart';
import '../../../community/presentation/screens/tag_detail_screen.dart';
import '../../../../core/utils/phone_launcher.dart';

/// Post Details — a single blood request (flow screen 16).
///
/// Shows the request title, blood group, hospital, date and city, a short
/// description, tappable #tag chips that open the matching tag-results
/// screen, the contact person (opens a chat with the requester), and the
/// contact phone number (opens the `tel:` dialer). Owners get an
/// Edit / Close- Reopen / Delete manage row; everyone else gets
/// "I can donate".
class PostDetailsScreen extends StatefulWidget {
  const PostDetailsScreen({super.key, this.request});

  /// The request to display. Falls back to a sample entry so the screen can
  /// be opened without data until the backend provides real records.
  final BloodRequestModel? request;

  @override
  State<PostDetailsScreen> createState() => _PostDetailsScreenState();
}

class _PostDetailsScreenState extends State<PostDetailsScreen> {
  /// Stable pledges stream (perf round): created once per request id so
  /// the BloodDataProvider watch above never resubscribes the listener.
  final Map<String, Stream<List<PledgeModel>>> _pledgeStreams =
      <String, Stream<List<PledgeModel>>>{};

  Stream<List<PledgeModel>>? _pledgesStreamFor(String? id) {
    if (id == null || id.isEmpty) return null;
    return _pledgeStreams.putIfAbsent(
        id, () => PledgeService.pledgesStream(id));
  }

  /// Requests older than the provider's newest-300 stream window would
  /// otherwise fall back to stale `widget.request` / sample data. Fetch
  /// the doc directly once and prefer the live stream value when present.
  BloodRequestModel? _remoteRequest;

  /// Once-guard for owner lifecycle actions (close/reopen/delete/
  /// fulfil): repeated taps used to stack confirm dialogs and re-run
  /// markRequestFulfilled — spamming every pledger with notifications.
  bool _actionBusy = false;

  /// Once-guard for the donate pledge flow.
  bool _pledging = false;

  /// Once-guard for the quick-watch button.
  bool _watchBusy = false;

  @override
  void initState() {
    super.initState();
    // Stage 3.5: remember this request for Home "Recently Viewed".
    final String? id = widget.request?.id;
    if (id != null && id.isNotEmpty) {
      AppPrefs.addRecentlyViewedId(id);
      context.read<BloodDataProvider>().fetchRequestById(id).then(
        (BloodRequestModel? r) {
          if (mounted && r != null) {
            setState(() => _remoteRequest = r);
          }
        },
      );
    }
  }

  /// True when live pledges reach the requested unit amount.
  bool _pledgesCoverAmount(BloodRequestModel item) {
    final int? requested = int.tryParse(item.amount ?? '');
    return requested != null &&
        requested > 0 &&
        item.pledgedUnits >= requested;
  }

  /// Resolves the LIVE request from the provider so status changes
  /// (close/reopen/delete by the owner) reflect immediately.
  BloodRequestModel _resolveRequest(BuildContext context) {
    final BloodRequestModel base =
        widget.request ?? BloodDataService.fallbackRequest;
    final String? id = base.id;
    if (id != null && id.isNotEmpty) {
      final BloodRequestModel? live =
          context.read<BloodDataProvider>().requestById(id);
      if (live != null) return live;
      if (_remoteRequest != null && _remoteRequest!.id == id) {
        return _remoteRequest!;
      }
    }
    return base;
  }

  bool _canChatWithOwner(BloodRequestModel item) {
    // Expired requests are hidden publicly — no new donation chats.
    if (item.isExpired) return false;
    final String? ownerId = item.ownerId;
    if (ownerId == null || ownerId.isEmpty) return false;
    return ownerId != FirebaseAuth.instance.currentUser?.uid;
  }

  /// Viewers (never the owner) may see the pledge area. Unlike
  /// [_canChatWithOwner] this does NOT exclude expired requests — a user
  /// who pledged before expiry must still be able to cancel.
  bool _canShowPledgeArea(BloodRequestModel item) {
    final String? ownerId = item.ownerId;
    if (ownerId == null || ownerId.isEmpty) return false;
    return ownerId != FirebaseAuth.instance.currentUser?.uid;
  }

  bool _isOwner(BloodRequestModel item) {
    final String? ownerId = item.ownerId;
    return ownerId != null &&
        ownerId.isNotEmpty &&
        ownerId == FirebaseAuth.instance.currentUser?.uid;
  }

  /// Owner lifecycle actions: Close/Reopen + Delete, each confirmed through
  /// the shared confirmation dialog.
  Future<void> _confirmAndRun({
    required String title,
    required String message,
    required String confirmLabel,
    required Future<bool> Function() action,
    bool popOnSuccess = false,
    Future<void> Function()? onSuccess,
  }) async {
    if (_actionBusy) return;
    _actionBusy = true;
    try {
      final bool? ok = await showDialog<bool>(
        context: context,
        builder: (BuildContext dialogContext) => SettingsConfirmationDialog(
          title: t(dialogContext, title),
          message: t(dialogContext, message),
          leftLabel: t(dialogContext, 'Cancel'),
          rightLabel: t(dialogContext, confirmLabel),
          onLeft: () => Navigator.of(dialogContext).pop(false),
          onRight: () => Navigator.of(dialogContext).pop(true),
        ),
      );
      if (ok != true || !mounted) return;
      final bool done = await action();
      if (!mounted) return;
      if (!done) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t(context, 'Something went wrong. Try again.'))),
        );
        return;
      }
      if (popOnSuccess) {
        Navigator.of(context).maybePop();
      }
      await onSuccess?.call();
    } finally {
      _actionBusy = false;
    }
  }

  void _closeOrReopen(BloodRequestModel item) {
    // Reopen is only valid from 'closed' — a fulfilled request must
    // never go back to open.
    if (!item.isOpen && item.status != 'closed') return;
    final bool closing = item.isOpen;
    _confirmAndRun(
      title: closing ? 'Close request' : 'Reopen request',
      message: closing
          ? 'Close this request? It will be hidden from other users.'
          : 'Reopen this request? It will be visible to everyone again.',
      confirmLabel: closing ? 'Close' : 'Reopen',
      action: () => context.read<BloodDataProvider>().setRequestStatus(
            item.id ?? '',
            closing ? 'closed' : 'open',
          ),
    );
  }

  void _deleteRequest(BloodRequestModel item) {
    _confirmAndRun(
      title: 'Delete request',
      message: 'Delete this request permanently? This cannot be undone.',
      confirmLabel: 'Delete',
      popOnSuccess: true,
      action: () => context.read<BloodDataProvider>().deleteRequest(item),
    );
  }

  /// "I can donate" = a real pledge: writes the pledge doc, bumps the
  /// request's `pledgedUnits`, notifies the owner, then opens the chat
  /// (existing behaviour). If the user already pledged, the button shows
  /// their status and offers cancel-with-confirmation instead.
  Future<void> _onICanDonate(BloodRequestModel item) async {
    // Once-guard: the pledge stream may not have emitted yet, so the
    // button still shows "I can donate" for an already-pledged user —
    // a second call would re-notify the owner.
    if (_pledging) return;
    _pledging = true;
    try {
      await _onICanDonateInner(item);
    } finally {
      _pledging = false;
    }
  }

  Future<void> _onICanDonateInner(BloodRequestModel item) async {
    final String? requestId = item.id;
    final String? ownerId = item.ownerId;
    final String? myUid = FirebaseAuth.instance.currentUser?.uid;
    if (requestId == null ||
        requestId.isEmpty ||
        ownerId == null ||
        ownerId.isEmpty ||
        myUid == null) {
      return;
    }
    // Defense in depth: pledges exist only on open, non-expired
    // requests (PledgeService.pledge enforces the same).
    if (!item.isOpen || item.isExpired) return;
    final UserProvider userProvider = context.read<UserProvider>();
    // T3.3: a passed quiz is remembered per (user, request) — the dialog
    // is not shown again for the same request, while a failed or
    // cancelled attempt is simply retaken next time.
    final String quizKey = 'quiz_passed_${myUid}_$requestId';
    Map<String, String>? quiz = _loadPassedQuiz(quizKey);
    if (quiz == null) {
      // T3: pre-donation readiness quiz gates every pledge. Any risk
      // answer blocks with a respectful explanation; a passed result is
      // stored on the pledge doc for the requester to see.
      quiz = await DonationQuizDialog.show(
          context, age: userProvider.user.age);
      if (!mounted || quiz == null) return;
      if (!DonationQuizDialog.isPassed(quiz)) {
        await showDialog<void>(
          context: context,
          builder: (BuildContext dialogContext) => AlertDialog(
            backgroundColor: context.bl.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(BlTheme.radiusCard),
            ),
            title: Text(
              t(dialogContext, 'Not eligible right now'),
              style: Theme.of(dialogContext)
                  .textTheme
                  .titleMedium
                  ?.copyWith(color: context.bl.ink),
            ),
            content: Text(
              t(dialogContext,
                  'Based on your answers, you may not be eligible to donate at this time. Please consult a doctor before donating — your safety comes first.'),
              style: Theme.of(dialogContext)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: context.bl.inkMuted),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(t(dialogContext, 'OK')),
              ),
            ],
          ),
        );
        return;
      }
      // Passed — remember for this request so the quiz is not repeated.
      AppPrefs.setRawString(quizKey, jsonEncode(quiz));
    }
    final String myName = userProvider.user.name;
    final String displayName =
        myName.trim().isEmpty ? 'Someone' : myName.trim();
    final ({bool success, bool created}) pledged =
        await PledgeService.pledge(
      request: item,
      name: displayName,
      quizAnswers: quiz,
      // avatarUrl intentionally omitted: pledges render through
      // RemoteUserAvatar (live users-doc read) so base64 avatars never
      // get duplicated into pledge documents.
    );
    if (!pledged.success || !mounted) return;
    // Only a genuinely NEW pledge notifies the owner — an already-
    // pledged re-entry (stale stream, double-tap) must not spam.
    if (pledged.created) {
      unawaited(NotificationService.notify(
        userId: ownerId,
        type: 'donate-offer',
        title: 'Donation offer',
        body:
            '$displayName pledged to donate for your request "${item.title}".',
        senderId: myUid,
        senderName: displayName,
        requestId: item.id,
      ));
    }
    if (!mounted) return;
    AppNavigator.push(
      context,
      ChatScreen(
        otherUserId: ownerId,
        otherName:
            item.contactName ?? item.ownerName ?? t(context, 'User'),
      ),
    );
  }

  /// Cancels the current user's pledge after confirmation.
  Future<void> _cancelPledge(BloodRequestModel item) async {
    final String? requestId = item.id;
    if (requestId == null || requestId.isEmpty) return;
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => SettingsConfirmationDialog(
        title: t(dialogContext, 'Cancel pledge'),
        message: t(dialogContext,
            'Cancel your pledge to donate? The requester will see the update.'),
        leftLabel: t(dialogContext, 'Back'),
        rightLabel: t(dialogContext, 'Cancel pledge'),
        onLeft: () => Navigator.of(dialogContext).pop(false),
        onRight: () => Navigator.of(dialogContext).pop(true),
      ),
    );
    if (ok != true || !mounted) return;
    final bool done = await PledgeService.cancelPledge(requestId);
    if (!mounted) return;
    if (!done) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t(context, 'Something went wrong. Try again.'))),
      );
    }
  }

  /// Owner marks the request fulfilled: donation records + thank-you
  /// notifications are written for every pledger.
  void _markFulfilled(BloodRequestModel item) {
    _confirmAndRun(
      title: 'Mark fulfilled',
      message:
          'Mark this request as fulfilled? Every pledger gets a donation record and a thank-you notification.',
      confirmLabel: 'Mark fulfilled',
      action: () => context
          .read<BloodDataProvider>()
          .markRequestFulfilled(
            item,
            onPartialFailure: (List<String> names) {
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(
                  '${t(context, 'Fulfilled, but records failed for:')} '
                  '${names.join(', ')}',
                ),
              ));
            },
          ),
      // T3: right after fulfilment, prompt a rating for every pledger
      // who has not been rated yet on this request.
      onSuccess: () => _promptRatingsAfterFulfil(item),
    );
  }

  /// T3: sequentially offers the owner a rating dialog for each pledger
  /// not yet rated on this request. Skipping (Cancel) moves to the next.
  Future<void> _promptRatingsAfterFulfil(
      BloodRequestModel item) async {
    final String? requestId = item.id;
    if (requestId == null || requestId.isEmpty || !mounted) return;
    final List<PledgeModel> pledges =
        await PledgeService.listPledges(requestId);
    if (!mounted) return;
    final Set<String> rated =
        await RatingService.myRatingsStream(requestId).first;
    if (!mounted) return;
    for (final PledgeModel pledge in pledges) {
      if (rated.contains(pledge.uid)) continue;
      if (!mounted) return;
      await _ratePledger(item, pledge);
      // Re-read so a rating submitted in this loop is never re-prompted.
      rated.addAll(
          await RatingService.myRatingsStream(requestId).first);
    }
  }

  /// Opens the pledges list (avatar, name, date) for this request.
  /// On a fulfilled request the owner also gets a "Say thanks" action
  /// per pledger (F7 thank-you wall).
  void _showPledges(List<PledgeModel> pledges, BloodRequestModel item) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final String languageCode =
        Localizations.localeOf(context).languageCode;
    final bool canThank =
        _isOwner(item) && item.status == 'fulfilled' && item.id != null;
    // T5: on an open request the owner can confirm pledger arrivals.
    final bool canTrack = _isOwner(item) && item.isOpen && item.id != null;
    // Perf round: hoist both dialog streams OUT of the builders — the
    // inner StreamBuilder used to recreate its stream on every outer
    // emission (same resubscribe flicker as the chat screen had).
    final Stream<List<ThankYou>>? thanksStream = canThank
        ? ThankYouService.forRequestStream(item.id!)
        : null;
    final Stream<Set<String>>? ratingsStream = canThank
        ? RatingService.myRatingsStream(item.id!)
        : null;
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
                  '${t(dialogContext, 'Pledges')} (${pledges.length})',
                  style: tt.titleMedium?.copyWith(
                    color: c.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: canThank
                      ? StreamBuilder<List<ThankYou>>(
                          stream: thanksStream,
                          builder: (BuildContext context,
                              AsyncSnapshot<List<ThankYou>> thanksSnap) {
                            final Set<String> thanked = <String>{
                              for (final ThankYou ty in
                                  thanksSnap.data ?? const <ThankYou>[])
                                ty.donorUid,
                            };
                            return StreamBuilder<Set<String>>(
                              stream: ratingsStream,
                              builder: (BuildContext context,
                                  AsyncSnapshot<Set<String>> ratedSnap) {
                                return _pledgesList(
                                  context: context,
                                  pledges: pledges,
                                  languageCode: languageCode,
                                  thanked: thanked,
                                  rated: ratedSnap.data ??
                                      const <String>{},
                                  onRate: (PledgeModel p) =>
                                      _ratePledger(item, p),
                                  item: item,
                                  canTrack: canTrack,
                                );
                              },
                            );
                          },
                        )
                      : _pledgesList(
                          context: context,
                          pledges: pledges,
                          languageCode: languageCode,
                          item: item,
                          canTrack: canTrack,
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Pledger rows shared by the pledges dialog. When [thanked] is
  /// provided (owner on a fulfilled request) each row gets a thank-you
  /// action or a "thanked" mark.
  Widget _pledgesList({
    required BuildContext context,
    required List<PledgeModel> pledges,
    required String languageCode,
    Set<String>? thanked,
    Set<String>? rated,
    void Function(PledgeModel pledge)? onRate,
    BloodRequestModel? item,
    bool canTrack = false,
  }) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    // One existence check per pledger per build — a fresh future inside
    // itemBuilder fired a Firestore get() for EVERY row on EVERY rebuild
    // (and the nested stream builders multiplied the reads).
    final Map<String, Future<bool>> existsFutures =
        <String, Future<bool>>{
      for (final PledgeModel p in pledges)
        p.uid: UserService.userExists(p.uid),
    };
    return ListView.separated(
      shrinkWrap: true,
      itemCount: pledges.length,
      separatorBuilder: (_, _) => Divider(height: 1, color: c.divider),
      itemBuilder: (BuildContext context, int i) {
        final PledgeModel p = pledges[i];
        final String when = p.createdAt == null
            ? ''
            : formatDateLocalized(p.createdAt!, languageCode);
        // Deleted accounts keep their pledge doc (history is preserved)
        // but render as "Deleted user" with no stale name/avatar.
        return FutureBuilder<bool>(
          future: existsFutures[p.uid],
          builder: (BuildContext context, AsyncSnapshot<bool> exists) {
            final bool deleted = exists.data == false;
            final bool isThanked = thanked?.contains(p.uid) ?? false;
            final bool isRated = rated?.contains(p.uid) ?? false;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: deleted
                      ? null
                      : RemoteUserAvatar(userId: p.uid, size: 40),
                  title: Text(
                    deleted || p.name.isEmpty
                        ? t(context, deleted ? 'Deleted user' : 'Donor')
                        : p.name,
                    style: tt.bodyLarge?.copyWith(color: c.ink),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    <String>[
                      if (when.isNotEmpty) when,
                      // T3: the owner sees the pledger's quiz outcome.
                      if (p.quizPassed == true)
                        t(context, 'Quiz: eligible'),
                      // T5: live on-my-way status with the time it was set.
                      if (p.arrived)
                        t(context, 'Arrived')
                      else if (p.onMyWay)
                        '${t(context, 'On the way')}${p.onMyWayAt == null ? '' : ' · ${_hm(p.onMyWayAt!)}'}',
                    ].join(' · '),
                    style: tt.bodySmall?.copyWith(color: c.hint),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: thanked == null
                      ? null
                      : isThanked
                          ? Icon(Icons.favorite,
                              size: 18, color: c.crimson)
                          : TextButton(
                              onPressed: () => _postThanks(item!, p),
                              child: Text(
                                t(context, 'Say thanks'),
                                style: tt.labelMedium?.copyWith(
                                  color: c.crimson,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                ),
                // T5: owner confirms arrival — stamps the pledge and
                // increments the request's collectedUnits once.
                if (canTrack &&
                    item != null &&
                    p.onMyWay &&
                    !p.arrived &&
                    !deleted)
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton.icon(
                      onPressed: () => PledgeService.confirmArrival(
                          item.id!, p),
                      icon: Icon(Icons.where_to_vote_outlined,
                          size: 16, color: c.crimson),
                      label: Text(
                        t(context, 'Confirm arrival'),
                        style: tt.labelMedium?.copyWith(
                          color: c.crimson,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                // T2: owner on a fulfilled request can rate each pledger
                // (1-5 stars + optional comment), once per request.
                if (thanked != null && onRate != null && !deleted)
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton.icon(
                      onPressed: isRated ? null : () => onRate(p),
                      icon: Icon(
                        isRated
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        size: 16,
                        color: isRated ? c.amber : c.hint,
                      ),
                      label: Text(
                        isRated
                            ? t(context, 'Rated')
                            : t(context, 'Rate'),
                        style: tt.labelMedium?.copyWith(
                          color: isRated ? c.hint : c.crimson,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  /// Owner writes a thank-you note for one pledger (F7). The note feeds
  /// both this dialog's "thanked" state and the global Thank-you Wall.
  Future<void> _postThanks(
      BloodRequestModel item, PledgeModel pledge) async {
    final TextEditingController ctrl = TextEditingController();
    final bool? sent = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        final BlColors c = context.bl;
        final TextTheme tt = Theme.of(context).textTheme;
        return AlertDialog(
          backgroundColor: c.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(BlTheme.radiusCard),
          ),
          title: Text(
            t(dialogContext, 'Say thanks'),
            style: tt.titleMedium?.copyWith(color: c.ink),
          ),
          content: TextField(
            controller: ctrl,
            maxLines: 3,
            maxLength: 280,
            decoration: InputDecoration(
              hintText: t(dialogContext, 'Write a thank-you note'),
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(t(dialogContext, 'Cancel')),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(t(dialogContext, 'Send')),
            ),
          ],
        );
      },
    );
    // Dispose on EVERY path — cancel, unmount, or success.
    if (sent != true || !mounted) {
      ctrl.dispose();
      return;
    }
    final bool ok = await ThankYouService.postThanks(
      request: item,
      pledge: pledge,
      message: ctrl.text,
    );
    ctrl.dispose();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok
          ? t(context, 'Thank-you note posted')
          : t(context, 'Could not post the note. Try again.')),
    ));
  }

  /// T3.3: stored passing quiz answers for a (user, request) pair, or
  /// null when the quiz was never passed / the blob is unreadable.
  Map<String, String>? _loadPassedQuiz(String key) {
    final String? raw = AppPrefs.rawString(key);
    if (raw == null) return null;
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return decoded.map(
          (Object? k, Object? v) => MapEntry('$k', '$v'));
    } catch (_) {
      return null;
    }
  }

  /// T2: owner rates a pledger on a fulfilled request — 1-5 stars plus
  /// an optional short comment. One rating per request per donor.
  Future<void> _ratePledger(
      BloodRequestModel item, PledgeModel pledge) async {
    int stars = 0;
    final TextEditingController commentCtrl = TextEditingController();
    final bool? sent = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        final BlColors c = context.bl;
        final TextTheme tt = Theme.of(context).textTheme;
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setDlg) => AlertDialog(
            backgroundColor: c.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(BlTheme.radiusCard),
            ),
            title: Text(
              '${t(ctx, 'Rate')} ${pledge.name}',
              style: tt.titleMedium?.copyWith(color: c.ink),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    for (int i = 1; i <= 5; i++)
                      Semantics(
                        button: true,
                        label: '${t(ctx, 'Rate')} $i',
                        child: IconButton(
                          onPressed: () => setDlg(() => stars = i),
                          icon: Icon(
                            i <= stars
                                ? Icons.star_rounded
                                : Icons.star_border_rounded,
                            size: 32,
                            color: i <= stars ? c.amber : c.hint,
                          ),
                        ),
                      ),
                  ],
                ),
                TextField(
                  controller: commentCtrl,
                  maxLines: 2,
                  maxLength: 200,
                  decoration: InputDecoration(
                    hintText: t(ctx, 'Add a short comment (optional)'),
                  ),
                ),
              ],
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(t(ctx, 'Cancel')),
              ),
              TextButton(
                onPressed: stars == 0
                    ? null
                    : () => Navigator.of(ctx).pop(true),
                child: Text(t(ctx, 'Send')),
              ),
            ],
          ),
        );
      },
    );
    final int chosen = stars;
    final String commentText = commentCtrl.text;
    commentCtrl.dispose();
    if (sent != true || chosen == 0 || !mounted) return;
    final bool ok = await RatingService.submitRating(
      request: item,
      pledge: pledge,
      stars: chosen,
      comment: commentText,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok
          ? t(context, 'Rating submitted')
          : t(context, 'Could not submit the rating. Try again.')),
    ));
  }

  /// F15: system share sheet with a prefilled blood-request message.
  void _shareRequest(BuildContext context, BloodRequestModel item) {
    final List<String> parts = <String>[
      '🩸 ${t(context, 'Blood needed')}',
      '${item.bloodType} — ${item.title}',
      if ((item.amount ?? '').isNotEmpty)
        '${t(context, 'Amount')}: ${item.amount}',
      if ((item.hospitalName ?? '').isNotEmpty)
        '${t(context, 'Hospital')}: ${item.hospitalName}',
      if ((item.city ?? '').isNotEmpty)
        '${t(context, 'City')}: ${item.city}',
      if ((item.phone ?? '').isNotEmpty)
        '${t(context, 'Mobile')}: ${item.phone}',
    ];
    SharePlus.instance.share(ShareParams(text: parts.join('\n')));
  }

  /// Reports this request for moderation — the reports doc carries
  /// `requestId` so reviewers can find the flagged post.
  Future<void> _reportRequest(
      BuildContext context, BloodRequestModel item) async {
    final bool? sent = await UserReportDialog.show(
      context,
      reportedId: item.ownerId ?? item.id ?? '',
      reportedName: item.ownerName ?? item.contactName,
      requestId: item.id,
    );
    if (!context.mounted || sent != true) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(t(context, 'Report submitted. Thank you.')),
    ));
  }

  /// One-tap watch for future requests of the same blood group + city.
  Future<void> _quickWatch(
      BuildContext context, BloodRequestModel item) async {
    // addWatch dedupes server-side but is check-then-add — a fast
    // double-tap can slip two docs through before either commits.
    if (_watchBusy) return;
    _watchBusy = true;
    try {
      final bool ok = await WatchService.addWatch(
        bloodGroup: item.bloodType,
        governorate: item.city,
        urgentOnly: false,
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t(
          context,
          ok ? 'Watch added' : 'Something went wrong. Try again.',
        )),
      ));
    } finally {
      _watchBusy = false;
    }
  }

  /// Full-screen viewer for the request's medical report photos.
  void _openReportViewer(
      BuildContext context, List<String> urls, int initial) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => _ReportPhotoViewer(urls: urls, initialIndex: initial),
    ));
  }

  @override
  Widget build(BuildContext context) {
    // Watch the provider so owner status changes rebuild this screen.
    context.watch<BloodDataProvider>();
    final BloodRequestModel item = _resolveRequest(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BlTopBar(title: t(context, 'Post Details')),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                children: <Widget>[
                  _RequestHeader(item: item),
                  if (_isOwner(item) && !item.isOpen) ...<Widget>[
                    const SizedBox(height: 10),
                    _OwnerStatusChip(item: item),
                  ],
                  if (item.description != null &&
                      item.description!.trim().isNotEmpty) ...<Widget>[
                    const SizedBox(height: 20),
                    _SectionTitle(t(context, 'Description')),
                    const SizedBox(height: 8),
                    Text(
                      item.description!,
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: context.bl.inkMuted),
                    ),
                  ],
                  if (item.reportImageUrls.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 20),
                    _SectionTitle(t(context, 'Medical report')),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 96,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: item.reportImageUrls.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(width: 8),
                        itemBuilder: (BuildContext context, int i) {
                          final String url = item.reportImageUrls[i];
                          return GestureDetector(
                            onTap: () => _openReportViewer(
                                context, item.reportImageUrls, i),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(
                                url,
                                width: 96,
                                height: 96,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Container(
                                  width: 96,
                                  height: 96,
                                  color: context.bl.surface,
                                  child: Icon(Icons.broken_image,
                                      color: context.bl.hint),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                  if (item.tags.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 20),
                    _SectionTitle(t(context, 'Tags')),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        for (final String tag in item.tags)
                          BlTagChip(
                            label: tag,
                            onTap: () => AppNavigator.push(
                              context,
                              TagDetailScreen(tag: tag),
                            ),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 20),
                  _SectionTitle(t(context, 'Contact')),
                  const SizedBox(height: 4),
                  BlCard(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 4),
                    child: StreamBuilder<List<PledgeModel>>(
                      stream: _pledgesStreamFor(item.id),
                      builder: (BuildContext context,
                          AsyncSnapshot<List<PledgeModel>> snap) {
                        final List<PledgeModel> pledges =
                            snap.data ?? const <PledgeModel>[];
                        final int? requested =
                            int.tryParse(item.amount ?? '');
                        final String? pledgeProgress = pledges.isEmpty
                            ? null
                            : (requested != null && requested > 0
                                ? '${pledges.length}/$requested ${t(context, 'units pledged')}'
                                : '${pledges.length} ${t(context, 'people pledged to donate')}');
                        return Column(
                          children: <Widget>[
                            BlListRow(
                              title: item.contactName ??
                                  t(context, 'Contact person'),
                              // The request owner's real photo when we
                              // have their uid; generic icon otherwise.
                              leading: (item.ownerId?.isNotEmpty ?? false)
                                  ? RemoteUserAvatar(
                                      userId: item.ownerId,
                                      size: 28,
                                    )
                                  : Icon(Icons.person_outline,
                                      size: 20, color: context.bl.hint),
                              // Chat Now with the request's owner (skipped on own posts).
                              onTap: _canChatWithOwner(item)
                                  ? () => AppNavigator.push(
                                        context,
                                        ChatScreen(
                                          otherUserId: item.ownerId,
                                          otherName: item.contactName ??
                                              item.ownerName ??
                                              t(context, 'User'),
                                        ),
                                      )
                                  : null,
                              showChevron: false,
                            ),
                            BlListRow(
                              title: item.phone ??
                                  t(context, 'No phone number'),
                              leading: Icon(Icons.phone_outlined,
                                  size: 20, color: context.bl.hint),
                              onTap: item.phone == null
                                  ? null
                                  : () =>
                                      launchPhoneDialer(context, item.phone!),
                              showChevron: false,
                            ),
                            if (pledges.isNotEmpty)
                              BlListRow(
                                title:
                                    '${pledges.length} ${t(context, 'people pledged to donate')}',
                                subtitle: pledgeProgress,
                                leading: Icon(
                                    Icons.volunteer_activism_outlined,
                                    size: 20,
                                    color: context.bl.crimson),
                                // Pledger names/avatars are owner-only —
                                // viewers see the count row but cannot
                                // open the names dialog.
                                onTap: _isOwner(item)
                                    ? () => _showPledges(pledges, item)
                                    : null,
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 20),
                  BlButton(
                    label: t(context, 'Share request'),
                    icon: Icons.share_outlined,
                    variant: BlButtonVariant.secondary,
                    onPressed: () => _shareRequest(context, item),
                  ),
                  // Report a request (viewer only — never your own post).
                  if (!_isOwner(item) &&
                      (item.ownerId?.isNotEmpty ?? false)) ...<Widget>[
                    const SizedBox(height: 4),
                    Center(
                      child: TextButton(
                        onPressed: () => _reportRequest(context, item),
                        child: Text(
                          t(context, 'Report'),
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: context.bl.hint),
                        ),
                      ),
                    ),
                  ],
                  // Quick watch: viewers of an OPEN request can get
                  // notified about future requests for the same group.
                  if (!_isOwner(item) && item.isOpen) ...<Widget>[
                    const SizedBox(height: 10),
                    BlButton(
                      label:
                          '${t(context, 'Notify me about')} ${item.bloodType} ${t(context, 'requests')}',
                      icon: Icons.notifications_active_outlined,
                      variant: BlButtonVariant.secondary,
                      height: 40,
                      onPressed: () => _quickWatch(context, item),
                    ),
                  ],
                  if (_isOwner(item)) ...<Widget>[
                    const SizedBox(height: 20),
                    // Owner management row: Edit + Close/Reopen + Delete.
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: BlButton(
                            label: t(context, 'Edit'),
                            variant: BlButtonVariant.secondary,
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => CreateRequestScreen(
                                      request: item),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        // Reopen only exists for 'closed' — fulfilled
                        // requests keep their final state.
                        if (item.isOpen || item.status == 'closed') ...<Widget>[
                          Expanded(
                            child: BlButton(
                              label: item.isOpen
                                  ? t(context, 'Close')
                                  : t(context, 'Reopen'),
                              variant: BlButtonVariant.secondary,
                              onPressed: () => _closeOrReopen(item),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: BlButton(
                            label: t(context, 'Delete'),
                            variant: BlButtonVariant.secondary,
                            onPressed: () => _deleteRequest(item),
                          ),
                        ),
                      ],
                    ),
                    if (item.isOpen) ...<Widget>[
                      const SizedBox(height: 10),
                      // Persistent owner nudge: once pledges cover the
                      // requested amount the owner is told — every visit —
                      // that the request can be marked fulfilled.
                      if (_pledgesCoverAmount(item)) ...<Widget>[
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: context.bl.badgeUrgentBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: context.bl.badgeUrgentFg
                                  .withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            children: <Widget>[
                              Icon(Icons.volunteer_activism_outlined,
                                  size: 18,
                                  color: context.bl.badgeUrgentFg),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  t(context,
                                      'Pledged units cover the requested amount — mark this request fulfilled.'),
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: context.bl.badgeUrgentFg,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      BlButton(
                        label: t(context, 'Mark fulfilled'),
                        onPressed: () => _markFulfilled(item),
                      ),
                    ],
                  ] else if (_canShowPledgeArea(item)) ...<Widget>[
                    const SizedBox(height: 20),
                    _DonatePledgeButton(
                      request: item,
                      onDonate: () => _onICanDonate(item),
                      onCancel: () => _cancelPledge(item),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context)
          .textTheme
          .titleSmall
          ?.copyWith(
            color: context.bl.ink,
            fontWeight: FontWeight.w800,
          ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

class _RequestHeader extends StatelessWidget {
  const _RequestHeader({required this.item});

  final BloodRequestModel item;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final String? neededByLabel =
        item.dateLabel(Localizations.localeOf(context).languageCode);
    final String? amountLabel = _amountLabel(context, item.amount);

    Widget meta(IconData icon, String text) => Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            children: <Widget>[
              Icon(icon, size: 15, color: c.crimson),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  text,
                  style: tt.bodySmall?.copyWith(color: c.inkMuted),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        );

    return BlCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          BloodDrop(
            width: 44,
            height: 56,
            color: c.crimson,
            label: item.bloodType,
            labelStyle: tt.labelMedium?.copyWith(
              color: c.onPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        item.title,
                        style: tt.titleMedium?.copyWith(
                          color: c.ink,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (item.isUrgent) ...<Widget>[
                      const SizedBox(width: 8),
                      const BlBadge(kind: BlBadgeKind.urgent),
                    ],
                    // T9: hospital-issued requests carry a verified chip.
                    if (item.isHospital) ...<Widget>[
                      const SizedBox(width: 8),
                      BlBadge(
                        kind: BlBadgeKind.verified,
                        label: t(context, 'HOSPITAL'),
                      ),
                    ],
                    // T11: open request past its needed-by date.
                    if (item.isPastDue) ...<Widget>[
                      const SizedBox(width: 8),
                      BlBadge(
                        kind: BlBadgeKind.neutral,
                        label: t(context, 'Expired'),
                      ),
                    ],
                  ],
                ),
                // F19: live countdown to the needed-by deadline.
                if (item.isUrgent && item.neededBy != null) ...<Widget>[
                  const SizedBox(height: 8),
                  UrgentCountdownChip(neededBy: item.neededBy!),
                ],
                if (item.hospitalName != null)
                  meta(Icons.local_hospital_outlined, item.hospitalName!),
                if (amountLabel != null)
                  meta(Icons.water_drop_outlined, amountLabel),
                if (neededByLabel != null)
                  meta(Icons.calendar_month_outlined, neededByLabel),
                if (item.city != null)
                  meta(Icons.location_on_outlined, item.city!),
                // T15: donor groups compatible with the requested group.
                ..._compatibilityStrip(context, item.bloodType),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// T15: small strip of donor blood groups compatible with [recipient].
  List<Widget> _compatibilityStrip(
      BuildContext context, String? recipient) {
    final String group = recipient?.trim() ?? '';
    final int index =
        BloodDataService.compatibilityGroups.indexOf(group);
    if (index < 0) return const <Widget>[];
    final List<String> donors =
        BloodDataService.compatibleDonors[index];
    if (donors.isEmpty) return const <Widget>[];
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return <Widget>[
      const SizedBox(height: 10),
      Wrap(
        spacing: 6,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          Text(
            '${t(context, 'Compatible donors')}:',
            style: tt.bodySmall?.copyWith(color: c.hint),
          ),
          for (final String donor in donors)
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: c.primarySoft,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                donor,
                style: tt.labelSmall?.copyWith(
                  color: c.crimson,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
        ],
      ),
    ];
  }
}

/// 'HH:mm' for the on-my-way chip — always LTR regardless of locale.
String _hm(DateTime dt) =>
    '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

String? _amountLabel(BuildContext context, String? amount) {
  final String value = amount?.trim() ?? '';
  if (value.isEmpty) return null;
  final int? n = int.tryParse(value);
  final String unit = n == 1 ? t(context, 'unit') : t(context, 'units');
  return '$value $unit';
}

/// "I can donate" button that reflects the live pledge state: primary
/// "I can donate" when unpledged, a status line + secondary "Cancel
/// pledge" once the user has pledged.
class _DonatePledgeButton extends StatefulWidget {
  const _DonatePledgeButton({
    required this.request,
    required this.onDonate,
    required this.onCancel,
  });

  final BloodRequestModel request;
  final VoidCallback onDonate;
  final VoidCallback onCancel;

  @override
  State<_DonatePledgeButton> createState() => _DonatePledgeButtonState();
}

class _DonatePledgeButtonState extends State<_DonatePledgeButton> {
  /// Stable stream (perf round): the parent screen watches
  /// BloodDataProvider, so a per-build stream used to resubscribe on
  /// every provider emission.
  Stream<PledgeModel?>? _stream;
  String? _streamFor;

  Stream<PledgeModel?> _streamForId(String requestId) {
    if (_streamFor != requestId) {
      _streamFor = requestId;
      _stream = PledgeService.myPledgeStream(requestId);
    }
    return _stream!;
  }

  @override
  Widget build(BuildContext context) {
    final String? requestId = widget.request.id;
    if (requestId == null || requestId.isEmpty) {
      return BlButton(
          label: t(context, 'I can donate'),
          onPressed: widget.onDonate);
    }
    return StreamBuilder<PledgeModel?>(
      stream: _streamForId(requestId),
      builder: (BuildContext context, AsyncSnapshot<PledgeModel?> snap) {
        // While the pledge stream has not emitted yet, snap.data is
        // null — BUT hasData is `data != null`, so an emitted NULL
        // ("no pledge") also reports hasData==false forever and the
        // button stayed dead on every unpledged post. Gate on the
        // connection state instead: only a still-WAITING stream is
        // "unknown". A stream ERROR also falls through to the
        // unpledged UI so the button is never stuck dead.
        final bool streamWaiting = !snap.hasError &&
            (snap.connectionState == ConnectionState.none ||
                snap.connectionState == ConnectionState.waiting);
        if (streamWaiting) {
          if (!widget.request.isOpen || widget.request.isExpired) {
            return const SizedBox.shrink();
          }
          return BlButton(
            label: t(context, 'I can donate'),
            onPressed: null,
          );
        }
        final PledgeModel? mine = snap.data;
        if (mine == null) {
          // Unpledged viewers may pledge ONLY on open, non-expired
          // requests. An expired request with no pledge shows nothing.
          if (!widget.request.isOpen || widget.request.isExpired) {
            return const SizedBox.shrink();
          }
          return BlButton(
            label: t(context, 'I can donate'),
            onPressed: widget.onDonate,
          );
        }
        final BlColors c = context.bl;
        final TextTheme tt = Theme.of(context).textTheme;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              t(context, 'You pledged to donate'),
              style: tt.bodySmall?.copyWith(
                color: c.badgeOpenFg,
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            // T5: one-tap "on my way" toggle, visible while the request
            // is still open. The owner sees the live chip + time.
            if (widget.request.isOpen) ...<Widget>[
              const SizedBox(height: 8),
              BlButton(
                label: mine.onMyWay
                    ? t(context, 'On my way')
                    : t(context, "I'm on my way"),
                variant: mine.onMyWay
                    ? BlButtonVariant.primary
                    : BlButtonVariant.secondary,
                icon: Icons.directions_car_outlined,
                onPressed: () async {
                  // Await + surface failure: the toggle used to be
                  // fire-and-forget, so a rejected write silently
                  // snapped back with zero feedback.
                  final bool ok = await PledgeService.setOnMyWay(
                      requestId, !mine.onMyWay);
                  if (!ok && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content:
                              Text(t(context, 'Could not save. Try again.'))),
                    );
                  }
                },
              ),
            ],
            const SizedBox(height: 8),
            // Cancel only makes sense while the request is still open —
            // on closed/fulfilled/expired requests cancelPledge always
            // fails and the button just produces an error snackbar.
            if (widget.request.isOpen && !widget.request.isExpired)
              BlButton(
                label: t(context, 'Cancel pledge'),
                variant: BlButtonVariant.secondary,
                onPressed: widget.onCancel,
              ),
          ],
        );
      },
    );
  }
}

/// Small status chip shown to the owner on a non-open request.
class _OwnerStatusChip extends StatelessWidget {
  const _OwnerStatusChip({required this.item});

  final BloodRequestModel item;

  @override
  Widget build(BuildContext context) {
    final BlStatus status = item.status == 'fulfilled'
        ? BlStatus.fulfilled
        : item.status == 'closed'
            ? BlStatus.closed
            : item.isExpired
                ? BlStatus.expired
                : BlStatus.open;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: BlStatusChip(status: status),
    );
  }
}

/// Full-screen swipeable viewer for a request's medical report photos.
class _ReportPhotoViewer extends StatefulWidget {
  const _ReportPhotoViewer({required this.urls, required this.initialIndex});

  final List<String> urls;
  final int initialIndex;

  @override
  State<_ReportPhotoViewer> createState() => _ReportPhotoViewerState();
}

class _ReportPhotoViewerState extends State<_ReportPhotoViewer> {
  late final PageController _controller =
      PageController(initialPage: widget.initialIndex);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bl.overlay,
      appBar: AppBar(
        backgroundColor: context.bl.overlay,
        foregroundColor: context.bl.onOverlay,
        title: Text(t(context, 'Medical report')),
      ),
      body: PageView.builder(
        controller: _controller,
        itemCount: widget.urls.length,
        itemBuilder: (BuildContext context, int i) => InteractiveViewer(
          maxScale: 5,
          child: Center(
            child: Image.network(
              widget.urls[i],
              fit: BoxFit.contain,
              loadingBuilder: (_, child, progress) => progress == null
                  ? child
                  : CircularProgressIndicator(
                      color: context.bl.onOverlay),
              errorBuilder: (_, _, _) => Icon(Icons.broken_image,
                  color: context.bl.onOverlay.withValues(alpha: 0.54),
                  size: 48),
            ),
          ),
        ),
      ),
    );
  }
}
