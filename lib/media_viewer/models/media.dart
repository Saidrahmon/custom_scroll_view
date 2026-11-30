import 'package:flutter/material.dart';

enum MediaKind { image, gif, video }

typedef MediaLoader = Future<List<MediaItem>> Function(MediaItem edge, bool older);
typedef MediaSource = Future<String> Function(String url);

class MediaItem {
  const MediaItem({
    required this.messageId,
    required this.kind,
    required this.url,
    required this.thumbnailUrl,
    required this.width,
    required this.height,
    this.duration,
  });

  final String messageId;
  final MediaKind kind;
  final String url;
  final String thumbnailUrl;
  final int width;
  final int height;
  final Duration? duration;
}
