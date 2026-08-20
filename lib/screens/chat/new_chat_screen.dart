import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../cores/models/user_model.dart';
import '../../cores/providers/chat_provider.dart';
import '../../cores/services/supabase_service.dart';
import '../../utils/constants.dart';
import 'chat_screen.dart';

class NewChatScreen extends StatefulWidget {
  const NewChatScreen({super.key});

  @override
  State<NewChatScreen> createState() => _NewChatScreenState();
}

class _NewChatScreenState extends State<NewChatScreen> {
  ///controllers and variables and list
  final _searchController = TextEditingController();
  List<UserModel> _results = [];
  bool _loading = false;

  ///search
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
    ///start chat
  Future<void> _startChat(UserModel user) async {
    setState(() => _loading = true);
    try {
      final chatId = await context.read<ChatProvider>().openChatWith(user.id);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => ChatScreen(chatId: chatId, otherUserId: user.id)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not start chat: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ///main root of screen
    return Scaffold(
      ///app bar
      appBar: AppBar(
        title: TextField(
          controller: _searchController,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Search by name...', border: InputBorder.none),
          onChanged: _search,
        ),
      ),
      ///body of screen
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
        itemCount: _results.length,
        itemBuilder: (context, i) {
          final user = _results[i];
          return ListTile(
            leading: CircleAvatar(child: Text(user.name.isNotEmpty ? user.name[0].toUpperCase() : '?')),
            title: Text(user.name),
            subtitle: Text(user.email),
            onTap: () => _startChat(user),
          );
        },
      ),
    );
  }
}
