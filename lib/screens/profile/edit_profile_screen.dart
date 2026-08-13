import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../cores/providers/auth_provider.dart';
import '../../cores/services/storage_service.dart';
import '../../cores/services/supabase_service.dart';
import '../../utils/constants.dart';
import '../../widgets/gradient_button.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  ///controllers and storage service
  late TextEditingController _nameController;
  late TextEditingController _bioController;
  final _storageService = StorageService();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().currentUser;
    _nameController = TextEditingController(text: user?.name ?? '');
    _bioController = TextEditingController(text: user?.bio ?? '');
  }
    ///change avatar
  Future<void> _changeAvatar() async {
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    final url = await _storageService.uploadAvatar(File(picked.path), user.id);
    await SupabaseService.client.from(SupabaseTables.profiles).update({'photo_url': url}).eq('id', user.id);
    if (mounted) await context.read<AuthProvider>().loadCurrentProfile();
  }
    ///save
  Future<void> _save() async {
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;
    setState(() => _saving = true);
    try {
      await SupabaseService.client.from(SupabaseTables.profiles).update({
        'name': _nameController.text.trim(),
        'bio': _bioController.text.trim(),
      }).eq('id', user.id);
      await context.read<AuthProvider>().loadCurrentProfile();
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ///auth provider
    final user = context.watch<AuthProvider>().currentUser;

    ///main root of screen
    return Scaffold(
      ///app bar
      appBar: AppBar(title: const Text('Edit profile')),
      ///body of screen
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            GestureDetector(
              onTap: _changeAvatar,
              child: CircleAvatar(
                radius: 44,
                backgroundImage: user?.photoUrl.isNotEmpty == true ? NetworkImage(user!.photoUrl) : null,
                child: user?.photoUrl.isEmpty != false ? const Icon(Icons.camera_alt) : null,
              ),
            ),
            const SizedBox(height: 24),
            TextField(controller: _nameController, decoration: const InputDecoration(labelText: 'Name')),
            const SizedBox(height: 14),
            TextField(controller: _bioController, decoration: const InputDecoration(labelText: 'Bio'), maxLines: 3),
            const SizedBox(height: 24),
            GradientButton(label: 'Save changes', onPressed: _save, isLoading: _saving),
          ],
        ),
      ),
    );
  }
}
