class CallModel {
  final String callId; // also used as the Agora channel name
  final String callerId;
  final String callerName;
  final String callerPhotoUrl;
  final String receiverId;

  const CallModel({
    required this.callId,
    required this.callerId,
    required this.callerName,
    this.callerPhotoUrl = '',
    required this.receiverId,
  });

  Map<String, dynamic> toPayload() => {
        'callId': callId,
        'callerId': callerId,
        'callerName': callerName,
        'callerPhotoUrl': callerPhotoUrl,
        'receiverId': receiverId,
      };

  factory CallModel.fromPayload(Map<String, dynamic> rawPayload) {
    // Some supabase_flutter versions deliver the broadcast payload nested
    // inside a 'payload' key instead of flat at the top level - handle both.
    final payload = (rawPayload['payload'] is Map)
        ? Map<String, dynamic>.from(rawPayload['payload'] as Map)
        : rawPayload;

    return CallModel(
      callId: payload['callId']?.toString() ?? '',
      callerId: payload['callerId']?.toString() ?? '',
      callerName: payload['callerName']?.toString() ?? 'Unknown',
      callerPhotoUrl: payload['callerPhotoUrl']?.toString() ?? '',
      receiverId: payload['receiverId']?.toString() ?? '',
    );
  }}
