import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../core/donor_model.dart';
import '../firebase_options.dart';
import '../models/blood_request_model.dart';
import 'app_prefs.dart';
import 'blood_data_service.dart';
import 'notification_service.dart';

/// Firestore-backed source of truth for blood requests and donors.
///
/// Registered in `main.dart` above MaterialApp. Screens `context.watch` this
/// provider so lists update live when Firestore changes. All query helpers
/// mirror the old `BloodDataService` static API but operate on live data.
class BloodDataProvider extends ChangeNotifier {
  BloodDataProvider() {
    _subscribe();
  }

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  List<BloodRequestModel> _requests = const <BloodRequestModel>[];
  List<DonorModel> _donors = const <DonorModel>[];
  int _usersCount = 0;
  bool _seeded = false;
  bool _requestsLoaded = false;
  bool _donorsLoaded = false;
  bool _usersLoaded = false;
  bool _hasError = false;
  final List<StreamSubscription<dynamic>> _subs =
      <StreamSubscription<dynamic>>[];

  List<BloodRequestModel> get requests => _requests;
  List<DonorModel> get donors => _donors;

  /// True once the first snapshots for requests, donors and users arrived —
  /// stats tiles show a neutral placeholder until then.
  bool get statsReady =>
      _requestsLoaded && _donorsLoaded && _usersLoaded;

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
  bool get hasError => _hasError;

  /// Re-subscribes all streams (Retry button on error states).
  void retry() {
    for (final StreamSubscription<dynamic> s in _subs) {
      s.cancel();
    }
    _subs.clear();
    _hasError = false;
    _requestsLoaded = false;
    _donorsLoaded = false;
    _subscribe();
    notifyListeners();
  }

  /// Requests visible to the CURRENT user: all open ones plus their own
  /// closed/fulfilled ones. Every public list must use this.
  List<BloodRequestModel> get visibleRequests => _requests
      .where((BloodRequestModel r) =>
          r.visibleTo(FirebaseAuth.instance.currentUser?.uid))
      .toList(growable: false);

  // Blood-group constants still live in BloodDataService (pure data).
  static List<String> get bloodGroups => BloodDataService.bloodGroups;
  static List<String> get compatibilityGroups =>
      BloodDataService.compatibilityGroups;
  static List<List<String>> get compatibleDonors =>
      BloodDataService.compatibleDonors;
  static bool canDonate(String d, String r) => BloodDataService.canDonate(d, r);

  void _subscribe() {
    _subs.add(_db.collection('requests').orderBy('createdAt', descending: true).snapshots().listen(
      (QuerySnapshot<Map<String, dynamic>> snap) {
        _requests = snap.docs
            .map((QueryDocumentSnapshot<Map<String, dynamic>> d) =>
                _requestFromDoc(d))
            .toList();
        _requestsLoaded = true;
        _hasError = false;
        notifyListeners();
        _maybeSeed();
        _maybeSeedVolunteers();
      },
      onError: (Object e) {
        debugPrint('requests stream error: $e');
        _hasError = true;
        _requestsLoaded = true;
        notifyListeners();
      },
    ));
    _subs.add(_db.collection('donors').snapshots().listen(
      (QuerySnapshot<Map<String, dynamic>> snap) {
        _donors = snap.docs
            .map((QueryDocumentSnapshot<Map<String, dynamic>> d) =>
                _donorFromDoc(d))
            .toList();
        _donorsLoaded = true;
        _hasError = false;
        notifyListeners();
      },
      onError: (Object e) {
        debugPrint('donors stream error: $e');
        _hasError = true;
        _donorsLoaded = true;
        notifyListeners();
      },
    ));
    _subs.add(_db.collection('users').snapshots().listen(
      (QuerySnapshot<Map<String, dynamic>> snap) {
        _usersCount = snap.size;
        _usersLoaded = true;
        notifyListeners();
      },
      onError: (Object e) => debugPrint('users stream error: $e'),
    ));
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
    final Map<String, dynamic> m = d.data();
    return BloodRequestModel(
      id: d.id,
      title: (m['title'] as String?) ?? '',
      hospitalName: m['hospitalName'] as String?,
      date: _fmtDate(m['date']),
      neededBy: _tsDate(m['neededBy'] ?? m['date']),
      createdAt: _tsDate(m['createdAt']),
      city: m['city'] as String?,
      contactName: m['contactName'] as String?,
      phone: m['phone'] as String?,
      bloodType: (m['bloodType'] as String?) ?? 'O+',
      description: m['description'] as String?,
      amount: m['amount']?.toString(),
      tags: (m['tags'] as List?)?.cast<String>() ?? const <String>[],
      ownerId: m['ownerId'] as String?,
      ownerName: m['ownerName'] as String?,
      status: (m['status'] as String?) ?? 'open',
      urgency: (m['urgency'] as String?) ?? 'normal',
    );
  }

  static DonorModel _donorFromDoc(
      QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final Map<String, dynamic> m = d.data();
    return DonorModel(
      id: d.id,
      name: (m['name'] as String?) ?? '',
      phoneNumber: (m['phone'] as String?) ?? '',
      bloodGroup: (m['bloodGroup'] as String?) ?? 'O+',
      city: m['city'] as String?,
      ownerId: m['ownerId'] as String?,
      available: m['available'] as bool? ?? true,
    );
  }

  static String? _fmtDate(Object? v) {
    if (v is Timestamp) {
      final DateTime dt = v.toDate();
      return '${dt.day} ${_months[dt.month - 1]} ${dt.year}';
    }
    return v as String?;
  }

  static DateTime? _tsDate(Object? v) =>
      v is Timestamp ? v.toDate() : null;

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

  List<BloodRequestModel> donorResults({String? bloodGroup}) =>
      BloodDataService.donorResultsFrom(donors, bloodGroup: bloodGroup);

  /// Real per-tag request counts.
  Map<String, int> get _tagCounts {
    final Map<String, int> counts = <String, int>{};
    for (final BloodRequestModel r in requests) {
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
  }) async {
    final String? ownerId = FirebaseAuth.instance.currentUser?.uid;
    try {
      final DocumentReference<Map<String, dynamic>> ref =
          await _db.collection('requests').add(<String, dynamic>{
        'title': title,
        'bloodType': bloodType,
        'amount': amount,
        'hospitalName': hospitalName,
        'neededBy': date != null ? Timestamp.fromDate(date) : null,
        'city': city,
        'contactName': contactName,
        'phone': phone,
        'description': description,
        'tags': tags,
        'ownerId': ownerId,
        'ownerName': ownerName,
        'status': 'open',
        'urgency': urgency == 'urgent' ? 'urgent' : 'normal',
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
      // Demo broadcast: every other user is notified of the new request.
      unawaited(NotificationService.notifyNewRequestToAll(
        title: title,
        requestId: ref.id,
        requestOwnerId: ownerId,
        excludeUid: ownerId,
        requesterName: ownerName,
      ));
      return ref.id;
    } catch (e) {
      debugPrint('createRequest failed: $e');
      return null;
    }
  }

  /// Owner-only lifecycle writes (Post Details manage row / My Requests).
  Future<bool> setRequestStatus(String requestId, String status) async {
    try {
      await _db
          .collection('requests')
          .doc(requestId)
          .set(<String, dynamic>{
            'status': status,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
      return true;
    } catch (e) {
      debugPrint('setRequestStatus failed: $e');
      return false;
    }
  }

  /// Deletes a request document and drops it from Recently Viewed ids.
  Future<bool> deleteRequest(BloodRequestModel request) async {
    final String? id = request.id;
    if (id == null) return false;
    try {
      await _db.collection('requests').doc(id).delete();
      await AppPrefs.removeRecentlyViewedId(id);
      // Best-effort: remove THIS user's notifications that point at the
      // deleted request. Rules only let a user read/delete their own
      // notification docs, so other recipients' copies are left in place —
      // the notification screen guards taps on missing requests instead.
      final String? uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        try {
          final QuerySnapshot<Map<String, dynamic>> stale = await _db
              .collection('notifications')
              .where('userId', isEqualTo: uid)
              .where('requestId', isEqualTo: id)
              .get();
          for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
              in stale.docs) {
            try {
              await doc.reference.delete();
            } catch (_) {
              // Ignore per-doc failures.
            }
          }
        } catch (e) {
          debugPrint('notification cleanup failed: $e');
        }
      }
      return true;
    } catch (e) {
      debugPrint('deleteRequest failed: $e');
      return false;
    }
  }

  /// Creates the donor entry for the current user, or UPDATES the existing
  /// one (keyed by ownerId) so repeat submissions never duplicate.
  Future<bool> createDonor({
    required String name,
    required String bloodGroup,
    required String phone,
    String? city,
  }) async {
    final String? ownerId = FirebaseAuth.instance.currentUser?.uid;
    if (ownerId == null) return false;
    try {
      final QuerySnapshot<Map<String, dynamic>> snap = await _db
          .collection('donors')
          .where('ownerId', isEqualTo: ownerId)
          .limit(1)
          .get();
      final Map<String, dynamic> data = <String, dynamic>{
        'name': name,
        'bloodGroup': bloodGroup,
        'phone': phone,
        'city': city,
        'ownerId': ownerId,
        'available': true,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (snap.docs.isNotEmpty) {
        await snap.docs.first.reference
            .set(data, SetOptions(merge: true));
      } else {
        await _db.collection('donors').add(<String, dynamic>{
          ...data,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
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
  }) async {
    final String? uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return false;
    try {
      final QuerySnapshot<Map<String, dynamic>> snap = await _db
          .collection('donors')
          .where('ownerId', isEqualTo: uid)
          .limit(1)
          .get();
      final Map<String, dynamic> data = <String, dynamic>{
        'name': name,
        'bloodGroup': bloodGroup ?? 'O+',
        'phone': phone ?? '',
        'city': city,
        'available': available,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (snap.docs.isNotEmpty) {
        await snap.docs.first.reference
            .set(data, SetOptions(merge: true));
      } else {
        await _db.collection('donors').add(<String, dynamic>{
          ...data,
          'ownerId': uid,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      return true;
    } catch (e) {
      debugPrint('setDonorAvailability failed: $e');
      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // Seed demo data — ONLY when collections are empty
  // ---------------------------------------------------------------------------

  /// Firestore bound to the SECONDARY app — its auth is a demo account, so
  /// seed writes satisfy the security rules (owner-only user docs, auth
  /// required everywhere else).
  FirebaseFirestore? _seedFirestore;

  Future<FirebaseFirestore> _seedDb() async {
    await _seedAuthInstance(); // ensures _seedApp exists
    return _seedFirestore ??=
        FirebaseFirestore.instanceFor(app: _seedApp!);
  }

  Future<void> _maybeSeed() async {
    if (_seeded) return;
    _seeded = true;
    try {
      // Once-ever marker: seeding runs AT MOST ONCE per project, even if the
      // collections are emptied later.
      final DocumentSnapshot<Map<String, dynamic>> marker =
          await _db.collection('settings').doc('seeded').get();
      if (marker.exists) return;
      final bool requestsEmpty =
          (await _db.collection('requests').limit(1).get()).docs.isEmpty;
      final bool donorsEmpty =
          (await _db.collection('donors').limit(1).get()).docs.isEmpty;
      final bool usersEmpty =
          (await _db.collection('users').limit(1).get()).docs.isEmpty;
      if (!requestsEmpty && !donorsEmpty && !usersEmpty) return;
      // NOTE: demo seed runs only while ALL THREE collections are empty so a
      // real user base is never polluted.
      await _seed();
      // Mark seeded so this never runs again.
      await (await _seedDb()).collection('settings').doc('seeded').set(
          <String, dynamic>{
            'seededAt': FieldValue.serverTimestamp(),
          });
    } catch (e) {
      debugPrint('seed check failed: $e');
    }
  }

  /// One-time backfill: projects seeded before volunteers existed get the
  /// three demo volunteers exactly once (own marker, independent of the
  /// main seed marker).
  Future<void> _maybeSeedVolunteers() async {
    try {
      final FirebaseFirestore seedDb = await _seedDb();
      final DocumentSnapshot<Map<String, dynamic>> marker = await seedDb
          .collection('settings')
          .doc('volunteers_seeded')
          .get();
      if (marker.exists) return;
      final bool empty =
          (await seedDb.collection('volunteers').limit(1).get()).docs.isEmpty;
      if (empty) {
        const List<List<String>> volunteers = <List<String>>[
          <String>['Mostafa Adel', 'Blood collector'],
          <String>['Sara Nabil', 'Social media coordinator'],
          <String>['Hany Samy', 'Event organizer'],
        ];
        final WriteBatch batch = seedDb.batch();
        for (int i = 0; i < volunteers.length; i++) {
          batch.set(seedDb.collection('volunteers').doc('seed_vol_$i'),
              <String, dynamic>{
                'name': volunteers[i][0],
                'role': volunteers[i][1],
                'mobile': '01${300000000 + i}',
                'city': 'Cairo',
                'country': 'Egypt',
                'createdAt': FieldValue.serverTimestamp(),
              });
        }
        await batch.commit();
      }
      await seedDb.collection('settings').doc('volunteers_seeded').set(
          <String, dynamic>{
            'seededAt': FieldValue.serverTimestamp(),
          });
    } catch (e) {
      debugPrint('volunteer seed check failed: $e');
    }
  }

  /// Demo password for the seeded accounts (emails user01..user10@bloodlink.app).
  static const String _seedPassword = '123456';

  /// Auth instance on a SECONDARY FirebaseApp, so creating demo accounts does
  /// not touch the signed-in session of the default app.
  FirebaseAuth? _seedAuth;
  FirebaseApp? _seedApp;

  Future<FirebaseAuth> _seedAuthInstance() async {
    if (_seedAuth != null) return _seedAuth!;
    _seedApp = await Firebase.initializeApp(
      name: 'bloodlink_seed',
      options: DefaultFirebaseOptions.currentPlatform,
    );
    _seedAuth = FirebaseAuth.instanceFor(app: _seedApp!);
    return _seedAuth!;
  }

  /// Creates (or resolves) the Firebase Auth account for a demo email and
  /// returns its uid. Returns null when the account cannot be resolved.
  Future<String?> _seedAuthUid(String email) async {
    final FirebaseAuth auth = await _seedAuthInstance();
    try {
      final UserCredential cred = await auth.createUserWithEmailAndPassword(
          email: email, password: _seedPassword);
      return cred.user?.uid;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        try {
          final UserCredential cred = await auth.signInWithEmailAndPassword(
              email: email, password: _seedPassword);
          return cred.user?.uid;
        } catch (_) {
          return null;
        }
      }
      debugPrint('seed auth failed for $email: ${e.code}');
      return null;
    } catch (e) {
      debugPrint('seed auth failed for $email: $e');
      return null;
    }
  }

  Future<void> _seed() async {
    const List<String> names = <String>[
      'Ahmed Hassan', 'Mona Samy', 'Karim Adel', 'Salma Mostafa',
      'Omar Farouk', 'Yasmin Reda', 'Khaled Nasser', 'Dina Mahmoud',
      'Mostafa Saber', 'Heba Ali',
    ];
    const List<String> cities = <String>[
      'Cairo', 'Giza', 'Alexandria', 'Qalyubia', 'Sharqia',
    ];
    const List<String> groups = <String>[
      'O+', 'A+', 'B+', 'AB+', 'O-', 'A-', 'B-', 'AB+',
    ];
    const List<String> hospitals = <String>[
      'Cairo University Hospital', 'El Demerdash Hospital',
      'Alexandria Main Hospital', 'Mansoura University Hospital',
      'Kasr Al Ainy Hospital',
    ];
    const List<String> tags = <String>[
      '#Urgent', '#Surgery', '#Emergency', '#Child', '#Elderly',
    ];

    // Auth + Firestore work run on the secondary app, so the default session
    // is never touched AND every write is authenticated (required by the
    // security rules). User docs are written while signed in AS that demo
    // user so the owner-only rule passes.
    final FirebaseFirestore seedDb = await _seedDb();
    final FirebaseAuth seedAuth = await _seedAuthInstance();
    final List<String> uids = <String>[];
    for (int i = 0; i < names.length; i++) {
      final String email =
          'user${(i + 1).toString().padLeft(2, '0')}@bloodlink.app';
      final String? uid = await _seedAuthUid(email);
      if (uid == null) continue; // could not create/resolve account
      // _seedAuthUid leaves the secondary auth signed in as this user.
      if (seedAuth.currentUser?.uid != uid) {
        try {
          await seedAuth.signInWithEmailAndPassword(
              email: email, password: _seedPassword);
        } catch (_) {
          continue;
        }
      }
      await seedDb.collection('users').doc(uid).set(<String, dynamic>{
        'name': names[i],
        'email': email,
        'mobile': '01000000000${i + 1}',
        'bloodGroup': groups[i % groups.length],
        'city': cities[i % cities.length],
        'country': 'Egypt',
        'donateBloodEnabled': i.isEven,
        'createdAt': FieldValue.serverTimestamp(),
      });
      uids.add(uid);
    }
    if (uids.isEmpty) return; // no demo accounts -> do not mark seeded

    final WriteBatch reqBatch = seedDb.batch();
    final List<String> reqTitles = <String>[
      'Urgent O- Blood Needed',
      'Blood for heart surgery patient',
      'Emergency B+ request',
      'Child needs A+ blood',
      'Elderly patient needs AB+ blood',
      'Blood needed after accident',
      'Surgery scheduled next week',
      'Urgent donation for newborn',
    ];
    for (int i = 0; i < reqTitles.length; i++) {
      reqBatch.set(seedDb.collection('requests').doc('seed_req_$i'),
          <String, dynamic>{
            'title': reqTitles[i],
            'bloodType': groups[(i * 3) % groups.length],
            'hospitalName': hospitals[i % hospitals.length],
            // Future needed-by dates, staggered a few days ahead.
            'neededBy': Timestamp.fromDate(DateTime.now()
                .add(Duration(days: (i % 5) + 2))),
            'city': cities[i % cities.length],
            'contactName': names[i % names.length],
            'phone': '01${100000000 + i}',
            'description':
                'A patient needs blood urgently. Please contact the hospital '
                'or the requester for details. Thank you for helping.',
            'tags': <String>[tags[i % tags.length]],
            'ownerId': uids[i % uids.length],
            'ownerName': names[i % names.length],
            'status': 'open',
            // A few seeded requests demo the urgent badge.
            'urgency': i == 4 || i == 6 ? 'urgent' : 'normal',
            // Staggered createdAt so newest-first ordering is meaningful.
            'createdAt': Timestamp.fromDate(
                DateTime.now().subtract(Duration(minutes: i * 47))),
          });
    }
    await reqBatch.commit();

    final WriteBatch donorBatch = seedDb.batch();
    for (int i = 0; i < 10; i++) {
      donorBatch.set(seedDb.collection('donors').doc('seed_donor_$i'),
          <String, dynamic>{
            'name': names[(i + 3) % names.length],
            'bloodGroup': groups[(i * 5 + 1) % groups.length],
            'phone': '01${200000000 + i}',
            'city': cities[(i + 1) % cities.length],
            'ownerId': uids[i % uids.length],
            'available': true,
            'createdAt': FieldValue.serverTimestamp(),
          });
    }
    await donorBatch.commit();

    // Demo volunteers so the Work-as-volunteer list is never empty.
    final WriteBatch volBatch = seedDb.batch();
    const List<List<String>> volunteers = <List<String>>[
      <String>['Mostafa Adel', 'Blood collector'],
      <String>['Sara Nabil', 'Social media coordinator'],
      <String>['Hany Samy', 'Event organizer'],
    ];
    for (int i = 0; i < volunteers.length; i++) {
      volBatch.set(seedDb.collection('volunteers').doc('seed_vol_$i'),
          <String, dynamic>{
            'name': volunteers[i][0],
            'role': volunteers[i][1],
            'mobile': '01${300000000 + i}',
            'city': cities[i % cities.length],
            'country': 'Egypt',
            'bloodGroup': groups[i % groups.length],
            'ownerId': uids[i % uids.length],
            'createdAt': Timestamp.fromDate(
                DateTime.now().subtract(Duration(minutes: i * 90 + 5))),
          });
    }
    await volBatch.commit();
  }
}
