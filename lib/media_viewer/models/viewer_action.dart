import 'package:flutter/material.dart';

import 'media.dart';

typedef MediaActions = List<MediaViewerAction> Function(MediaItem item);

class MediaViewerAction {
  const MediaViewerAction({required this.label, required this.icon, this.destructive = false, required this.onTap});

  final String label;
  final IconData icon;
  final bool destructive;
  final void Function(MediaItem item) onTap;
}
