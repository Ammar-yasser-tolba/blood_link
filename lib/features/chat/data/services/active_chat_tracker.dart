import 'package:firebase_auth/firebase_auth.dart';

/// Tracks which conversation the CURRENT user is actively viewing so
/// incoming-message notifications (in-app banner AND push) can be
/// suppressed while they are already reading the chat.
///
/// Process-local only — no Firestore writes.
///
/// Reference-counted per conversation: ChatScreen → profile → Chat can
/// stack a SECOND ChatScreen for the same (or another) conversation.
/// The old single-slot tracker was cleared unconditionally on dispose,
/// so popping the inner screen un-suppressed notifications for the
/// outer one still on display.
class ActiveChatTracker {
  ActiveChatTracker._();

  static final Map<String, int> _viewers = <String, int>{};
  static String? _userId;

  /// Marks [conversationId] as viewed by one more screen instance.
  /// [uid] defaults to the signed-in user.
  static void setActive(String? conversationId, {String? uid}) {
    _userId = uid ?? FirebaseAuth.instance.currentUser?.uid;
    if (conversationId == null || conversationId.isEmpty) return;
    _viewers[conversationId] = (_viewers[conversationId] ?? 0) + 1;
  }

  /// Removes one viewer of [conversationId] (screen disposed or switched
  /// to a different conversation). Other stacked viewers keep it active.
  static void leave(String? conversationId) {
    if (conversationId == null || conversationId.isEmpty) return;
    final int? n = _viewers[conversationId];
    if (n == null) return;
    if (n <= 1) {
      _viewers.remove(conversationId);
    } else {
      _viewers[conversationId] = n - 1;
    }
    if (_viewers.isEmpty) _userId = null;
  }

  /// Clears everything (kept for sign-out / test resets).
  static void clear() {
    _viewers.clear();
    _userId = null;
  }

  /// True when [recipientUid] is the signed-in user AND is currently
  /// viewing [conversationId] — notifications for it are redundant.
  static bool isViewing(String recipientUid, String conversationId) {
    return _userId != null &&
        _userId == recipientUid &&
        _viewers.containsKey(conversationId);
  }
}
