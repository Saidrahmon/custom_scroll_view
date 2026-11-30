import 'dart:math' as math;
import 'package:custom_listview/media_viewer/models/media.dart';
import 'package:flutter/material.dart';

class Rotatable extends StatelessWidget {
  const Rotatable({super.key, required this.item, required this.turns, required this.child});

  final MediaItem item;
  final int turns;
  final Widget child;
  static const double _pad = 64;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final area = Size(screen.width - _pad * 2, screen.height - _pad * 2);
    final aspect = item.width / item.height;

    final w = aspect > area.width / area.height ? area.width : area.height * aspect;
    final h = w / aspect;

    return TweenAnimationBuilder<double>(
      tween: Tween(end: turns * math.pi / 2),
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      builder: (_, angle, child) {
        final s = math.sin(angle).abs();
        final c = math.cos(angle).abs();
        final boundW = w * c + h * s;
        final boundH = w * s + h * c;
        final scale = math.min(area.width / boundW, area.height / boundH);
        return Transform.rotate(
          angle: angle,
          child: Transform.scale(scale: scale, child: child),
        );
      },
      child: Padding(padding: const EdgeInsets.all(_pad), child: child),
    );
  }
}
