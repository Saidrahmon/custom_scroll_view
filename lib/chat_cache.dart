import 'models/message.dart';

typedef CachedMessages = ({List<Message> messages, String? olderCursor, bool hasMoreOlder, String? newerCursor, bool hasMoreNewer});

class ChatCache {
  final Map<String, CachedMessages> _byChat = {};

  CachedMessages? read(String chatId) => _byChat[chatId];

  void save(String chatId, {required List<Message> messages, required String? olderCursor, required bool hasMoreOlder, required String? newerCursor, required bool hasMoreNewer}) {
    _byChat[chatId] = (messages: messages, olderCursor: olderCursor, hasMoreOlder: hasMoreOlder, newerCursor: newerCursor, hasMoreNewer: hasMoreNewer);
  }

  void clear(String chatId) => _byChat.remove(chatId);
}
