import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../cores/models/call_model.dart';
import '../../cores/providers/call_provider.dart';
import '../../utils/theme.dart';

class ActiveCallScreen extends StatefulWidget {
  final CallModel call;
  const ActiveCallScreen({super.key, required this.call});

  @override
  State<ActiveCallScreen> createState() => _ActiveCallScreenState();
}

class _ActiveCallScreenState extends State<ActiveCallScreen> {
  bool _muted = false;
  bool _speakerOn = false;
  Timer? _timer;
  Duration _elapsed = Duration.zero;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _elapsed += const Duration(seconds: 1));
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final callProvider = context.watch<CallProvider>();

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(gradient: AppGradients.duskToDawn),
          child: SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 60),
                CircleAvatar(
                  radius: 56,
                  backgroundColor: Colors.white24,
                  backgroundImage:
                      widget.call.callerPhotoUrl.isNotEmpty ? NetworkImage(widget.call.callerPhotoUrl) : null,
                  child: widget.call.callerPhotoUrl.isEmpty
                      ? Text(widget.call.callerName.isNotEmpty ? widget.call.callerName[0].toUpperCase() : '?',
                          style: const TextStyle(color: Colors.white, fontSize: 40))
                      : null,
                ),
                const SizedBox(height: 20),
                Text(widget.call.callerName,
                    style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(_formatDuration(_elapsed), style: const TextStyle(color: Colors.white70)),
                const Spacer(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _ToggleButton(
                      icon: _muted ? Icons.mic_off : Icons.mic,
                      active: _muted,
                      onTap: () {
                        setState(() => _muted = !_muted);
                        callProvider.callService.toggleMute(_muted);
                      },
                    ),
                    _ToggleButton(
                      icon: _speakerOn ? Icons.volume_up : Icons.volume_down,
                      active: _speakerOn,
                      onTap: () {
                        setState(() => _speakerOn = !_speakerOn);
                        callProvider.callService.toggleSpeaker(_speakerOn);
                      },
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: GestureDetector(
                    onTap: () async{
                      await callProvider.endCall();
                    },
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                      child: const Icon(Icons.call_end, color: Colors.white, size: 28),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ToggleButton extends StatelessWidget {
  final IconData icon;
  final bool active;
  final VoidCallback onTap;
  const _ToggleButton({required this.icon, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 54,
        height: 54,
        decoration: BoxDecoration(
          color: active ? Colors.white : Colors.white24,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: active ? AppColors.twilightViolet : Colors.white),
      ),
    );
  }
}
