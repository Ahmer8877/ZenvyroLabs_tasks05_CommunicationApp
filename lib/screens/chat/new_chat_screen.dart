import 'package:flutter/material.dart' hide ConnectionState;
import 'package:provider/provider.dart';
import '../../cores/models/connection_model.dart';
import '../../cores/models/user_model.dart';
import '../../cores/providers/chat_provider.dart';
import '../../cores/services/connection_service.dart';
import '../../cores/services/supabase_service.dart';
import '../../utils/constants.dart';
import '../../utils/theme.dart';
import 'chat_screen.dart';

class NewChatScreen extends StatefulWidget {
  const NewChatScreen({super.key});

  @override
  State<NewChatScreen> createState() => _NewChatScreenState();
}

class _NewChatScreenState extends State<NewChatScreen> {
  final _searchController = TextEditingController();
  List<UserModel> _results = [];
  bool _loading = false;

  Future<void> _search(String query) async {
    if (query.trim().isEmpty) {
      setState(() => _results = []);
      return;
    }
    setState(() => _loading = true);
    final data = await SupabaseService.client
        .from(SupabaseTables.profiles)
        .select()
        .ilike('name', '%$query%')
        .neq('id', SupabaseService.currentUserId ?? '')
        .limit(20);

    setState(() {
      _results = (data as List).map((e) => UserModel.fromMap(e)).toList();
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _searchController,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Search by name...', border: InputBorder.none),
          onChanged: _search,
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        itemCount: _results.length,
        itemBuilder: (context, i) => _UserResultTile(user: _results[i]),
      ),
    );
  }
}

/// A single search-result card. Fetches the connection state with this
/// user and shows the right action: Connect / Requested (cancel) /
/// Respond (accept-decline) / open chat directly if already connected.
class _UserResultTile extends StatefulWidget {
  final UserModel user;
  const _UserResultTile({required this.user});

  @override
  State<_UserResultTile> createState() => _UserResultTileState();
}

class _UserResultTileState extends State<_UserResultTile> {
  final _connectionService = ConnectionService();
  late Future<ConnectionState> _stateFuture;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _stateFuture = _connectionService.getConnectionState(widget.user.id);
  }

  void _refresh() {
    setState(() => _stateFuture = _connectionService.getConnectionState(widget.user.id));
  }

  Future<void> _sendRequest() async {
    setState(() => _busy = true);
    try {
      await _connectionService.sendRequest(widget.user.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Request sent to ${widget.user.name}')),
        );
      }
      _refresh();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not send request: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancelRequest(String requestId) async {
    setState(() => _busy = true);
    try {
      await _connectionService.cancelRequest(requestId);
      _refresh();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _respondToIncoming(String requestId, bool accept) async {
    setState(() => _busy = true);
    try {
      if (accept) {
        await _connectionService.acceptRequest(requestId);
      } else {
        await _connectionService.declineRequest(requestId);
      }
      _refresh();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openChat() async {
    setState(() => _busy = true);
    try {
      final chatId = await context.read<ChatProvider>().openChatWith(widget.user.id);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => ChatScreen(chatId: chatId, otherUserId: widget.user.id)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not open chat: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _buildTrailing(ConnectionState state) {
    if (_busy) {
      return const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2));
    }
    switch (state.status) {
      case ConnectionStatus.none:
        return TextButton(onPressed: _sendRequest, child: const Text('Connect'));
      case ConnectionStatus.pendingSent:
        return TextButton(
          onPressed: () => _cancelRequest(state.requestId!),
          child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
        );
      case ConnectionStatus.pendingReceived:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.close, color: Colors.red),
              onPressed: () => _respondToIncoming(state.requestId!, false),
            ),
            IconButton(
              icon: const Icon(Icons.check_circle, color: Colors.green),
              onPressed: () => _respondToIncoming(state.requestId!, true),
            ),
          ],
        );
      case ConnectionStatus.accepted:
        return const Icon(Icons.chevron_right);
    }
  }

  String _subtitleFor(ConnectionState state) {
    switch (state.status) {
      case ConnectionStatus.none:
        return widget.user.email;
      case ConnectionStatus.pendingSent:
        return 'Request sent - waiting for approval';
      case ConnectionStatus.pendingReceived:
        return 'Wants to connect with you';
      case ConnectionStatus.accepted:
        return widget.user.email;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ConnectionState>(
      future: _stateFuture,
      builder: (context, snapshot) {
        final state = snapshot.data ?? ConnectionState.none();

        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          elevation: 3,
          shadowColor: Colors.black.withOpacity(0.15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            leading: CircleAvatar(
              radius: 22,
              backgroundColor: AppColors.twilightViolet.withOpacity(0.15),
              backgroundImage: widget.user.photoUrl.isNotEmpty ? NetworkImage(widget.user.photoUrl) : null,
              child: widget.user.photoUrl.isEmpty
                  ? Text(
                widget.user.name.isNotEmpty ? widget.user.name[0].toUpperCase() : '?',
                style: const TextStyle(color: AppColors.twilightViolet, fontWeight: FontWeight.bold),
              )
                  : null,
            ),
            title: Text(widget.user.name, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(_subtitleFor(state), style: const TextStyle(fontSize: 12)),
            trailing: _buildTrailing(state),
            onTap: (!_busy && state.status == ConnectionStatus.accepted) ? _openChat : null,
          ),
        );
      },
    );
  }
}
