import 'package:flutter/foundation.dart';
import '../../utils/constants.dart';
import '../services/connection_service.dart';
import '../services/notification_service.dart';
import '../services/supabase_service.dart';

/// Watches the current user's OWN sent connection requests and fires a
/// local notification when the other person accepts or declines - so the
/// sender always finds out what happened to their request.
class ConnectionProvider extends ChangeNotifier {
  final ConnectionService _service = ConnectionService();
  final Map<String, String> _lastKnownStatus = {}; // requestId -> status
  bool _isFirstEmission = true;

  void listenForMyRequestUpdates() {
    _service.streamMySentRequests().listen((requests) async {
      for (final r in requests) {
        final id = r['id'].toString();
        final status = r['status'] as String;
        final previous = _lastKnownStatus[id];
        _lastKnownStatus[id] = status;

        // Skip the first snapshot (initial load) so we don't notify about
        // requests that were already accepted/declined before this session.
        if (_isFirstEmission) continue;
        if (previous != 'pending') continue;

        if (status == 'accepted') {
          final name = await _fetchName(r['receiver_id']);
          await NotificationService.showNewMessageNotification(
            senderName: 'Connection request',
            message: '$name accepted your request! You can now chat.',
          );
        } else if (status == 'declined' || status == 'cancelled') {
          final name = await _fetchName(r['receiver_id']);
          await NotificationService.showNewMessageNotification(
            senderName: 'Connection request',
            message: '$name declined your connection request.',
          );
        }
      }
      _isFirstEmission = false;
      notifyListeners();
    });
  }

  Future<String> _fetchName(String userId) async {
    try {
      final data =
          await SupabaseService.client.from(SupabaseTables.profiles).select('name').eq('id', userId).single();
      return data['name'] ?? 'Someone';
    } catch (_) {
      return 'Someone';
    }
  }
}
