import 'package:flutter/material.dart';
import '../../cores/services/supabase_service.dart';
import '../../utils/theme.dart';
import '../auth/login_screen.dart';
import '../home/home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 900), _redirect);
  }

  void _redirect() {
    final next = SupabaseService.isLoggedIn ? const HomeScreen() : const LoginScreen();
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => next));
  }

  @override
  Widget build(BuildContext context) {
    ///main root of screen
    return Scaffold(
      ///body of screen
      body: Container(
        decoration: const BoxDecoration(gradient: AppGradients.duskToDawn),
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.lock_clock, color: Colors.white, size: 64),
              SizedBox(height: 16),
              Text('Chronicle', style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
              Text('Chat now. Unlock later.', style: TextStyle(color: Colors.white70)),
            ],
          ),
        ),
      ),
    );
  }
}
