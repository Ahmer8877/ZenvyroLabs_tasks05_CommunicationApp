import 'supabase_service.dart';
import '../models/connection_model.dart';

class ConnectionService {
  final _client = SupabaseService.client;

  /// Determines the relationship between the current user and [otherUserId]:
  /// none / pending_sent (I sent it) / pending_received (they sent it) / accepted.
  Future<ConnectionState> getConnectionState(String otherUserId) async {
    final myId = SupabaseService.currentUserId!;
    final rows = await _client
        .from('connection_requests')
        .select()
        .or('and(sender_id.eq.$myId,receiver_id.eq.$otherUserId),and(sender_id.eq.$otherUserId,receiver_id.eq.$myId)')
        .inFilter('status', ['pending', 'accepted'])
        .order('created_at', ascending: false)
        .limit(1);

    if ((rows as List).isEmpty) return ConnectionState.none();

    final row = rows.first;
    final status = row['status'] as String;
    final id = row['id'].toString();

    if (status == 'accepted') {
      return ConnectionState(status: ConnectionStatus.accepted, requestId: id);
    }
    // status == 'pending'
    if (row['sender_id'] == myId) {
      return ConnectionState(status: ConnectionStatus.pendingSent, requestId: id);
    } else {
      return ConnectionState(status: ConnectionStatus.pendingReceived, requestId: id);
    }
  }

  Future<void> sendRequest(String receiverId) async {
    final myId = SupabaseService.currentUserId!;
    await _client.from('connection_requests').insert({
      'sender_id': myId,
      'receiver_id': receiverId,
      'status': 'pending',
    });
  }

  Future<void> cancelRequest(String requestId) async {
    await _client
        .from('connection_requests')
        .update({'status': 'cancelled', 'updated_at': DateTime.now().toIso8601String()}).eq('id', requestId);
  }

  Future<void> acceptRequest(String requestId) async {
    await _client
        .from('connection_requests')
        .update({'status': 'accepted', 'updated_at': DateTime.now().toIso8601String()}).eq('id', requestId);
  }

  Future<void> declineRequest(String requestId) async {
    await _client
        .from('connection_requests')
        .update({'status': 'declined', 'updated_at': DateTime.now().toIso8601String()}).eq('id', requestId);
  }

  /// Live stream of incoming pending requests (people who want to connect
  /// with me), newest first.
  Stream<List<Map<String, dynamic>>> streamIncomingRequests() {
    final myId = SupabaseService.currentUserId!;
    return _client
        .from('connection_requests')
        .stream(primaryKey: ['id'])
        .eq('receiver_id', myId)
        .order('created_at', ascending: false)
        .map((rows) => rows.where((r) => r['status'] == 'pending').toList());
  }

  /// Live stream of requests I sent, used to detect when someone accepts
  /// or declines my request so I can be notified.
  Stream<List<Map<String, dynamic>>> streamMySentRequests() {
    final myId = SupabaseService.currentUserId!;
    return _client
        .from('connection_requests')
        .stream(primaryKey: ['id'])
        .eq('sender_id', myId)
        .order('updated_at', ascending: false);
  }
}
