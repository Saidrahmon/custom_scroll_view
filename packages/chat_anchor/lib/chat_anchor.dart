import 'dart:async';

import 'package:flutter/widgets.dart';

class ChatAnchorTracker {
  ChatAnchorTracker({required this.viewportKey, required this.onAnchorChanged, this.debounce = const Duration(milliseconds: 150)});

  final GlobalKey viewportKey; // faqat ListView uchun bitta key
  final ValueChanged<String> onAnchorChanged;
  final Duration debounce;

  final Map<String, BuildContext> _built = {}; // faqat ekranda qurilganlar (~20 ta)
  Timer? _timer;
  String? _lastId;
  bool _disposed = false;

  void register(String id, BuildContext ctx) => _built[id] = ctx;

  void unregister(String id, BuildContext ctx) {
    if (_built[id] == ctx) _built.remove(id); // boshqa element egallagan bo'lsa tegmaydi
  }

  /// Scroll tugaganda chaqiring. Ketma-ket chaqiruvlar bitta hisoblashga birlashadi.
  void schedule() {
    if (_disposed) return;
    _timer?.cancel();
    _timer = Timer(debounce, _compute);
  }

  /// Darhol saqlash (ilova fonga ketganda kerak bo'ladi).
  void flush() {
    _timer?.cancel();
    _compute();
  }

  void _compute() {
    if (_disposed) return;

    final viewport = viewportKey.currentContext?.findRenderObject();
    if (viewport is! RenderBox || !viewport.attached || !viewport.hasSize) return;

    final height = viewport.size.height;
    String? bestId;
    double bestTop = double.negativeInfinity;

    for (final entry in _built.entries) {
      if (!entry.value.mounted) continue;
      final box = entry.value.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize) continue;

      final top = box.localToGlobal(Offset.zero, ancestor: viewport).dy;
      final bottom = top + box.size.height;
      if (bottom <= 0 || top >= height) continue; // ekranda emas

      if (top > bestTop) {
        // eng pastdagi = eng yangi
        bestTop = top;
        bestId = entry.key;
      }
    }

    if (bestId == null || bestId == _lastId) return; // o'zgarmagan bo'lsa yozmaymiz
    _lastId = bestId;
    onAnchorChanged(bestId);
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _built.clear();
  }
}

/// Har bir xabarni shu bilan o'rang. GlobalKey kerak emas.
class AnchorItem extends StatefulWidget {
  const AnchorItem({super.key, required this.id, required this.tracker, required this.child});

  final String id;
  final ChatAnchorTracker tracker;
  final Widget child;

  @override
  State<AnchorItem> createState() => _AnchorItemState();
}

class _AnchorItemState extends State<AnchorItem> {
  @override
  void initState() {
    super.initState();
    widget.tracker.register(widget.id, context);
  }

  // index 0 ga yangi xabar qo'shilganda element boshqa xabarga o'tib qolishi mumkin
  @override
  void didUpdateWidget(AnchorItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id || oldWidget.tracker != widget.tracker) {
      oldWidget.tracker.unregister(oldWidget.id, context);
      widget.tracker.register(widget.id, context);
    }
  }

  @override
  void dispose() {
    widget.tracker.unregister(widget.id, context);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
