import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class ProgressBar extends StatefulWidget {
  const ProgressBar(this.video, {super.key});

  final VideoPlayerController video;

  @override
  State<ProgressBar> createState() => _ProgressBarState();
}

class _ProgressBarState extends State<ProgressBar> {
  double? _drag;
  bool _wasPlaying = false;

  void _seekTo(double f) {
    final d = widget.video.value.duration;
    widget.video.seekTo(d * f.clamp(0.0, 1.0));
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: widget.video,
      builder: (_, v, __) {
        final total = v.duration.inMilliseconds;
        final played = total == 0 ? 0.0 : v.position.inMilliseconds / total;
        final buffered = total == 0 || v.buffered.isEmpty ? 0.0 : v.buffered.last.end.inMilliseconds / total;
        final dragging = _drag != null;

        return LayoutBuilder(
          builder: (_, box) {
            final w = box.maxWidth;
            double at(Offset p) => (p.dx / w).clamp(0.0, 1.0);

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => _seekTo(at(d.localPosition)),
              onHorizontalDragStart: (d) {
                _wasPlaying = v.isPlaying;
                widget.video.pause();
                setState(() => _drag = at(d.localPosition));
              },
              onHorizontalDragUpdate: (d) => setState(() => _drag = at(d.localPosition)),
              onHorizontalDragEnd: (_) {
                _seekTo(_drag!);
                if (_wasPlaying) widget.video.play();
                setState(() => _drag = null);
              },
              child: SizedBox(
                height: 24,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: _drag ?? played),
                  duration: dragging ? Duration.zero : const Duration(milliseconds: 300),
                  builder: (_, f, __) => Stack(
                    alignment: Alignment.centerLeft,
                    clipBehavior: Clip.none,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: Stack(
                          children: [
                            Container(height: 4, color: Colors.white24),
                            FractionallySizedBox(
                              widthFactor: buffered.clamp(0.0, 1.0),
                              child: Container(height: 4, color: Colors.white38),
                            ),
                            FractionallySizedBox(
                              widthFactor: f.clamp(0.0, 1.0),
                              child: Container(height: 4, color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        left: (f * w - 6).clamp(0.0, w - 12),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 120),
                          width: dragging ? 12 : 10,
                          height: dragging ? 12 : 10,
                          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
