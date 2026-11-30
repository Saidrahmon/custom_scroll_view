import 'package:custom_listview/media_viewer/models/media.dart';
import 'package:custom_listview/media_viewer/widgets/image.dart';
import 'package:flutter/material.dart';

class Bubble extends StatelessWidget {
  const Bubble({super.key, required this.isMine, this.color, required this.child});

  final bool isMine;
  final Color? color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Align(
        alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          clipBehavior: color == null ? Clip.none : Clip.antiAlias,
          decoration: color == null ? null : BoxDecoration(color: color, borderRadius: BorderRadius.circular(14)),
          child: child,
        ),
      ),
    );
  }
}

class BubbleText extends StatelessWidget {
  const BubbleText(this.text, {super.key, required this.time});

  final String text;
  final DateTime time;

  @override
  Widget build(BuildContext context) {
    final hh = time.hour.toString().padLeft(2, '0');
    final mm = time.minute.toString().padLeft(2, '0');

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
      child: Stack(
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: text),
                TextSpan(text: '\u00A0' * 10),
              ],
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Text('$hh:$mm', style: const TextStyle(fontSize: 11, color: Colors.black45)),
          ),
        ],
      ),
    );
  }
}

class MediaBubble extends StatelessWidget {
  const MediaBubble({super.key, required this.items, required this.imageSource, required this.onTap, this.width = 260});

  final List<MediaItem> items;
  final MediaSource imageSource;
  final void Function(int index) onTap;
  final double width;

  static const _gap = 2.0;

  @override
  Widget build(BuildContext context) {
    if (items.length == 1) {
      final aspect = (items[0].width / items[0].height).clamp(0.75, 1.5);
      return SizedBox(width: width, height: width / aspect, child: _tile(0));
    }

    final cell = (width - _gap) / 2;
    return SizedBox(
      width: width,
      child: Wrap(
        spacing: _gap,
        runSpacing: _gap,
        children: [for (var i = 0; i < items.length; i++) SizedBox(width: cell, height: cell, child: _tile(i))],
      ),
    );
  }

  Widget _tile(int i) => _MediaTile(item: items[i], imageSource: imageSource, onTap: () => onTap(i));
}

class _MediaTile extends StatelessWidget {
  const _MediaTile({required this.item, required this.imageSource, required this.onTap});

  final MediaItem item;
  final MediaSource imageSource;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomImage(
            item.thumbnailUrl,
            source: imageSource,
            fit: BoxFit.cover,
            placeholder: const ColoredBox(color: Colors.black12),
          ),
          if (item.kind == MediaKind.video) ...[
            const Center(child: Icon(Icons.play_circle_fill, color: Colors.white, size: 40)),
            if (item.duration != null) Positioned(left: 6, bottom: 6, child: _Badge(_fmt(item.duration!))),
          ],
          if (item.kind == MediaKind.gif) const Positioned(left: 6, top: 6, child: _Badge('GIF')),
        ],
      ),
    );
  }

  static String _fmt(Duration d) => '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
}

class _Badge extends StatelessWidget {
  const _Badge(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(8)),
      child: Text(
        text,
        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}
