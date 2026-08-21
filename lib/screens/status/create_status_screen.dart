import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../cores/services/status_service.dart';
import '../../utils/theme.dart';

class CreateStatusScreen extends StatefulWidget {
  const CreateStatusScreen({super.key});

  @override
  State<CreateStatusScreen> createState() => _CreateStatusScreenState();
}

class _CreateStatusScreenState extends State<CreateStatusScreen> {
  final _textController = TextEditingController();
  final _statusService = StatusService();
  bool _posting = false;

  final _colors = const [
    '#12082B', '#3B1E5E', '#8C3F6B', '#FF9B54', '#1A1428', '#5B2A73',
  ];
  int _selectedColorIndex = 1;

  Future<void> _postText() async {
    if (_textController.text.trim().isEmpty) return;
    setState(() => _posting = true);
    try {
      await _statusService.createTextStatus(
        text: _textController.text.trim(),
        backgroundColor: _colors[_selectedColorIndex],
      );
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  Future<void> _postImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    setState(() => _posting = true);
    try {
      await _statusService.createImageStatus(File(picked.path));
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  Future<void> _postVideo() async {
    final picked = await ImagePicker().pickVideo(source: ImageSource.gallery);
    if (picked == null) return;
    setState(() => _posting = true);
    try {
      await _statusService.createVideoStatus(File(picked.path));
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  Color _hexToColor(String hex) => Color(int.parse(hex.replaceFirst('#', '0xFF')));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _hexToColor(_colors[_selectedColorIndex]),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.videocam_outlined), onPressed: _posting ? null : _postVideo),
          IconButton(icon: const Icon(Icons.image_outlined), onPressed: _posting ? null : _postImage),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: TextField(
                    controller: _textController,
                    maxLines: null,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w600),
                    decoration: const InputDecoration(
                      hintText: "What's on your mind?",
                      hintStyle: TextStyle(color: Colors.white60),
                      border: InputBorder.none,
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 50,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _colors.length,
                itemBuilder: (context, i) => GestureDetector(
                  onTap: () => setState(() => _selectedColorIndex = i),
                  child: Container(
                    width: 36,
                    height: 36,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: _hexToColor(_colors[i]),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white,
                        width: _selectedColorIndex == i ? 3 : 1,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _posting ? null : _postText,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.emberAmber,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _posting
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Post status', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
