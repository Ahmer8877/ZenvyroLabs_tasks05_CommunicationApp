import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../cores/models/message_model.dart';
import '../utils/theme.dart';

class CapsuleCard extends StatelessWidget {
  final MessageModel capsule;
  final VoidCallback onTap;

  const CapsuleCard({super.key, required this.capsule, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final unlocked = capsule.canReveal();
    final unlockDate = capsule.unlockTime != null
        ? DateFormat('MMM d, yyyy - h:mm a').format(capsule.unlockTime!)
        : '';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.all(12),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            gradient: AppGradients.capsuleIcon,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(unlocked ? Icons.lock_open : Icons.lock_clock, color: Colors.white),
        ),
        title: Text(
          capsule.capsuleTitle.isEmpty ? 'Time capsule' : capsule.capsuleTitle,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(unlocked ? 'Unlocked' : 'Unlocks $unlockDate'),
        trailing: unlocked
            ? const Icon(Icons.chevron_right)
            : const Icon(Icons.lock, size: 18, color: AppColors.emberAmber),
      ),
    );
  }
}
