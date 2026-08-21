import 'package:flutter/material.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../cores/services/status_service.dart';
import '../../utils/theme.dart';

class StatusViewersScreen extends StatefulWidget {
  final String statusId;
  const StatusViewersScreen({super.key, required this.statusId});

  @override
  State<StatusViewersScreen> createState() => _StatusViewersScreenState();
}

class _StatusViewersScreenState extends State<StatusViewersScreen> {
  final _statusService = StatusService();
  late Future<List<Map<String, dynamic>>> _viewersFuture;

  @override
  void initState() {
    super.initState();
    _viewersFuture = _statusService.getViewers(widget.statusId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Viewed by')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _viewersFuture,
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final viewers = snapshot.data!;
          if (viewers.isEmpty) {
            return const Center(child: Text('No views yet'));
          }
          return ListView.builder(
            itemCount: viewers.length,
            itemBuilder: (context, i) {
              final v = viewers[i];
              final photoUrl = v['photo_url'] as String? ?? '';
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.twilightViolet.withOpacity(0.15),
                  backgroundImage: photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
                  child: photoUrl.isEmpty
                      ? Text((v['name'] as String).isNotEmpty ? v['name'][0].toUpperCase() : '?',
                          style: const TextStyle(color: AppColors.twilightViolet))
                      : null,
                ),
                title: Text(v['name'] ?? 'Unknown'),
                trailing: Text(
                  timeago.format(DateTime.parse(v['viewed_at'])),
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
