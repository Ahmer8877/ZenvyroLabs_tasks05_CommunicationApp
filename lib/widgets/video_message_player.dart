import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// Compact bubble shown for video messages: a dark preview box with a
/// play icon. Tapping opens a fullscreen player.
class VideoMessageThumb extends StatelessWidget {
  final String videoUrl;

  const VideoMessageThumb({super.key, required this.videoUrl});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => FullscreenVideoPlayer(videoUrl: videoUrl)),
        );
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 220,
          height: 160,
          color: Colors.black87,
          alignment: Alignment.center,
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.85), shape: BoxShape.circle),
            child: const Icon(Icons.play_arrow, color: Colors.black87, size: 28),
          ),
        ),
      ),
    );
  }
}

/// Fullscreen video playback screen with basic play/pause controls.
class FullscreenVideoPlayer extends StatefulWidget {
  final String videoUrl;
  const FullscreenVideoPlayer({super.key, required this.videoUrl});

  @override
  State<FullscreenVideoPlayer> createState() => _FullscreenVideoPlayerState();
}

class _FullscreenVideoPlayerState extends State<FullscreenVideoPlayer> {
  late final VideoPlayerController _controller;
  bool _initialized = false;
  bool _showControls = true;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl))
      ..initialize().then((_) {
        if (mounted) {
          setState(() => _initialized = true);
          _controller.play();
        }
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.black, iconTheme: const IconThemeData(color: Colors.white)),
      body: Center(
        child: !_initialized
            ? const CircularProgressIndicator(color: Colors.white)
            : GestureDetector(
                onTap: () => setState(() => _showControls = !_showControls),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AspectRatio(
                      aspectRatio: _controller.value.aspectRatio,
                      child: VideoPlayer(_controller),
                    ),
                    if (_showControls)
                      IconButton(
                        iconSize: 56,
                        color: Colors.white,
                        icon: Icon(_controller.value.isPlaying ? Icons.pause_circle : Icons.play_circle),
                        onPressed: () {
                          setState(() {
                            _controller.value.isPlaying ? _controller.pause() : _controller.play();
                          });
                        },
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}
