import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../cores/providers/auth_provider.dart';
import '../../cores/services/capsule_service.dart';
import '../../utils/theme.dart';
import '../../widgets/gradient_button.dart';

class CreateCapsuleScreen extends StatefulWidget {
  final String chatId;
  const CreateCapsuleScreen({super.key, required this.chatId});

  @override
  State<CreateCapsuleScreen> createState() => _CreateCapsuleScreenState();
}

class _CreateCapsuleScreenState extends State<CreateCapsuleScreen> {
  ///controllers
  final _titleController = TextEditingController();
  final _textController = TextEditingController();
  final _capsuleService = CapsuleService();

  DateTime? _unlockDate;
  bool _sending = false;

  ///pick date and time
  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (time == null) return;

    setState(() {
      _unlockDate = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }
      ///create capsule
  Future<void> _createCapsule() async {
    if (_textController.text.trim().isEmpty || _unlockDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Write a message and pick an unlock date')),
      );
      return;
    }
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;

    setState(() => _sending = true);
    try {
      await _capsuleService.createCapsule(
        chatId: widget.chatId,
        senderId: user.id,
        senderName: user.name,
        title: _titleController.text.trim(),
        text: _textController.text.trim(),
        unlockTime: _unlockDate!,
      );
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {

    ///main root of screen
    return Scaffold(
      ///app bar
      appBar: AppBar(title: const Text('New time capsule')),
      ///body of screen
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Write a message that stays locked until a future date - like a letter to be opened later.',
              style: TextStyle(color: AppColors.textSecondaryLight),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Title (optional)', hintText: 'e.g. Happy Birthday!'),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _textController,
              maxLines: 5,
              decoration: const InputDecoration(labelText: 'Your message', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: _pickDateTime,
              icon: const Icon(Icons.calendar_today, size: 18),
              label: Text(_unlockDate == null
                  ? 'Pick unlock date & time'
                  : 'Unlocks: ${_unlockDate!.toLocal()}'.split('.').first),
            ),
            const SizedBox(height: 32),
            GradientButton(label: 'Lock and send', onPressed: _createCapsule, isLoading: _sending),
          ],
        ),
      ),
    );
  }
}
