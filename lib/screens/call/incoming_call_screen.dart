import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../cores/models/call_model.dart';
import '../../cores/providers/call_provider.dart';
import '../../utils/theme.dart';
import 'active_call_screen.dart';

class IncomingCallScreen extends StatelessWidget {
  final CallModel call;
  const IncomingCallScreen({super.key, required this.call});

  Future<void> _accept(BuildContext context) async {
    final callProvider = context.read<CallProvider>();
    await callProvider.callService.respondToCall(callerId: call.callerId, callId: call.callId, accepted: true);
    await callProvider.callService.joinCall(call.callId);
    callProvider.setState(CallState.active);
    if (context.mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => ActiveCallScreen(call: call)),
      );
    }
  }

  void _decline(BuildContext context) {
    final callProvider = context.read<CallProvider>();
    callProvider.callService.respondToCall(callerId: call.callerId, callId: call.callId, accepted: false);
    callProvider.setState(CallState.idle);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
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
                  backgroundImage: call.callerPhotoUrl.isNotEmpty ? NetworkImage(call.callerPhotoUrl) : null,
                  child: call.callerPhotoUrl.isEmpty
                      ? Text(call.callerName.isNotEmpty ? call.callerName[0].toUpperCase() : '?',
                          style: const TextStyle(color: Colors.white, fontSize: 40))
                      : null,
                ),
                const SizedBox(height: 20),
                Text(call.callerName, style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                const Text('Incoming voice call...', style: TextStyle(color: Colors.white70)),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 40),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _CallActionButton(
                        icon: Icons.call_end,
                        color: Colors.red,
                        onTap: () => _decline(context),
                      ),
                      _CallActionButton(
                        icon: Icons.call,
                        color: Colors.green,
                        onTap: () => _accept(context),
                      ),
                    ],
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

class _CallActionButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _CallActionButton({required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: Icon(icon, color: Colors.white, size: 28),
      ),
    );
  }
}
