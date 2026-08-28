enum ConnectionStatus { none, pendingSent, pendingReceived, accepted }

/// Represents the connection relationship between the current user and
/// another user, along with the underlying request id (needed to
/// accept/decline/cancel).
class ConnectionState {
  final ConnectionStatus status;
  final String? requestId;

  const ConnectionState({required this.status, this.requestId});

  factory ConnectionState.none() => const ConnectionState(status: ConnectionStatus.none);
}
