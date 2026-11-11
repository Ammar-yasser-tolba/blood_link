/// UI data for one row in the Inbox conversation list.
class ConversationModel {
  final String name;
  final String message;
  final String time;
  final int unreadCount;

  /// Asset path for the avatar photo. `null` means no asset exists yet and a
  /// placeholder is shown.
  final String? avatarAsset;

  /// The admin row uses the Blood Link drop avatar instead of a photo.
  final bool isAdmin;

  const ConversationModel({
    required this.name,
    required this.message,
    required this.time,
    this.unreadCount = 0,
    this.avatarAsset,
    this.isAdmin = false,
  });
}
