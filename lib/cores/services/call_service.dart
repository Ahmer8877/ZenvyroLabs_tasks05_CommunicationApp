import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../utils/constants.dart';
import 'supabase_service.dart';
import '../models/call_model.dart';

/// Handles two separate concerns for voice calling:
///
/// 1. Agora RTC
///    - Actual voice/audio communication.
///
/// 2. Supabase Realtime Broadcast
///    - Call signaling:
///      invite, accept, decline and end.
///
/// Each logged-in user listens on:
///     calls:{userId}
///
/// The callId is also used as the Agora channel name.
class CallService {
  final _client = SupabaseService.client;
  final _uuid = const Uuid();

  RtcEngine? _engine;

  // Personal channel for incoming calls.
  RealtimeChannel? _myListenChannel;

  // Temporary channel for accept/decline responses.
  RealtimeChannel? _responseChannel;

  // ============================================================
  // INCOMING CALL LISTENER
  // ============================================================

  /// Starts listening for incoming calls.
  ///
  /// This should be called once after the user is authenticated.
  void listenForIncomingCalls({
    required String myUserId,
    required void Function(CallModel call) onInvite,
    required void Function(String callId) onCallEnded,
  }) {
    // Prevent duplicate listeners.
    stopListening();

    _myListenChannel = _client.channel('calls:$myUserId');

    _myListenChannel!
        .onBroadcast(
      event: 'invite',
      callback: (payload) {
        print('RAW INVITE PAYLOAD: $payload');   // debug ke liye
        try {
          final call = CallModel.fromPayload(payload);
          onInvite(call);
        } catch (e) {
          print('Error parsing incoming call: $e');
        }
      },
    )
        .onBroadcast(
      event: 'end',
      callback: (payload) {
        final callId = payload['callId'];

        if (callId != null) {
          onCallEnded(callId.toString());
        }
      },
    )
        .subscribe();
  }

  /// Stops the incoming call listener.
  Future<void> stopListening() async {
    if (_myListenChannel != null) {
      await _myListenChannel!.unsubscribe();
      _myListenChannel = null;
    }
  }

  // ============================================================
  // SEND CALL INVITE
  // ============================================================

  /// Sends a call invitation to another user.
  Future<CallModel> sendCallInvite({
    required String receiverId,
    required String callerId,
    required String callerName,
    String callerPhotoUrl = '',
  }) async {
    final call = CallModel(
      callId: _uuid.v4(),
      callerId: callerId,
      callerName: callerName,
      callerPhotoUrl: callerPhotoUrl,
      receiverId: receiverId,
    );

    final channel = _client.channel('calls:$receiverId');

    try {
      await channel.subscribe();

      await channel.sendBroadcastMessage(
        event: 'invite',
        payload: call.toPayload(),
      );
    } finally {
      // This channel is only needed to send the invite.
      await channel.unsubscribe();
    }

    return call;
  }

  // ============================================================
  // ACCEPT / DECLINE CALL
  // ============================================================

  /// Sends an accept or decline response to the caller.
  Future<void> respondToCall({
    required String callerId,
    required String callId,
    required bool accepted,
  }) async {
    final channel = _client.channel('calls:$callerId');

    try {
      await channel.subscribe();

      await channel.sendBroadcastMessage(
        event: accepted ? 'accept' : 'decline',
        payload: {
          'callId': callId,
        },
      );
    } finally {
      await channel.unsubscribe();
    }
  }

  // ============================================================
  // LISTEN FOR ACCEPT / DECLINE
  // ============================================================

  /// Listens for the receiver's accept/decline response.
  ///
  /// [myUserId] = caller's user ID.
  /// [callId] = current call ID.
  void listenForResponse({
    required String myUserId,
    required String callId,
    required void Function() onAccepted,
    required void Function() onDeclined,
  }) {
    // Remove previous response listener.
    stopResponseListening();

    _responseChannel = _client.channel('calls:$myUserId');

    _responseChannel!
        .onBroadcast(
      event: 'accept',
      callback: (payload) {
        final receivedCallId = payload['callId']?.toString();

        // Only respond to the current call.
        if (receivedCallId == callId) {
          onAccepted();
        }
      },
    )
        .onBroadcast(
      event: 'decline',
      callback: (payload) {
        final receivedCallId = payload['callId']?.toString();

        // Only respond to the current call.
        if (receivedCallId == callId) {
          onDeclined();
        }
      },
    )
        .subscribe();
  }

  /// Stops accept/decline response listener.
  Future<void> stopResponseListening() async {
    if (_responseChannel != null) {
      await _responseChannel!.unsubscribe();
      _responseChannel = null;
    }
  }

  // ============================================================
  // END CALL
  // ============================================================

  /// Tells the other user that the call has ended.
  Future<void> sendCallEnd({
    required String otherUserId,
    required String callId,
  }) async {
    final channel = _client.channel('calls:$otherUserId');

    try {
      await channel.subscribe();

      await channel.sendBroadcastMessage(
        event: 'end',
        payload: {
          'callId': callId,
        },
      );
    } finally {
      await channel.unsubscribe();
    }
  }

  // ============================================================
  // AGORA
  // ============================================================

  /// Initializes Agora and joins the voice channel.
  ///
  /// The [channelName] should normally be the callId.
  Future<void> joinCall(String channelName) async {
    // If an old engine exists, clean it first.
    if (_engine != null) {
      await leaveCall();
    }

    _engine = createAgoraRtcEngine();

    await _engine!.initialize(
      RtcEngineContext(
        appId: AgoraConfig.appId,
      ),
    );

    await _engine!.enableAudio();

    // Start with normal earpiece/audio route.
    await _engine!.setDefaultAudioRouteToSpeakerphone(false);

    // IMPORTANT:
    // Empty token only works when Agora App Certificate
    // is disabled for testing.
    await _engine!.joinChannel(
      token: '',
      channelId: channelName,
      uid: 0,
      options: const ChannelMediaOptions(
        clientRoleType: ClientRoleType.clientRoleBroadcaster,
        channelProfile: ChannelProfileType.channelProfileCommunication,
      ),
    );
  }

  /// Gives access to the Agora engine.
  RtcEngine? get engine => _engine;

  // ============================================================
  // MUTE
  // ============================================================

  Future<void> toggleMute(bool muted) async {
    if (_engine == null) return;

    await _engine!.muteLocalAudioStream(muted);
  }

  // ============================================================
  // SPEAKER
  // ============================================================

  Future<void> toggleSpeaker(bool speakerOn) async {
    if (_engine == null) return;

    await _engine!.setEnableSpeakerphone(speakerOn);
  }

  // ============================================================
  // LEAVE CALL
  // ============================================================

  Future<void> leaveCall() async {
    try {
      if (_engine != null) {
        await _engine!.leaveChannel();
        await _engine!.release();
      }
    } catch (e) {
      print('Error leaving Agora call: $e');
    } finally {
      _engine = null;
    }
  }

  // ============================================================
  // COMPLETE CLEANUP
  // ============================================================

  /// Cleans up all CallService listeners and Agora resources.
  Future<void> dispose() async {
    await stopListening();
    await stopResponseListening();
    await leaveCall();
  }
}