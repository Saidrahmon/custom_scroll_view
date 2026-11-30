import 'message.dart';

class Chat {
  const Chat({required this.id, required this.title, this.unreadCount = 0, this.lastReadMessageId, this.firstUnreadMessageId, this.lastMessage});

  final String id;
  final String title;

  final int unreadCount;
  final String? lastReadMessageId;
  final String? firstUnreadMessageId;

  final Message? lastMessage;

  Chat copyWith({String? title, int? unreadCount, String? lastReadMessageId, String? firstUnreadMessageId, bool clearFirstUnread = false, Message? lastMessage}) {
    return Chat(
      id: id,
      title: title ?? this.title,
      unreadCount: unreadCount ?? this.unreadCount,
      lastReadMessageId: lastReadMessageId ?? this.lastReadMessageId,
      firstUnreadMessageId: clearFirstUnread ? null : (firstUnreadMessageId ?? this.firstUnreadMessageId),
      lastMessage: lastMessage ?? this.lastMessage,
    );
  }
}
