import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'admin_dashboard.dart';
import 'customer_dashboard.dart';

class RegisterScreen extends StatefulWidget {
  final String role; // 'customer' or 'admin'

  const RegisterScreen({super.key, this.role = 'customer'});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with TickerProviderStateMixin {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
  TextEditingController();
  final TextEditingController _balanceController = TextEditingController();

  bool _isLoading = false;

  late AnimationController _fadeController;
  late List<Animation<double>> _fadeAnimations;

  @override
  void initState() {
    super.initState();

    _fadeController =
        AnimationController(vsync: this, duration: const Duration(seconds: 2));

    // Count of fade widgets: title, subtitle, fullName, email, phone, (balance), password, confirm, button, signup
    final totalWidgets = widget.role == 'customer' ? 10 : 9;

    _fadeAnimations = List.generate(totalWidgets, (index) {
      final start = index * 0.08;
      final end = start + 0.3;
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
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _registerUser() async {
    final fullName = _fullNameController.text.trim();
    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();
    final password = _passwordController.text.trim();
    final confirmPassword = _confirmPasswordController.text.trim();

    num? balance;
    if (widget.role == 'customer') {
      final balanceText = _balanceController.text.trim();
      if (balanceText.isEmpty) {
        _showMessage('Please enter initial balance');
        return;
      }
      balance = num.tryParse(balanceText);
      if (balance == null || balance < 0) {
        _showMessage('Please enter a valid initial balance');
        return;
      }
    }

    if (fullName.isEmpty ||
        email.isEmpty ||
        phone.isEmpty ||
        password.isEmpty ||
        confirmPassword.isEmpty) {
      _showMessage('Please fill all fields');
      return;
    }

    if (password.length < 6) {
      _showMessage('Password must be at least 6 characters');
      return;
    }

    if (password != confirmPassword) {
      _showMessage('Passwords do not match');
      return;
    }

    setState(() => _isLoading = true);

    try {
      UserCredential credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final uid = credential.user!.uid;

      await credential.user!.updateDisplayName(fullName);

      Map<String, dynamic> userData = {
        'fullName': fullName,
        'email': email,
        'phone': phone,
        'role': widget.role,
        'isActive': true,
        'createdAt': FieldValue.serverTimestamp(),
      };
      if (widget.role == 'customer') userData['balance'] = balance!.toDouble();

      await _firestore.collection('users').doc(uid).set(userData);

      if (widget.role == 'customer') {
        await _firestore.collection('users').doc(uid).collection('transactions').add({
          'title': 'Initial Deposit',
          'amount': balance!.toDouble(),
          'timestamp': FieldValue.serverTimestamp(),
          'type': 'credit',
        });
      }

      if (!mounted) return;
      if (widget.role == 'admin') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => AdminDashboardScreen(fullName: fullName),
          ),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const CustomerDashboardScreen()),
        );
      }
    } on FirebaseAuthException catch (e) {
      _showMessage(e.message ?? 'Registration failed');
    } catch (e) {
      _showMessage('Unexpected error occurred');
      debugPrint('REGISTER ERROR: $e');
    }

    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = widget.role == 'admin';
    int animationIndex = 0;

    Widget fadeAnimated(Widget child) {
      // Safe indexing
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
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                fadeAnimated(Text(
                  isAdmin ? 'Admin Registration' : 'Customer Registration',
                  style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.white),
                )),
                const SizedBox(height: 8),
                fadeAnimated(const Text(
                  'Open your secure digital bank account',
                  style: TextStyle(color: Colors.white70),
                )),
                const SizedBox(height: 30),
                fadeAnimated(_inputField(_fullNameController, 'Full Name', Icons.person_outline)),
                const SizedBox(height: 16),
                fadeAnimated(_inputField(_emailController, 'Email Address', Icons.email_outlined,
                    keyboard: TextInputType.emailAddress)),
                const SizedBox(height: 16),
                fadeAnimated(_inputField(_phoneController, 'Phone Number', Icons.phone_outlined,
                    keyboard: TextInputType.phone)),
                const SizedBox(height: 16),
                if (!isAdmin)
                  fadeAnimated(Column(
                    children: [
                      _inputField(_balanceController, 'Initial Balance',
                          Icons.account_balance_wallet_outlined,
                          keyboard: const TextInputType.numberWithOptions(decimal: true)),
                      const SizedBox(height: 16),
                    ],
                  )),
                fadeAnimated(_inputField(_passwordController, 'Password', Icons.lock_outline, obscure: true)),
                const SizedBox(height: 16),
                fadeAnimated(_inputField(_confirmPasswordController, 'Confirm Password', Icons.lock_outline, obscure: true)),
                const SizedBox(height: 30),
                fadeAnimated(SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                      isAdmin ? Colors.deepPurpleAccent : Colors.white,
                      foregroundColor:
                      isAdmin ? Colors.white : const Color(0xFF2D2F91),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: _isLoading ? null : _registerUser,
                    child: _isLoading
                        ? const CircularProgressIndicator()
                        : const Text('Create Account',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                )),
                const SizedBox(height: 25),
                fadeAnimated(Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Already have an account?',
                        style: TextStyle(color: Colors.white70)),
                    TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Login',
                            style: TextStyle(color: Colors.white))),
                  ],
                )),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _inputField(TextEditingController controller, String label, IconData icon,
      {bool obscure = false, TextInputType keyboard = TextInputType.text}) {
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
