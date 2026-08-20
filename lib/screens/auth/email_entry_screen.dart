import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../cores/providers/auth_provider.dart';
import '../../utils/theme.dart';
import '../../widgets/gradient_button.dart';
import 'otp_screen.dart';

class EmailEntryScreen extends StatefulWidget {
  const EmailEntryScreen({super.key});

  @override
  State<EmailEntryScreen> createState() => _EmailEntryScreenState();
}

class _EmailEntryScreenState extends State<EmailEntryScreen> {
  ///controller and form key
  final _emailController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  ///handle send code
  Future<void> _handleSendCode() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final email = _emailController.text.trim();
    final success = await auth.sendOtp(email);
    if (!mounted) return;
    if (success) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => OtpScreen(email: email)));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(auth.errorMessage ?? 'Could not send code')));
    }
  }

  @override
  Widget build(BuildContext context) {
    ///auth provider
    final auth = context.watch<AuthProvider>();

    ///main root of screen
    return Scaffold(
      ///body of screen
      body: Container(
        decoration: const BoxDecoration(gradient: AppGradients.duskToDawn),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 40),
                    const Icon(Icons.lock_clock, color: Colors.white, size: 56),
                    const SizedBox(height: 12),
                    const Text('Chronicle', textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold)),
                    const Text('Chat now. Unlock later.', textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white70, fontSize: 14)),
                    const SizedBox(height: 40),
                    const Text(
                      'Enter your email and we will send you a 6-digit code.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.95), borderRadius: BorderRadius.circular(12)),
                      child: TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) {
                          if (v == null || v.isEmpty) return 'Required';
                          if (!v.contains('@')) return 'Enter a valid email';
                          return null;
                        },
                        decoration: const InputDecoration(
                          hintText: 'Email',
                          prefixIcon: Icon(Icons.email_outlined),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    GradientButton(label: 'Send code', onPressed: _handleSendCode, isLoading: auth.isLoading),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
