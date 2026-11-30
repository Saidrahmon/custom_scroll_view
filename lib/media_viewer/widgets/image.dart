import 'dart:io';
import 'package:custom_listview/media_viewer/models/media.dart';
import 'package:flutter/material.dart';

class CustomImage extends StatefulWidget {
  const CustomImage(this.url, {super.key, required this.source, this.fit = BoxFit.cover, this.placeholder, this.error});

  final String url;
  final MediaSource source;
  final BoxFit fit;
  final Widget? placeholder;
  final Widget? error;

  @override
  State<CustomImage> createState() => _CustomImageState();
}

class _CustomImageState extends State<CustomImage> {
  String? _path;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(CustomImage old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url) _load();
  }

  void _load() {
    _path = null;
    _failed = false;
    widget.source(widget.url).then(
          (p) {
        if (mounted) setState(() => _path = p);
      },
      onError: (_) {
        if (mounted) setState(() => _failed = true);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final error = widget.error ?? const Center(child: Icon(Icons.broken_image_outlined, color: Colors.white54));
    if (_failed) return error;
    final path = _path;
    if (path == null) return widget.placeholder ?? const SizedBox.shrink();
    return Image.file(File(path), fit: widget.fit, errorBuilder: (_, __, ___) => error);
  }
}