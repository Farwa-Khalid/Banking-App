import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ForgotPasswordScreen extends StatefulWidget {
  final String role; // optional, for navigation logic

  const ForgotPasswordScreen({super.key, this.role = 'customer'});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen>
    with TickerProviderStateMixin {
  final TextEditingController _emailController = TextEditingController();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  bool _isLoading = false;

  late AnimationController _fadeController;
  late List<Animation<double>> _fadeAnimations;

  @override
  void initState() {
    super.initState();

    _fadeController =
        AnimationController(vsync: this, duration: const Duration(seconds: 2));

    // 4 fade widgets: title, subtitle, email, button
    _fadeAnimations = List.generate(4, (index) {
      final start = index * 0.1;
      final end = start + 0.4;
      return Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(
          parent: _fadeController,
          curve: Interval(
            start > 1.0 ? 1.0 : start,
            end > 1.0 ? 1.0 : end,
            curve: Curves.easeIn,
          ),
        ),
      );
    });

    _fadeController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _sendResetLink() async {
    final email = _emailController.text.trim();

    if (email.isEmpty) {
      _showMessage('Please enter your email address.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      await _auth.sendPasswordResetEmail(email: email);
      _showMessage('Reset link sent! Check your email.');
    } on FirebaseAuthException catch (e) {
      _showMessage(e.message ?? 'Failed to send reset link');
    } catch (e) {
      _showMessage('An error occurred');
    }

    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = widget.role == 'admin';
    int animationIndex = 0;

    Widget fadeAnimated(Widget child) {
      final i = animationIndex < _fadeAnimations.length
          ? animationIndex++
          : _fadeAnimations.length - 1;
      return FadeTransition(opacity: _fadeAnimations[i], child: child);
    }

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF2D2F91), Color(0xFF6C63FF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                fadeAnimated(Text(
                  isAdmin ? 'Admin Reset Password' : 'Customer Reset Password',
                  style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.white),
                )),
                const SizedBox(height: 10),
                fadeAnimated(const Text(
                  'Enter your registered email to receive a password reset link.',
                  style: TextStyle(color: Colors.white70, fontSize: 16),
                )),
                const SizedBox(height: 30),
                fadeAnimated(_inputField(
                    controller: _emailController,
                    label: 'Email Address',
                    icon: Icons.email_outlined)),
                const SizedBox(height: 30),
                fadeAnimated(SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _sendResetLink,
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                      isAdmin ? Colors.deepPurpleAccent : Colors.white,
                      foregroundColor:
                      isAdmin ? Colors.white : const Color(0xFF2D2F91),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: _isLoading
                        ? const CircularProgressIndicator()
                        : const Text('Send Reset Link',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                )),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _inputField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool obscure = false,
    TextInputType keyboard = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboard,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
