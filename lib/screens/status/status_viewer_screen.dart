import 'dart:async';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../../cores/models/status_model.dart';
import '../../cores/services/status_service.dart';
import 'status_viewers_screen.dart';

class StatusViewerScreen extends StatefulWidget {
  final List<StatusModel> statuses; // one user's statuses
  final bool isOwnStatus;

  const StatusViewerScreen({super.key, required this.statuses, required this.isOwnStatus});

  @override
  State<StatusViewerScreen> createState() => _StatusViewerScreenState();
}

class _StatusViewerScreenState extends State<StatusViewerScreen> {
  final _statusService = StatusService();
  int _index = 0;
  Timer? _timer;
  double _progress = 0;
  Duration _duration = const Duration(seconds: 5);
  VideoPlayerController? _videoController;
  bool _closing = false; // guards against the timer firing _next()/pop() more than once

  @override
  void initState() {
    super.initState();
    _loadCurrent();
  }

  Future<void> _loadCurrent() async {
    _timer?.cancel();
    await _videoController?.dispose();
    _videoController = null;
    _progress = 0;
    _duration = const Duration(seconds: 5);

    final status = widget.statuses[_index];
    _markCurrentViewed();

    if (status.type == StatusType.video && status.mediaUrl.isNotEmpty) {
      final controller = VideoPlayerController.networkUrl(Uri.parse(status.mediaUrl));
      _videoController = controller;
      try {
        await controller.initialize();
        if (!mounted) return;
        _duration = controller.value.duration > Duration.zero ? controller.value.duration : _duration;
        controller.play();
      } catch (_) {
        // Fall back to the default fixed duration if the video fails to load.
      }
    }

    if (mounted) setState(() {});
    _startTimer();
  }

  void _startTimer() {
    const tick = Duration(milliseconds: 50);
    _timer = Timer.periodic(tick, (t) {
      if (_closing) return;
      setState(() => _progress += tick.inMilliseconds / _duration.inMilliseconds);
      if (_progress >= 1) _next();
    });
  }

  void _markCurrentViewed() {
    if (!widget.isOwnStatus) {
      _statusService.markViewed(widget.statuses[_index].id);
    }
  }

  void _next() {
    if (_closing) return;
    if (_index < widget.statuses.length - 1) {
      _index++;
      _loadCurrent();
    } else {
      _closing = true;
      _timer?.cancel();
      Navigator.pop(context);
    }
  }

  void _previous() {
    if (_closing) return;
    if (_index > 0) {
      _index--;
      _loadCurrent();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _videoController?.dispose();
    super.dispose();
  }

  Color _hexToColor(String hex) => Color(int.parse(hex.replaceFirst('#', '0xFF')));

  @override
  Widget build(BuildContext context) {
    final status = widget.statuses[_index];

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTapUp: (details) {
          final width = MediaQuery.of(context).size.width;
          if (details.globalPosition.dx < width / 3) {
            _previous();
          } else {
            _next();
          }
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (status.type == StatusType.text)
              Container(
                color: _hexToColor(status.backgroundColor),
                alignment: Alignment.center,
                padding: const EdgeInsets.all(32),
                child: Text(
                  status.textContent,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w600),
                ),
              )
            else if (status.type == StatusType.video)
              (_videoController != null && _videoController!.value.isInitialized)
                  ? Center(
                child: AspectRatio(
                  aspectRatio: _videoController!.value.aspectRatio,
                  child: VideoPlayer(_videoController!),
                ),
              )
                  : const Center(child: CircularProgressIndicator(color: Colors.white))
            else
              Image.network(status.mediaUrl, fit: BoxFit.contain),

            // Progress bars at top
            Positioned(
              top: 8,
              left: 8,
              right: 8,
              child: Row(
                children: List.generate(widget.statuses.length, (i) {
                  return Expanded(
                    child: Container(
                      height: 3,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(2),
                      ),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: i < _index ? 1 : (i == _index ? _progress.clamp(0, 1) : 0),
                        child: Container(
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(2)),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),

            Positioned(
              top: 24,
              left: 12,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () {
                  _closing = true;
                  _timer?.cancel();
                  Navigator.pop(context);
                },
              ),
            ),

            if (widget.isOwnStatus)
              Positioned(
                bottom: 24,
                left: 0,
                right: 0,
                child: Center(
                  child: TextButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => StatusViewersScreen(statusId: status.id)),
                    ),
                    icon: const Icon(Icons.remove_red_eye, color: Colors.white),
                    label: const Text('Viewed by', style: TextStyle(color: Colors.white)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
