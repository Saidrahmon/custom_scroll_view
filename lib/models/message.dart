import 'package:custom_listview/media_viewer/models/media.dart';

sealed class MessageMedia {
  const MessageMedia();
}

class MediaAlbum extends MessageMedia {
  const MediaAlbum(this.items);

  final List<MediaItem> items;
}

class Message {
  const Message({required this.id, required this.senderId, required this.text, required this.createdAt, this.media});

  final String id;
  final String senderId;
  final String text;
  final DateTime createdAt;
  final MessageMedia? media;
}

class MessagePage {
  const MessagePage({required this.messages, required this.nextCursor, required this.hasMore});

  final List<Message> messages;
  final String? nextCursor;
  final bool hasMore;
}
