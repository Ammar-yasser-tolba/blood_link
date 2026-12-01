import 'dart:async';
import 'dart:ui' show Locale;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

import '../core/donor_model.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../l10n/app_strings.dart';
import '../models/blood_request_model.dart';
import '../models/pledge_model.dart';
import '../../../notifications/data/services/app_prefs.dart';
import 'blood_data_service.dart';
import 'donation_service.dart';
import 'rating_service.dart';
import '../../../notifications/data/services/notification_service.dart';
import 'pledge_service.dart';
import 'thankyou_service.dart';
import 'watch_service.dart';

/// Firestore-backed source of truth for blood requests and donors.
///
/// Registered in `main.dart` above MaterialApp. Screens `context.watch` this
/// provider so lists update live when Firestore changes. All query helpers
/// mirror the old `BloodDataService` static API but operate on live data.
class BloodDataProvider extends ChangeNotifier {
  BloodDataProvider() {
    _subscribe();
    // Repair pledge counters left +1 by a crash mid-cancel — the
    // pledge_cancels tombstone marks the owed decrement.
    unawaited(PledgeService.sweepOwedDecrements());
    // Repair pledges whose +1 counter write died mid-flight (the UI
    // never re-calls pledge() for an already-pledged request).
    unawaited(PledgeService.sweepUncountedPledges());
    // Repair donation/rating aggregate stamps that died mid-flight —
    // stampFailed results and transport failures leave aggregateCounted
    // unset with no other retry path.
    unawaited(DonationService.sweepUncountedAggregates());
    unawaited(RatingService.sweepUncountedAggregates());
  }

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  List<BloodRequestModel> _requests = const <BloodRequestModel>[];
  List<DonorModel> _donors = const <DonorModel>[];
  int _usersCount = 0;
  bool _requestsLoaded = false;
  bool _donorsLoaded = false;
  bool _usersCountReady = false;
  /// Per-stream error flags: a single global flag used to be cleared by
  /// ANY successful refresh — a dead requests stream looked healthy
  /// whenever donors/users-count happened to succeed.
  bool _requestsFailed = false;
  bool _donorsFailed = false;

  /// T1.4: one-time donor↔user city reconciliation per subscription
  /// cycle — donor entries whose city drifted from the owner's user
  /// document are rewritten to match.
  bool _cityAligned = false;
  final List<StreamSubscription<dynamic>> _subs =
      <StreamSubscription<dynamic>>[];

  List<BloodRequestModel> get requests => _requests;
  List<DonorModel> get donors => _donors;

  /// True once the first requests+donors snapshots and the users count
  /// aggregate arrived — stats tiles show a neutral placeholder until
  /// then.
  bool get statsReady =>
      _requestsLoaded && _donorsLoaded && _usersCountReady;

  int get usersCount => _usersCount;
  int get availableDonorsCount =>
      _donors.where((DonorModel d) => d.available).length;
  int get openRequestsCount =>
      _requests.where((BloodRequestModel r) => r.isOpen).length;
  int get urgentRequestsCount =>
      _requests.where((BloodRequestModel r) => r.isUrgent).length;

  /// True until the first requests+donors snapshots arrive.
  bool get isLoading => !_requestsLoaded || !_donorsLoaded;

  /// True when a Firestore stream failed; lists show a Retry state.
  bool get hasError => _requestsFailed || _donorsFailed;

  /// Re-subscribes all streams (Retry button on error states).
  void retry() {
    for (final StreamSubscription<dynamic> s in _subs) {
      s.cancel();
    }
    _subs.clear();
    _requestsFailed = false;
    _donorsFailed = false;
    _requestsLoaded = false;
    _donorsLoaded = false;
    _usersCountReady = false;
    _cityAligned = false;
    _subscribe();
    // Re-run the repair sweeps too — a transient failure at startup is
    // otherwise only retried on the next app launch.
    unawaited(PledgeService.sweepOwedDecrements());
    unawaited(PledgeService.sweepUncountedPledges());
    unawaited(DonationService.sweepUncountedAggregates());
    unawaited(RatingService.sweepUncountedAggregates());
    notifyListeners();
  }

  /// EVERY streamed request including other users' closed/fulfilled
  /// ones — used by "My pledges" to resolve live status. Public lists
  /// must keep using [visibleRequests].
  List<BloodRequestModel> get allRequests => _requests;

  /// Requests visible to the CURRENT user: all open ones plus their own
  /// closed/fulfilled ones. Every public list must use this.
  /// T10: urgent requests always sort first, then newest — the same
  /// ordering on every screen that lists requests.
  List<BloodRequestModel> get visibleRequests {
    final List<BloodRequestModel> list = _requests
        .where((BloodRequestModel r) =>
            r.visibleTo(FirebaseAuth.instance.currentUser?.uid))
        .toList();
    list.sort(_urgentFirstThenNewest);
    return list;
  }

  /// T10 comparator: urgent before normal, newest first inside each group.
  static int _urgentFirstThenNewest(
      BloodRequestModel a, BloodRequestModel b) {
    if (a.isUrgent != b.isUrgent) return a.isUrgent ? -1 : 1;
    final DateTime? ac = a.createdAt;
    final DateTime? bc = b.createdAt;
    if (ac == null && bc == null) return 0;
    if (ac == null) return 1;
    if (bc == null) return -1;
    return bc.compareTo(ac);
  }

  // Blood-group constants still live in BloodDataService (pure data).
  static List<String> get bloodGroups => BloodDataService.bloodGroups;
  static List<String> get compatibilityGroups =>
      BloodDataService.compatibilityGroups;
  static List<List<String>> get compatibleDonors =>
      BloodDataService.compatibleDonors;
  static bool canDonate(String d, String r) => BloodDataService.canDonate(d, r);

  void _subscribe() {
    // T8: bound the streams — urgent-first ordering still happens
    // client-side in visibleRequests, so the cap only trims the tail.
    _subs.add(_db.collection('requests').orderBy('createdAt', descending: true).limit(300).snapshots().listen(
      (QuerySnapshot<Map<String, dynamic>> snap) {
        _requests = snap.docs
            .map((QueryDocumentSnapshot<Map<String, dynamic>> d) =>
                _requestFromDoc(d))
            .toList();
        _requestsLoaded = true;
        _requestsFailed = false;
        _maybeSendExpiryNudges();
        notifyListeners();
      },
      onError: (Object e) {
        debugPrint('requests stream error: $e');
        _requestsFailed = true;
        _requestsLoaded = true;
        notifyListeners();
      },
    ));
    // orderBy keeps the 1000-doc cap deterministic — without it Firestore
    // returns an arbitrary subset once the collection outgrows the limit.
    // ownerId is required on every donor doc (rules-enforced), so no doc
    // is silently excluded the way a missing createdAt would be.
    _subs.add(_db
        .collection('donors')
        .orderBy('ownerId')
        .limit(1000)
        .snapshots().listen(
      (QuerySnapshot<Map<String, dynamic>> snap) {
        _donors = snap.docs
            .map((QueryDocumentSnapshot<Map<String, dynamic>> d) =>
                _donorFromDoc(d))
            .toList();
        _donorsLoaded = true;
        _donorsFailed = false;
        _maybeAlignDonorCities();
        notifyListeners();
      },
      onError: (Object e) {
        debugPrint('donors stream error: $e');
        _donorsFailed = true;
        _donorsLoaded = true;
        notifyListeners();
      },
    ));
    // T4: the whole `users` collection is NEVER streamed to clients —
    // only the aggregate count feeds the stats tiles.
    unawaited(_refreshUsersCount());
  }

  /// One-shot `count()` aggregate for the users tile. Re-runs on every
  /// (re)subscription so retry() picks up new accounts.
  Future<void> _refreshUsersCount() async {
    try {
      final AggregateQuerySnapshot snap =
          await _db.collection('users').count().get();
      _usersCount = snap.count ?? 0;
      _usersCountReady = true;
      notifyListeners();
    } catch (e) {
      debugPrint('users count failed: $e');
      _usersCountReady = true;
      notifyListeners();
    }
  }

  /// T1.4 one-time alignment: every donor entry's city must equal its
  /// owner's user-document governorate, otherwise supply counts and
  /// scope-filtered results disagree across devices. Runs once the
  /// donors stream has delivered (the users side is a one-shot get);
  /// mismatched docs are rewritten (the donors stream then re-emits the
  /// corrected value).
  void _maybeAlignDonorCities() {
    if (_cityAligned || !_donorsLoaded) return;
    _cityAligned = true;
    unawaited(_alignDonorCities());
  }

  Future<void> _alignDonorCities() async {
    try {
      // Only the CURRENT user's own donor doc may be rewritten — other
      // users' docs are not ours to touch (and rules reject it anyway).
      final String? myUid = FirebaseAuth.instance.currentUser?.uid;
      if (myUid == null) return;
      // The users doc is authoritative for the city.
      final DocumentSnapshot<Map<String, dynamic>> me =
          await _db.collection('users').doc(myUid).get();
      final String? ownerCity =
          (me.data()?['city'] as String?)?.trim();
      // Never erase a stored city with null/empty — only realign when the
      // profile actually has a governorate set.
      if (ownerCity == null || ownerCity.isEmpty) return;
      final DonorModel? mine = _donors
          .where((DonorModel d) => d.ownerId == myUid)
          .firstOrNull;
      if (mine == null) return;
      final String donorCity = (mine.city ?? '').trim();
      if (donorCity.toLowerCase() == ownerCity.toLowerCase()) return;
      // Find the donors doc for this owner and fix its city. Prefer the
      // deterministic donors/{uid} doc — limit(1) on the ownerId query
      // could pick a stale legacy doc and leave the real one wrong.
      DocumentReference<Map<String, dynamic>>? target;
      final DocumentSnapshot<Map<String, dynamic>> main =
          await _db.collection('donors').doc(myUid).get();
      if (main.exists) {
        target = main.reference;
      } else {
        final QuerySnapshot<Map<String, dynamic>> snap = await _db
            .collection('donors')
            .where('ownerId', isEqualTo: myUid)
            .limit(1)
            .get();
        if (snap.docs.isNotEmpty) target = snap.docs.first.reference;
      }
      if (target != null) {
        await target.set(<String, dynamic>{
          'city': ownerCity,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } catch (e) {
      debugPrint('donor city alignment failed: $e');
    }
  }

  @override
  void dispose() {
    for (final StreamSubscription<dynamic> s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  static BloodRequestModel _requestFromDoc(
      QueryDocumentSnapshot<Map<String, dynamic>> d) {
    return _requestFromMap(d.id, d.data());
  }

  static BloodRequestModel _requestFromMap(
      String id, Map<String, dynamic> m) {
    // `as String?` throws on a non-string field (legacy/console-written
    // docs) and kills the WHOLE stream for every user — is-checks
    // degrade the single bad field to null instead.
    String? str(String k) => m[k] is String ? m[k] as String : null;
    bool boolean(String k) => m[k] is bool ? m[k] as bool : false;
    num? number(String k) => m[k] is num ? m[k] as num : null;
    return BloodRequestModel(
      id: id,
      title: str('title') ?? '',
      hospitalName: str('hospitalName'),
      date: _fmtDate(m['date']),
      neededBy: _tsDate(m['neededBy'] ?? m['date']),
      createdAt: _tsDate(m['createdAt']),
      city: str('city'),
      contactName: str('contactName'),
      phone: str('phone'),
      bloodType: str('bloodType') ?? 'O+',
      description: str('description'),
      amount: m['amount']?.toString(),
      tags: m['tags'] is List
              ? (m['tags'] as List).whereType<String>().toList()
              : const <String>[],
      ownerId: str('ownerId'),
      ownerName: str('ownerName'),
      status: str('status') ?? 'open',
      urgency: str('urgency') ?? 'normal',
      requestType: str('requestType') ?? 'public',
      expiryNudgeSent: boolean('expiryNudgeSent'),
      isCampaign: boolean('isCampaign'),
      campaignGoal: _safeIntOrNull(number('campaignGoal')),
      reportImageUrls: m['reportImageUrls'] is List
          ? (m['reportImageUrls'] as List).whereType<String>().toList()
          : const <String>[],
      pledgedUnits: _safeInt(number('pledgedUnits')),
      collectedUnits: _safeInt(number('collectedUnits')),
    );
  }

  static DonorModel _donorFromDoc(
      QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final Map<String, dynamic> m = d.data();
    String? str(String k) => m[k] is String ? m[k] as String : null;
    bool boolean(String k, {bool fallback = true}) =>
        m[k] is bool ? m[k] as bool : fallback;
    num? number(String k) => m[k] is num ? m[k] as num : null;
    return DonorModel(
      id: d.id,
      name: str('name') ?? '',
      phoneNumber: str('phone') ?? '',
      bloodGroup: str('bloodGroup') ?? 'O+',
      city: str('city'),
      ownerId: str('ownerId'),
      available: boolean('available'),
      lastDonationAt: _tsDate(m['lastDonationAt']),
      donationCount: _safeInt(number('donationCount')),
      // Firestore data is unvalidated — only ISO weekdays 1..7 are
      // meaningful downstream (a stray 0/8 would RangeError the card).
      availableDays: m['availableDays'] is List
              ? (m['availableDays'] as List)
                  .whereType<num>()
                  // NaN/Infinity pass `is num` but toInt() throws —
                  // one corrupt element would kill the donors stream.
                  .where((num n) => n.isFinite)
                  .map((num n) => n.toInt())
                  .where((int d) => d >= 1 && d <= 7)
                  .toList()
              : const <int>[],
      availableFrom: _emptyToNull(str('availableFrom')),
      availableTo: _emptyToNull(str('availableTo')),
      ratingSum: _safeInt(number('ratingSum')),
      ratingCount: _safeInt(number('ratingCount')),
    );
  }

  static String? _fmtDate(Object? v) {
    if (v is Timestamp) {
      final DateTime dt = v.toDate();
      return '${dt.day} ${_months[dt.month - 1]} ${dt.year}';
    }
    // Legacy `date` fields are unvalidated — a non-String value used to
    // throw here and kill the whole requests stream (permanent spinner).
    return v is String ? v : null;
  }

  /// Timestamps, ISO strings AND epoch numbers — delegates to the shared
  /// parser so int-epoch docs don't silently parse to null (isPastDue /
  /// expiry nudges / sorting would be wrong for them).
  static DateTime? _tsDate(Object? v) => parseStoredDate(v);

  /// num -> int that survives NaN/Infinity (Firestore num can be
  /// non-finite on console/legacy writes; toInt() would throw inside a
  /// snapshot .map and kill the whole stream).
  static int _safeInt(num? v) =>
      (v != null && v.isFinite) ? v.toInt() : 0;

  static int? _safeIntOrNull(num? v) =>
      (v != null && v.isFinite) ? v.toInt() : null;

  /// Schedule fields are stored as "" when unset — normalize to null.
  static String? _emptyToNull(String? v) =>
      (v == null || v.isEmpty) ? null : v;

  static const List<String> _months = <String>[
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  // ---------------------------------------------------------------------------
  // Queries (same semantics as the old BloodDataService statics)
  // ---------------------------------------------------------------------------

  List<BloodRequestModel> searchRequests(String query) =>
      BloodDataService.searchRequestsIn(visibleRequests, query);

  List<DonorModel> searchDonors(String query) =>
      BloodDataService.searchDonorsIn(donors, query);

  List<BloodRequestModel> searchAll(String query) =>
      BloodDataService.searchAllIn(visibleRequests, donors, query);

  List<BloodRequestModel> requestsByTag(String tag) =>
      BloodDataService.requestsByTagIn(visibleRequests, tag);

  /// [governorate] scopes donor results to one governorate; null/empty
  /// means all of Egypt — same scope rule as the Home supply capsules.
  List<BloodRequestModel> donorResults({
    String? bloodGroup,
    String? governorate,
  }) =>
      BloodDataService.donorResultsFrom(
        donors,
        bloodGroup: bloodGroup,
        governorate: governorate,
      );

  /// Real per-tag request counts — over [visibleRequests] so hidden
  /// (blocked/expired-tail) requests never inflate a tag's count.
  Map<String, int> get _tagCounts {
    final Map<String, int> counts = <String, int>{};
    for (final BloodRequestModel r in visibleRequests) {
      for (final String tag in r.tags) {
        counts[tag] = (counts[tag] ?? 0) + 1;
      }
    }
    return counts;
  }

  /// Tag catalogue with counts computed from REAL requests.
  /// [count] is the raw number — callers localize the label.
  List<({String title, int count})> get allTags {
    return _tagCounts.entries
        .map((MapEntry<String, int> e) => (title: e.key, count: e.value))
        .toList();
  }

  /// The most-used tags by real request count.
  List<String> get bestTags {
    final List<MapEntry<String, int>> entries =
        _tagCounts.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
    return entries.take(3).map((e) => e.key).toList();
  }

  BloodRequestModel? requestById(String? id) {
    if (id == null) return null;
    for (final BloodRequestModel r in requests) {
      if (r.id == id) return r;
    }
    return null;
  }

  /// Direct single-doc fetch for requests older than the newest-300
  /// stream window (or not yet delivered by the snapshot). Returns null
  /// when the doc does not exist.
  Future<BloodRequestModel?> fetchRequestById(String id) async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> snap = await _db
          .collection('requests')
          .doc(id)
          .get();
      if (!snap.exists) return null;
      return _requestFromMap(snap.id, snap.data() ?? const <String, dynamic>{});
    } catch (e) {
      debugPrint('fetchRequestById error: $e');
      return null;
    }
  }

  /// T11: once per own open request whose neededBy has passed, stamp
  /// `expiryNudgeSent` on the doc and send the owner a nudge notification
  /// (close it or mark it fulfilled). Runs on every requests snapshot;
  /// the doc flag makes repeats no-ops.
  /// Reentrancy guard — overlapping requests snapshots must not send
  /// duplicate nudge notifications for the same request.
  bool _nudgesInFlight = false;

  Future<void> _maybeSendExpiryNudges() async {
    final String? uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || _nudgesInFlight) return;
    _nudgesInFlight = true;
    try {
      // The requests stream only holds the newest 300 — old past-due
      // requests would NEVER be nudged. Fetch ALL of the owner's open
      // requests directly (single-field query, bounded per user) and
      // merge with the stream copy, deduped by id.
      final Map<String, BloodRequestModel> candidates =
          <String, BloodRequestModel>{};
      for (final BloodRequestModel r in _requests) {
        if (r.id != null) candidates[r.id!] = r;
      }
      try {
        final QuerySnapshot<Map<String, dynamic>> mine = await _db
            .collection('requests')
            .where('ownerId', isEqualTo: uid)
            .get();
        for (final QueryDocumentSnapshot<Map<String, dynamic>> d
            in mine.docs) {
          candidates.putIfAbsent(d.id, () => _requestFromDoc(d));
        }
      } catch (e) {
        debugPrint('expiry nudge owner query failed: $e');
      }
      for (final BloodRequestModel r in candidates.values) {
        if (r.ownerId != uid ||
            !r.isOpen ||
            r.expiryNudgeSent ||
            r.id == null ||
            !r.isPastDue) {
          continue;
        }
        try {
          // Notify BEFORE stamping: if the app dies between the two
          // writes the nudge is retried on next launch (a rare
          // duplicate beats a permanently lost nudge — the old
          // stamp-first order could lose it forever). NOTE: only
          // 'expiryNudgeSent' is in the owner-update rules allowlist —
          // writing 'expiryNudgedAt' here used to deny the whole
          // update, so the stamp never landed and the nudge retried
          // on every snapshot.
          final bool ar = (AppPrefs.language ?? 'en') == 'ar';
          unawaited(NotificationService.notify(
            userId: uid,
            type: 'expiry',
            title: ar ? 'طلبك تجاوز موعده' : 'Request past its date',
            body: ar
                ? '"${r.title}" تجاوز موعد التبرع المحدد — أغلقه أو حدده كمكتمل.'
                : '"${r.title}" passed its needed-by date — close it or mark it fulfilled.',
            requestId: r.id,
            requestOwnerId: uid,
          ));
          await _db.collection('requests').doc(r.id).set(
              <String, dynamic>{'expiryNudgeSent': true},
              SetOptions(merge: true));
        } catch (e) {
          debugPrint('expiry nudge failed: $e');
        }
      }
    } finally {
      _nudgesInFlight = false;
    }
  }

  // ---------------------------------------------------------------------------
  // Writes
  // ---------------------------------------------------------------------------

  Future<String?> createRequest({
    required String title,
    required String bloodType,
    String? amount,
    String? hospitalName,
    DateTime? date,
    String? city,
    String? contactName,
    String? phone,
    String? description,
    String? ownerName,
    List<String> tags = const <String>[],
    String? urgency,
    bool isCampaign = false,
    int? campaignGoal,
    List<String> reportImageUrls = const <String>[],
    String? requestType,
  }) async {
    final String? ownerId = FirebaseAuth.instance.currentUser?.uid;
    try {
      final DocumentReference<Map<String, dynamic>> ref =
          await _db.collection('requests').add(<String, dynamic>{
        'title': title,
        'bloodType': bloodType,
        'amount': amount,
        'hospitalName': hospitalName,
        'requestType': requestType == 'hospital' ? 'hospital' : 'public',
        'neededBy': date != null ? Timestamp.fromDate(date) : null,
        'city': city,
        // Normalized city key — the notifications rules bind broadcast
        // recipients by comparing this to their user-doc cityKey
        // (raw city spellings differ across Arabic/English aliases).
        'cityKey': BloodDataService.cityKey(city),
        'contactName': contactName,
        'phone': phone,
        'description': description,
        'tags': tags,
        'ownerId': ownerId,
        'ownerName': ownerName,
        'status': 'open',
        'urgency': urgency == 'urgent' ? 'urgent' : 'normal',
        'isCampaign': isCampaign,
        'campaignGoal': isCampaign ? campaignGoal : null,
        'reportImageUrls': reportImageUrls,
        'pledgedUnits': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });
      // Notification for the owner: their request was posted (Stage 8).
      if (ownerId != null) {
        unawaited(NotificationService.notify(
          userId: ownerId,
          type: 'request',
          title: 'Blood Request',
          body: 'Your request "$title" was posted.',
          requestId: ref.id,
          requestOwnerId: ownerId,
        ));
      }
      // Broadcast to users in the request's governorate only.
      unawaited(NotificationService.notifyNewRequestToAll(
        title: title,
        requestId: ref.id,
        requestOwnerId: ownerId,
        excludeUid: ownerId,
        requesterName: ownerName,
        governorate: city,
        type: isCampaign ? 'campaign' : 'request',
      ));
      // Saved-search watches: notify every matching watcher.
      unawaited(WatchService.notifyMatches(
        title: title,
        requestId: ref.id,
        requestOwnerId: ownerId,
        bloodType: bloodType,
        governorate: city,
        isUrgent: urgency == 'urgent',
      ));
      return ref.id;
    } catch (e) {
      debugPrint('createRequest failed: $e');
      return null;
    }
  }

  /// Owner-only lifecycle writes (Post Details manage row / My Requests).
  /// Closing a request also notifies every pledger that their donation
  /// could not be completed.
  Future<bool> setRequestStatus(String requestId, String status) async {
    try {
      await _db
          .collection('requests')
          .doc(requestId)
          .set(<String, dynamic>{
            'status': status,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
      if (status == 'closed') {
        unawaited(_notifyPledgesClosed(requestId));
      }
      // T4.2: once a request is fulfilled or closed, "on my way" is
      // meaningless — reset every pledger's flag automatically.
      if (status != 'open') {
        unawaited(_resetPledgesOnMyWay(requestId));
      }
      return true;
    } catch (e) {
      debugPrint('setRequestStatus failed: $e');
      return false;
    }
  }

  /// T4.2: clears `onMyWay`/`onMyWayAt` on every pledge of a request
  /// that just left the open state (fulfilled or closed). Best-effort —
  /// the owner is permitted these two fields by firestore.rules.
  Future<void> _resetPledgesOnMyWay(String requestId) async {
    try {
      final QuerySnapshot<Map<String, dynamic>> snap = await _db
          .collection('requests')
          .doc(requestId)
          .collection('pledges')
          .get();
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
          in snap.docs) {
        if (doc.data()['onMyWay'] != true) continue;
        await doc.reference.set(<String, dynamic>{
          'onMyWay': false,
          'onMyWayAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } catch (e) {
      debugPrint('reset onMyWay failed: $e');
    }
  }

  /// Tells every pledger on [requestId] that the owner closed the request
  /// before their donation could be completed. Best-effort.
  Future<void> _notifyPledgesClosed(String requestId) async {
    try {
      // requestById only searches the newest-300 window — for older
      // requests it returns null and requestOwnerId:null makes the
      // rules deny every 'request-closed' notification. Fetch the doc
      // directly so pledgers of old requests are still told.
      BloodRequestModel? request = requestById(requestId);
      request ??= await fetchRequestById(requestId);
      final QuerySnapshot<Map<String, dynamic>> snap = await _db
          .collection('requests')
          .doc(requestId)
          .collection('pledges')
          .get();
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
          in snap.docs) {
        final String? uid = doc.data()['uid'] as String?;
        if (uid == null) continue;
        unawaited(NotificationService.notify(
          userId: uid,
          type: 'request-closed',
          title: 'Request closed',
          body:
              'The request "${request?.title ?? ''}" was closed before your donation could be completed.',
          requestId: requestId,
          requestOwnerId: request?.ownerId,
        ));
      }
    } catch (e) {
      debugPrint('pledge-closed notifications failed: $e');
    }
  }

  /// Owner action: mark a request fulfilled. Writes a donation record for
  /// EVERY pledger (users/{uid}/donations/{requestId}), stamps
  /// `lastDonationAt` on their donor entry, and sends each pledger a
  /// thank-you notification. The status write happens FIRST because the
  /// donation rules require the request to already be 'fulfilled'.
  ///
  /// Returns false when the status write or the pledge listing fails.
  /// Per-pledger write failures are collected and reported through
  /// [onPartialFailure] (names of the pledgers whose records failed) —
  /// fulfilment itself already happened, so the result stays true.
  Future<bool> markRequestFulfilled(
    BloodRequestModel request, {
    void Function(List<String> failedPledgerNames)? onPartialFailure,
  }) async {
    final String? requestId = request.id;
    final String? myUid = FirebaseAuth.instance.currentUser?.uid;
    if (requestId == null || requestId.isEmpty || myUid == null) {
      return false;
    }
    if (!await setRequestStatus(requestId, 'fulfilled')) return false;
    try {
      // strict: a read failure must NOT look like "zero pledges".
      final List<PledgeModel> pledges =
          await PledgeService.listPledges(requestId, strict: true);
      final List<String> failed = <String>[];
      for (final PledgeModel pledge in pledges) {
        // The donation record must carry the DONOR's blood group, not
        // the request's — an O- donor fulfilling an A+ request is still
        // an O- donor on their certificate/history.
        final String? donorGroup = await _donorBloodGroup(pledge.uid);
        // Donation record + donor stamp + leaderboard increment now
        // commit in ONE transaction — a mid-write failure can no longer
        // leave a recorded donation with permanently missing aggregates
        // (the old retry path skipped them on `alreadyRecorded`).
        final DonationRecordResult rec =
            await DonationService.recordFulfillment(
          donorUid: pledge.uid,
          markedByUid: myUid,
          requestId: requestId,
          requestTitle: request.title,
          donorName: pledge.name,
          hospitalName: request.hospitalName,
          bloodType: donorGroup,
          amount: request.amount,
          city: request.city,
        );
        bool pledgeOk = rec != DonationRecordResult.failed;
        if (rec == DonationRecordResult.stampFailed) {
          // Donation record committed but the aggregate stamp failed —
          // retry immediately (idempotent via aggregateCounted) instead
          // of waiting for a re-fulfil or the init sweep.
          unawaited(DonationService.stampLastDonation(
              pledge.uid, requestId,
              donorName: pledge.name));
        }
        if (rec == DonationRecordResult.alreadyRecorded) {
          // Legacy repair: donations recorded before the atomic write
          // may lack the donor stamp. stampLastDonation is idempotent
          // per request, so re-running it is safe; the leaderboard
          // counter is NOT safely retryable and is left as-is.
          unawaited(DonationService.stampLastDonation(
              pledge.uid, requestId,
              donorName: pledge.name));
        }
        if (!pledgeOk) {
          failed.add(pledge.name.isEmpty ? pledge.uid : pledge.name);
        } else if (rec != DonationRecordResult.alreadyRecorded) {
          // alreadyRecorded means a previous fulfil already notified +
          // thanked this pledger — re-sending would push them again on
          // every re-fulfil (the in-app doc dedupes; the push does not).
          // Only confirm to the pledger when their donation record +
          // aggregates actually persisted — a failed write must not tell
          // them "thank you, completed" for a donation that wasn't saved.
          unawaited(NotificationService.notify(
            userId: pledge.uid,
            type: 'fulfilled',
            title: 'Donation completed',
            body:
                'Thank you! Your donation for "${request.title}" was marked as fulfilled.',
            requestId: requestId,
            requestOwnerId: myUid,
          ));
          // Auto thank-you is best-effort and only posts when the
          // fulfilment record actually persisted — a failed donation
          // must not thank a pledger for a donation that wasn't saved.
          unawaited(_postAutoThanks(request, pledge));
        }
      }
      if (failed.isNotEmpty) onPartialFailure?.call(failed);
      return true;
    } catch (e) {
      debugPrint('markRequestFulfilled failed: $e');
      return false;
    }
  }

  /// Reads the donor's OWN blood group (users doc first, donors doc as
  /// fallback). Null when neither has one — callers must not substitute
  /// the request's group.
  Future<String?> _donorBloodGroup(String donorUid) async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> u = await _db
          .collection('users')
          .doc(donorUid)
          .get();
      final String? g = u.data()?['bloodGroup'] as String?;
      if (g != null && g.isNotEmpty) return g;
    } catch (_) {}
    try {
      final DocumentSnapshot<Map<String, dynamic>> d = await _db
          .collection('donors')
          .doc(donorUid)
          .get();
      final String? g = d.data()?['bloodGroup'] as String?;
      if (g != null && g.isNotEmpty) return g;
    } catch (_) {}
    // Legacy donor docs predate the deterministic id — they carry
    // ownerId instead. Query for them so their blood group isn't lost.
    try {
      final QuerySnapshot<Map<String, dynamic>> legacy = await _db
          .collection('donors')
          .where('ownerId', isEqualTo: donorUid)
          .limit(5)
          .get();
      for (final QueryDocumentSnapshot<Map<String, dynamic>> d
          in legacy.docs) {
        final String? g = d.data()['bloodGroup'] as String?;
        if (g != null && g.isNotEmpty) return g;
      }
    } catch (_) {}
    return null;
  }

  /// Auto thank-you on fulfilment: posts ONE default note per pledger so
  /// the thank-you wall populates without waiting for the owner to write
  /// custom notes. The doc id `{requestId}_{pledgerUid}` is checked
  /// first, so an existing custom owner note is never overwritten (the
  /// owner's later custom note with the same id still wins). Best-effort:
  /// a failure here never fails the fulfilment.
  Future<void> _postAutoThanks(
      BloodRequestModel request, PledgeModel pledge) async {
    final String? requestId = request.id;
    if (requestId == null ||
        requestId.isEmpty ||
        pledge.uid.isEmpty) {
      return;
    }
    try {
      final DocumentReference<Map<String, dynamic>> ref = _db
          .collection('thank_yous')
          .doc(ThankYouService.docId(requestId, pledge.uid));
      if ((await ref.get()).exists) return;
      await ThankYouService.postThanks(
        request: request,
        pledge: pledge,
        message: AppStrings.translate(
          Locale(AppPrefs.language ?? 'en'),
          'Thank you for your donation!',
        ),
      );
    } catch (e) {
      debugPrint('auto thank-you failed: $e');
    }
  }

  /// Stores the report-photo URLs on an existing request (used right
  /// after creation once Storage uploads finish).
  Future<bool> attachReportImages(
      String requestId, List<String> urls) async {
    try {
      await _db.collection('requests').doc(requestId).set(
          <String, dynamic>{
            'reportImageUrls': urls,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
      return true;
    } catch (e) {
      debugPrint('attachReportImages failed: $e');
      return false;
    }
  }

  /// Deletes a request document and drops it from Recently Viewed ids.
  /// Associated docs are cleaned FIRST (rules now let the request owner
  /// delete them): the pledges subcollection, each pledger's
  /// pledge_index/pledge_cancels entries, ratings and thank-yous on the
  /// request, and notifications pointing at it — so nothing orphans.
  Future<bool> deleteRequest(BloodRequestModel request) async {
    final String? id = request.id;
    if (id == null) return false;
    final DocumentReference<Map<String, dynamic>> ref =
        _db.collection('requests').doc(id);
    try {
      // 1. Pledges subcollection — doc id = pledger uid.
      final List<String> pledgerUids = <String>[];
      try {
        final QuerySnapshot<Map<String, dynamic>> pledges =
            await ref.collection('pledges').get();
        for (final QueryDocumentSnapshot<Map<String, dynamic>> p
            in pledges.docs) {
          pledgerUids.add(p.id);
          try {
            await p.reference.delete();
          } catch (e) {
            debugPrint('deleteRequest pledge delete failed: $e');
          }
        }
      } catch (e) {
        debugPrint('deleteRequest pledges read failed: $e');
      }
      // 2. pledge_index / pledge_cancels / pledge_counts mirror docs
      // for each pledger (all share the {requestId}_{uid} doc id).
      for (final String uid in pledgerUids) {
        for (final String col in <String>[
            'pledge_index', 'pledge_cancels', 'pledge_counts']) {
          try {
            await _db.collection(col).doc('${id}_$uid').delete();
          } catch (_) {
            // Already gone or not permitted — non-fatal.
          }
        }
      }
      // 3. Ratings + thank-yous authored on this request. The ratings
      // read rule requires requestOwnerId == auth — an unconstrained
      // requestId query is unprovable and the whole .get() is denied,
      // orphaning every rating. Every rating on this request has
      // requestOwnerId == owner by the create rule, so the constraint
      // loses nothing. thank_yous reads are signedIn()-wide.
      for (final String col in <String>['ratings', 'thank_yous']) {
        try {
          Query<Map<String, dynamic>> q = _db
              .collection(col)
              .where('requestId', isEqualTo: id);
          if (col == 'ratings') {
            final String? myUid =
                FirebaseAuth.instance.currentUser?.uid;
            if (myUid == null) continue;
            q = q.where('requestOwnerId', isEqualTo: myUid);
          }
          final QuerySnapshot<Map<String, dynamic>> snap = await q.get();
          for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
              in snap.docs) {
            try {
              await doc.reference.delete();
            } catch (_) {}
          }
        } catch (e) {
          debugPrint('deleteRequest $col cleanup failed: $e');
        }
      }
      // 4. Notifications ABOUT this request — the owner may delete any
      // doc whose requestOwnerId is theirs (all recipients' copies).
      // donate-offer docs carry requestOwnerId:null, so ALSO sweep by
      // (userId==me? no — requestId) — notifications addressed TO the
      // owner about their own request use requestOwnerId; offers the
      // owner RECEIVED as a pledger on others' requests are covered by
      // the userId sweep in _deleteOwnedContent. Here: any notification
      // citing this requestId that the owner can delete.
      try {
        final String? uid = FirebaseAuth.instance.currentUser?.uid;
        if (uid != null) {
          final List<QuerySnapshot<Map<String, dynamic>>> staleSnaps =
              await Future.wait(<Future<QuerySnapshot<Map<String, dynamic>>>>[
            _db
                .collection('notifications')
                .where('requestOwnerId', isEqualTo: uid)
                .where('requestId', isEqualTo: id)
                .get(),
            _db
                .collection('notifications')
                .where('userId', isEqualTo: uid)
                .where('requestId', isEqualTo: id)
                .get(),
          ]);
          for (final QuerySnapshot<Map<String, dynamic>> stale
              in staleSnaps) {
            for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
                in stale.docs) {
              try {
                await doc.reference.delete();
              } catch (_) {}
            }
          }
        }
      } catch (e) {
        debugPrint('notification cleanup failed: $e');
      }
      // 5. Report photos in Storage — MUST run before the request doc is
      // deleted: the storage delete rule verifies ownerId against the
      // (still-existing) request doc. Medical images must not outlive
      // the request.
      try {
        final ListResult listing = await FirebaseStorage.instance
            .ref('request_reports/$id')
            .listAll();
        for (final Reference item in listing.items) {
          try {
            await item.delete();
          } catch (_) {}
        }
      } catch (e) {
        debugPrint('deleteRequest storage cleanup failed: $e');
      }
      // 6. The request doc itself.
      await ref.delete();
      await AppPrefs.removeRecentlyViewedId(id);
      return true;
    } catch (e) {
      debugPrint('deleteRequest failed: $e');
      return false;
    }
  }

  /// Owner edit: updates the SAME request document in place (never creates
  /// a new one). Status/lifecycle fields are preserved.
  Future<bool> updateRequest(
    String requestId, {
    required String title,
    required String bloodType,
    String? amount,
    String? hospitalName,
    DateTime? neededBy,
    String? city,
    String? contactName,
    String? phone,
    String? description,
    String? urgency,
    List<String>? tags,
    bool? isCampaign,
    int? campaignGoal,
    List<String>? reportImageUrls,
    String? requestType,
    String? ownerName,
  }) async {
    try {
      await _db.collection('requests').doc(requestId).set(
          <String, dynamic>{
            'title': title,
            'bloodType': bloodType,
            'amount': amount,
            'hospitalName': hospitalName,
            // city/neededBy are omitted when unresolved — writing an
            // explicit null would erase a stored value the edit form
            // never seeded (e.g. a legacy city outside the governorate
            // list).
            if (neededBy != null)
              'neededBy': Timestamp.fromDate(neededBy),
            'city': ?city,
            // Keep the normalized key in sync when city is edited —
            // omitted (null city) leaves both untouched.
            'cityKey': ?(city == null
                ? null
                : BloodDataService.cityKey(city)),
            'contactName': contactName,
            'phone': phone,
            'description': description,
            // Null-aware: omitting the param must not downgrade an
            // urgent/hospital request to normal/public.
            'urgency': ?(urgency == null
                ? null
                : (urgency == 'urgent' ? 'urgent' : 'normal')),
            'requestType': ?(requestType == null
                ? null
                : (requestType == 'hospital' ? 'hospital' : 'public')),
            'tags': tags ?? const <String>[],
            if (isCampaign != null) ...<String, dynamic>{
              'isCampaign': isCampaign,
              // Only write the goal when supplied (or clearing a
              // non-campaign) — a null goal must not wipe a stored one.
              if (campaignGoal != null || !isCampaign)
                'campaignGoal': campaignGoal,
            },
            'reportImageUrls': ?reportImageUrls,
            // Refresh the public owner label on edit — a rename used to
            // leave every open request showing the stale name forever.
            'ownerName': ?ownerName,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true));
      return true;
    } catch (e) {
      debugPrint('updateRequest failed: $e');
      return false;
    }
  }

  /// The current user's donors doc model, or null when they have none.
  DonorModel? get myDonorEntry {
    final String? uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    for (final DonorModel d in _donors) {
      if (d.ownerId == uid || d.id == uid) return d;
    }
    return null;
  }

  /// Deletes the current user's donors doc (`donors/{uid}`). Used to
  /// roll back a partially-created entry — rules allow owner delete.
  Future<bool> removeMyDonorEntry() async {
    final String? uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return false;
    try {
      await _myDonorRef(uid).delete();
      return true;
    } catch (e) {
      debugPrint('removeMyDonorEntry failed: $e');
      return false;
    }
  }

  /// Deterministic donor doc id — ONE donor entry per user
  /// (`donors/{uid}`), so concurrent upserts can never create duplicates.
  DocumentReference<Map<String, dynamic>> _myDonorRef(String uid) =>
      _db.collection('donors').doc(uid);

  /// Removes legacy random-id donor docs owned by [uid] AFTER the
  /// deterministic doc was written — best-effort migration cleanup.
  /// Before deleting, profile/schedule fields the rules allow the owner
  /// to write are merged into `donors/{uid}` — previously the legacy
  /// doc was deleted outright and its schedule (availableDays/from/to,
  /// available flag, contact fields) was silently lost.
  /// NOTE: aggregate fields (donationCount, ratingSum/Count,
  /// lastDonation*, verifiedDonor) are NOT migratable client-side —
  /// the rules only accept them through verified fulfilment/rating
  /// branches. They stay behind on the deleted doc (accepted limitation,
  /// documented in FULL_AUDIT).
  Future<void> _cleanupLegacyDonors(String uid) async {
    try {
      final QuerySnapshot<Map<String, dynamic>> legacy = await _db
          .collection('donors')
          .where('ownerId', isEqualTo: uid)
          .get();
      final DocumentReference<Map<String, dynamic>> main =
          _myDonorRef(uid);
      for (final QueryDocumentSnapshot<Map<String, dynamic>> d
          in legacy.docs) {
        if (d.id == uid) continue;
        try {
          final Map<String, dynamic> m = d.data();
          // Merge only fields the deterministic doc does NOT already
          // have — never overwrite the fresh write's values. Single
          // read: which migratable keys does the main doc carry?
          final Map<String, dynamic> fill = <String, dynamic>{};
          final DocumentSnapshot<Map<String, dynamic>> mainSnap =
              await main.get();
          final Set<String> present =
              (mainSnap.data() ?? const <String, dynamic>{}).keys.toSet();
          for (final String key in <String>[
            'available', 'availableDays', 'availableFrom',
            'availableTo',
          ]) {
            if (!present.contains(key) && m[key] != null) {
              fill[key] = m[key];
            }
          }
          if (fill.isNotEmpty) {
            await main.set(fill, SetOptions(merge: true));
          }
          await d.reference.delete();
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('donor migration cleanup failed: $e');
    }
  }

  /// Creates the donor entry for the current user, or UPDATES the existing
  /// one (deterministic `donors/{uid}` id) so repeat submissions never
  /// duplicate — even under concurrent calls.
  Future<bool> createDonor({
    required String name,
    required String bloodGroup,
    required String phone,
    String? city,
  }) async {
    final String? ownerId = FirebaseAuth.instance.currentUser?.uid;
    if (ownerId == null) return false;
    try {
      final DocumentReference<Map<String, dynamic>> ref =
          _myDonorRef(ownerId);
      final DocumentSnapshot<Map<String, dynamic>> snap = await ref.get();
      final bool exists = snap.exists;
      // Preserve a stored opt-out: re-saving profile data must not
      // silently re-enable a donor who turned availability OFF. A
      // MISSING field defaults to available — same as _donorFromDoc;
      // `== true` used to flip legacy docs without the field OFF.
      final Object? availRaw = snap.data()?['available'];
      final bool available = exists
          ? (availRaw is bool ? availRaw : true)
          : true;
      await ref.set(<String, dynamic>{
        'name': name,
        'bloodGroup': bloodGroup,
        'phone': phone,
        // Null city must NOT wipe a previously stored one — merge:true
        // still writes explicit nulls, so only include the key when a
        // real value was passed.
        if (city != null && city.isNotEmpty) 'city': city,
        'ownerId': ownerId,
        'available': available,
        'updatedAt': FieldValue.serverTimestamp(),
        if (!exists) 'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      if (!exists) await _cleanupLegacyDonors(ownerId);
      return true;
    } catch (e) {
      debugPrint('createDonor failed: $e');
      return false;
    }
  }

  /// Single source of truth for donor availability: upserts the donors
  /// document owned by the current user. ON creates/updates it with the
  /// profile data; OFF keeps the doc but sets `available=false`.
  Future<bool> setDonorAvailability({
    required bool available,
    required String name,
    String? bloodGroup,
    String? city,
    String? phone,
    List<int>? availableDays,
    String? availableFrom,
    String? availableTo,
  }) async {
    final String? uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return false;
    // Becoming a donor REQUIRES a real blood group — never silently
    // default to 'O+'. Turning availability OFF still works without one
    // (the existing group on the doc is preserved via the null-aware
    // entry below).
    final String? bg = bloodGroup?.trim();
    if (available && (bg == null || bg.isEmpty)) return false;
    try {
      final DocumentReference<Map<String, dynamic>> ref =
          _myDonorRef(uid);
      final DocumentSnapshot<Map<String, dynamic>> snap = await ref.get();
      final bool exists = snap.exists;
      // Turning availability OFF for a user with NO donor doc must not
      // CREATE one — a phantom unavailable entry used to appear from
      // profile-setup "Not now" and rollback paths.
      if (!exists && !available) return true;
      await ref.set(<String, dynamic>{
        'name': name,
        'bloodGroup': ?bg,
        // Null-aware like the schedule fields — an omitted value must
        // not wipe a stored phone/city.
        'phone': ?phone,
        'city': ?city,
        'ownerId': uid,
        'available': available,
        'updatedAt': FieldValue.serverTimestamp(),
        // F17 schedule fields — written only when the caller supplies
        // them so the Home header toggle never wipes an existing plan.
        'availableDays': ?availableDays,
        'availableFrom': ?availableFrom,
        'availableTo': ?availableTo,
        if (!exists) 'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      if (!exists) await _cleanupLegacyDonors(uid);
      return true;
    } catch (e) {
      debugPrint('setDonorAvailability failed: $e');
      return false;
    }
  }

  /// F17: updates ONLY the availability schedule on the current user's
  /// donors doc. Returns false when no donor entry exists yet — the
  /// donor must first become available through the normal flow.
  Future<bool> updateDonorSchedule({
    required List<int> availableDays,
    String? availableFrom,
    String? availableTo,
  }) async {
    final String? uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return false;
    try {
      // Prefer the deterministic donors/{uid} doc; fall back to a legacy
      // random-id doc so pre-migration entries still get scheduled.
      DocumentReference<Map<String, dynamic>>? ref =
          _db.collection('donors').doc(uid);
      if (!(await ref.get()).exists) {
        // No orderBy(documentId) — __name__ can't be composite-indexed;
        // pick the smallest legacy id client-side instead.
        final QuerySnapshot<Map<String, dynamic>> snap = await _db
            .collection('donors')
            .where('ownerId', isEqualTo: uid)
            .get();
        if (snap.docs.isEmpty) return false;
        ref = snap.docs
            .reduce((a, b) => a.id.compareTo(b.id) <= 0 ? a : b)
            .reference;
      }
      await ref.set(<String, dynamic>{
        'availableDays': availableDays,
        // Null-aware: a null bound must not erase a stored one.
        'availableFrom': ?availableFrom,
        'availableTo': ?availableTo,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return true;
    } catch (e) {
      debugPrint('updateDonorSchedule failed: $e');
      return false;
    }
  }

}