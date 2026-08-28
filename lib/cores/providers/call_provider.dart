import 'package:flutter/material.dart';
import '../../screens/call/incoming_call_screen.dart';
import '../services/call_service.dart';
import '../services/supabase_service.dart';
import '../models/call_model.dart';

enum CallState { idle, ringingIncoming, ringingOutgoing, active }

/// Tracks the app-wide calling state and listens for incoming calls no
/// matter which screen the user is currently on, using a global
/// navigatorKey to push the incoming-call screen on top of everything.
class CallProvider extends ChangeNotifier {
  final CallService callService = CallService();
  CallState state = CallState.idle;
  CallModel? currentCall;
  bool _isListening = false;

  final GlobalKey<NavigatorState> navigatorKey;
  CallProvider(this.navigatorKey);

  void startListening() {
    if (_isListening) return;

    final myId = SupabaseService.currentUserId;
    if (myId == null) return;

    _isListening = true;

    callService.listenForIncomingCalls(
      myUserId: myId,
      onInvite: (call) {
        if (state != CallState.idle) return;

        currentCall = call;
        state = CallState.ringingIncoming;
        notifyListeners();

        navigatorKey.currentState?.push(
          MaterialPageRoute(
            builder: (_) => IncomingCallScreen(call: call),
          ),
        );
      },
      onCallEnded: (callId) {
        if (currentCall?.callId == callId) {
          _resetAndPopToRoot();
        }
      },
    );
  }
  void _resetAndPopToRoot() {
    state = CallState.idle;
    currentCall = null;
    notifyListeners();
    // Pop any call-related screen that might still be open.
    navigatorKey.currentState?.popUntil((route) => route.isFirst);  }

  void setState(CallState newState) {
    state = newState;
    notifyListeners();
  }

  Future<void> endCall() async {
    if (currentCall == null) return;

    final call = currentCall!;
    final myId = SupabaseService.currentUserId;

    if (myId == null) return;

    final otherUserId =
    call.callerId == myId ? call.receiverId : call.callerId;

    await callService.sendCallEnd(
      otherUserId: otherUserId,
      callId: call.callId,
    );

    await callService.leaveCall();
    await callService.stopResponseListening();

    _resetAndPopToRoot();
  }
  @override
  void dispose() {
    callService.dispose();
    super.dispose();
  }
}
