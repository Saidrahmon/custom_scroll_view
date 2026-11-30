import 'package:custom_listview/media_viewer/models/media.dart';
import 'package:custom_listview/models/chat.dart';
import 'package:flutter/material.dart';

import '../chat_cache.dart';
import '../models/message.dart';

class ChatRepository {
  static const String currentUserId = 'me';

  final ChatCache cache = ChatCache();

  static const Map<String, int> _messageCountByChat = {'user-4': 25, 'user-2': 100, 'user-5': 3};

  final List<Chat> _chats = [
    const Chat(id: 'user-1', title: 'Ali', unreadCount: 30, lastReadMessageId: 'user-1-m9970', firstUnreadMessageId: 'user-1-m9971'),
    const Chat(id: 'user-2', title: 'Malika', unreadCount: 10, lastReadMessageId: 'user-2-m90', firstUnreadMessageId: 'user-2-m91'),
    const Chat(id: 'user-3', title: 'Sardor', lastReadMessageId: 'user-3-m10000'),
    const Chat(id: 'user-4', title: 'Dilnoza', unreadCount: 25, firstUnreadMessageId: 'user-4-m1'),
    const Chat(id: 'user-5', title: 'Anvar', unreadCount: 3, firstUnreadMessageId: 'user-5-m1'),
  ];

  final Map<String, String> _lastSeenByUser = {};
  late final Map<String, List<Message>> _messagesByUser = {for (final chat in _chats) chat.id: _createMessagesFor(chat)};

  String? getLastSeenMessageId(String userId) {
    return _lastSeenByUser[userId];
  }

  void saveLastSeenMessageId({required String userId, required String messageId}) {
    _lastSeenByUser[userId] = messageId;
  }

  Future<List<Chat>> getChats() async {
    await Future.delayed(const Duration(milliseconds: 400));

    return [for (final chat in _chats) chat.copyWith(lastMessage: _messagesByUser[chat.id]?.last)];
  }

  Future<MessageWindow> loadAround({required String userId, required String anchorId, int olderLimit = 40, int newerLimit = 20}) async {
    await Future.delayed(const Duration(milliseconds: 300));

    // throw ArgumentError('Bunday user topilmadi: $userId');

    final messages = _messagesByUser[userId];
    if (messages == null) {
      throw ArgumentError('Bunday user topilmadi: $userId');
    }

    final anchorExists = messages.indexWhere((message) => message.id == anchorId) != -1;

    if (!anchorExists) {
      return MessageWindow(
        older: _readPage(userId: userId, limit: olderLimit),
        newer: MessagePage(messages: const <Message>[], nextCursor: null, hasMore: false),
        anchorFound: false,
      );
    }

    return MessageWindow(
      older: _readPage(userId: userId, cursor: anchorId, limit: olderLimit, includeCursor: true),
      newer: _readPage(userId: userId, cursor: anchorId, limit: newerLimit, newer: true),
    );
  }

  bool failPagination = false;

  Future<MessagePage> loadMessages({
    required String userId,
    String? cursor,
    int limit = 40,
    bool includeCursor = false,
    bool newer = false,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));

    // throw ArgumentError('Bunday user topilmadi: $userId');

    debugPrint('REQ loadMessages cursor=$cursor newer=$newer');
    if (failPagination && cursor != null) throw Exception('test xato');

    return _readPage(userId: userId, cursor: cursor, limit: limit, includeCursor: includeCursor, newer: newer);
  }

  Future<List<MediaItem>> loadMedia({required String userId, required String cursor, int limit = 20, bool newer = false}) async {
    await Future.delayed(const Duration(milliseconds: 300));

    debugPrint('REQ loadMedia cursor=$cursor newer=$newer');

    final messages = _messagesByUser[userId];
    if (messages == null) {
      throw ArgumentError('Bunday user topilmadi: $userId');
    }

    final cursorIndex = messages.indexWhere((message) => message.id == cursor);
    if (cursorIndex == -1) {
      throw ArgumentError('Cursor xabari topilmadi: $cursor');
    }

    final result = <MediaItem>[];
    final step = newer ? 1 : -1;

    for (var i = cursorIndex + step; i >= 0 && i < messages.length && result.length < limit; i += step) {
      final media = messages[i].media;
      if (media is MediaAlbum) result.addAll(newer ? media.items : media.items.reversed);
    }

    return newer ? result : result.reversed.toList();
  }

  MessagePage _readPage({required String userId, String? cursor, required int limit, bool includeCursor = false, bool newer = false}) {
    final messages = _messagesByUser[userId];

    if (messages == null) {
      throw ArgumentError('Bunday user topilmadi: $userId');
    }

    if (limit <= 0) {
      throw ArgumentError.value(limit, 'limit', '0 dan katta bo‘lishi kerak');
    }

    if (cursor == null) {
      if (newer) {
        throw ArgumentError('Yangi xabarlarni olish uchun cursor kerak');
      }

      final start = (messages.length - limit).clamp(0, messages.length);
      final pageMessages = messages.sublist(start);
      final hasMore = start > 0;

      return MessagePage(messages: pageMessages, nextCursor: hasMore ? pageMessages.first.id : null, hasMore: hasMore);
    }

    final cursorIndex = messages.indexWhere((message) => message.id == cursor);

    if (cursorIndex == -1) {
      throw ArgumentError('Cursor xabari topilmadi: $cursor');
    }

    if (newer) {
      final start = cursorIndex + 1;
      final end = (start + limit).clamp(0, messages.length);
      final pageMessages = messages.sublist(start, end);
      final hasMore = end < messages.length;

      return MessagePage(messages: pageMessages, nextCursor: hasMore ? pageMessages.last.id : null, hasMore: hasMore);
    }

    final end = cursorIndex + (includeCursor ? 1 : 0);
    final start = (end - limit).clamp(0, end);
    final pageMessages = messages.sublist(start, end);
    final hasMore = start > 0;

    return MessagePage(messages: pageMessages, nextCursor: hasMore ? pageMessages.first.id : null, hasMore: hasMore);
  }

  Future<Message> sendMessage({required String userId, required String text}) async {
    await Future.delayed(const Duration(milliseconds: 400));

    final messages = _messagesByUser[userId];

    if (messages == null) {
      throw ArgumentError('Bunday user topilmadi: $userId');
    }

    final message = Message(
      id: '$userId-local-${DateTime.now().microsecondsSinceEpoch}',
      senderId: currentUserId,
      text: text,
      createdAt: DateTime.now(),
    );

    messages.add(message);

    return message;
  }

  Future<Chat?> markRead({required String userId, required String messageId}) async {
    await Future.delayed(const Duration(milliseconds: 100));

    // throw ArgumentError('Bunday user topilmadi: $userId');

    return _applyRead(userId, messageId);
  }

  Chat? _applyRead(String userId, String messageId) {
    final messages = _messagesByUser[userId];
    final chatIndex = _chats.indexWhere((chat) => chat.id == userId);
    if (messages == null || chatIndex == -1) return null;

    final chat = _chats[chatIndex];

    final newIndex = messages.indexWhere((message) => message.id == messageId);
    if (newIndex == -1) return chat;

    final currentId = chat.lastReadMessageId;
    final currentIndex = currentId == null ? -1 : messages.indexWhere((message) => message.id == currentId);

    if (newIndex <= currentIndex) return chat; // lastRead faqat oldinga siljiydi

    var unreadCount = 0;
    String? firstUnreadId;

    for (var i = newIndex + 1; i < messages.length; i++) {
      if (messages[i].senderId != currentUserId) {
        unreadCount++;
        firstUnreadId ??= messages[i].id;
      }
    }

    final updated = chat.copyWith(
      lastReadMessageId: messageId,
      unreadCount: unreadCount,
      firstUnreadMessageId: firstUnreadId,
      clearFirstUnread: firstUnreadId == null,
    );

    _chats[chatIndex] = updated;

    debugPrint('READ chat=$userId lastRead=$messageId unread=$unreadCount first=$firstUnreadId');

    return updated;
  }

  MediaItem _image(String chatId, int number, int index, {required int height}) {
    const width = 800;

    return MediaItem(
      messageId: '$chatId-m$number',
      kind: MediaKind.image,
      url: 'https://placehold.co/240x180/png?text=photo-$chatId-$number',
      thumbnailUrl: 'https://placehold.co/240x180/png?text=photo-$chatId-$number thumb',
      width: width,
      height: height,
    );
  }

  MessageMedia? _mediaFor(String chatId, int number) {
    if (number % 20 == 0) {
      return MediaAlbum([for (var i = 0; i < 4; i++) _image(chatId, number, i, height: i.isEven ? 600 : 1000)]);
    }

    if (number % 9 == 0) {
      return MediaAlbum([_image(chatId, number, 0, height: number.isEven ? 600 : 1000)]);
    }

    if (number % 14 == 0) {
      return MediaAlbum([
        MediaItem(
          messageId: '$chatId-m$number',
          kind: MediaKind.video,
          url: 'https://www.w3schools.com/html/mov_bbb.mp4',
          thumbnailUrl: 'https://placehold.co/240x135/png?text=video-$chatId-$number thumb',
          width: 640,
          height: 360,
          duration: const Duration(seconds: 12),
        ),
      ]);
    }

    if (number % 11 == 0) {
      return MediaAlbum([
        MediaItem(
          kind: MediaKind.gif,
          url: 'https://upload.wikimedia.org/wikipedia/commons/2/2c/Rotating_earth_%28large%29.gif',
          thumbnailUrl: 'https://placehold.co/240x240/png?text=gif-$chatId-$number thumb',
          width: 400,
          height: 400,
          messageId: '$chatId-m$number',
        ),
      ]);
    }

    return null;
  }

  List<Message> _createMessagesFor(Chat chat) {
    final total = _messageCountByChat[chat.id] ?? 10000;
    final unreadTail = chat.unreadCount;

    return List.generate(total, (index) {
      final number = index + 1;
      final isUnreadTail = number > total - unreadTail;
      final isFromCurrentUser = !isUnreadTail && number.isEven;

      final media = _mediaFor(chat.id, number);

      return Message(
        id: '${chat.id}-m$number',
        senderId: isFromCurrentUser ? currentUserId : chat.id,
        text: '$number-xabar: ${chat.title} bilan yozishma',
        createdAt: DateTime(2026, 1, 1).add(Duration(minutes: number)),
        media: media,
      );
    });
  }
}

class MessageWindow {
  const MessageWindow({required this.older, required this.newer, this.anchorFound = true});

  final MessagePage older;
  final MessagePage newer;
  final bool anchorFound;
}
