import 'package:flutter/material.dart';
import '../cores/models/status_model.dart';
import '../cores/models/user_model.dart';
import '../cores/services/status_service.dart';
import '../cores/services/supabase_service.dart';
import '../utils/constants.dart';
import '../utils/theme.dart';
import '../screens/status/create_status_screen.dart';
import '../screens/status/status_viewer_screen.dart';

class StatusStrip extends StatefulWidget {
  const StatusStrip({super.key});

  @override
  State<StatusStrip> createState() => _StatusStripState();
}

class _StatusStripState extends State<StatusStrip> {
  final _statusService = StatusService();
  final Map<String, UserModel> _profileCache = {};

  Future<UserModel?> _getProfile(String userId) async {
    if (_profileCache.containsKey(userId)) return _profileCache[userId];
    try {
      final data = await SupabaseService.client.from(SupabaseTables.profiles).select().eq('id', userId).single();
      final user = UserModel.fromMap(data);
      _profileCache[userId] = user;
      return user;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final myId = SupabaseService.currentUserId ?? '';

    return SizedBox(
      height: 96,
      child: StreamBuilder<List<StatusModel>>(
        stream: _statusService.streamActiveStatuses(),
        builder: (context, snapshot) {
          final all = snapshot.data ?? [];
          final Map<String, List<StatusModel>> grouped = {};
          for (final s in all) {
            grouped.putIfAbsent(s.userId, () => []).add(s);
          }

          final myStatuses = grouped[myId] ?? [];
          final otherUserIds = grouped.keys.where((id) => id != myId).toList();

          return ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            children: [
              _MyStatusCircle(statuses: myStatuses),
              ...otherUserIds.map((uid) => FutureBuilder<UserModel?>(
                future: _getProfile(uid),
                builder: (context, userSnap) {
                  if (!userSnap.hasData) return const SizedBox(width: 70);
                  return _OtherStatusCircle(user: userSnap.data!, statuses: grouped[uid]!);
                },
              )),
            ],
          );
        },
      ),
    );
  }
}

class _MyStatusCircle extends StatelessWidget {
  final List<StatusModel> statuses;
  const _MyStatusCircle({required this.statuses});

  Color _hexToColor(String hex) => Color(int.parse(hex.replaceFirst('#', '0xFF')));

  @override
  Widget build(BuildContext context) {
    final hasStatus = statuses.isNotEmpty;
    final latest = hasStatus ? statuses.first : null;

    return GestureDetector(
      onTap: () {
        if (hasStatus) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => StatusViewerScreen(statuses: statuses, isOwnStatus: true)),
          );
        } else {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateStatusScreen()));
        }
      },
      child: SizedBox(
        width: 70,
        child: Column(
          children: [
            Stack(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: hasStatus ? AppGradients.duskToDawn : null,
                    border: hasStatus ? null : Border.all(color: Colors.grey.shade300, width: 2),
                  ),
                  padding: const EdgeInsets.all(2),
                  child: ClipOval(
                    child: latest == null
                        ? CircleAvatar(
                      backgroundColor: AppColors.twilightViolet.withOpacity(0.15),
                      child: const Icon(Icons.person, color: AppColors.twilightViolet),
                    )
                        : _StatusThumbnail(status: latest),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(color: AppColors.emberAmber, shape: BoxShape.circle),
                    child: const Icon(Icons.add, size: 14, color: Colors.white),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text('Your status', style: TextStyle(fontSize: 11), overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}

class _OtherStatusCircle extends StatelessWidget {
  final UserModel user;
  final List<StatusModel> statuses;
  const _OtherStatusCircle({required this.user, required this.statuses});

  @override
  Widget build(BuildContext context) {
    final latest = statuses.first; // newest status represents the circle

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => StatusViewerScreen(statuses: statuses, isOwnStatus: false)),
      ),
      child: SizedBox(
        width: 70,
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              padding: const EdgeInsets.all(2),
              decoration: const BoxDecoration(gradient: AppGradients.duskToDawn, shape: BoxShape.circle),
              child: ClipOval(child: _StatusThumbnail(status: latest)),
            ),
            const SizedBox(height: 4),
            Text(user.name, style: const TextStyle(fontSize: 11), overflow: TextOverflow.ellipsis, maxLines: 1),
          ],
        ),
      ),
    );
  }
}

/// Shows the actual content of a status inside a small circle: the image
/// itself for image statuses, a dark tile with a play icon for videos
/// (avoids the cost/complexity of generating a real video frame thumbnail),
/// or the status's chosen background color with a text icon for text posts.
class _StatusThumbnail extends StatelessWidget {
  final StatusModel status;
  const _StatusThumbnail({required this.status});

  Color _hexToColor(String hex) => Color(int.parse(hex.replaceFirst('#', '0xFF')));

  @override
  Widget build(BuildContext context) {
    switch (status.type) {
      case StatusType.image:
        return Image.network(
          status.mediaUrl,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          errorBuilder: (context, error, stackTrace) => Container(
            color: Colors.black12,
            child: const Icon(Icons.broken_image_outlined, color: Colors.grey, size: 20),
          ),
        );
      case StatusType.video:
        return Container(
          color: Colors.black87,
          alignment: Alignment.center,
          child: const Icon(Icons.play_arrow, color: Colors.white, size: 22),
        );
      case StatusType.text:
        return Container(
          color: _hexToColor(status.backgroundColor),
          alignment: Alignment.center,
          child: const Icon(Icons.text_fields, color: Colors.white70, size: 18),
        );
    }
  }
}
