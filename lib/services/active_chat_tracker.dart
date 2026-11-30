import 'package:firebase_auth/firebase_auth.dart';

/// Tracks which conversation the CURRENT user is actively viewing so
/// incoming-message notifications (in-app banner AND push) can be
/// suppressed while they are already reading the chat.
///
/// Set by `ChatScreen` on open, cleared on dispose / conversation
/// change. Process-local only — no Firestore writes.
class ActiveChatTracker {
  ActiveChatTracker._();

  static String? _conversationId;
  static String? _userId;

  /// Marks [conversationId] as the conversation [uid] is viewing.
  /// [uid] defaults to the signed-in user.
  static void setActive(String? conversationId, {String? uid}) {
    _conversationId = conversationId;
    _userId = uid ?? FirebaseAuth.instance.currentUser?.uid;
  }

  /// Clears the tracker (screen closed or conversation switched).
  static void clear() {
    _conversationId = null;
    _userId = null;
  }

  /// True when [recipientUid] is the signed-in user AND is currently
  /// viewing [conversationId] — notifications for it are redundant.
  static bool isViewing(String recipientUid, String conversationId) {
    return _userId != null &&
        _userId == recipientUid &&
        _conversationId != null &&
        _conversationId == conversationId;
  }
}
