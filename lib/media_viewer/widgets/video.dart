import 'dart:async';
import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:custom_listview/media_viewer/models/media.dart';
import 'package:custom_listview/media_viewer/widgets/progress_bar.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class VideoPage extends StatefulWidget {
  const VideoPage({super.key, required this.item, required this.active, required this.onClose, this.source, this.wrap});

  final MediaItem item;
  final bool active;
  final VoidCallback onClose;
  final MediaSource? source;
  final Widget Function(Widget surface)? wrap;

  @override
  State<VideoPage> createState() => _VideoPageState();
}

class _VideoPageState extends State<VideoPage> {
  static const _speeds = [1.0, 1.5, 2.0];

  VideoPlayerController? _video;
  bool _ended = false;
  bool _visible = true;
  Timer? _hide;

  @override
  void initState() {
    super.initState();
    (widget.source ?? (u) async => u)(widget.item.url).then((path) async {
      if (!mounted) return;
      final c = path.startsWith('http') ? VideoPlayerController.networkUrl(Uri.parse(path)) : VideoPlayerController.file(File(path));
      setState(() => _video = c);
      c.addListener(_onTick);
      try {
        await c.initialize();
      } catch (_) {
        return;
      }
      if (mounted && widget.active) {
        c.play();
        _show();
      }
    });
  }

  @override
  void didUpdateWidget(VideoPage old) {
    super.didUpdateWidget(old);
    final v = _video;
    if (widget.active == old.active || v == null || !v.value.isInitialized) return;
    widget.active ? v.play() : v.pause();
  }

  @override
  void dispose() {
    _hide?.cancel();
    _video?.dispose();
    super.dispose();
  }

  void _onTick() {
    final video = _video!;
    final v = video.value;
    final ended = v.isInitialized && v.position >= v.duration;
    if (ended && !_ended) {
      video
        ..seekTo(Duration.zero)
        ..pause();
      _hide?.cancel();
      if (mounted && !_visible) setState(() => _visible = true);
    }
    _ended = ended;
  }

  void _show() {
    _hide?.cancel();
    if (!_visible) setState(() => _visible = true);
    _hide = Timer(const Duration(seconds: 2), () {
      if (mounted && (_video?.value.isPlaying ?? false)) setState(() => _visible = false);
    });
  }

  void _toggle() {
    final v = _video!;
    v.value.isPlaying ? v.pause() : v.play();
    _show();
  }

  void _nextSpeed() {
    final video = _video;
    if (video == null) return;
    final i = _speeds.indexOf(video.value.playbackSpeed);
    video.setPlaybackSpeed(_speeds[(i + 1) % _speeds.length]);
    _show();
  }

  String _fmt(Duration d) {
    final s = d.inSeconds;
    final h = s ~/ 3600, m = s % 3600 ~/ 60;
    final ss = (s % 60).toString().padLeft(2, '0');
    return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$ss' : '$m:$ss';
  }

  @override
  Widget build(BuildContext context) {
    final video = _video;

    return MouseRegion(
      cursor: _visible ? MouseCursor.defer : SystemMouseCursors.none,
      onHover: (_) => _show(),
      child: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(behavior: HitTestBehavior.opaque, onTap: widget.onClose),
          if (video == null) _view(VideoPlayerValue.uninitialized()) else ValueListenableBuilder<VideoPlayerValue>(valueListenable: video, builder: (_, v, __) => _view(v)),
        ],
      ),
    );
  }

  Widget _view(VideoPlayerValue v) {
    final item = widget.item;
    final video = _video;
    final aspect = item.width / item.height;

    // zoom va aylanadigan qism (tasvir)
    final surface = Center(
      child: AspectRatio(
        aspectRatio: aspect,
        child: GestureDetector(
          onTap: v.isInitialized ? _toggle : null,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CachedNetworkImage(imageUrl: item.thumbnailUrl, fit: BoxFit.contain, fadeInDuration: Duration.zero),
              if (v.isInitialized) VideoPlayer(video!),
              if (v.hasError)
                const Center(child: Icon(Icons.error_outline, color: Colors.white54, size: 48))
              else if (!v.isInitialized)
                const Center(
                  child: SizedBox(width: 36, height: 36, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white)),
                ),
            ],
          ),
        ),
      ),
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        widget.wrap?.call(surface) ?? Padding(padding: const EdgeInsets.all(32), child: surface),
        // boshqaruv: zoom/aylanishga qo'shilmaydi, video joyining pastida turadi
        if (v.isInitialized)
          Padding(
            padding: const EdgeInsets.all(32),
            child: Center(
              child: AspectRatio(
                aspectRatio: aspect,
                child: Stack(
                  children: [
                    Positioned(
                      left: 12,
                      right: 12,
                      bottom: 12,
                      child: Center(
                        child: IgnorePointer(
                          ignoring: !_visible,
                          child: AnimatedOpacity(opacity: _visible ? 1 : 0, duration: const Duration(milliseconds: 200), child: _controls(v, video!)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _controls(VideoPlayerValue v, VideoPlayerController video) {
    const text = TextStyle(color: Colors.white, fontSize: 10);

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(16)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                Align(alignment: Alignment.centerLeft, child: _volume(v, video)),
                Align(
                  alignment: Alignment.centerRight,
                  child: GestureDetector(
                    onTap: _nextSpeed,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(10)),
                      child: Text('${v.playbackSpeed}x', style: text),
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: _toggle,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(v.isPlaying ? Icons.pause : Icons.play_arrow, color: Colors.white, size: 36),
                  ),
                ),
              ],
            ),
            ProgressBar(video),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(_fmt(v.position), style: text),
                Text(_fmt(v.duration), style: text),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _volume(VideoPlayerValue v, VideoPlayerController video) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: () => video.setVolume(v.volume > 0 ? 0 : 1),
          child: Icon(
            v.volume == 0
                ? Icons.volume_off
                : v.volume < 0.5
                ? Icons.volume_down
                : Icons.volume_up,
            color: Colors.white,
            size: 20,
          ),
        ),
        SizedBox(
          width: 72,
          height: 24,
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 2,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
              overlayShape: SliderComponentShape.noOverlay,
              activeTrackColor: Colors.white,
              inactiveTrackColor: Colors.white30,
              thumbColor: Colors.white,
            ),
            child: Slider(value: v.volume, onChanged: video.setVolume),
          ),
        ),
      ],
    );
  }
}
