/// One row in the Inbox conversation list (22/34/35).
class ChatConversation {
  const ChatConversation({
    required this.name,
    required this.lastMessage,
    required this.timestamp,
    this.unread = false,
  });

  final String name;
  final String lastMessage;
  final String timestamp;
  final bool unread;
}

/// One bubble inside a chat thread (36).
class ChatMessage {
  const ChatMessage({required this.text, this.outgoing = false});

  final String text;
  final bool outgoing;
}

/// Mock chat data. When Firebase is added only this service changes;
/// InboxScreen and ChatScreen keep reading from it.
class ChatService {
  ChatService._();

  static const List<ChatConversation> conversations = <ChatConversation>[
    ChatConversation(
      name: 'Chat with admin',
      lastMessage: 'saepe eveniet ut et voluptates',
      timestamp: 'Yesterday',
    ),
    ChatConversation(
      name: 'Jenny Wilson',
      lastMessage: 'saepe eveniet ut et voluptates',
      timestamp: '12:42 AM',
      unread: true,
    ),
    ChatConversation(
      name: 'Robert Fox',
      lastMessage: 'saepe eveniet ut et voluptates',
      timestamp: '12:42 AM',
    ),
  ];

  /// Conversations matching a name search; empty query returns all.
  static List<ChatConversation> searchConversations(String query) {
    final String q = query.trim().toLowerCase();
    if (q.isEmpty) return conversations;
    return conversations
        .where((ChatConversation c) => c.name.toLowerCase().contains(q))
        .toList(growable: false);
  }

  /// Sample thread shown by the Chat screen until real messaging exists.
  static const List<ChatMessage> sampleMessages = <ChatMessage>[
    ChatMessage(text: 'Hi, Kbn acn?'),
    ChatMessage(text: 'Sunt in culpa qui Officia deserunt'),
    ChatMessage(text: 'Sunt in culpa qui Officia deserunt', outgoing: true),
    ChatMessage(text: 'Sunt in culpa qui Officia deserunt', outgoing: true),
    ChatMessage(text: 'Sunt in culpa qui Officia deserunt'),
  ];
}
