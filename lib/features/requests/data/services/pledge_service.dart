import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/blood_request_model.dart';
import '../models/pledge_model.dart';
import '../../domain/widgets/donation_quiz_dialog.dart';

/// Firestore access for request pledges
/// (`requests/{requestId}/pledges/{pledgerUid}`).
///
/// The pledge document id IS the pledger uid, so the database itself
/// prevents double-pledging. `pledgedUnits` on the request document is a
/// denormalized counter kept in sync by [pledge]/[cancelPledge]; the
/// security rules only allow a non-owner to change that single field by
/// exactly +/-1 while their pledge doc exists/doesn't.
class PledgeService {
  PledgeService._();

  static FirebaseFirestore get _db => FirebaseFirestore.instance;
  static String? get _myUid => FirebaseAuth.instance.currentUser?.uid;

  static CollectionReference<Map<String, dynamic>> _col(String requestId) =>
      _db.collection('requests').doc(requestId).collection('pledges');

  /// "My pledges" index stream: equality + createdAt ordering on
  /// `pledge_index` (composite index declared in firestore.indexes.json),
  /// newest first and capped at [limit] — the limit now applies AFTER
  /// ordering so the newest pledges can never be pushed out.
  static Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
      myPledgesIndexStream({int limit = 100}) {
    final String? uid = _myUid;
    if (uid == null) {
      return Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>>.value(
          const <QueryDocumentSnapshot<Map<String, dynamic>>>[]);
    }
    return _db
        .collection('pledge_index')
        .where('userId', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snap) => snap.docs);
  }

  /// Live pledge list for one request, newest first.
  static Stream<List<PledgeModel>> pledgesStream(String requestId) {
    return _col(requestId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snap) => snap.docs
            .map(PledgeModel.fromDoc)
            .toList(growable: false));
  }

  /// The current user's pledge on [requestId], or null.
  static Stream<PledgeModel?> myPledgeStream(String requestId) {
    final String? uid = _myUid;
    if (uid == null) {
      return Stream<PledgeModel?>.value(null);
    }
    return pledgesStream(requestId).map((List<PledgeModel> pledges) {
      for (final PledgeModel p in pledges) {
        if (p.uid == uid) return p;
      }
      return null;
    });
  }

  /// One-shot fetch (fulfilment flow reads the full list anyway).
  /// [strict] rethrows read failures instead of returning an empty list —
  /// fulfilment must not mistake "could not read pledges" for "no
  /// pledges" and report success.
  static Future<List<PledgeModel>> listPledges(String requestId,
      {bool strict = false}) async {
    try {
      final QuerySnapshot<Map<String, dynamic>> snap =
          await _col(requestId).get();
      return snap.docs.map(PledgeModel.fromDoc).toList(growable: false);
    } catch (e) {
      debugPrint('listPledges failed: $e');
      if (strict) rethrow;
      return const <PledgeModel>[];
    }
  }

  /// Creates the pledge doc (id = uid, so duplicates overwrite harmlessly
  /// but we check first for a clean UX), then bumps `pledgedUnits`.
  /// Returns `(success, created)`: `created` is false when the pledge
  /// doc already existed — callers use it to send the owner notification
  /// ONLY for a genuinely new pledge (re-pledges must not re-notify).
  static Future<({bool success, bool created})> pledge({
    required BloodRequestModel request,
    required String name,
    String? avatarUrl,
    Map<String, String>? quizAnswers,
  }) async {
    const ({bool success, bool created}) failed =
        (success: false, created: false);
    final String? requestId = request.id;
    final String? uid = _myUid;
    if (requestId == null || requestId.isEmpty || uid == null) {
      return failed;
    }
    // Pledges exist only on OPEN, non-expired requests and never by the
    // owner — enforced client-side too so the UI never relies on rules
    // alone (rules cannot compare dates, so expiry is checked here).
    if (!request.isOpen || request.isExpired || request.ownerId == uid) {
      return failed;
    }
    try {
      final DocumentReference<Map<String, dynamic>> ref =
          _col(requestId).doc(uid);
      // Atomic create-if-absent: two concurrent pledges must not both
      // pass the existence check and double-increment pledgedUnits.
      final bool created = await _db.runTransaction<bool>((
          Transaction tx) async {
        final DocumentSnapshot<Map<String, dynamic>> snap =
            await tx.get(ref);
        if (snap.exists) return false;
        tx.set(ref, <String, dynamic>{
          'uid': uid,
          'name': name,
          // avatarUrl is omitted when null — the rules require a present
          // field to be a string, so an explicit null used to get EVERY
          // pledge denied (both real callers omit it).
          'avatarUrl': ?avatarUrl,
          'status': 'pending',
          // T3: only the pass/fail result is stored — the raw quiz answers
          // (health details) must never be persisted on a pledge doc.
          if (quizAnswers != null) ...<String, dynamic>{
            'quizPassed': DonationQuizDialog.isPassed(quizAnswers),
            'quizAt': FieldValue.serverTimestamp(),
          },
          'createdAt': FieldValue.serverTimestamp(),
        });
        return true;
      });
      // Denormalized counter — exactly +1 via countedAt + the
      // pledge_counts marker (see _commitPledgeCountWithMarker).
      // Attempted on BOTH the created and already-exists paths — the
      // transaction skips when countedAt is already set, so re-runs are
      // safe no-ops and also repair a pledge whose earlier counter
      // write died mid-flight.
      try {
        await _commitPledgeCountWithMarker(requestId);
      } catch (e) {
        debugPrint('pledgedUnits increment failed: $e');
      }
      if (!created) {
        // Pledge already exists — but an earlier attempt may have died
        // between the pledge write and the index write, leaving "My
        // pledges" permanently incomplete. Repair the index entry
        // (idempotent set, same doc id) before returning.
        try {
          await _db
              .collection('pledge_index')
              .doc('${requestId}_$uid')
              .set(<String, dynamic>{
            'userId': uid,
            'requestId': requestId,
            'createdAt': FieldValue.serverTimestamp(),
          });
        } catch (e) {
          debugPrint('pledge_index repair failed: $e');
        }
        return (success: true, created: false); // already pledged
      }
      // Index entry so "My pledges" can list this user's pledges without
      // scanning every request's subcollection.
      try {
        await _db
            .collection('pledge_index')
            .doc('${requestId}_$uid')
            .set(<String, dynamic>{
          'userId': uid,
          'requestId': requestId,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        debugPrint('pledge_index write failed: $e');
      }
      return (success: true, created: true);
    } catch (e) {
      debugPrint('pledge failed: $e');
      return failed;
    }
  }

  /// T5: the pledger toggles "I'm on my way" on their own pledge doc.
  /// One tap flips it; the timestamp always refreshes to now. Refused on
  /// requests that are no longer open so a stale caller cannot resurrect
  /// the flag after fulfilment/close.
  static Future<bool> setOnMyWay(String requestId, bool value) async {
    final String? uid = _myUid;
    if (uid == null || requestId.isEmpty) return false;
    try {
      final DocumentSnapshot<Map<String, dynamic>> req = await _db
          .collection('requests')
          .doc(requestId)
          .get();
      if (!req.exists ||
          (req.data()?['status'] ?? 'open') != 'open') {
        return false;
      }
      await _col(requestId).doc(uid).set(<String, dynamic>{
        'onMyWay': value,
        'onMyWayAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return true;
    } catch (e) {
      debugPrint('setOnMyWay failed: $e');
      return false;
    }
  }

  /// T5: the request owner confirms a pledger arrived. Stamps the pledge
  /// and increments the request's `collectedUnits` exactly once — repeat
  /// calls on an already-arrived pledge are no-ops.
  static Future<bool> confirmArrival(
      String requestId, PledgeModel pledge) async {
    final DocumentReference<Map<String, dynamic>> ref =
        _col(requestId).doc(pledge.uid);
    final DocumentReference<Map<String, dynamic>> requestRef =
        _db.collection('requests').doc(requestId);
    try {
      // Re-read inside a transaction: the passed-in model may be a stale
      // snapshot, and repeated taps must not inflate collectedUnits.
      // The collectedUnits increment is INSIDE the same transaction —
      // the old separate write could fail after `arrived` was stamped,
      // and every retry early-returned, permanently undercounting.
      return await _db.runTransaction<bool>((Transaction tx) async {
        // ALL reads before ANY write — the request doc is read too so
        // the status gate below sees committed state.
        final DocumentSnapshot<Map<String, dynamic>> reqSnap =
            await tx.get(requestRef);
        final DocumentSnapshot<Map<String, dynamic>> snap =
            await tx.get(ref);
        if (!snap.exists || snap.data()?['arrived'] == true) {
          return true; // already arrived (or gone)
        }
        // Arrival is meaningless once the request is fulfilled/closed —
        // same gate cancelPledge/setOnMyWay apply. Skip silently.
        if (!reqSnap.exists ||
            (reqSnap.data()?['status'] ?? 'open') != 'open') {
          return true;
        }
        tx.set(ref, <String, dynamic>{
          'arrived': true,
          'arrivedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        tx.set(requestRef, <String, dynamic>{
          'collectedUnits': FieldValue.increment(1),
        }, SetOptions(merge: true));
        return true;
      });
    } catch (e) {
      debugPrint('confirmArrival failed: $e');
      return false;
    }
  }

  /// Repairs owed `pledgedUnits` decrements: a `pledge_cancels`
  /// tombstone whose pledge doc is already gone means the counter -1
  /// never committed (app died between delete and batch). The tombstone
  /// is the "decrement owed" marker — consume it exactly like the
  /// !pledgeExists branch of [cancelPledge]. Called once at provider
  /// init; best-effort, never throws.
  static Future<void> sweepOwedDecrements() async {
    final String? uid = _myUid;
    if (uid == null) return;
    try {
      final QuerySnapshot<Map<String, dynamic>> snap = await _db
          .collection('pledge_cancels')
          .where('userId', isEqualTo: uid)
          .get();
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
          in snap.docs) {
        final String rid =
            (doc.data()['requestId'] as String?) ??
                (doc.id.endsWith('_$uid')
                    ? doc.id.substring(0, doc.id.length - uid.length - 1)
                    : doc.id);
        try {
          final bool pledgeExists =
              (await _col(rid).doc(uid).get()).exists;
          if (pledgeExists) continue; // cancel still in flight — skip
          // counted:false tombstones mark pledges whose +1 never
          // committed — no decrement is owed for them.
          if (doc.data()['counted'] == false) {
            try {
              await doc.reference.delete();
            } catch (_) {}
            continue;
          }
          // Pre-check the request: if it's gone OR pledgedUnits is
          // already 0 the -1 write is rules-denied — the batch would
          // fail forever and the tombstone would retry on EVERY app
          // start. Consume the tombstone without decrementing instead
          // (the owed decrement is provably impossible).
          final DocumentSnapshot<Map<String, dynamic>> reqSnap =
              await _db.collection('requests').doc(rid).get();
          if (!reqSnap.exists) {
            await doc.reference.delete();
            continue;
          }
          final int units =
              (reqSnap.data()?['pledgedUnits'] as num?)?.toInt() ?? 0;
          if (units <= 0) {
            await doc.reference.delete();
            continue;
          }
          final WriteBatch batch = _db.batch();
          batch.delete(doc.reference);
          batch.set(
              _db.collection('requests').doc(rid),
              <String, dynamic>{
                'pledgedUnits': FieldValue.increment(-1),
              },
              SetOptions(merge: true));
          await batch.commit();
        } catch (e) {
          debugPrint('owed decrement sweep failed for $rid: $e');
        }
      }
    } catch (e) {
      debugPrint('owed decrement sweep failed: $e');
    }
  }

  /// Repairs the OTHER counter drift: a pledge doc that exists but was
  /// never counted (`countedAt` absent + `pledgedUnits` never +1'd —
  /// the counted batch died mid-flight and the UI never re-calls
  /// pledge() for an already-pledged request). Re-runs the exact same
  /// countedAt+increment batch pledge() uses; rules make it exactly-once
  /// (countedAt absent) and the 1-hour pledge-age bound limits the
  /// repair window — older drift is a documented limitation. Called
  /// once at provider init; best-effort, never throws.
  static Future<void> sweepUncountedPledges() async {
    final String? uid = _myUid;
    if (uid == null) return;
    try {
      final QuerySnapshot<Map<String, dynamic>> snap = await _db
          .collectionGroup('pledges')
          .where('uid', isEqualTo: uid)
          .get();
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
          in snap.docs) {
        try {
          final Map<String, dynamic> m = doc.data();
          if (m['countedAt'] != null) continue;
          // Only repair pledges inside the rules' 1-hour age window —
          // an older uncounted pledge would be denied anyway and would
          // retry on EVERY app start forever.
          final Object? created = m['createdAt'];
          final DateTime? createdAt = created is Timestamp
              ? created.toDate()
              : (created is int
                  ? DateTime.fromMillisecondsSinceEpoch(created)
                  : null);
          if (createdAt == null ||
              DateTime.now().difference(createdAt) >
                  const Duration(hours: 1)) {
            continue;
          }
          final List<String> segs = doc.reference.path.split('/');
          if (segs.length < 4 ||
              segs[0] != 'requests' ||
              segs[2] != 'pledges') {
            continue;
          }
          final String requestId = segs[1];
          // +1 is counted client-side (exactly-once via countedAt +
          // the pledge_counts marker) — see _commitPledgeCount.
          await _commitPledgeCountWithMarker(requestId);
        } catch (e) {
          debugPrint('uncounted pledge repair failed: $e');
        }
      }
    } catch (e) {
      debugPrint('uncounted pledge sweep failed: $e');
    }
  }

  /// Writes the single-use `pledge_counts` marker then commits the
  /// `pledgedUnits` +1 — shared by [pledge] and the repair sweep.
  static Future<void> _commitPledgeCountWithMarker(String requestId) async {
    final String? uid = _myUid;
    if (uid == null || requestId.isEmpty) return;
    try {
      await _db.collection('pledge_counts').doc('${requestId}_$uid').set(
          <String, dynamic>{
            'requestId': requestId,
            'userId': uid,
            'createdAt': FieldValue.serverTimestamp(),
          });
    } catch (_) {}
    await _commitPledgeCount(
        pledgeRef: _col(requestId).doc(uid),
        requestId: requestId,
        uid: uid);
  }

  /// Commits the `pledgedUnits` +1 exactly once, as a TRANSACTION on
  /// the pledge doc. cancelPledge's tombstone write is a transaction on
  /// the same doc, so optimistic concurrency serializes the pair:
  /// whichever commits second re-reads `countedAt`/`counted` and the
  /// outcome stays consistent (a +1 can never land after a
  /// counted:false tombstone — the rules' `counted != false` check
  /// would deny it at commit anyway). Skips silently when the pledge
  /// is gone or already counted.
  static Future<void> _commitPledgeCount({
    required DocumentReference<Map<String, dynamic>> pledgeRef,
    required String requestId,
    required String uid,
  }) async {
    await _db.runTransaction((Transaction tx) async {
      final DocumentSnapshot<Map<String, dynamic>> pledgeSnap =
          await tx.get(pledgeRef);
      if (!pledgeSnap.exists ||
          pledgeSnap.data()?['countedAt'] != null) {
        return;
      }
      tx.set(pledgeRef, <String, dynamic>{
        'countedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      tx.set(_db.collection('requests').doc(requestId),
          <String, dynamic>{
            'pledgedUnits': FieldValue.increment(1),
          }, SetOptions(merge: true));
      tx.delete(_db
          .collection('pledge_counts')
          .doc('${requestId}_$uid'));
    });
  }

  /// Cancels the current user's pledge: tombstone -> delete pledge ->
  /// decrement `pledgedUnits` + consume tombstone in one batch.
  ///
  /// The `pledge_cancels` tombstone is what the security rules check for
  /// the -1 counter write: it can only be created while the pledge doc
  /// exists and is deleted in the same batch as the decrement, so the
  /// decrement is provably single-use (it cannot be replayed). Only open
  /// requests may be cancelled — a fulfilled/closed request keeps its
  /// pledge records for donations/ratings.
  static Future<bool> cancelPledge(String requestId) async {
    final String? uid = _myUid;
    if (uid == null || requestId.isEmpty) return false;
    final DocumentReference<Map<String, dynamic>> pledgeRef =
        _col(requestId).doc(uid);
    final DocumentReference<Map<String, dynamic>> tombRef = _db
        .collection('pledge_cancels')
        .doc('${requestId}_$uid');
    try {
      // Guard: the request must still be open, and a pledge must exist —
      // anything else means there is nothing (left) to cancel.
      final DocumentSnapshot<Map<String, dynamic>> req = await _db
          .collection('requests')
          .doc(requestId)
          .get();
      if (!req.exists ||
          (req.data()?['status'] ?? 'open') != 'open') {
        return false;
      }
      final DocumentSnapshot<Map<String, dynamic>> pledgeSnap =
          await pledgeRef.get();
      final bool pledgeExists = pledgeSnap.exists;
      final DocumentSnapshot<Map<String, dynamic>> tombSnap =
          await tombRef.get();
      final bool tombExists = tombSnap.exists;
      if (!pledgeExists) {
        // A tombstone stamped counted:false marks a pledge whose +1
        // never committed (cancel raced the counted batch) — there is
        // no decrement owed; consume the marker without touching
        // pledgedUnits.
        if (tombExists && tombSnap.data()?['counted'] == false) {
          try {
            await tombRef.delete();
          } catch (_) {}
          return true;
        }
        // Pledge already gone. If the tombstone is STILL there, the
        // pledgedUnits -1 never committed (the old code deleted the
        // tombstone on failure and this path returned early — the
        // counter drifted +1 forever). The tombstone's existence IS
        // the "decrement owed" marker: it can only be consumed by the
        // decrement batch below, so retry it now.
        if (!tombExists) return true;
        // pledgedUnits may already be 0 (counter drift) — the -1 write
        // is then rules-denied and the tombstone would retry forever.
        // Consume it without decrementing when the owed -1 is
        // provably impossible.
        final int units =
            (req.data()?['pledgedUnits'] as num?)?.toInt() ?? 0;
        if (units <= 0) {
          try {
            await tombRef.delete();
          } catch (_) {}
          return true;
        }
        try {
          final WriteBatch owed = _db.batch();
          owed.delete(tombRef);
          owed.set(
              _db.collection('requests').doc(requestId),
              <String, dynamic>{
                'pledgedUnits': FieldValue.increment(-1),
              },
              SetOptions(merge: true));
          await owed.commit();
        } catch (e) {
          debugPrint('owed pledgedUnits decrement failed: $e');
        }
        return true;
      }
      // Clear a stale tombstone left by an earlier failed cancel, then
      // create a fresh one (rules require the pledge doc to exist).
      if (tombExists) {
        try {
          await tombRef.delete();
        } catch (_) {}
      }
      // Tombstone write inside a TRANSACTION that reads the pledge doc:
      // the counted +1 (_commitPledgeCount) is a transaction on the
      // same doc, so optimistic concurrency serializes the two —
      // whichever commits second re-reads countedAt and picks the
      // consistent `counted` value. A plain read-then-set left a
      // window where a +1 could land after counted:false was stamped,
      // orphaning the increment forever.
      await _db.runTransaction((Transaction tx) async {
        final DocumentSnapshot<Map<String, dynamic>> fresh =
            await tx.get(pledgeRef);
        final Object? pledgeCreated = fresh.data()?['createdAt'];
        final DateTime? pledgeCreatedAt = pledgeCreated is Timestamp
            ? pledgeCreated.toDate()
            : null;
        tx.set(tombRef, <String, dynamic>{
          'userId': uid,
          'requestId': requestId,
          // countedAt is stamped atomically with the +1 — a cancel that
          // races the counted batch sees it absent, and the rules then
          // refuse the -1 (no phantom decrement for a pledge that was
          // never counted). LEGACY pledges (pre-marker era) were +1'd
          // by the old code without ever stamping countedAt — after the
          // rules' 1-hour +1 window they can never be counted, so they
          // are treated as counted or their owed -1 would be suppressed
          // forever (same age bound the rules apply).
          'counted': fresh.data()?['countedAt'] != null ||
              (pledgeCreatedAt != null &&
                  pledgeCreatedAt.isBefore(DateTime.now()
                      .subtract(const Duration(hours: 1)))),
          'createdAt': FieldValue.serverTimestamp(),
        });
      });
      await pledgeRef.delete();
      try {
        final WriteBatch batch = _db.batch();
        batch.delete(tombRef);
        batch.set(
            _db.collection('requests').doc(requestId),
            <String, dynamic>{
              'pledgedUnits': FieldValue.increment(-1),
            },
            SetOptions(merge: true));
        await batch.commit();
      } catch (e) {
        // Keep the tombstone: it now marks the decrement as OWED and
        // the !pledgeExists branch above retries it on the next call.
        // Deleting it here was the old bug — pledge gone, tombstone
        // gone, counter stuck at +1 with no repair path.
        debugPrint('pledgedUnits decrement failed (will retry): $e');
      }
      try {
        await _db
            .collection('pledge_index')
            .doc('${requestId}_$uid')
            .delete();
      } catch (e) {
        debugPrint('pledge_index delete failed: $e');
      }
      return true;
    } catch (e) {
      debugPrint('cancelPledge failed: $e');
      return false;
    }
  }
}
