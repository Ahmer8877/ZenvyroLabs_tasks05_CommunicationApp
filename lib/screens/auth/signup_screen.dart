import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../cores/providers/auth_provider.dart';
import '../../utils/theme.dart';
import '../../widgets/gradient_button.dart';
import '../home/home_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  ///controllers and form key
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  ///handled signup
  Future<void> _handleSignup() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final success = await auth.signUp(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );
    if (!mounted) return;
    if (success) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const HomeScreen()));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(auth.errorMessage ?? 'Sign up failed')));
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
                    const SizedBox(height: 20),
                    const Text('Create account', textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 30),
                    _field(_nameController, 'Full name', Icons.person_outline),
                    const SizedBox(height: 14),
                    _field(_emailController, 'Email', Icons.email_outlined),
                    const SizedBox(height: 14),
                    _field(_passwordController, 'Password (min 6 chars)', Icons.lock_outline, obscure: true),
                    const SizedBox(height: 24),
                    GradientButton(label: 'Sign up', onPressed: _handleSignup, isLoading: auth.isLoading),
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Already have an account? Log in', style: TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  ///text field widget
  Widget _field(TextEditingController controller, String hint, IconData icon, {bool obscure = false}) {
    return Container(
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.95), borderRadius: BorderRadius.circular(12)),
      child: TextFormField(
        controller: controller,
        obscureText: obscure,
        validator: (v) {
          if (v == null || v.isEmpty) return 'Required';
          if (obscure && v.length < 6) return 'Min 6 characters';
          return null;
        },
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: Icon(icon),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        ),
      ),
    );
  }
}
