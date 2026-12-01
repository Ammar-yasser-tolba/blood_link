import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

import '../../../assistant/data/core/constants/assistant_config.dart';
import '../../../notifications/data/services/app_prefs.dart';
import '../../../assistant/data/services/assistant_service.dart';
import '../../../notifications/data/services/push_service.dart';
import 'user_service.dart';

/// Firebase Auth wrapper. Accounts use REAL emails + password; the mobile
/// number stays a profile field stored on the `users` document.
///
/// Methods return `null` on success or a Firebase error CODE string
/// (`email-already-in-use`, `wrong-password`, ...) on failure — screens
/// translate codes through `authErrorText` in `app_strings.dart`.
class AuthService {
  AuthService._();

  static FirebaseAuth get _auth => FirebaseAuth.instance;

  static User? get currentUser => _auth.currentUser;
  static bool get isSignedIn => _auth.currentUser != null;

  /// Stream of auth state changes — drives splash/login routing.
  static Stream<User?> authStateChanges() => _auth.authStateChanges();

  /// Creates the Firebase account with the real email, then sends the
  /// verification email. Returns null on success, error code otherwise.
  static Future<String?> signUp({
    required String name,
    required String email,
    required String mobile,
    required String password,
  }) async {
    try {
      final UserCredential cred = await _auth
          .createUserWithEmailAndPassword(
              email: email.trim(), password: password);
      // The account now EXISTS — display-name and verification-email
      // failures must not surface as sign-up errors (a retry would hit
      // email-already-in-use on a half-created account). Log and move on;
      // the name is re-applied from the profile setup screen anyway.
      try {
        if (name.trim().isNotEmpty) {
          await cred.user?.updateDisplayName(name.trim());
        }
      } catch (e) {
        debugPrint('signUp displayName failed: $e');
      }
      try {
        await sendVerificationEmail();
      } catch (e) {
        debugPrint('signUp verification email failed: $e');
      }
      return null;
    } on FirebaseAuthException catch (e) {
      return e.code;
    } catch (e) {
      debugPrint('signUp failed: $e');
      return 'unknown';
    }
  }

  /// Email + password sign-in. Does NOT require email verification so demo
  /// and existing accounts keep working.
  static Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return null;
    } on FirebaseAuthException catch (e) {
      return e.code;
    } catch (e) {
      debugPrint('signIn failed: $e');
      return 'unknown';
    }
  }

  /// True for Firebase Auth codes that mean the user dismissed the
  /// Google account sheet (Android Credential Manager reports
  /// 'cancelled' / 'user-cancelled' depending on the platform path).
  static bool _isCancelled(String code) =>
      code == 'cancelled' || code == 'user-cancelled';

  /// Google sign-in via Firebase Auth's provider flow (Credential
  /// Manager on Android). The previous google_sign_in v7 path required a
  /// `serverClientId` web client that this project does not have, so
  /// `authenticate()` always threw clientConfigurationError. Returns
  /// null on success, `'cancelled'` when the user dismisses the sheet,
  /// or an error code string otherwise.
  static Future<String?> signInWithGoogle() async {
    try {
      await _auth.signInWithProvider(GoogleAuthProvider());
      return null;
    } on FirebaseAuthException catch (e) {
      return _isCancelled(e.code) ? 'cancelled' : e.code;
    } catch (e) {
      debugPrint('signInWithGoogle failed: $e');
      return 'unknown';
    }
  }

  static Future<String?> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return null;
    } on FirebaseAuthException catch (e) {
      return e.code;
    } catch (e) {
      debugPrint('sendPasswordReset failed: $e');
      return 'unknown';
    }
  }

  /// (Re)sends the Firebase email-verification link to the current user.
  /// Returns null on success, an error code on failure — including
  /// 'no-user' when nobody is signed in (previously returned null =
  /// "success" and callers showed a fake confirmation).
  static Future<String?> sendVerificationEmail() async {
    final User? u = _auth.currentUser;
    if (u == null) return 'no-user';
    try {
      await u.sendEmailVerification();
      return null;
    } on FirebaseAuthException catch (e) {
      return e.code;
    } catch (e) {
      debugPrint('sendVerificationEmail failed: $e');
      return 'unknown';
    }
  }

  /// Reloads the current user from Firebase and returns the fresh
  /// `emailVerified` flag (null when there is no signed-in user).
  static Future<bool?> reloadEmailVerified() async {
    final User? user = _auth.currentUser;
    if (user == null) return null;
    try {
      await user.reload();
      return user.emailVerified;
    } catch (e) {
      debugPrint('reloadEmailVerified failed: $e');
      return user.emailVerified;
    }
  }

  /// True when the signed-in account has an email+password provider —
  /// Google-only accounts have no password and need different flows.
  static bool get hasPasswordProvider {
    final User? user = _auth.currentUser;
    if (user == null) return false;
    return user.providerData
        .any((UserInfo p) => p.providerId == 'password');
  }

  /// Re-authenticates the current Google-only user through Firebase
  /// Auth's provider flow — no manual idToken needed. Returns null on
  /// success, an error code otherwise.
  static Future<String?> _reauthenticateGoogle() async {
    final User? user = _auth.currentUser;
    if (user == null) return 'unknown';
    try {
      await user.reauthenticateWithProvider(GoogleAuthProvider());
      return null;
    } on FirebaseAuthException catch (e) {
      return _isCancelled(e.code) ? 'cancelled' : e.code;
    } catch (e) {
      debugPrint('google reauth failed: $e');
      return 'unknown';
    }
  }

  /// Sets a password on a Google-only account (they have none). Re-auths
  /// with Google first when Firebase demands a recent login.
  static Future<String?> setPassword(String newPassword) async {
    final User? user = _auth.currentUser;
    if (user == null) return 'unknown';
    try {
      await user.updatePassword(newPassword);
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        final String? reauth = await _reauthenticateGoogle();
        if (reauth != null) return reauth;
        try {
          await user.updatePassword(newPassword);
          return null;
        } on FirebaseAuthException catch (e2) {
          return e2.code;
        }
      }
      return e.code;
    } catch (e) {
      debugPrint('setPassword failed: $e');
      return 'unknown';
    }
  }

  /// Deletes a Google-only account: re-authenticates with a fresh Google
  /// credential, runs the same cleanup as [deleteAccountWithPassword],
  /// then deletes the auth account.
  static Future<String?> deleteAccountWithGoogle() async {
    final User? user = _auth.currentUser;
    if (user == null) return 'unknown';
    final String? reauth = await _reauthenticateGoogle();
    if (reauth != null) return reauth == 'cancelled' ? 'cancelled' : reauth;
    return _deleteAccount(user);
  }

  /// Server-side account deletion (POST {assistantBaseUrl}/account/delete).
  /// The server verifies the caller's Firebase ID token, purges all owned
  /// data with the admin SDK (which bypasses security rules), and deletes
  /// the Auth user LAST — the only ordering that cannot leave a zombie
  /// account whose data was destroyed but whose login still works.
  /// Returns true on success; false means the caller falls back to the
  /// local best-effort flow.
  static Future<bool> _deleteViaServer(User user) async {
    HttpClient? client;
    try {
      final String? idToken = await user.getIdToken(true);
      if (idToken == null) return false;
      client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 15);
      final Uri uri = Uri.parse('$assistantBaseUrl/account/delete');
      final HttpClientRequest req = await client.postUrl(uri);
      req.headers.set('Authorization', 'Bearer $idToken');
      req.headers.set('Content-Type', 'application/json');
      req.headers.set('X-App-Key', appApiKey);
      req.add(utf8.encode('{}'));
      final HttpClientResponse res = await req
          .close()
          .timeout(const Duration(seconds: 30));
      await res.drain<void>();
      return res.statusCode == 200;
    } catch (e) {
      debugPrint('server account delete failed: $e');
      return false;
    } finally {
      client?.close(force: true);
    }
  }

  /// Shared post-reauthentication deletion: Storage avatar, user doc,
  /// owned requests/donors, then the auth account itself.
  static Future<String?> _deleteAccount(User user) async {
    final String uid = user.uid;
    // Force a fresh token BEFORE any destructive cleanup — a stale
    // session must abort here, not halfway through data deletion.
    try {
      await user.getIdToken(true);
    } catch (e) {
      debugPrint('token refresh before delete failed: $e');
      return 'delete-failed';
    }
    // Preferred path: the server deletes Auth LAST after a full admin-SDK
    // purge — no zombie-account window. Local flow remains as fallback.
    if (await _deleteViaServer(user)) {
      await signOut();
      return null;
    }
    await _deleteAvatar(uid);
    if (!await UserService.deleteUserDoc()) return 'delete-failed';
    await _deleteOwnedContent(uid);
    try {
      await user.delete();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        // Fresh Google credential covers Google-only accounts; password
        // accounts retry through the password path instead.
        final String? retry = await _reauthenticateGoogle();
        if (retry != null) {
          debugPrint('delete retry reauth failed: $retry');
          return 'delete-failed';
        }
        try {
          final User? retryUser = _auth.currentUser;
          if (retryUser == null) return 'delete-failed';
          await retryUser.delete();
        } catch (e2) {
          debugPrint('delete retry failed: $e2');
          return 'delete-failed';
        }
      } else {
        debugPrint('user.delete failed: ${e.code}');
        return 'delete-failed';
      }
    } catch (e) {
      debugPrint('user.delete failed: $e');
      return 'delete-failed';
    }
    await signOut();
    return null;
  }

  /// Deletes the Firebase account (caller deletes Firestore data first).
  static Future<void> deleteAccount() async {
    try {
      await _auth.currentUser?.delete();
    } catch (e) {
      debugPrint('deleteAccount auth error: $e');
    }
    await signOut();
  }

  /// Full account deletion, ordered so no half-deleted state remains:
  ///
  /// 1. Re-authenticate with EmailAuthCredential(email, password) — on
  ///    failure nothing is touched and the error code is returned.
  /// 2. Best-effort delete of the Storage avatar, the `users` doc, and the
  ///    user's own `requests`/`donors` docs.
  /// 3. `currentUser.delete()`; on `requires-recent-login` we sign in once
  ///    more with the same credentials and retry exactly once.
  /// 4. Only after the auth account is gone do we sign out.
  ///
  /// Returns null on success, an error code/message otherwise.
  static Future<String?> deleteAccountWithPassword(String password) async {
    final User? user = _auth.currentUser;
    final String? email = user?.email;
    if (user == null || email == null) return 'unknown';

    try {
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: email, password: password),
      );
    } on FirebaseAuthException catch (e) {
      return e.code; // wrong-password etc. — nothing was deleted
    } catch (e) {
      debugPrint('reauthenticate failed: $e');
      return 'unknown';
    }

    final String uid = user.uid;

    // Force a fresh token BEFORE any destructive cleanup — a stale
    // session must abort here, not halfway through data deletion.
    try {
      await user.getIdToken(true);
    } catch (e) {
      debugPrint('token refresh before delete failed: $e');
      return 'delete-failed';
    }

    // Preferred path: server-side purge + auth delete (safe ordering).
    if (await _deleteViaServer(user)) {
      await signOut();
      return null;
    }

    // 2. Firestore + Storage cleanup (best effort).
    await _deleteAvatar(uid);
    if (!await UserService.deleteUserDoc()) return 'delete-failed';
    await _deleteOwnedContent(uid);

    // 3. Auth account deletion with one requires-recent-login retry.
    try {
      await user.delete();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        try {
          await _auth.signInWithEmailAndPassword(
            email: email,
            password: password,
          );
          await _auth.currentUser?.delete();
        } catch (e2) {
          debugPrint('delete retry failed: $e2');
          return 'delete-failed';
        }
      } else {
        debugPrint('user.delete failed: ${e.code}');
        return 'delete-failed';
      }
    } catch (e) {
      debugPrint('user.delete failed: $e');
      return 'delete-failed';
    }

    // 4. Auth account is gone — sign out locally.
    await signOut();
    return null;
  }

  /// Changes the signed-in user's password: re-authenticates with the
  /// current password first (wrong password -> nothing changes), then
  /// `updatePassword`. On `requires-recent-login` the re-auth is retried
  /// once before giving up. Returns null on success, error code otherwise.
  static Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final User? user = _auth.currentUser;
    final String? email = user?.email;
    if (user == null || email == null) return 'unknown';

    Future<void> reauth() => user.reauthenticateWithCredential(
          EmailAuthProvider.credential(
            email: email,
            password: currentPassword,
          ),
        );

    try {
      await reauth();
    } on FirebaseAuthException catch (e) {
      return e.code; // wrong-password etc. — nothing changed
    } catch (e) {
      debugPrint('changePassword reauth failed: $e');
      return 'unknown';
    }

    try {
      await user.updatePassword(newPassword);
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        try {
          await reauth();
          await user.updatePassword(newPassword);
          return null;
        } on FirebaseAuthException catch (e2) {
          return e2.code;
        } catch (e2) {
          debugPrint('changePassword retry failed: $e2');
          return 'unknown';
        }
      }
      return e.code;
    } catch (e) {
      debugPrint('changePassword failed: $e');
      return 'unknown';
    }
  }

  static Future<void> _deleteAvatar(String uid) async {
    try {
      await FirebaseStorage.instance
          .ref('users/$uid/avatar.jpg')
          .delete();
    } catch (_) {
      // No avatar uploaded — fine.
    }
  }

  /// Best-effort removal of everything the deleted user owns or authored,
  /// so their data does not linger in public lists. Runs while still
  /// authenticated (rules require it); every step is isolated so one
  /// failure never blocks the auth-account deletion.
  static Future<void> _deleteOwnedContent(String uid) async {
    final FirebaseFirestore db = FirebaseFirestore.instance;
    for (final String collection in <String>['requests', 'donors']) {
      try {
        final QuerySnapshot<Map<String, dynamic>> snap = await db
            .collection(collection)
            .where('ownerId', isEqualTo: uid)
            .get();
        // Deleting a parent doc does NOT remove its subcollections —
        // requests/{id}/pledges would orphan. Clear them first.
        if (collection == 'requests') {
          for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
              in snap.docs) {
            try {
              final QuerySnapshot<Map<String, dynamic>> pledges = await doc
                  .reference
                  .collection('pledges')
                  .get();
              await _deleteDocs(
                  db, pledges.docs.map((d) => d.reference).toList());
              // Other users' pledge_index/pledge_cancels/pledge_counts
              // mirror docs for THIS request — the rules let the request
              // owner delete them only while the request doc still
              // exists (get() check), so this MUST run before the
              // requests are deleted. A where('requestId') query is
              // DENIED (read rules only expose the caller's own mirror
              // docs), so delete the deterministic {requestId}_{uid} ids
              // directly — pledges doc ids ARE the pledger uids.
              for (final QueryDocumentSnapshot<Map<String, dynamic>> p
                  in pledges.docs) {
                for (final String col in <String>[
                    'pledge_index', 'pledge_cancels', 'pledge_counts']) {
                  try {
                    await db
                        .collection(col)
                        .doc('${doc.id}_${p.id}')
                        .delete();
                  } catch (_) {}
                }
              }
            } catch (e) {
              debugPrint('cleanup request pledges failed: $e');
            }
          }
        }
        await _deleteDocs(db, snap.docs.map((d) => d.reference).toList());
      } catch (e) {
        debugPrint('cleanup $collection failed: $e');
      }
    }
    // The user's own chat messages (conversations/{id}/messages) —
    // collectionGroup finds them across every conversation. The shared
    // conversation doc stays so the other participant keeps their side.
    try {
      final QuerySnapshot<Map<String, dynamic>> snap = await db
          .collectionGroup('messages')
          .where('senderId', isEqualTo: uid)
          .get();
      await _deleteDocs(db, snap.docs.map((d) => d.reference).toList());
    } catch (e) {
      debugPrint('cleanup messages failed: $e');
    }
    // Bookings: each live booking contributed +1 to booking_counts —
    // deleting the docs without decrementing leaves demand counts
    // inflated forever. Repair per (bankId, date) BEFORE deleting.
    try {
      final QuerySnapshot<Map<String, dynamic>> bookings = await db
          .collection('bookings')
          .where('userId', isEqualTo: uid)
          .get();
      final Map<String, int> owed = <String, int>{};
      for (final QueryDocumentSnapshot<Map<String, dynamic>> d
          in bookings.docs) {
        final String? bankId = d.data()['bankId'] as String?;
        final String? day = d.data()['date'] as String?;
        if (bankId == null || day == null || day.isEmpty) continue;
        owed['${bankId}_$day'] = (owed['${bankId}_$day'] ?? 0) + 1;
      }
      for (final MapEntry<String, int> e in owed.entries) {
        try {
          final DocumentReference<Map<String, dynamic>> countRef =
              db.collection('booking_counts').doc(e.key);
          final DocumentSnapshot<Map<String, dynamic>> snap =
              await countRef.get();
          final int count =
              (snap.data()?['count'] as num?)?.toInt() ?? 0;
          if (snap.exists && count > 0) {
            await countRef.set(<String, dynamic>{
              'count': count - e.value < 0 ? 0 : count - e.value,
              'updatedAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
          }
        } catch (_) {}
      }
      await _deleteDocs(db, bookings.docs.map((d) => d.reference).toList());
    } catch (e) {
      debugPrint('cleanup bookings failed: $e');
    }
    // Collections keyed by a plain userId/blockerId field.
    for (final MapEntry<String, String> entry in <MapEntry<String, String>>[
      const MapEntry<String, String>('pledge_index', 'userId'),
      // pledge_cancels is handled in the pledge section below — a
      // tombstone whose pledge is already gone marks an OWED
      // pledgedUnits decrement; bulk-deleting it here would destroy
      // the only repair marker and leave the counter inflated forever.
      const MapEntry<String, String>('watches', 'userId'),
      const MapEntry<String, String>('health_logs', 'userId'),
      const MapEntry<String, String>('notifications', 'userId'),
      const MapEntry<String, String>('notifications', 'requestOwnerId'),
      const MapEntry<String, String>('blocks', 'blockerId'),
      // Reports authored by the deleted user — orphaned rows would keep
      // their reporterId/name PII after the account is gone.
      const MapEntry<String, String>('reports', 'reporterId'),
      // NOTE: conversation_tombstones are create-only/permanent by
      // design (rules deny delete) — the server-side /account/delete
      // endpoint removes them; the client cannot.
    ]) {
      try {
        final QuerySnapshot<Map<String, dynamic>> snap = await db
            .collection(entry.key)
            .where(entry.value, isEqualTo: uid)
            .get();
        await _deleteDocs(db, snap.docs.map((d) => d.reference).toList());
      } catch (e) {
        debugPrint('cleanup ${entry.key} failed: $e');
      }
    }
    // 1:1 conversations embed participantIds + participantNames (real
    // name PII) — deleting the doc removes them from both inboxes. The
    // messages subcollection is left orphaned (unreadable without the
    // parent; rules block its deletion for the other participant) —
    // the server-side endpoint removes it fully via recursiveDelete.
    try {
      final QuerySnapshot<Map<String, dynamic>> convs = await db
          .collection('conversations')
          .where('participantIds', arrayContains: uid)
          .get();
      for (final QueryDocumentSnapshot<Map<String, dynamic>> d
          in convs.docs) {
        // Tombstone before delete — orphaned messages must not become
        // world-readable (see conversation_tombstones rules).
        try {
          await db
              .collection('conversation_tombstones')
              .doc(d.id)
              .set(<String, dynamic>{
            'userId': uid,
            'createdAt': FieldValue.serverTimestamp(),
          });
        } catch (_) {}
      }
      await _deleteDocs(db, convs.docs.map((d) => d.reference).toList());
    } catch (e) {
      debugPrint('cleanup conversations failed: $e');
    }
    // Pledges live in requests/{id}/pledges — a collectionGroup query
    // finds every pledge the user ever made (doc id = pledger uid, and
    // the `uid` field mirrors it). The pledgedUnits -1 rule now requires
    // a single-use `pledge_cancels` tombstone, so per pledge the order
    // is: create tombstone (pledge must still exist) -> delete pledge ->
    // batch[tombstone delete + counter decrement].
    //
    // FIRST: sweep owed decrements — a pledge_cancels tombstone whose
    // pledge doc is already gone means a mid-cancel crash left
    // pledgedUnits +1 with the decrement still owed. Apply it now,
    // BEFORE any tombstone is deleted, exactly like
    // PledgeService.sweepOwedDecrements.
    try {
      final QuerySnapshot<Map<String, dynamic>> tombs = await db
          .collection('pledge_cancels')
          .where('userId', isEqualTo: uid)
          .get();
      for (final QueryDocumentSnapshot<Map<String, dynamic>> t
          in tombs.docs) {
        final String rid =
            (t.data()['requestId'] as String?) ?? '';
        if (rid.isEmpty) continue;
        // counted:false tombstones mark pledges whose +1 never
        // committed — no decrement is owed; just drop the marker.
        if (t.data()['counted'] == false) {
          try {
            await t.reference.delete();
          } catch (_) {}
          continue;
        }
        try {
          final bool pledgeExists = await db
              .collection('requests')
              .doc(rid)
              .collection('pledges')
              .doc(uid)
              .get()
              .then((d) => d.exists);
          if (pledgeExists) continue; // live pledge — pledge loop below
          final DocumentSnapshot<Map<String, dynamic>> reqSnap =
              await db.collection('requests').doc(rid).get();
          if (reqSnap.exists) {
            // Floor check like PledgeService.sweepOwedDecrements: if the
            // counter already drifted to 0 the -1 write is rules-denied
            // and the whole batch fails — leaving this tombstone an
            // undeletable orphan after account deletion. Consume it
            // without decrementing instead.
            final int units =
                (reqSnap.data()?['pledgedUnits'] as num?)?.toInt() ?? 0;
            if (units <= 0) {
              await t.reference.delete();
              continue;
            }
            final WriteBatch owed = db.batch();
            owed.delete(t.reference);
            owed.set(
                db.collection('requests').doc(rid),
                <String, dynamic>{
                  'pledgedUnits': FieldValue.increment(-1),
                },
                SetOptions(merge: true));
            await owed.commit();
          } else {
            // Request already gone — nothing to decrement; drop the
            // tombstone so it doesn't linger after account deletion.
            await t.reference.delete();
          }
        } catch (e) {
          debugPrint('owed decrement ${t.reference.path} failed: $e');
        }
      }
    } catch (e) {
      debugPrint('pledge_cancels sweep failed: $e');
    }
    try {
      final QuerySnapshot<Map<String, dynamic>> snap = await db
          .collectionGroup('pledges')
          .where('uid', isEqualTo: uid)
          .get();
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
          in snap.docs) {
        final List<String> segs = doc.reference.path.split('/');
        if (segs.length < 4 ||
            segs[0] != 'requests' ||
            segs[2] != 'pledges') {
          continue;
        }
        final String requestId = segs[1];
        // countedAt is stamped atomically with the +1 — a pledge whose
        // counter batch never committed owes NO decrement (the server
        // /account/delete path makes the same check). LEGACY pledges
        // (pre-marker era, +1'd without a stamp) count as counted once
        // they are past the rules' 1-hour +1 window — same rule as
        // PledgeService.cancelPledge's tombstone.
        final Object? pledgeCreated = doc.data()['createdAt'];
        final DateTime? pledgeCreatedAt = pledgeCreated is Timestamp
            ? pledgeCreated.toDate()
            : null;
        final bool counted = doc.data()['countedAt'] != null ||
            (pledgeCreatedAt != null &&
                pledgeCreatedAt.isBefore(
                    DateTime.now().subtract(const Duration(hours: 1))));
        final DocumentReference<Map<String, dynamic>> tombRef = db
            .collection('pledge_cancels')
            .doc('${requestId}_$uid');
        try {
          // A stale tombstone may already exist (in-flight cancel OR a
          // leftover counted:false marker from an older uncounted
          // cancel). set() on it is an UPDATE the rules deny — and
          // keeping a counted:false tombstone would suppress the -1
          // this COUNTED pledge owes (rules check counted != false).
          // Delete + recreate, exactly like PledgeService.cancelPledge.
          try {
            await tombRef.delete();
          } catch (_) {}
          await tombRef.set(<String, dynamic>{
            'userId': uid,
            'requestId': requestId,
            'counted': counted,
            'createdAt': FieldValue.serverTimestamp(),
          });
          await doc.reference.delete();
          // Guard: decrementing a deleted request would CREATE a ghost
          // doc via set-merge — only write when it still exists, and
          // only when this pledge's +1 actually committed.
          final DocumentSnapshot<Map<String, dynamic>> reqSnap =
              await db.collection('requests').doc(requestId).get();
          if (reqSnap.exists && counted) {
            final WriteBatch batch = db.batch();
            batch.delete(tombRef);
            batch.set(
                db.collection('requests').doc(requestId),
                <String, dynamic>{
                  'pledgedUnits': FieldValue.increment(-1),
                },
                SetOptions(merge: true));
            await batch.commit();
          } else {
            await tombRef.delete();
          }
        } catch (e) {
          debugPrint('pledge cleanup ${doc.reference.path} failed: $e');
        }
      }
    } catch (e) {
      debugPrint('cleanup pledges failed: $e');
    }
    // The donor's own donation history subcollection.
    try {
      final QuerySnapshot<Map<String, dynamic>> snap = await db
          .collection('users')
          .doc(uid)
          .collection('donations')
          .get();
      await _deleteDocs(db, snap.docs.map((d) => d.reference).toList());
    } catch (e) {
      debugPrint('cleanup donations failed: $e');
    }
    // Content the deleted user AUTHORED on other people's records:
    // ratings they wrote as request owner, thank-you notes they posted,
    // and their rating aggregate markers. Rules allow the owner to
    // delete each of these (requestOwnerId/ownerId == auth.uid).
    for (final MapEntry<String, String> entry
        in <MapEntry<String, String>>[
      const MapEntry<String, String>('ratings', 'requestOwnerId'),
      const MapEntry<String, String>('thank_yous', 'ownerId'),
      const MapEntry<String, String>('rating_marks', 'ownerId'),
    ]) {
      try {
        final QuerySnapshot<Map<String, dynamic>> snap = await db
            .collection(entry.key)
            .where(entry.value, isEqualTo: uid)
            .get();
        await _deleteDocs(db, snap.docs.map((d) => d.reference).toList());
      } catch (e) {
        debugPrint('cleanup ${entry.key} failed: $e');
      }
    }
    // Volunteer sign-ups + their private contact docs (mobile/email
    // PII). Query by ownerId — legacy entries may predate the
    // deterministic doc id. Rules now allow the owner to delete both.
    try {
      final QuerySnapshot<Map<String, dynamic>> vols = await db
          .collection('volunteers')
          .where('ownerId', isEqualTo: uid)
          .get();
      for (final QueryDocumentSnapshot<Map<String, dynamic>> v
          in vols.docs) {
        try {
          await v.reference
              .collection('private')
              .doc('contact')
              .delete();
        } catch (_) {}
      }
      await _deleteDocs(db, vols.docs.map((d) => d.reference).toList());
    } catch (e) {
      debugPrint('cleanup volunteers failed: $e');
    }
    // NOTE: notifications the user SENT (senderId == uid) keep
    // senderName — rules only let the recipient/request owner delete
    // them, so the client cannot clean these; the server-side
    // /account/delete endpoint anonymizes senderName instead.
    // Immutable-by-design docs keep their rows but lose the real name.
    await _anonymizeName(db, 'ratings', 'donorUid', 'donorName', uid);
    await _anonymizeName(db, 'thank_yous', 'donorUid', 'donorName', uid);
    await _anonymizeName(db, 'leaderboard', 'uid', 'name', uid);
  }

  /// Deletes [refs] in WriteBatches of at most 400 (Firestore limit is
  /// 500 writes per batch — leave headroom).
  static Future<void> _deleteDocs(
    FirebaseFirestore db,
    List<DocumentReference<Map<String, dynamic>>> refs,
  ) async {
    for (int i = 0; i < refs.length; i += 400) {
      final WriteBatch batch = db.batch();
      for (final DocumentReference<Map<String, dynamic>> ref
          in refs.skip(i).take(400)) {
        batch.delete(ref);
      }
      await batch.commit();
    }
  }

  /// Replaces the display-name field with 'Deleted user' on every doc in
  /// [collection] whose owner field equals [uid]. Rules allow this single
  /// field-diff update for the doc owner only.
  static Future<void> _anonymizeName(
    FirebaseFirestore db,
    String collection,
    String ownerField,
    String nameField,
    String uid,
  ) async {
    try {
      final QuerySnapshot<Map<String, dynamic>> snap = await db
          .collection(collection)
          .where(ownerField, isEqualTo: uid)
          .get();
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
          in snap.docs) {
        try {
          await doc.reference.set(<String, dynamic>{
            nameField: 'Deleted user',
          }, SetOptions(merge: true));
        } catch (e) {
          debugPrint('anonymize $collection/${doc.id} failed: $e');
        }
      }
    } catch (e) {
      debugPrint('anonymize $collection failed: $e');
    }
  }

  static Future<void> signOut() async {
    // Drop this device's FCM token BEFORE losing the uid — pushes must
    // stop reaching a signed-out device.
    await PushService.unregister();
    await _auth.signOut();
    await AppPrefs.setLoggedIn(false);
    await AppPrefs.clearProfileCache();
    // Assistant session state is per-account — never leak history or
    // cooldown into the next sign-in.
    AssistantService.reset();
  }
}
