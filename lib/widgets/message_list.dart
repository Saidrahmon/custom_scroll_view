import 'package:custom_listview/media_viewer/models/media.dart';
import 'package:flutter/material.dart';

import '../models/message.dart';

class ChatMessageList extends StatelessWidget {
  const ChatMessageList({super.key, required this.controller, required this.viewportKey, required this.older, required this.newer, required this.itemBuilder, this.onScrollEnd, this.anchor = 0.0});

  static const Key _centerKey = ValueKey('older-messages');

  final ScrollController controller;
  final GlobalKey viewportKey;
  final List<Message> older;
  final List<Message> newer;
  final Widget Function(Message message) itemBuilder;
  final VoidCallback? onScrollEnd;
  final double anchor;

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollEndNotification>(
      onNotification: (_) {
        onScrollEnd?.call();
        return false;
      },
      child: CustomScrollView(
        key: viewportKey,
        anchor: anchor,
        controller: controller,
        reverse: true,
        center: _centerKey,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverList(delegate: SliverChildBuilderDelegate((context, index) => itemBuilder(newer[index]), childCount: newer.length, addAutomaticKeepAlives: false)),
          SliverList(
            key: _centerKey,
            delegate: SliverChildBuilderDelegate((context, index) => itemBuilder(older[index]), childCount: older.length, addAutomaticKeepAlives: false),
          ),
        ],
      ),
    );
  }
}

// class MediaBubble extends StatelessWidget {
//   const MediaBubble({super.key, required this.items, required this.onTap});
//
//   final void Function(int index) onTap;
//   final List<MediaItem> items;
//
//   static const double _gap = 2;
//
//   static List<int> _rowSizes(int count) => switch (count) {
//     1 => [1],
//     2 => [2],
//     3 => [1, 2],
//     4 => [2, 2],
//     5 => [2, 3],
//     6 => [3, 3],
//     7 => [2, 2, 3],
//     8 => [2, 3, 3],
//     9 => [3, 3, 3],
//     _ => [3, 3, 2, 2],
//   };
//
//   static double _ratio(MediaItem item) => (item.width / item.height).clamp(0.8, 1.6).toDouble();
//
//   @override
//   Widget build(BuildContext context) {
//     final shown = items.take(10).toList();
//     if (shown.isEmpty) return const SizedBox.shrink();
//
//     final width = MediaQuery.sizeOf(context).width * 0.65;
//     final pixelRatio = MediaQuery.devicePixelRatioOf(context);
//
//     final rows = <Widget>[];
//     var index = 0;
//
//     for (final size in _rowSizes(shown.length)) {
//       final rowItems = shown.sublist(index, index + size);
//
//       final start = index;
//       index += size;
//
//       final cellWidth = (width - _gap * (size - 1)) / size;
//       final cellHeight = size == 1 ? width / _ratio(rowItems.first) : cellWidth;
//
//       rows.add(
//         Padding(
//           padding: EdgeInsets.only(top: rows.isEmpty ? 0 : _gap),
//           child: Row(
//             children: [
//               for (var i = 0; i < rowItems.length; i++) ...[
//                 if (i > 0) const SizedBox(width: _gap),
//                 SizedBox(
//                   width: cellWidth,
//                   height: cellHeight,
//                   child: GestureDetector(
//                     onTap: () => onTap(start + i),
//                     child: _MediaTile(item: rowItems[i], cacheWidth: (cellWidth * pixelRatio).round()),
//                   ),
//                 ),
//               ],
//             ],
//           ),
//         ),
//       );
//     }
//
//     return ClipRRect(
//       borderRadius: BorderRadius.circular(12),
//       child: SizedBox(
//         width: width,
//         child: Column(children: rows),
//       ),
//     );
//   }
// }
//
// class _MediaTile extends StatelessWidget {
//   const _MediaTile({required this.item, required this.cacheWidth});
//
//   final MediaItem item;
//   final int cacheWidth;
//
//   static String _format(Duration d) {
//     final minutes = d.inMinutes;
//     final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
//     return '$minutes:$seconds';
//   }
//
//   @override
//   Widget build(BuildContext context) {
//
//     return Stack(
//       fit: StackFit.expand,
//       children: [
//         Image.network(
//           item.thumbnailUrl,
//           fit: BoxFit.cover,
//           errorBuilder: (_, e, __) {
//             debugPrint('IMG ERROR: ${item.thumbnailUrl} -> $e');
//             return const ColoredBox(color: Colors.red);
//           },
//         ),
//         if (item.kind == MediaKind.video) ...[
//           const Center(
//             child: CircleAvatar(
//               radius: 22,
//               backgroundColor: Colors.black54,
//               child: Icon(Icons.play_arrow, color: Colors.white),
//             ),
//           ),
//           if (item.duration != null)
//             Positioned(
//               left: 6,
//               bottom: 6,
//               child: DecoratedBox(
//                 decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(8)),
//                 child: Padding(
//                   padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
//                   child: Text(_format(item.duration!), style: const TextStyle(color: Colors.white, fontSize: 11)),
//                 ),
//               ),
//             ),
//         ],
//         if (item.kind == MediaKind.gif)
//           Positioned(
//             left: 6,
//             top: 6,
//             child: Container(
//               padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
//               decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(8)),
//               child: const Text('GIF', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
//             ),
//           ),
//       ],
//     );
//   }
// }