import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../cores/providers/call_provider.dart';
import '../../widgets/animated_bottom_nav.dart';
import 'chats_tab.dart';
import 'capsules_tab.dart';
import 'profile_tab.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  final _tabs = const [ChatsTab(), CapsulesTab(), ProfileTab()];

  final _navItems = const [
    BottomNavEntry(icon: Icons.chat_bubble_outline, activeIcon: Icons.chat_bubble, label: 'Chats'),
    BottomNavEntry(icon: Icons.lock_clock_outlined, activeIcon: Icons.lock_clock, label: 'Capsules'),
    BottomNavEntry(icon: Icons.person_outline, activeIcon: Icons.person, label: 'Profile'),
  ];

  @override
  void initState() {
    super.initState();
    context.read<CallProvider>().startListening();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _tabs[_index],
      bottomNavigationBar: AnimatedBottomNav(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        items: _navItems,
      ),
    );
  }
}
