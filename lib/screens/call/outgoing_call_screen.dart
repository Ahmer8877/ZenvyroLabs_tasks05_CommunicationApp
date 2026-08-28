import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../cores/models/call_model.dart';
import '../../cores/providers/call_provider.dart';
import '../../cores/services/supabase_service.dart';
import '../../utils/theme.dart';
import 'active_call_screen.dart';

class OutgoingCallScreen extends StatefulWidget {
  final String receiverId;
  final String receiverName;
  final String receiverPhotoUrl;

  const OutgoingCallScreen({
    super.key,
    required this.receiverId,
    required this.receiverName,
    this.receiverPhotoUrl = '',
  });

  @override
  State<OutgoingCallScreen> createState() => _OutgoingCallScreenState();
}

class _OutgoingCallScreenState extends State<OutgoingCallScreen> {
  CallModel? _call;

  @override
  void initState() {
    super.initState();
    _startCall();
  }

  Future<void> _startCall() async {
    final callProvider = context.read<CallProvider>();
    final myId = SupabaseService.currentUserId!;
    final myProfile = await SupabaseService.client.from('profiles').select('name,photo_url').eq('id', myId).single();

    final call = await callProvider.callService.sendCallInvite(
      receiverId: widget.receiverId,
      callerId: myId,
      callerName: myProfile['name'] ?? 'Someone',
      callerPhotoUrl: myProfile['photo_url'] ?? '',
    );

    if (!mounted) return;
    setState(() => _call = call);
    callProvider.currentCall = call;
    callProvider.setState(CallState.ringingOutgoing);

    callProvider.callService.listenForResponse(
      myUserId: myId,
      callId: call.callId,
      onAccepted: () async {
          await callProvider.callService.joinCall(call.callId);
          callProvider.setState(CallState.active);
          if (mounted) {
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ActiveCallScreen(call: call)));
          }
        },
        onDeclined: () {
          callProvider.setState(CallState.idle);
          if (mounted) Navigator.pop(context);
          },
    );
  }



  void _cancel() {
    final callProvider = context.read<CallProvider>();
    if (_call != null) {
      callProvider.callService.sendCallEnd(otherUserId: widget.receiverId, callId: _call!.callId);
    }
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
                  backgroundImage: widget.receiverPhotoUrl.isNotEmpty ? NetworkImage(widget.receiverPhotoUrl) : null,
                  child: widget.receiverPhotoUrl.isEmpty
                      ? Text(widget.receiverName.isNotEmpty ? widget.receiverName[0].toUpperCase() : '?',
                          style: const TextStyle(color: Colors.white, fontSize: 40))
                      : null,
                ),
                const SizedBox(height: 20),
                Text(widget.receiverName, style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                const Text('Calling...', style: TextStyle(color: Colors.white70)),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.only(bottom: 40),
                  child: GestureDetector(
                    onTap: _cancel,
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
