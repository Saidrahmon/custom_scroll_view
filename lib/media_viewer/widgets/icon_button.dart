import 'package:flutter/material.dart';

class IconButtonMediaViewer extends StatefulWidget {
  const IconButtonMediaViewer({super.key, required this.icon, this.size = 22, required this.onTap});

  final IconData icon;
  final double size;
  final VoidCallback onTap;

  @override
  State<IconButtonMediaViewer> createState() => IconButtonMediaViewerState();
}

class IconButtonMediaViewerState extends State<IconButtonMediaViewer> {
  bool _hover = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final opacity = _pressed ? 0.5 : (_hover ? 1.0 : 0.7);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(
            widget.icon,
            size: widget.size,
            color: Colors.white.withValues(alpha: opacity),
          ),
        ),
      ),
    );
  }
}
