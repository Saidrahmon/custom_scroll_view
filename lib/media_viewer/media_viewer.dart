import 'package:custom_listview/media_viewer/models/media.dart';
import 'package:custom_listview/media_viewer/widgets/icon_button.dart';
import 'package:custom_listview/media_viewer/widgets/rotatable.dart';
import 'package:custom_listview/media_viewer/widgets/image.dart';
import 'package:custom_listview/media_viewer/widgets/video.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'models/viewer_action.dart';

class MediaViewer extends StatefulWidget {
  const MediaViewer({
    super.key,
    required this.items,
    required this.initialIndex,
    this.actions,
    this.videoSource,
    required this.imageSource,
    this.loadMore,
  });

  final List<MediaItem> items;
  final int initialIndex;
  final MediaActions? actions;
  final MediaSource? videoSource;
  final MediaSource imageSource;
  final MediaLoader? loadMore;

  static void open(
    BuildContext context, {
    required List<MediaItem> items,
    required int index,
    MediaActions? actions,
    required MediaSource imageSource,
    MediaSource? videoSource,
    MediaLoader? loadMore,
  }) {
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        transitionDuration: const Duration(milliseconds: 200),
        reverseTransitionDuration: const Duration(milliseconds: 200),
        pageBuilder: (_, animation, __) => FadeTransition(
          opacity: animation,
          child: MediaViewer(
            items: items,
            initialIndex: index,
            actions: actions,
            videoSource: videoSource,
            imageSource: imageSource,
            loadMore: loadMore,
          ),
        ),
      ),
    );
  }

  @override
  State<MediaViewer> createState() => _MediaViewerState();
}

class _MediaViewerState extends State<MediaViewer> with SingleTickerProviderStateMixin {
  static const double _maxScale = 5;
  static const double _minScale = 0.5;

  late final PageController _controller = PageController(initialPage: widget.initialIndex);
  final _transform = TransformationController();
  bool _zoomed = false;

  final _turns = <int, int>{};

  late int _current = widget.initialIndex;

  late final List<MediaItem> _items = [...widget.items];
  bool _loading = false;
  bool _noOlder = false;
  bool _noNewer = false;

  late final AnimationController _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 200))
    ..addListener(() => _transform.value = _zoomTween.transform(Curves.easeOut.transform(_anim.value)));
  Matrix4Tween _zoomTween = Matrix4Tween();

  @override
  void initState() {
    super.initState();
    _transform.addListener(() {
      final zoomed = _transform.value.getMaxScaleOnAxis() > 1.01;
      if (zoomed != _zoomed) setState(() => _zoomed = zoomed);
    });

    _checkEdges(_current);
  }

  @override
  void dispose() {
    _anim.dispose();
    _transform.dispose();
    _controller.dispose();
    super.dispose();
  }

  int get _page => _controller.page?.round() ?? widget.initialIndex;

  Matrix4 _fit(Matrix4 m, Size size) {
    final s = m.getMaxScaleOnAxis();
    final t = m.getTranslation();
    final double tx;
    final double ty;
    if (s <= 1) {
      tx = (size.width - size.width * s) / 2;
      ty = (size.height - size.height * s) / 2;
    } else {
      tx = t.x.clamp(size.width - size.width * s, 0.0);
      ty = t.y.clamp(size.height - size.height * s, 0.0);
    }
    return Matrix4.translationValues(tx, ty, 0) * Matrix4.diagonal3Values(s, s, s);
  }

  void _zoomBy(double factor) {
    final base = _anim.isAnimating ? _zoomTween.end! : _transform.value;
    final current = base.getMaxScaleOnAxis();
    final target = (current * factor).clamp(_minScale, _maxScale);
    final k = target / current;
    final c = (context.size ?? Size.zero).center(Offset.zero);

    final end = _fit(
      Matrix4.translationValues(c.dx, c.dy, 0) * Matrix4.diagonal3Values(k, k, k) * Matrix4.translationValues(-c.dx, -c.dy, 0) * base,
      context.size ?? Size.zero,
    );
    _zoomTween = Matrix4Tween(begin: _transform.value, end: end);
    _anim.forward(from: 0);
  }

  Widget _zoomable(int i, MediaItem item, Widget child) {
    return GestureDetector(
      onTap: _zoomed ? null : () => Navigator.of(context).pop(),
      child: InteractiveViewer(
        panEnabled: _zoomed,
        boundaryMargin: const EdgeInsets.all(double.infinity),
        onInteractionStart: (_) => _anim.stop(),
        onInteractionEnd: (_) {
          final m = _transform.value;
          final fitted = _fit(m, context.size ?? Size.zero);
          if (fitted == m) return;
          _zoomTween = Matrix4Tween(begin: m, end: fitted);
          _anim.forward(from: 0);
        },
        transformationController: _transform,
        maxScale: _maxScale,
        minScale: _minScale,
        child: SizedBox.expand(
          child: Rotatable(item: item, turns: _turns[i] ?? 0, child: child),
        ),
      ),
    );
  }

  void _rotate() {
    setState(() => _turns[_page] = (_turns[_page] ?? 0) + 1);
  }

  void _go(int delta) {
    _controller.animateToPage(_current + delta, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  }

  void _checkEdges(int page) {
    if (page < 2) _loadMore(true);
    if (page > _items.length - 3) _loadMore(false);
  }

  Future<void> _loadMore(bool older) async {
    final load = widget.loadMore;
    if (load == null || _loading || (older ? _noOlder : _noNewer)) return;
    _loading = true;
    try {
      final batch = await load(older ? _items.first : _items.last, older);
      if (!mounted) return;
      if (batch.isEmpty) {
        older ? _noOlder = true : _noNewer = true;
        return;
      }
      setState(() {
        if (older) {
          _items.insertAll(0, batch);
          final shifted = {for (final e in _turns.entries) e.key + batch.length: e.value};
          _turns
            ..clear()
            ..addAll(shifted);
          _current += batch.length;
        } else {
          _items.addAll(batch);
        }
      });
      if (older && _controller.hasClients) _controller.jumpToPage(_current);
    } catch (_) {
      // keyingi surishda qayta urinadi
    } finally {
      _loading = false;
    }
  }

  void _showMenu(BuildContext buttonContext) {
    final item = _items[_current];
    final actions = widget.actions?.call(item) ?? const <MediaViewerAction>[];
    final button = buttonContext.findRenderObject() as RenderBox;
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final position = RelativeRect.fromRect(
      Rect.fromPoints(
        button.localToGlobal(Offset.zero, ancestor: overlay),
        button.localToGlobal(button.size.bottomRight(Offset.zero), ancestor: overlay),
      ),
      Offset.zero & overlay.size,
    );

    showMenu<MediaViewerAction>(
      context: context,
      position: position,
      popUpAnimationStyle: AnimationStyle(
        duration: const Duration(milliseconds: 300),
        reverseDuration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      ),
      items: [
        for (final action in actions)
          PopupMenuItem(
            value: action,
            height: 32,
            child: Builder(
              builder: (context) {
                final color = action.destructive ? Theme.of(context).colorScheme.error : null;
                return Row(
                  children: [
                    Icon(action.icon, size: 14, color: color),
                    const SizedBox(width: 8),
                    Text(action.label, style: TextStyle(color: color)),
                  ],
                );
              },
            ),
          ),
      ],
    ).then((action) => action?.onTap(item));
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () {
          if (_current > 0) _go(-1);
        },
        const SingleActivator(LogicalKeyboardKey.arrowRight): () {
          if (_current < _items.length - 1) _go(1);
        },
        const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).pop(),
      },
      child: Focus(
        autofocus: true,
        child: Material(
          color: Colors.black.withValues(alpha: 0.8),
          child: Stack(
            children: [
              PageView.builder(
                controller: _controller,
                physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
                itemCount: _items.length,
                onPageChanged: (i) {
                  _anim.stop();
                  _transform.value = Matrix4.identity();
                  setState(() => _current = i);
                  _checkEdges(i);
                },
                itemBuilder: (_, i) {
                  final item = _items[i];

                  if (item.kind == MediaKind.video) {
                    return VideoPage(
                      key: ValueKey(item.url),
                      item: item,
                      active: i == _current,
                      onClose: () => Navigator.of(context).pop(),
                      source: widget.videoSource,
                      wrap: (surface) => _zoomable(i, item, surface),
                    );
                  }

                  return _zoomable(
                    i,
                    item,
                    CustomImage(
                      item.url,
                      key: ValueKey(item.url),
                      source: widget.imageSource,
                      fit: BoxFit.contain,
                      placeholder: Stack(
                        fit: StackFit.expand,
                        children: [
                          CustomImage(item.thumbnailUrl, source: widget.imageSource, fit: BoxFit.contain),
                          const Center(
                            child: SizedBox(width: 36, height: 36, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white)),
                          ),
                        ],
                      ),
                      error: const Center(child: Icon(Icons.broken_image_outlined, color: Colors.white54, size: 48)),
                    ),
                  );
                },
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        IconButtonMediaViewer(icon: Icons.zoom_out, onTap: () => _zoomBy(1 / 1.5)),
                        IconButtonMediaViewer(icon: Icons.zoom_in, onTap: () => _zoomBy(1.5)),
                        IconButtonMediaViewer(icon: Icons.rotate_90_degrees_ccw, onTap: _rotate),
                        if (widget.actions?.call(_items[_current]).isNotEmpty ?? false)
                          Builder(
                            builder: (btnContext) => IconButtonMediaViewer(icon: Icons.more_vert, onTap: () => _showMenu(btnContext)),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              if (_current > 0)
                Positioned(
                  left: 8,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: IconButtonMediaViewer(icon: Icons.chevron_left, size: 42, onTap: () => _go(-1)),
                  ),
                ),
              if (_current < _items.length - 1)
                Positioned(
                  right: 8,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: IconButtonMediaViewer(icon: Icons.chevron_right, size: 42, onTap: () => _go(1)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
